package com.wearosios.companion.ble

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.UUID
import kotlin.math.ceil

internal class BleFrameAssembler {
    private data class PendingFrame(
        val total: Int,
        val chunks: MutableMap<Int, ByteArray>,
        var updatedAt: Long
    )

    private val buffers = mutableMapOf<Long, PendingFrame>()
    private val ttlMillis = 30_000L

    internal val inFlightMessageCount: Int get() = buffers.size

    fun reset() {
        buffers.clear()
    }

    fun consume(data: ByteArray): ByteArray? {
        val frame = decode(data) ?: return null
        if (frame.total == 1) return frame.payload

        pruneExpired()
        if (frame.messageId !in buffers && buffers.size >= MAX_IN_FLIGHT_MESSAGES) {
            buffers.entries.minByOrNull { it.value.updatedAt }?.let { buffers.remove(it.key) }
        }
        val pending = buffers.getOrPut(frame.messageId) {
            PendingFrame(frame.total, mutableMapOf(), System.currentTimeMillis())
        }
        if (pending.total != frame.total) {
            buffers.remove(frame.messageId)
            return null
        }

        pending.chunks[frame.sequence] = frame.payload
        pending.updatedAt = System.currentTimeMillis()
        if (pending.chunks.size != pending.total) return null

        val output = ByteArrayOutputStream()
        for (index in 0 until pending.total) {
            val chunk = pending.chunks[index] ?: return null
            output.write(chunk)
        }
        buffers.remove(frame.messageId)
        return output.toByteArray()
    }

    private fun pruneExpired() {
        val cutoff = System.currentTimeMillis() - ttlMillis
        buffers.entries.removeIf { it.value.updatedAt < cutoff }
    }

    private data class Frame(
        val messageId: Long,
        val sequence: Int,
        val total: Int,
        val payload: ByteArray
    )

    companion object {
        private val MAGIC = byteArrayOf(0x57, 0x4F, 0x42, 0x31)
        private const val HEADER_SIZE = 16
        // The transport is strictly sequential per direction, so more than one or two
        // partial messages at once means the peer is misbehaving.
        private const val MAX_IN_FLIGHT_MESSAGES = 4
        // The largest legitimate message (a ~20 KB base64 icon JSON) is ~5 000 frames
        // at the 4-byte payload floor; anything near the UInt16 ceiling is hostile.
        const val MAX_FRAMES_PER_MESSAGE = 16_384

        fun isFrame(data: ByteArray): Boolean {
            if (data.size < HEADER_SIZE) return false
            return MAGIC.indices.all { data[it] == MAGIC[it] }
        }

        fun chunk(data: ByteArray, preferredMtu: Int): List<ByteArray> {
            val payloadSize = maxOf(1, preferredMtu - HEADER_SIZE)
            val total = maxOf(1, ceil(data.size.toDouble() / payloadSize.toDouble()).toInt())
            if (total > MAX_FRAMES_PER_MESSAGE) return emptyList()

            val messageId = UUID.randomUUID().mostSignificantBits
            return (0 until total).map { sequence ->
                val start = sequence * payloadSize
                val end = minOf(start + payloadSize, data.size)
                val payload = if (start < end) data.copyOfRange(start, end) else byteArrayOf()
                ByteBuffer.allocate(HEADER_SIZE + payload.size)
                    .order(ByteOrder.BIG_ENDIAN)
                    .put(MAGIC)
                    .putLong(messageId)
                    .putShort(sequence.toShort())
                    .putShort(total.toShort())
                    .put(payload)
                    .array()
            }
        }

        private fun decode(data: ByteArray): Frame? {
            if (!isFrame(data)) return null
            val buffer = ByteBuffer.wrap(data).order(ByteOrder.BIG_ENDIAN)
            buffer.position(MAGIC.size)
            val messageId = buffer.long
            val sequence = buffer.short.toInt() and 0xFFFF
            val total = buffer.short.toInt() and 0xFFFF
            if (total == 0 || total > MAX_FRAMES_PER_MESSAGE || sequence >= total) return null

            val payload = ByteArray(buffer.remaining())
            buffer.get(payload)
            return Frame(messageId, sequence, total, payload)
        }
    }
}

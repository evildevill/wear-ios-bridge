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

    fun reset() {
        buffers.clear()
    }

    fun consume(data: ByteArray): ByteArray? {
        val frame = decode(data) ?: return null
        if (frame.total == 1) return frame.payload

        pruneExpired()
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

        fun isFrame(data: ByteArray): Boolean {
            if (data.size < HEADER_SIZE) return false
            return MAGIC.indices.all { data[it] == MAGIC[it] }
        }

        fun chunk(data: ByteArray, preferredMtu: Int): List<ByteArray> {
            val payloadSize = maxOf(1, preferredMtu - HEADER_SIZE)
            val total = maxOf(1, ceil(data.size.toDouble() / payloadSize.toDouble()).toInt())
            if (total > 0xFFFF) return emptyList()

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
            if (total == 0 || sequence >= total) return null

            val payload = ByteArray(buffer.remaining())
            buffer.get(payload)
            return Frame(messageId, sequence, total, payload)
        }
    }
}

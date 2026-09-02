package com.wearosios.companion.ble

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.ceil

class BleFrameAssemblerTest {
    @Test
    fun chunksStayWithinMtuAndReassembleOutOfOrder() {
        val sizes = listOf(0, 1, 4, 20, 65, 185, 1_024, 100_000)
        val mtus = listOf(20, 23, 64, 185, 512)

        for (size in sizes) {
            for (mtu in mtus) {
                val payload = ByteArray(size) { (it % 251).toByte() }
                val frames = BleFrameAssembler.chunk(payload, mtu)
                val expectedFrames = maxOf(1, ceil(size.toDouble() / (mtu - 16)).toInt())
                if (expectedFrames > BleFrameAssembler.MAX_FRAMES_PER_MESSAGE) {
                    assertTrue("Oversized message was chunked for size $size, MTU $mtu", frames.isEmpty())
                    continue
                }
                assertTrue(frames.isNotEmpty())
                assertTrue(frames.all { it.size <= mtu })
                assertTrue(frames.all(BleFrameAssembler::isFrame))

                val assembler = BleFrameAssembler()
                var result: ByteArray? = null
                frames.asReversed().forEach { frame ->
                    assembler.consume(frame)?.let { result = it }
                }
                assertArrayEquals(payload, result)
            }
        }
    }

    @Test
    fun rejectsFramesDeclaringMoreThanMaxFrames() {
        val assembler = BleFrameAssembler()
        assertNull(assembler.consume(hostileFrame(messageId = 1, sequence = 0, total = 0xFFFF)))
        assertNull(
            assembler.consume(
                hostileFrame(messageId = 1, sequence = 0, total = BleFrameAssembler.MAX_FRAMES_PER_MESSAGE + 1)
            )
        )
        assertEquals(0, assembler.inFlightMessageCount)
    }

    @Test
    fun evictsStalestPartialMessageBeyondInFlightCap() {
        val assembler = BleFrameAssembler()
        for (id in 1..8) {
            assertNull(assembler.consume(hostileFrame(messageId = id, sequence = 0, total = 2)))
        }
        assertEquals(4, assembler.inFlightMessageCount)
        assertArrayEquals(
            byteArrayOf(0xAB.toByte(), 0xAB.toByte()),
            assembler.consume(hostileFrame(messageId = 8, sequence = 1, total = 2))
        )
    }

    private fun hostileFrame(messageId: Int, sequence: Int, total: Int): ByteArray =
        ByteBuffer.allocate(17)
            .order(ByteOrder.BIG_ENDIAN)
            .put(byteArrayOf(0x57, 0x4F, 0x42, 0x31))
            .putLong(messageId.toLong())
            .putShort(sequence.toShort())
            .putShort(total.toShort())
            .put(0xAB.toByte())
            .array()
}

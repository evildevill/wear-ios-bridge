package com.wearosios.companion.ble

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BleFrameAssemblerTest {
    @Test
    fun chunksStayWithinMtuAndReassembleOutOfOrder() {
        val sizes = listOf(0, 1, 4, 20, 65, 185, 1_024, 100_000)
        val mtus = listOf(20, 23, 64, 185, 512)

        for (size in sizes) {
            for (mtu in mtus) {
                val payload = ByteArray(size) { (it % 251).toByte() }
                val frames = BleFrameAssembler.chunk(payload, mtu)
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
}

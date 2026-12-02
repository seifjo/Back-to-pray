package com.alnoor.tilawi_asr_prototype

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class WavPcm16Test {
    @Test
    fun decodesMono16kHzPcm16() {
        val wav = wav(
            sampleRate = 16000,
            channels = 1,
            bitsPerSample = 16,
            samples = listOf(0, 16384, -32768),
        )

        val decoded = WavPcm16.decode(wav)

        assertEquals(16000, decoded.sampleRate)
        assertEquals(1, decoded.channels)
        assertEquals(3, decoded.samples.size)
        assertArrayEquals(
            floatArrayOf(0f, 0.5f, -1f),
            decoded.samples,
            0.00001f,
        )
    }

    @Test
    fun rejectsWrongSampleRate() {
        val wav = wav(sampleRate = 44100, samples = listOf(0))
        assertThrows(IllegalArgumentException::class.java) { WavPcm16.decode(wav) }
    }

    @Test
    fun rejectsStereo() {
        val wav = wav(channels = 2, blockAlign = 4, samples = listOf(0, 0))
        assertThrows(IllegalArgumentException::class.java) { WavPcm16.decode(wav) }
    }

    @Test
    fun rejectsTruncatedData() {
        val wav = wav(samples = listOf(0, 1)).copyOf(44)
        assertThrows(IllegalArgumentException::class.java) { WavPcm16.decode(wav) }
    }

    private fun wav(
        sampleRate: Int = 16000,
        channels: Int = 1,
        bitsPerSample: Int = 16,
        blockAlign: Int = channels * bitsPerSample / 8,
        samples: List<Int>,
    ): ByteArray {
        val dataSize = samples.size * 2
        val output = java.nio.ByteBuffer.allocate(44 + dataSize)
            .order(java.nio.ByteOrder.LITTLE_ENDIAN)
        output.put("RIFF".toByteArray(Charsets.US_ASCII))
        output.putInt(36 + dataSize)
        output.put("WAVE".toByteArray(Charsets.US_ASCII))
        output.put("fmt ".toByteArray(Charsets.US_ASCII))
        output.putInt(16)
        output.putShort(1)
        output.putShort(channels.toShort())
        output.putInt(sampleRate)
        output.putInt(sampleRate * blockAlign)
        output.putShort(blockAlign.toShort())
        output.putShort(bitsPerSample.toShort())
        output.put("data".toByteArray(Charsets.US_ASCII))
        output.putInt(dataSize)
        samples.forEach { output.putShort(it.toShort()) }
        return output.array()
    }
}

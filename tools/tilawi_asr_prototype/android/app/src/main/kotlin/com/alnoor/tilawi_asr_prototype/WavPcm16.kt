package com.alnoor.tilawi_asr_prototype

import java.nio.ByteBuffer
import java.nio.ByteOrder

object WavPcm16 {
    data class Decoded(
        val samples: FloatArray,
        val sampleRate: Int,
        val channels: Int,
    )

    fun decode(bytes: ByteArray): Decoded {
        require(bytes.size >= 12) { "WAV is too short" }
        val buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        require(buffer.int == 0x46464952) { "Missing RIFF header" }
        buffer.int
        require(buffer.int == 0x45564157) { "Missing WAVE marker" }

        var sampleRate: Int? = null
        var channels: Int? = null
        var bitsPerSample: Int? = null
        var blockAlign: Int? = null
        var audioFormat: Int? = null
        var dataOffset: Int? = null
        var dataSize: Int? = null

        while (buffer.hasRemaining()) {
            require(buffer.remaining() >= 8) { "Truncated WAV chunk header" }
            val chunkId = buffer.int
            val chunkSize = Integer.toUnsignedLong(buffer.int)
            require(chunkSize <= buffer.remaining()) { "Truncated WAV chunk data" }
            val payloadOffset = buffer.position()
            val payloadSize = chunkSize.toInt()
            when (chunkId) {
                0x20746d66 -> {
                    require(payloadSize >= 16) { "Invalid fmt chunk" }
                    audioFormat = buffer.short.toInt() and 0xffff
                    channels = buffer.short.toInt() and 0xffff
                    sampleRate = buffer.int
                    buffer.int
                    blockAlign = buffer.short.toInt() and 0xffff
                    bitsPerSample = buffer.short.toInt() and 0xffff
                }
                0x61746164 -> {
                    dataOffset = payloadOffset
                    dataSize = payloadSize
                }
            }
            buffer.position(payloadOffset + payloadSize)
            if (chunkSize and 1L == 1L) {
                require(buffer.hasRemaining()) { "Missing WAV chunk padding" }
                buffer.position(buffer.position() + 1)
            }
        }

        val rate = requireNotNull(sampleRate) { "Missing fmt chunk" }
        val channelCount = requireNotNull(channels) { "Missing fmt chunk" }
        val bits = requireNotNull(bitsPerSample) { "Missing fmt chunk" }
        val align = requireNotNull(blockAlign) { "Missing fmt chunk" }
        val format = requireNotNull(audioFormat) { "Missing fmt chunk" }
        val offset = requireNotNull(dataOffset) { "Missing data chunk" }
        val size = requireNotNull(dataSize) { "Missing data chunk" }

        require(format == 1) { "Only integer PCM WAV is supported" }
        require(rate == 16000) { "Expected 16000 Hz, got $rate Hz" }
        require(channelCount == 1) { "Expected mono audio, got $channelCount channels" }
        require(bits == 16) { "Expected PCM16, got $bits bits per sample" }
        require(align == 2) { "Invalid PCM16 block alignment" }
        require(size >= 2 && size % 2 == 0) { "Invalid PCM16 data size" }

        val sampleCount = size / 2
        val samples = FloatArray(sampleCount)
        buffer.position(offset)
        repeat(sampleCount) { index ->
            samples[index] = buffer.short / 32768f
        }
        return Decoded(samples = samples, sampleRate = rate, channels = channelCount)
    }
}

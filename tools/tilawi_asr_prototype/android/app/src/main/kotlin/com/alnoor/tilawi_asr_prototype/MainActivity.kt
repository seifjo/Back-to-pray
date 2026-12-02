package com.alnoor.tilawi_asr_prototype

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.os.Debug
import android.os.Process
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import java.nio.LongBuffer
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var closed = false
    private var session: OrtSession? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "alnoor/asr_prototype",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "loadModel" -> {
                    if (closed) {
                        result.error("closed", "ASR session is closed", null)
                        return@setMethodCallHandler
                    }
                    worker.execute {
                        if (closed) {
                            result.error("closed", "ASR session is closed", null)
                            return@execute
                        }
                        try {
                            val path = call.argument<String>("path")
                                ?: throw IllegalArgumentException("Model path is required")
                            val threads = call.argument<Int>("threads") ?: 4
                            result.success(loadModel(path, threads))
                        } catch (error: Throwable) {
                            result.error("model_load_failed", error.message, null)
                        }
                    }
                }
                "runWav" -> {
                    if (closed) {
                        result.error("closed", "ASR session is closed", null)
                        return@setMethodCallHandler
                    }
                    worker.execute {
                        if (closed) {
                            result.error("closed", "ASR session is closed", null)
                            return@execute
                        }
                        try {
                            val path = call.argument<String>("path")
                                ?: throw IllegalArgumentException("WAV path is required")
                            result.success(runWav(path))
                        } catch (error: Throwable) {
                            result.error("inference_failed", error.message, null)
                        }
                    }
                }
                "close" -> {
                    if (closed) {
                        result.success(null)
                    } else {
                        worker.execute {
                            try {
                                session?.close()
                                session = null
                                result.success(null)
                            } catch (error: Throwable) {
                                result.error("close_failed", error.message, null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun loadModel(path: String, threads: Int): Map<String, Any> {
        session?.close()
        session = null
        val before = pssKb()
        val started = System.nanoTime()
        val options = OrtSession.SessionOptions().apply {
            setExecutionMode(OrtSession.SessionOptions.ExecutionMode.SEQUENTIAL)
            setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
            setInterOpNumThreads(threads)
            setIntraOpNumThreads(threads)
        }
        val loaded = try {
            OrtEnvironment.getEnvironment().createSession(File(path).absolutePath, options)
        } finally {
            options.close()
        }
        session = loaded
        val elapsedMs = (System.nanoTime() - started) / 1_000_000
        return mapOf(
            "loadMs" to elapsedMs,
            "ortVersion" to OrtEnvironment.getEnvironment().version,
            "memoryBeforePssKb" to before,
            "memoryAfterLoadPssKb" to pssKb(),
        )
    }

    private fun runWav(path: String): Map<String, Any> {
        val activeSession = session ?: throw IllegalStateException("Model is not loaded")
        val wav = WavPcm16.decode(File(path).readBytes())
        val environment = OrtEnvironment.getEnvironment()
        val audioBuffer = ByteBuffer.allocateDirect(wav.samples.size * 4)
            .order(ByteOrder.LITTLE_ENDIAN)
            .asFloatBuffer()
        audioBuffer.put(wav.samples)
        audioBuffer.flip()
        val lengthBuffer = ByteBuffer.allocateDirect(8)
            .order(ByteOrder.LITTLE_ENDIAN)
            .asLongBuffer()
        lengthBuffer.put(wav.samples.size.toLong())
        lengthBuffer.flip()

        val beforePss = pssKb()
        val endToEndStarted = System.nanoTime()
        val audioTensor = OnnxTensor.createTensor(
            environment,
            audioBuffer,
            longArrayOf(1, wav.samples.size.toLong()),
        )
        val lengthTensor = try {
            OnnxTensor.createTensor(
                environment,
                lengthBuffer,
                longArrayOf(1),
            )
        } catch (error: Throwable) {
            audioTensor.close()
            throw error
        }
        val inferenceStarted = System.nanoTime()
        val inferenceCpuBefore = Process.getElapsedCpuTime()
        val inferenceResult = try {
            activeSession.run(
                mapOf(
                    "audio_signal" to audioTensor,
                    "length" to lengthTensor,
                ),
            )
        } catch (error: Throwable) {
            audioTensor.close()
            lengthTensor.close()
            throw error
        }
        val inferenceMs = (System.nanoTime() - inferenceStarted) / 1_000_000
        val processCpuMs = Process.getElapsedCpuTime() - inferenceCpuBefore

        val outputBytes = try {
            inferenceResult.use { result ->
                val output = result.get(0) as OnnxTensor
                val shape = output.info.shape.toList()
                val values = output.floatBuffer
                val count = values.remaining()
                val floats = FloatArray(count)
                values.get(floats)
                val finite = floats.all { it.isFinite() }
                val bytes = ByteBuffer.allocateDirect(count * 4)
                    .order(ByteOrder.LITTLE_ENDIAN)
                bytes.asFloatBuffer().put(floats)
                val array = ByteArray(count * 4)
                bytes.position(0)
                bytes.get(array)
                mapOf(
                    "logProbsBytes" to array,
                    "shape" to shape,
                    "finite" to finite,
                )
            }
        } finally {
            audioTensor.close()
            lengthTensor.close()
        }

        val endToEndMs = (System.nanoTime() - endToEndStarted) / 1_000_000
        val cpuPercent = if (inferenceMs > 0) processCpuMs * 100.0 / inferenceMs else 0.0
        return outputBytes + mapOf(
            "inferenceMs" to inferenceMs,
            "processCpuMs" to processCpuMs,
            "cpuPercent" to cpuPercent,
            "endToEndMs" to endToEndMs,
            "memoryBeforePssKb" to beforePss,
            "memoryAfterPssKb" to pssKb(),
            "sampleCount" to wav.samples.size,
            "durationMs" to wav.samples.size * 1000L / wav.sampleRate,
        )
    }

    private fun pssKb(): Int {
        val info = Debug.MemoryInfo()
        Debug.getMemoryInfo(info)
        return info.totalPss
    }

    override fun onDestroy() {
        if (!closed) {
            closed = true
            worker.execute {
                runCatching { session?.close() }
                session = null
                worker.shutdown()
            }
        }
        super.onDestroy()
    }
}

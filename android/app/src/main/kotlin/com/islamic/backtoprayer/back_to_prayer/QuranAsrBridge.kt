package com.islamic.backtoprayer.back_to_prayer

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import ai.onnxruntime.OrtSession.SessionOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.FloatBuffer
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Real on-device Quran recitation inference bridge over ONNX Runtime.
 *
 * Loads the versioned Tilawi FastConformer ONNX model and runs actual CPU
 * inference over 16 kHz mono float32 PCM. Inference runs on a single background
 * worker so the Flutter UI thread is never blocked. The model file is loaded
 * from app-private storage (downloaded + SHA-256 verified by the Dart layer).
 *
 * This class produces real log-probabilities; it never fabricates a transcript.
 */
class QuranAsrBridge(private val channel: MethodChannel) : MethodChannel.MethodCallHandler {

    private val lock = Any()
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private var env: OrtEnvironment? = null
    private var session: OrtSession? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "loadModel" -> {
                val modelPath = call.argument<String>("modelPath")
                if (modelPath.isNullOrBlank()) {
                    result.error("invalid_argument", "modelPath is required", null)
                    return
                }
                executor.execute {
                    try {
                        val loaded = loadModel(modelPath)
                        result.success(loaded)
                    } catch (e: Exception) {
                        result.error("load_failed", e.message, null)
                    }
                }
            }
            "run" -> {
                @Suppress("UNCHECKED_CAST")
                val samples = call.argument<FloatArray>("samples")
                val sampleCount = call.argument<Int>("sampleCount") ?: 0
                if (samples == null || sampleCount <= 0) {
                    result.error("invalid_argument", "samples and sampleCount are required", null)
                    return
                }
                executor.execute {
                    try {
                        val output = run(samples, sampleCount)
                        result.success(output)
                    } catch (e: Exception) {
                        result.error("run_failed", e.message, null)
                    }
                }
            }
            "close" -> {
                executor.execute {
                    close()
                    result.success(null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun loadModel(modelPath: String): Boolean = synchronized(lock) {
        close()
        val environment = OrtEnvironment.getEnvironment()
        val options = SessionOptions().apply {
            setIntraOpNumThreads(2)
            setInterOpNumThreads(1)
            // CPU execution only; NNAPI/XNNPACK/CoreML are not enabled until
            // measured, because unsupported operators can cause fallback.
        }
        val newSession = environment.createSession(modelPath, options)
        env = environment
        session = newSession
        true
    }

    /**
     * Runs inference and returns a map with logProbs (FloatArray), timeSteps,
     * and vocabSize. The output tensor is [1, T, vocab]; we flatten to row-major.
     */
    private fun run(samples: FloatArray, sampleCount: Int): Map<String, Any> = synchronized(lock) {
        val currentSession = session
            ?: throw IllegalStateException("Model is not loaded.")
        val environment = env
            ?: throw IllegalStateException("Environment is not initialized.")

        val inputName = currentSession.inputNames.iterator().next()
        val outputName = currentSession.outputNames.iterator().next()

        val audio = samples.copyOf(sampleCount)
        val tensor = OnnxTensor.createTensor(
            environment,
            FloatBuffer.wrap(audio),
            longArrayOf(1L, sampleCount.toLong()),
        )
        val lengthTensor = OnnxTensor.createTensor(
            environment,
            longArrayOf(sampleCount.toLong()),
        )
        val inputs = mapOf<String, OnnxTensor>(
            inputName to tensor,
            "length" to lengthTensor,
        )

        val results = currentSession.run(inputs)
        try {
            val outputTensor = results[0]
            val shape = outputTensor.info.shape  // [1, T, vocab]
            val timeSteps = if (shape.size >= 2) shape[1].toInt() else 0
            val vocabSize = if (shape.size >= 3) shape[2].toInt() else 0
            @Suppress("UNCHECKED_CAST")
            val flat = outputTensor.value as Array<*>  // nested arrays
            val logProbs = FloatArray(timeSteps * vocabSize)
            flatten(flat, logProbs, 0)
            return mapOf(
                "logProbs" to logProbs,
                "timeSteps" to timeSteps,
                "vocabSize" to vocabSize,
            )
        } finally {
            results.forEach { it.close() }
            tensor.close()
            lengthTensor.close()
        }
    }

    /** Recursively flattens nested float arrays into [out] row-major. */
    private fun flatten(node: Any?, out: FloatArray, offset: Int) {
        when (node) {
            is FloatArray -> System.arraycopy(node, 0, out, offset, node.size)
            is Array<*> -> {
                var pos = offset
                for (child in node) {
                    flatten(child, out, pos)
                    pos += countFloats(child)
                }
            }
        }
    }

    private fun countFloats(node: Any?): Int = when (node) {
        is FloatArray -> node.size
        is Array<*> -> node.sumOf { countFloats(it) }
        else -> 0
    }

    private fun close() {
        synchronized(lock) {
            session?.close()
            session = null
            env = null
        }
    }
}
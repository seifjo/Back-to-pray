import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'onnx_asr_bridge.dart';

/// The production [OnnxAsrBridge] backed by a native Kotlin/Swift method channel.
///
/// The native side (`QuranAsrBridge.kt` / `QuranAsrBridge.swift`) loads the
/// Tilawi FastConformer ONNX model with ONNX Runtime and executes real CPU
/// inference off the UI thread. This Dart class only marshals bytes and floats.
class MethodChannelOnnxAsrBridge implements OnnxAsrBridge {
  MethodChannelOnnxAsrBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('alnoor/quran_asr');

  static const String _version = 'onnxruntime-1.25.1';

  final MethodChannel _channel;
  bool _loaded = false;

  @override
  String get runtimeVersion => _version;

  @override
  Future<bool> loadModel(String modelPath) async {
    if (modelPath.trim().isEmpty) {
      throw ArgumentError.value(modelPath, 'modelPath', 'Empty model path');
    }
    final ok = await _channel.invokeMethod<bool>('loadModel', {
      'modelPath': modelPath,
    });
    _loaded = ok == true;
    if (!_loaded) {
      throw StateError('Native ONNX bridge failed to load the model.');
    }
    return true;
  }

  @override
  Future<OnnxRawResult?> run(Float32List samples, int sampleCount) async {
    if (!_loaded) return null;
    final result = await _channel.invokeMethod<Map<Object?, Object?>>('run', {
      'samples': samples,
      'sampleCount': sampleCount,
    });
    if (result == null) return null;
    final logProbs = result['logProbs'];
    final timeSteps = result['timeSteps'];
    final vocabSize = result['vocabSize'];
    if (logProbs is! Float32List || timeSteps is! int || vocabSize is! int) {
      return null;
    }
    return OnnxRawResult(
      logProbs: logProbs,
      timeSteps: timeSteps,
      vocabSize: vocabSize,
    );
  }

  @override
  Future<void> close() async {
    _loaded = false;
    try {
      await _channel.invokeMethod<void>('close');
    } on MissingPluginException {
      // No native implementation present (e.g. unit tests); nothing to close.
    }
  }
}
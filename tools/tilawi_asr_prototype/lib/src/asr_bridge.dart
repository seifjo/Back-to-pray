import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

class NativeLoadResult {
  const NativeLoadResult({
    required this.loadMs,
    required this.ortVersion,
    required this.memoryBeforePssKb,
    required this.memoryAfterLoadPssKb,
  });

  final int loadMs;
  final String ortVersion;
  final int memoryBeforePssKb;
  final int memoryAfterLoadPssKb;
}

class NativeInferenceResult {
  const NativeInferenceResult({
    required this.logProbs,
    required this.shape,
    required this.inferenceMs,
    required this.processCpuMs,
    required this.cpuPercent,
    required this.endToEndMs,
    required this.memoryBeforePssKb,
    required this.memoryAfterPssKb,
    required this.finite,
    required this.sampleCount,
    required this.durationMs,
  });

  final Float32List logProbs;
  final List<int> shape;
  final int inferenceMs;
  final int processCpuMs;
  final double cpuPercent;
  final int endToEndMs;
  final int memoryBeforePssKb;
  final int memoryAfterPssKb;
  final bool finite;
  final int sampleCount;
  final int durationMs;

  int get timeSteps => shape.length >= 3 ? shape[shape.length - 2] : 0;
  int get vocabSize => shape.isEmpty ? 0 : shape.last;
}

class AsrBridge {
  AsrBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('alnoor/asr_prototype');

  final MethodChannel _channel;

  Future<NativeLoadResult> loadModel(File model, {int threads = 4}) async {
    final result = await _channel.invokeMapMethod<String, Object?>(
      'loadModel',
      {'path': model.path, 'threads': threads},
    );
    if (result == null) {
      throw StateError('Native model load returned no result');
    }
    return NativeLoadResult(
      loadMs: (result['loadMs'] as num).toInt(),
      ortVersion: result['ortVersion'] as String,
      memoryBeforePssKb: (result['memoryBeforePssKb'] as num).toInt(),
      memoryAfterLoadPssKb: (result['memoryAfterLoadPssKb'] as num).toInt(),
    );
  }

  Future<NativeInferenceResult> runWav(File wav) async {
    final result = await _channel.invokeMapMethod<String, Object?>('runWav', {
      'path': wav.path,
    });
    if (result == null) throw StateError('Native inference returned no result');
    final bytes = result['logProbsBytes'];
    if (bytes is! Uint8List) {
      throw StateError(
        'Native inference returned invalid log-probability bytes',
      );
    }
    final shape = (result['shape'] as List)
        .map((value) => (value as num).toInt())
        .toList(growable: false);
    final alignedBytes = Uint8List.fromList(bytes);
    return NativeInferenceResult(
      logProbs: Float32List.view(
        alignedBytes.buffer,
        0,
        alignedBytes.lengthInBytes ~/ 4,
      ),
      shape: shape,
      inferenceMs: (result['inferenceMs'] as num).toInt(),
      processCpuMs: (result['processCpuMs'] as num).toInt(),
      cpuPercent: (result['cpuPercent'] as num).toDouble(),
      endToEndMs: (result['endToEndMs'] as num).toInt(),
      memoryBeforePssKb: (result['memoryBeforePssKb'] as num).toInt(),
      memoryAfterPssKb: (result['memoryAfterPssKb'] as num).toInt(),
      finite: result['finite'] as bool,
      sampleCount: (result['sampleCount'] as num).toInt(),
      durationMs: (result['durationMs'] as num).toInt(),
    );
  }

  Future<void> close() => _channel.invokeMethod<void>('close');
}

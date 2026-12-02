import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawi_asr_prototype/src/asr_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('alnoor/asr_prototype');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, null)
      ..setMockMessageHandler(channel.name, null);
  });

  test('loadModel passes a local path and thread count', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return {
            'loadMs': 123,
            'ortVersion': '1.25.1',
            'memoryBeforePssKb': 100,
            'memoryAfterLoadPssKb': 200,
          };
        });

    final result = await AsrBridge().loadModel(
      File('/tmp/model.onnx'),
      threads: 4,
    );

    expect(calls.single.method, 'loadModel');
    expect(calls.single.arguments, {'path': '/tmp/model.onnx', 'threads': 4});
    expect(result.loadMs, 123);
    expect(result.ortVersion, '1.25.1');
  });

  test('runWav exposes raw float bytes and measured metrics', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final bytes = ByteData(8)..setFloat32(0, 1.5, Endian.little);
          return {
            'logProbsBytes': bytes.buffer.asUint8List(),
            'shape': [1, 1, 2],
            'inferenceMs': 456,
            'processCpuMs': 400,
            'cpuPercent': 87.7,
            'endToEndMs': 500,
            'memoryBeforePssKb': 200,
            'memoryAfterPssKb': 240,
            'finite': true,
            'sampleCount': 16000,
            'durationMs': 1000,
          };
        });

    final result = await AsrBridge().runWav(File('/tmp/test.wav'));

    expect(result.logProbs.length, 2);
    expect(result.logProbs.first, 1.5);
    expect(result.shape, [1, 1, 2]);
    expect(result.inferenceMs, 456);
    expect(result.processCpuMs, 400);
    expect(result.endToEndMs, 500);
    expect(result.sampleCount, 16000);
  });

  test('runWav accepts unaligned codec byte-array views', () async {
    const codec = StandardMethodCodec();
    for (var paddingLength = 0; paddingLength < 4; paddingLength++) {
      final bytes = ByteData(8)..setFloat32(0, 1.5, Endian.little);
      final reply = codec.encodeSuccessEnvelope({
        'padding': 'x' * paddingLength,
        'logProbsBytes': bytes.buffer.asUint8List(),
        'shape': [1, 1, 2],
        'inferenceMs': 456,
        'processCpuMs': 400,
        'cpuPercent': 87.7,
        'endToEndMs': 500,
        'memoryBeforePssKb': 200,
        'memoryAfterPssKb': 240,
        'finite': true,
        'sampleCount': 16000,
        'durationMs': 1000,
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler(channel.name, (_) async => reply);

      final result = await AsrBridge().runWav(File('/tmp/test.wav'));

      expect(result.logProbs.length, 2, reason: 'padding $paddingLength');
      expect(result.logProbs.first, 1.5, reason: 'padding $paddingLength');
    }
  });
}

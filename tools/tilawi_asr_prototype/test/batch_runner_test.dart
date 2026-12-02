import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilawi_asr_prototype/src/asr_bridge.dart';
import 'package:tilawi_asr_prototype/src/batch_runner.dart';
import 'package:tilawi_asr_prototype/src/canonical_quran.dart';
import 'package:tilawi_asr_prototype/src/ctc_decoder.dart';

void main() {
  test('batch runner recognizes a manifest fixture and writes JSONL', () async {
    final directory = await Directory.systemTemp.createTemp('tilawi-batch-');
    addTearDown(() => directory.delete(recursive: true));
    final wav = File('${directory.path}/clip.wav');
    await wav.writeAsBytes([1, 2, 3]);
    await File('${directory.path}/batch_manifest.json').writeAsString(
      jsonEncode({
        'fixtures': [
          {
            'id': 'fixture-1',
            'wavPath': 'clip.wav',
            'surah': 1,
            'ayah': 1,
            'category': 'clean',
          },
        ],
      }),
    );

    final decoder = CtcDecoder({'1': '▁قل', '2': '▁هو', '1024': '<blank>'});
    final runner = BatchRunner(
      externalDirectory: directory,
      decoder: decoder,
      quran: CanonicalQuran({
        '1': ['قل هو'],
      }),
      inference: (file) async {
        final bytes = ByteData(3 * 1025 * 4);
        const ids = [1, 2, 1024];
        for (var t = 0; t < ids.length; t++) {
          for (var v = 0; v < 1025; v++) {
            bytes.setFloat32(
              (t * 1025 + v) * 4,
              v == ids[t] ? 0 : -10,
              Endian.little,
            );
          }
        }
        return NativeInferenceResult(
          logProbs: bytes.buffer.asFloat32List(),
          shape: [1, 3, 1025],
          inferenceMs: 10,
          processCpuMs: 8,
          cpuPercent: 80,
          endToEndMs: 12,
          memoryBeforePssKb: 100,
          memoryAfterPssKb: 110,
          finite: true,
          sampleCount: 16000,
          durationMs: 1000,
        );
      },
    );

    final output = await runner.runIfPresent();
    expect(output, isNotNull);
    final lines = await output!.readAsLines();
    expect(lines, hasLength(1));
    final result = jsonDecode(lines.single) as Map<String, dynamic>;
    expect(result['transcript'], 'قل هو');
    expect(result['evaluation']['wordErrorRate'], 0);
    expect(result['native']['inferenceMs'], 10);
    expect(result['native']['processCpuMs'], 8);
    expect(result['native']['endToEndMs'], 12);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'asr_bridge.dart';
import 'canonical_quran.dart';
import 'ctc_decoder.dart';
import 'evaluation.dart';
import 'prototype_assets.dart';

typedef WavInference = Future<NativeInferenceResult> Function(File wav);

class BatchRunner {
  BatchRunner({
    required this.externalDirectory,
    required this.decoder,
    required this.quran,
    required this.inference,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Directory externalDirectory;
  final CtcDecoder decoder;
  final CanonicalQuran quran;
  final WavInference inference;
  final DateTime Function() _clock;

  Future<File?> runIfPresent({
    void Function(int completed, int total, String id)? onProgress,
  }) async {
    final manifest = File(
      p.join(externalDirectory.path, 'batch_manifest.json'),
    );
    if (!await manifest.exists()) return null;
    final decoded =
        jsonDecode(await manifest.readAsString()) as Map<String, dynamic>;
    final fixtures = (decoded['fixtures'] as List)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList(growable: false);
    final output = File(p.join(externalDirectory.path, 'batch_results.jsonl'));
    await output.writeAsString('');

    for (var index = 0; index < fixtures.length; index++) {
      final fixture = fixtures[index];
      final id = fixture['id']?.toString() ?? 'fixture-${index + 1}';
      onProgress?.call(index, fixtures.length, id);
      try {
        final result = await _runFixture(fixture, id);
        await output.writeAsString(
          '${jsonEncode(result)}\n',
          mode: FileMode.append,
        );
      } catch (error) {
        await output.writeAsString(
          '${jsonEncode({'id': id, 'fixture': fixture, 'error': error.toString(), 'recordedAt': _clock().toUtc().toIso8601String()})}\n',
          mode: FileMode.append,
        );
      }
      onProgress?.call(index + 1, fixtures.length, id);
    }
    return output;
  }

  Future<Map<String, dynamic>> _runFixture(
    Map<String, dynamic> fixture,
    String id,
  ) async {
    final wavPath = fixture['wavPath']?.toString() ?? '';
    final wav = File(
      p.isAbsolute(wavPath) ? wavPath : p.join(externalDirectory.path, wavPath),
    );
    final native = await inference(wav);
    if (!native.finite) {
      throw StateError('Model produced non-finite log probabilities');
    }
    final recognition = decoder.decode(
      native.logProbs,
      timeSteps: native.timeSteps,
      vocabSize: native.vocabSize,
    );
    final canonicalText = quran.text(
      (fixture['surah'] as num).toInt(),
      (fixture['ayah'] as num).toInt(),
    );
    final uncertainWordIndexes = recognition.words
        .asMap()
        .entries
        .where((entry) => entry.value.uncertain)
        .map((entry) => entry.key)
        .toList(growable: false);
    final evaluation = evaluateTranscript(
      canonicalText: canonicalText,
      transcript: recognition.transcript,
      uncertainWordIndexes: uncertainWordIndexes,
    );

    return {
      'id': id,
      'fixture': fixture,
      'recordedAt': _clock().toUtc().toIso8601String(),
      'assets': {
        'modelSha256': PrototypeAssets.modelSha256,
        'vocabSha256': PrototypeAssets.vocabSha256,
        'quranSha256': PrototypeAssets.quranSha256,
      },
      'transcript': recognition.transcript,
      'canonicalText': canonicalText,
      'meanFrameMargin': recognition.meanFrameMargin,
      'tokens': recognition.tokens
          .map(
            (token) => {
              'id': token.id,
              'piece': token.piece,
              'startFrame': token.startFrame,
              'endFrame': token.endFrame,
              'meanMargin': token.meanMargin,
            },
          )
          .toList(growable: false),
      'words': recognition.words
          .map(
            (word) => {
              'text': word.text,
              'tokenIndexes': word.tokenIndexes,
              'tokenIds': word.tokenIds,
              'startFrame': word.startFrame,
              'endFrame': word.endFrame,
              'meanMargin': word.meanMargin,
              'uncertain': word.uncertain,
            },
          )
          .toList(growable: false),
      'evaluation': {
        'expectedWordCount': evaluation.expectedWordCount,
        'recognizedWordCount': evaluation.recognizedWordCount,
        'rawEditDistance': evaluation.rawEditDistance,
        'wordErrorRate': evaluation.wordErrorRate,
        'uncertainWordIndexes': evaluation.uncertainWordIndexes,
        'omissions': evaluation.omissions,
        'substitutions': evaluation.substitutions,
        'insertions': evaluation.insertions,
        'repetitions': evaluation.repetitions,
        'orderDifferences': evaluation.orderDifferences,
        'nonUncertainDifferenceCount': evaluation.nonUncertainDifferenceCount,
        'differences': evaluation.differences
            .map(
              (difference) => {
                'type': difference.type.name,
                'expectedIndex': difference.expectedIndex,
                'recognizedIndex': difference.recognizedIndex,
                'expectedWord': difference.expectedWord,
                'recognizedWord': difference.recognizedWord,
              },
            )
            .toList(growable: false),
      },
      'native': {
        'shape': native.shape,
        'inferenceMs': native.inferenceMs,
        'processCpuMs': native.processCpuMs,
        'cpuPercent': native.cpuPercent,
        'endToEndMs': native.endToEndMs,
        'memoryBeforePssKb': native.memoryBeforePssKb,
        'memoryAfterPssKb': native.memoryAfterPssKb,
        'sampleCount': native.sampleCount,
        'durationMs': native.durationMs,
      },
    };
  }
}

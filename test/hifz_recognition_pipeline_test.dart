import 'dart:io';
import 'dart:typed_data';

import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/asr_output.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/recited_word.dart';
import 'package:back_to_prayer/features/hifz/services/asr/onnx_asr_bridge.dart';
import 'package:back_to_prayer/features/hifz/services/asr/quran_asr_service.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recognition_pipeline.dart';
import 'package:flutter_test/flutter_test.dart';

/// A fake bridge that returns a fixed log-prob tensor, used to exercise the
/// full recognition pipeline without the native model.
class _FakeBridge implements OnnxAsrBridge {
  _FakeBridge(this._script);
  final List<int> _script; // winning vocab id per frame
  bool loaded = false;

  @override
  String get runtimeVersion => 'fake-ort';

  @override
  Future<bool> loadModel(String modelPath) async {
    loaded = true;
    return true;
  }

  @override
  Future<OnnxRawResult?> run(Float32List samples, int sampleCount) async {
    if (!loaded) return null;
    const vocab = 1025;
    final buf = Float32List(_script.length * vocab);
    for (var t = 0; t < _script.length; t++) {
      buf.fillRange(t * vocab, (t + 1) * vocab, -10.0);
      buf[t * vocab + _script[t]] = 0.0;
    }
    return OnnxRawResult(logProbs: buf, timeSteps: _script.length, vocabSize: vocab);
  }

  @override
  Future<void> close() async => loaded = false;
}

void main() {
  // Vocab: id 0 -> "▁قل", 1 -> "▁هو", 2 -> "▁الله", 3 -> "▁أحد".
  const vocabJson = '{"0":"▁قل","1":"▁هو","2":"▁الله","3":"▁أحد"}';
  const blank = 1024;

  test('full pipeline aligns real tokens to canonical text', () async {
    final bridge = _FakeBridge([blank, 0, blank, 1, blank, 2, blank, 3]);
    final asr = QuranAsrService(
      bridge: bridge,
      vocabProvider: Future.value(vocabJson),
    );
    await asr.initialize('/fake/model.onnx');

    final pipeline = HifzRecognitionPipeline(
      asr: asr,
      quranSource: _FakeQuranSource(),
    );

    // A minimal valid WAV with one sample (the fake ignores audio content).
    final wav = _minimalWav();
    final recording = RecitationRecording(
      id: 'rec-1',
      surah: 112,
      startAyah: 1,
      endAyah: 1,
      durationMs: 1000,
      createdAt: DateTime(2026, 11, 30),
      relativePath: 'rec-1.wav',
      evaluationStatus: HifzRecognitionStatus.pending,
    );

    final outcome = await pipeline.recognize(
      recording,
      wavFile: wav,
    );

    expect(outcome.succeeded, isTrue);
    expect(outcome.summary.totalExpected, 4);
    expect(outcome.summary.correct, 4);
    expect(outcome.summary.confirmedMistakes, 0);
    expect(outcome.summary.canReportAccuracy, isTrue);
    expect(outcome.summary.evaluatedAccuracy, closeTo(1.0, 0.001));
  });

  test('legacy m4a recording is unsupported, never a mistake', () async {
    final bridge = _FakeBridge([blank, 0]);
    final asr = QuranAsrService(
      bridge: bridge,
      vocabProvider: Future.value(vocabJson),
    );
    await asr.initialize('/fake/model.onnx');
    final pipeline = HifzRecognitionPipeline(
      asr: asr,
      quranSource: _FakeQuranSource(),
    );
    final recording = RecitationRecording(
      id: 'rec-2',
      surah: 112,
      startAyah: 1,
      endAyah: 1,
      durationMs: 1000,
      createdAt: DateTime(2026, 11, 30),
      relativePath: 'rec-2.m4a',
      evaluationStatus: HifzRecognitionStatus.unavailable,
    );

    final outcome = await pipeline.recognize(recording, wavFile: '/unused');

    expect(outcome.succeeded, isFalse);
    expect(outcome.failure, RecognitionFailureKind.unsupportedAudio);
    expect(
      outcome.summary.words.every(
        (w) => w.status == RecitedWordStatus.notEvaluated,
      ),
      isTrue,
    );
    expect(outcome.summary.confirmedMistakes, 0);
  });

  test('model not initialized yields not evaluated, no mistake', () async {
    final asr = QuranAsrService(
      bridge: _FakeBridge([0]),
      vocabProvider: Future.value(vocabJson),
    );
    // Not initialized.
    final pipeline = HifzRecognitionPipeline(
      asr: asr,
      quranSource: _FakeQuranSource(),
    );
    final recording = RecitationRecording(
      id: 'rec-3',
      surah: 112,
      startAyah: 1,
      endAyah: 1,
      durationMs: 1000,
      createdAt: DateTime(2026, 11, 30),
      relativePath: 'rec-3.wav',
      evaluationStatus: HifzRecognitionStatus.unavailable,
    );

    final outcome = await pipeline.recognize(
      recording,
      wavFile: _minimalWav(),
    );

    expect(outcome.failure, RecognitionFailureKind.modelUnavailable);
    expect(outcome.summary.confirmedMistakes, 0);
  });
}

/// A fake Quran source returning a known canonical passage.
class _FakeQuranSource implements QuranTextLoader {
  @override
  Future<List<PlannableAyah>> load(QuranRange range) async => [
    PlannableAyah(
      ref: const QuranRef(surah: 112, ayah: 1),
      canonicalText: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      newSeconds: 30,
      revisionSeconds: 30,
    ),
  ];
}

/// Builds a tiny valid 16-bit mono WAV file for the pipeline.
String _minimalWav() {
  // 44-byte header + 2 bytes (one silence sample).
  final bytes = <int>[
    0x52, 0x49, 0x46, 0x46, 0x26, 0x00, 0x00, 0x00, 0x57, 0x41, 0x56, 0x45,
    0x66, 0x6D, 0x74, 0x20, 0x10, 0x00, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00,
    0x80, 0x3E, 0x00, 0x00, 0x00, 0x7D, 0x00, 0x00, 0x02, 0x00, 0x10, 0x00,
    0x64, 0x61, 0x74, 0x61, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00,
  ];
  final file = File(
    '${Directory.systemTemp.path}/alnoor_test_${DateTime.now().microsecond}.wav',
  )..writeAsBytesSync(bytes);
  addTearDown(() async {
    if (await file.exists()) await file.delete();
  });
  return file.path;
}

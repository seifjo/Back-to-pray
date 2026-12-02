import 'dart:io';

import '../data/hifz_quran_source.dart';
import '../domain/plannable_ayah.dart';
import '../domain/quran_reference.dart';
import '../domain/word_alignment_engine.dart';
import '../models/asr_output.dart';
import '../models/hifz_recitation.dart';
import '../models/recitation_summary.dart';
import '../models/recited_word.dart';
import 'asr/quran_asr_service.dart';
import 'asr/wav_reader.dart';

/// Loads canonical ayah text for a range. Implemented by [HifzQuranSource];
/// a fake can be injected in tests.
abstract class QuranTextLoader {
  Future<List<PlannableAyah>> load(QuranRange range);
}

/// The outcome of running recognition over a recording.
class RecognitionOutcome {
  const RecognitionOutcome({
    required this.summary,
    required this.failure,
  });

  final RecitationSummary summary;

  /// Non-null when recognition could not produce usable output. The summary
  /// then marks every word not evaluated; it is never a memorization failure.
  final RecognitionFailureKind? failure;

  bool get succeeded => failure == null;
}

/// Orchestrates real recognition for one recitation recording.
///
/// Pipeline: read the private WAV (non-destructive) -> run the real on-device
/// ASR model -> align recognized tokens against the canonical Quran text from
/// [HifzQuranSource] -> produce conservative per-word verdicts.
///
/// The original recording file is never modified. The canonical Uthmani text is
/// never altered or replaced by ASR output.
class HifzRecognitionPipeline {
  HifzRecognitionPipeline({
    required QuranAsrService asr,
    required QuranTextLoader quranSource,
    this.alignmentEngine = const WordAlignmentEngine(),
    this.wavReader = const WavReader(),
  }) : _asr = asr,
       _quranSource = quranSource;

  final QuranAsrService _asr;
  final QuranTextLoader _quranSource;
  final WordAlignmentEngine alignmentEngine;
  final WavReader wavReader;

  /// Recognizes [recording] against its canonical passage.
  ///
  /// [wavFile] is the absolute path to the private 16 kHz mono WAV recording.
  /// It is only read, never modified.
  ///
  /// Returns a [RecognitionOutcome]. On any failure the summary marks all words
  /// not evaluated and [failure] explains why; no mistake is ever fabricated.
  Future<RecognitionOutcome> recognize(
    RecitationRecording recording, {
    required String wavFile,
  }) async {
    final range = QuranRange(
      start: QuranRef(surah: recording.surah, ayah: recording.startAyah),
      end: QuranRef(surah: recording.surah, ayah: recording.endAyah),
    );

    // Load canonical text first so a text failure is reported honestly.
    final List<String> canonicalAyahs;
    try {
      final ayahs = await _quranSource.load(range);
      canonicalAyahs = ayahs.map((a) => a.canonicalText).toList();
    } catch (_) {
      return RecognitionOutcome(
        summary: _emptySummary(),
        failure: RecognitionFailureKind.engineError,
      );
    }
    final canonicalText = canonicalAyahs.join(' ');

    // Only WAV (PCM) recordings can be recognized. Legacy AAC is unsupported.
    if (!recording.relativePath.toLowerCase().endsWith('.wav')) {
      return RecognitionOutcome(
        summary: _notEvaluated(canonicalText),
        failure: RecognitionFailureKind.unsupportedAudio,
      );
    }

    final PcmClip clip;
    try {
      clip = wavReader.read(File(wavFile));
    } catch (_) {
      return RecognitionOutcome(
        summary: _notEvaluated(canonicalText),
        failure: RecognitionFailureKind.unsupportedAudio,
      );
    }

    final AsrOutput output = await _asr.recognize(
      clip.samples,
      clip.sampleCount,
    );

    final words = alignmentEngine.align(
      canonicalText: canonicalText,
      output: output,
    );
    final extraWords = _countExtraWords(output, canonicalText);
    final repeatedWords = _countRepeated(output);

    final summary = RecitationSummary.fromWords(
      words: words,
      extraWords: extraWords,
      repeatedWords: repeatedWords,
      inferenceMs: output.inferenceMs,
      engineVersion: output.engineVersion,
      modelVersion: output.modelVersion,
    );

    return RecognitionOutcome(summary: summary, failure: output.failure);
  }

  int _countExtraWords(AsrOutput output, String canonicalText) {
    if (!output.succeeded) return 0;
    final canonicalCount = _wordCount(canonicalText);
    final recognizedCount = output.tokens
        .where((t) => t.text.trim().isNotEmpty)
        .length;
    return (recognizedCount - canonicalCount).clamp(0, 1 << 30);
  }

  int _countRepeated(AsrOutput output) {
    if (!output.succeeded) return 0;
    var repeats = 0;
    String? previous;
    for (final token in output.tokens) {
      final text = token.text.trim();
      if (text.isEmpty) continue;
      if (text == previous) repeats++;
      previous = text;
    }
    return repeats;
  }

  int _wordCount(String text) {
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.trim().isNotEmpty);
    return words.length;
  }

  RecitationSummary _notEvaluated(String canonicalText) {
    final words = <RecitedWord>[
      for (var i = 0; i < _wordCount(canonicalText); i++)
        RecitedWord(
          index: i,
          canonicalWord: '',
          status: RecitedWordStatus.notEvaluated,
        ),
    ];
    return RecitationSummary.fromWords(
      words: words,
      extraWords: 0,
      repeatedWords: 0,
    );
  }

  RecitationSummary _emptySummary() => RecitationSummary.fromWords(
    words: const [],
    extraWords: 0,
    repeatedWords: 0,
  );
}

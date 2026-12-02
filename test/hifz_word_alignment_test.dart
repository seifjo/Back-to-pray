import 'package:back_to_prayer/features/hifz/domain/word_alignment_engine.dart';
import 'package:back_to_prayer/features/hifz/models/asr_output.dart';
import 'package:back_to_prayer/features/hifz/models/recited_word.dart';
import 'package:flutter_test/flutter_test.dart';

AsrOutput _ok(List<RecognizedToken> tokens) => AsrOutput(
  tokens: tokens,
  engineVersion: 'test',
  modelVersion: 'test',
  audioDurationMs: 10000,
);

AsrOutput _fail(RecognitionFailureKind kind) => AsrOutput(
  tokens: const [],
  engineVersion: 'test',
  modelVersion: 'test',
  audioDurationMs: 10000,
  failure: kind,
);

RecognizedToken _t(String text, double confidence) =>
    RecognizedToken(text: text, confidence: confidence);

void main() {
  const engine = WordAlignmentEngine();
  // Exact Uthmani text from assets/quran/uthmani.json (surah 112), with the
  // Bismillah prefix that the app prepends, matching real passages.
  const canonical = 'قُلْ هُوَ ٱللَّهُ أَحَدٌ';

  test('no-speech failure marks every word notEvaluated, never a mistake', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _fail(RecognitionFailureKind.noSpeech),
    );
    expect(words.length, 4);
    for (final word in words) {
      expect(word.status, RecitedWordStatus.notEvaluated);
      expect(word.isMistake, isFalse);
    }
  });

  test('model-unavailable failure is not evaluated', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _fail(RecognitionFailureKind.modelUnavailable),
    );
    expect(
      words.every((w) => w.status == RecitedWordStatus.notEvaluated),
      isTrue,
    );
  });

  test('perfect confident recitation marks all correct', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _ok([
        _t('قل', 0.9),
        _t('هو', 0.9),
        _t('الله', 0.9),
        _t('أحد', 0.9),
      ]),
    );
    expect(
      words.every((w) => w.status == RecitedWordStatus.correct),
      isTrue,
    );
    // Canonical display text is preserved verbatim (vocalized Uthmani).
    expect(words.map((w) => w.canonicalWord).toList(), [
      'قُلْ',
      'هُوَ',
      'ٱللَّهُ',
      'أَحَدٌ',
    ]);
  });

  test('low-confidence match is uncertain, not correct', () {
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([_t('قل', 0.2), _t('هو', 0.2)]),
    );
    expect(
      words.every((w) => w.status == RecitedWordStatus.uncertain),
      isTrue,
    );
  });

  test('confident substitution is a confirmed mismatch', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _ok([
        _t('قل', 0.9),
        _t('هو', 0.9),
        _t('الله', 0.9),
        _t('واحد', 0.9),
      ]),
    );
    final last = words.last;
    expect(last.status, RecitedWordStatus.confirmedMismatch);
    expect(last.recognizedWord, 'واحد');
    expect(last.isMistake, isTrue);
  });

  test('low-confidence substitution is a possible mistake, not confirmed', () {
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([_t('قل', 0.9), _t('ذلك', 0.45)]),
    );
    expect(words[1].status, RecitedWordStatus.possibleMistake);
    expect(words[1].isMistake, isTrue);
  });

  test('very-low-confidence substitution is uncertain, not a mistake', () {
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([_t('قل', 0.9), _t('ذلك', 0.1)]),
    );
    expect(words[1].status, RecitedWordStatus.uncertain);
    expect(words[1].isMistake, isFalse);
  });

  test('omitted word between confident neighbors is missing', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _ok([
        _t('قل', 0.9),
        _t('الله', 0.9),
        _t('أحد', 0.9),
      ]),
    );
    // "هو" was skipped.
    final missing = words.where((w) => w.status == RecitedWordStatus.missing);
    expect(missing.length, 1);
    expect(missing.single.canonicalWord, 'هُوَ');
  });

  test('extra recognized word does not create a per-word mistake', () {
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([_t('قل', 0.9), _t('هو', 0.9), _t('الآن', 0.9)]),
    );
    // Every canonical word still correct; extra word is not a canonical mistake.
    expect(
      words.every((w) => w.status == RecitedWordStatus.correct),
      isTrue,
    );
  });

  test('punctuation-only transcript is not evaluated', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _ok([_t('.', 0.9), _t('...', 0.9)]),
    );
    expect(
      words.every((w) => w.status == RecitedWordStatus.notEvaluated),
      isTrue,
    );
  });

  test('a symbol-only token is never a confirmed mistake', () {
    // The comparison normalizer strips punctuation and symbols, so a token that
    // is only punctuation carries no word evidence. The conservative engine must
    // never turn that into a confirmed mistake; it stays uncertain (a skipped
    // word with sparse recognition) rather than accusing the reciter.
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([_t('قل', 0.9), _t('،', 0.9)]),
    );
    expect(words[1].status, RecitedWordStatus.notEvaluated);
    expect(words[1].isMistake, isFalse);
  });

  test('diacritic-insensitive matching still marks correct', () {
    final words = engine.align(
      canonicalText: canonical,
      output: _ok([
        _t('قل', 0.9),
        _t('هو', 0.9),
        _t('الله', 0.9),
        _t('احد', 0.9),
      ]),
    );
    expect(words.last.status, RecitedWordStatus.correct);
  });

  test('timing is preserved only when present and aligned', () {
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([
        RecognizedToken(text: 'قل', confidence: 0.9, startMs: 0, endMs: 400),
        RecognizedToken(text: 'هو', confidence: 0.9, startMs: 400, endMs: 800),
      ]),
    );
    expect(words[0].startMs, 0);
    expect(words[0].endMs, 400);
    expect(words[1].startMs, 400);
  });

  test('timing is null when the engine provides none', () {
    final words = engine.align(
      canonicalText: 'قل هو',
      output: _ok([_t('قل', 0.9), _t('هو', 0.9)]),
    );
    expect(words[0].startMs, isNull);
    expect(words[0].endMs, isNull);
  });
}
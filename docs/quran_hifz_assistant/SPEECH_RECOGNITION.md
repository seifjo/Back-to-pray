# Quran Memorization Assistant — Speech Recognition

**Document date:** 2026-11-29  
**Primary source:** `lib/features/hifz/services/speech_recognition_service.dart`

## 1. V1 decision

Speech recognition is unavailable in V1.

This is an intentional product boundary, not a simulated capability. The application does not claim to transcribe recitation, judge tajweed, certify pronunciation, or replace a qualified Quran teacher.

## 2. Service contract

```dart
abstract class SpeechRecognitionService {
  Future<SpeechRecognitionAvailability> availability();
  Future<SpeechRecognitionResult> transcribe(RecitationRecording recording);
}
```

Availability values:

- `available`
- `unavailable`
- `consentRequired`
- `networkRequired`
- `unsupported`

The contract allows a future validated adapter without forcing UI or storage changes.

## 3. V1 implementation

`UnavailableSpeechRecognitionService` returns:

```text
availability: unavailable
status: unavailable
engine: null
transcript: null
uncertainRanges: []
uncertainTokenIndexes: []
```

The result has no confidence field.

The service creates a result linked to the recording ID, but it does not read audio bytes or contact a network service.

## 4. Storage invariant

`SpeechRecognitionResult` enforces the unavailable state in its constructor, `copyWith`, and JSON parser.

When status is `unavailable`:

- `engine` is forced to null.
- `transcript` is forced to null.
- Uncertain ranges are emptied.
- Uncertain token indexes are emptied.

Unknown recognition statuses fall back to `unavailable`, which also sanitizes any supplied payload.

This prevents contradictory persisted state such as an unavailable result with a fabricated transcript.

## 5. Comparison is separate

Deterministic word comparison does not depend on speech recognition.

The comparator can align a supplied transcript against canonical Quran words, but V1 does not produce that transcript from audio.

Supported comparison behavior includes:

- Exact matches.
- Missing words.
- Additional words.
- Substituted words.
- Repeated words.
- Diacritic-insensitive matching.
- Hamza normalization.
- Ordering differences.
- Uncertainty markers.

## 6. Normalization limits

Normalization is comparison-only. It does not modify the stored or displayed Quran text.

The comparator does not evaluate:

- Tajweed rules.
- Pronunciation quality.
- Fluency.
- Meaning.
- Teacher certification.
- Scholarly correctness.

A text mismatch is not presented as a complete judgment of recitation.

## 7. Privacy

V1 recognition:

- Does not upload audio.
- Does not send transcripts to a remote service.
- Does not require network access.
- Does not fabricate confidence.
- Does not treat missing transcription as a memorization mistake.

Any future recognition adapter must obtain explicit consent before uploading audio and must disclose the processor, retention, network use, and privacy implications.

## 8. UI requirements

The UI must:

- Label recognition as unavailable.
- Avoid progress indicators that imply transcription is occurring.
- Avoid fake transcripts or confidence scores.
- Continue to offer recording, playback, deterministic comparison where applicable, and manual evaluation.
- Never block manual evaluation because recognition is unavailable.

## 9. Testing

Recognition tests verify:

- Availability is always unavailable in V1.
- No engine or transcript is returned.
- No confidence field exists.
- Unavailable results sanitize contradictory JSON.
- Unknown statuses fall back safely.
- Copying an unavailable result cannot introduce recognition payload.

Real recognition accuracy is out of scope until a validated engine exists and is independently evaluated.

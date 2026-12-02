# Quran Recitation ASR Engine Evaluation

**Document date:** 2026-11-30  
**Phase:** Phase A — research and recommendation  
**Status:** Research complete; integration not yet approved or implemented

## 1. Executive recommendation

Recommend **Tilawi Quran ASR** as the candidate for a Phase B proof of concept, using a narrow AlNoor-owned native bridge over **ONNX Runtime 1.25.1** on Android and iOS.

This is a conditional recommendation, not a production approval. The following must be proven before integration:

1. The exact Tilawi model loads and runs on physical Android and iOS devices through ONNX Runtime 1.25.1.
2. A 30-second inference window stays within an agreed memory and latency budget on supported low-end devices.
3. Frame-level CTC evidence can be converted into conservative, calibrated uncertainty without treating text similarity as acoustic confidence.
4. Real recordings produce acceptable word error, false-correction, missed-error, and uncertain-result rates.
5. The iOS deployment target may be raised from 13.0 to 15.1. The current official iOS ONNX Runtime pod requires 15.1.
6. New recordings may use 16 kHz mono PCM16 WAV. Existing AAC recordings remain playable and manually evaluable, but are not automatically recognized in the first integration.

Do **not** adopt Quran Lab SDK/TajweedFormer for this phase unless its license, telemetry, model-delivery, platform-floor, and canonical-word alignment constraints are separately accepted. It is a stronger fit for a future Tajweed-focused feature than for the current memorization-word evaluation scope.

No engine is approved for production use yet.

## 2. Scope and non-goals

This evaluation covers automatic recognition of recited Quran words for memorization feedback. It does not cover or approve:

- Tajweed scoring.
- Makharij evaluation.
- Melody or tone evaluation.
- Pronunciation-quality certification.
- Teacher replacement.
- A second Quran database.
- Server-side audio processing.
- Automatic audio upload.
- Analytics containing audio or transcripts.

Expected Quran text remains exclusively `QuranService` and `assets/quran/uthmani.json`. Model vocabularies, model cards, and third-party Quran bundles must not replace that source.

## 3. Existing AlNoor constraints verified

| Area | Current state | Consequence |
|---|---|---|
| Recognition boundary | `SpeechRecognitionService` has `availability()` and `transcribe(RecitationRecording)` | Preserve this interface and place a real adapter behind it. |
| Recognition result | Stores transcript and uncertain indexes, but no word tokens, confidence, or timestamps | Phase C requires a backward-compatible model extension. |
| Comparator | Dynamic-programming alignment supports omitted, added, substituted, repeated, and order differences | Reuse it; do not create a second alignment engine. |
| Normalization | Comparison-only Arabic normalization; original Uthmani text remains unchanged | Keep this invariant and do not add phonetic letter folding such as `ق→ك`. |
| Recording | AAC-LC, 96 kbps, 44.1 kHz, mono, `.m4a` | Tilawi and Quran Lab require PCM input at a supported sample rate; conversion or a new recording format is required. |
| Storage | App-private `hifz_recordings`; path validation currently accepts only `.m4a` | WAV support must be added without weakening path safety or breaking legacy files. |
| Android floor | API 24 | ONNX Runtime Android 1.25.1 also declares API 24. Quran Lab requires API 26. |
| iOS floor | iOS 13.0 | ONNX Runtime 1.25.1 pod requires iOS 15.1. Quran Lab requires iOS 15.0 and Flutter Swift Package Manager. |
| Manual workflow | Recording, playback, evaluation, revision, and mastery already exist | Automatic recognition must remain optional and must not override manual evaluation. |
| Privacy copy | Says Hifz audio is not transcribed or analyzed automatically | Must be updated precisely when on-device recognition is enabled. |

## 4. Mandatory comparison matrix

“Unknown” means no reproducible public evidence was found; it is not assumed to be good.

| Required dimension | Tilawi Quran ASR | Quran Lab SDK / TajweedFormer |
|---|---|---|
| Actual Android support | Yes, through the maintained React Native wrapper using ONNX Runtime; not a Flutter plugin | Yes, native Android SDK 4.0.5 and Flutter plugin 4.1.0; API 26+, arm64 and armv7 |
| Flutter integration feasibility | Feasible through an AlNoor-owned Kotlin/Swift bridge over ONNX Runtime; TypeScript cannot be imported directly | Direct Flutter plugin exists and satisfies AlNoor’s Flutter/Dart versions |
| iOS integration feasibility | Feasible through an AlNoor-owned Swift/Objective-C bridge; official ONNX Runtime pod requires iOS 15.1 | Direct plugin exists; iOS 15+, Apple silicon, Xcode 16+, Swift Package Manager; no CocoaPods support for the Apple SDK |
| Model license | CC-BY-4.0 | Quran-Lab No-Profit License 1.3 |
| Runtime license | ONNX Runtime MIT; Tilawi TypeScript package MIT | NPL-1.3 applies to the SDK and protected model; not MIT |
| Redistribution terms | Model may be redistributed with attribution; do not ship Tilawi’s Tanzil Quran bundle as AlNoor canonical text | Protected encrypted model may be used only through official SDK/Core; extraction, conversion, rehosting, repackaging, or bundling is prohibited |
| Download size | 88,307,366-byte ONNX model; 21,062-byte vocabulary | Current docs: 55.5 MB; plugin README: 56.5 MB; discrepancy must be resolved for the exact served build |
| Installed storage | 88,328,428 bytes for model + vocabulary before app/runtime overhead; Android arm64 ORT library is 27,072,384 bytes | Current docs: 68.4 MB; plugin README: 73.8 MB; Neural Engine build may add 76.1 MB |
| RAM consumption | Not established on mobile; wrapper documents about 13 MB/second growth for one-pass inference, implying high risk for long clips | Not publicly established for AlNoor’s target devices |
| CPU consumption | Quantized int4 MatMul and int8 Conv/LayerNorm; mobile CPU cost not established | CPU model exists; device-specific cost not publicly established |
| Inference latency | Desktop native smoke test: 0.310 s for 1 s audio, 0.955 s for 5 s, 1.832 s for 10 s, 5.751 s for 30 s; not mobile evidence | No reproducible mobile latency evidence found for this exact use case |
| Offline support | Yes after model download; no server key or attestation | Yes after first verified download, but production access depends on Quran Lab keys, attestation, signed leases, and server policy |
| Microphone/audio requirements | Raw 16 kHz mono PCM, float32 `audio_signal [1,N]`, int64 `length [1]` | PCM input, configurable 8–48 kHz; 16 kHz recommended/default |
| Word-level comparison | CTC pieces can be joined into words; current decoder lacks confidence and timestamps, so a Dart port must retain frame spans | Token timing and confidence are exposed, but `decoded.words` are phoneme/unit groups, not canonical Arabic words |
| Arabic normalization | Existing AlNoor comparison normalization can be reused; avoid Tilawi’s aggressive phonetic folding for mistake detection | Requires a new canonical-Arabic-to-phoneme/unit representation and alignment layer |
| Real-world accuracy evidence | Author-reported 600 studio verses from three reciters; verse-identification and synthetic mutation results, not AlNoor’s multi-user phone metric set | Author-reported phoneme/tajweed results, including studio and phone subsets; not AlNoor’s word-level WER/false-correction metrics |
| Privacy | Fully local inference possible; model download is the only required network operation | Mandatory anonymous count/duration analytics; optional SDK-controlled recording-sharing prompt and direct uploads after consent |
| Safe model updates | AlNoor can verify SHA-256, download to a temp file, test-load, then atomically activate; recordings are untouched | SDK verifies signed manifests and updates itself; Quran Lab can reject access and remove the model on a later server contact |
| Primary blocker | No maintained Flutter API for arbitrary float-audio ONNX inference; mobile performance and confidence calibration unproven | Restrictive/revocable license, mandatory analytics, remote access dependencies, platform-floor increase, and no canonical Arabic word output |

## 5. Tilawi evidence

### 5.1 Model and code

- Repository: <https://github.com/Tilawi/quran-asr>
- Model: <https://huggingface.co/muhdur/tilawi-fastconformer-quran>
- Package: `@tilawi/quran-asr` 0.1.0, MIT.
- Base model: NVIDIA `stt_ar_fastconformer_hybrid_large_pcd_v1.0`, CC-BY-4.0.
- Tilawi model weights: CC-BY-4.0.
- Bundled Tanzil text in the upstream asset bundle: CC-BY-3.0. AlNoor does not need that bundle.

Verified model artifacts:

```text
fastconformer_full_mixed.onnx
  bytes:   88,307,366
  SHA-256: 4767182cd92975869f81a7e32700b14ca2b04e8dc97a15ff220a8697f4639488

vocab.json
  bytes:   21,062
  SHA-256: c55877f3bff8bc3aaefc160e8c2fb88cb349088d092513d40210ccfe535e671b
```

The ONNX graph was parsed directly:

```text
IR version: 8
Opsets: ai.onnx 17, com.microsoft 1
Nodes: 4,422
Inputs: audio_signal, length
Output: log_probs
MatMulNBits: 154
ConvInteger: 57
DynamicQuantizeLinear: 57
LayerNormalization: 85
Vocabulary: 1,025 pieces; blank ID 1024
```

Feature extraction is inside the graph. The app must supply raw 16 kHz mono float samples and the sample count.

### 5.2 Reported accuracy and its limits

The upstream evaluation reports 600 studio verses, 200 each from Mohamed Siddiq al-Minshawi, Mahmoud Khalil al-Husary, and Mishary Rashid Alafasy.

The checked-in result artifact reports:

```json
{
  "clips": 600,
  "clean": {
    "expectedWords": 7551,
    "correct": 7520,
    "apparentError": 13,
    "uncertain": 18,
    "unattempted": 0,
    "versesWithFalseAccusation": 9,
    "falseAccusationWordRatePct": 0.17,
    "versesWithFalseAccusationPct": 1.5,
    "correctPct": 99.59,
    "uncertainPct": 0.24
  },
  "substitution": {
    "trials": 599,
    "strict": 549,
    "lenient": 586,
    "collateral": 0,
    "strictPct": 91.65,
    "lenientPct": 97.83
  },
  "omission": {
    "trials": 596,
    "detected": 593,
    "collateral": 8,
    "detectedPct": 99.5
  },
  "insertion": {
    "trials": 599,
    "detected": 597,
    "collateral": 1,
    "detectedPct": 99.67
  }
}
```

These are **author-reported studio results**, not independent production validation. The upstream Node harness uses EveryAyah studio audio and ffmpeg. It does not measure AlNoor’s required real-phone WER, false-correction rate, missed-error rate, uncertain-result rate, or per-category accuracy across multiple users.

A source comment mentioning 7,628 expected words conflicts with the result artifact’s 7,551 and is not used here.

### 5.3 Unsafe defaults that must not be copied

The upstream judge is useful reference code, but several behaviors conflict with AlNoor’s requirements:

- An exact normalized text match returns confidence `1` without considering acoustic confidence.
- Its trust threshold is based on text similarity, fragment fit, margin, and minimum letters; it is not calibrated acoustic confidence.
- Phonetic normalization maps letters such as `ق→ك`, `ص→س`, and `ض→د`, which can hide genuine substitutions.
- Insertions are always treated as apparent errors regardless of recognized-token confidence.
- Repeated words and wrong ordering are not first-class result categories.
- The CTC decoder discards frame positions.
- Speech detection is exported but is not automatically invoked by `transcribeRaw`.
- Core one-shot inference has no automatic long-audio windowing.

AlNoor should port only the minimal CTC decoding behavior it needs, retain frame spans, and use its existing comparator and mastery rules.

### 5.4 Long-audio handling

The separate React Native wrapper uses:

```text
Single-pass threshold: 60 seconds
Inference window:     30 seconds
Overlap:               5 seconds
```

It stitches decoded text from overlapping windows. This bounds one-pass memory but does not solve alignment or confidence at window boundaries. AlNoor should start with 30-second windows and 5-second overlap, deduplicate overlapping recognized pieces using timing/alignment evidence, and return `Uncertain` when a boundary cannot be resolved safely.

## 6. ONNX Runtime feasibility

### 6.1 Rejected options

| Option | Finding |
|---|---|
| Flutter `onnxruntime` 1.4.1 | Pins ONNX Runtime 1.15.1. The exact 1.15.1 native runtime fails to register `com.microsoft:MatMulNBits`; reject unchanged. |
| Maven Central version assumption | A search API response reported 1.22.0 as latest, but direct Maven Central metadata confirms 1.25.1 and 1.32.0 exist. Use direct artifact/POM verification rather than the stale search index. |
| `flutter_edge_ai_onnx` 0.10.1 | Bundles current ORT, but its exported plain-ORT API accepts integer token IDs for embeddings, not arbitrary float audio tensors. `OrtFfiClient` is internal. Not a drop-in ASR runtime; iOS 15.1. |
| `onnx_runtime_dart` 0.10.7 | Executes the full graph and returns finite output, but is far too slow in the local benchmark. Reject for interactive recognition. |
| React Native wrapper | Demonstrates Android/iOS feasibility through ONNX Runtime, but React Native packages cannot be imported directly into Flutter. Use it as integration evidence only. |

### 6.2 Native runtime compatibility tests

Python ONNX Runtime 1.31.1 loaded and ran the exact Tilawi model.

Windows native runtime results:

| ONNX Runtime | Result |
|---|---|
| 1.15.1 | Fails: `MatMulNBits` is not registered |
| 1.16.3–1.23.2 | Fails: `ConvInteger(10)` |
| 1.24.4 | Loads successfully |
| 1.25.1 | Loads successfully |

This establishes 1.24.4 as the oldest tested working Windows version. It does **not** prove the Android or iOS binaries until the same model is run on devices.

### 6.3 Selected runtime artifacts

Use the same pinned version on both platforms for the proof of concept:

```text
Android: com.microsoft.onnxruntime:onnxruntime-android:1.25.1
iOS:     onnxruntime-objc 1.25.1
```

Verified Android AAR facts:

```text
AAR size:             43,116,617 bytes
Declared minSdk:      24
arm64-v8a runtime:    27,072,384 bytes
armeabi-v7a runtime:  19,255,048 bytes
x86 runtime:          32,674,464 bytes
x86_64 runtime:       32,864,824 bytes
License:              MIT
```

Use ABI splits or arm64-only packaging as appropriate; do not ship unnecessary x86 libraries in release builds.

Verified iOS pod facts:

```text
Pod:        onnxruntime-objc 1.25.1
License:    MIT
iOS floor:  15.1
Dependency: onnxruntime-c 1.25.1
Source:     https://download.onnxruntime.ai/pod-archive-onnxruntime-objc-1.25.1.zip
```

The iOS archive could not be downloaded in this environment because its host failed TLS principal-name validation. No TLS check was bypassed. iOS binary size therefore remains unmeasured.

### 6.4 Local benchmark

Desktop synthetic-silence smoke test, ONNX Runtime 1.31.1, two intra-op threads and one inter-op thread:

| Audio | Output shape | Latency |
|---|---|---|
| 1 s | `1×13×1025` | 0.310 s |
| 5 s | `1×63×1025` | 0.955 s |
| 10 s | `1×126×1025` | 1.832 s |
| 30 s | `1×376×1025` | 5.751 s |

Pure-Dart `onnx_runtime_dart` 0.10.7 on the same desktop:

| Audio | Load | Inference | Output |
|---|---|---|---|
| 1 s | 469 ms | 7,471 ms | `1×13×1025`, finite |
| 5 s | 408 ms | 36,709 ms | `1×63×1025`, finite |

These are runtime smoke tests, not accuracy evidence and not mobile performance measurements.

### 6.5 Proposed bridge boundary

The bridge should be deliberately small:

- Load one versioned model from app-private storage.
- Accept a PCM16 WAV file path or PCM samples plus sample count.
- Run inference on a native worker queue, never the Flutter UI thread.
- Return `log_probs`, time-step count, vocabulary size, and runtime/version diagnostics.
- Serialize access to the session and support cancellation/close.
- Start with CPU execution and a small fixed thread count.
- Disable ONNX Runtime telemetry.
- Do not enable NNAPI, XNNPACK, or CoreML until measured; unsupported operators can cause fallback or regressions.
- Treat native session resources as isolate-/platform-bound and close them deterministically.

## 7. Quran Lab evidence and blockers

### 7.1 Verified capabilities

- Flutter plugin: `quranlab_tajweedformer` 4.1.0.
- Native SDK: 4.0.5 on Android and Apple.
- Android: API 26+, arm64-v8a and armeabi-v7a; x86-64 emulator uses a development key.
- iOS: iOS 15+, Apple silicon, Xcode 16+, Swift Package Manager.
- Own-audio API accepts PCM through `session.push` or `session.pushInt16`.
- Output includes token IDs/names, frame timing, and token confidence.
- Model download is verified against signed manifests and resumes after interruption.
- Inference works offline after download.

### 7.2 Why its output is not canonical word recognition

The 38-token vocabulary represents phoneme/unit-like tokens. `TajweedDecoded.words` groups tokens separated by a word-bar token; it does not return canonical Arabic word strings.

Token confidence is derived from a sigmoid of the top-versus-runner-up CTC margin at the strongest frame. Word confidence is the lowest token confidence in the group. This is not a calibrated probability that the canonical word is correct.

`TajweedReference` is nullable, and current served-build documentation says `model.reference` is null. It cannot be AlNoor’s expected-text source.

A Quran Lab integration would therefore require a new canonical-Arabic-to-unit comparison representation, alignment, uncertainty mapping, and validation. That is substantial new scope, not a small adapter.

### 7.3 License and product constraints

The Quran-Lab No-Profit License 1.3 includes terms that require explicit product/legal acceptance:

- No charge for the work or a feature powered by it.
- No payment, subscription, paywall, trial, or advertising gate.
- Derivatives remain under NPL-1.3.
- No commercial license is available.
- The license is revocable; after termination, the work, outputs, and derivatives must be deleted within 14 days.
- Protected models may be used only through the official SDK/Core and may not be extracted, converted, rehosted, repackaged, or bundled.
- Usage reporting may not be circumvented or disabled.

AlNoor currently appears free and has no ads/IAP dependencies, but that is not a legal determination.

### 7.4 Privacy conflict

The SDK source states that anonymous analytics are always on in SDK 4.0 and only Quran Lab can disable them through signed configuration. They contain daily counts and durations, not audio, text, names, or device identifiers.

The SDK also controls an optional recording-sharing prompt. After explicit consent, recordings may upload directly to Quran Lab storage in the EU. AlNoor cannot globally disable the prompt.

This conflicts with repository website copy claiming no analytics SDK and with AlNoor’s current Hifz privacy copy. `session.reportRecited()` must not be called.

### 7.5 Accuracy evidence is out of scope

Quran Lab reports phoneme/tajweed metrics, including 1.23% phoneme error rate on correct studio recitation by 16 unseen reciters across 1,780 clips. Public leaderboard figures include studio and phone subsets.

Those results do not establish AlNoor’s required word-level WER, false-correction, missed-error, uncertain-result, or memorization-category metrics. Tajweed findings are not evidence for this phase’s non-Tajweed scope.

## 8. Audio input decision

### Recommended Phase B strategy

Use **16 kHz mono PCM16 WAV for new recordings**.

Reasons:

- `record` supports PCM16/WAV on Android and iOS.
- It matches the model input without a decoder or resampler.
- It avoids adding native AAC decode paths solely for recognition.
- It keeps all audio processing on-device.
- It is straightforward to verify in an accuracy harness.

Costs:

- PCM16 at 16 kHz is approximately 1.92 MB/minute, compared with approximately 0.72 MB/minute for the current 96 kbps AAC setting.
- `HifzRecordingFiles` currently allocates and accepts only `.m4a`; it must safely accept both `.m4a` and `.wav`.
- Recording-format metadata or file inspection is needed so legacy AAC is not mislabeled as PCM.
- Existing AAC recordings remain playable and manually evaluable. Automatic recognition must report that the legacy format is unsupported rather than fail silently.

### Rejected or deferred alternatives

- `audio_decode` does not support AAC and cannot solve legacy conversion.
- Native AAC decoding with Android `MediaCodec`/`MediaExtractor` and iOS `AVAssetReader` is feasible but adds platform-specific work and resampling risk. Defer unless legacy automatic recognition becomes a requirement.
- A recognition-only PCM sidecar avoids changing playback files but doubles storage for recognized takes and complicates lifecycle, deletion, and migration. Defer.

## 9. Confidence and comparison policy

The proof of concept must not manufacture confidence.

Required policy:

1. Preserve the raw recognized text for display.
2. Apply Arabic normalization only to a separate comparison representation.
3. Retain CTC frame spans for every recognized piece.
4. Derive provisional acoustic evidence from the log-probabilities, such as posterior mass, blank competition, and span coverage.
5. Treat those values as uncalibrated until measured against labeled recordings.
6. Use the existing comparator for omitted, added, substituted, repeated, and order categories.
7. Exclude low-confidence recognized tokens from definite differences.
8. Return `Uncertain` or no decision when evidence is insufficient.
9. Never convert uncertainty into a negative mastery evaluation.
10. Never let one automatic attempt permanently mark an ayah mastered.
11. Keep manual evaluation authoritative when explicitly supplied.
12. Do not use phonetic folding that can hide a real substitution.

Until calibration passes the Phase B accuracy gate, automatic results may be shown only as exploratory/uncertain and must not drive mastery or revision penalties.

## 10. Model delivery, privacy, and updates

Tilawi supports an AlNoor-controlled local model lifecycle:

- Explain the model’s purpose, approximate 88.3 MB download, runtime/storage overhead, and offline benefit before download.
- Download only the model and vocabulary over HTTPS; never upload audio or transcripts.
- Show progress, support resume, and explain interruption/retry.
- Verify SHA-256 before activation.
- Download to a temporary file, test-load it, then atomically activate it.
- Keep the previous working model until the replacement passes verification and initialization.
- Never delete or migrate user recordings as part of a model update.
- Report initialization failure without blocking manual recording, playback, or evaluation.
- Disable runtime telemetry and do not add audio/transcript analytics.

The app should not bundle the 88.3 MB model in the initial binary unless a later size analysis justifies it. A user-initiated download avoids imposing that storage on users who never enable recognition.

## 11. Phase B proof-of-concept exit gates

Phase B may begin only after this recommendation and its platform/audio decisions are approved.

The proof of concept must produce actual evidence for:

### Runtime

- Exact model SHA-256 and runtime versions.
- Successful load and inference on physical Android and iOS.
- Correct int64 length handling and dynamic audio shapes.
- Finite log-probabilities with expected shape.
- No Flutter UI jank during inference.
- Clean session close and repeated initialization.

### Performance

- Cold model load time.
- Inference latency for 1, 5, 10, and 30 seconds.
- Peak process memory, including native allocations.
- Storage before and after model installation.
- CPU/thread behavior.
- Battery impact over repeated takes.
- Behavior on a supported low-end device.

### Accuracy

- WER.
- False-correction rate.
- Missed-error rate.
- Uncertain-result rate.
- Per-category accuracy for omitted, substituted, added, repeated, and order errors.
- Separate reporting for synthetic fixtures, public/studio recordings, and real phone recordings.
- Real recordings from multiple users before any production-reliability claim.

### Safety

- No definite mistake from low-confidence recognition.
- No mastery reduction from uncertain results.
- No single automatic attempt permanently marks mastery.
- Manual evaluation remains authoritative.
- Canonical Uthmani text is unchanged.
- No audio or transcript leaves the device.
- Existing recordings survive model update and initialization failure.

## 12. Decision

**Proceed to a Tilawi Phase B proof of concept only after approval of:**

- ONNX Runtime 1.25.1 native bridge.
- iOS deployment target 15.1.
- New 16 kHz mono PCM16 WAV recordings with legacy AAC playback/manual evaluation preserved.
- Local, checksum-verified model download.
- Conservative frame-level confidence research with no mastery impact until calibrated.

**Do not proceed with Quran Lab for Phase 2** unless its NPL-1.3 terms, mandatory analytics, sharing behavior, remote access dependencies, platform floor, and canonical-word alignment work are explicitly accepted.

## 13. Sources

Primary sources checked on 2026-11-30:

- Tilawi repository: <https://github.com/Tilawi/quran-asr>
- Tilawi model card and files: <https://huggingface.co/muhdur/tilawi-fastconformer-quran>
- Tilawi React Native wrapper: <https://github.com/Tilawi/react-native-quran-asr>
- Quran Lab models: <https://quranlab.ai/models>
- Quran Lab Flutter plugin: <https://pub.dev/packages/quranlab_tajweedformer>
- ONNX Runtime installation: <https://onnxruntime.ai/docs/install/>
- ONNX Runtime Android 1.25.1 POM: <https://repo1.maven.org/maven2/com/microsoft/onnxruntime/onnxruntime-android/1.25.1/onnxruntime-android-1.25.1.pom>
- ONNX Runtime Android 1.32.0 POM: <https://repo1.maven.org/maven2/com/microsoft/onnxruntime/onnxruntime-android/1.32.0/onnxruntime-android-1.32.0.pom>
- ONNX Runtime Objective-C 1.25.1 podspec: <https://raw.githubusercontent.com/CocoaPods/Specs/9b8db965e2da1e46c9f985dbac3b87e31e6e16cc/Specs/8/2/b/onnxruntime-objc/1.25.1/onnxruntime-objc.podspec.json>
- Flutter ONNX Runtime plugin: <https://pub.dev/packages/onnxruntime>
- `flutter_edge_ai_onnx`: <https://pub.dev/packages/flutter_edge_ai_onnx>
- `onnx_runtime_dart`: <https://pub.dev/packages/onnx_runtime_dart>

Local source and artifact evidence:

- `lib/features/hifz/services/speech_recognition_service.dart`
- `lib/features/hifz/models/hifz_recitation.dart`
- `lib/features/hifz/services/hifz_recorder_service.dart`
- `lib/features/hifz/data/hifz_recording_files.dart`
- `lib/features/hifz/domain/quran_text_normalizer.dart`
- `lib/features/hifz/domain/quran_text_comparator.dart`
- `android/app/build.gradle.kts`
- `ios/Runner.xcodeproj/project.pbxproj`
- Verified `fastconformer_full_mixed.onnx` and `vocab.json` artifacts.
- Verified `onnxruntime-android-1.25.1.aar`.
- Local ONNX Runtime and pure-Dart benchmark probes.

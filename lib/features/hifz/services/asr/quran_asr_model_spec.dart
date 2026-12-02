/// Versioned identity and integrity metadata for the bundled/downloaded model.
///
/// These values are verified against the upstream Hugging Face `SHA256SUMS`
/// (fetched 2026-11-30). The model is CC-BY-4.0 and may be redistributed with
/// attribution; the canonical Quran text always comes from QuranService, never
/// from the model's bundled Tanzil `quran.json`.
class QuranAsrModelSpec {
  const QuranAsrModelSpec._();

  /// Human-facing model name.
  static const String name = 'Tilawi FastConformer (Quran recitation)';

  /// Upstream model repository.
  static const String modelRepo =
      'https://huggingface.co/muhdur/tilawi-fastconformer-quran';

  /// The exact model version identifier stored with every recognition result.
  static const String version = 'tilawi-fastconformer-quran-2026-11';

  /// ONNX model file name.
  static const String modelFileName = 'fastconformer_full_mixed.onnx';

  /// Vocabulary file name.
  static const String vocabFileName = 'vocab.json';

  /// Verified model byte size.
  static const int modelBytes = 88307366;

  /// Verified vocabulary byte size.
  static const int vocabBytes = 21062;

  /// Verified model SHA-256.
  static const String modelSha256 =
      '4767182cd92975869f81a7e32700b14ca2b04e8dc97a15ff220a8697f4639488';

  /// Verified vocabulary SHA-256.
  static const String vocabSha256 =
      'c55877f3bff8bc3aaefc160e8c2fb88cb349088d092513d40210ccfe535e671b';

  /// CTC blank token id.
  static const int blankId = 1024;

  /// Vocabulary size (pieces).
  static const int vocabSize = 1025;

  /// Model input sample rate (Hz).
  static const int sampleRate = 16000;

  /// Model input channels.
  static const int channels = 1;

  /// Approximate download size shown to the user (model + vocab).
  static const int downloadBytes = modelBytes + vocabBytes;

  /// License attribution text.
  static const String attribution =
      'Model weights CC-BY-4.0, fine-tuned by Muhammed Durakovic from NVIDIA '
      'stt_ar_fastconformer_hybrid_large_pcd_v1.0. Quran text in AlNoor comes '
      'from the app bundle, not the model.';
}
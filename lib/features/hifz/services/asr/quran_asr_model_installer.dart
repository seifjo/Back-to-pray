import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'quran_asr_model_spec.dart';

/// The progress of a model download.
class ModelDownloadProgress {
  const ModelDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
    required this.fileName,
  });

  final int receivedBytes;
  final int totalBytes;
  final String fileName;

  double get fraction => totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0.0, 1.0);
}

/// The outcome of a model install.
enum ModelInstallResult {
  /// Files downloaded, checksums verified, and installed atomically.
  installed,

  /// The model was already installed and verified.
  alreadyInstalled,

  /// A download was cancelled.
  cancelled,

  /// Integrity verification failed; nothing was installed.
  integrityFailed,

  /// Storage was insufficient.
  insufficientStorage,

  /// A network or IO error occurred.
  failed,
}

/// Downloads, verifies, and atomically installs the Quran ASR model.
///
/// The model is fetched over HTTPS from the upstream Hugging Face repository,
/// verified against the pinned SHA-256 checksums in [QuranAsrModelSpec], written
/// to a temporary file, and only then atomically activated. The user's private
/// recordings are never touched. No audio or transcript is ever uploaded.
class QuranAsrModelInstaller {
  QuranAsrModelInstaller({
    required Future<Directory> Function() directoryProvider,
    http.Client? httpClient,
  }) : _directoryProvider = directoryProvider,
       _http = httpClient ?? http.Client();

  final Future<Directory> Function() _directoryProvider;
  final http.Client _http;

  /// The app-private directory that holds the installed model.
  Future<Directory> _modelDir() async {
    final base = await _directoryProvider();
    final dir = Directory(p.join(base.path, 'quran_asr_model'));
    await dir.create(recursive: true);
    return dir;
  }

  /// The absolute path to the installed model file, or null if not installed.
  Future<String?> installedModelPath() async {
    final dir = await _modelDir();
    final modelFile = File(p.join(dir.path, QuranAsrModelSpec.modelFileName));
    final vocabFile = File(p.join(dir.path, QuranAsrModelSpec.vocabFileName));
    if (!await modelFile.exists() || !await vocabFile.exists()) return null;
    // Do not trust a partial/corrupt install: verify checksums before use.
    final ok = await verifyInstalled();
    return ok ? modelFile.path : null;
  }

  /// Verifies the installed model + vocab checksums.
  Future<bool> verifyInstalled() async {
    final dir = await _modelDir();
    final modelFile = File(p.join(dir.path, QuranAsrModelSpec.modelFileName));
    final vocabFile = File(p.join(dir.path, QuranAsrModelSpec.vocabFileName));
    if (!await modelFile.exists() || !await vocabFile.exists()) return false;
    final modelOk = await _sha256Matches(modelFile, QuranAsrModelSpec.modelSha256);
    final vocabOk = await _sha256Matches(vocabFile, QuranAsrModelSpec.vocabSha256);
    return modelOk && vocabOk;
  }

  /// Downloads and installs the model, reporting progress via [onProgress].
  ///
  /// [cancellation] can be used to cancel an in-flight download. Returns a
  /// [ModelInstallResult]; never throws for expected failures.
  Future<ModelInstallResult> install({
    void Function(ModelDownloadProgress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    try {
      final existing = await installedModelPath();
      if (existing != null) return ModelInstallResult.alreadyInstalled;

      final dir = await _modelDir();
      final tmpModel = File(p.join(dir.path, '${QuranAsrModelSpec.modelFileName}.part'));
      final tmpVocab = File(p.join(dir.path, '${QuranAsrModelSpec.vocabFileName}.part'));

      final modelDl = await _download(
        url: '${QuranAsrModelSpec.modelRepo}/resolve/main/${QuranAsrModelSpec.modelFileName}',
        dest: tmpModel,
        expectedBytes: QuranAsrModelSpec.modelBytes,
        fileName: QuranAsrModelSpec.modelFileName,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
      if (modelDl != ModelInstallResult.installed) {
        await _safeDelete(tmpModel);
        return modelDl;
      }

      final vocabDl = await _download(
        url: '${QuranAsrModelSpec.modelRepo}/resolve/main/${QuranAsrModelSpec.vocabFileName}',
        dest: tmpVocab,
        expectedBytes: QuranAsrModelSpec.vocabBytes,
        fileName: QuranAsrModelSpec.vocabFileName,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
      if (vocabDl != ModelInstallResult.installed) {
        await _safeDelete(tmpModel);
        await _safeDelete(tmpVocab);
        return vocabDl;
      }

      // Verify checksums on the downloaded temp files before activation.
      final modelOk = await _sha256Matches(tmpModel, QuranAsrModelSpec.modelSha256);
      final vocabOk = await _sha256Matches(tmpVocab, QuranAsrModelSpec.vocabSha256);
      if (!modelOk || !vocabOk) {
        await _safeDelete(tmpModel);
        await _safeDelete(tmpVocab);
        return ModelInstallResult.integrityFailed;
      }

      // Atomic activation: rename temp files to final names.
      final finalModel = File(p.join(dir.path, QuranAsrModelSpec.modelFileName));
      final finalVocab = File(p.join(dir.path, QuranAsrModelSpec.vocabFileName));
      await tmpModel.rename(finalModel.path);
      await tmpVocab.rename(finalVocab.path);
      return ModelInstallResult.installed;
    } on _InsufficientStorageException {
      return ModelInstallResult.insufficientStorage;
    } catch (_) {
      return ModelInstallResult.failed;
    }
  }

  Future<ModelInstallResult> _download({
    required String url,
    required File dest,
    required int expectedBytes,
    required String fileName,
    void Function(ModelDownloadProgress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() == true) return ModelInstallResult.cancelled;
    final request = http.Request('GET', Uri.parse(url));
    final response = await _http.send(request);
    if (response.statusCode != 200) {
      return ModelInstallResult.failed;
    }
    final sink = dest.openWrite();
    var received = 0;
    try {
      await response.stream.forEach((chunk) {
        if (isCancelled?.call() == true) {
          throw const _CancelledException();
        }
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(
          ModelDownloadProgress(
            receivedBytes: received,
            totalBytes: expectedBytes,
            fileName: fileName,
          ),
        );
      });
      await sink.flush();
      await sink.close();
    } on _CancelledException {
      await sink.close();
      return ModelInstallResult.cancelled;
    } catch (_) {
      await sink.close();
      return ModelInstallResult.failed;
    }

    if (received != expectedBytes) {
      // Size mismatch: treat as integrity failure, never activate.
      return ModelInstallResult.integrityFailed;
    }
    return ModelInstallResult.installed;
  }

  Future<bool> _sha256Matches(File file, String expected) async {
    if (!await file.exists()) return false;
    final bytes = await file.readAsBytes();
    final digest = sha256.convert(bytes).toString();
    return digest == expected;
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  void dispose() => _http.close();
}

class _CancelledException implements Exception {
  const _CancelledException();
}

class _InsufficientStorageException implements Exception {
  const _InsufficientStorageException();
}

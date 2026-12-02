import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class HifzRecordingFiles {
  HifzRecordingFiles({
    Future<Directory> Function()? directoryProvider,
    String? subdirectory,
  }) : _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory,
       _subdirectory = subdirectory ?? 'hifz_recordings';

  static final RegExp _safeId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

  /// File extensions accepted for private recordings.
  ///
  /// `.m4a` is the legacy AAC format; `.wav` is 16 kHz mono PCM16 used for
  /// on-device recognition. Both are accepted without weakening path safety.
  static const Set<String> _allowedExtensions = {'.m4a', '.wav'};

  final Future<Directory> Function() _directoryProvider;
  final String _subdirectory;

  Future<Directory> _directory() async {
    final documents = await _directoryProvider();
    final directory = Directory(p.join(documents.path, _subdirectory));
    await directory.create(recursive: true);
    return directory;
  }

  /// Allocates a private recording file for [recordingId] with [extension].
  ///
  /// Defaults to `.m4a` to preserve legacy behaviour. Pass `.wav` for PCM
  /// recognition recordings. Throws if the id is unsafe or already allocated.
  Future<File> allocate(String recordingId, {String extension = '.m4a'}) async {
    if (!_safeId.hasMatch(recordingId)) {
      throw ArgumentError.value(
        recordingId,
        'recordingId',
        'Unsafe recording ID',
      );
    }
    if (!_allowedExtensions.contains(extension)) {
      throw ArgumentError.value(
        extension,
        'extension',
        'Unsupported recording extension',
      );
    }
    final directory = await _directory();
    final file = File(p.join(directory.path, '$recordingId$extension'));
    if (await file.exists()) {
      throw ArgumentError.value(
        recordingId,
        'recordingId',
        'Already allocated',
      );
    }
    return file;
  }

  Future<File> resolve(String relativePath) async {
    if (relativePath.trim().isEmpty ||
        p.isAbsolute(relativePath) ||
        relativePath.contains('..') ||
        relativePath.contains('/') ||
        relativePath.contains(r'\') ||
        !_allowedExtensions.contains(p.extension(relativePath))) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Unsafe recording path',
      );
    }
    final directory = await _directory();
    final root = p.normalize(p.absolute(directory.path));
    final candidate = p.normalize(p.absolute(p.join(root, relativePath)));
    if (!p.isWithin(root, candidate) || p.equals(root, candidate)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Path escapes Hifz storage',
      );
    }
    if (!await File(candidate).exists()) return File(candidate);
    final resolved = await File(candidate).resolveSymbolicLinks();
    if (!p.isWithin(root, p.normalize(p.absolute(resolved)))) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Symlink escapes Hifz storage',
      );
    }
    return File(candidate);
  }

  Future<void> delete(String relativePath) async {
    File file;
    try {
      file = await resolve(relativePath);
    } on ArgumentError {
      rethrow;
    }
    if (await file.exists()) await file.delete();
  }

  Future<void> deleteAll() async {
    final directory = await _directory();
    if (await directory.exists()) await directory.delete(recursive: true);
    await directory.create(recursive: true);
  }
}

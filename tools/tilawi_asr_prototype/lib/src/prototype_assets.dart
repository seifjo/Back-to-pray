import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef AssetLoader = Future<ByteData> Function(String asset);
typedef CacheDirectoryLoader = Future<Directory> Function();

Future<ByteData> _loadAsset(String asset) => rootBundle.load(asset);
Future<Directory> _loadCacheDirectory() => getApplicationCacheDirectory();

class PrototypeAssets {
  PrototypeAssets({
    this.assetLoader = _loadAsset,
    this.cacheDirectoryLoader = _loadCacheDirectory,
  });

  final AssetLoader assetLoader;
  final CacheDirectoryLoader cacheDirectoryLoader;
  Future<File>? _modelMaterialization;

  static const modelSha256 =
      '4767182cd92975869f81a7e32700b14ca2b04e8dc97a15ff220a8697f4639488';
  static const vocabSha256 =
      'c55877f3bff8bc3aaefc160e8c2fb88cb349088d092513d40210ccfe535e671b';
  static const quranSha256 =
      '5a63b35c712ab4040b8d90f6b566219a9ddf5c43a9e40d823dd04a8c45b74a0e';

  Future<ByteData> _verifiedBytes(String asset, String expectedHash) async {
    final bytes = await assetLoader(asset);
    final actual = sha256.convert(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    if (actual.toString() != expectedHash) {
      throw StateError('SHA-256 mismatch for $asset');
    }
    return bytes;
  }

  Future<Map<String, dynamic>> loadVocab() async {
    final bytes = await _verifiedBytes('assets/data/vocab.json', vocabSha256);
    return jsonDecode(
      utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      ),
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> loadCanonicalQuran() async {
    final bytes = await _verifiedBytes('assets/data/uthmani.json', quranSha256);
    return jsonDecode(
      utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      ),
    ) as Map<String, dynamic>;
  }

  Future<File> materializeModel() =>
      _modelMaterialization ??= _materializeModel();

  Future<File> _materializeModel() async {
    final bytes = await _verifiedBytes(
      'assets/models/fastconformer_full_mixed.onnx',
      modelSha256,
    );
    final modelBytes = bytes.buffer.asUint8List(
      bytes.offsetInBytes,
      bytes.lengthInBytes,
    );
    final cache = await cacheDirectoryLoader();
    final file = File(p.join(cache.path, 'fastconformer_full_mixed.onnx'));
    if (await file.exists()) {
      final cachedBytes = await file.readAsBytes();
      if (sha256.convert(cachedBytes).toString() == modelSha256) {
        return file;
      }
    }
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsBytes(modelBytes, flush: true);
    await temporary.rename(file.path);
    return file;
  }
}

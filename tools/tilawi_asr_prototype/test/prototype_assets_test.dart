import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tilawi_asr_prototype/src/prototype_assets.dart';

void main() {
  late Directory cache;
  late Uint8List modelBytes;

  setUpAll(() async {
    modelBytes = await File('assets/models/fastconformer_full_mixed.onnx')
        .readAsBytes();
  });

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('tilawi-model-cache-');
  });

  tearDown(() async {
    await cache.delete(recursive: true);
  });

  test(
    'materializeModel verifies cache bytes and memoizes concurrent calls',
    () async {
      final target = File(p.join(cache.path, 'fastconformer_full_mixed.onnx'));
      final corrupted = Uint8List.fromList(modelBytes);
      corrupted[0] ^= 0xff;
      await target.writeAsBytes(corrupted, flush: true);

      var assetLoads = 0;
      final assets = PrototypeAssets(
        assetLoader: (_) async {
          assetLoads++;
          return ByteData.sublistView(modelBytes);
        },
        cacheDirectoryLoader: () async => cache,
      );

      final results = await Future.wait([
        assets.materializeModel(),
        assets.materializeModel(),
      ]);
      final repeated = await assets.materializeModel();

      expect(assetLoads, 1);
      expect(results.map((file) => file.path), everyElement(target.path));
      expect(repeated.path, target.path);
      expect(
        sha256.convert(await target.readAsBytes()).toString(),
        PrototypeAssets.modelSha256,
      );
      expect(File('${target.path}.tmp').existsSync(), isFalse);
    },
  );
}

import 'dart:io';

import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every catalog feature maps to an existing WebP asset', () {
    final used = <String>{};
    for (final feature in MoreFeaturesCatalog.features) {
      final path = feature.imageAsset;
      expect(path.startsWith('assets/feature_illustrations/'), isTrue);
      expect(path.endsWith('.webp'), isTrue);
      expect(used.add(path), isTrue, reason: 'duplicate asset $path');
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: 'missing $path for ${feature.id}');
      expect(file.lengthSync(), greaterThan(2 * 1024));
    }
    expect(MoreFeaturesCatalog.features.length, 19);
  });

  test('reference sheets and mapping doc are preserved', () {
    expect(
      File('assets/feature_illustrations/source/reference_sheet_01.jpg')
          .existsSync(),
      isTrue,
    );
    expect(
      File('assets/feature_illustrations/source/reference_sheet_02.jpg')
          .existsSync(),
      isTrue,
    );
    expect(
      File('assets/feature_illustrations/FEATURE_IMAGE_MAPPING.md').existsSync(),
      isTrue,
    );
  });

  test('no catalog feature still points at legacy jpg more thumbnails', () {
    for (final feature in MoreFeaturesCatalog.features) {
      expect(feature.imageAsset.contains('assets/images/more/'), isFalse);
      expect(feature.imageAsset.endsWith('.jpg'), isFalse);
    }
  });
}

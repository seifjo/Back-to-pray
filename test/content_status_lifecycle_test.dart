import 'package:back_to_prayer/models/knowledge/knowledge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only published is visible as verified', () {
    for (final status in ContentStatus.values) {
      expect(
        status.isVisibleAsVerified,
        status == ContentStatus.published,
      );
    }
  });

  test('parses extended lifecycle wire names', () {
    expect(
      ContentStatusX.parse('validation_required'),
      ContentStatus.validationRequired,
    );
    expect(
      ContentStatusX.parse('research_complete'),
      ContentStatus.researchComplete,
    );
    expect(ContentStatusX.parse('rejected'), ContentStatus.rejected);
    expect(ContentStatusX.parse('published').isVisibleAsVerified, isTrue);
  });

  test('ayah tafsir with validation_required is not published verified', () {
    const record = AyahTafsir(
      ayahId: '1:1',
      surahId: 1,
      ayahNumber: 1,
      available: true,
      status: ContentStatus.validationRequired,
      body: DualLayerText(
        classicalAr: 'نص',
        egyptianAr: 'شرح',
      ),
      sources: [SourceReference(sourceId: 'mukhtasar_ar')],
    );
    expect(record.isPublishedVerified, isFalse);
  });
}

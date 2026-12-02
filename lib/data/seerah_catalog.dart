/// Chronological Seerah period index for navigation only.
///
/// Titles structure reading order (lineage → farewell → final days).
/// Narratives ship only via published knowledge packs — never invented here.
class SeerahPeriodCatalogEntry {
  final String periodId;
  final int order;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;

  const SeerahPeriodCatalogEntry({
    required this.periodId,
    required this.order,
    required this.titleAr,
    required this.titleEn,
    this.subtitleAr = '',
    this.subtitleEn = '',
  });

  String title(bool english) => english ? titleEn : titleAr;

  String subtitle(bool english) => english ? subtitleEn : subtitleAr;
}

class SeerahCatalog {
  SeerahCatalog._();

  static const structureNoteEn =
      'Periods are a navigation outline of the Prophetic biography. '
      'Only published, source-backed chapters appear as verified content.';

  static const List<SeerahPeriodCatalogEntry> periods = [
    SeerahPeriodCatalogEntry(
      periodId: 'lineage',
      order: 1,
      titleAr: 'النسب والمقدمات',
      titleEn: 'Lineage and prelude',
      subtitleAr: 'سياق النسب قبل السيرة التفصيلية',
      subtitleEn: 'Ancestral context before detailed biography',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'birth_youth',
      order: 2,
      titleAr: 'الولادة والنشأة',
      titleEn: 'Birth and youth',
      subtitleAr: 'من الولادة إلى ما قبل البعثة',
      subtitleEn: 'From birth to before prophethood',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'pre_prophethood',
      order: 3,
      titleAr: 'الحياة في مكة قبل الوحي',
      titleEn: 'Makkah before revelation',
      subtitleAr: 'مرحلة ما قبل نزول الوحي',
      subtitleEn: 'Life before the start of revelation',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'revelation_begins',
      order: 4,
      titleAr: 'بداية الوحي',
      titleEn: 'Beginning of revelation',
      subtitleAr: 'نزول الوحي وبداية النبوة',
      subtitleEn: 'The start of prophethood',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'early_mission_makkah',
      order: 5,
      titleAr: 'الدعوة المكية المبكرة',
      titleEn: 'Early Makkan mission',
      subtitleAr: 'الدعوة في مكة في بداياتها',
      subtitleEn: 'Early calling in Makkah',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'hardship_boycott',
      order: 6,
      titleAr: 'الأذى والمقاطعة',
      titleEn: 'Hardship and boycott',
      subtitleAr: 'شدة الأذى وما يتعلق بالمقاطعة',
      subtitleEn: 'Persecution and related hardship',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'isra_miraj',
      order: 7,
      titleAr: 'الإسراء والمعراج',
      titleEn: 'Isra and Mi\'raj',
      subtitleAr: 'مرحلة الإسراء والمعراج في التسلسل',
      subtitleEn: 'Isra and Mi\'raj in the chronology',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'hijrah',
      order: 8,
      titleAr: 'الهجرة إلى المدينة',
      titleEn: 'Hijrah to Madinah',
      subtitleAr: 'الانتقال إلى المدينة',
      subtitleEn: 'Migration to Madinah',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'madinah_community',
      order: 9,
      titleAr: 'تأسيس مجتمع المدينة',
      titleEn: 'Building the Madinan community',
      subtitleAr: 'بناء المجتمع والدولة في المدينة',
      subtitleEn: 'Community foundations in Madinah',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'major_expeditions',
      order: 10,
      titleAr: 'الغزوات والمعارك الكبرى',
      titleEn: 'Major expeditions and battles',
      subtitleAr: 'المحطات الكبرى في الجهاد والدفاع',
      subtitleEn: 'Major defensive and expedition milestones',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'treaties_openings',
      order: 11,
      titleAr: 'المعاهدات والفتوح',
      titleEn: 'Treaties and openings',
      subtitleAr: 'صلح الحديبية وما تلاه من فتح',
      subtitleEn: 'Treaties and subsequent openings',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'conquest_aftermath',
      order: 12,
      titleAr: 'فتح مكة وما بعده',
      titleEn: 'Conquest of Makkah and aftermath',
      subtitleAr: 'فتح مكة وما ترتب عليه',
      subtitleEn: 'The conquest and what followed',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'farewell',
      order: 13,
      titleAr: 'حجة الوداع',
      titleEn: 'Farewell Hajj',
      subtitleAr: 'خطبة الوداع وحجة الوداع',
      subtitleEn: 'The Farewell Pilgrimage',
    ),
    SeerahPeriodCatalogEntry(
      periodId: 'final_days',
      order: 14,
      titleAr: 'المرض والوفاة',
      titleEn: 'Final illness and passing',
      subtitleAr: 'الأيام الأخيرة والوفاة',
      subtitleEn: 'Final days and passing',
    ),
  ];

  static const expectedPeriodCount = 14;

  static SeerahPeriodCatalogEntry? byId(String periodId) {
    for (final entry in periods) {
      if (entry.periodId == periodId) return entry;
    }
    return null;
  }
}

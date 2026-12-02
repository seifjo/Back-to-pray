/// Canonical index of the 25 prophets commonly taught as those named in the Quran.
///
/// Names and order are catalog metadata only — not published story content.
/// Relative chronology for some figures is traditional/educational, not asserted
/// as absolute historical sequencing.
class ProphetCatalogEntry {
  final String prophetId;
  final int orderIndex;
  final String nameAr;
  final String nameEn;
  final String honorificAr;
  final String honorificEn;
  final String chronologyCertaintyNote;

  const ProphetCatalogEntry({
    required this.prophetId,
    required this.orderIndex,
    required this.nameAr,
    required this.nameEn,
    this.honorificAr = 'عليه السلام',
    this.honorificEn = 'peace be upon him',
    this.chronologyCertaintyNote = '',
  });

  String name(bool english) => english ? nameEn : nameAr;

  String honorific(bool english) => english ? honorificEn : honorificAr;
}

class ProphetsCatalog {
  ProphetsCatalog._();

  static const chronologyDisclaimer =
      'Order follows a common educational listing of prophets named in the Quran. '
      'Exact relative chronology is not asserted for every figure.';

  static const List<ProphetCatalogEntry> all = [
    ProphetCatalogEntry(
      prophetId: 'adam',
      orderIndex: 1,
      nameAr: 'آدم',
      nameEn: 'Adam',
    ),
    ProphetCatalogEntry(
      prophetId: 'idris',
      orderIndex: 2,
      nameAr: 'إدريس',
      nameEn: 'Idris',
      chronologyCertaintyNote:
          'Relative placement among early prophets is traditional.',
    ),
    ProphetCatalogEntry(
      prophetId: 'nuh',
      orderIndex: 3,
      nameAr: 'نوح',
      nameEn: 'Nuh',
    ),
    ProphetCatalogEntry(
      prophetId: 'hud',
      orderIndex: 4,
      nameAr: 'هود',
      nameEn: 'Hud',
    ),
    ProphetCatalogEntry(
      prophetId: 'salih',
      orderIndex: 5,
      nameAr: 'صالح',
      nameEn: 'Salih',
    ),
    ProphetCatalogEntry(
      prophetId: 'ibrahim',
      orderIndex: 6,
      nameAr: 'إبراهيم',
      nameEn: 'Ibrahim',
    ),
    ProphetCatalogEntry(
      prophetId: 'lut',
      orderIndex: 7,
      nameAr: 'لوط',
      nameEn: 'Lut',
    ),
    ProphetCatalogEntry(
      prophetId: 'ismail',
      orderIndex: 8,
      nameAr: 'إسماعيل',
      nameEn: 'Ismail',
    ),
    ProphetCatalogEntry(
      prophetId: 'ishaq',
      orderIndex: 9,
      nameAr: 'إسحاق',
      nameEn: 'Ishaq',
    ),
    ProphetCatalogEntry(
      prophetId: 'yaqub',
      orderIndex: 10,
      nameAr: 'يعقوب',
      nameEn: 'Yaqub',
    ),
    ProphetCatalogEntry(
      prophetId: 'yusuf',
      orderIndex: 11,
      nameAr: 'يوسف',
      nameEn: 'Yusuf',
    ),
    ProphetCatalogEntry(
      prophetId: 'ayyub',
      orderIndex: 12,
      nameAr: 'أيوب',
      nameEn: 'Ayyub',
      chronologyCertaintyNote:
          'Relative placement vs. some contemporaries is traditional.',
    ),
    ProphetCatalogEntry(
      prophetId: 'shuayb',
      orderIndex: 13,
      nameAr: 'شعيب',
      nameEn: 'Shuayb',
    ),
    ProphetCatalogEntry(
      prophetId: 'musa',
      orderIndex: 14,
      nameAr: 'موسى',
      nameEn: 'Musa',
    ),
    ProphetCatalogEntry(
      prophetId: 'harun',
      orderIndex: 15,
      nameAr: 'هارون',
      nameEn: 'Harun',
    ),
    ProphetCatalogEntry(
      prophetId: 'dhul_kifl',
      orderIndex: 16,
      nameAr: 'ذو الكفل',
      nameEn: 'Dhul-Kifl',
      chronologyCertaintyNote:
          'Identification and placement are discussed among scholars.',
    ),
    ProphetCatalogEntry(
      prophetId: 'dawud',
      orderIndex: 17,
      nameAr: 'داود',
      nameEn: 'Dawud',
    ),
    ProphetCatalogEntry(
      prophetId: 'sulayman',
      orderIndex: 18,
      nameAr: 'سليمان',
      nameEn: 'Sulayman',
    ),
    ProphetCatalogEntry(
      prophetId: 'ilyas',
      orderIndex: 19,
      nameAr: 'إلياس',
      nameEn: 'Ilyas',
      chronologyCertaintyNote:
          'Relative placement among later prophets is traditional.',
    ),
    ProphetCatalogEntry(
      prophetId: 'al_yasa',
      orderIndex: 20,
      nameAr: 'اليسع',
      nameEn: 'Al-Yasa',
      chronologyCertaintyNote:
          'Relative placement among later prophets is traditional.',
    ),
    ProphetCatalogEntry(
      prophetId: 'yunus',
      orderIndex: 21,
      nameAr: 'يونس',
      nameEn: 'Yunus',
    ),
    ProphetCatalogEntry(
      prophetId: 'zakariya',
      orderIndex: 22,
      nameAr: 'زكريا',
      nameEn: 'Zakariya',
    ),
    ProphetCatalogEntry(
      prophetId: 'yahya',
      orderIndex: 23,
      nameAr: 'يحيى',
      nameEn: 'Yahya',
    ),
    ProphetCatalogEntry(
      prophetId: 'isa',
      orderIndex: 24,
      nameAr: 'عيسى',
      nameEn: 'Isa',
    ),
    ProphetCatalogEntry(
      prophetId: 'muhammad',
      orderIndex: 25,
      nameAr: 'محمد',
      nameEn: 'Muhammad',
      honorificAr: 'ﷺ',
      honorificEn: 'peace and blessings of Allah be upon him',
    ),
  ];

  static ProphetCatalogEntry? byId(String prophetId) {
    for (final entry in all) {
      if (entry.prophetId == prophetId) return entry;
    }
    return null;
  }

  static const expectedCount = 25;
}

import 'content_status.dart';

/// Citation / license metadata for a knowledge record.
class SourceReference {
  final String sourceId;
  final String nameAr;
  final String nameEn;
  final String authorAr;
  final String authorEn;
  final String workAr;
  final String workEn;
  final String? volume;
  final String? page;
  final String? url;
  final String licenseNote;
  final String? hadithCollection;
  final String? hadithNumber;
  final String? hadithGrade;
  final ContentStatus reviewerStatus;
  final String contentVersion;

  const SourceReference({
    required this.sourceId,
    this.nameAr = '',
    this.nameEn = '',
    this.authorAr = '',
    this.authorEn = '',
    this.workAr = '',
    this.workEn = '',
    this.volume,
    this.page,
    this.url,
    this.licenseNote = '',
    this.hadithCollection,
    this.hadithNumber,
    this.hadithGrade,
    this.reviewerStatus = ContentStatus.draft,
    this.contentVersion = '0.0.0',
  });

  String name(bool english) =>
      english || nameAr.isEmpty ? nameEn : nameAr;

  String author(bool english) =>
      english || authorAr.isEmpty ? authorEn : authorAr;

  String work(bool english) => english || workAr.isEmpty ? workEn : workAr;

  factory SourceReference.fromJson(Map<String, dynamic> json) {
    return SourceReference(
      sourceId: json['source_id']?.toString() ??
          json['sourceId']?.toString() ??
          '',
      nameAr: json['name_ar']?.toString() ?? json['nameAr']?.toString() ?? '',
      nameEn: json['name_en']?.toString() ?? json['nameEn']?.toString() ?? '',
      authorAr:
          json['author_ar']?.toString() ?? json['authorAr']?.toString() ?? '',
      authorEn:
          json['author_en']?.toString() ?? json['authorEn']?.toString() ?? '',
      workAr: json['work_ar']?.toString() ?? json['workAr']?.toString() ?? '',
      workEn: json['work_en']?.toString() ?? json['workEn']?.toString() ?? '',
      volume: json['volume']?.toString(),
      page: json['page']?.toString(),
      url: json['url']?.toString(),
      licenseNote: json['license_note']?.toString() ??
          json['licenseNote']?.toString() ??
          '',
      hadithCollection: json['hadith_collection']?.toString() ??
          json['hadithCollection']?.toString(),
      hadithNumber: json['hadith_number']?.toString() ??
          json['hadithNumber']?.toString(),
      hadithGrade: json['hadith_grade']?.toString() ??
          json['hadithGrade']?.toString(),
      reviewerStatus: ContentStatusX.parse(
        json['reviewer_status']?.toString() ??
            json['reviewerStatus']?.toString(),
      ),
      contentVersion: json['content_version']?.toString() ??
          json['contentVersion']?.toString() ??
          '0.0.0',
    );
  }

  Map<String, dynamic> toJson() => {
        'source_id': sourceId,
        'name_ar': nameAr,
        'name_en': nameEn,
        'author_ar': authorAr,
        'author_en': authorEn,
        'work_ar': workAr,
        'work_en': workEn,
        if (volume != null) 'volume': volume,
        if (page != null) 'page': page,
        if (url != null) 'url': url,
        'license_note': licenseNote,
        if (hadithCollection != null) 'hadith_collection': hadithCollection,
        if (hadithNumber != null) 'hadith_number': hadithNumber,
        if (hadithGrade != null) 'hadith_grade': hadithGrade,
        'reviewer_status': reviewerStatus.wireName,
        'content_version': contentVersion,
      };
}

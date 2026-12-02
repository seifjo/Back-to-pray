/// Editorial workflow for religious knowledge packs.
///
/// Only [published] may appear as verified religious content in the UI.
/// AI-assisted drafts must never jump to [approved] or [published].
enum ContentStatus {
  draft,
  researchComplete,
  validationRequired,
  inReview,
  approved,
  published,
  rejected,
}

extension ContentStatusX on ContentStatus {
  bool get isVisibleAsVerified => this == ContentStatus.published;

  bool get isEditableDraft =>
      this == ContentStatus.draft ||
      this == ContentStatus.researchComplete ||
      this == ContentStatus.validationRequired ||
      this == ContentStatus.inReview ||
      this == ContentStatus.rejected;

  String get wireName => switch (this) {
        ContentStatus.draft => 'draft',
        ContentStatus.researchComplete => 'research_complete',
        ContentStatus.validationRequired => 'validation_required',
        ContentStatus.inReview => 'in_review',
        ContentStatus.approved => 'approved',
        ContentStatus.published => 'published',
        ContentStatus.rejected => 'rejected',
      };

  static ContentStatus parse(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'draft':
        return ContentStatus.draft;
      case 'research_complete':
      case 'researchcomplete':
        return ContentStatus.researchComplete;
      case 'validation_required':
      case 'validationrequired':
        return ContentStatus.validationRequired;
      case 'in_review':
      case 'inreview':
        return ContentStatus.inReview;
      case 'approved':
        return ContentStatus.approved;
      case 'published':
        return ContentStatus.published;
      case 'rejected':
        return ContentStatus.rejected;
      default:
        return ContentStatus.draft;
    }
  }
}

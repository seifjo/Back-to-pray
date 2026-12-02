# CONTENT REVIEW GUIDE

## Who can approve

A qualified human reviewer (Islamic scholarship competence). AI cannot approve.

## Lifecycle (app wire names)

`draft` → `research_complete` → `validation_required` → `in_review` → `approved` → `published`  
or `rejected`

Only `published` appears as verified content in the app.

## Reviewer checklist (per ayah / chapter)

1. Open Quran Uthmani text for the ayah (app Quran reader).
2. Read classical Arabic layer against cited source(s).
3. Read Egyptian layer for fidelity (not slang distortion).
4. Check sources: real titles/authors/URLs; no invented pages/hadith numbers.
5. Asbab / hadith: present only if established; else keep empty.
6. Uncertainty / Isra'iliyyat / disputed IDs: must be flagged.
7. License note acceptable for redistribution.
8. Decision: `approved` or `rejected` with notes + reviewer id + date.

## Approval file template

Create `content_production/review/APPROVAL.json` only when ready:

```json
{
  "reviewer_id": "scholar_or_editor_id",
  "reviewer_name": "",
  "reviewed_at": "YYYY-MM-DD",
  "packs": [
    {
      "path": "content_production/drafts/tafsir/fatihah_ayah_draft.json",
      "decision": "approved",
      "notes": ""
    }
  ],
  "authorize_publish": false
}
```

Set `authorize_publish: true` only after legal + scholarly sign-off. Promotion scripts must refuse publish otherwise.

## In-app review UI

Not built yet. Current practical workflow: JSON drafts + this guide + checklist files under `content_production/review/`.

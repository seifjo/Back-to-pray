# Quran Memorization Assistant — Audio and Privacy

**Document date:** 2026-11-30  
**Primary sources:** `lib/features/hifz/data/hifz_recording_files.dart`, `lib/features/hifz/providers/hifz_recording_controller.dart`

## 1. Privacy model

Recitations are private user data.

The V1 feature is local-first:

- Audio is recorded only after the user starts recording.
- Audio is stored in app-private storage.
- Audio is not uploaded by the application.
- No hidden recognition or analytics upload exists.
- Private recordings do not enter the global reciter queue.

## 2. Storage location

Recording files are stored under the application documents directory in:

```text
hifz_recordings/
```

Files use the `.m4a` extension and an ID-based filename.

The repository stores metadata in SharedPreferences under `alnoor_hifz_state_v1`; audio bytes are not embedded in JSON.

## 3. Path safety

Recording IDs must match:

```text
^[A-Za-z0-9_-]{1,128}$
```

Path resolution rejects:

- Empty paths.
- Absolute paths.
- Windows drive paths.
- Parent traversal.
- Forward slashes.
- Backslashes.
- Non-`.m4a` extensions.
- Paths outside the Hifz recording root.
- Symlinks that resolve outside the recording root.

These checks protect both user data and the clear-all boundary.

## 4. Permission behavior

Microphone permission is checked when recording starts.

If permission is denied:

- Recording does not start.
- The controller exposes a permission-denied state.
- The UI must remain usable and explain how to proceed.
- No audio file is retained from a failed start.

Notification permission is separate and is requested only when Hifz reminders are enabled.

## 5. Recording lifecycle

The controller supports:

1. Select a valid canonical range.
2. Check microphone permission.
3. Pause global audio.
4. Allocate a private file.
5. Start recording.
6. Collect elapsed time and amplitude samples.
7. Pause or resume.
8. Stop and create metadata.
9. Persist metadata.
10. Play, evaluate, retry save, discard, or delete.

If starting fails, the allocated file is removed.

If saving metadata fails, the recording remains pending so the user can retry or discard it.

## 6. Playback isolation

Private playback uses `HifzRecordingPlaybackService`, separate from the global reciter player.

This ensures:

- Reciter queue state is not polluted by private recordings.
- Private playback controls do not control reciter audio.
- Reciter controls do not control private recordings.
- Recording can pause global audio before starting.

## 7. Deletion

Deleting a current recording is intended to:

1. Stop private playback.
2. Delete metadata through the provider.
3. Delete the private file.
4. Clear controller state.

Recording deletion removes metadata through the provider before deleting the private file. If file deletion fails, metadata is preserved so the user can retry instead of losing the only reference to the file.

Discarding an unsaved recording deletes its allocated file and clears pending state.

## 8. Clear-all

The confirmed clear-all flow is designed to:

1. Cancel Hifz reminder IDs `4700–4713`.
2. Delete the `hifz_recordings/` directory contents.
3. Clear only `alnoor_hifz_state_v1`.
4. Reset Hifz provider state.
5. Reset recording controller state.
6. Return the user to onboarding.

The settings screen implements this flow with explicit confirmation and refuses clear-all while a take is recording, paused, or stopping. A failed operation is surfaced without claiming success; the existing provider order is privacy-first rather than transactional across filesystem and preferences, so a repository failure after audio deletion can leave stale metadata until a retry.

Clear-all must not remove unrelated AlNoor storage, Quran assets, reciter data, or other feature data.

## 9. Notification privacy

Hifz notifications contain only generic localized reminder copy. They do not include:

- Recording filenames.
- Transcripts.
- Private notes.
- Evaluation details.
- Audio content.

## 10. Recognition privacy

V1 recognition is unavailable. The application does not:

- Upload audio.
- Create transcripts.
- Fabricate confidence.
- Treat missing transcription as a mistake.

A future recognition service requires a separate privacy review and explicit user consent before any audio leaves the device.

## 11. User controls

The feature must expose:

- Microphone permission status or actionable error.
- Recording playback and deletion.
- Pending-save retry and discard.
- Reminder enable/disable controls.
- Confirmed clear-all.
- Clear explanations of local storage and unavailable recognition.

The settings/privacy screen exposes these controls and explains local storage, unavailable recognition, microphone use only on user-started recording, no automatic upload, and no background processing.

## 12. Testing

Audio/privacy tests cover:

- Permission denial.
- Start failure cleanup.
- Pause/resume/stop.
- Waveform and elapsed updates.
- Private playback and failure states.
- Pending-save retry.
- Pending discard.
- Metadata persistence.
- File deletion.
- Unsafe path rejection.
- Clear-all scope.
- Separation from global reciter audio.

Final executed results are recorded in `TEST_PLAN.md` and `IMPLEMENTATION_REPORT.md`.

import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/services/speech_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v1 recognizer is explicitly unavailable', () async {
    final service = UnavailableSpeechRecognitionService();
    expect(
      await service.availability(),
      SpeechRecognitionAvailability.unavailable,
    );
  });

  test(
    'unavailable recognition returns no transcript, engine, or confidence',
    () async {
      final service = UnavailableSpeechRecognitionService();
      final recording = RecitationRecording(
        id: 'rec-1',
        surah: 112,
        startAyah: 1,
        endAyah: 4,
        durationMs: 10000,
        createdAt: DateTime(2026, 11, 29),
        relativePath: 'rec-1.m4a',
        evaluationStatus: HifzRecognitionStatus.unavailable,
      );
      final result = await service.transcribe(recording);
      expect(result.status, HifzRecognitionStatus.unavailable);
      expect(result.engine, isNull);
      expect(result.transcript, isNull);
      expect(result.uncertainRanges, isEmpty);
      expect(result.uncertainTokenIndexes, isEmpty);
      expect(result.toJson().containsKey('confidence'), isFalse);
    },
  );
}

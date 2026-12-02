import '../models/hifz_enums.dart';
import '../models/hifz_recitation.dart';
import 'package:uuid/uuid.dart';

enum SpeechRecognitionAvailability {
  available,
  unavailable,
  consentRequired,
  networkRequired,
  unsupported,
}

abstract class SpeechRecognitionService {
  Future<SpeechRecognitionAvailability> availability();
  Future<SpeechRecognitionResult> transcribe(RecitationRecording recording);
}

class UnavailableSpeechRecognitionService implements SpeechRecognitionService {
  UnavailableSpeechRecognitionService({String Function()? idFactory})
    : _idFactory = idFactory ?? (() => const Uuid().v4());

  final String Function() _idFactory;

  @override
  Future<SpeechRecognitionAvailability> availability() async =>
      SpeechRecognitionAvailability.unavailable;

  @override
  Future<SpeechRecognitionResult> transcribe(
    RecitationRecording recording,
  ) async {
    return SpeechRecognitionResult(
      id: _idFactory(),
      recordingId: recording.id,
      status: HifzRecognitionStatus.unavailable,
      createdAt: DateTime.now(),
    );
  }
}

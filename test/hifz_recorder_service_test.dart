import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

class _FakeAdapter implements HifzRecorderAdapter {
  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start(String path) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<Duration> stop() async => Duration.zero;

  @override
  Stream<Amplitude> get amplitudeStream => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

void main() {
  test('reports active recording duration across pause and resume', () async {
    var now = DateTime.utc(2026, 11, 29, 10);
    final service = RecordHifzRecorderService(
      adapter: _FakeAdapter(),
      clock: () => now,
    );

    await service.start('/private/recitation.m4a');
    now = now.add(const Duration(seconds: 5));
    await service.pause();
    now = now.add(const Duration(seconds: 20));
    await service.resume();
    now = now.add(const Duration(seconds: 7));

    await expectLater(service.stop(), completion(const Duration(seconds: 12)));
    await service.dispose();
  });

  test('maps adapter failures to private recorder exceptions', () async {
    final service = RecordHifzRecorderService(
      adapter: _FailingAdapter(),
      clock: DateTime.now,
    );
    await expectLater(service.start(''), throwsA(isA<HifzRecorderException>()));
    await service.dispose();
  });
}

class _FailingAdapter extends _FakeAdapter {
  @override
  Future<void> start(String path) async => throw StateError('platform failed');
}

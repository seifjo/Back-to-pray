import 'dart:async';
import 'dart:io';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_recording_controller.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_recitation_screen.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recording_playback_service.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('private recording controls save a reviewable recording', (
    tester,
  ) async {
    final repository = _MemoryRepository();
    await repository.save(
      (await repository.load()).copyWith(
        profile: const HifzProfile(onboardingCompleted: true),
      ),
    );
    final provider = HifzProvider(repository: repository);
    await provider.ready;
    addTearDown(provider.dispose);
    var id = 0;
    final controller = HifzRecordingController(
      recorder: _Recorder(),
      files: _Files(),
      playback: _Playback(),
      addRecording: provider.addRecording,
      deleteRecording: provider.deleteRecording,
      idFactory: () => 'rec-${id++}',
    );
    addTearDown(controller.dispose);
    const range = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: HifzRecitationScreen(
            initialRange: range,
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Audio stays in AlNoor private storage'),
      findsOneWidget,
    );
    await tester.tap(find.text('Start recording'));
    await tester.pump();
    expect(controller.isRecording, isTrue);
    await tester.tap(find.byKey(const Key('hifz-stop-recording')));
    await tester.pumpAndSettle();

    expect(controller.state, HifzRecorderState.ready);
    expect(controller.currentRecording, isNotNull);
    expect(provider.state.recordings, [controller.currentRecording]);
    expect(find.text('Review recitation'), findsOneWidget);
    expect(find.text('Evaluate manually'), findsOneWidget);
  });

  testWidgets('changed initial range synchronizes the shared controller', (
    tester,
  ) async {
    final provider = HifzProvider(repository: _MemoryRepository());
    await provider.ready;
    addTearDown(provider.dispose);
    final controller = HifzRecordingController(
      recorder: _Recorder(),
      files: _Files(),
      playback: _Playback(),
      addRecording: provider.addRecording,
      deleteRecording: provider.deleteRecording,
    );
    addTearDown(controller.dispose);
    const first = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );
    const second = QuranRange(
      start: QuranRef(surah: 112, ayah: 2),
      end: QuranRef(surah: 112, ayah: 2),
    );

    await tester.pumpWidget(_recitationApp(provider, controller, first));
    await tester.pumpAndSettle();
    expect(controller.selectedRange, first);

    await tester.pumpWidget(_recitationApp(provider, controller, second));
    await tester.pumpAndSettle();
    expect(controller.selectedRange, second);
  });

  testWidgets('changed initial range is ignored while recording', (
    tester,
  ) async {
    final provider = HifzProvider(repository: _MemoryRepository());
    await provider.ready;
    addTearDown(provider.dispose);
    final controller = HifzRecordingController(
      recorder: _Recorder(),
      files: _Files(),
      playback: _Playback(),
      addRecording: provider.addRecording,
      deleteRecording: provider.deleteRecording,
    );
    addTearDown(controller.dispose);
    const first = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );
    const second = QuranRange(
      start: QuranRef(surah: 112, ayah: 2),
      end: QuranRef(surah: 112, ayah: 2),
    );

    await tester.pumpWidget(_recitationApp(provider, controller, first));
    await tester.pumpAndSettle();
    await controller.start();
    await tester.pump();

    await tester.pumpWidget(_recitationApp(provider, controller, second));
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.selectedRange, first);
    expect(tester.takeException(), isNull);

    await _stop(tester, controller);
    await tester.pumpAndSettle();
  });
  testWidgets('mounting during an active take preserves its range', (
    tester,
  ) async {
    final provider = HifzProvider(repository: _MemoryRepository());
    await provider.ready;
    addTearDown(provider.dispose);
    final controller = HifzRecordingController(
      recorder: _Recorder(),
      files: _Files(),
      playback: _Playback(),
      addRecording: provider.addRecording,
      deleteRecording: provider.deleteRecording,
    );
    addTearDown(controller.dispose);
    const first = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );
    const second = QuranRange(
      start: QuranRef(surah: 112, ayah: 2),
      end: QuranRef(surah: 112, ayah: 2),
    );

    await controller.selectRange(first);
    await controller.start();

    await tester.pumpWidget(_recitationApp(provider, controller, second));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(controller.selectedRange, first);
    expect(controller.hasActiveTake, isTrue);

    await _stop(tester, controller);
    await tester.pump();
  });

  testWidgets('changed initial range is ignored while save is pending', (
    tester,
  ) async {
    final provider = HifzProvider(repository: _MemoryRepository());
    await provider.ready;
    addTearDown(provider.dispose);
    var failSave = true;
    final controller = HifzRecordingController(
      recorder: _Recorder(),
      files: _Files(),
      playback: _Playback(),
      addRecording: (recording) async {
        if (failSave) throw StateError('save failed');
        return recording;
      },
      deleteRecording: (_) async {},
    );
    addTearDown(controller.dispose);
    const first = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );
    const second = QuranRange(
      start: QuranRef(surah: 112, ayah: 2),
      end: QuranRef(surah: 112, ayah: 2),
    );

    await tester.pumpWidget(_recitationApp(provider, controller, first));
    await tester.pumpAndSettle();
    await controller.start();
    await _stop(tester, controller);
    await tester.pump();
    expect(controller.hasPendingRecording, isTrue);

    await tester.pumpWidget(_recitationApp(provider, controller, second));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(controller.selectedRange, first);
    expect(controller.hasPendingRecording, isTrue);
    failSave = false;
    await controller.retrySave();
    await tester.pumpAndSettle();
  });
}

Future<void> _stop(
  WidgetTester tester,
  HifzRecordingController controller,
) async {
  final stopping = controller.stop();
  await tester.pumpAndSettle();
  await stopping;
}

Widget _recitationApp(
  HifzProvider provider,
  HifzRecordingController controller,
  QuranRange range,
) {
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HifzRecitationScreen(initialRange: range, controller: controller),
    ),
  );
}

class _MemoryRepository extends HifzRepository {
  HifzState _state = HifzState();

  @override
  Future<HifzState> load() async => _state;

  @override
  Future<void> save(HifzState state) async {
    _state = state;
  }

  @override
  Future<void> clear() async {
    _state = HifzState();
  }
}

class _Recorder implements HifzRecorderService {
  final _amplitudes = StreamController<RecordingAmplitude>(
    sync: true,
    onCancel: () => SynchronousFuture<void>(null),
  );

  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start(String path) async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<Duration> stop() async => const Duration(seconds: 3);
  @override
  Stream<RecordingAmplitude> get amplitudeStream => _amplitudes.stream;
  @override
  Future<void> dispose() async {}
}

class _Files extends HifzRecordingFiles {
  _Files() : super(directoryProvider: () async => Directory.systemTemp);

  @override
  Future<File> allocate(String recordingId) async => File('$recordingId.m4a');

  @override
  Future<File> resolve(String relativePath) async => File(relativePath);

  @override
  Future<void> delete(String relativePath) async {}
}

class _Playback implements HifzRecordingPlaybackService {
  final _positions = StreamController<Duration>(
    sync: true,
    onCancel: () => SynchronousFuture<void>(null),
  );
  final _durations = StreamController<Duration?>(
    sync: true,
    onCancel: () => SynchronousFuture<void>(null),
  );

  @override
  Future<void> load(File file) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> stop() async {}
  @override
  Stream<Duration> get positionStream => _positions.stream;
  @override
  Stream<Duration?> get durationStream => _durations.stream;
  @override
  Future<void> dispose() async {}
}

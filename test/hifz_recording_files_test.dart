import 'dart:io';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late HifzRecordingFiles files;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('alnoor_hifz_files_');
    files = HifzRecordingFiles(directoryProvider: () async => root);
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  test(
    'allocated private recording resolves and deletes idempotently',
    () async {
      final file = await files.allocate('recording-1');
      expect(await file.exists(), isFalse);

      await file.writeAsBytes([1, 2, 3]);
      expect((await files.resolve('recording-1.m4a')).path, file.path);
      await files.delete('recording-1.m4a');
      await files.delete('recording-1.m4a');
      expect(await file.exists(), isFalse);
    },
  );

  test('rejects traversal, absolute paths, and non-recording files', () async {
    for (final path in [
      '../escape.m4a',
      r'..\escape.m4a',
      '/escape.m4a',
      'C:\\escape.m4a',
      'recording.wav',
      'folder/recording.m4a',
    ]) {
      await expectLater(files.resolve(path), throwsArgumentError);
    }
  });

  test('rejects duplicate allocation', () async {
    final file = await files.allocate('same-id');
    await file.writeAsBytes([1]);
    await expectLater(files.allocate('same-id'), throwsArgumentError);
  });

  test('clear removes every recording and keeps private directory', () async {
    final first = await files.allocate('first');
    final second = await files.allocate('second');
    await first.writeAsBytes([1]);
    await second.writeAsBytes([2]);

    await files.deleteAll();

    expect(await first.exists(), isFalse);
    expect(await second.exists(), isFalse);
    expect(await Directory('${root.path}/hifz_recordings').exists(), isTrue);
  });
}

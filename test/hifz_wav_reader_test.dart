import 'dart:typed_data';

import 'package:back_to_prayer/features/hifz/services/asr/wav_reader.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a 16-bit PCM mono WAV byte buffer from [samples] (in [-1, 1]).
List<int> _buildWav(List<double> samples, {int sampleRate = 16000}) {
  final data = BytesBuilder();
  for (final s in samples) {
    final v = (s * 32767).round().clamp(-32768, 32767);
    final unsigned = v & 0xFFFF;
    data.addByte(unsigned & 0xFF);
    data.addByte((unsigned >> 8) & 0xFF);
  }
  final dataBytes = data.toBytes();
  final out = BytesBuilder();
  void str(String s) => out.add(s.codeUnits);
  void int32(int v) {
    out.addByte(v & 0xFF);
    out.addByte((v >> 8) & 0xFF);
    out.addByte((v >> 16) & 0xFF);
    out.addByte((v >> 24) & 0xFF);
  }

  void int16(int v) {
    out.addByte(v & 0xFF);
    out.addByte((v >> 8) & 0xFF);
  }

  str('RIFF');
  int32(36 + dataBytes.length);
  str('WAVE');
  str('fmt ');
  int32(16);
  int16(1); // PCM
  int16(1); // mono
  int32(sampleRate);
  int32(sampleRate * 2); // byte rate
  int16(2); // block align
  int16(16); // bits
  str('data');
  int32(dataBytes.length);
  out.add(dataBytes);
  return out.toBytes();
}

void main() {
  const reader = WavReader();

  test('parses a 16-bit mono WAV into normalized float samples', () {
    final wav = _buildWav([0.0, 0.5, -0.5, 1.0]);
    final clip = reader.parse(wav);
    expect(clip.sampleRate, 16000);
    expect(clip.sampleCount, 4);
    expect(clip.samples[0], closeTo(0.0, 0.001));
    expect(clip.samples[1], closeTo(0.5, 0.001));
    expect(clip.samples[2], closeTo(-0.5, 0.001));
    expect(clip.samples[3], closeTo(1.0, 0.001));
  });

  test('durationMs is derived from sample count and rate', () {
    final wav = _buildWav(List.filled(16000, 0.0));
    final clip = reader.parse(wav);
    expect(clip.durationMs, 1000);
  });

  test('rejects non-RIFF data', () {
    expect(
      () => reader.parse(List<int>.filled(64, 0)),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects unsupported bit depth', () {
    final wav = _buildWav([0.1, 0.2]);
    // Corrupt the bits-per-sample field to 8.
    wav[34] = 8;
    wav[35] = 0;
    expect(
      () => reader.parse(wav),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('bit depth'),
        ),
      ),
    );
  });

  test('downmixes stereo to mono', () {
    // Build a stereo WAV manually.
    final data = BytesBuilder();
    for (final pair in [[0.5, -0.5], [1.0, 0.0]]) {
      for (final s in pair) {
        final v = ((s as double) * 32767).round() & 0xFFFF;
        data.addByte(v & 0xFF);
        data.addByte((v >> 8) & 0xFF);
      }
    }
    final dataBytes = data.toBytes();
    final out = BytesBuilder();
    void str(String s) => out.add(s.codeUnits);
    void int32(int v) {
      out.addByte(v & 0xFF);
      out.addByte((v >> 8) & 0xFF);
      out.addByte((v >> 16) & 0xFF);
      out.addByte((v >> 24) & 0xFF);
    }

    void int16(int v) {
      out.addByte(v & 0xFF);
      out.addByte((v >> 8) & 0xFF);
    }

    str('RIFF');
    int32(36 + dataBytes.length);
    str('WAVE');
    str('fmt ');
    int32(16);
    int16(1);
    int16(2); // stereo
    int32(16000);
    int32(16000 * 4);
    int16(4);
    int16(16);
    str('data');
    int32(dataBytes.length);
    out.add(dataBytes);

    final clip = reader.parse(out.toBytes());
    expect(clip.sampleCount, 2);
    expect(clip.samples[0], closeTo(0.0, 0.001));
    expect(clip.samples[1], closeTo(0.5, 0.001));
  });

  test('a real float32 list is produced', () {
    final clip = reader.parse(_buildWav([0.1]));
    expect(clip.samples, isA<Float32List>());
  });
}
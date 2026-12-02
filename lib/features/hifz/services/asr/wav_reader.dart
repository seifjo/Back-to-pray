import 'dart:io';
import 'dart:typed_data';

/// A decoded mono PCM WAV clip ready for recognition.
class PcmClip {
  const PcmClip({
    required this.samples,
    required this.sampleRate,
    required this.sampleCount,
  });

  /// Float32 samples in [-1, 1], mono.
  final Float32List samples;
  final int sampleRate;
  final int sampleCount;

  int get durationMs => sampleRate <= 0 ? 0 : (sampleCount * 1000) ~/ sampleRate;
}

/// Reads 16-bit PCM WAV files into normalized float32 mono samples.
///
/// This is the non-destructive preprocessing boundary: it only *reads* the
/// user's original recording and produces an in-memory float clip for the model.
/// The original file is never modified or deleted here.
class WavReader {
  const WavReader();

  /// Reads [file] and returns a mono float32 clip.
  ///
  /// Throws [FormatException] when the file is not a supported PCM WAV. Only
  /// 16-bit PCM (format 1) mono or stereo is supported; stereo is downmixed.
  PcmClip read(File file) {
    final bytes = file.readAsBytesSync();
    return parse(bytes);
  }

  /// Parses WAV [bytes] into a mono float32 clip.
  PcmClip parse(List<int> bytes) {
    if (bytes.length < 44) {
      throw const FormatException('WAV file is too short.');
    }
    final riff = String.fromCharCodes(bytes.sublist(0, 4));
    final wave = String.fromCharCodes(bytes.sublist(8, 12));
    if (riff != 'RIFF' || wave != 'WAVE') {
      throw const FormatException('Not a RIFF/WAVE file.');
    }

    var offset = 12;
    var audioFormat = 0;
    var channels = 0;
    var sampleRate = 0;
    var bitsPerSample = 0;
    List<int>? dataBytes;

    while (offset + 8 <= bytes.length) {
      final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final chunkSize = _readInt32LE(bytes, offset + 4);
      final body = offset + 8;
      if (chunkId == 'fmt ') {
        audioFormat = _readInt16LE(bytes, body);
        channels = _readInt16LE(bytes, body + 2);
        sampleRate = _readInt32LE(bytes, body + 4);
        bitsPerSample = _readInt16LE(bytes, body + 14);
      } else if (chunkId == 'data') {
        final end = (body + chunkSize).clamp(0, bytes.length);
        dataBytes = bytes.sublist(body, end);
        break;
      }
      offset = body + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }

    if (audioFormat != 1) {
      throw FormatException('Unsupported WAV format $audioFormat (need PCM).');
    }
    if (bitsPerSample != 16) {
      throw FormatException(
        'Unsupported WAV bit depth $bitsPerSample (need 16).',
      );
    }
    if (channels < 1 || sampleRate < 1) {
      throw const FormatException('Invalid WAV channel/sample-rate header.');
    }
    final data = dataBytes;
    if (data == null || data.isEmpty) {
      throw const FormatException('WAV has no data chunk.');
    }

    final frameBytes = 2 * channels;
    final frameCount = data.length ~/ frameBytes;
    final samples = Float32List(frameCount);
    for (var frame = 0; frame < frameCount; frame++) {
      final base = frame * frameBytes;
      var sum = 0;
      for (var c = 0; c < channels; c++) {
        sum += _readInt16LE(data, base + c * 2);
      }
      final mono = sum / channels;
      samples[frame] = (mono / 32768.0).clamp(-1.0, 1.0).toDouble();
    }

    return PcmClip(
      samples: samples,
      sampleRate: sampleRate,
      sampleCount: frameCount,
    );
  }

  int _readInt16LE(List<int> bytes, int offset) {
    final lo = bytes[offset];
    final hi = bytes[offset + 1];
    var value = (hi << 8) | lo;
    if (value & 0x8000 != 0) value -= 0x10000;
    return value;
  }

  int _readInt32LE(List<int> bytes, int offset) {
    return (bytes[offset] |
        (bytes[offset + 1] << 8) |
        (bytes[offset + 2] << 16) |
        (bytes[offset + 3] << 24)) &
        0x7FFFFFFF;
  }
}
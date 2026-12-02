import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'src/asr_bridge.dart';
import 'src/batch_runner.dart';
import 'src/canonical_quran.dart';
import 'src/ctc_decoder.dart';
import 'src/evaluation.dart';
import 'src/prototype_assets.dart';

void main() => runApp(const PrototypeApp());

class PrototypeApp extends StatelessWidget {
  const PrototypeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tilawi ASR Phase B',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const PrototypeHomePage(),
    );
  }
}

class PrototypeHomePage extends StatefulWidget {
  const PrototypeHomePage({super.key});

  @override
  State<PrototypeHomePage> createState() => _PrototypeHomePageState();
}

class _PrototypeHomePageState extends State<PrototypeHomePage> {
  final _assets = PrototypeAssets();
  final _bridge = AsrBridge();
  final _recorder = AudioRecorder();
  final _surahController = TextEditingController(text: '1');
  final _ayahController = TextEditingController(text: '1');
  final _fixtureController = TextEditingController(
    text: '/sdcard/Android/data/com.alnoor.tilawi_asr_prototype/files/fixture.wav',
  );

  CtcDecoder? _decoder;
  CanonicalQuran? _quran;
  File? _modelFile;
  NativeLoadResult? _loadResult;
  Directory? _externalDirectory;
  Timer? _recordingTimer;
  DateTime? _recordingStartedAt;
  String _status = 'Initializing verified assets…';
  String _transcript = '';
  String _canonicalText = '';
  String _metrics = '';
  TranscriptEvaluation? _evaluation;
  bool _busy = false;
  bool _recording = false;
  bool _batchRunning = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final vocab = await _assets.loadVocab();
      final quran = await _assets.loadCanonicalQuran();
      final external = await getExternalStorageDirectory();
      if (!mounted) return;
      setState(() {
        _decoder = CtcDecoder(vocab);
        _quran = CanonicalQuran(quran);
        _externalDirectory = external;
        _status = 'Verified assets ready. Load the model to begin.';
      });
      final manifest = File(
        p.join(external?.path ?? '', 'batch_manifest.json'),
      );
      if (external != null && await manifest.exists()) {
        await _runBatch();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Initialization failed: $error');
    }
  }

  Future<void> _ensureModelLoaded() async {
    if (_modelFile != null) return;
    final model = await _assets.materializeModel();
    final result = await _bridge.loadModel(model);
    if (!mounted) return;
    setState(() {
      _modelFile = model;
      _loadResult = result;
    });
  }

  Future<void> _loadModel() async {
    setState(() {
      _busy = true;
      _status = 'Verifying and loading the ONNX model…';
    });
    try {
      await _ensureModelLoaded();
      if (!mounted) return;
      setState(() {
        _status =
            'Model loaded with ONNX Runtime ${_loadResult?.ortVersion} in '
            '${_loadResult?.loadMs} ms.';
        _metrics =
            'Load: ${_loadResult?.loadMs} ms\n'
            'PSS before load: ${_loadResult?.memoryBeforePssKb} KB\n'
            'PSS after load: ${_loadResult?.memoryAfterLoadPssKb} KB';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Model load failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startRecording() async {
    setState(() {
      _busy = true;
      _status = 'Requesting microphone permission…';
    });
    try {
      await _ensureModelLoaded();
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) throw StateError('Microphone permission was denied');
      final directory = await getTemporaryDirectory();
      final path = p.join(
        directory.path,
        'prototype_${DateTime.now().millisecondsSinceEpoch}.wav',
      );
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          bitRate: 256000,
          noiseSuppress: false,
          audioInterruption: AudioInterruptionMode.pause,
        ),
        path: path,
      );
      if (!mounted) return;
      _recordingStartedAt = DateTime.now();
      setState(() {
        _recording = true;
        _status = 'Recording 16 kHz mono PCM16. Maximum 30 seconds.';
      });
      _recordingTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        final startedAt = _recordingStartedAt;
        if (startedAt == null) return;
        final elapsed = DateTime.now().difference(startedAt);
        if (elapsed >= const Duration(seconds: 30)) {
          if (!_busy && _recording) _stopAndRecognize();
        } else if (mounted) {
          setState(() {});
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Recording failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopAndRecognize() async {
    if (!_recording || _busy) return;
    _recordingTimer?.cancel();
    setState(() {
      _recording = false;
      _busy = true;
      _status = 'Finalizing WAV and running on-device inference…';
    });
    try {
      final path = await _recorder.stop();
      if (path == null) throw StateError('Recorder returned no file path');
      final wav = File(path);
      try {
        await _recognizeFile(wav);
      } finally {
        if (await wav.exists()) await wav.delete();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Recognition failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recognizeFile(File wav) async {
    final decoder = _decoder;
    final quran = _quran;
    if (decoder == null || quran == null) {
      throw StateError('Verified assets are not ready');
    }
    await _ensureModelLoaded();
    final native = await _bridge.runWav(wav);
    if (!native.finite) throw StateError('Model produced non-finite output');
    final recognition = decoder.decode(
      native.logProbs,
      timeSteps: native.timeSteps,
      vocabSize: native.vocabSize,
    );
    final surah = int.parse(_surahController.text);
    final ayah = int.parse(_ayahController.text);
    final canonicalText = quran.text(surah, ayah);
    final uncertainWordIndexes = recognition.words
        .asMap()
        .entries
        .where((entry) => entry.value.uncertain)
        .map((entry) => entry.key)
        .toList(growable: false);
    final evaluation = evaluateTranscript(
      canonicalText: canonicalText,
      transcript: recognition.transcript,
      uncertainWordIndexes: uncertainWordIndexes,
    );
    final result = <String, dynamic>{
      'recordedAt': DateTime.now().toUtc().toIso8601String(),
      'wavPath': wav.path,
      'surah': surah,
      'ayah': ayah,
      'transcript': recognition.transcript,
      'canonicalText': canonicalText,
      'wordErrorRate': evaluation.wordErrorRate,
      'rawEditDistance': evaluation.rawEditDistance,
      'expectedWordCount': evaluation.expectedWordCount,
      'recognizedWordCount': evaluation.recognizedWordCount,
      'uncertainWordIndexes': evaluation.uncertainWordIndexes,
      'differences': evaluation.differences
          .map(
            (difference) => {
              'type': difference.type.name,
              'expectedIndex': difference.expectedIndex,
              'recognizedIndex': difference.recognizedIndex,
              'expectedWord': difference.expectedWord,
              'recognizedWord': difference.recognizedWord,
            },
          )
          .toList(growable: false),
      'native': {
        'shape': native.shape,
        'inferenceMs': native.inferenceMs,
        'processCpuMs': native.processCpuMs,
        'cpuPercent': native.cpuPercent,
        'endToEndMs': native.endToEndMs,
        'memoryBeforePssKb': native.memoryBeforePssKb,
        'memoryAfterPssKb': native.memoryAfterPssKb,
        'sampleCount': native.sampleCount,
        'durationMs': native.durationMs,
      },
    };
    final external = _externalDirectory;
    if (external != null) {
      final output = File(p.join(external.path, 'last_recognition.json'));
      final temporary = File('${output.path}.tmp');
      await temporary.writeAsString(jsonEncode(result), flush: true);
      await temporary.rename(output.path);
    }
    if (!mounted) return;
    setState(() {
      _transcript = recognition.transcript;
      _canonicalText = canonicalText;
      _evaluation = evaluation;
      _metrics =
          'ORT inference: ${native.inferenceMs} ms\n'
          'End-to-end native: ${native.endToEndMs} ms\n'
          'Process CPU during ORT inference: ${native.processCpuMs} ms '
          '(${native.cpuPercent.toStringAsFixed(1)}%)\n'
          'PSS: ${native.memoryBeforePssKb} → ${native.memoryAfterPssKb} KB\n'
          'Output: ${native.shape.join(' × ')}\n'
          'Normalized orthographic WER (text only): '
          '${(evaluation.wordErrorRate * 100).toStringAsFixed(2)}%';
      _status = 'Recognition complete. Differences are review evidence only.';
    });
  }

  Future<void> _recognizeFixture() async {
    setState(() {
      _busy = true;
      _status = 'Running inference on the selected WAV…';
    });
    try {
      await _recognizeFile(File(_fixtureController.text));
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Fixture recognition failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runBatch() async {
    final external = _externalDirectory;
    final decoder = _decoder;
    final quran = _quran;
    if (external == null || decoder == null || quran == null || _batchRunning) {
      return;
    }
    setState(() {
      _batchRunning = true;
      _busy = true;
      _status = 'Batch validation starting…';
    });
    try {
      await _ensureModelLoaded();
      final runner = BatchRunner(
        externalDirectory: external,
        decoder: decoder,
        quran: quran,
        inference: _bridge.runWav,
      );
      final output = await runner.runIfPresent(
        onProgress: (completed, total, id) {
          if (!mounted) return;
          setState(() => _status = 'Batch $completed/$total: $id');
        },
      );
      if (!mounted) return;
      setState(() {
        _status = output == null
            ? 'No batch manifest found.'
            : 'Batch complete: ${output.path}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Batch validation failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          _batchRunning = false;
          _busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _recorder.dispose();
    _bridge.close();
    _surahController.dispose();
    _ayahController.dispose();
    _fixtureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = _recordingStartedAt == null
        ? Duration.zero
        : DateTime.now().difference(_recordingStartedAt!);
    return Scaffold(
      appBar: AppBar(title: const Text('Tilawi ASR Phase B')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_status, style: Theme.of(context).textTheme.titleMedium),
                  if (_busy) const LinearProgressIndicator(),
                  if (_recording)
                    Text(
                      'Recording ${elapsed.inSeconds}s / 30s',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                ],
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: _busy || _recording ? null : _loadModel,
                child: const Text('Load model'),
              ),
              FilledButton.tonalIcon(
                onPressed: _busy
                    ? null
                    : (_recording ? _stopAndRecognize : _startRecording),
                icon: Icon(_recording ? Icons.stop : Icons.mic),
                label: Text(
                  _recording ? 'Stop & recognize' : 'Start recording',
                ),
              ),
              OutlinedButton(
                onPressed: _busy || _recording ? null : _recognizeFixture,
                child: const Text('Recognize fixture'),
              ),
              OutlinedButton(
                onPressed: _busy || _recording ? null : _runBatch,
                child: const Text('Run batch'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _fixtureController,
            enabled: !_busy && !_recording,
            decoration: const InputDecoration(
              labelText: 'WAV fixture path',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _surahController,
                  enabled: !_busy && !_recording,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Surah'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _ayahController,
                  enabled: !_busy && !_recording,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Ayah'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ResultSection(
            title: 'Transcript',
            body: _transcript.isEmpty ? '—' : _transcript,
          ),
          _ResultSection(
            title: 'Canonical text',
            body: _canonicalText.isEmpty ? '—' : _canonicalText,
          ),
          if (_evaluation != null)
            _ResultSection(
              title: 'Provisional differences',
              body: _evaluation!.hasNoTranscript
                  ? 'Inconclusive: no recognized words.'
                  : _evaluation!.differences.isEmpty
                  ? 'No text differences detected. Recognition confidence is not calibrated.'
                  : _evaluation!.differences
                        .map((difference) {
                          final expected = difference.expectedWord ?? '—';
                          final recognized = difference.recognizedWord ?? '—';
                          return '${difference.type.name}: $expected ← $recognized';
                        })
                        .join('\n'),
            ),
          _ResultSection(
            title: 'Measured performance',
            body: _metrics.isEmpty ? '—' : _metrics,
          ),
          const SizedBox(height: 16),
          const Text(
            'Phase B prototype only. Audio is processed locally, kept only transiently, '
            'and is never uploaded. Android backup and device transfer are disabled. '
            'Text differences are not tajweed or pronunciation judgments.',
          ),
        ],
      ),
    );
  }
}

class _ResultSection extends StatelessWidget {
  const _ResultSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          SelectableText(body),
        ],
      ),
    );
  }
}

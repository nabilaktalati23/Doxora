// Spike S1 without OpenCV: a bench for the plain-Dart page finder, with a small
// camera screen to take real photos of documents. Throwaway.
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'corpus.dart';
import 'experiments.dart';
import 'scan_test.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final List<String> _lines = [];
  bool _busy = false;
  File? _out;

  void say(String s) {
    debugPrint('DOXORA_SPIKE $s');
    _out?.writeAsStringSync('$s${Platform.lineTerminator}', mode: FileMode.append, flush: true);
    if (mounted) setState(() => _lines.add(s));
  }

  Future<void> _go(String name, Future<void> Function(Directory dir) job) async {
    if (_busy) return;
    setState(() => _busy = true);
    final dir = (await getExternalStorageDirectory())!;
    _out = File('${dir.path}/results_$name.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    say('== $name');
    final sw = Stopwatch()..start();
    try {
      await job(dir);
    } catch (e, s) {
      say('FAILED $name: $e');
      debugPrint('$s');
    }
    say('== $name done in ${sw.elapsedMilliseconds} ms');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dart page finder')),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            children: [
              FilledButton(onPressed: _busy ? null : () => _go('make_corpus', (d) => generateCorpus(say, d)), child: const Text('Make corpus')),
              FilledButton(onPressed: _busy ? null : () => _go('corpus_dart', (d) => runCorpus(say, d)), child: const Text('Run corpus')),
              FilledButton(onPressed: _busy ? null : () => _go('real', (d) => runReal(say, d)), child: const Text('Real')),
              FilledButton(onPressed: _busy ? null : () => _go('experiments', (d) => runExperiments(say, d)), child: const Text('Experiments')),
              FilledButton(
                onPressed: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScanTest())),
                child: const Text('Camera test'),
              ),
            ],
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [for (final l in _lines) Text(l, style: const TextStyle(fontSize: 11))],
            ),
          ),
        ],
      ),
    );
  }
}

/// Takes photos at the highest quality into `files/real/`.
class Capture extends StatefulWidget {
  const Capture({super.key});

  @override
  State<Capture> createState() => _CaptureState();
}

class _CaptureState extends State<Capture> {
  CameraController? _controller;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final cameras = await availableCameras();
    final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back);
    final c = CameraController(back, ResolutionPreset.max, enableAudio: false);
    await c.initialize();
    await c.setFlashMode(FlashMode.off);
    if (!mounted) return;
    setState(() => _controller = c);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _shoot() async {
    final c = _controller;
    if (c == null) return;
    final dir = (await getExternalStorageDirectory())!;
    final real = Directory('${dir.path}/real')..createSync(recursive: true);
    final shot = await c.takePicture();
    final target = '${real.path}/photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(shot.path).copy(target);
    await File(shot.path).delete();
    if (mounted) setState(() => _count++);
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: AppBar(title: Text('Photos taken: $_count')),
      body: c == null ? const Center(child: CircularProgressIndicator()) : CameraPreview(c),
      floatingActionButton: FloatingActionButton.large(onPressed: _shoot, child: const Icon(Icons.camera_alt)),
    );
  }
}

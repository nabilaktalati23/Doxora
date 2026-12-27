// Spikes S1 and S3 of the Doxora scanner. Not the app: a bench that runs the
// candidate libraries on the phone and writes the figures to the screen and to
// the log (`DOXORA_SPIKE`).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'bench.dart';
import 'camera_test.dart';

void main() => runApp(const SpikeApp());

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(debugShowCheckedModeBanner: false, home: SpikeHome());
  }
}

class SpikeHome extends StatefulWidget {
  const SpikeHome({super.key});

  @override
  State<SpikeHome> createState() => _SpikeHomeState();
}

class _SpikeHomeState extends State<SpikeHome> {
  final List<String> _lines = [];
  bool _busy = false;

  Future<void> _run(String name, Future<List<String>> Function() job) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _lines.add('== $name ...');
    });
    final sw = Stopwatch()..start();
    try {
      final out = await job();
      if (!mounted) return;
      setState(() => _lines.addAll(out));
    } catch (e, s) {
      debugPrint('DOXORA_SPIKE FAILED $name: $e\n$s');
      if (mounted) setState(() => _lines.add('FAILED $name: $e'));
    } finally {
      debugPrint('DOXORA_SPIKE == $name finished in ${sw.elapsedMilliseconds} ms');
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Lets adb start a job without touching the screen:
    //   adb shell am start -n ... --es job detect
    const channel = String.fromEnvironment('JOB');
    if (channel.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _auto(channel));
  }

  void _auto(String job) {
    switch (job) {
      case 'detect':
        _run('detection', runDetectionBench);
      case 'pdf':
        _run('pdf', () async => runPdfBench((await getTemporaryDirectory()).path));
      case 'camera':
        _run('camera', runCameraTest);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner spike')),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: _busy ? null : () => _auto('detect'),
                child: const Text('Detection'),
              ),
              FilledButton(
                onPressed: _busy ? null : () => _auto('pdf'),
                child: const Text('PDF'),
              ),
              FilledButton(
                onPressed: _busy ? null : () => _auto('camera'),
                child: const Text('Camera'),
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

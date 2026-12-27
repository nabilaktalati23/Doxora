// Spike S1, OpenCV side of the controlled comparison. Not the app.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'cvbench.dart';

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

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    final dir = (await getExternalStorageDirectory())!;
    _out = File('${dir.path}/results_corpus_cv.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    final sw = Stopwatch()..start();
    try {
      await runCorpus(say, dir);
    } catch (e, s) {
      say('FAILED: $e');
      debugPrint('$s');
    }
    say('== done in ${sw.elapsedMilliseconds} ms');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OpenCV spike')),
      body: Column(
        children: [
          FilledButton(onPressed: _busy ? null : _run, child: const Text('Run corpus (OpenCV)')),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(12), children: [for (final l in _lines) Text(l, style: const TextStyle(fontSize: 11))]),
          ),
        ],
      ),
    );
  }
}

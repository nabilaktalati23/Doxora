// The gate of P8-T3 on a real phone: does PDFium load through `pdfrx`, can it open
// the PDFs in a folder and draw their pages, how long does that take and how large
// does the process get, and are the files left exactly as they were.
//
// Build it as its own app, in release mode, and install it over the app:
//   flutter build apk --release --target-platform android-arm64 -t tool/pdf_gate.dart
// Put the PDFs to try in the app's external folder (it prints the path):
//   adb push file.pdf /sdcard/Android/data/com.doxora.app/files/pdf_gate/
// For each PDF it records: the time to open, the page count, whether it is
// encrypted, the size of the first pages, the time to draw the first page at the
// width of the screen, the time and memory to draw every page (up to 60) one after
// the other at 720 px, and a SHA-256 of the file before and after (viewing must not
// change a byte). One JSON line per measurement goes to the log
// (`DOXORA_PDF_GATE`), to `pdf_gate_results.txt` and to the screen. It never
// touches the documents of the person.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../test/support/sha256.dart';

void main() => runApp(const _GateApp());

class _GateApp extends StatelessWidget {
  const _GateApp();

  @override
  Widget build(BuildContext context) =>
      const MaterialApp(debugShowCheckedModeBanner: false, home: _Gate());
}

class _Gate extends StatefulWidget {
  const _Gate();

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  final List<String> _lines = [];
  File? _out;
  ui.Image? _first;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  void _say(Map<String, Object?> line) {
    final text = jsonEncode(line);
    debugPrint('DOXORA_PDF_GATE $text');
    _out?.writeAsStringSync(
      '$text${Platform.lineTerminator}',
      mode: FileMode.append,
      flush: true,
    );
    if (mounted) setState(() => _lines.add(text));
  }

  static double _mb(int bytes) =>
      double.parse((bytes / 1048576).toStringAsFixed(0));

  Future<void> _run() async {
    try {
      final dir = (await getExternalStorageDirectory())!;
      _out = File('${dir.path}/pdf_gate_results.txt')..writeAsStringSync('');
      final folder = Directory('${dir.path}/pdf_gate')
        ..createSync(recursive: true);
      _say({
        'folder': folder.path,
        'rssMB': _mb(ProcessInfo.currentRss),
        'note': 'ms; MB are the resident size of the process',
      });

      final started = Stopwatch()..start();
      await pdfrxFlutterInitialize();
      _say({
        'step': 'initialize',
        'ms': started.elapsedMilliseconds,
        'rssMB': _mb(ProcessInfo.currentRss),
      });

      final files =
          folder
              .listSync()
              .whereType<File>()
              .where((f) => f.path.toLowerCase().endsWith('.pdf'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      if (files.isEmpty) _say({'warning': 'no PDF in ${folder.path}'});
      for (final file in files) {
        await _check(file);
      }
      _say({'done': true, 'maxRssMB': _mb(ProcessInfo.maxRss)});
    } catch (e, s) {
      _say({'error': '$e', 'stack': '$s'.split('\n').take(6).join(' | ')});
    }
  }

  Future<void> _check(File file) async {
    final name = file.uri.pathSegments.last;
    final before = sha256Hex(file.readAsBytesSync());
    final bytes = file.lengthSync();
    final stopwatch = Stopwatch()..start();
    final PdfDocument document;
    try {
      document = await PdfDocument.openFile(file.path);
    } catch (e) {
      _say({
        'file': name,
        'bytes': bytes,
        'openFailed': '$e'.split('\n').first,
      });
      return;
    }
    final openMs = stopwatch.elapsedMilliseconds;
    final pages = document.pages;
    _say({
      'file': name,
      'bytes': bytes,
      'openMs': openMs,
      'pages': pages.length,
      'encrypted': document.isEncrypted,
      'firstPages': [
        for (final p in pages.take(4))
          '${p.width.toStringAsFixed(0)}x${p.height.toStringAsFixed(0)} r${p.rotation.index * 90}',
      ],
      'rssMB': _mb(ProcessInfo.currentRss),
    });

    // The first page at the width of a phone screen.
    stopwatch
      ..reset()
      ..start();
    final page = pages.first;
    const width = 1080;
    final height = (width * page.height / page.width).round();
    final image = await page.render(
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
      backgroundColor: 0xFFFFFFFF,
    );
    final firstMs = stopwatch.elapsedMilliseconds;
    if (image != null) {
      _say({
        'step': 'first page',
        'ms': firstMs,
        'size': '${image.width}x${image.height}',
        'rssMB': _mb(ProcessInfo.currentRss),
      });
      if (_first == null) {
        final completer = Completer<ui.Image>();
        ui.decodeImageFromPixels(
          image.pixels,
          image.width,
          image.height,
          ui.PixelFormat.bgra8888,
          completer.complete,
        );
        final shown = await completer.future;
        if (mounted) setState(() => _first = shown);
      }
      image.dispose();
    } else {
      _say({'step': 'first page', 'ms': firstMs, 'rendered': false});
    }

    // Every page, one after the other, with the memory sampled.
    final count = pages.length < 60 ? pages.length : 60;
    final base = ProcessInfo.currentRss;
    var peak = base;
    final timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      final now = ProcessInfo.currentRss;
      if (now > peak) peak = now;
    });
    stopwatch
      ..reset()
      ..start();
    var failed = 0;
    for (var i = 0; i < count; i++) {
      final p = pages[i];
      final w = 720;
      final h = (w * p.height / p.width).round();
      final img = await p.render(
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble(),
        backgroundColor: 0xFFFFFFFF,
      );
      if (img == null) {
        failed++;
      } else {
        img.dispose();
      }
    }
    final allMs = stopwatch.elapsedMilliseconds;
    timer.cancel();
    _say({
      'step': 'pages at 720 px',
      'count': count,
      'failed': failed,
      'totalMs': allMs,
      'msPerPage': (allMs / count).round(),
      'beforeMB': _mb(base),
      'peakMB': _mb(peak),
      'afterMB': _mb(ProcessInfo.currentRss),
    });

    document.dispose();
    final after = sha256Hex(file.readAsBytesSync());
    _say({'file': name, 'unchanged': before == after});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (_first != null)
              SizedBox(
                height: 220,
                child: RawImage(image: _first, fit: BoxFit.contain),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(8),
                children: [
                  for (final line in _lines)
                    Text(line, style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

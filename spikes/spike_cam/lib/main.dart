// Spike S1 (camera) and S3 (PDF) without OpenCV: what the `camera` plugin gives
// on the TECNO CM5, and what the `pdf` package does with real page photos.
// Throwaway: it measures, it ships nothing. Figures go to the screen and the
// log (`DOXORA_SPIKE`).
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));

String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(1);

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final List<String> _lines = [];
  bool _busy = false;
  final List<String> _shots = [];

  File? _out;

  void say(String s) {
    debugPrint('DOXORA_SPIKE $s');
    _out?.writeAsStringSync('$s${Platform.lineTerminator}', mode: FileMode.append, flush: true);
    if (mounted) setState(() => _lines.add(s));
  }

  Future<void> _go(String name, Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ext = await getExternalStorageDirectory();
    if (ext != null) _out = File('${ext.path}/results.txt');
    say('== $name');
    try {
      await job();
    } catch (e, s) {
      say('FAILED $name: $e');
      debugPrint('$s');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _camera() async {
    final cameras = await availableCameras();
    for (final c in cameras) {
      say('camera ${c.name} ${c.lensDirection.name} orient ${c.sensorOrientation} ${c.lensType.name}');
    }
    final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back);
    final dir = (await getTemporaryDirectory()).path;
    _shots.clear();
    for (final preset in const [ResolutionPreset.max, ResolutionPreset.veryHigh, ResolutionPreset.high]) {
      say('--- preset ${preset.name}');
      final t = Stopwatch()..start();
      final controller = CameraController(
        back,
        preset,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      say('initialize ${t.elapsedMilliseconds} ms, preview ${controller.value.previewSize}');
      try {
        await controller.setFocusMode(FocusMode.auto);
        await controller.setFlashMode(FlashMode.off);
        say('focus auto + flash off ok');
      } catch (e) {
        say('focus/flash: $e');
      }
      say('zoom ${await controller.getMinZoomLevel()} - ${await controller.getMaxZoomLevel()}');

      final times = <int>[];
      for (var i = 0; i < 8; i++) {
        final s = Stopwatch()..start();
        final file = await controller.takePicture();
        times.add(s.elapsedMilliseconds);
        final length = await File(file.path).length();
        if (i == 0) {
          final decoded = await decodeImageFromList(await File(file.path).readAsBytes());
          say('still: ${decoded.width}x${decoded.height}, JPEG ${_mb(length)} MB');
          decoded.dispose();
        }
        if (preset == ResolutionPreset.max) {
          final keep = '$dir/shot_$i.jpg';
          await File(file.path).copy(keep);
          _shots.add(keep);
        }
        await File(file.path).delete();
      }
      say('8 stills in a row, ms each: $times  (rss ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB)');

      var frames = 0, w = 0, h = 0, copyUs = 0;
      final clock = Stopwatch()..start();
      await controller.startImageStream((CameraImage image) {
        frames++;
        w = image.width;
        h = image.height;
        final c = Stopwatch()..start();
        final y = Uint8List.fromList(image.planes[0].bytes); // what an analyser must copy
        copyUs += c.elapsedMicroseconds;
        if (y.isEmpty) say('empty');
      });
      await Future<void>.delayed(const Duration(seconds: 5));
      await controller.stopImageStream();
      final secs = clock.elapsedMilliseconds / 1000;
      say(
        'stream ${w}x$h: ${(frames / secs).toStringAsFixed(1)} fps delivered, '
        'copying one Y plane ${(copyUs / frames / 1000).toStringAsFixed(1)} ms',
      );
      await controller.dispose();
    }
    say('rss ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB; ${_shots.length} captures kept for the PDF test');
  }

  Future<void> _pdf(String variant) async {
    if (_shots.isEmpty) {
      final dir = (await getTemporaryDirectory()).path;
      for (final f in Directory(dir).listSync()) {
        if (f.path.contains('shot_')) _shots.add(f.path);
      }
    }
    if (_shots.isEmpty) {
      say('no captures: run Camera first');
      return;
    }
    final dir = (await getTemporaryDirectory()).path;
    final jpgs = [for (final p in _shots) await File(p).readAsBytes()];
    final shots = List<String>.of(_shots);
    final outDir = (await getExternalStorageDirectory())!.path;
    say('${jpgs.length} real captures, ${_mb(jpgs.first.length)} MB each');
    for (final pages in const [1, 10, 30]) {
      say(
        await switch (variant) {
          'pkg' => Isolate.run(() => _buildPdf(jpgs, pages, dir)),
          'stream' => Isolate.run(() => _buildPdfStreamed(shots, pages, dir)),
          _ => Isolate.run(() => _buildPdfOwn(shots, pages, outDir)),
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Camera + PDF spike')),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            children: [
              FilledButton(onPressed: _busy ? null : () => _go('camera', _camera), child: const Text('Camera')),
              FilledButton(onPressed: _busy ? null : () => _go('pdf pkg', () => _pdf('pkg')), child: const Text('PDF pkg')),
              FilledButton(onPressed: _busy ? null : () => _go('pdf stream', () => _pdf('stream')), child: const Text('PDF stream')),
              FilledButton(onPressed: _busy ? null : () => _go('pdf own', () => _pdf('own')), child: const Text('PDF own')),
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

Future<String> _buildPdf(List<Uint8List> jpgs, int pages, String dir) async {
  final rssBefore = ProcessInfo.currentRss;
  final sw = Stopwatch()..start();
  final doc = pw.Document(compress: true);
  var jpegIn = 0;
  for (var i = 0; i < pages; i++) {
    final bytes = jpgs[i % jpgs.length];
    jpegIn += bytes.length;
    final image = pw.MemoryImage(Uint8List.fromList(bytes));
    doc.addPage(
      pw.Page(
        pageFormat: pdf.PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(image, fit: pw.BoxFit.cover),
      ),
    );
  }
  final out = await doc.save();
  sw.stop();
  File('$dir/spike_$pages.pdf').writeAsBytesSync(out);
  return '$pages pages: ${sw.elapsedMilliseconds} ms, PDF ${_mb(out.length)} MB for ${_mb(jpegIn)} MB of JPEG, '
      'RSS ${_mb(rssBefore)} -> ${_mb(ProcessInfo.currentRss)} MB (peak ${_mb(ProcessInfo.maxRss)} MB)';
}

/// The same pages, with each JPEG read from its file only while the PDF is
/// written, so no page is held in memory twice.
Future<String> _buildPdfStreamed(List<String> files, int pages, String dir) async {
  final rssBefore = ProcessInfo.currentRss;
  final sw = Stopwatch()..start();
  final doc = pdf.PdfDocument(compress: false);
  var jpegIn = 0;
  for (var i = 0; i < pages; i++) {
    final file = File(files[i % files.length]);
    final info = pdf.PdfJpegInfo(file.readAsBytesSync());
    final length = file.lengthSync();
    jpegIn += length;
    final page = pdf.PdfPage(doc, pageFormat: pdf.PdfPageFormat.a4);
    final image = pdf.PdfImage.jpegStream(
      doc,
      width: info.width!,
      height: info.height,
      length: length,
      write: (out) => out.putBytes(file.readAsBytesSync()),
    );
    page.getGraphics().drawImage(image, 0, 0, pdf.PdfPageFormat.a4.width, pdf.PdfPageFormat.a4.height);
  }
  final out = await doc.save();
  sw.stop();
  File('$dir/spike_streamed_$pages.pdf').writeAsBytesSync(out);
  return 'STREAMED $pages pages: ${sw.elapsedMilliseconds} ms, PDF ${_mb(out.length)} MB for ${_mb(jpegIn)} MB of JPEG, '
      'RSS ${_mb(rssBefore)} -> ${_mb(ProcessInfo.currentRss)} MB (peak ${_mb(ProcessInfo.maxRss)} MB)';
}

/// The smallest PDF writer that does the job: one JPEG per page, written to the
/// file as it goes, so memory stays flat however many pages there are.
Future<String> _buildPdfOwn(List<String> files, int pages, String dir) async {
  final rssBefore = ProcessInfo.currentRss;
  final sw = Stopwatch()..start();
  final raf = File('$dir/spike_own_$pages.pdf').openSync(mode: FileMode.write);
  final offsets = <int>[];
  void put(String s) => raf.writeStringSync(s);
  void obj(int n, String body) {
    offsets.add(raf.positionSync());
    put('$n 0 obj\n$body\nendobj\n');
  }

  put('%PDF-1.4\n');
  offsets.add(0); // object numbers start at 1; slot 0 is the free entry
  final kids = [for (var i = 0; i < pages; i++) '${3 + 3 * i} 0 R'].join(' ');
  obj(1, '<< /Type /Catalog /Pages 2 0 R >>');
  obj(2, '<< /Type /Pages /Count $pages /Kids [$kids] >>');
  var jpegIn = 0;
  for (var i = 0; i < pages; i++) {
    final file = File(files[i % files.length]);
    final (w, h, comps) = _jpegInfo(file);
    final n = 3 + 3 * i;
    obj(n, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595.28 841.89] /Resources << /XObject << /Im0 ${n + 2} 0 R >> >> /Contents ${n + 1} 0 R >>');
    const content = 'q 595.28 0 0 841.89 0 0 cm /Im0 Do Q';
    obj(n + 1, '<< /Length ${content.length} >>\nstream\n$content\nendstream');
    final length = file.lengthSync();
    jpegIn += length;
    offsets.add(raf.positionSync());
    put('${n + 2} 0 obj\n<< /Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace ${comps == 1 ? '/DeviceGray' : '/DeviceRGB'} /BitsPerComponent 8 /Filter /DCTDecode /Length $length >>\nstream\n');
    final src = file.openSync();
    final buf = Uint8List(65536);
    int read;
    while ((read = src.readIntoSync(buf)) > 0) {
      raf.writeFromSync(buf, 0, read);
    }
    src.closeSync();
    put('\nendstream\nendobj\n');
  }
  final xref = raf.positionSync();
  put('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
  for (var i = 1; i < offsets.length; i++) {
    put('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
  }
  put('trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  final size = raf.positionSync();
  raf.closeSync();
  sw.stop();
  return 'OWN WRITER $pages pages: ${sw.elapsedMilliseconds} ms, PDF ${_mb(size)} MB for ${_mb(jpegIn)} MB of JPEG, '
      'RSS ${_mb(rssBefore)} -> ${_mb(ProcessInfo.currentRss)} MB (peak ${_mb(ProcessInfo.maxRss)} MB)';
}

/// Width, height and number of colour components, from the JPEG's SOF marker.
(int, int, int) _jpegInfo(File file) {
  final raf = file.openSync();
  try {
    final head = raf.readSync(1 << 20);
    var i = 2;
    while (i + 9 < head.length) {
      if (head[i] != 0xFF) {
        i++;
        continue;
      }
      final marker = head[i + 1];
      if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
        return ((head[i + 7] << 8) | head[i + 8], (head[i + 5] << 8) | head[i + 6], head[i + 9]);
      }
      i += 2 + ((head[i + 2] << 8) | head[i + 3]);
    }
    throw const FormatException('no SOF marker');
  } finally {
    raf.closeSync();
  }
}

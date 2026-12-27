// A benchmark of the final render of a page (P7-T4) on a real phone: how long a
// page of 12 megapixels takes and how much memory the process uses while it is
// made, for each look and for a long run of pages in a row.
//
// Build it as its own app, in release mode (the only mode whose speed means
// anything), and install it over the app:
//   flutter build apk --release --target-platform android-arm64 -t tool/render_bench.dart
// It draws two photos of 3,048 x 4,064 (the size of the camera's still): a page
// laid straight in the frame, and a page turned about 35 degrees (the case that
// peaked at 468 MB in Phase A), saves them as JPEG files in the app's external
// folder, and renders them. The resident size of the process (`ProcessInfo`) is
// sampled every 10 ms while a render runs; "before" is the size just before,
// "peak" the highest sample, "added" their difference. The long run renders 30
// pages in a row, one at a time, through the same engine. One JSON line per
// measurement goes to the log (`DOXORA_RENDER_BENCH`), to `render_bench_results.txt`
// and to the screen. It never touches the documents of the person.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'dart:isolate';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/dart/filters.dart';
import 'package:document_app/core/image/dart/perspective.dart';
import 'package:document_app/core/image/dart/warp.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_decoder.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/isolate_runner.dart';
import 'package:document_app/core/image/jpeg_writer.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/data/storage_final_renderer.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:drift/native.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/synthetic_scene.dart';

void main() => runApp(const _BenchApp());

/// What the stage probe needs in the worker: the decoded photo and the page.
class _StageJob {
  _StageJob(this.pixels, this.width, this.height, this.quad, this.ow, this.oh);

  final TransferableTypedData pixels;
  final int width;
  final int height;
  final List<double> quad;
  final int ow;
  final int oh;
}

/// Runs the stages of a render one after the other in a worker, keeping every
/// buffer, and reads the resident size of the process after each: how much each
/// stage adds on top of the ones before.
List<Map<String, Object?>> _stages(_StageJob job) {
  double mb() =>
      double.parse((ProcessInfo.currentRss / 1048576).toStringAsFixed(0));
  final out = <Map<String, Object?>>[];
  void mark(String stage, double ms) =>
      out.add({'stage': stage, 'ms': ms, 'rssMB': mb()});
  final clock = Stopwatch()..start();
  mark('worker started', 0);
  final frame = ImageFrame(
    job.width,
    job.height,
    job.pixels.materialize().asUint8List(),
  );
  mark(
    'photo received (${job.width}x${job.height})',
    clock.elapsedMilliseconds.toDouble(),
  );
  clock.reset();
  final quad = [for (var i = 0; i < 8; i += 2) (job.quad[i], job.quad[i + 1])];
  final straight = warpRgb(frame, quad, job.ow, job.oh);
  mark(
    'straightened (${job.ow}x${job.oh})',
    clock.elapsedMilliseconds.toDouble(),
  );
  clock.reset();
  final stretched = stretchLevels(straight, job.ow, job.oh);
  mark('auto (levels) copy', clock.elapsedMilliseconds.toDouble());
  clock.reset();
  final even = evenLight(straight, job.ow, job.oh);
  mark('magic color copy', clock.elapsedMilliseconds.toDouble());
  clock.reset();
  final jpeg = encodeJpegRgb(stretched, job.ow, job.oh, 85);
  mark(
    'JPEG encoded (${(jpeg.length / 1048576).toStringAsFixed(1)} MB)',
    clock.elapsedMilliseconds.toDouble(),
  );
  clock.reset();
  if (even.length + stretched.length + jpeg.length == 0) out.add({});
  return out;
}

/// Draws a photo of 3,048 x 4,064 and writes it as a JPEG file, in a worker, so
/// that the large pictures made on the way never belong to the main isolate (the
/// numbers below are then those of a process that only renders). Returns the
/// corners of the page.
List<double> _makePhoto((String, String) job) {
  final (path, name) = job;
  final scene = makeScene(scenes[name]!, w: 1200, h: 1600, seed: 4);
  final small = img.Image.fromBytes(
    width: scene.frame.width,
    height: scene.frame.height,
    bytes: scene.frame.rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  final big = img.copyResize(small, width: 3048, height: 4064);
  File(path).writeAsBytesSync(img.encodeJpg(big, quality: 90));
  return scene.truth!.toList();
}

class _Dir implements AppDirectories {
  _Dir(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

/// Whether the engine's decoder works from a worker isolate, and how large the
/// process is afterwards: the picture is decoded there, and only its size comes
/// back.
Future<Map<String, Object?>> _decodeInWorkerProbe(
  (String, int, int) job,
) async {
  final (path, width, height) = job;
  final bytes = File(path).readAsBytesSync();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final codec = await descriptor.instantiateCodec(
    targetWidth: width,
    targetHeight: height,
  );
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final result = {
    'worksInWorker': true,
    'decoded': '${frame.image.width}x${frame.image.height}',
    'bytes': data?.lengthInBytes,
    'workerRssMB': double.parse(
      (ProcessInfo.currentRss / 1048576).toStringAsFixed(0),
    ),
  };
  frame.image.dispose();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return result;
}

class _BenchApp extends StatefulWidget {
  const _BenchApp();

  @override
  State<_BenchApp> createState() => _BenchAppState();
}

class _BenchAppState extends State<_BenchApp> {
  final List<String> _lines = [];
  File? _out;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _say(Map<String, Object?> line) {
    final text = jsonEncode(line);
    debugPrint('DOXORA_RENDER_BENCH $text');
    _out?.writeAsStringSync(
      '$text${Platform.lineTerminator}',
      mode: FileMode.append,
      flush: true,
    );
    if (mounted) setState(() => _lines.add(text));
  }

  static double _mb(int bytes) =>
      double.parse((bytes / 1048576).toStringAsFixed(0));

  /// Runs [work] while sampling the resident size of the process.
  Future<({double ms, int before, int peak})> _measure(
    Future<void> Function() work,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final before = ProcessInfo.currentRss;
    var peak = before;
    final sampler = Timer.periodic(const Duration(milliseconds: 10), (_) {
      final now = ProcessInfo.currentRss;
      if (now > peak) peak = now;
    });
    final clock = Stopwatch()..start();
    try {
      await work();
    } finally {
      clock.stop();
      sampler.cancel();
    }
    final end = ProcessInfo.currentRss;
    if (end > peak) peak = end;
    return (ms: clock.elapsedMicroseconds / 1000, before: before, peak: peak);
  }

  Future<void> _run() async {
    final dir = (await getExternalStorageDirectory())!;
    _out = File('${dir.path}/render_bench_results.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    final work = Directory('${dir.path}/render_bench')
      ..createSync(recursive: true);
    _say({
      'device': Platform.operatingSystemVersion,
      'cores': Platform.numberOfProcessors,
      'rssMB': _mb(ProcessInfo.currentRss),
      'note': 'a page of 3048x4064; ms for one render; MB are the resident size of the process',
    });
    try {
      final photos = <String, ({String path, dynamic truth})>{};
      for (final entry in {
        'straight': 'easy',
        'turned 35 degrees': 'rotated',
      }.entries) {
        final path = '${work.path}/${entry.value}.jpg';
        final truth = await runInBackground(_makePhoto, (path, entry.value));
        photos[entry.key] = (path: path, truth: Quad.fromList(truth));
      }
      _say({
        'photos': photos.keys.toList(),
        'rssMB': _mb(ProcessInfo.currentRss),
      });

      try {
        final dynamic raw = await runInBackground(_decodeInWorkerProbe, (
          photos['turned 35 degrees']!.path,
          2755,
          3673,
        ));
        final worker = Map<String, Object?>.from(raw as Map);
        _say({'step': 'decoding in a worker isolate', ...worker});
      } catch (e) {
        _say({
          'step': 'decoding in a worker isolate',
          'worksInWorker': false,
          'error': '$e'.split('\n').first,
        });
      }

      const processor = DartImageProcessor();
      final looks = <String, RenderFilter>{
        'original': RenderFilter.original,
        'auto (color)': RenderFilter.color,
        'grayscale': RenderFilter.grayscale,
        'black and white': RenderFilter.blackWhite,
        'magic color': RenderFilter.magicColor,
      };
      Future<void> renderOne(
        String photo,
        RenderFilter filter, {
        bool everything = false,
        int index = 0,
      }) async {
        final p = photos[photo]!;
        await processor.renderPage(
          sourcePath: p.path,
          parameters: RenderParameters(
            corners: p.truth,
            filter: filter,
            shadowRemoval: everything,
            sharpness: everything ? 1 : 0,
            brightness: everything ? 0.2 : 0,
            contrast: everything ? 0.2 : 0,
          ),
          outputPath: '${work.path}/out_$index.jpg',
        );
      }

      for (final photo in photos.keys) {
        for (final look in looks.entries) {
          final times = <double>[];
          var peak = 0, before = 0;
          for (var run = 0; run < 3; run++) {
            final m = await _measure(() => renderOne(photo, look.value));
            times.add(m.ms);
            if (m.peak > peak) {
              peak = m.peak;
              before = m.before;
            }
          }
          times.sort();
          _say({
            'step': 'one page',
            'photo': photo,
            'look': look.key,
            'medianMs': times[1],
            'beforeMB': _mb(before),
            'peakMB': _mb(peak),
            'addedMB': _mb(peak - before),
          });
        }
        final m = await _measure(
          () => renderOne(photo, RenderFilter.blackWhite, everything: true),
        );
        _say({
          'step': 'one page',
          'photo': photo,
          'look': 'black and white + shadows + sharpness + adjustments',
          'ms': m.ms,
          'beforeMB': _mb(m.before),
          'peakMB': _mb(m.peak),
          'addedMB': _mb(m.peak - m.before),
        });
      }

      // Where the memory goes: the stages of one render of the turned page.
      {
        final p = photos['turned 35 degrees']!;
        const decoder = DartUiImageDecoder();
        final (fw, fh) = await decoder.sizeOf(p.path);
        final pq = (p.truth as Quad).inPixels(fw, fh);
        final (ow, oh) = pageOutputSize(pq, fw, fh, 2339);
        final held = [
          distance(pq[0], pq[1]),
          distance(pq[3], pq[2]),
          distance(pq[0], pq[3]),
          distance(pq[1], pq[2]),
        ].reduce(math.max);
        final scale = math.min(1.0, math.max(ow, oh) / math.max(1.0, held));
        final dw = math.max(1, (fw * scale).round());
        final dh = math.max(1, (fh * scale).round());
        await Future<void>.delayed(const Duration(milliseconds: 800));
        final rss0 = _mb(ProcessInfo.currentRss);
        final frame = await decoder.decode(p.path, width: dw, height: dh);
        final rss1 = _mb(ProcessInfo.currentRss);
        final stages = await runInBackground(
          _stages,
          _StageJob(
            TransferableTypedData.fromList([frame.rgba]),
            frame.width,
            frame.height,
            [
              for (final q in pq) ...[q.$1, q.$2],
            ],
            ow,
            oh,
          ),
        );
        _say({
          'step': 'stages of one render (turned page)',
          'mainIsolateBeforeDecodeMB': rss0,
          'mainIsolateAfterDecodeMB': rss1,
          'photoDecodedAt': '${frame.width}x${frame.height}',
        });
        for (final s in stages) {
          _say({'stage': s});
        }
      }

      // The final renderer on a real scan of 50 pages of 12 megapixels: every page
      // cropped and filtered (the worst case: none can be passed through), then
      // again (all from the cache), at the smaller size, and a cancel.
      {
        final storageRoot = Directory('${dir.path}/render_bench_storage')
          ..createSync(recursive: true);
        final storage = await DocumentStorage.withExecutor(
          directories: _Dir(storageRoot),
          executor: NativeDatabase.memory(),
        );
        final session = StorageScanSession(
          openStorage: () async => storage,
          title: (_) => 'Bench scan',
        );
        final cache = Directory('${dir.path}/render_bench_cache')..createSync();
        final names = photos.keys.toList();
        for (var i = 0; i < 50; i++) {
          final copy = File('${cache.path}/shot_$i.jpg')
            ..writeAsBytesSync(
              File(photos[names[i % 2]]!.path).readAsBytesSync(),
            );
          await session.save(
            CapturedPhoto(
              path: copy.path,
              bytes: copy.lengthSync(),
              took: Duration.zero,
            ),
          );
        }
        cache.deleteSync(recursive: true);
        const filters = PageFilter.values;
        for (var i = 0; i < 50; i++) {
          final page = session.added[i];
          final truth = (photos[names[i % 2]]!.truth as Quad).toList();
          await storage.pages.updateParameters(
            page.id,
            page.parameters.copyWith(
              corners: truth,
              filter: filters[i % filters.length],
              shadowRemoval: i % 3 == 0,
              quarterTurns: i % 4 == 3 ? 1 : 0,
            ),
          );
        }
        final renderer = StorageFinalRenderer(
          storage: storage,
          processor: processor,
        );
        final id = session.documentId!;

        Future<void> pass(
          String name, {
          FinalQuality quality = FinalQuality.high,
        }) async {
          final kinds = <FinalPageKind, int>{};
          final m = await _measure(() async {
            final done = await renderer.renderDocument(id, quality: quality);
            for (final f in done) {
              kinds[f.kind] = (kinds[f.kind] ?? 0) + 1;
            }
          });
          _say({
            'step': name,
            'totalMs': m.ms,
            'msPerPage': double.parse((m.ms / 50).toStringAsFixed(0)),
            'rendered': kinds[FinalPageKind.rendered] ?? 0,
            'reused': kinds[FinalPageKind.reused] ?? 0,
            'passthrough': kinds[FinalPageKind.passthrough] ?? 0,
            'beforeMB': _mb(m.before),
            'peakMB': _mb(m.peak),
            'addedMB': _mb(m.peak - m.before),
            'afterMB': _mb(ProcessInfo.currentRss),
          });
        }

        await pass('final renderer: 50 pages, first time (high, 2339 px)');
        await pass('final renderer: 50 pages again (all from the cache)');
        await pass(
          'final renderer: 50 pages at the standard size (1754 px)',
          quality: FinalQuality.standard,
        );

        // Cancel after the first page: how long until the render stops.
        final token = CancelToken();
        final stopped = Stopwatch();
        var cancelledAt = -1;
        final m = await _measure(() async {
          try {
            await renderer.renderDocument(
              id,
              quality: const FinalQuality(longSide: 2000, jpegQuality: 85),
              cancel: token,
              onProgress: (p) {
                if (p.done == 2 && !token.isCancelled) {
                  stopped.start();
                  token.cancel();
                }
              },
            );
          } on RenderCancelled {
            cancelledAt = stopped.elapsedMilliseconds;
          }
        });
        _say({
          'step': 'cancelling after the second page',
          'msFromCancelToStop': cancelledAt,
          'totalMs': m.ms,
        });

        final originalsOk = (await storage.pages.pagesOf(id)).every(
          (p) =>
              storage.storage.resolve(p.originalPath).lengthSync() ==
                  File(photos[names[0]]!.path).lengthSync() ||
              storage.storage.resolve(p.originalPath).lengthSync() ==
                  File(photos[names[1]]!.path).lengthSync(),
        );
        final tmp = Directory('${storageRoot.path}/pages')
            .listSync(recursive: true)
            .where((e) => e.path.endsWith('.tmp'))
            .length;
        _say({
          'step': 'after',
          'originalsSameSize': originalsOk,
          'tmpFilesLeft': tmp,
          'maxRssMB': _mb(ProcessInfo.maxRss),
        });
        storageRoot.deleteSync(recursive: true);
      }

      // A long run: 30 pages one after the other, alternating the two photos and
      // the looks, as an export of a long scan would.
      final names = looks.keys.toList();
      final photoNames = photos.keys.toList();
      final run = await _measure(() async {
        for (var i = 0; i < 30; i++) {
          await renderOne(
            photoNames[i % 2],
            looks[names[i % names.length]]!,
            index: i % 3,
          );
        }
      });
      _say({
        'step': '30 pages in a row',
        'totalMs': run.ms,
        'msPerPage': double.parse((run.ms / 30).toStringAsFixed(0)),
        'beforeMB': _mb(run.before),
        'peakMB': _mb(run.peak),
        'addedMB': _mb(run.peak - run.before),
        'afterMB': _mb(ProcessInfo.currentRss),
      });
    } catch (e, s) {
      _say({'error': '$e', 'stack': '$s'.split('\n').take(4).join(' | ')});
    } finally {
      if (work.existsSync()) work.deleteSync(recursive: true);
      _say({'done': true, 'maxRssMB': _mb(ProcessInfo.maxRss)});
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final line in _lines)
                Text(line, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

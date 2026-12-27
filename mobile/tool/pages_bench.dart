// A benchmark of page management on a scan of 50 pages (P7-T5, roadmap P7-AC11),
// on a real phone, with the production engine, a real storage and the real Pages
// screen.
//
// Build it as its own app, in release mode (the only mode whose speed means
// anything), and install it over the app:
//   flutter build apk --release --target-platform android-arm64 -t tool/pages_bench.dart
// It makes a scan of 50 photos of 12 megapixels (3,000 x 4,000, one drawn photo
// saved fifty times, each a file of its own) in a storage folder of its own inside
// the app's external files folder (the documents of the person are not touched),
// and measures: opening the scan the first time (every picture made), opening it
// again (from the saved thumbnails), reordering, trying a filter on one page,
// deleting and bringing back a page; then it scrolls the Pages screen up and down
// and counts the frames. Memory is the resident size of the process (`ProcessInfo`).
// One JSON line per measurement goes to the log (`DOXORA_PAGES_BENCH`), to
// `pages_bench_results.txt` and to the screen. The folder is removed at the end.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/data/storage_thumbnail_store.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/pages_screen.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/scheduler.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/synthetic_scene.dart';

void main() => runApp(const _BenchApp());

class _Dir implements AppDirectories {
  _Dir(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

class _BenchApp extends StatefulWidget {
  const _BenchApp();

  @override
  State<_BenchApp> createState() => _BenchAppState();
}

class _BenchAppState extends State<_BenchApp> {
  final List<String> _lines = [];
  File? _out;
  DocumentEditorController? _controller;
  String _documentId = '';
  final ScrollController _scroll = ScrollController();
  final List<FrameTiming> _timings = [];

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_timings.addAll);
    _run();
  }

  void _say(Map<String, Object?> line) {
    final text = jsonEncode(line);
    debugPrint('DOXORA_PAGES_BENCH $text');
    _out?.writeAsStringSync(
      '$text${Platform.lineTerminator}',
      mode: FileMode.append,
      flush: true,
    );
    if (mounted) setState(() => _lines.add(text));
  }

  static double _mb(int bytes) =>
      double.parse((bytes / 1048576).toStringAsFixed(0));

  Map<String, Object?> _memory() => {
    'rssMB': _mb(ProcessInfo.currentRss),
    'peakRssMB': _mb(ProcessInfo.maxRss),
  };

  Future<void> _until(bool Function() done, {int seconds = 240}) async {
    final end = DateTime.now().add(Duration(seconds: seconds));
    while (!done()) {
      if (DateTime.now().isAfter(end)) throw StateError('timed out');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  Future<double> _time(Future<void> Function() work) async {
    final clock = Stopwatch()..start();
    await work();
    return clock.elapsedMicroseconds / 1000;
  }

  DocumentEditorController _editor(DocumentStorage storage) =>
      DocumentEditorController(
        documentId: _documentId,
        repository: storage.pages,
        originalFile: (p) => storage.storage.resolve(p.originalPath),
        processor: const DartImageProcessor(),
        documents: storage.documents,
        thumbnails: StorageThumbnailStore(storage),
      );

  Future<void> _run() async {
    final external = (await getExternalStorageDirectory())!;
    _out = File('${external.path}/pages_bench_results.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    final root = Directory('${external.path}/pages_bench_storage');
    if (root.existsSync()) root.deleteSync(recursive: true);
    root.createSync(recursive: true);
    _say({
      'device': Platform.operatingSystemVersion,
      'cores': Platform.numberOfProcessors,
      'note': 'a scan of 50 photos of 3000x4000; times in ms; memory is the resident size of the process',
      ..._memory(),
    });

    try {
      final storage = await DocumentStorage.withExecutor(
        directories: _Dir(root),
        executor: NativeDatabase.memory(),
      );

      // One photo of 12 megapixels, drawn and encoded once, saved fifty times.
      final making = Stopwatch()..start();
      final scene = makeScene(
        scenes['perspective']!,
        w: 1200,
        h: 1600,
        seed: 4,
      );
      final small = img.Image.fromBytes(
        width: scene.frame.width,
        height: scene.frame.height,
        bytes: scene.frame.rgba.buffer,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      );
      final big = img.copyResize(small, width: 3000, height: 4000);
      final jpeg = img.encodeJpg(big, quality: 90);
      _say({
        'photo': '3000x4000',
        'jpegMB': _mb(jpeg.length),
        'madeMs': making.elapsedMilliseconds,
      });

      final cache = Directory('${external.path}/pages_bench_cache')
        ..createSync(recursive: true);
      final session = StorageScanSession(
        openStorage: () async => storage,
        title: (_) => 'Bench scan',
      );
      final saveTimes = <double>[];
      for (var i = 0; i < 50; i++) {
        final file = File('${cache.path}/shot_$i.jpg')..writeAsBytesSync(jpeg);
        saveTimes.add(
          await _time(
            () => session.save(
              CapturedPhoto(
                path: file.path,
                bytes: jpeg.length,
                took: Duration.zero,
              ),
            ),
          ),
        );
      }
      cache.deleteSync(recursive: true);
      _documentId = session.documentId!;
      saveTimes.sort();
      _say({
        'step': 'saving 50 captures as pages',
        'medianMs': saveTimes[25],
        'worstMs': saveTimes.last,
        ..._memory(),
      });

      // 1. First opening: no thumbnail exists, every picture is made.
      var controller = _editor(storage);
      final opening = Stopwatch()..start();
      await controller.open();
      await _until(() => controller.previewOf(controller.pages[0].id) != null);
      final firstPage = opening.elapsedMilliseconds;
      await _until(
        () => controller.pages.every(
          (p) =>
              p.parameters.corners != null &&
              (controller.thumbFileOf(p) != null ||
                  controller.thumbOf(p.id) != null),
        ),
      );
      _say({
        'step': 'first opening (no thumbnails yet)',
        'firstPageShownMs': firstPage,
        'allCroppedAndThumbnailedMs': opening.elapsedMilliseconds,
        ..._memory(),
      });
      await _until(
        () => controller.pages.every((p) => controller.thumbFileOf(p) != null),
      );
      _say({
        'step': 'all 50 thumbnails saved',
        'afterMs': opening.elapsedMilliseconds,
        ..._memory(),
      });
      controller.dispose();

      // 2. Opening again: from the saved thumbnails.
      controller = _editor(storage);
      final again = Stopwatch()..start();
      await controller.open();
      await _until(() => controller.previewOf(controller.pages[0].id) != null);
      final againFirst = again.elapsedMilliseconds;
      final allThumbs = controller.pages.every(
        (p) => controller.thumbFileOf(p) != null,
      );
      _say({
        'step': 'opening again (saved thumbnails)',
        'firstPageShownMs': againFirst,
        'allThumbnailsFromFiles': allThumbs,
        ..._memory(),
      });
      _controller = controller;
      if (mounted) setState(() {});
      await Future<void>.delayed(const Duration(seconds: 2));

      // 3. Scrolling the grid of 50 pages, down and up, counting the frames.
      await _scrollTest();

      // 4. Operations.
      final moveFirstLast = await _time(() => controller.movePage(0, 49));
      final moveMiddle = await _time(() => controller.movePage(25, 3));
      _say({
        'step': 'reordering',
        'firstToLastMs': moveFirstLast,
        'middleMs': moveMiddle,
        ..._memory(),
      });

      final look = Stopwatch()..start();
      await controller.startLook(LookTab.filter);
      await _until(() => controller.lookPreview != null);
      final lookShown = look.elapsedMilliseconds;
      controller.setLookFilter(PageFilter.blackWhite);
      await _until(
        () => controller.lookPreview!.signature.contains('blackWhite'),
      );
      final filterShown = look.elapsedMilliseconds - lookShown;
      final applied = await _time(() => controller.applyLook());
      _say({
        'step': 'filtering one page',
        'openFilterMs': lookShown,
        'chooseBlackWhiteMs': filterShown,
        'applyMs': applied,
        ..._memory(),
      });
      await _until(
        () =>
            controller.thumbFileOf(controller.pages[controller.index]) != null,
      );

      final deleting = await _time(() async {
        final d = await controller.deletePage(10);
        await d!.undo();
      });
      _say({
        'step': 'deleting a page and bringing it back',
        'ms': deleting,
        'pages': controller.pages.length,
        ..._memory(),
      });

      // Original photos are untouched by all of this: the sizes are the same.
      final originalsOk = (await storage.pages.pagesOf(_documentId)).every(
        (p) =>
            storage.storage.resolve(p.originalPath).lengthSync() == jpeg.length,
      );
      _say({
        'step': 'originals',
        'allFiftySameSize': originalsOk,
        ..._memory(),
      });
      controller.dispose();
    } catch (e, s) {
      _say({'error': '$e', 'stack': '$s'.split('\n').take(4).join(' | ')});
    } finally {
      if (root.existsSync()) root.deleteSync(recursive: true);
      _say({'done': true});
    }
  }

  Future<void> _scrollTest() async {
    await _until(() => _scroll.hasClients);
    final max = _scroll.position.maxScrollExtent;
    _timings.clear();
    final clock = Stopwatch()..start();
    for (var pass = 0; pass < 2; pass++) {
      await _scroll.animateTo(
        max,
        duration: const Duration(seconds: 4),
        curve: Curves.linear,
      );
      await _scroll.animateTo(
        0,
        duration: const Duration(seconds: 4),
        curve: Curves.linear,
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final frames = List<FrameTiming>.of(_timings);
    if (frames.isEmpty) {
      _say({'step': 'scrolling the grid', 'frames': 0});
      return;
    }
    double ms(Duration d) => d.inMicroseconds / 1000;
    final build = [for (final f in frames) ms(f.buildDuration)]..sort();
    final raster = [for (final f in frames) ms(f.rasterDuration)]..sort();
    final total = [for (final f in frames) ms(f.totalSpan)]..sort();
    double p(List<double> v, double q) =>
        v[math.min(v.length - 1, (v.length * q).floor())];
    int over(List<double> v) => v.where((x) => x > 16.6).length;
    final either = frames
        .where((f) => ms(f.buildDuration) > 16.6 || ms(f.rasterDuration) > 16.6)
        .length;
    _say({
      'step': 'scrolling the grid of 50 pages, 4 passes of 4 s',
      'seconds': (clock.elapsedMilliseconds / 1000).round(),
      'maxScrollPx': max.round(),
      'frames': frames.length,
      'buildOver16.6ms': over(build),
      'rasterOver16.6ms': over(raster),
      'buildOrRasterOver16.6ms': either,
      'percentOver16.6ms': double.parse(
        (100 * either / frames.length).toStringAsFixed(2),
      ),
      'build p50/p95/p99': [
        p(build, .5),
        p(build, .95),
        p(build, .99),
      ].map((v) => double.parse(v.toStringAsFixed(1))).toList(),
      'raster p50/p95/p99': [
        p(raster, .5),
        p(raster, .95),
        p(raster, .99),
      ].map((v) => double.parse(v.toStringAsFixed(1))).toList(),
      'totalSpan p50/p95/p99': [
        p(total, .5),
        p(total, .95),
        p(total, .99),
      ].map((v) => double.parse(v.toStringAsFixed(1))).toList(),
      ..._memory(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: DoxoraTheme.light(const Locale('en')),
      home: controller == null
          ? Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final line in _lines)
                      Text(line, style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            )
          : PagesScreen(
              controller: controller,
              documentId: _documentId,
              scrollController: _scroll,
            ),
    );
  }
}

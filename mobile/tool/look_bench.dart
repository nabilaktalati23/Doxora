// A benchmark of the look of a page (P7-T3: filters, shadow removal, sharpness,
// brightness and contrast) on a real phone, with the production engine.
//
// Build it as its own app, in release mode (the only mode whose speed means
// anything), and install it over the app:
//   flutter build apk --release --target-platform android-arm64 -t tool/look_bench.dart
// It draws one synthetic photo of a page (1,600 pixels on its long side, the size
// the editor works from), then times what the editor asks of the engine: the
// straightening at the three preview sizes, and each look on the full preview
// (1,200 px) and on the small one used while a slider moves (800 px). Every time
// is the whole request as the editor sees it (it includes the worker isolate and
// the copy of the pixels), the median of several runs after a warm-up. One JSON
// line per measurement goes to the log (`DOXORA_LOOK_BENCH`), to
// `look_bench_results.txt` in the app's external files folder and to the screen.
// It never touches the documents of the person.
import 'dart:convert';
import 'dart:io';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/synthetic_scene.dart';

void main() => runApp(const _BenchApp());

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

  void _say(String line) {
    debugPrint('DOXORA_LOOK_BENCH $line');
    _out?.writeAsStringSync(
      '$line${Platform.lineTerminator}',
      mode: FileMode.append,
      flush: true,
    );
    if (mounted) setState(() => _lines.add(line));
  }

  static const int _runs = 9;

  Future<double> _median(Future<void> Function() work) async {
    await work(); // warm-up: the first run pays for the isolate and the caches
    final times = <int>[];
    for (var i = 0; i < _runs; i++) {
      final clock = Stopwatch()..start();
      await work();
      times.add(clock.elapsedMicroseconds);
    }
    times.sort();
    return times[times.length ~/ 2] / 1000;
  }

  Future<void> _run() async {
    final dir = (await getExternalStorageDirectory())!;
    _out = File('${dir.path}/look_bench_results.txt');
    if (_out!.existsSync()) _out!.deleteSync();
    _say(
      jsonEncode({
        'device': Platform.operatingSystemVersion,
        'cores': Platform.numberOfProcessors,
        'runs': _runs,
        'note': 'median ms of the whole request, after one warm-up',
      }),
    );

    // One photo, drawn in plain Dart: a page in perspective on a table.
    final drawing = Stopwatch()..start();
    final scene = makeScene(scenes['perspective']!, w: 1200, h: 1600, seed: 4);
    _say(
      jsonEncode({
        'photo': '1200x1600',
        'drawnMs': drawing.elapsedMilliseconds,
      }),
    );
    const processor = DartImageProcessor();
    final proxy = PhotoProxy(
      path: 'synthetic',
      sourceWidth: 3000,
      sourceHeight: 4000,
      frame: scene.frame,
    );
    final corners = scene.truth!;
    RenderParameters p({
      RenderFilter filter = RenderFilter.original,
      bool shadows = false,
      double sharpness = 0,
      double brightness = 0,
      double contrast = 0,
    }) => RenderParameters(
      corners: corners,
      filter: filter,
      shadowRemoval: shadows,
      sharpness: sharpness,
      brightness: brightness,
      contrast: contrast,
    );

    for (final side in [1200, 800, 240]) {
      final ms = await _median(
        () => processor.warpPreview(proxy, p(), longSide: side),
      );
      _say(jsonEncode({'step': 'straighten', 'longSide': side, 'ms': ms}));
    }

    final looks = <String, RenderParameters>{
      'original': p(),
      'auto (color)': p(filter: RenderFilter.color),
      'grayscale': p(filter: RenderFilter.grayscale),
      'black and white': p(filter: RenderFilter.blackWhite),
      'magic color': p(filter: RenderFilter.magicColor),
      'auto + shadows': p(filter: RenderFilter.color, shadows: true),
      'grayscale + shadows': p(filter: RenderFilter.grayscale, shadows: true),
      'black and white + shadows': p(
        filter: RenderFilter.blackWhite,
        shadows: true,
      ),
      'auto + sharpness 1': p(filter: RenderFilter.color, sharpness: 1),
      'original + brightness and contrast': p(brightness: 0.3, contrast: 0.3),
      'black and white + shadows + sharpness + adjust': p(
        filter: RenderFilter.blackWhite,
        shadows: true,
        sharpness: 1,
        brightness: 0.2,
        contrast: 0.2,
      ),
    };
    for (final side in [1200, 800]) {
      final warped = await processor.warpPreview(proxy, p(), longSide: side);
      for (final entry in looks.entries) {
        final ms = await _median(
          () => processor.lookPreview(warped, entry.value),
        );
        _say(
          jsonEncode({
            'step': 'look',
            'preview': side == 1200 ? 'full 1200' : 'small 800',
            'look': entry.key,
            'ms': ms,
            'size': '${warped.width}x${warped.height}',
          }),
        );
      }
    }

    // What the editor did before the two steps: straighten and look in one.
    for (final filter in [RenderFilter.color, RenderFilter.magicColor]) {
      final ms = await _median(
        () => processor.renderPreview(proxy, p(filter: filter), longSide: 1200),
      );
      _say(
        jsonEncode({
          'step': 'one-step preview (old)',
          'look': filter.name,
          'longSide': 1200,
          'ms': ms,
        }),
      );
    }
    _say('DONE');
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

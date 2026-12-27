// A stand-alone scanner test screen: open the camera, take a photo, find the
// page, let the person drag the corners to the true edges (that gives the real
// accuracy), straighten it, preview every filter, and only then accept.
// Every step is timed and logged to `files/results_camera.txt`, and every step
// is guarded, so a failure shows as a message instead of a spinner that never
// ends. Throwaway spike code.
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'corpus.dart' show decodeFrame;
import 'imaging.dart';
import 'pipeline.dart';

enum _Step { camera, working, review, filters, failed }

class ScanTest extends StatefulWidget {
  const ScanTest({super.key});

  @override
  State<ScanTest> createState() => _ScanTestState();
}

class _ScanTestState extends State<ScanTest> {
  CameraController? _camera;
  _Step _step = _Step.camera;
  String _status = '';
  String _error = '';
  File? _photo;
  Directory? _dir;
  int _shots = 0;

  int _fw = 0, _fh = 0;
  List<Offset> _quad = []; // 0..1 in the photo, tl tr br bl
  List<Offset> _found = [];
  bool _wasFound = false;
  bool _confident = false;
  int _tDetect = 0;

  Map<String, Uint8List> _previews = {};
  String _filter = 'color';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    _dir ??= await getExternalStorageDirectory();
    final cameras = await availableCameras();
    final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back);
    final c = CameraController(back, ResolutionPreset.max, enableAudio: false);
    await c.initialize();
    await c.setFlashMode(FlashMode.off);
    if (mounted) setState(() => _camera = c);
  }

  @override
  void dispose() {
    _camera?.dispose();
    super.dispose();
  }

  void _log(String line) {
    debugPrint('DOXORA_SPIKE $line');
    File('${_dir!.path}/results_camera.txt').writeAsStringSync('$line${Platform.lineTerminator}', mode: FileMode.append, flush: true);
  }

  void _work(String status) => setState(() {
        _step = _Step.working;
        _status = status;
      });

  Future<void> _guard(String what, Future<void> Function() job) async {
    try {
      await job();
    } catch (e, s) {
      _log('FAILED during "$what": $e');
      debugPrint('$s');
      if (mounted) {
        setState(() {
          _step = _Step.failed;
          _error = 'Failed during "$what": $e';
        });
      }
    }
  }

  Future<void> _shoot() => _guard('taking the photo', () async {
        final c = _camera!;
        _work('Taking the photo');
        final sw = Stopwatch()..start();
        final shot = await c.takePicture();
        final tCapture = sw.elapsedMilliseconds;
        final real = Directory('${_dir!.path}/real')..createSync(recursive: true);
        final target = File('${real.path}/cam_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await File(shot.path).copy(target.path);
        await File(shot.path).delete();
        _photo = target;
        _shots++;
        // The camera is released before the heavy work: it holds buffers and a
        // GPU surface that a 12 MP decode does not need to compete with.
        await c.dispose();
        _camera = null;
        _log('${target.uri.pathSegments.last}: taken in $tCapture ms, ${(await target.length() / 1048576).toStringAsFixed(1)} MB, rss ${mb(ProcessInfo.currentRss)} MB');
        await _find(target);
      });

  Future<ui.ImageDescriptor> _describe(File f) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes());
    return ui.ImageDescriptor.encoded(buffer);
  }

  Future<void> _find(File file) async {
    _work('Finding the page');
    final desc = await _describe(file);
    _fw = desc.width;
    _fh = desc.height;
    final scale = 640 / max(_fw, _fh);
    final sWidth = (_fw * scale).round(), sHeight = (_fh * scale).round();
    final sw = Stopwatch()..start();
    final small = await decodeFrame(desc, width: sWidth, height: sHeight);
    final tSmall = sw.elapsedMilliseconds;
    final det = await offload(detectEntry, DetectArgs(TransferableTypedData.fromList([small]), sWidth, sHeight));
    _tDetect = (det.totalUs / 1000).round();
    final q = det.corners == null ? null : unflatten(det.corners!);
    _wasFound = q != null;
    _confident = det.confident;
    _found = q == null
        ? const [Offset(0.1, 0.1), Offset(0.9, 0.1), Offset(0.9, 0.9), Offset(0.1, 0.9)]
        : [for (final p in q) Offset(p.$1 / sWidth, p.$2 / sHeight)];
    _quad = [..._found];
    desc.dispose();
    _log('  ${_fw}x$_fh: small decode $tSmall ms, detect $_tDetect ms, '
        '${_wasFound ? '${det.method}, support ${(100 * det.support).toStringAsFixed(0)}%, weakest side ${(100 * det.minSide).toStringAsFixed(0)}%, ${det.confident ? 'confident' : 'NOT confident'}' : 'NOTHING FOUND'}');
    if (mounted) setState(() => _step = _Step.review);
  }

  Future<Map<String, Uint8List>> _render(int longSide, String label) async {
    final q = [for (final p in _quad) (p.dx * _fw, p.dy * _fh)];
    final pageLong = max(max(dist(q[0], q[1]), dist(q[3], q[2])), max(dist(q[0], q[3]), dist(q[1], q[2])));
    final ds = min(1.0, longSide / pageLong);
    final dw = (_fw * ds).round(), dh = (_fh * ds).round();
    final sw = Stopwatch()..start();
    final desc = await _describe(_photo!);
    final px = await decodeFrame(desc, width: dw, height: dh);
    desc.dispose();
    final tDecode = sw.elapsedMilliseconds;
    final page = await offload(
      pageEntry,
      PageArgs(rgba: TransferableTypedData.fromList([px]), w: dw, h: dh, quad: [for (final v in flatten(q)) v * ds], longSide: longSide, keepFiles: true),
    );
    _log('  $label: decode ${dw}x$dh $tDecode ms, ${page.outW}x${page.outH} page: ${page.ms}, rss ${mb(ProcessInfo.currentRss)} MB, peak ${mb(ProcessInfo.maxRss)} MB');
    return page.files;
  }

  Future<void> _straighten() => _guard('straightening', () async {
        var err = 0.0;
        for (var i = 0; i < 4; i++) {
          err += dist((_quad[i].dx * _fw, _quad[i].dy * _fh), (_found[i].dx * _fw, _found[i].dy * _fh));
        }
        err = err / 4 / sqrt(_fw * _fw + _fh * _fh);
        _log('  corners ${err < 0.0005 ? 'accepted as found' : 'moved by hand'}: mean correction ${(100 * err).toStringAsFixed(2)}% of the diagonal');
        _work('Straightening and filtering (preview)');
        _previews = await _render(900, 'preview');
        _filter = 'color';
        if (mounted) setState(() => _step = _Step.filters);
      });

  Future<void> _accept() => _guard('saving', () async {
        _work('Saving the page at full quality');
        final files = await _render(2339, 'accepted "$_filter"');
        final scans = Directory('${_dir!.path}/scans')..createSync(recursive: true);
        final name = _photo!.uri.pathSegments.last.replaceAll('.jpg', '');
        File('${scans.path}/${name}_$_filter.jpg').writeAsBytesSync(files[_filter]!);
        _log('  saved; the original photo is kept untouched');
        await _backToCamera();
      });

  Future<void> _backToCamera() async {
    setState(() {
      _step = _Step.camera;
      _camera = null;
    });
    await _guard('opening the camera', _start);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Scan test ($_shots photos)')),
      body: switch (_step) {
        _Step.camera => _camera == null ? const Center(child: CircularProgressIndicator()) : CameraPreview(_camera!),
        _Step.working => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const CircularProgressIndicator(), const SizedBox(height: 12), Text(_status)])),
        _Step.review => _review(),
        _Step.filters => _filters(),
        _Step.failed => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_error),
                const SizedBox(height: 16),
                FilledButton(onPressed: _backToCamera, child: const Text('Back to the camera')),
              ]),
            ),
          ),
      },
      floatingActionButton: _step == _Step.camera && _camera != null ? FloatingActionButton.large(onPressed: _shoot, child: const Icon(Icons.camera_alt)) : null,
    );
  }

  Widget _review() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            !_wasFound
                ? 'No page found ($_tDetect ms). Drag the corners to the page.'
                : _confident
                    ? 'Found in $_tDetect ms. Drag the corners onto the real edges if they are off.'
                    : 'Found in $_tDetect ms but NOT confident. Check the corners.',
          ),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: _fw / _fh,
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = box.biggest;
                  return Stack(
                    children: [
                      Positioned.fill(child: Image.file(_photo!, fit: BoxFit.fill, cacheWidth: 900)),
                      Positioned.fill(child: CustomPaint(painter: _QuadPainter(_quad))),
                      for (var i = 0; i < 4; i++)
                        Positioned(
                          left: _quad[i].dx * size.width - 22,
                          top: _quad[i].dy * size.height - 22,
                          child: GestureDetector(
                            onPanUpdate: (d) => setState(() {
                              _quad[i] = Offset(
                                (_quad[i].dx + d.delta.dx / size.width).clamp(0.0, 1.0),
                                (_quad[i].dy + d.delta.dy / size.height).clamp(0.0, 1.0),
                              );
                            }),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.blue.withValues(alpha: 0.35), border: Border.all(color: Colors.white, width: 2)),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            children: [
              OutlinedButton(onPressed: _backToCamera, child: const Text('Retake')),
              FilledButton(onPressed: _straighten, child: const Text('Straighten + preview')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filters() {
    final names = {'color': 'Color', 'gray': 'Grayscale', 'bw': 'Black & White', 'magic': 'Even light'};
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            children: [
              for (final e in names.entries) ChoiceChip(label: Text(e.value), selected: _filter == e.key, onSelected: (_) => setState(() => _filter = e.key)),
            ],
          ),
        ),
        Expanded(child: InteractiveViewer(child: Image.memory(_previews[_filter]!, fit: BoxFit.contain))),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            children: [
              OutlinedButton(onPressed: () => setState(() => _step = _Step.review), child: const Text('Adjust corners')),
              OutlinedButton(onPressed: _backToCamera, child: const Text('Discard')),
              FilledButton(onPressed: _accept, child: const Text('Accept')),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.quad);
  final List<Offset> quad;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon([for (final p in quad) Offset(p.dx * size.width, p.dy * size.height)], true);
    canvas.drawPath(path, Paint()..color = Colors.blue.withValues(alpha: 0.15));
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.redAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _QuadPainter old) => true;
}

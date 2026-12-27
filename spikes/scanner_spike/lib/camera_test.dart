// Spike S1, the camera half: what the `camera` plugin (CameraX on Android)
// gives on the TECNO CM5. Still capture at the highest preset, several in a
// row (multi-page), and the live frame stream that page detection would use.
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;

import 'spike_cv.dart';

String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(1);

Future<List<String>> runCameraTest() async {
  final out = <String>[];
  void say(String s) {
    out.add(s);
    // ignore: avoid_print
    print('DOXORA_SPIKE $s');
  }

  final cameras = await availableCameras();
  for (final c in cameras) {
    say('camera ${c.name} ${c.lensDirection.name} sensorOrientation ${c.sensorOrientation} ${c.lensType.name}');
  }
  final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back);

  for (final preset in const [ResolutionPreset.max, ResolutionPreset.veryHigh]) {
    say('--- preset ${preset.name}');
    final sw = Stopwatch()..start();
    final controller = CameraController(
      back,
      preset,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await controller.initialize();
    say('initialize ${sw.elapsedMilliseconds} ms, preview ${controller.value.previewSize}, aspect ${controller.value.aspectRatio.toStringAsFixed(3)}');
    try {
      await controller.setFocusMode(FocusMode.auto);
      say('focus mode auto ok');
    } catch (e) {
      say('focus mode: $e');
    }
    try {
      await controller.setFlashMode(FlashMode.off);
      say('flash off ok');
    } catch (e) {
      say('flash: $e');
    }
    final minZoom = await controller.getMinZoomLevel();
    final maxZoom = await controller.getMaxZoomLevel();
    say('zoom $minZoom - $maxZoom');

    // Several stills in a row, as in a multi-page scan.
    final times = <int>[];
    for (var i = 0; i < 8; i++) {
      final t = Stopwatch()..start();
      final file = await controller.takePicture();
      times.add(t.elapsedMilliseconds);
      final bytes = await File(file.path).length();
      if (i == 0 || i == 7) {
        final r = Stopwatch()..start();
        final m = cv.imread(file.path);
        final full = r.elapsedMilliseconds;
        say('still ${i + 1}: ${m.cols}x${m.rows} JPEG ${_mb(bytes)} MB, decoded in $full ms (BGR ${_mb(m.cols * m.rows * 3)} MB)');
        m.dispose();
        final r2 = Stopwatch()..start();
        final reduced = cv.imread(file.path, flags: cv.IMREAD_REDUCED_COLOR_4);
        say('  reduced decode (1/4): ${reduced.cols}x${reduced.rows} in ${r2.elapsedMilliseconds} ms');
        reduced.dispose();
      }
      await File(file.path).delete();
    }
    say('8 stills in a row, ms each: $times (rss ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB)');

    // The live stream, and what detecting on it costs.
    if (preset == ResolutionPreset.max) {
      await controller.dispose();
      continue;
    }
    var frames = 0, analysed = 0;
    var firstW = 0, firstH = 0;
    final analysisMs = <int>[];
    final started = Stopwatch()..start();
    var busy = false;
    await controller.startImageStream((CameraImage image) {
      frames++;
      if (frames == 1) {
        firstW = image.width;
        firstH = image.height;
      }
      if (busy) return;
      busy = true;
      final t = Stopwatch()..start();
      final plane = image.planes[0];
      final y = cv.Mat.fromList(image.height, plane.bytesPerRow, cv.MatType.CV_8UC1, plane.bytes);
      final roi = y.region(cv.Rect(0, 0, image.width, image.height));
      final bgr = cv.cvtColor(roi, cv.COLOR_GRAY2BGR);
      detectPage(bgr, work: 480);
      for (final m in [y, roi, bgr]) {
        m.dispose();
      }
      analysisMs.add(t.elapsedMilliseconds);
      analysed++;
      busy = false;
    });
    await Future<void>.delayed(const Duration(seconds: 6));
    await controller.stopImageStream();
    final secs = started.elapsedMilliseconds / 1000;
    analysisMs.sort();
    say(
      'stream ${firstW}x$firstH: $frames frames in ${secs.toStringAsFixed(1)} s = ${(frames / secs).toStringAsFixed(1)} fps delivered; '
      'analysed $analysed (${(analysed / secs).toStringAsFixed(1)}/s on the main isolate), '
      'one analysis (copy + detect) median ${analysisMs.isEmpty ? '-' : analysisMs[analysisMs.length ~/ 2]} ms',
    );
    await controller.dispose();
  }
  say('rss ${_mb(ProcessInfo.currentRss)} MB, peak ${_mb(ProcessInfo.maxRss)} MB');
  return out;
}

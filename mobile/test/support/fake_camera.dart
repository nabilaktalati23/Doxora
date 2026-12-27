import 'dart:async';
import 'dart:typed_data';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/live_page_finder.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:material_ui/material_ui.dart';

/// A camera that does what the test tells it: opens, refuses, takes pictures,
/// hands out frames.
class FakeCameraSource implements CameraSource {
  FakeCameraSource({this.openError, this.aspect = 0.75});

  /// What [open] throws, or null to open.
  CameraUnavailableException? openError;

  /// Holds [open] until completed, to look at the "starting" state.
  Completer<void>? openGate;

  /// Width over height of the preview.
  final double aspect;

  bool captureFails = false;
  Duration captureTook = const Duration(milliseconds: 420);

  int opens = 0;
  int closes = 0;
  int shutters = 0;
  final List<FlashSetting> flashes = [];
  final List<LumaFrame> frames = [];
  bool flashRefused = false;

  @override
  Future<void> open() async {
    opens++;
    final gate = openGate;
    if (gate != null) await gate.future;
    final error = openError;
    if (error != null) throw error;
  }

  @override
  double get previewAspectRatio => aspect;

  @override
  Widget buildPreview(BuildContext context, {Widget? overlay}) {
    return AspectRatio(
      aspectRatio: aspect,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(key: Key('fake-preview'), color: Color(0xFF445566)),
          ?overlay,
        ],
      ),
    );
  }

  @override
  LumaFrame? takeLatestFrame() => frames.isEmpty ? null : frames.removeAt(0);

  @override
  Future<CapturedPhoto> capture() async {
    shutters++;
    if (captureFails) throw StateError('the shutter failed');
    return CapturedPhoto(
      path: '/fake/photo_$shutters.jpg',
      bytes: 3500000,
      took: captureTook,
    );
  }

  @override
  Future<void> setFlash(FlashSetting setting) async {
    if (flashRefused) throw StateError('no flash unit');
    flashes.add(setting);
  }

  @override
  Future<void> close() async {
    closes++;
  }
}

/// A frame that carries no useful pixels: the fake finder never reads them.
LumaFrame emptyFrame() => LumaFrame(
  y: Uint8List(16),
  width: 4,
  height: 4,
  rowStride: 4,
  quarterTurns: 1,
);

/// A page finder that answers from a script instead of looking.
class FakeLiveFinder implements LiveFinder {
  FakeLiveFinder(this.script);

  /// What each analysis returns, in order; the last one repeats.
  final List<LiveResult> script;

  int analysed = 0;
  int closes = 0;

  /// Holds an analysis until completed.
  Completer<void>? gate;

  bool _busy = false;
  int maxConcurrent = 0;
  int _running = 0;

  @override
  bool get busy => _busy;

  @override
  Future<LiveResult> analyse(LumaFrame frame) async {
    _busy = true;
    _running++;
    if (_running > maxConcurrent) maxConcurrent = _running;
    try {
      final g = gate;
      if (g != null) await g.future;
      final index = analysed < script.length ? analysed : script.length - 1;
      analysed++;
      return script[index];
    } finally {
      _running--;
      _busy = false;
    }
  }

  @override
  Future<void> close() async {
    closes++;
  }
}

/// A detection of a page, with corners as fractions of the frame.
LiveResult seen(Quad corners, {bool confident = true}) => LiveResult(
  detection: PageDetection(
    corners: corners,
    confidence: confident ? 0.9 : 0.2,
    isConfident: confident,
    method: DetectionMethod.lines,
    elapsed: const Duration(milliseconds: 20),
  ),
  prepare: const Duration(milliseconds: 4),
  search: const Duration(milliseconds: 20),
);

/// An analysis that found nothing.
const LiveResult nothing = LiveResult(
  detection: null,
  prepare: Duration(milliseconds: 4),
  search: Duration(milliseconds: 18),
);

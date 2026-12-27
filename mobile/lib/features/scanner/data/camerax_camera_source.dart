import 'dart:io';

import 'package:camera/camera.dart';
import 'package:document_app/core/image/live_page_finder.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The camera of the phone through the `camera` plugin (CameraX on Android).
///
/// Everything the plugin does is behind [CameraSource], so the rest of the
/// scanner never imports it.
class CameraXCameraSource implements CameraSource {
  CameraXCameraSource();

  /// A person cannot answer the system's camera question in less than this. If
  /// the plugin reports "denied" faster, no question was shown: Android has
  /// stopped asking (the answer was no, twice), and only Settings can help.
  static const Duration promptFloor = Duration(milliseconds: 250);

  CameraController? _controller;
  CameraDescription? _description;
  CameraImage? _latest;
  bool _fresh = false;

  @override
  Future<void> open() async {
    await close();
    final List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      throw CameraUnavailableException(CameraUnavailableReason.failed, e.code);
    }
    if (cameras.isEmpty) {
      throw const CameraUnavailableException(CameraUnavailableReason.noCamera);
    }
    final description = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    // The highest preset: it is the one that makes a 12 megapixel still. The
    // frames for the page finder are a separate, smaller stream.
    final controller = CameraController(
      description,
      ResolutionPreset.max,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    final asked = Stopwatch()..start();
    try {
      await controller.initialize();
    } on CameraException catch (e) {
      await controller.dispose();
      if (e.code.startsWith('CameraAccessDenied') ||
          e.code == 'CameraAccessRestricted') {
        throw CameraUnavailableException(
          asked.elapsed < promptFloor
              ? CameraUnavailableReason.permissionBlocked
              : CameraUnavailableReason.permissionDenied,
          e.code,
        );
      }
      throw CameraUnavailableException(
        CameraUnavailableReason.failed,
        '${e.code}: ${e.description}',
      );
    }
    try {
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await controller.setFlashMode(FlashMode.off);
      await controller.startImageStream((image) {
        _latest = image;
        _fresh = true;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      throw CameraUnavailableException(
        CameraUnavailableReason.failed,
        '${e.code}: ${e.description}',
      );
    }
    _controller = controller;
    _description = description;
  }

  @override
  double get previewAspectRatio {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return 3 / 4;
    return 1 / c.value.aspectRatio;
  }

  @override
  Widget buildPreview(BuildContext context, {Widget? overlay}) {
    final c = _controller;
    if (c == null) return const SizedBox.shrink();
    return CameraPreview(c, child: overlay);
  }

  @override
  LumaFrame? takeLatestFrame() {
    final image = _latest;
    final description = _description;
    if (image == null || !_fresh || description == null) return null;
    _fresh = false;
    final plane = image.planes[0];
    return LumaFrame(
      y: plane.bytes,
      width: image.width,
      height: image.height,
      rowStride: plane.bytesPerRow,
      quarterTurns: (description.sensorOrientation ~/ 90) % 4,
    );
  }

  @override
  Future<CapturedPhoto> capture() async {
    final controller = _controller;
    if (controller == null) throw StateError('the camera is not open');
    final clock = Stopwatch()..start();
    final file = await controller.takePicture();
    final bytes = await File(file.path).length();
    return CapturedPhoto(path: file.path, bytes: bytes, took: clock.elapsed);
  }

  @override
  Future<void> setFlash(FlashSetting setting) async {
    final controller = _controller;
    if (controller == null) return;
    await controller.setFlashMode(switch (setting) {
      FlashSetting.off => FlashMode.off,
      FlashSetting.auto => FlashMode.auto,
      FlashSetting.torch => FlashMode.torch,
    });
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    _description = null;
    _latest = null;
    _fresh = false;
    if (controller == null) return;
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (_) {
      // Closing must not fail because the stream was already gone.
    }
    await controller.dispose();
  }
}

import 'package:document_app/core/image/live_page_finder.dart';
import 'package:flutter/widgets.dart';

/// What the light of the scanner does.
enum FlashSetting {
  /// No light.
  off,

  /// The flash fires for the picture when the scene is dark.
  auto,

  /// The light stays on while the scanner is open, which also helps the page
  /// finder in a dim room.
  torch,
}

/// Why the camera cannot be used.
enum CameraUnavailableReason {
  /// The person said no to the system's question.
  permissionDenied,

  /// The system did not ask: the answer was no, twice, and Android no longer
  /// shows the question. Only the phone's Settings can change it.
  permissionBlocked,

  /// The phone has no camera the app can use.
  noCamera,

  /// Anything else: the camera is busy, or failed to start.
  failed,
}

/// Raised by [CameraSource.open] when the camera cannot be used.
class CameraUnavailableException implements Exception {
  const CameraUnavailableException(this.reason, [this.detail]);

  final CameraUnavailableReason reason;
  final String? detail;

  @override
  String toString() =>
      'CameraUnavailableException(${reason.name}${detail == null ? '' : ': $detail'})';
}

/// A picture taken by the shutter: a JPEG file at the sensor's full resolution.
class CapturedPhoto {
  const CapturedPhoto({
    required this.path,
    required this.bytes,
    required this.took,
  });

  final String path;
  final int bytes;

  /// From pressing the shutter to having the file.
  final Duration took;
}

/// The camera, as the scanner needs it: a live preview, the latest small frame
/// for the page finder, a shutter, a light. It knows nothing about pages.
///
/// Pictures cross this boundary as files and as one small luminance plane,
/// never as decoded bitmaps of full size (the architecture of the scanner,
/// section 8.3.1 of the roadmap).
abstract interface class CameraSource {
  /// Opens the camera, asking the person for permission if that is needed.
  /// Throws [CameraUnavailableException] if it cannot be used.
  Future<void> open();

  /// Width over height of the preview as the person sees it (upright).
  double get previewAspectRatio;

  /// The live picture, with [overlay] drawn over exactly the picture (the frame
  /// around the page). Only valid after [open].
  Widget buildPreview(BuildContext context, {Widget? overlay});

  /// The newest frame since the last call, or null if there is none yet. The
  /// frames the finder does not take are never copied.
  LumaFrame? takeLatestFrame();

  /// Takes a full-resolution picture into a file.
  Future<CapturedPhoto> capture();

  Future<void> setFlash(FlashSetting setting);

  /// Releases the camera. Safe to call twice.
  Future<void> close();
}

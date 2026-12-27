import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/live_page_finder.dart';

/// Whether a measuring build records what the camera saw and what the scanner
/// did with it (`--dart-define=DOXORA_SCANNER_RECORD=true`). Never in a normal
/// build: the recording is for measuring the steadiness of the page frame by
/// replaying the same pictures through different code.
const bool scannerRecording = bool.fromEnvironment('DOXORA_SCANNER_RECORD');

/// A record of one visit to the scanner, one entry per analysed frame.
abstract interface class ScanRecording {
  /// One analysed frame: when, what the finder said (and the small picture it
  /// looked at, if the finder kept it), and the frame the person was shown.
  void record({
    required Duration at,
    required LiveResult result,
    required Quad? shown,
  });

  Future<void> close();
}

/// Opens a recording for a visit to the scanner.
typedef ScanRecordingFactory = Future<ScanRecording> Function();

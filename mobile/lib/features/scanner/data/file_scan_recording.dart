import 'dart:convert';
import 'dart:io';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/live_page_finder.dart';
import 'package:document_app/features/scanner/domain/scan_recording.dart';
import 'package:path_provider/path_provider.dart';

/// Writes a recording into the app's external files folder, where `adb pull`
/// can read it: `scan_record/<time>/log.jsonl` (one JSON line per analysed
/// frame) and `frames.bin` (the small pictures, one after the other, as
/// `width * height` bytes each, the sizes being in the log).
class FileScanRecording implements ScanRecording {
  FileScanRecording._(this.directory, this._log, this._frames, this.maxFrames);

  final Directory directory;
  final IOSink _log;
  final IOSink _frames;
  final int maxFrames;
  int _count = 0;

  /// A new recording of at most [maxFrames] frames.
  static Future<FileScanRecording> open({int maxFrames = 500}) async {
    final base = await getExternalStorageDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final dir = Directory('${base!.path}/scan_record/$stamp')
      ..createSync(recursive: true);
    return FileScanRecording._(
      dir,
      File('${dir.path}/log.jsonl').openWrite(),
      File('${dir.path}/frames.bin').openWrite(),
      maxFrames,
    );
  }

  @override
  void record({
    required Duration at,
    required LiveResult result,
    required Quad? shown,
  }) {
    if (_count >= maxFrames) return;
    final d = result.detection;
    final frame = result.frame;
    _log.writeln(
      jsonEncode({
        'i': _count,
        't': at.inMilliseconds,
        'w': frame?.width,
        'h': frame?.height,
        'found': d != null,
        'confident': d?.isConfident ?? false,
        'confidence': d?.confidence,
        'method': d?.method.name,
        'raw': d?.corners.toList(),
        'shown': shown?.toList(),
        'prepareUs': result.prepare.inMicroseconds,
        'searchUs': result.search.inMicroseconds,
      }),
    );
    if (frame != null) _frames.add(frame.pixels);
    _count++;
  }

  @override
  Future<void> close() async {
    await _log.flush();
    await _log.close();
    await _frames.flush();
    await _frames.close();
  }
}

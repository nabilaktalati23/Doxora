import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:document_app/core/image/dart/camera_frame.dart';
import 'package:document_app/core/image/dart/dart_page_detector.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/page_detector.dart';

/// One luminance plane of a camera frame, with what is needed to read it.
class LumaFrame {
  const LumaFrame({
    required this.y,
    required this.width,
    required this.height,
    required this.rowStride,
    required this.quarterTurns,
  });

  final Uint8List y;
  final int width;
  final int height;
  final int rowStride;

  /// Clockwise quarter turns that make the frame upright.
  final int quarterTurns;
}

/// What one analysed frame gave.
class LiveResult {
  const LiveResult({
    required this.detection,
    required this.prepare,
    required this.search,
    this.frame,
  });

  /// The page, as fractions of the upright frame, or null.
  final PageDetection? detection;

  /// Time to make the small upright picture, and to search it (in the worker).
  final Duration prepare;
  final Duration search;

  /// The small upright picture that was searched, only when the finder was
  /// started to keep it (a measuring build recording what the camera saw).
  final GrayFrame? frame;
}

/// Something that analyses camera frames one at a time; the live finder, or a
/// fake in tests.
abstract interface class LiveFinder {
  /// Whether a frame is being analysed.
  bool get busy;

  /// Analyses [frame]. Must not be called while [busy].
  Future<LiveResult> analyse(LumaFrame frame);

  Future<void> close();
}

/// A page finder that lives as long as the camera does: one background isolate,
/// started once, taking one camera frame at a time. Spawning an isolate for
/// every frame would cost more than the frame is worth.
///
/// It never queues: while a frame is being analysed, [busy] is true and the
/// caller drops the frames that arrive, so the analysis always runs on a fresh
/// picture and nothing piles up behind a slow one.
class LivePageFinder implements LiveFinder {
  LivePageFinder._(
    this._isolate,
    this._send,
    this._replies,
    this._listening,
    this._keepFrames,
  );

  final Isolate _isolate;
  final SendPort _send;
  final ReceivePort _replies;
  final StreamSubscription<dynamic> _listening;
  final bool _keepFrames;
  Completer<LiveResult>? _pending;
  bool _closed = false;

  /// Starts the worker. With [keepFrames] every result also carries the small
  /// picture that was searched (for recording; costs one copy per frame).
  static Future<LivePageFinder> start({bool keepFrames = false}) async {
    final replies = ReceivePort();
    final ready = Completer<SendPort>();
    LivePageFinder? finder;
    final listening = replies.listen((message) {
      if (message is SendPort && !ready.isCompleted) {
        ready.complete(message);
      } else {
        finder?._onReply(message);
      }
    });
    final isolate = await Isolate.spawn(_worker, replies.sendPort);
    final send = await ready.future;
    return finder = LivePageFinder._(
      isolate,
      send,
      replies,
      listening,
      keepFrames,
    );
  }

  @override
  bool get busy => _pending != null;

  @override
  Future<LiveResult> analyse(LumaFrame frame) {
    if (_closed) throw StateError('the finder is closed');
    if (_pending != null) throw StateError('a frame is already being analysed');
    final completer = Completer<LiveResult>();
    _pending = completer;
    _send.send(
      _Job(
        TransferableTypedData.fromList([frame.y]),
        frame.width,
        frame.height,
        frame.rowStride,
        frame.quarterTurns,
        _keepFrames,
      ),
    );
    return completer.future;
  }

  void _onReply(dynamic message) {
    final completer = _pending;
    _pending = null;
    if (completer == null) return;
    if (message is _Reply) {
      final c = message.corners;
      completer.complete(
        LiveResult(
          detection: c == null
              ? null
              : PageDetection(
                  corners: Quad.fromList(c),
                  confidence: message.confidence,
                  isConfident: message.confident,
                  method: DetectionMethod.values[message.method],
                  elapsed: Duration(microseconds: message.searchMicros),
                ),
          prepare: Duration(microseconds: message.prepareMicros),
          search: Duration(microseconds: message.searchMicros),
          frame: message.gray == null
              ? null
              : GrayFrame(message.grayWidth, message.grayHeight, message.gray),
        ),
      );
    } else {
      completer.completeError(StateError('the page finder failed: $message'));
    }
  }

  /// Stops the worker. A frame still being analysed completes with an error.
  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _isolate.kill(priority: Isolate.immediate);
    await _listening.cancel();
    _replies.close();
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(StateError('the finder was closed'));
    }
  }
}

class _Job {
  _Job(
    this.y,
    this.width,
    this.height,
    this.rowStride,
    this.quarterTurns,
    this.keepGray,
  );

  final TransferableTypedData y;
  final int width;
  final int height;
  final int rowStride;
  final int quarterTurns;
  final bool keepGray;
}

class _Reply {
  _Reply(
    this.corners,
    this.confidence,
    this.confident,
    this.method,
    this.prepareMicros,
    this.searchMicros, [
    this.gray,
    this.grayWidth = 0,
    this.grayHeight = 0,
  ]);

  final List<double>? corners;
  final double confidence;
  final bool confident;
  final int method;
  final int prepareMicros;
  final int searchMicros;
  final Uint8List? gray;
  final int grayWidth;
  final int grayHeight;
}

void _worker(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  inbox.listen((message) {
    if (message is! _Job) return;
    try {
      final sw = Stopwatch()..start();
      final gray = grayFromYPlane(
        y: message.y.materialize().asUint8List(),
        width: message.width,
        height: message.height,
        rowStride: message.rowStride,
        quarterTurns: message.quarterTurns,
      );
      final prepare = sw.elapsedMicroseconds;
      sw.reset();
      final found = findPageInGray(gray);
      final search = sw.elapsedMicroseconds;
      final kept = message.keepGray ? gray.pixels : null;
      toMain.send(
        found == null
            ? _Reply(
                null,
                0,
                false,
                0,
                prepare,
                search,
                kept,
                gray.width,
                gray.height,
              )
            : _Reply(
                found.corners.toList(),
                found.confidence,
                found.isConfident,
                found.method.index,
                prepare,
                search,
                kept,
                gray.width,
                gray.height,
              ),
      );
    } catch (e) {
      toMain.send('$e');
    }
  });
}

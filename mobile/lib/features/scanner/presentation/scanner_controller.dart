import 'dart:async';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/live_page_finder.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/page_tracker.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';
import 'package:document_app/features/scanner/domain/scan_recording.dart';
import 'package:document_app/features/scanner/domain/scanner_stats.dart';
import 'package:flutter/foundation.dart';

/// Where the scanner is in opening the camera.
enum ScannerStage {
  /// Opening the camera (the system's question may be on the screen).
  starting,

  /// The camera is live.
  ready,

  /// The person said no; asking again will show the question again.
  denied,

  /// Android no longer asks; only the phone's Settings can allow the camera.
  blocked,

  /// The phone has no camera the app can use.
  noCamera,

  /// The camera failed to start for another reason.
  failed,
}

/// Starts the page finder's worker.
typedef FinderFactory = Future<LiveFinder> Function();

/// The state of the scanner screen: the camera's stage, the light, the pictures
/// taken, and the page the finder sees right now.
///
/// It owns the live loop: it takes the newest camera frame when the finder is
/// free, waits [analysisGap] between analyses so the preview keeps its share of
/// the processor, and drops every frame in between. The frame it shows is what
/// a [PageTracker] makes of the finder's answers: steadied, admitted only when
/// confident, and kept briefly when the answers stop.
class ScannerController extends ChangeNotifier {
  ScannerController({
    required this.camera,
    required this.session,
    this.finderFactory,
    this.analysisGap = const Duration(milliseconds: 20),
    PageTracker? tracker,
    DateTime Function()? clock,
    ScannerStats? stats,
    this.recordingFactory,
  }) : _clock = clock ?? DateTime.now,
       _tracker = tracker ?? PageTracker(),
       stats = stats ?? ScannerStats();

  final CameraSource camera;

  /// Where each captured page is saved the moment it is taken.
  final ScanSession session;
  final Duration analysisGap;
  final DateTime Function() _clock;

  /// Starts the page finder; the live one when null.
  final FinderFactory? finderFactory;

  /// Opens a recording of the visit (measuring builds only).
  final ScanRecordingFactory? recordingFactory;
  ScanRecording? _recording;
  DateTime? _began;
  final ScannerStats stats;

  final PageTracker _tracker;

  /// The page to show now, steadied by the tracker; null when none is held.
  /// Listened to by the frame overlay alone, so only it repaints.
  final ValueNotifier<Quad?> page = ValueNotifier<Quad?>(null);

  /// How long a still page is held in view before the automatic shutter fires.
  /// It counts from the moment the tracker calls the page steady, so the picture
  /// is taken about a second after the page stops moving.
  static const Duration autoCaptureHold = Duration(milliseconds: 700);

  /// Whether the page has stayed still long enough to be captured: the moment
  /// the automatic shutter's countdown may start.
  final ValueNotifier<bool> steady = ValueNotifier<bool>(false);

  /// Whether the countdown to an automatic picture should be running now:
  /// automatic capture is on, the camera is ready and idle, the page is steady,
  /// and it is not the same page that was just captured. The screen runs the
  /// ring for [autoCaptureHold] while this is true and takes the picture when it
  /// ends; any change to false stops it.
  final ValueNotifier<bool> armed = ValueNotifier<bool>(false);

  bool _autoCapture = true;

  /// Set after a picture so that the page just taken is not taken again: the
  /// countdown waits until the page has moved or left the view.
  bool _needsRelease = false;

  /// Whether the shutter fires by itself when a page is held still.
  bool get autoCapture => _autoCapture;

  void setAutoCapture(bool value) {
    if (_autoCapture == value) return;
    _autoCapture = value;
    _updateArmed();
    notifyListeners();
  }

  void _updateArmed() {
    if (_disposed) return;
    armed.value =
        _autoCapture &&
        _stage == ScannerStage.ready &&
        !_capturing &&
        !_needsRelease &&
        steady.value;
  }

  /// How long the page has been still.
  Duration get steadyFor => _steadyFor;
  Duration _steadyFor = Duration.zero;

  ScannerStage _stage = ScannerStage.starting;
  FlashSetting _flash = FlashSetting.off;
  bool _capturing = false;
  bool _captureFailed = false;
  bool _saveFailed = false;
  bool _disposed = false;
  int _generation = 0;
  LiveFinder? _finder;
  Timer? _statsTimer;

  ScannerStage get stage => _stage;
  FlashSetting get flash => _flash;
  bool get capturing => _capturing;

  /// Whether the last shutter press failed (cleared by the next one).
  bool get captureFailed => _captureFailed;

  /// Whether the last picture was taken but could not be saved as a page.
  bool get saveFailed => _saveFailed;

  /// Pages in the scanned document, those saved in this visit and, when the
  /// visit adds to an existing scan, those that were already there.
  int get captured => session.pageCount;

  /// The pages saved in this visit, in the order they were taken.
  List<ScanPage> get pages => session.added;

  /// Opens the camera and, if that works, the live page finder. Safe to call
  /// again (to retry, or after the app came back to the front).
  Future<void> start() async {
    if (_disposed) return;
    final generation = ++_generation;
    _setStage(ScannerStage.starting);
    try {
      await camera.open();
    } on CameraUnavailableException catch (e) {
      if (_stale(generation)) return;
      _setStage(switch (e.reason) {
        CameraUnavailableReason.permissionDenied => ScannerStage.denied,
        CameraUnavailableReason.permissionBlocked => ScannerStage.blocked,
        CameraUnavailableReason.noCamera => ScannerStage.noCamera,
        CameraUnavailableReason.failed => ScannerStage.failed,
      });
      return;
    } catch (_) {
      if (_stale(generation)) return;
      _setStage(ScannerStage.failed);
      return;
    }
    if (_stale(generation)) {
      await camera.close();
      return;
    }
    try {
      _recording = await recordingFactory?.call();
      _began = _clock();
      final factory = finderFactory;
      _finder = factory != null
          ? await factory()
          : await LivePageFinder.start(keepFrames: _recording != null);
    } catch (_) {
      // Without the finder the camera still works; the frame is just not drawn.
      _finder = null;
    }
    if (_stale(generation)) {
      await _finder?.close();
      _finder = null;
      await camera.close();
      return;
    }
    if (_flash != FlashSetting.off) {
      unawaited(camera.setFlash(_flash).catchError((_) {}));
    }
    _setStage(ScannerStage.ready);
    if (scannerStatsLogged) {
      _statsTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => stats.log(),
      );
    }
    unawaited(_loop(generation));
  }

  /// A start that has been replaced by a later one, or a controller that is gone.
  bool _stale(int generation) => _disposed || generation != _generation;

  Future<void> _loop(int generation) async {
    while (!_stale(generation) && _stage == ScannerStage.ready) {
      final finder = _finder;
      final frame = camera.takeLatestFrame();
      if (finder == null || frame == null) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        continue;
      }
      final began = _clock();
      try {
        final result = await finder.analyse(frame);
        if (_stale(generation)) return;
        _apply(result);
      } catch (_) {
        if (_stale(generation)) return;
        // One failed analysis is not the end of the camera: carry on.
      }
      final wait = analysisGap - _clock().difference(began);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
  }

  void _apply(LiveResult result) {
    final d = result.detection;
    stats.analysis(
      prepare: result.prepare,
      search: result.search,
      pageFound: d != null && d.isConfident,
    );
    final now = _clock();
    final began = _began ?? now;
    final tracked = _tracker.update(d, now.difference(began));
    page.value = tracked?.corners;
    _steadyFor = tracked?.steadyFor ?? Duration.zero;
    steady.value = tracked?.steady ?? false;
    if (!steady.value) _needsRelease = false;
    _updateArmed();
    _recording?.record(
      at: now.difference(began),
      result: result,
      shown: page.value,
    );
  }

  /// Off, then automatic, then the light on, then off again.
  Future<void> cycleFlash() async {
    if (_stage != ScannerStage.ready) return;
    final next =
        FlashSetting.values[(_flash.index + 1) % FlashSetting.values.length];
    try {
      await camera.setFlash(next);
      _flash = next;
      notifyListeners();
    } catch (_) {
      // The phone refused (no flash unit): the setting stays as it was.
    }
  }

  /// The shutter. Takes the picture, saves it as the next page of the scanned
  /// document, and returns the saved page, or null if the picture could not be
  /// taken or saved (then [captureFailed] is true and nothing is left behind).
  Future<ScanPage?> capture() async {
    if (_stage != ScannerStage.ready || _capturing) return null;
    _capturing = true;
    _captureFailed = false;
    _saveFailed = false;
    _updateArmed();
    notifyListeners();
    try {
      final photo = await camera.capture();
      stats.shutter(photo.took);
      final saving = Stopwatch()..start();
      try {
        final page = await session.save(photo);
        stats.saved(saving.elapsed);
        return page;
      } catch (_) {
        _saveFailed = true;
        _captureFailed = true;
        return null;
      }
    } catch (_) {
      _captureFailed = true;
      return null;
    } finally {
      _capturing = false;
      // The same page, still in view and still, is not taken a second time.
      if (steady.value) _needsRelease = true;
      _updateArmed();
      if (!_disposed) notifyListeners();
    }
  }

  /// Lets go of the camera (the app went to the background) without forgetting
  /// the pictures taken. [start] opens it again.
  Future<void> pause() async {
    if (_disposed) return;
    _generation++;
    _statsTimer?.cancel();
    final finder = _finder;
    _finder = null;
    _tracker.reset();
    page.value = null;
    steady.value = false;
    _needsRelease = false;
    _updateArmed();
    _setStage(ScannerStage.starting);
    await finder?.close();
    await camera.close();
  }

  void _setStage(ScannerStage stage) {
    if (_stage == stage) return;
    _stage = stage;
    _updateArmed();
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    _statsTimer?.cancel();
    stats.log();
    unawaited(_recording?.close());
    _recording = null;
    final finder = _finder;
    _finder = null;
    unawaited(finder?.close());
    unawaited(camera.close());
    page.dispose();
    steady.dispose();
    armed.dispose();
    super.dispose();
  }
}

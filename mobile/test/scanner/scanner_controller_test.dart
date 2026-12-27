// The state of the scanner (features/scanner/presentation/scanner_controller.dart):
// opening the camera and each way it can refuse, the live loop, the light, the
// shutter and letting go of the camera.
import 'dart:async';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/live_page_finder.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/page_tracker.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_camera.dart';
import '../support/fake_scan_session.dart';

final _page = Quad((0.1, 0.1), (0.9, 0.12), (0.88, 0.9), (0.12, 0.88));

/// Waits, in real time, until [test] is true (the loop runs on real timers).
Future<void> _until(bool Function() test, {int ms = 2000}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (!test()) {
    if (DateTime.now().isAfter(end)) fail('timed out waiting');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

ScannerController _make(
  FakeCameraSource camera,
  FakeLiveFinder finder, {
  DateTime Function()? clock,
  FakeScanSession? session,
}) => ScannerController(
  camera: camera,
  session: session ?? FakeScanSession(),
  finderFactory: () async => finder,
  analysisGap: Duration.zero,
  clock: clock,
);

void main() {
  group('opening the camera', () {
    test('goes from starting to ready', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      expect(c.stage, ScannerStage.starting);
      await c.start();
      expect(c.stage, ScannerStage.ready);
      expect(camera.opens, 1);
    });

    test('says starting while the camera is opening', () async {
      final camera = FakeCameraSource()..openGate = Completer<void>();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      final started = c.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.stage, ScannerStage.starting);
      camera.openGate!.complete();
      await started;
      expect(c.stage, ScannerStage.ready);
    });

    final refusals = {
      CameraUnavailableReason.permissionDenied: ScannerStage.denied,
      CameraUnavailableReason.permissionBlocked: ScannerStage.blocked,
      CameraUnavailableReason.noCamera: ScannerStage.noCamera,
      CameraUnavailableReason.failed: ScannerStage.failed,
    };
    for (final entry in refusals.entries) {
      test(
        '${entry.key.name} leads to the ${entry.value.name} stage',
        () async {
          final camera = FakeCameraSource(
            openError: CameraUnavailableException(entry.key),
          );
          final c = _make(camera, FakeLiveFinder([nothing]));
          addTearDown(c.dispose);
          await c.start();
          expect(c.stage, entry.value);
        },
      );
    }

    test('an unexpected error is a failure, not a crash', () async {
      final camera = _ThrowingCamera();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      expect(c.stage, ScannerStage.failed);
    });

    test('trying again after a refusal opens the camera again', () async {
      final camera = FakeCameraSource(
        openError: const CameraUnavailableException(
          CameraUnavailableReason.permissionDenied,
        ),
      );
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      expect(c.stage, ScannerStage.denied);
      camera.openError = null; // the person allowed it
      await c.start();
      expect(c.stage, ScannerStage.ready);
      expect(camera.opens, 2);
    });

    test('works without the page finder: the camera is still live', () async {
      final camera = FakeCameraSource();
      final c = ScannerController(
        camera: camera,
        session: FakeScanSession(),
        finderFactory: () async => throw StateError('no isolate'),
        analysisGap: Duration.zero,
      );
      addTearDown(c.dispose);
      await c.start();
      expect(c.stage, ScannerStage.ready);
      expect(c.page.value, isNull);
    });

    test('leaving while the camera is still opening lets go of it', () async {
      final camera = FakeCameraSource()..openGate = Completer<void>();
      final finder = FakeLiveFinder([nothing]);
      final c = _make(camera, finder);
      final started = c.start();
      c.dispose();
      camera.openGate!.complete();
      await started;
      expect(camera.closes, greaterThanOrEqualTo(1));
    });
  });

  group('the live page frame', () {
    test(
      'shows the page once the finder has agreed on it three times',
      () async {
        final camera = FakeCameraSource()
          ..frames.addAll([emptyFrame(), emptyFrame()]);
        final finder = FakeLiveFinder([seen(_page)]);
        final c = _make(camera, finder);
        addTearDown(c.dispose);
        await c.start();
        await _until(() => finder.analysed >= 2);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(c.page.value, isNull, reason: 'two answers are not enough');
        camera.frames.add(emptyFrame());
        await _until(() => c.page.value != null);
        expect(quadDistance(c.page.value!, _page), lessThan(1e-9));
        expect(c.stats.found, greaterThanOrEqualTo(1));
      },
    );

    test('an answer it does not believe does not draw a frame', () async {
      final camera = FakeCameraSource()
        ..frames.addAll([for (var i = 0; i < 6; i++) emptyFrame()]);
      final finder = FakeLiveFinder([seen(_page, confident: false)]);
      final c = _make(camera, finder);
      addTearDown(c.dispose);
      await c.start();
      await _until(() => finder.analysed >= 5);
      expect(c.page.value, isNull);
    });

    test(
      'keeps the frame for a moment when the page is lost, then removes it',
      () async {
        var now = DateTime(2026, 12, 8, 10);
        final camera = FakeCameraSource();
        final finder = FakeLiveFinder([
          seen(_page),
          seen(_page),
          seen(_page),
          nothing,
        ]);
        final c = _make(camera, finder, clock: () => now);
        addTearDown(c.dispose);
        camera.frames.addAll([for (var i = 0; i < 3; i++) emptyFrame()]);
        await c.start();
        await _until(() => c.page.value != null);
        // Lost, but not for long: the frame stays.
        now = now.add(const Duration(milliseconds: 300));
        camera.frames.add(emptyFrame());
        await _until(() => finder.analysed >= 4);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(c.page.value, isNotNull);
        // Lost for long enough: it goes.
        now = now.add(const Duration(milliseconds: 900));
        camera.frames.add(emptyFrame());
        await _until(() => finder.analysed >= 5);
        await _until(() => c.page.value == null);
      },
    );

    test(
      'analyses one frame at a time and drops the frames that arrive meanwhile',
      () async {
        final camera = FakeCameraSource();
        final finder = FakeLiveFinder([nothing])..gate = Completer<void>();
        final c = _make(camera, finder);
        addTearDown(c.dispose);
        await c.start();
        camera.frames.addAll([emptyFrame(), emptyFrame(), emptyFrame()]);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(finder.maxConcurrent, 1);
        expect(finder.analysed, 0);
        finder.gate!.complete();
        await _until(() => finder.analysed >= 3);
        expect(finder.maxConcurrent, 1);
      },
    );

    test('a failed analysis does not stop the loop', () async {
      final camera = FakeCameraSource();
      final finder = _FlakyFinder();
      final c = ScannerController(
        camera: camera,
        session: FakeScanSession(),
        finderFactory: () async => finder,
        analysisGap: Duration.zero,
      );
      addTearDown(c.dispose);
      await c.start();
      camera.frames.addAll([emptyFrame(), emptyFrame(), emptyFrame()]);
      await _until(() => finder.calls >= 3);
      expect(c.stage, ScannerStage.ready);
    });

    test('records how long the analyses took', () async {
      final camera = FakeCameraSource()
        ..frames.addAll([emptyFrame(), emptyFrame()]);
      final c = _make(camera, FakeLiveFinder([seen(_page)]));
      addTearDown(c.dispose);
      await c.start();
      await _until(() => c.stats.analysed >= 2);
      expect(c.stats.searchMedianMs, closeTo(20, 0.5));
      expect(c.stats.summary(), contains('analysed'));
    });
  });

  group('the light', () {
    test('goes off, automatic, on, and round again', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      expect(c.flash, FlashSetting.off);
      for (final expected in [
        FlashSetting.auto,
        FlashSetting.torch,
        FlashSetting.off,
      ]) {
        await c.cycleFlash();
        expect(c.flash, expected);
      }
      expect(camera.flashes, [
        FlashSetting.auto,
        FlashSetting.torch,
        FlashSetting.off,
      ]);
    });

    test('stays as it was when the phone has no flash', () async {
      final camera = FakeCameraSource()..flashRefused = true;
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      await c.cycleFlash();
      expect(c.flash, FlashSetting.off);
    });

    test('does nothing while the camera is not open', () async {
      final camera = FakeCameraSource(
        openError: const CameraUnavailableException(
          CameraUnavailableReason.permissionDenied,
        ),
      );
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      await c.cycleFlash();
      expect(camera.flashes, isEmpty);
    });
  });

  group('the shutter', () {
    test('takes a picture, counts it and remembers how long it took', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      final photo = await c.capture();
      expect(photo, isNotNull);
      expect(c.captured, 1);
      expect(c.stats.shutterMillis, [420]);
      await c.capture();
      expect(c.captured, 2);
      expect(c.pages.length, 2);
    });

    test('a press while a picture is being taken is ignored', () async {
      final camera = _SlowShutter();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      final first = c.capture();
      expect(c.capturing, isTrue);
      expect(await c.capture(), isNull);
      camera.release.complete();
      await first;
      expect(c.capturing, isFalse);
      expect(camera.shutters, 1);
    });

    test('a failed picture says so and is not counted', () async {
      final camera = FakeCameraSource()..captureFails = true;
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      await c.start();
      expect(await c.capture(), isNull);
      expect(c.captureFailed, isTrue);
      expect(c.captured, 0);
      camera.captureFails = false;
      expect(await c.capture(), isNotNull);
      expect(c.captureFailed, isFalse);
    });

    test('does nothing before the camera is ready', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      expect(await c.capture(), isNull);
      expect(camera.shutters, 0);
    });
  });

  group('letting go', () {
    test('pausing releases the camera and the finder, keeps the pictures, and starting again reopens it', () async {
      final camera = FakeCameraSource();
      final finder = FakeLiveFinder([seen(_page)]);
      final c = _make(camera, finder);
      addTearDown(c.dispose);
      camera.frames.addAll([for (var i = 0; i < 6; i++) emptyFrame()]);
      await c.start();
      await c.capture();
      await _until(() => c.page.value != null);
      await c.pause();
      expect(camera.closes, 1);
      expect(finder.closes, 1);
      expect(c.stage, ScannerStage.starting);
      expect(c.page.value, isNull);
      expect(c.captured, 1);
      await c.start();
      expect(c.stage, ScannerStage.ready);
      expect(camera.opens, 2);
    });

    test(
      'leaving the scanner closes everything and keeps the pages taken',
      () async {
        final camera = FakeCameraSource();
        final finder = FakeLiveFinder([nothing]);
        final session = FakeScanSession();
        final c = _make(camera, finder, session: session);
        await c.start();
        await c.capture();
        c.dispose();
        await _until(() => finder.closes == 1);
        expect(camera.closes, greaterThanOrEqualTo(1));
        expect(session.saved.length, 1, reason: 'saved when it was taken');
        expect(session.outcome?.pageCount, 1);
      },
    );

    test('disposing twice is harmless', () async {
      final c = _make(FakeCameraSource(), FakeLiveFinder([nothing]));
      await c.start();
      c.dispose();
      c.dispose();
    });
  });
}

class _ThrowingCamera extends FakeCameraSource {
  @override
  Future<void> open() async => throw const FormatException('surprise');
}

class _SlowShutter extends FakeCameraSource {
  final Completer<void> release = Completer<void>();

  @override
  Future<CapturedPhoto> capture() async {
    shutters++;
    await release.future;
    return const CapturedPhoto(
      path: '/fake/slow.jpg',
      bytes: 1,
      took: Duration(milliseconds: 5),
    );
  }
}

class _FlakyFinder extends FakeLiveFinder {
  _FlakyFinder() : super([nothing]);
  int calls = 0;

  @override
  Future<LiveResult> analyse(LumaFrame frame) async {
    calls++;
    if (calls == 1) throw StateError('the worker hiccuped');
    return nothing;
  }
}

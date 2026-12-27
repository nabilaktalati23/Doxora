// Automatic capture (P6-T4, second half): the controller says when the countdown
// should run (`armed`), and the screen fills the shutter's ring for 700 ms and
// takes the picture. The manual shutter is unchanged.
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/scanner/domain/page_tracker.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import '../support/fake_scan_session.dart';

final _page = Quad((0.1, 0.1), (0.9, 0.12), (0.88, 0.9), (0.12, 0.88));
final _elsewhere = Quad((0.1, 0.1), (0.5, 0.1), (0.5, 0.5), (0.1, 0.5));

/// A tracker for which a page counts as still as soon as it is admitted, so the
/// tests do not wait half a second of real time.
PageTracker _quickTracker() => PageTracker(steadyAfter: Duration.zero);

Future<void> _until(bool Function() test, {int ms = 2000}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (!test()) {
    if (DateTime.now().isAfter(end)) fail('timed out waiting');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

ScannerController _make(FakeCameraSource camera, FakeLiveFinder finder) =>
    ScannerController(
      camera: camera,
      session: FakeScanSession(),
      finderFactory: () async => finder,
      analysisGap: Duration.zero,
      tracker: _quickTracker(),
    );

void _feed(FakeCameraSource camera, int n) =>
    camera.frames.addAll([for (var i = 0; i < n; i++) emptyFrame()]);

void main() {
  group('when the countdown runs (the controller)', () {
    test('automatic capture is on by default and can be turned off', () {
      final c = _make(FakeCameraSource(), FakeLiveFinder([nothing]));
      addTearDown(c.dispose);
      expect(c.autoCapture, isTrue);
      c.setAutoCapture(false);
      expect(c.autoCapture, isFalse);
    });

    test('arms once a page is held still, and not before', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([seen(_page)]));
      addTearDown(c.dispose);
      _feed(camera, 2);
      await c.start();
      await _until(() => camera.frames.isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.armed.value, isFalse, reason: 'the page is not admitted yet');
      _feed(camera, 1);
      await _until(() => c.armed.value);
    });

    test('never arms with automatic capture off', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([seen(_page)]));
      addTearDown(c.dispose);
      c.setAutoCapture(false);
      _feed(camera, 6);
      await c.start();
      await _until(() => c.steady.value);
      expect(c.armed.value, isFalse);
      c.setAutoCapture(true);
      expect(c.armed.value, isTrue, reason: 'turning it on arms a still page');
    });

    test('stops when the page moves away', () async {
      final camera = FakeCameraSource();
      final finder = FakeLiveFinder([
        seen(_page),
        seen(_page),
        seen(_page),
        nothing,
      ]);
      final c = _make(camera, finder);
      addTearDown(c.dispose);
      _feed(camera, 3);
      await c.start();
      await _until(() => c.armed.value);
      // The finder loses the page: the tracker still holds the frame for a
      // moment, but the page is no longer confirmed, so it is not steady.
      _feed(camera, 1);
      await _until(() => !c.armed.value);
    });

    test('a manual picture stops the countdown, and the same page is not '
        'taken again until it has moved', () async {
      final camera = FakeCameraSource();
      final finder = FakeLiveFinder([seen(_page)]);
      final c = _make(camera, finder);
      addTearDown(c.dispose);
      _feed(camera, 3);
      await c.start();
      await _until(() => c.armed.value);
      final photo = await c.capture();
      expect(photo, isNotNull);
      expect(c.armed.value, isFalse);
      // Still the same page, still in view: it stays disarmed.
      _feed(camera, 6);
      await _until(() => camera.frames.isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.steady.value, isTrue);
      expect(c.armed.value, isFalse);
    });

    test('arms again after the page has left and a page is held again', () async {
      final camera = FakeCameraSource();
      final finder = FakeLiveFinder([
        seen(_page),
        seen(_page),
        seen(_page),
        nothing,
        nothing,
        seen(_page),
      ]);
      final c = _make(camera, finder);
      addTearDown(c.dispose);
      _feed(camera, 3);
      await c.start();
      await _until(() => c.armed.value);
      await c.capture();
      expect(c.armed.value, isFalse);
      // The page leaves for a moment (an answer with nothing), then comes back.
      _feed(camera, 2);
      await _until(() => camera.frames.isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      _feed(camera, 4);
      await _until(() => c.armed.value);
    });

    test('is off while the camera is not ready', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeLiveFinder([seen(_page)]));
      addTearDown(c.dispose);
      _feed(camera, 3);
      await c.start();
      await _until(() => c.armed.value);
      await c.pause();
      expect(c.armed.value, isFalse);
    });
  });

  group('the screen', () {
    Future<void> pumpScreen(
      WidgetTester tester, {
      required FakeCameraSource camera,
      required FakeLiveFinder finder,
      Locale locale = const Locale('en'),
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: DoxoraTheme.light(locale),
          home: ScannerScreen(
            createCamera: () => camera,
            createSession: (_) => FakeScanSession(),
            createFinder: () async => finder,
            createTracker: _quickTracker,
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> leave(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
    }

    Future<void> pumpFor(WidgetTester tester, int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('a page held still is taken by itself after 700 ms', (
      tester,
    ) async {
      final camera = FakeCameraSource();
      _feed(camera, 12);
      await pumpScreen(
        tester,
        camera: camera,
        finder: FakeLiveFinder([seen(_page)]),
      );
      await pumpFor(tester, 200);
      expect(camera.shutters, 0, reason: 'the countdown has just started');
      expect(find.text('Hold still'), findsOneWidget);
      await pumpFor(tester, 800);
      expect(camera.shutters, 1);
      expect(find.bySemanticsLabel('1 picture taken'), findsOneWidget);
      // The same page, still there, is not taken again.
      await pumpFor(tester, 1500);
      expect(camera.shutters, 1);
      await leave(tester);
    });

    testWidgets(
      'turning automatic capture off leaves only the manual shutter',
      (tester) async {
        final camera = FakeCameraSource();
        _feed(camera, 12);
        await pumpScreen(
          tester,
          camera: camera,
          finder: FakeLiveFinder([seen(_page)]),
        );
        await tester.tap(find.byTooltip('Auto-capture: on'));
        await pumpFor(tester, 100);
        expect(find.byTooltip('Auto-capture: off'), findsOneWidget);
        await pumpFor(tester, 1500);
        expect(camera.shutters, 0);
        // The manual shutter works as before.
        await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
        await pumpFor(tester, 100);
        expect(camera.shutters, 1);
        await leave(tester);
      },
    );

    testWidgets('the countdown is cancelled when the page leaves', (
      tester,
    ) async {
      final camera = FakeCameraSource();
      _feed(camera, 30);
      await pumpScreen(
        tester,
        camera: camera,
        finder: FakeLiveFinder([
          seen(_page),
          seen(_page),
          seen(_page),
          seen(_page),
          nothing,
        ]),
      );
      await pumpFor(tester, 1500);
      expect(camera.shutters, 0, reason: 'the page was lost before 700 ms');
      await leave(tester);
    });

    testWidgets('a page that keeps moving is never taken', (tester) async {
      final camera = FakeCameraSource();
      _feed(camera, 40);
      // Answers that alternate between two places: never admitted, never still.
      await pumpScreen(
        tester,
        camera: camera,
        finder: FakeLiveFinder([
          for (var i = 0; i < 40; i++) seen(i.isEven ? _page : _elsewhere),
        ]),
      );
      await pumpFor(tester, 2000);
      expect(camera.shutters, 0);
      await leave(tester);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('the toggle is labelled in ${locale.languageCode}', (
        tester,
      ) async {
        final camera = FakeCameraSource();
        await pumpScreen(
          tester,
          camera: camera,
          finder: FakeLiveFinder([nothing]),
          locale: locale,
        );
        final l10n = await AppLocalizations.delegate.load(locale);
        expect(find.byTooltip(l10n.scannerAutoCaptureOn), findsOneWidget);
        await tester.tap(find.byTooltip(l10n.scannerAutoCaptureOn));
        await pumpFor(tester, 100);
        expect(find.byTooltip(l10n.scannerAutoCaptureOff), findsOneWidget);
        await leave(tester);
      });
    }
  });
}

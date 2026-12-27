// What the scanner shows of the pages taken (P6-T5): the controller saving each
// capture, and the screen's stack with its count, the Done button, and what it
// says on the way out.
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/scanner/presentation/scan_page_stack.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import '../support/fake_scan_session.dart';

ScannerController _make(FakeCameraSource camera, FakeScanSession session) =>
    ScannerController(
      camera: camera,
      session: session,
      finderFactory: () async => FakeLiveFinder([nothing]),
      analysisGap: Duration.zero,
    );

void main() {
  group('the controller saves each capture at once', () {
    test('the page is saved before the shutter returns, in order', () async {
      final camera = FakeCameraSource();
      final session = FakeScanSession();
      final c = _make(camera, session);
      addTearDown(c.dispose);
      await c.start();
      final first = await c.capture();
      expect(first, isNotNull);
      expect(session.saved.length, 1);
      expect(c.captured, 1);
      final second = await c.capture();
      expect(c.captured, 2);
      expect(c.pages.map((p) => p.id), [first!.id, second!.id]);
      expect(first.position, 0);
      expect(second.position, 1);
    });

    test('a page that could not be saved says so and is not counted', () async {
      final camera = FakeCameraSource();
      final session = FakeScanSession(failWith: StateError('disk full'));
      final c = _make(camera, session);
      addTearDown(c.dispose);
      await c.start();
      expect(await c.capture(), isNull);
      expect(c.captureFailed, isTrue);
      expect(c.saveFailed, isTrue);
      expect(c.captured, 0);
      session.failWith = null;
      expect(await c.capture(), isNotNull);
      expect(c.saveFailed, isFalse);
      expect(c.captured, 1);
    });

    test('a camera that fails is not a save that fails', () async {
      final camera = FakeCameraSource()..captureFails = true;
      final c = _make(camera, FakeScanSession());
      addTearDown(c.dispose);
      await c.start();
      expect(await c.capture(), isNull);
      expect(c.captureFailed, isTrue);
      expect(c.saveFailed, isFalse);
    });

    test('adding to a scan counts the pages that were there', () async {
      final camera = FakeCameraSource();
      final c = _make(camera, FakeScanSession(existing: 3));
      addTearDown(c.dispose);
      await c.start();
      expect(c.captured, 3);
      await c.capture();
      expect(c.captured, 4);
      expect(c.pages.length, 1, reason: 'one page was taken in this visit');
    });
  });

  group('the stack pops when a page is added', () {
    Widget stack(int count) => MaterialApp(
      theme: DoxoraTheme.light(const Locale('en')),
      home: Scaffold(
        body: Center(
          child: ScanPageStack(count: count, top: null, label: '$count pages'),
        ),
      ),
    );

    double scale(WidgetTester tester) => tester
        .widget<ScaleTransition>(
          find
              .descendant(
                of: find.byType(ScanPageStack),
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;

    testWidgets(
      'it arrives small and ends whole, and pops again for each page',
      (tester) async {
        await tester.pumpWidget(stack(1));
        await tester.pump(const Duration(milliseconds: 30));
        expect(scale(tester), lessThan(1));
        await tester.pump(const Duration(seconds: 1));
        expect(scale(tester), 1);
        await tester.pumpWidget(stack(2));
        await tester.pump(const Duration(milliseconds: 30));
        expect(scale(tester), lessThan(1));
        await tester.pump(const Duration(seconds: 1));
        expect(scale(tester), 1);
        expect(tester.hasRunningAnimations, isFalse);
      },
    );

    testWidgets('the number turns over, and a page taken back does not pop', (
      tester,
    ) async {
      await tester.pumpWidget(stack(3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('3'), findsOneWidget);
      await tester.pumpWidget(stack(2));
      await tester.pump(const Duration(milliseconds: 30));
      expect(scale(tester), 1, reason: 'removing a page is not a pop');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsNothing);
    });

    testWidgets('with reduced motion it is whole at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(stack(1));
      expect(scale(tester), 1);
      await tester.pumpWidget(stack(2));
      expect(scale(tester), 1);
    });
  });

  group('the screen', () {
    Future<void> pumpHome(
      WidgetTester tester, {
      required FakeCameraSource camera,
      required FakeScanSession session,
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
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openScanner(
                  context,
                  createCamera: () => camera,
                  createFinder: () async => FakeLiveFinder([nothing]),
                  createSession: (_) => session,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    /// Removes the screen, so its loop ends, and lets the last timer run out.
    Future<void> leave(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('no stack and no Done before a page is taken', (tester) async {
      await pumpHome(
        tester,
        camera: FakeCameraSource(),
        session: FakeScanSession(),
      );
      expect(find.byType(ScanPageStack), findsNothing);
      expect(find.text('Done'), findsNothing);
      await leave(tester);
    });

    testWidgets('each page taken grows the stack and its count', (
      tester,
    ) async {
      final session = FakeScanSession();
      await pumpHome(tester, camera: FakeCameraSource(), session: session);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      expect(find.byType(ScanPageStack), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      expect(find.text('2'), findsOneWidget);
      expect(session.saved.length, 2);
      expect(find.bySemanticsLabel('2 pictures taken'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('Done leaves, keeps the pages and says they are saved', (
      tester,
    ) async {
      final session = FakeScanSession();
      await pumpHome(tester, camera: FakeCameraSource(), session: session);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      await tester.tap(find.text('Done'));
      await settle(tester);
      expect(find.byType(ScannerScreen), findsNothing);
      expect(find.text('2 pages saved'), findsOneWidget);
      expect(session.outcome?.pageCount, 2);
    });

    testWidgets('closing after a page was taken keeps it and says so too', (
      tester,
    ) async {
      final session = FakeScanSession();
      await pumpHome(tester, camera: FakeCameraSource(), session: session);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      await tester.tap(find.byTooltip('Close the scanner'));
      await settle(tester);
      expect(find.byType(ScannerScreen), findsNothing);
      expect(find.text('1 page saved'), findsOneWidget);
    });

    testWidgets('closing with no page says nothing', (tester) async {
      await pumpHome(
        tester,
        camera: FakeCameraSource(),
        session: FakeScanSession(),
      );
      await tester.tap(find.byTooltip('Close the scanner'));
      await settle(tester);
      expect(find.byType(ScannerScreen), findsNothing);
      expect(find.textContaining('saved'), findsNothing);
    });

    testWidgets('Back behaves like Close: the pages are kept', (tester) async {
      final session = FakeScanSession();
      await pumpHome(tester, camera: FakeCameraSource(), session: session);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(ScannerScreen), findsNothing);
      expect(find.text('1 page saved'), findsOneWidget);
    });

    testWidgets('a page that could not be saved is said, and not counted', (
      tester,
    ) async {
      final session = FakeScanSession(failWith: StateError('disk full'));
      await pumpHome(tester, camera: FakeCameraSource(), session: session);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      expect(
        find.text(
          'The page could not be saved. Check the free space on your phone, then try again.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ScanPageStack), findsNothing);
      expect(find.text('Done'), findsNothing);
      await leave(tester);
    });

    testWidgets('adding to a scan starts the count from its pages', (
      tester,
    ) async {
      final session = FakeScanSession(existing: 4);
      await pumpHome(tester, camera: FakeCameraSource(), session: session);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await settle(tester);
      expect(find.text('5'), findsOneWidget);
      await leave(tester);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets(
        'Done and the saved message exist in ${locale.languageCode}',
        (tester) async {
          final session = FakeScanSession();
          await pumpHome(
            tester,
            camera: FakeCameraSource(),
            session: session,
            locale: locale,
          );
          final l10n = await AppLocalizations.delegate.load(locale);
          await tester.tap(find.bySemanticsLabel(l10n.scannerShutter));
          await settle(tester);
          expect(find.text(l10n.scannerDone), findsOneWidget);
          await tester.tap(find.text(l10n.scannerDone));
          await settle(tester);
          expect(find.text(l10n.scannerSaved(1)), findsOneWidget);
        },
      );
    }
  });
}

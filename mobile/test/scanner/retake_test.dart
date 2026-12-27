// Taking pictures for a scan that exists, from the editor (P7-T5): a session that
// replaces one page with its first picture, and the scanner that closes after one
// picture and hands back what it saved without opening an editor.
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_camera.dart';
import '../support/fake_scan_session.dart';
import '../support/scan_kit.dart';
import '../support/sha256.dart';

void main() {
  group('a session that replaces a page', () {
    late TestLibrary lib;
    late Directory cache;
    late ScanKit kit;

    setUp(() async {
      lib = await TestLibrary.open();
      cache = Directory.systemTemp.createTempSync('doxora_retake_');
      kit = ScanKit(lib.storage, cache);
    });

    tearDown(() async {
      await lib.dispose();
      if (cache.existsSync()) cache.deleteSync(recursive: true);
    });

    test('the first picture takes the place of the page and the old one is set aside', () async {
      final (documentId, pages) = await kit.scan(3);
      final oldFile = lib.storage.storage.resolve(pages[1].originalPath);
      final hash = sha256Hex(oldFile.readAsBytesSync());
      final fresh = await kit.replace(documentId, pages[1].id);

      final alive = await lib.storage.pages.pagesOf(documentId);
      expect(
        [for (final p in alive) p.id],
        [pages[0].id, fresh.id, pages[2].id],
      );
      expect(fresh.position, 1);
      expect((await lib.storage.documents.get(documentId))!.pageCount, 3);
      // The old page is deleted softly: its record and original stay.
      expect(await lib.storage.pages.get(pages[1].id), isNull);
      expect(
        await lib.storage.pages.get(pages[1].id, includeDeleted: true),
        isNotNull,
      );
      expect(sha256Hex(oldFile.readAsBytesSync()), hash);
    });

    test('the page count of the visit does not grow, and the outcome says how many pages the scan has', () async {
      final (documentId, pages) = await kit.scan(3);
      final session = kit.session(
        appendTo: documentId,
        replacePageId: pages[0].id,
      );
      await session.save(kit.shoot());
      expect(session.pageCount, 3);
      expect(session.outcome?.pageCount, 3);
      expect(session.added.length, 1);
    });

    test(
      'a second picture of the same visit is added, not another replacement',
      () async {
        final (documentId, pages) = await kit.scan(2);
        final session = kit.session(
          appendTo: documentId,
          replacePageId: pages[0].id,
        );
        await session.save(kit.shoot());
        await session.save(kit.shoot());
        final alive = await lib.storage.pages.pagesOf(documentId);
        expect(alive.length, 3);
        expect(session.pageCount, 3);
      },
    );

    test('a page that is not in the scan cannot be replaced, and nothing is written', () async {
      final (documentId, _) = await kit.scan(1);
      final (_, otherPages) = await kit.scan(1, title: 'Other');
      final session = kit.session(
        appendTo: documentId,
        replacePageId: otherPages.single.id,
      );
      await expectLater(session.save(kit.shoot()), throwsA(anything));
      expect((await lib.storage.pages.pagesOf(documentId)).length, 1);
    });

    test('a replacement needs a scan to put it in', () {
      expect(
        () => kit.session(replacePageId: 'x'),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('the camera for a retake', () {
    Future<void> pumpHome(
      WidgetTester tester, {
      required FakeCameraSource camera,
      required FakeScanSession session,
      required void Function(ScanOutcome? outcome) result,
      int? retake,
      bool openEditor = true,
      String? replacePageId,
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: DoxoraTheme.light(const Locale('en')),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result(
                  await openScanner(
                    context,
                    createCamera: () => camera,
                    createFinder: () async => FakeLiveFinder([nothing]),
                    createSession: (_) => session,
                    replacePageId: replacePageId,
                    retakeNumber: retake,
                    openEditor: openEditor,
                  ),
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

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('says which page it retakes, and shows no stack or Done', (
      tester,
    ) async {
      await pumpHome(
        tester,
        camera: FakeCameraSource(),
        session: FakeScanSession(existing: 4),
        result: (_) {},
        retake: 3,
        replacePageId: 'a-page',
      );
      expect(find.text('Retake page 3'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
      await tester.tap(find.byTooltip('Close the scanner'));
      await settle(tester);
    });

    testWidgets(
      'closes after one picture and gives back what was saved, with no editor and no message',
      (tester) async {
        ScanOutcome? outcome;
        var called = false;
        final session = FakeScanSession(existing: 4);
        await pumpHome(
          tester,
          camera: FakeCameraSource(),
          session: session,
          result: (o) {
            outcome = o;
            called = true;
          },
          retake: 2,
          replacePageId: 'a-page',
          openEditor: false,
        );
        await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
        await settle(tester);
        expect(called, isTrue);
        expect(outcome, isNotNull);
        expect(outcome!.done, isTrue);
        expect(find.text('Retake page 2'), findsNothing);
        expect(
          find.textContaining('saved'),
          findsNothing,
          reason: 'no message of its own',
        );
        expect(session.saved.length, 1);
      },
    );

    testWidgets('leaving a retake without a picture gives back nothing', (
      tester,
    ) async {
      var outcome = const ScanOutcome(documentId: 'x', pageCount: 1);
      var called = false;
      await pumpHome(
        tester,
        camera: FakeCameraSource(),
        session: FakeScanSession(existing: 2),
        result: (o) {
          outcome = o ?? outcome;
          called = o == null;
        },
        retake: 1,
        replacePageId: 'a-page',
        openEditor: false,
      );
      await tester.tap(find.byTooltip('Close the scanner'));
      await settle(tester);
      expect(called, isTrue, reason: 'null: nothing was saved');
      expect(outcome.documentId, 'x');
    });

    testWidgets('adding pages from the editor hands back the outcome too', (
      tester,
    ) async {
      ScanOutcome? outcome;
      final session = FakeScanSession(existing: 2);
      await pumpHome(
        tester,
        camera: FakeCameraSource(),
        session: session,
        result: (o) => outcome = o,
        openEditor: false,
      );
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Close the scanner'));
      await settle(tester);
      expect(outcome?.pageCount, 3);
      expect(find.textContaining('saved'), findsNothing);
    });
  });
}

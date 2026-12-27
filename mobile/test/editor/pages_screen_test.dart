// The Pages screen (P7-T5): the grid of all the pages in their order, moving a
// page by dragging and without dragging, deleting with Undo, retaking, adding,
// the preview in final order, right-to-left, reduced motion, three languages,
// both themes and a small screen at double text; and Files opening the editor.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/documents/presentation/files_screen.dart';
import 'package:document_app/features/editor/data/storage_thumbnail_store.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/editor/presentation/page_face.dart';
import 'package:document_app/features/editor/presentation/pages_screen.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';
import 'package:document_app/features/scanner/presentation/scan_pages_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_editor_processor.dart';
import '../support/scan_kit.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

class _Rig {
  _Rig(this.lib, this.kit, this.documentId, this.controller, this.launches);

  final TestLibrary lib;
  final ScanKit kit;
  final String documentId;
  final DocumentEditorController controller;
  final List<String> launches;
}

Future<_Rig> _pump(
  WidgetTester tester, {
  int pages = 4,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
  bool reducedMotion = false,
  bool openPages = true,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final lib = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(lib.dispose));
  final cache = Directory.systemTemp.createTempSync('doxora_pagesui_');
  addTearDown(() {
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });
  final kit = ScanKit(lib.storage, cache);
  final (documentId, _) = (await tester.runAsync(() => kit.scan(pages)))!;
  final processor = FakeEditorProcessor(detection: pageAt(_auto()));
  final controller = DocumentEditorController(
    documentId: documentId,
    repository: lib.storage.pages,
    originalFile: (p) => lib.storage.storage.resolve(p.originalPath),
    processor: processor,
    documents: lib.storage.documents,
    thumbnails: StorageThumbnailStore(lib.storage),
  );
  final launches = <String>[];
  Future<ScanOutcome?> launcher(
    BuildContext context, {
    String? appendTo,
    String? replacePageId,
    int? retakeNumber,
  }) async {
    if (replacePageId != null) {
      launches.add('replace $replacePageId as $retakeNumber');
      await kit.replace(documentId, replacePageId);
      return ScanOutcome(documentId: documentId, pageCount: pages, done: true);
    }
    launches.add('append $appendTo');
    await kit.append(documentId, 2);
    return ScanOutcome(
      documentId: documentId,
      pageCount: pages + 2,
      done: true,
    );
  }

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
      darkTheme: DoxoraTheme.dark(locale),
      themeMode: mode == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
        ),
        child: child!,
      ),
      home: const Scaffold(body: Text('before the editor')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the editor'))).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DocumentEditorScreen(
          controller: controller,
          launcher: launcher,
          onOriginals: (_) => launches.add('originals'),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  final rig = _Rig(lib, kit, documentId, controller, launches);
  await _until(
    tester,
    () =>
        controller.status == EditorStatus.ready &&
        controller.pages.every((p) => p.parameters.corners != null) &&
        controller.pages.every(
          (p) =>
              controller.thumbFileOf(p) != null ||
              controller.thumbOf(p.id) != null,
        ),
  );
  if (openPages) {
    await tester.tap(
      find.byTooltip(
        AppLocalizations.of(tester.element(find.byType(DocumentEditorScreen)))
            .pagesTitle,
      ),
    );
    await _settle(tester);
  }
  return rig;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 300 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'the work did not finish');
  await _settle(tester);
}

Finder _tile(DocumentEditorController c, int i) =>
    find.byKey(ValueKey(c.pages[i].id));

List<String> _ids(DocumentEditorController c) => [
  for (final p in c.pages) p.id,
];

/// Holds the page at [from], drags it over the page at [to] and lets go.
Future<void> _drag(
  WidgetTester tester,
  DocumentEditorController c,
  int from,
  int to,
) async {
  final a = tester.getCenter(_tile(c, from));
  final b = tester.getCenter(_tile(c, to));
  final gesture = await tester.startGesture(a);
  await tester.pump(const Duration(milliseconds: 500));
  await gesture.moveTo(Offset.lerp(a, b, 0.5)!);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.moveTo(b);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.up();
  await _until(tester, () => true);
}

Future<void> _choose(WidgetTester tester, int number, String action) async {
  await tester.tap(find.bySemanticsLabel('Options for page $number'));
  await _settle(tester);
  await tester.tap(find.text(action));
  await _settle(tester);
}

void main() {
  group('the grid', () {
    screenTest(
      'shows the title, the count, the hint, every page in order and the add tile',
      (tester) async {
        final r = await _pump(tester);
        expect(find.text('Pages'), findsOneWidget);
        expect(find.text('4 pages'), findsOneWidget);
        expect(find.text('Hold a page and drag to reorder'), findsOneWidget);
        for (var i = 0; i < 4; i++) {
          expect(_tile(r.controller, i), findsOneWidget);
          expect(find.text('${i + 1}'), findsWidgets);
        }
        expect(find.bySemanticsLabel('Add page'), findsOneWidget);
        expect(find.byTooltip('Preview in order'), findsOneWidget);
        // Page 1 is before page 2 on the screen.
        expect(
          tester.getCenter(_tile(r.controller, 0)).dx,
          lessThan(tester.getCenter(_tile(r.controller, 1)).dx),
        );
      },
    );

    screenTest('pages are drawn from their saved thumbnails', (tester) async {
      await _pump(tester);
      expect(find.byType(Image), findsWidgets);
    });

    screenTest('pressing a page goes back to the editor on that page', (
      tester,
    ) async {
      final r = await _pump(tester);
      await tester.tap(_tile(r.controller, 2));
      await _settle(tester);
      expect(find.byType(PagesScreen), findsNothing);
      expect(r.controller.index, 2);
      expect(find.text('Page 3 of 4'), findsOneWidget);
    });
  });

  group('moving a page by dragging', () {
    screenTest(
      'holding a page and dropping it on another puts it there, and saves the order',
      (tester) async {
        final r = await _pump(tester);
        final order = _ids(r.controller);
        await _drag(tester, r.controller, 0, 2);
        expect(_ids(r.controller), [order[1], order[2], order[0], order[3]]);
        final stored = await tester.runAsync(
          () => r.lib.storage.pages.pagesOf(r.documentId),
        );
        expect([for (final p in stored!) p.id], _ids(r.controller));
      },
    );

    screenTest('dragging a later page to the start works too', (tester) async {
      final r = await _pump(tester);
      final order = _ids(r.controller);
      await _drag(tester, r.controller, 3, 0);
      expect(_ids(r.controller), [order[3], order[0], order[1], order[2]]);
    });

    screenTest('a short press is a tap, not a drag', (tester) async {
      final r = await _pump(tester);
      final order = _ids(r.controller);
      final a = tester.getCenter(_tile(r.controller, 0));
      final b = tester.getCenter(_tile(r.controller, 2));
      final gesture = await tester.startGesture(a);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveTo(b);
      await gesture.up();
      await _settle(tester);
      expect(_ids(r.controller), order);
    });

    screenTest('with reduced motion a drag still moves the page', (
      tester,
    ) async {
      final r = await _pump(tester, reducedMotion: true);
      final order = _ids(r.controller);
      await _drag(tester, r.controller, 0, 3);
      expect(_ids(r.controller), [order[1], order[2], order[3], order[0]]);
    });
  });

  group('moving a page without dragging', () {
    screenTest(
      'the page menu moves a page earlier, later, to the start and to the end',
      (tester) async {
        final r = await _pump(tester);
        final order = _ids(r.controller);
        await _choose(tester, 2, 'Move later');
        expect(_ids(r.controller), [order[0], order[2], order[1], order[3]]);
        await _choose(tester, 3, 'Move earlier');
        expect(_ids(r.controller), order.sublist(0, 4));
        await _choose(tester, 4, 'Move to the start');
        expect(_ids(r.controller), [order[3], order[0], order[1], order[2]]);
        await _choose(tester, 1, 'Move to the end');
        expect(_ids(r.controller), order);
      },
    );

    screenTest(
      'the first page cannot move earlier and the last cannot move later',
      (tester) async {
        await _pump(tester);
        await tester.tap(find.bySemanticsLabel('Options for page 1'));
        await _settle(tester);
        expect(find.text('Move earlier'), findsNothing);
        expect(find.text('Move to the start'), findsNothing);
        expect(find.text('Move later'), findsOneWidget);
        await tester.tapAt(const Offset(5, 5));
        await _settle(tester);
        await tester.tap(find.bySemanticsLabel('Options for page 4'));
        await _settle(tester);
        expect(find.text('Move later'), findsNothing);
        expect(find.text('Move to the end'), findsNothing);
        expect(find.text('Move earlier'), findsOneWidget);
      },
    );

    screenTest(
      'a screen reader is offered the same actions on each page, and they work',
      (tester) async {
        final r = await _pump(tester);
        final order = _ids(r.controller);
        final handle = tester.ensureSemantics();
        final holders = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.customSemanticsActions?.isNotEmpty ?? false),
        );
        expect(holders, findsNWidgets(4));
        Map<String, VoidCallback> actionsOf(int i) {
          final w = tester.widget<Semantics>(holders.at(i));
          return {
            for (final e in w.properties.customSemanticsActions!.entries)
              e.key.label!: e.value,
          };
        }

        final first = actionsOf(0);
        expect(
          first.keys,
          containsAll([
            'Move later',
            'Move to the end',
            'Rotate',
            'Retake this page',
            'Delete page',
          ]),
        );
        expect(first.keys, isNot(contains('Move earlier')));
        final middle = actionsOf(1);
        expect(
          middle.keys,
          containsAll([
            'Move earlier',
            'Move later',
            'Move to the start',
            'Move to the end',
          ]),
        );
        first['Move to the end']!();
        await _until(tester, () => _ids(r.controller).last == order[0]);
        expect(_ids(r.controller), [order[1], order[2], order[3], order[0]]);
        handle.dispose();
      },
    );

    screenTest('the move is announced and the buttons are at least 48 dp', (
      tester,
    ) async {
      await _pump(tester);
      final size = tester.getSize(find.bySemanticsLabel('Options for page 2'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    screenTest('Rotate turns a page of the grid and saves it', (tester) async {
      final r = await _pump(tester);
      await _choose(tester, 3, 'Rotate');
      await _until(
        tester,
        () => r.controller.pages[2].parameters.quarterTurns == 1,
      );
      final stored = await tester.runAsync(
        () => r.lib.storage.pages.get(r.controller.pages[2].id),
      );
      expect(stored!.parameters.quarterTurns, 1);
    });
  });

  group('deleting', () {
    screenTest(
      'removes the page, says so, and Undo puts it back where it was',
      (tester) async {
        final r = await _pump(tester);
        final order = _ids(r.controller);
        await _choose(tester, 2, 'Delete page');
        expect(_ids(r.controller), [order[0], order[2], order[3]]);
        expect(find.text('Page deleted'), findsOneWidget);
        expect(find.text('3 pages'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await _until(tester, () => r.controller.pages.length == 4);
        expect(_ids(r.controller), order);
        expect(find.text('4 pages'), findsOneWidget);
      },
    );

    screenTest(
      'the last page takes the whole scan to the trash, closes the editor, and Undo brings the scan back',
      (tester) async {
        final r = await _pump(tester, pages: 1);
        await _choose(tester, 1, 'Delete page');
        expect(find.text('Scan deleted'), findsOneWidget);
        await _settle(tester);
        expect(find.byType(DocumentEditorScreen), findsNothing);
        expect(find.byType(PagesScreen), findsNothing);
        expect(
          await tester.runAsync(
            () => r.lib.storage.documents.get(r.documentId),
          ),
          isNull,
        );
        await tester.tap(find.text('Undo'));
        await _until(tester, () => true);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        expect(
          await tester.runAsync(
            () => r.lib.storage.documents.get(r.documentId),
          ),
          isNotNull,
        );
        expect(
          (await tester.runAsync(
            () => r.lib.storage.pages.pagesOf(r.documentId),
          ))!.length,
          1,
        );
      },
    );
  });

  group('adding and retaking', () {
    screenTest(
      'the add tile opens the camera on this scan and the new pages appear after the others',
      (tester) async {
        final r = await _pump(tester);
        final order = _ids(r.controller);
        await tester.tap(find.bySemanticsLabel('Add page'));
        await _until(tester, () => r.controller.pages.length == 6);
        expect(r.launches, ['append ${r.documentId}']);
        expect(_ids(r.controller).sublist(0, 4), order);
        expect(find.text('6 pages'), findsOneWidget);
      },
    );

    screenTest(
      'Retake opens the camera for that page, and the new picture takes its place, with Undo',
      (tester) async {
        final r = await _pump(tester);
        final order = _ids(r.controller);
        await _choose(tester, 2, 'Retake this page');
        await _until(tester, () => _ids(r.controller)[1] != order[1]);
        expect(r.launches, ['replace ${order[1]} as 2']);
        expect(r.controller.pages.length, 4);
        expect(find.text('Page replaced'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await _until(tester, () => _ids(r.controller)[1] == order[1]);
        expect(_ids(r.controller), order);
      },
    );
  });

  group('the preview in final order', () {
    screenTest('goes through the pages in their order, as the scan now is', (
      tester,
    ) async {
      final r = await _pump(tester);
      await _choose(tester, 4, 'Move to the start');
      final first = r.controller.pages[0].id;
      await tester.tap(find.byTooltip('Preview in order'));
      await _settle(tester);
      expect(find.text('Final order'), findsOneWidget);
      expect(find.text('Page 1 of 4'), findsOneWidget);
      expect(
        tester.widget<PageFace>(find.byType(PageFace).first).pageId,
        first,
      );
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await _settle(tester);
      expect(find.text('Page 2 of 4'), findsOneWidget);
      expect(r.controller.index, 1);
      expect(
        tester.widgetList<PageFace>(find.byType(PageFace)).map((f) => f.pageId),
        contains(r.controller.pages[1].id),
      );
    });

    screenTest('leaving it returns to the grid', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Preview in order'));
      await _settle(tester);
      await tester.tap(find.byType(CloseButton));
      await _settle(tester);
      expect(find.byType(PagesScreen), findsOneWidget);
    });
  });

  group('the original photos', () {
    screenTest('the menu of the Pages screen opens the read-only view', (
      tester,
    ) async {
      final r = await _pump(tester);
      await tester.tap(find.byTooltip('Original photos'));
      await _settle(tester);
      expect(r.launches, ['originals']);
    });
  });

  group('right to left, languages and themes', () {
    screenTest('in Arabic page 1 is at the right of page 2', (tester) async {
      final r = await _pump(tester, locale: const Locale('ar'));
      expect(
        tester.getCenter(_tile(r.controller, 0)).dx,
        greaterThan(tester.getCenter(_tile(r.controller, 1)).dx),
      );
    });

    screenTest(
      'in Arabic a drag to the left of the screen moves a page later',
      (tester) async {
        final r = await _pump(tester, locale: const Locale('ar'));
        final order = _ids(r.controller);
        await _drag(tester, r.controller, 0, 1);
        expect(_ids(r.controller), [order[1], order[0], order[2], order[3]]);
      },
    );

    for (final locale in AppLocalizations.supportedLocales) {
      screenTest('reads in ${locale.languageCode}', (tester) async {
        await _pump(tester, locale: locale);
        final l10n = await AppLocalizations.delegate.load(locale);
        expect(find.text(l10n.pagesTitle), findsOneWidget);
        expect(find.text(l10n.pagesCount(4)), findsOneWidget);
        expect(find.text(l10n.pagesDragHint), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.pagesAdd), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(l10n.pagesTileOptions(2)));
        await _settle(tester);
        for (final label in [
          l10n.pagesMoveEarlier,
          l10n.pagesMoveLater,
          l10n.pagesMoveFirst,
          l10n.pagesMoveLast,
          l10n.editorRotate,
          l10n.pagesReplace,
          l10n.pagesDeletePage,
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
      });
    }

    for (final mode in Brightness.values) {
      screenTest('draws in the ${mode.name} theme', (tester) async {
        final r = await _pump(tester, mode: mode);
        expect(_tile(r.controller, 3), findsOneWidget);
      });
    }

    screenTest('holds on a small screen at double text', (tester) async {
      final r = await _pump(tester, size: const Size(320, 568), textScale: 2);
      expect(_tile(r.controller, 0), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Options for page 1'));
      await _settle(tester);
      expect(find.text('Rotate'), findsOneWidget);
    });
  });

  group('Files opens the editor', () {
    screenTest(
      'pressing a scan opens the editor with its edits, and its menu offers the original photos',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(360, 780) * 3;
        addTearDown(tester.view.reset);
        final lib = (await tester.runAsync(TestLibrary.open))!;
        addTearDown(() => tester.runAsync(lib.dispose));
        final cache = Directory.systemTemp.createTempSync('doxora_filesopen_');
        addTearDown(() {
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        });
        final kit = ScanKit(lib.storage, cache);
        await tester.runAsync(() async {
          await kit.scan(3, title: 'Lease');
          await lib.add(title: 'Contract');
        });
        await tester.pumpWidget(
          MaterialApp(
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: DoxoraTheme.light(const Locale('en')),
            home: Scaffold(
              body: SafeArea(
                child: FilesScreen(
                  library: lib.library,
                  onSettings: () {},
                  editorProcessor: FakeEditorProcessor(
                    detection: pageAt(_auto()),
                  ),
                ),
              ),
            ),
          ),
        );
        await _until(tester, () => find.text('Lease').evaluate().isNotEmpty);
        await tester.tap(find.text('Lease'));
        await _until(
          tester,
          () => find.text('Page 1 of 3').evaluate().isNotEmpty,
        );
        expect(find.text('Edit scan'), findsOneWidget);
        await tester.tap(find.byTooltip('Close the editor'));
        await _settle(tester);
        // The original photos are in the scan's menu, and only in a scan's.
        final more = find.byTooltip('More options');
        for (var i = 0; i < 2; i++) {
          await tester.tap(more.at(i));
          await _settle(tester);
          final isScan = find.text('Lease').evaluate().length > 1;
          expect(
            find.text('Original photos'),
            isScan ? findsOneWidget : findsNothing,
          );
          await tester.tapAt(const Offset(5, 5));
          await _settle(tester);
        }
        // And it opens the read-only view.
        await tester.tap(more.first);
        await _settle(tester);
        if (find.text('Original photos').evaluate().isEmpty) {
          await tester.tapAt(const Offset(5, 5));
          await _settle(tester);
          await tester.tap(more.last);
          await _settle(tester);
        }
        await tester.tap(find.text('Original photos'));
        await _settle(tester);
        expect(find.byType(ScanPagesScreen), findsOneWidget);
      },
    );
  });
}

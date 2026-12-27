// The Files screen on documents that are really in a database: the states, the
// list and the grid, the search, the category, the order, selecting, rename,
// delete with undo, share, import, and how it holds in three languages, two
// themes, a small screen and large text.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/documents/presentation/document_grid_card.dart';
import 'package:document_app/features/documents/presentation/files_screen.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/document_test_kit.dart';
import '../../support/fake_merge.dart';
import '../../support/fake_pdf_viewer.dart';
import '../../support/scan_kit.dart';

/// Opens a library on a real database, shows the Files screen on it, and returns
/// what the test needs.
Future<TestLibrary> _pump(
  WidgetTester tester, {
  DocumentLibrary? library,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
  FakePicker? picker,
  FakeSharer? sharer,
  FakePdfOpener? pdfOpener,
  FakeAssembler? assembler,
  FakeResources? resources,
  Future<void> Function(TestLibrary kit)? seed,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final kit = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(kit.dispose));
  if (seed != null) await tester.runAsync(() => seed(kit));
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
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SafeArea(
          child: FilesScreen(
            library: library ?? kit.library,
            onSettings: () {},
            picker: picker,
            sharer: sharer,
            // PDFium is not on the PC: a fake opens and draws the pages.
            pdfOpener: pdfOpener ?? FakePdfOpener(),
            pdfView: FakeReadingView(),
            pageAssembler: assembler,
            deviceResources: resources ?? FakeResources(),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  return kit;
}

/// Lets the database answer and the screen draw it.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
  // The documents come in one after the other; let them settle.
  await tester.pump(const Duration(milliseconds: 600));
}

/// Lets real work (files, the database) run, a little at a time, until
/// [done] says it has finished: each real wait is followed by a frame so that
/// what the work completed reaches the screen.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'the work did not finish');
  await _settle(tester);
}

Future<Document> _add(
  WidgetTester tester,
  TestLibrary kit, {
  String title = 'Rental agreement',
  DocumentKind kind = DocumentKind.pdf,
  String extension = 'pdf',
  int sizeBytes = 2048,
  DateTime? updatedAt,
  List<int>? bytes,
}) async {
  final document = await tester.runAsync(
    () => kit.add(
      title: title,
      kind: kind,
      extension: extension,
      sizeBytes: sizeBytes,
      updatedAt: updatedAt,
      bytes: bytes,
    ),
  );
  await _settle(tester);
  return document!;
}

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

void main() {
  group('states', () {
    screenTest('loading shows quiet placeholders, then the result', (
      tester,
    ) async {
      final opening = Completer<TestLibrary>();
      final library = DocumentLibrary(
        () async => (await opening.future).storage,
      );
      await _pump(tester, library: library);
      expect(find.byType(DoxoraSkeletonList), findsOneWidget);
      expect(find.byType(DoxoraEmptyState), findsNothing);

      final other = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(other.dispose));
      await tester.runAsync(() async {
        unawaited(library.start());
        opening.complete(other);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await _settle(tester);
      expect(find.byType(DoxoraSkeletonList), findsNothing);
      expect(find.text('No documents yet'), findsOneWidget);
    });

    screenTest('a library that cannot open says so and can try again', (
      tester,
    ) async {
      var attempts = 0;
      final good = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(good.dispose));
      final library = DocumentLibrary(() async {
        attempts++;
        if (attempts == 1) throw StateError('no disk');
        return good.storage;
      });
      await _pump(tester, library: library);
      await tester.runAsync(library.start);
      await _settle(tester);
      expect(find.text("Couldn't load your documents"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(
        find.byType(TextField),
        findsNothing,
        reason: 'no search while broken',
      );

      await tester.tap(find.text('Try again'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await _settle(tester);
      expect(find.text('No documents yet'), findsOneWidget);
      expect(attempts, 2);
    });

    screenTest(
      'an empty library offers to import, and searching says nothing is there',
      (tester) async {
        await _pump(tester);
        expect(find.text('No documents yet'), findsOneWidget);
        expect(find.text('Import'), findsWidgets);
        await tester.enterText(find.byType(TextField), 'invoice');
        await _settle(tester);
        expect(find.text('Nothing found'), findsOneWidget);
        expect(
          find.text('There are no documents to search yet'),
          findsOneWidget,
        );
      },
    );
  });

  group('the documents of the database', () {
    screenTest('what was stored before the screen opened is shown', (
      tester,
    ) async {
      final now = DateTime.now().toUtc();
      await _pump(
        tester,
        seed: (kit) async {
          await kit.add(
            title: 'Rental agreement',
            sizeBytes: 2048,
            updatedAt: now,
          );
          await kit.add(
            title: 'Budget',
            kind: DocumentKind.spreadsheet,
            extension: 'xlsx',
            sizeBytes: 3 * 1024 * 1024,
            updatedAt: now.subtract(const Duration(hours: 24)),
          );
        },
      );
      expect(find.byType(DoxoraDocumentRow), findsNWidgets(2));
      expect(find.text('Rental agreement'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('PDF'), findsWidgets);
      expect(find.text('XLSX'), findsWidgets);
      expect(find.text('2.0 KB'), findsOneWidget);
      expect(find.text('3.0 MB'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('2 documents'), findsOneWidget);
    });

    screenTest('a document added later appears at once', (tester) async {
      final kit = await _pump(tester);
      expect(find.text('No documents yet'), findsOneWidget);
      await _add(tester, kit, title: 'Fresh');
      expect(find.text('Fresh'), findsOneWidget);
      expect(find.text('No documents yet'), findsNothing);
    });

    screenTest('the size and the date follow the language', (tester) async {
      await _pump(
        tester,
        locale: const Locale('tr'),
        seed: (kit) => kit.add(
          title: 'Kira sözleşmesi',
          sizeBytes: 1536,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      expect(find.text('1,5 KB'), findsOneWidget, reason: 'a decimal comma');
      expect(find.text('Bugün'), findsOneWidget);
      expect(find.text('1 belge'), findsOneWidget);
    });

    screenTest('a picture shows itself and any other file shows its format', (
      tester,
    ) async {
      final kit = await _pump(tester);
      await _add(
        tester,
        kit,
        title: 'Photo',
        kind: DocumentKind.image,
        extension: 'png',
        bytes: pngBytes(),
      );
      await _add(
        tester,
        kit,
        title: 'Letter',
        kind: DocumentKind.word,
        extension: 'docx',
        sizeBytes: 100,
      );
      final photoRow = find.ancestor(
        of: find.text('Photo'),
        matching: find.byType(DoxoraDocumentRow),
      );
      expect(
        find.descendant(of: photoRow, matching: find.byType(Image)),
        findsOneWidget,
      );
      final letterRow = find.ancestor(
        of: find.text('Letter'),
        matching: find.byType(DoxoraDocumentRow),
      );
      expect(
        find.descendant(of: letterRow, matching: find.byType(Image)),
        findsNothing,
      );
      expect(
        find.descendant(of: letterRow, matching: find.text('DOCX')),
        findsNWidgets(2),
        reason: 'on the sheet and in the facts',
      );
    });
  });

  group('list and grid', () {
    screenTest('the button switches between them and back', (tester) async {
      await _pump(
        tester,
        seed: (kit) async {
          await kit.add(title: 'One');
          await kit.add(title: 'Two');
        },
      );
      expect(find.byType(DoxoraDocumentRow), findsNWidgets(2));
      expect(find.byType(DocumentGridCard), findsNothing);

      await tester.tap(find.byTooltip('Show as grid'));
      await _settle(tester);
      expect(find.byType(DocumentGridCard), findsNWidgets(2));
      expect(find.byType(DoxoraDocumentRow), findsNothing);
      expect(find.text('One'), findsOneWidget);

      await tester.tap(find.byTooltip('Show as list'));
      await _settle(tester);
      expect(find.byType(DoxoraDocumentRow), findsNWidgets(2));
    });

    screenTest(
      'the documents come in one after the other, and not again for the same layout',
      (tester) async {
        await _pump(
          tester,
          seed: (kit) async {
            for (var i = 0; i < 3; i++) {
              await kit.add(
                title: 'Doc $i',
                updatedAt: DateTime.utc(2026, 12, 7, 10, i),
              );
            }
          },
        );
        double opacityOf(int i) {
          final appear = find.byType(DoxoraAppear).at(i);
          return tester
              .widget<FadeTransition>(
                find
                    .descendant(
                      of: appear,
                      matching: find.byType(FadeTransition),
                    )
                    .first,
              )
              .opacity
              .value;
        }

        // Settled: every row is whole.
        expect(find.byType(DoxoraAppear), findsNWidgets(3));
        for (var i = 0; i < 3; i++) {
          expect(opacityOf(i), 1);
        }
        // A rebuild of the same list does not play it again.
        await tester.enterText(find.byType(EditableText).first, '');
        await tester.pump();
        for (var i = 0; i < 3; i++) {
          expect(opacityOf(i), 1);
        }
        // Another layout of the same documents comes in again, one after another.
        await tester.tap(find.byTooltip('Show as grid'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(opacityOf(0), lessThan(1));
        expect(opacityOf(2), lessThan(opacityOf(0)));
        await tester.pump(const Duration(seconds: 1));
        for (var i = 0; i < 3; i++) {
          expect(opacityOf(i), 1);
        }
      },
    );

    screenTest('the grid is two columns on a phone and more on a wide screen', (
      tester,
    ) async {
      await _pump(
        tester,
        seed: (kit) async {
          for (var i = 0; i < 4; i++) {
            await kit.add(
              title: 'Doc $i',
              updatedAt: DateTime.utc(2026, 12, 7, 10, i),
            );
          }
        },
      );
      await tester.tap(find.byTooltip('Show as grid'));
      await _settle(tester);
      final first = tester.getTopLeft(find.byType(DocumentGridCard).at(0)).dy;
      final second = tester.getTopLeft(find.byType(DocumentGridCard).at(1)).dy;
      final third = tester.getTopLeft(find.byType(DocumentGridCard).at(2)).dy;
      expect(second, first, reason: 'two in a row');
      expect(third, greaterThan(first));

      tester.view.physicalSize = const Size(900, 800) * 3;
      await _settle(tester);
      final a = tester.getTopLeft(find.byType(DocumentGridCard).at(0)).dy;
      final d = tester.getTopLeft(find.byType(DocumentGridCard).at(3)).dy;
      expect(d, a, reason: 'four in a row at 900 dp');
    });
  });

  group('search, category and order', () {
    Future<void> seedThree(TestLibrary kit) async {
      await kit.add(
        title: 'banana',
        sizeBytes: 500,
        updatedAt: DateTime.utc(2026, 12, 7, 10, 1),
      );
      await kit.add(
        title: 'Apple',
        kind: DocumentKind.word,
        extension: 'docx',
        sizeBytes: 9000,
        updatedAt: DateTime.utc(2026, 12, 7, 10, 5),
      );
      await kit.add(
        title: 'cherry',
        sizeBytes: 100,
        updatedAt: DateTime.utc(2026, 12, 7, 10, 9),
      );
    }

    screenTest('the search narrows the list by name', (tester) async {
      await _pump(tester, seed: seedThree);
      await tester.enterText(find.byType(TextField), 'ban');
      await _settle(tester);
      expect(find.text('banana'), findsOneWidget);
      expect(find.text('Apple'), findsNothing);
      expect(find.text('1 document'), findsOneWidget);
    });

    screenTest('nothing matching offers to clear the filters', (tester) async {
      await _pump(tester, seed: seedThree);
      await tester.enterText(find.byType(TextField), 'zzz');
      await _settle(tester);
      expect(find.text('Nothing found'), findsOneWidget);
      expect(
        find.text('No document matches. Try another word or category.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Clear filters'));
      await _settle(tester);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('3 documents'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    screenTest('the chips are the categories that exist, and choose one', (
      tester,
    ) async {
      await _pump(tester, seed: seedThree);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('PDF'), findsWidgets);
      expect(find.text('Word'), findsOneWidget);
      expect(find.text('Images'), findsNothing, reason: 'there are none');

      await tester.tap(find.text('Word'));
      await _settle(tester);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('banana'), findsNothing);
      expect(find.text('1 document'), findsOneWidget);

      await tester.tap(find.text('All'));
      await _settle(tester);
      expect(find.text('3 documents'), findsOneWidget);
    });

    screenTest('the sheet chooses the order', (tester) async {
      await _pump(tester, seed: seedThree);
      // Newest first: cherry, Apple, banana.
      expect(_top(tester, 'cherry'), lessThan(_top(tester, 'Apple')));
      expect(_top(tester, 'Apple'), lessThan(_top(tester, 'banana')));

      await tester.tap(find.text('Newest first'));
      await tester.pumpAndSettle();
      expect(find.text('Sort by'), findsOneWidget);
      await tester.tap(find.text('Name, A to Z'));
      await tester.pumpAndSettle();
      expect(_top(tester, 'Apple'), lessThan(_top(tester, 'banana')));
      expect(_top(tester, 'banana'), lessThan(_top(tester, 'cherry')));
      expect(find.text('Name, A to Z'), findsOneWidget);

      await tester.tap(find.text('Name, A to Z'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Largest first'));
      await tester.pumpAndSettle();
      expect(_top(tester, 'Apple'), lessThan(_top(tester, 'banana')));
      expect(_top(tester, 'banana'), lessThan(_top(tester, 'cherry')));

      await tester.tap(find.text('Largest first'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Smallest first'));
      await tester.pumpAndSettle();
      expect(_top(tester, 'cherry'), lessThan(_top(tester, 'banana')));
    });
  });

  group('selecting', () {
    Future<void> seedTwo(TestLibrary kit) async {
      await kit.add(
        title: 'First',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 1),
      );
      await kit.add(
        title: 'Second',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 2),
      );
    }

    screenTest('a long press selects, a tap adds, the bar says how many', (
      tester,
    ) async {
      await _pump(tester, seed: seedTwo);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byTooltip('Cancel selection'), findsOneWidget);

      await tester.tap(find.text('Second'));
      await _settle(tester);
      expect(find.text('2 selected'), findsOneWidget);
      expect(
        tester
            .widgetList<DoxoraDocumentRow>(find.byType(DoxoraDocumentRow))
            .every((row) => row.selected),
        isTrue,
      );

      await tester.tap(find.text('First'));
      await _settle(tester);
      expect(find.text('1 selected'), findsOneWidget);
    });

    screenTest('a tap in selecting does not say that opening is missing', (
      tester,
    ) async {
      await _pump(tester, seed: seedTwo);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.text('Second'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("Opening documents isn't available yet"), findsNothing);
    });

    screenTest('cancelling returns to the title and the row buttons', (
      tester,
    ) async {
      await _pump(tester, seed: seedTwo);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      expect(
        find.byTooltip('More options'),
        findsOneWidget,
        reason: 'the bar only',
      );
      await tester.tap(find.byTooltip('Cancel selection'));
      await _settle(tester);
      expect(find.text('Files'), findsOneWidget);
      expect(find.byTooltip('More options'), findsNWidgets(2));
    });

    screenTest('the bar can select all', (tester) async {
      await _pump(tester, seed: seedTwo);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
    });

    screenTest('shares and deletes what is selected', (tester) async {
      final sharer = FakeSharer();
      await _pump(tester, seed: seedTwo, sharer: sharer);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.text('Second'));
      await _settle(tester);

      await tester.tap(find.byTooltip('Share'));
      await _settle(tester);
      expect(sharer.shared.single.map((d) => d.title), ['Second', 'First']);
      expect(find.text('First'), findsOneWidget);
      expect(
        find.byTooltip('Cancel selection'),
        findsNothing,
        reason: 'it ends',
      );

      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.text('Second'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Delete'));
      await _settle(tester);
      expect(find.text('2 documents deleted'), findsOneWidget);
      expect(find.text('First'), findsNothing);
      expect(find.text('No documents yet'), findsOneWidget);
    });
  });

  group('one document', () {
    screenTest(
      'a document that is not a PDF cannot be opened yet, and says so',
      (tester) async {
        await _pump(
          tester,
          seed: (kit) => kit.add(
            title: 'Only',
            kind: DocumentKind.word,
            extension: 'docx',
          ),
        );
        await tester.tap(find.text('Only'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text("Opening documents isn't available yet"),
          findsOneWidget,
        );
      },
    );

    screenTest('renames from its menu', (tester) async {
      await _pump(tester, seed: (kit) => kit.add(title: 'Old name'));
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(find.text('Rename document'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '  New name  ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await _settle(tester);
      expect(find.text('New name'), findsOneWidget);
      expect(find.text('Old name'), findsNothing);
    });

    screenTest('refuses an empty or too long name in the sheet itself', (
      tester,
    ) async {
      await _pump(tester, seed: (kit) => kit.add(title: 'Keep'));
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).last, '   ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsOneWidget);
      expect(
        find.text('Rename document'),
        findsOneWidget,
        reason: 'stays open',
      );

      await tester.enterText(find.byType(TextField).last, 'x' * 201);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Use at most 200 characters'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Keep'), findsOneWidget);
    });

    screenTest('deletes with an undo that brings it back', (tester) async {
      await _pump(tester, seed: (kit) => kit.add(title: 'Short lived'));
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await _settle(tester);
      expect(find.text('Short lived'), findsNothing);
      expect(find.text('Document deleted'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await _settle(tester);
      expect(find.text('Short lived'), findsOneWidget);
    });

    screenTest('shares from its menu, and says when that did not work', (
      tester,
    ) async {
      final sharer = FakeSharer();
      await _pump(
        tester,
        sharer: sharer,
        seed: (kit) => kit.add(title: 'To send'),
      );
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(sharer.shared.single.single.title, 'To send');

      sharer.failWith = const DocumentShareException('no room');
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('That did not work. Please try again.'), findsOneWidget);
    });
  });

  group('import', () {
    screenTest('the plus button opens the picker and says what came in', (
      tester,
    ) async {
      final picker = FakePicker([
        MemoryImportSource('Report.pdf', pdfBytes()),
        MemoryImportSource('photo.png', pngBytes()),
        MemoryImportSource('notes.xyz', 'x'.codeUnits),
      ]);
      await _pump(tester, picker: picker);
      await tester.tap(find.byTooltip('Import'));
      await _until(tester, () => picker.released == 1);
      expect(picker.opened, 1);
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('photo'), findsOneWidget);
      expect(find.textContaining('2 documents imported'), findsOneWidget);
      expect(
        find.textContaining("1 file couldn't be imported"),
        findsOneWidget,
      );
    });

    screenTest('one file that is refused says why', (tester) async {
      final picker = FakePicker([
        MemoryImportSource('fake.pdf', 'not a pdf'.codeUnits),
      ]);
      await _pump(tester, picker: picker);
      await tester.tap(find.byTooltip('Import'));
      await _until(tester, () => picker.released == 1);
      expect(
        find.text("The file is damaged or isn't what its name says"),
        findsOneWidget,
      );
    });

    screenTest('the empty state has the same button', (tester) async {
      final picker = FakePicker();
      await _pump(tester, picker: picker);
      await tester.tap(
        find.descendant(
          of: find.byType(DoxoraEmptyState),
          matching: find.text('Import'),
        ),
      );
      await _until(tester, () => picker.released == 1);
      expect(picker.opened, 1);
    });
  });

  group('every language and theme, small screen, large text', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final mode in Brightness.values) {
        screenTest(
          '${locale.languageCode} ${mode.name}: list, grid, selecting, no overflow',
          (tester) async {
            final now = DateTime.now().toUtc();
            await _pump(
              tester,
              locale: locale,
              mode: mode,
              textScale: 2,
              size: const Size(320, 568),
              seed: (kit) async {
                await kit.add(
                  title: 'عقد الإيجار ' * 4,
                  sizeBytes: 123456789,
                  updatedAt: now,
                );
                await kit.add(
                  title: 'Kira sözleşmesi İı çok uzun bir belge adı',
                  kind: DocumentKind.word,
                  extension: 'docx',
                  updatedAt: now.subtract(const Duration(days: 40)),
                );
                await kit.add(
                  title: 'Photo',
                  kind: DocumentKind.image,
                  extension: 'png',
                  bytes: pngBytes(),
                  updatedAt: now.subtract(const Duration(days: 1)),
                );
              },
            );
            expect(tester.takeException(), isNull, reason: 'list');
            // The second button of the title is the one that changes the layout.
            await tester.tap(find.byType(DoxoraIconButton).at(1));
            await _settle(tester);
            expect(
              tester.takeException(),
              isNull,
              reason: 'after the view button',
            );
            await tester.longPress(
              find.byType(DocumentGridCard).first,
              warnIfMissed: false,
            );
            await _settle(tester);
            expect(tester.takeException(), isNull, reason: 'selecting');
          },
        );
      }
    }
  });

  group('right to left', () {
    screenTest('in Arabic the picture is at the right of the name', (
      tester,
    ) async {
      await _pump(
        tester,
        locale: const Locale('ar'),
        seed: (kit) => kit.add(title: 'عقد الإيجار'),
      );
      final row = tester.getRect(find.byType(DoxoraDocumentRow));
      final title = tester.getTopRight(find.text('عقد الإيجار'));
      expect(
        title.dx,
        greaterThan(row.center.dx),
        reason: 'the name is at the right',
      );
    });

    screenTest('in English the picture is at the left of the name', (
      tester,
    ) async {
      await _pump(tester, seed: (kit) => kit.add(title: 'Rental'));
      final row = tester.getRect(find.byType(DoxoraDocumentRow));
      expect(
        tester.getTopLeft(find.text('Rental')).dx,
        lessThan(row.center.dx),
      );
    });
  });

  group('the PDF viewer from Files (P8-T3)', () {
    screenTest(
      'a tap on a PDF opens it in the viewer; the file is not touched',
      (tester) async {
        final opener = FakePdfOpener(pages: 7);
        late Document doc;
        final kit = await _pump(
          tester,
          pdfOpener: opener,
          seed: (kit) async => doc = await kit.add(
            title: 'Lease',
            bytes: List.generate(300, (i) => i % 200),
          ),
        );
        final file = kit.storage.storage.resolve(doc.relativePath);
        final before = file.readAsBytesSync();
        await tester.tap(find.text('Lease'));
        await _settle(tester);
        await until(
          tester,
          () => find.byType(PdfViewerScreen).evaluate().isNotEmpty,
        );
        await until(
          tester,
          () => find.text('Page 1 of 7').evaluate().isNotEmpty,
        );
        expect(opener.calls.single.$1, file.path);
        expect(file.readAsBytesSync(), before);
        await tester.tap(find.byTooltip('Back'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(PdfViewerScreen), findsNothing);
        expect(opener.opened.single.disposed, isTrue);
      },
    );

    screenTest('a tap in selecting selects, it does not open', (tester) async {
      final opener = FakePdfOpener();
      await _pump(
        tester,
        pdfOpener: opener,
        seed: (kit) async {
          await kit.add(title: 'First', bytes: [1]);
          await kit.add(title: 'Second', bytes: [2]);
        },
      );
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.text('Second'));
      await _settle(tester);
      expect(opener.calls, isEmpty);
      expect(find.byType(PdfViewerScreen), findsNothing);
    });

    screenTest(
      'a scan with a PDF has View PDF in its menu, which opens the PDF; a scan with none has no View PDF',
      (tester) async {
        final opener = FakePdfOpener(pages: 3);
        final cache = Directory.systemTemp.createTempSync('doxora_filesview_');
        addTearDown(() {
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        });
        String withPdf = '';
        String without = '';
        final kit = await _pump(
          tester,
          pdfOpener: opener,
          seed: (kit) async {
            final scans = ScanKit(kit.storage, cache);
            withPdf = (await scans.scan(1)).$1;
            without = (await scans.scan(1)).$1;
            await kit.storage.documents.rename(withPdf, 'Has PDF');
            await kit.storage.documents.rename(without, 'No PDF');
            final doc = (await kit.storage.documents.get(withPdf))!;
            final out = kit.storage.storage.resolve(doc.relativePath);
            out.parent.createSync(recursive: true);
            out.writeAsBytesSync(List.filled(500, 7));
            await kit.storage.documents.update(
              doc.copyWith(sizeBytes: 500, pageCount: 1),
            );
          },
        );
        expect(
          kit.storage.storage.exists('pages/$without/document.pdf'),
          isFalse,
        );
        // The scan with no PDF has no View PDF.
        await tester.tap(
          find.descendant(
            of: find.ancestor(
              of: find.text('No PDF'),
              matching: find.byType(DoxoraDocumentRow),
            ),
            matching: find.byTooltip('More options'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('View PDF'), findsNothing);
        await tester.tapAt(const Offset(10, 10));
        await _settle(tester);
        // The one with a PDF has it, and it opens the viewer, not the editor.
        await tester.tap(
          find.descendant(
            of: find.ancestor(
              of: find.text('Has PDF'),
              matching: find.byType(DoxoraDocumentRow),
            ),
            matching: find.byTooltip('More options'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('View PDF'), findsOneWidget);
        await tester.tap(find.text('View PDF'));
        await _settle(tester);
        await until(tester, () => opener.calls.isNotEmpty);
        expect(find.byType(PdfViewerScreen), findsOneWidget);
        expect(opener.calls.single.$1.endsWith('document.pdf'), isTrue);
      },
    );
  });

  group('split from Files', () {
    Future<void> seed(TestLibrary kit) async {
      await kit.add(
        title: 'Report',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 1),
      );
      await kit.add(
        title: 'Notes',
        kind: DocumentKind.word,
        extension: 'docx',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 0),
      );
    }

    screenTest('the menu of a PDF has Split and it opens with that file', (
      tester,
    ) async {
      await _pump(tester, seed: seed);
      await tester.tap(find.byTooltip('More options').first);
      await tester.pumpAndSettle();
      expect(find.text('Split'), findsOneWidget);
      await tester.tap(find.text('Split'));
      await tester.pumpAndSettle();
      expect(find.text('Split PDF'), findsOneWidget);
      expect(find.text('Report'), findsWidgets);
      expect(find.text('Every page'), findsOneWidget);
    });

    screenTest('the menu of a document that is not a PDF has no Split', (
      tester,
    ) async {
      await _pump(tester, seed: seed);
      await tester.tap(find.byTooltip('More options').last);
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Split'), findsNothing);
    });

    screenTest('one selected PDF has Split in the selection menu, two do not', (
      tester,
    ) async {
      await _pump(
        tester,
        seed: (kit) async {
          await kit.add(
            title: 'First',
            updatedAt: DateTime.utc(2026, 12, 7, 10, 1),
          );
          await kit.add(
            title: 'Second',
            updatedAt: DateTime.utc(2026, 12, 7, 10, 2),
          );
        },
      );
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Split'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Split'), findsNothing);
      expect(find.text('Merge'), findsOneWidget);
    });
  });

  group('merge from the selection', () {
    Future<void> seed(TestLibrary kit) async {
      await kit.add(
        title: 'First',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 1),
      );
      await kit.add(
        title: 'Second',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 2),
      );
      await kit.add(
        title: 'Notes',
        kind: DocumentKind.word,
        extension: 'docx',
        updatedAt: DateTime.utc(2026, 12, 7, 10, 3),
      );
    }

    Future<void> openMore(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
    }

    screenTest(
      'two PDFs: Merge opens the screen with them in the order they were selected',
      (tester) async {
        await _pump(tester, seed: seed);
        await tester.longPress(find.text('Second'));
        await _settle(tester);
        await tester.tap(find.text('First'));
        await tester.pump(const Duration(milliseconds: 300));
        await openMore(tester);
        expect(find.text('Merge'), findsOneWidget);
        await tester.tap(find.text('Merge'));
        await tester.pumpAndSettle();
        expect(find.text('Merge PDFs'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Second').first).dy,
          lessThan(tester.getTopLeft(find.text('First').first).dy),
          reason: 'the one selected first is first',
        );
        expect(find.text('Second - Merged'), findsOneWidget);
      },
    );

    screenTest('one document, or a document that is not a PDF, has no Merge', (
      tester,
    ) async {
      await _pump(tester, seed: seed);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await openMore(tester);
      expect(find.text('Merge'), findsNothing, reason: 'one document');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notes'));
      await tester.pump(const Duration(milliseconds: 300));
      await openMore(tester);
      expect(find.text('Merge'), findsNothing, reason: 'a Word document');
    });

    screenTest('a scan that has no PDF yet cannot be merged', (tester) async {
      final cache = Directory.systemTemp.createTempSync('doxora_mergescan_');
      addTearDown(() => cache.deleteSync(recursive: true));
      await _pump(
        tester,
        seed: (kit) async {
          await kit.add(title: 'One');
          final id = (await ScanKit(kit.storage, cache).scan(1)).$1;
          await kit.storage.documents.rename(id, 'Raw scan');
        },
      );
      await tester.longPress(find.text('One'));
      await _settle(tester);
      await tester.tap(find.text('Raw scan'));
      await tester.pump(const Duration(milliseconds: 300));
      await openMore(tester);
      expect(find.text('Merge'), findsNothing);
    });

    screenTest(
      'more than twenty selected says so and does not open the screen',
      (tester) async {
        await _pump(
          tester,
          size: const Size(360, 780),
          seed: (kit) async {
            for (var i = 0; i < 21; i++) {
              await kit.add(
                title: 'Doc ${i.toString().padLeft(2, '0')}',
                updatedAt: DateTime.utc(2026, 12, 7, 10, i),
              );
            }
          },
        );
        await tester.longPress(find.text('Doc 20'));
        await _settle(tester);
        await openMore(tester);
        await tester.tap(find.text('Select all'));
        await tester.pumpAndSettle();
        await openMore(tester);
        await tester.tap(find.text('Merge'));
        await tester.pumpAndSettle();
        expect(
          find.text('You can merge up to 20 files at a time.'),
          findsOneWidget,
        );
        expect(find.text('Merge PDFs'), findsNothing);
      },
    );

    screenTest('coming back from the merge leaves nothing selected', (
      tester,
    ) async {
      await _pump(tester, seed: seed);
      await tester.longPress(find.text('First'));
      await _settle(tester);
      await tester.tap(find.text('Second'));
      await tester.pump(const Duration(milliseconds: 300));
      await openMore(tester);
      await tester.tap(find.text('Merge'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.textContaining('selected'), findsNothing);
      expect(find.text('Files'), findsOneWidget);
    });
  });
}

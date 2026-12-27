// The read-only scan viewer (P6-T5b): opening a saved scan from Files, its grid
// of pages, one page in full screen with swipe and zoom, the actions Files hides
// for a scan with no PDF, the way in from the message after a scan, three
// languages, and that browsing never changes an original.
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/presentation/files_screen.dart';
import 'package:document_app/features/scanner/presentation/scan_page_viewer.dart';
import 'package:document_app/features/scanner/presentation/scan_pages_screen.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_camera.dart';

/// A scanned document of [count] pages in the library, written as the scanner
/// writes them, and the bytes of each original.
class _Scan {
  _Scan(this.document, this.originals);

  final Document document;
  final Map<String, List<int>> originals;
}

Future<_Scan> _makeScan(
  TestLibrary kit, {
  int count = 3,
  String title = 'Scan 8 Dec 2026',
}) async {
  final cache = Directory.systemTemp.createTempSync('doxora_view_cache_');
  try {
    final session = StorageScanSession(
      openStorage: () async => kit.storage,
      title: (_) => title,
    );
    for (var i = 0; i < count; i++) {
      final image = img.Image(width: 60, height: 80);
      img.fill(image, color: img.ColorRgb8(40 + 50 * i, 90, 200 - 40 * i));
      final bytes = img.encodeJpg(image);
      final file = File('${cache.path}/p$i.jpg')..writeAsBytesSync(bytes);
      await session.save(
        CapturedPhoto(
          path: file.path,
          bytes: bytes.length,
          took: Duration.zero,
        ),
      );
    }
    final document = (await kit.storage.documents.get(session.documentId!))!;
    return _Scan(document, {
      for (final p in session.added)
        p.originalPath: kit.storage.storage
            .resolve(p.originalPath)
            .readAsBytesSync(),
    });
  } finally {
    cache.deleteSync(recursive: true);
  }
}

Future<TestLibrary> _pumpFiles(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(360, 780),
  required Future<void> Function(TestLibrary kit) seed,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final kit = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(kit.dispose));
  await tester.runAsync(() => seed(kit));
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
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SafeArea(
          child: FilesScreen(library: kit.library, onSettings: () {}),
        ),
      ),
    ),
  );
  await _settle(tester);
  return kit;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Lets real work (reading files) run, a little at a time, until [done].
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

/// Opens the read-only view of the original photos, from the scan's menu in Files
/// (pressing a scan opens the editor).
Future<void> _openOriginals(
  WidgetTester tester, {
  String more = 'More options',
  String originals = 'Original photos',
}) async {
  await tester.tap(find.byTooltip(more).first);
  await _settle(tester);
  await tester.tap(find.text(originals));
  await _settle(tester);
}

Map<String, List<int>> _filesUnder(Directory root) => {
  for (final f in root.listSync(recursive: true).whereType<File>())
    f.path: f.readAsBytesSync(),
};

void main() {
  group('in Files', () {
    screenTest('a scan shows its page count, not a PDF of 0 bytes', (
      tester,
    ) async {
      await _pumpFiles(
        tester,
        seed: (kit) async {
          await _makeScan(kit, count: 3);
        },
      );
      expect(find.text('Scan 8 Dec 2026'), findsOneWidget);
      expect(find.text('3 pages'), findsOneWidget);
      expect(find.textContaining('0 B'), findsNothing);
    });

    screenTest('pressing a scan opens its pages', (tester) async {
      await _pumpFiles(
        tester,
        seed: (kit) async {
          await _makeScan(kit, count: 3);
        },
      );
      await _openOriginals(tester);
      expect(find.byType(ScanPagesScreen), findsOneWidget);
      for (var n = 1; n <= 3; n++) {
        expect(find.bySemanticsLabel('Page $n'), findsOneWidget);
      }
      expect(find.text('Opening documents isn\'t available yet'), findsNothing);
    });

    screenTest(
      'a document that is not a PDF still says that opening is not available',
      (tester) async {
        await _pumpFiles(
          tester,
          seed: (kit) async {
            await kit.add(
              title: 'Contract',
              kind: DocumentKind.word,
              extension: 'docx',
            );
          },
        );
        await tester.tap(find.text('Contract'));
        await _settle(tester);
        expect(find.byType(ScanPagesScreen), findsNothing);
        expect(
          find.text('Opening documents isn\'t available yet'),
          findsOneWidget,
        );
      },
    );

    screenTest(
      'a scan offers rename and delete but not share; a PDF offers all three',
      (tester) async {
        await _pumpFiles(
          tester,
          seed: (kit) async {
            await _makeScan(kit, count: 1);
            await kit.add(title: 'Contract');
          },
        );
        final more = find.byTooltip('More options');
        expect(more, findsNWidgets(2));
        // The scan is newest or oldest; find the sheet by its title.
        for (var i = 0; i < 2; i++) {
          await tester.tap(more.at(i));
          await _settle(tester);
          final isScan = find.text('Scan 8 Dec 2026').evaluate().length > 1;
          expect(find.text('Rename'), findsOneWidget);
          expect(find.text('Delete'), findsOneWidget);
          expect(
            find.text('Share'),
            isScan ? findsNothing : findsOneWidget,
            reason: isScan ? 'a scan cannot be shared yet' : 'a PDF can',
          );
          await tester.tapAt(const Offset(5, 5));
          await _settle(tester);
        }
      },
    );

    screenTest('selecting a scan hides Share, and a mixed selection too', (
      tester,
    ) async {
      await _pumpFiles(
        tester,
        seed: (kit) async {
          await _makeScan(kit, count: 1);
          await kit.add(title: 'Contract');
        },
      );
      await tester.longPress(find.text('Contract'));
      await _settle(tester);
      expect(find.byTooltip('Share'), findsOneWidget);
      await tester.tap(find.text('Scan 8 Dec 2026'));
      await _settle(tester);
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.byTooltip('Share'), findsNothing);
      expect(find.byTooltip('Delete'), findsOneWidget);
    });
  });

  group('the pages and the full-screen page', () {
    screenTest('a page opens full screen and the pages are swiped', (
      tester,
    ) async {
      await _pumpFiles(
        tester,
        seed: (kit) async {
          await _makeScan(kit, count: 3);
        },
      );
      await _openOriginals(tester);
      await tester.tap(find.bySemanticsLabel('Page 2'));
      await _settle(tester);
      expect(find.byType(ScanPageViewer), findsOneWidget);
      expect(find.text('Page 2 of 3'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await _settle(tester);
      expect(find.text('Page 3 of 3'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await _settle(tester);
      expect(find.text('Page 1 of 3'), findsOneWidget);
      // Closing the page returns to the grid; Back returns to Files.
      await tester.tap(find.byType(CloseButton));
      await _settle(tester);
      expect(find.byType(ScanPageViewer), findsNothing);
      expect(find.byType(ScanPagesScreen), findsOneWidget);
      await tester.pageBack();
      await _settle(tester);
      expect(find.byType(ScanPagesScreen), findsNothing);
      expect(find.byType(FilesScreen), findsOneWidget);
    });

    screenTest('double tap zooms, and a zoomed page is not swiped away', (
      tester,
    ) async {
      await _pumpFiles(
        tester,
        seed: (kit) async {
          await _makeScan(kit, count: 2);
        },
      );
      await _openOriginals(tester);
      await tester.tap(find.bySemanticsLabel('Page 1'));
      await _settle(tester);
      final viewer = find.byType(InteractiveViewer);
      final centre = tester.getCenter(viewer);
      await tester.tapAt(centre);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(centre);
      await _settle(tester);
      final state = tester.widget<InteractiveViewer>(viewer);
      expect(
        state.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(2),
      );
      // The drag moves the zoomed picture; the pager stays on page 1.
      await tester.drag(viewer, const Offset(-200, 0));
      await _settle(tester);
      expect(find.text('Page 1 of 2'), findsOneWidget);
      // A second double tap brings the page back, and then it can be swiped.
      await tester.tapAt(centre);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(centre);
      await _settle(tester);
      expect(
        tester
            .widget<InteractiveViewer>(viewer)
            .transformationController!
            .value
            .getMaxScaleOnAxis(),
        closeTo(1, 0.01),
      );
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await _settle(tester);
      expect(find.text('Page 2 of 2'), findsOneWidget);
    });

    screenTest('a page whose picture is gone says so, and the others show', (
      tester,
    ) async {
      late _Scan scan;
      final kit = await _pumpFiles(
        tester,
        seed: (kit) async {
          scan = await _makeScan(kit, count: 2);
        },
      );
      final second = scan.originals.keys.last;
      await tester.runAsync(
        () async => kit.storage.storage.resolve(second).delete(),
      );
      await _openOriginals(tester);
      await tester.tap(find.bySemanticsLabel('Page 2'));
      await _until(
        tester,
        () => find
            .text('The picture of this page is missing.')
            .evaluate()
            .isNotEmpty,
      );
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await _settle(tester);
      expect(find.text('Page 1 of 2'), findsOneWidget);
      // Let the open files go before the folder is removed (Windows).
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
    });

    screenTest('a scan with no pages says so', (tester) async {
      await _pumpFiles(
        tester,
        seed: (kit) async {
          final now = DateTime.utc(2026, 12, 8, 10);
          await kit.storage.documents.create(
            ScanDocument.create(
              id: DocumentId.generate(),
              title: 'Empty scan',
              now: now,
            ),
          );
        },
      );
      await _openOriginals(tester);
      expect(find.text('This scan has no pages.'), findsOneWidget);
    });

    screenTest('browsing never changes an original or adds a file', (
      tester,
    ) async {
      late _Scan scan;
      final kit = await _pumpFiles(
        tester,
        seed: (kit) async {
          scan = await _makeScan(kit, count: 3);
        },
      );
      final before = _filesUnder(kit.directory)
        ..removeWhere((path, _) => path.endsWith('.db'));
      await _openOriginals(tester);
      for (var n = 1; n <= 3; n++) {
        await tester.tap(find.bySemanticsLabel('Page $n'));
        await _settle(tester);
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await _settle(tester);
        await tester.tap(find.byType(CloseButton));
        await _settle(tester);
      }
      await tester.pageBack();
      await _settle(tester);
      final after = _filesUnder(kit.directory)
        ..removeWhere((path, _) => path.endsWith('.db'));
      expect(after.keys.toSet(), before.keys.toSet(), reason: 'no file added');
      for (final entry in scan.originals.entries) {
        expect(
          kit.storage.storage.resolve(entry.key).readAsBytesSync(),
          entry.value,
          reason: 'byte for byte: ${entry.key}',
        );
      }
      final pages = await tester.runAsync(
        () => kit.storage.pages.pagesOf(scan.document.id),
      );
      expect(pages!.length, 3);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      screenTest('opens and reads in ${locale.languageCode}', (tester) async {
        await _pumpFiles(
          tester,
          locale: locale,
          seed: (kit) async {
            await _makeScan(kit, count: 3, title: 'Scan');
          },
        );
        final l10n = await AppLocalizations.delegate.load(locale);
        await _openOriginals(
          tester,
          more: (await AppLocalizations.delegate.load(locale)).filesMoreOptions,
          originals: (await AppLocalizations.delegate.load(locale))
              .pagesOriginals,
        );
        await tester.tap(find.bySemanticsLabel(l10n.scanViewPageNumber(1)));
        await _settle(tester);
        expect(find.text(l10n.scanViewPageOf(1, 3)), findsOneWidget);
        // The next page is a swipe the way the language reads: left to right
        // in Arabic, right to left otherwise.
        final toNext = locale.languageCode == 'ar'
            ? const Offset(300, 0)
            : const Offset(-300, 0);
        await tester.drag(find.byType(PageView), toNext);
        await _settle(tester);
        expect(find.text(l10n.scanViewPageOf(2, 3)), findsOneWidget);
      });
    }

    screenTest('holds on a small screen with double-size text', (tester) async {
      await _pumpFiles(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        seed: (kit) async {
          await _makeScan(kit, count: 5);
        },
      );
      await _openOriginals(tester);
      expect(find.byType(ScanPagesScreen), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Page 1'));
      await _settle(tester);
      expect(find.text('Page 1 of 5'), findsOneWidget);
    });
  });

  group('from the message after a scan', () {
    screenTest('View opens the pages of the scan that was saved', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      final kit = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(kit.dispose));
      final cache = Directory.systemTemp.createTempSync('doxora_view_cam_');
      addTearDown(() {
        if (cache.existsSync()) cache.deleteSync(recursive: true);
      });
      final camera = _JpegCamera(cache);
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
                onPressed: () => openScanner(
                  context,
                  createCamera: () => camera,
                  createFinder: () async => FakeLiveFinder([nothing]),
                  library: kit.library,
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
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await _until(tester, () => find.text('Done').evaluate().isNotEmpty);
      // Closing (not Done, which opens the editor) says the pages are saved.
      await tester.tap(find.byTooltip('Close the scanner'));
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('1 page saved'), findsOneWidget);
      await tester.tap(find.text('View'));
      await _until(
        tester,
        () => find.byType(ScanPagesScreen).evaluate().isNotEmpty,
      );
      await _until(
        tester,
        () => find.bySemanticsLabel('Page 1').evaluate().isNotEmpty,
      );
      expect(find.bySemanticsLabel('Page 1'), findsOneWidget);
    });
  });
}

/// A camera whose shutter leaves a real JPEG in a folder, as the phone does.
class _JpegCamera extends FakeCameraSource {
  _JpegCamera(this.folder);

  final Directory folder;
  int _n = 0;

  @override
  Future<CapturedPhoto> capture() async {
    shutters++;
    final image = img.Image(width: 48, height: 64);
    img.fill(image, color: img.ColorRgb8(120, 130, 140));
    final bytes = img.encodeJpg(image);
    final file = File('${folder.path}/shot_${_n++}.jpg')
      ..writeAsBytesSync(bytes);
    return CapturedPhoto(
      path: file.path,
      bytes: bytes.length,
      took: const Duration(milliseconds: 5),
    );
  }
}

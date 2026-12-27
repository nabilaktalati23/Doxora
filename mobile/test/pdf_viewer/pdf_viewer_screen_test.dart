// The PDF viewer on screen (P8-T3, features/pdf_viewer/presentation/
// pdf_viewer_screen.dart): the title and the page in view, go to a page, the
// password question, a file that cannot be opened, Share, and three languages,
// both themes and a small screen at double text. A fake draws the pages; PDFium
// itself is tried on the phone.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_controller.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_pdf_viewer.dart';

class _Rig {
  _Rig(this.lib, this.document, this.opener, this.view, this.controller);

  final TestLibrary lib;
  final Document document;
  final FakePdfOpener opener;
  final FakeReadingView view;
  final PdfViewerController controller;
  int shared = 0;
}

Future<_Rig> _pump(
  WidgetTester tester, {
  int pages = 5,
  String? password,
  PdfOpenErrorCode? failWith,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
  bool share = true,
  String title = 'Rental agreement',
  bool wait = true,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final lib = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(lib.dispose));
  final document = (await tester.runAsync(
    () => lib.add(title: title, bytes: List.filled(64, 1)),
  ))!;
  final opener = FakePdfOpener(
    pages: pages,
    password: password,
    failWith: failWith,
  );
  final view = FakeReadingView();
  final controller = PdfViewerController(
    document: document,
    file: lib.storage.storage.resolve(document.relativePath),
    opener: opener,
    documents: lib.storage.documents,
  );
  late _Rig rig;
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
      home: const Scaffold(body: Text('before the viewer')),
    ),
  );
  rig = _Rig(lib, document, opener, view, controller);
  addTearDown(controller.dispose);
  unawaited(
    Navigator.of(tester.element(find.text('before the viewer'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PdfViewerScreen(
          controller: controller,
          view: view,
          onShare: share ? () => rig.shared++ : null,
        ),
      ),
    ),
  );
  await settle(tester);
  if (wait) {
    await until(tester, () => controller.phase != PdfViewerPhase.opening);
  }
  return rig;
}

void main() {
  group('reading', () {
    screenTest(
      'shows the title, the page in view and the pages; the pages sit on the design\'s reading ground',
      (tester) async {
        final r = await _pump(tester);
        expect(find.text('Rental agreement'), findsOneWidget);
        expect(find.text('Page 1 of 5'), findsOneWidget);
        expect(find.text('Fake page 1'), findsOneWidget);
        expect(r.view.background, isNotNull);
        expect(r.view.builds, greaterThan(0));
      },
    );

    screenTest('the page in view follows the view', (tester) async {
      final r = await _pump(tester);
      r.view.listener!.pageChanged(3);
      await settle(tester);
      expect(find.text('Page 3 of 5'), findsOneWidget);
    });

    screenTest('Back leaves the viewer and lets the file go', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text('before the viewer'), findsOneWidget);
    });
  });

  group('go to a page', () {
    screenTest('asks for a page number and goes there', (tester) async {
      final r = await _pump(tester);
      await tester.tap(find.byTooltip('Go to page'));
      await settle(tester);
      expect(find.text('Page number'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '4');
      await tester.tap(find.text('Go'));
      await settle(tester);
      expect(r.view.wentTo, [4]);
      expect(find.text('Page 4 of 5'), findsOneWidget);
    });

    screenTest('a number that is not a page says so and stays open', (
      tester,
    ) async {
      final r = await _pump(tester);
      await tester.tap(find.byTooltip('Go to page'));
      await settle(tester);
      for (final bad in ['0', '9', '']) {
        await tester.enterText(find.byType(EditableText), bad);
        await tester.tap(find.text('Go'));
        await settle(tester);
        expect(
          find.text('Enter a page from 1 to 5'),
          findsOneWidget,
          reason: '"$bad"',
        );
      }
      expect(r.view.wentTo, isEmpty);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(find.text('Page number'), findsNothing);
    });

    screenTest('Arabic-Indic digits are page numbers too', (tester) async {
      final r = await _pump(tester, locale: const Locale('ar'));
      await tester.tap(find.byTooltip('الانتقال إلى صفحة'));
      await settle(tester);
      await tester.enterText(find.byType(EditableText), '٣');
      await tester.tap(find.text('انتقال'));
      await settle(tester);
      expect(r.view.wentTo, [3]);
    });

    screenTest('a single page has nothing to go to', (tester) async {
      await _pump(tester, pages: 1);
      expect(find.byTooltip('Go to page'), findsNothing);
      expect(find.text('Page 1 of 1'), findsOneWidget);
    });
  });

  group('share', () {
    screenTest(
      'Share is offered and used; it is hidden when there is nothing to share with',
      (tester) async {
        final r = await _pump(tester);
        await tester.tap(find.byTooltip('Share'));
        await settle(tester);
        expect(r.shared, 1);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    screenTest('no Share when it is not given', (tester) async {
      await _pump(tester, share: false);
      expect(find.byTooltip('Share'), findsNothing);
    });
  });

  group('a protected file', () {
    screenTest(
      'asks for the password in a sheet that says it is not kept; a wrong one is said; the right one opens the pages',
      (tester) async {
        final r = await _pump(tester, password: 'sesame');
        expect(find.text('This PDF is protected'), findsOneWidget);
        expect(find.textContaining('is not saved'), findsOneWidget);
        // The field hides what is typed.
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.obscureText, isTrue);

        await tester.enterText(find.byType(EditableText), 'nope');
        await tester.tap(find.text('Open'));
        await settle(tester);
        await until(tester, () => r.controller.wrongPassword);
        expect(
          find.text("That password didn't work. Try again."),
          findsOneWidget,
        );
        expect(find.text('Fake page 1'), findsNothing);

        await tester.enterText(find.byType(EditableText), 'sesame');
        await tester.tap(find.text('Open'));
        await settle(tester);
        await until(tester, () => r.controller.phase == PdfViewerPhase.ready);
        expect(find.text('Fake page 1'), findsOneWidget);
        expect(find.text('This PDF is protected'), findsNothing);
      },
    );

    screenTest('Cancel closes the viewer', (tester) async {
      final r = await _pump(tester, password: 'sesame');
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await settle(tester);
      expect(find.text('before the viewer'), findsOneWidget);
      expect(r.controller.gaveUp, isTrue);
      expect(r.opener.opened, isEmpty);
    });
  });

  group('a file that cannot be opened', () {
    screenTest('says why, and Retry opens it again', (tester) async {
      final r = await _pump(tester, failWith: PdfOpenErrorCode.damaged);
      expect(find.text("This PDF can't be opened"), findsOneWidget);
      expect(find.text("The file is damaged or isn't a PDF."), findsOneWidget);
      expect(find.byTooltip('Go to page'), findsNothing);
      r.opener.failWith = PdfOpenErrorCode.unreadable;
      await tester.tap(find.text('Retry'));
      await settle(tester);
      await until(
        tester,
        () => r.controller.failure == PdfOpenErrorCode.unreadable,
      );
      expect(
        find.text(
          "The file couldn't be read. It may have been moved or deleted.",
        ),
        findsOneWidget,
      );
      r.opener.failWith = null;
      await tester.tap(find.text('Retry'));
      await settle(tester);
      await until(tester, () => r.controller.phase == PdfViewerPhase.ready);
      expect(find.text('Fake page 1'), findsOneWidget);
    });
  });

  group('languages, themes and a small screen', () {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final mode in Brightness.values) {
        screenTest(
          '${locale.languageCode}, ${mode.name}: reading, the questions and a failure draw without overflow',
          (tester) async {
            final r = await _pump(
              tester,
              locale: locale,
              mode: mode,
              title: 'Kira sözleşmesi — عقد الإيجار',
            );
            expect(tester.takeException(), isNull);
            expect(
              Directionality.of(tester.element(find.byType(PdfViewerScreen))),
              locale.languageCode == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            await tester.tap(
              find.byTooltip(
                AppLocalizations.of(
                  tester.element(find.byType(PdfViewerScreen)),
                ).viewerGoToPage,
              ),
            );
            await settle(tester);
            expect(tester.takeException(), isNull);
            await tester.enterText(find.byType(EditableText), '99');
            await tester.tap(
              find.text(
                AppLocalizations.of(
                  tester.element(find.byType(PdfViewerScreen)),
                ).viewerGo,
              ),
            );
            await settle(tester);
            expect(tester.takeException(), isNull);
            // A failure.
            r.opener.failWith = PdfOpenErrorCode.damaged;
            await tester.tapAt(const Offset(10, 10));
            await settle(tester);
            unawaited(r.controller.open());
            await until(
              tester,
              () => r.controller.phase == PdfViewerPhase.failed,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    screenTest(
      'a 320 dp screen at double text size holds the bar, the pages, the failure and the password question',
      (tester) async {
        final r = await _pump(
          tester,
          size: const Size(320, 640),
          textScale: 2,
          locale: const Locale('ar'),
          title: 'عقد الإيجار الطويل جدًا لشقة في مدينة بعيدة',
        );
        expect(tester.takeException(), isNull);
        r.opener.password = 'x';
        unawaited(r.controller.retry());
        r.opener.failWith = PdfOpenErrorCode.damaged;
        unawaited(r.controller.open());
        await until(tester, () => r.controller.phase == PdfViewerPhase.failed);
        expect(tester.takeException(), isNull);
        r.opener.failWith = null;
        unawaited(r.controller.retry());
        await until(
          tester,
          () => r.controller.phase == PdfViewerPhase.needsPassword,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  test('a PDF file can be opened by the fake from a real path', () async {
    final dir = Directory.systemTemp.createTempSync('doxora_viewer_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final pdf = await FakePdfOpener().open('${dir.path}/x.pdf');
    expect(pdf.pageCount, 5);
  });
}

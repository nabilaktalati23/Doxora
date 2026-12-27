// Smoke test for the preview sheet in tool/component_check.dart: it builds and
// lays out without errors on a phone-sized screen in light and dark and in each
// language, the bar at the top switches both, the sample picture is a real
// image, and the components on it answer to touch.
import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../tool/component_check.dart';
import '../../../tool/sample_pages.dart';

/// Opens the sheet with its four pages already drawn. The pages are drawn in
/// real time, so the test waits for them, then lets the sheet take them.
Future<void> _open(WidgetTester tester) async {
  await tester.runAsync(renderSamplePages);
  await tester.pumpWidget(const ComponentCheckApp());
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

Future<void> _scrollTo(WidgetTester tester, Finder what) async {
  await tester.scrollUntilVisible(
    what,
    600,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 200,
  );
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
}

Future<void> _scrollThrough(WidgetTester tester) async {
  // Down the whole sheet in steps, so that every part is laid out once.
  final list = find.byType(Scrollable).first;
  for (var i = 0; i < 80; i++) {
    await tester.drag(list, const Offset(0, -500));
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'step $i');
  }
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('the preview sheet works in ${brightness.name} mode', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1080, 2436)
        ..devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await _open(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Doxora components'), findsOneWidget);

      // It starts as the phone is.
      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app().themeMode,
        brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      );

      // Each language lays out whole, both ways of reading, in both themes.
      for (final language in [
        ('English', 'Doxora components', TextDirection.ltr),
        ('Türkçe', 'Doxora bileşenleri', TextDirection.ltr),
        ('العربية', 'مكوّنات دوكسورا', TextDirection.rtl),
      ]) {
        await tester.tap(find.text(language.$1));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: language.$1);
        expect(find.text(language.$2), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text(language.$2))),
          language.$3,
        );
        await _scrollThrough(tester);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, 100000),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.text(brightness == Brightness.dark ? 'Light' : 'Dark'),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${language.$1} flipped',
        );
        await _scrollThrough(tester);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, 100000),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(brightness == Brightness.dark ? 'Dark' : 'Light'),
        );
        await tester.pumpAndSettle();
        expect(
          app().themeMode,
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        );
      }
    });
  }

  testWidgets(
    'the sheet shows the drawn pages in its thumbnails and a row answers a touch',
    (tester) async {
      tester.view
        ..physicalSize = const Size(1080, 2436)
        ..devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final pages = (await tester.runAsync(renderSamplePages))!;
      await _open(tester);
      expect(find.text('Last touch: -'), findsOneWidget);

      // The first thumbnails hold the four drawn pages, not empty paper.
      final shown = tester
          .widgetList<Image>(find.byType(Image))
          .map((i) => i.image)
          .toList();
      for (final page in pages.all) {
        expect(shown, contains(page.provider), reason: page.name);
      }

      // A row of the sheet, further down, answers a touch.
      await tester.scrollUntilVisible(
        find.text('Rental contract'),
        600,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 50,
      );
      await tester.tap(find.text('Rental contract').first);
      await tester.pump();
      expect(find.text('Last touch: row "Rental contract"'), findsOneWidget);
      await tester.tap(find.byType(DoxoraIconButton).first);
      await tester.pump();
      expect(find.textContaining('Last touch: more of'), findsOneWidget);
    },
  );

  testWidgets('an English and an Arabic document are in every language', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2436)
      ..devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await _open(tester);
    for (final language in ['English', 'Türkçe', 'العربية']) {
      await tester.tap(find.text(language));
      await tester.pumpAndSettle();
      // Back to the top, then down to the two documents.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 100000));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Rental agreement'));
      await _scrollTo(tester, find.text('عقد إيجار'));
      expect(tester.takeException(), isNull, reason: language);
    }
  });

  testWidgets('the earlier components still answer to touch', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2436)
      ..devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await _open(tester);

    // A chip turns on, a switch turns off.
    final chip = find.text('Images');
    await _scrollTo(tester, chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<DoxoraChip>(find.byType(DoxoraChip))
          .where((c) => c.label == 'Images' && c.selected),
      hasLength(1),
    );
    final switchRow = find.text('Remove shadows');
    await _scrollTo(tester, switchRow);
    await tester.tap(switchRow);
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<DoxoraSwitch>(find.byType(DoxoraSwitch))
          .where((s) => !s.value),
      hasLength(1),
    );
  });

  // The snackbar, the dialog, the bottom sheet and the progress of the sheet,
  // pressed through in every language and in both themes.
  const words = {
    'English': (
      delete: 'Delete the sample document',
      deleted: 'Document deleted',
      undo: 'Undo',
      permanent: 'Delete for good…',
      title: 'Delete for good?',
      confirm: 'Delete',
      cancel: 'Cancel',
      export: 'Export…',
      save: 'Save',
      start: 'Start',
      page: 'Processing page 3 of 12',
    ),
    'Türkçe': (
      delete: 'Örnek belgeyi sil',
      deleted: 'Belge silindi',
      undo: 'Geri al',
      permanent: 'Kalıcı olarak sil…',
      title: 'Kalıcı olarak silinsin mi?',
      confirm: 'Sil',
      cancel: 'Vazgeç',
      export: 'Dışa aktar…',
      save: 'Kaydet',
      start: 'Başlat',
      page: '12 sayfadan 3. sayfa işleniyor',
    ),
    'العربية': (
      delete: 'احذف المستند التجريبي',
      deleted: 'تم حذف المستند',
      undo: 'تراجع',
      permanent: 'حذف نهائي…',
      title: 'حذف نهائي؟',
      confirm: 'حذف',
      cancel: 'إلغاء',
      export: 'تصدير…',
      save: 'حفظ',
      start: 'ابدأ',
      page: 'معالجة الصفحة 3 من 12',
    ),
  };
  for (final entry in words.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('the interactions work in ${entry.key}, ${brightness.name}', (
        tester,
      ) async {
        final w = entry.value;
        tester.view
          ..physicalSize = const Size(1080, 2436)
          ..devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await _open(tester);
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();

        Future<void> press(String label) async {
          await _scrollTo(tester, find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        // Snackbar: delete, Undo; delete, wait.
        await press(w.delete);
        expect(find.text(w.deleted), findsOneWidget);
        await tester.tap(find.text(w.undo));
        await tester.pumpAndSettle();
        expect(find.text('Last touch: snackbar: undone'), findsOneWidget);
        await press(w.delete);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Last touch: snackbar: timedOut'), findsOneWidget);

        // Dialog: cancel, then confirm.
        await press(w.permanent);
        expect(find.text(w.title), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(DoxoraDialog),
            matching: find.text(w.cancel),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Last touch: dialog: cancelled'), findsOneWidget);
        await press(w.permanent);
        await tester.tap(find.text(w.confirm));
        await tester.pumpAndSettle();
        expect(
          find.text('Last touch: dialog: deleted for good'),
          findsOneWidget,
        );

        // Bottom sheet: the export sheet saves.
        await press(w.export);
        await tester.tap(find.text(w.save));
        await tester.pumpAndSettle();
        expect(find.text('Last touch: sheet: save pdf'), findsOneWidget);

        // Progress: starts, counts, and Cancel stops it. The time is stepped
        // by hand: while it runs, pumpAndSettle would wait for all 12 pages.
        await tester.scrollUntilVisible(
          find.text(w.start),
          600,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 200,
        );
        await tester.pumpAndSettle();
        // Bring the bar into view above the button.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 250));
        await tester.pumpAndSettle();
        await tester.tap(find.text(w.start));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1300));
        expect(find.text(w.page), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(DoxoraProgress),
            matching: find.text(w.cancel),
          ),
        );
        await tester.pump();
        expect(find.text('Last touch: progress: cancelled'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the long sheet scrolls and a row of it answers', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2436)
      ..devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await _open(tester);
    await _scrollTo(tester, find.text('Long list…'));
    await tester.tap(find.text('Long list…'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final sheet = find.byType(Scrollable).last;
    await tester.drag(sheet, const Offset(0, -4000));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('30. ').last);
    await tester.pumpAndSettle();
    expect(find.text('Last touch: sheet: row 30'), findsOneWidget);
  });

  // The empty and error states, the banner, the skeleton and the scan frame of
  // the sheet, pressed through in every language and in both themes.
  const states = {
    'English': (
      empty: 'No documents yet',
      action: 'Scan a document',
      error: 'Could not load your files',
      retry: 'Try again',
      show: 'Show the error banner',
      banner: 'Can\u2019t open the PDF',
      reload: 'Load again',
      loading: 'Loading',
    ),
    'Türkçe': (
      empty: 'Henüz belge yok',
      action: 'Belge tara',
      error: 'Dosyaların yüklenemedi',
      retry: 'Tekrar dene',
      show: 'Hata bandını göster',
      banner: 'PDF açılamıyor',
      reload: 'Yeniden yükle',
      loading: 'Yükleniyor',
    ),
    'العربية': (
      empty: 'لا توجد مستندات بعد',
      action: 'امسح مستنداً',
      error: 'تعذّر تحميل ملفاتك',
      retry: 'حاول مرة أخرى',
      show: 'أظهر شريط الخطأ',
      banner: 'تعذّر فتح ملف PDF',
      reload: 'حمّل من جديد',
      loading: 'جارٍ التحميل',
    ),
  };
  for (final entry in states.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('the states work in ${entry.key}, ${brightness.name}', (
        tester,
      ) async {
        final w = entry.value;
        tester.view
          ..physicalSize = const Size(1080, 2436)
          ..devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await _open(tester);
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();

        // The empty state and the error state: their actions answer.
        await _scrollTo(tester, find.text(w.action));
        await tester.tap(find.text(w.action));
        await tester.pump();
        expect(find.text('Last touch: empty state: action'), findsOneWidget);
        await _scrollTo(tester, find.text(w.error));
        await _scrollTo(tester, find.text(w.retry));
        await tester.tap(find.text(w.retry));
        await tester.pump();
        expect(find.text('Last touch: error state: try again'), findsOneWidget);

        // The banner: it comes in, answers, and goes when it is closed.
        await _scrollTo(tester, find.text(w.show));
        await tester.tap(find.text(w.show));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(w.banner), findsOneWidget);
        final bannerRetry = find.descendant(
          of: find.byType(DoxoraBanner),
          matching: find.text(w.retry),
        );
        await tester.tap(bannerRetry);
        await tester.pump();
        expect(find.text('Last touch: banner: try again'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(DoxoraBanner),
            matching: find.byType(DoxoraIconButton),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Last touch: banner: closed'), findsOneWidget);
        expect(find.text(w.banner), findsNothing);

        // The skeleton starts again, and the whole sheet lays out.
        await _scrollTo(tester, find.text(w.reload));
        await tester.tap(find.text(w.reload));
        await tester.pump();
        // The list of grey rows is just above its button.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
        await tester.pump();
        expect(find.byType(DoxoraSkeletonList), findsOneWidget);
        await tester.pump(const Duration(seconds: 7));
        expect(tester.takeException(), isNull);
      });
    }
  }
}

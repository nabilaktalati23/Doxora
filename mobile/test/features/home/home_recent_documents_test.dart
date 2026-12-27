// The Recent section of Home: the documents that are really in the library,
// newest first, or an empty state with an import button; never a made-up
// document, and the files and records are only read.
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/home/home_screen.dart';
import 'package:document_app/features/home/presentation/home_recent_documents.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/document_test_kit.dart';
import '../../support/fake_pdf_viewer.dart' show settle;

class _Picker implements DocumentPicker {
  int picked = 0;
  int released = 0;
  List<ImportSource> next = const [];

  @override
  Future<List<ImportSource>> pickDocuments() async {
    picked++;
    return next;
  }

  @override
  Future<void> releaseTemporaryFiles() async => released++;
}

Future<TestLibrary> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Future<void> Function(TestLibrary kit)? seed,
  void Function(Document)? onOpen,
  VoidCallback? onSeeAll,
}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = await LocaleController.load(
    await SharedPreferences.getInstance(),
    [locale],
  );
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(360, 780) * 3;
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
      home: Scaffold(
        body: SafeArea(
          child: HomeScreen(
            localeController: controller,
            clock: () => DateTime(2026, 12, 7, 14, 32),
            library: kit.library,
            onOpenDocument: onOpen,
            onSeeAll: onSeeAll,
          ),
        ),
      ),
    ),
  );
  // Real files and the database answer on their own time.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await settle(tester);
  return kit;
}

/// Unmounts the screen and lets the database's stream finish closing, so no
/// timer outlives the test.
Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  const samples = [
    'Atlas Market invoice',
    'Rental agreement',
    'Residence permit',
    'Atlas Market faturası',
    'Kira sözleşmesi',
    'Oturma izni',
  ];

  testWidgets('a new install shows the empty state and no made-up document', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.textContaining('Import PDF, image'), findsOneWidget);
    expect(find.text('Import'), findsOneWidget);
    for (final name in samples) {
      expect(find.text(name), findsNothing, reason: name);
    }
    expect(tester.takeException(), isNull);
    await _finish(tester);
  });

  testWidgets('the empty state in Arabic and Turkish', (tester) async {
    await _pump(tester, locale: const Locale('ar'));
    expect(find.text('لا توجد مستندات بعد'), findsOneWidget);
    expect(find.text('استيراد'), findsOneWidget);
    await _pump(tester, locale: const Locale('tr'));
    expect(find.text('Henüz belge yok'), findsOneWidget);
    expect(find.text('İçe aktar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _finish(tester);
  });

  testWidgets(
    'the real documents are shown, newest first, and open on a press',
    (tester) async {
      final opened = <String>[];
      await _pump(
        tester,
        onOpen: (d) => opened.add(d.title),
        seed: (kit) async {
          await kit.add(
            title: 'Older lease',
            bytes: [1],
            updatedAt: DateTime.utc(2026, 12, 1),
          );
          await Future<void>.delayed(const Duration(milliseconds: 5));
          await kit.add(
            title: 'Newest report',
            bytes: [2],
            updatedAt: DateTime.utc(2026, 12, 2),
          );
        },
      );
      expect(find.text('No documents yet'), findsNothing);
      expect(find.text('Newest report'), findsOneWidget);
      expect(find.text('Older lease'), findsOneWidget);
      // Newest first.
      expect(
        tester.getTopLeft(find.text('Newest report')).dx,
        lessThan(tester.getTopLeft(find.text('Older lease')).dx),
      );
      for (final name in samples) {
        expect(find.text(name), findsNothing, reason: name);
      }
      await tester.ensureVisible(find.text('Older lease'));
      await tester.pump();
      await tester.tap(find.text('Older lease'));
      await tester.pump();
      expect(opened, ['Older lease']);
      expect(tester.takeException(), isNull);
      await _finish(tester);
    },
  );

  testWidgets('See all goes where the shell sends it', (tester) async {
    var seeAll = 0;
    await _pump(tester, onSeeAll: () => seeAll++);
    await tester.ensureVisible(find.text('See all'));
    await tester.tap(find.text('See all'));
    await tester.pump();
    expect(seeAll, 1);
    await _finish(tester);
  });

  testWidgets(
    'a document is only read: the library has the same records after',
    (tester) async {
      final kit = await _pump(
        tester,
        seed: (kit) async => kit.add(title: 'Keep me', bytes: [9]),
      );
      final before = (await tester.runAsync(
        () => kit.storage.documents.list(),
      ))!;
      expect(before.map((d) => d.title), ['Keep me']);
      await tester.pump(const Duration(seconds: 1));
      final after = (await tester.runAsync(
        () => kit.storage.documents.list(),
      ))!;
      expect(after.map((d) => d.id), before.map((d) => d.id));
      expect(find.text('Keep me'), findsOneWidget);
      await _finish(tester);
    },
  );

  testWidgets(
    'the import button of the empty state opens the picker and lets go of its copies',
    (tester) async {
      final picker = _Picker();
      final kit = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(kit.dispose));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: DoxoraTheme.light(const Locale('en')),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeRecentDocuments(
                library: kit.library,
                onOpen: (_) {},
                picker: picker,
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await settle(tester);
      await tester.tap(find.text('Import'));
      await settle(tester);
      expect(picker.picked, 1);
      expect(picker.released, 1);
      expect(find.text('No documents yet'), findsOneWidget);
      await _finish(tester);
    },
  );
}

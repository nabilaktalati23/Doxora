// How a document's facts are written (document_formatting.dart): the size, the
// date, the format and the category, in the three languages.
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:document_app/l10n/app_localizations_ar.dart';
import 'package:document_app/l10n/app_localizations_en.dart';
import 'package:document_app/l10n/app_localizations_tr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Document _document(String path) => Document(
  id: '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b',
  title: 't',
  originalFileName: 'T.DOCX',
  kind: DocumentKind.word,
  mimeType: 'x/y',
  source: DocumentSource.import,
  sizeBytes: 1,
  relativePath: path,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

void main() {
  group('size', () {
    final en = AppLocalizationsEn();

    test('bytes, then KB, MB and GB with 1,024 to a step', () {
      expect(formatFileSize(0, en, 'en'), '0 B');
      expect(formatFileSize(1023, en, 'en'), '1023 B');
      expect(formatFileSize(1024, en, 'en'), '1.0 KB');
      expect(formatFileSize(1536, en, 'en'), '1.5 KB');
      expect(formatFileSize(10 * 1024, en, 'en'), '10 KB');
      expect(formatFileSize(1023 * 1024, en, 'en'), '1023 KB');
      expect(formatFileSize(1024 * 1024, en, 'en'), '1.0 MB');
      expect(formatFileSize((2.4 * 1024 * 1024).round(), en, 'en'), '2.4 MB');
      expect(formatFileSize(123 * 1024 * 1024, en, 'en'), '123 MB');
      expect(formatFileSize(1024 * 1024 * 1024, en, 'en'), '1.0 GB');
      expect(formatFileSize(5 * 1024 * 1024 * 1024, en, 'en'), '5.0 GB');
    });

    test('Turkish has a decimal comma', () {
      expect(formatFileSize(1536, AppLocalizationsTr(), 'tr'), '1,5 KB');
      expect(formatFileSize(300 * 1024, AppLocalizationsTr(), 'tr'), '300 KB');
    });

    test('Arabic keeps the number and the unit in order', () {
      final text = formatFileSize(1536, AppLocalizationsAr(), 'ar');
      expect(text, '‎1.5 KB‎');
    });
  });

  group('format and category', () {
    test('the format is the extension of the stored file, in capitals', () {
      expect(formatLabel(_document('pages/a/original/b.docx')), 'DOCX');
      expect(formatLabel(_document('pages/a/original/b.jpg')), 'JPG');
    });

    test('every category has a name in every language', () {
      for (final l10n in <AppLocalizations>[
        AppLocalizationsEn(),
        AppLocalizationsTr(),
        AppLocalizationsAr(),
      ]) {
        final names = {
          for (final kind in DocumentKind.values) categoryLabel(l10n, kind),
        };
        expect(names, hasLength(DocumentKind.values.length));
        expect(names.every((n) => n.isNotEmpty), isTrue);
      }
    });
  });

  group('date', () {
    Future<String> dateIn(
      WidgetTester tester,
      Locale locale,
      DateTime time,
      DateTime now,
    ) async {
      late String result;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Builder(
            builder: (context) {
              result = formatDocumentDate(context, time, now: now);
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    final now = DateTime(2026, 12, 7, 15);

    testWidgets('today, yesterday, and a date', (tester) async {
      expect(
        await dateIn(tester, const Locale('en'), DateTime(2026, 12, 7, 9), now),
        'Today',
      );
      expect(
        await dateIn(
          tester,
          const Locale('en'),
          DateTime(2026, 12, 6, 23, 59),
          now,
        ),
        'Yesterday',
      );
      expect(
        await dateIn(tester, const Locale('en'), DateTime(2026, 11, 28), now),
        'Nov 28, 2026',
      );
    });

    testWidgets('in Turkish and in Arabic', (tester) async {
      expect(
        await dateIn(tester, const Locale('tr'), DateTime(2026, 12, 7, 9), now),
        'Bugün',
      );
      expect(
        await dateIn(tester, const Locale('tr'), DateTime(2026, 12, 6, 9), now),
        'Dün',
      );
      expect(
        await dateIn(tester, const Locale('ar'), DateTime(2026, 12, 7, 9), now),
        'اليوم',
      );
      expect(
        await dateIn(tester, const Locale('ar'), DateTime(2026, 12, 6, 9), now),
        'أمس',
      );
      final old = await dateIn(
        tester,
        const Locale('ar'),
        DateTime(2026, 1, 3),
        now,
      );
      expect(old, isNot('Jan 3, 2026'));
      expect(old, isNotEmpty);
    });

    testWidgets('a time kept in UTC is told in the local day', (tester) async {
      final local = DateTime(2026, 12, 7, 0, 30);
      expect(
        await dateIn(tester, const Locale('en'), local.toUtc(), now),
        'Today',
      );
    });
  });
}

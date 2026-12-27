// The app shell: three places (Desk, Files, Tools) and the navigation between
// them, in the three languages, light and dark, on a small phone and a wide
// screen, with and without reduced motion.
import 'package:document_app/app/shell/app_shell.dart';
import 'package:document_app/core/design/components/doxora_search_field.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:document_app/core/theme/theme_mode_scope.dart';
import 'package:document_app/features/documents/presentation/files_screen.dart';
import 'package:document_app/features/home/home_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tools_screen.dart';
import 'package:document_app/features/settings/settings_screen.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/document_test_kit.dart';
import '../../support/fake_camera.dart';

import 'package:document_app/features/home/presentation/scan_hero_card.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';

class _Words {
  const _Words(
    this.locale,
    this.desk,
    this.files,
    this.tools,
    this.emptyTitle,
    this.organize,
    this.merge,
    this.notYet,
    this.settings,
  );

  final Locale locale;
  final String desk, files, tools;
  final String emptyTitle;
  final String organize, merge;
  final String notYet;
  final String settings;
}

const _words = [
  _Words(
    Locale('en'),
    'Desk',
    'Files',
    'Tools',
    'No documents yet',
    'Organize',
    'Merge PDFs',
    "This isn't available yet",
    'Settings',
  ),
  _Words(
    Locale('tr'),
    'Masa',
    'Dosyalar',
    'Araçlar',
    'Henüz belge yok',
    'Düzenle',
    "PDF'leri birleştir",
    'Bu özellik henüz kullanılamıyor',
    'Ayarlar',
  ),
  _Words(
    Locale('ar'),
    'المكتب',
    'الملفات',
    'الأدوات',
    'لا توجد مستندات بعد',
    'تنظيم',
    'دمج ملفات PDF',
    'هذه الميزة غير متاحة بعد',
    'الإعدادات',
  ),
];

Future<void> _pump(
  WidgetTester tester,
  Locale locale, {
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
  bool reduceMotion = false,
  bool withLibrary = true,
  FakeCameraSource? camera,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final controller = await LocaleController.load(preferences, [locale]);
  final themeModeController = await ThemeModeController.load(preferences);
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  // An empty library on a real database in memory, as a new install has.
  final kit = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(kit.dispose));
  await tester.pumpWidget(
    ThemeModeScope(
      controller: themeModeController,
      child: MaterialApp(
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
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: AppShell(
          localeController: controller,
          library: withLibrary ? kit.library : null,
          clock: () => DateTime(2026, 12, 7, 14, 32),
          createCamera: camera == null ? null : () => camera,
          createFinder: () async => FakeLiveFinder([nothing]),
        ),
      ),
    ),
  );
  await tester.pump();
  // The sections of Home come in one after the other; the test starts when
  // they have settled.
  await tester.pump(const Duration(seconds: 1));
}

Finder _navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _go(WidgetTester tester, String label) async {
  await tester.tap(_navLabel(label));
  await tester.pumpAndSettle();
}

ScrollableState _homeScroll(WidgetTester tester) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );

void main() {
  for (final w in _words) {
    group('the shell in ${w.locale.languageCode}', () {
      screenTest('opens on Desk with the three places under it', (
        tester,
      ) async {
        await _pump(tester, w.locale);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(FilesScreen), findsNothing, reason: 'not built yet');
        expect(find.byType(ToolsScreen), findsNothing);
        for (final label in [w.desk, w.files, w.tools]) {
          expect(_navLabel(label), findsOneWidget, reason: label);
        }
        expect(tester.takeException(), isNull);
      });

      screenTest('shows Files and Tools, and back to Desk', (tester) async {
        await _pump(tester, w.locale);
        await _go(tester, w.files);
        expect(find.byType(FilesScreen), findsOneWidget);
        expect(find.text(w.emptyTitle), findsOneWidget);
        expect(find.byType(DoxoraSearchField), findsOneWidget);

        await _go(tester, w.tools);
        expect(find.byType(ToolsScreen), findsOneWidget);
        expect(find.text(w.organize), findsOneWidget);
        expect(find.text(w.merge), findsOneWidget);

        await _go(tester, w.desk);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      for (final mode in Brightness.values) {
        screenTest(
          'every place fits 320 x 568 dp at 200% text in ${mode.name}',
          (tester) async {
            await _pump(
              tester,
              w.locale,
              mode: mode,
              textScale: 2,
              size: const Size(320, 568),
            );
            expect(tester.takeException(), isNull, reason: 'Desk');
            await _go(tester, w.files);
            expect(tester.takeException(), isNull, reason: 'Files');
            await _go(tester, w.tools);
            expect(tester.takeException(), isNull, reason: 'Tools');
            await tester.drag(
              find.descendant(
                of: find.byType(ToolsScreen),
                matching: find.byType(ListView),
              ),
              const Offset(0, -3000),
            );
            await tester.pump();
            expect(tester.takeException(), isNull, reason: 'Tools, scrolled');
          },
        );
      }

      screenTest('Settings opens from Desk, Files and Tools', (tester) async {
        await _pump(tester, w.locale);
        for (final place in [null, w.files, w.tools]) {
          if (place != null) await _go(tester, place);
          await tester.tap(find.byTooltip(w.settings));
          await tester.pumpAndSettle();
          expect(find.byType(SettingsScreen), findsOneWidget, reason: '$place');
          // Back returns to the place that was open, navigation and all.
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(find.byType(SettingsScreen), findsNothing);
          expect(_navLabel(w.files), findsOneWidget);
        }
      });
    });
  }

  group('state of the places', () {
    screenTest(
      'the scan card of Desk opens the scanner, and closing it returns to Desk',
      (tester) async {
        final camera = FakeCameraSource();
        await _pump(tester, const Locale('en'), camera: camera);
        await tester.tap(find.byType(ScanHeroCard));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(ScannerScreen), findsOneWidget);
        expect(camera.opens, 1);
        await tester.tap(find.byTooltip('Close the scanner'));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(ScannerScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(camera.closes, greaterThanOrEqualTo(1));
      },
    );

    screenTest('Desk keeps its scroll, Files keeps its search text', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'), size: const Size(360, 480));
      await tester.drag(find.byType(HomeScreen), const Offset(0, -250));
      await tester.pump();
      final before = _homeScroll(tester).position.pixels;
      expect(before, greaterThan(100));

      await _go(tester, 'Files');
      await tester.enterText(find.byType(TextField), 'invoice');
      await tester.pump();
      expect(find.text('Nothing found'), findsOneWidget);

      await _go(tester, 'Tools');
      await _go(tester, 'Files');
      expect(find.text('invoice'), findsOneWidget);
      expect(find.text('Nothing found'), findsOneWidget);

      await _go(tester, 'Desk');
      expect(_homeScroll(tester).position.pixels, before);
    });

    screenTest('a place is built when it is first shown, and kept', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await _go(tester, 'Files');
      await _go(tester, 'Desk');
      // Files is hidden, not gone, and Desk's page is still the same one.
      expect(find.byType(FilesScreen, skipOffstage: false), findsOneWidget);
      expect(find.byType(ToolsScreen, skipOffstage: false), findsNothing);
    });
  });

  group('motion', () {
    screenTest('the new place fades in over the base duration', (tester) async {
      await _pump(tester, const Locale('en'), reduceMotion: false);
      await tester.tap(_navLabel('Files'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final fade = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byKey(const ValueKey(1)),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(fade.opacity.value, 1);
    });

    screenTest('with reduced motion it is there at once', (tester) async {
      await _pump(tester, const Locale('en'), reduceMotion: true);
      await tester.tap(_navLabel('Files'));
      await tester.pump();
      final fade = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byKey(const ValueKey(1)),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
      expect(find.byType(FilesScreen), findsOneWidget);
    });
  });

  group('wide screens', () {
    screenTest('a rail at the start replaces the bar from 600 dp', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'), size: const Size(700, 800));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Tools'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    screenTest('the rail is on the right in Arabic', (tester) async {
      await _pump(tester, const Locale('ar'), size: const Size(700, 800));
      expect(
        tester.getCenter(find.byType(NavigationRail)).dx,
        greaterThan(350),
      );
    });

    screenTest('a phone has the bar and no rail', (tester) async {
      await _pump(tester, const Locale('en'), size: const Size(599, 800));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });
  });

  group('right to left', () {
    screenTest('the places run from the right, Desk first', (tester) async {
      await _pump(tester, const Locale('ar'));
      final desk = tester.getCenter(_navLabel('المكتب')).dx;
      final files = tester.getCenter(_navLabel('الملفات')).dx;
      final tools = tester.getCenter(_navLabel('الأدوات')).dx;
      expect(desk, greaterThan(files));
      expect(files, greaterThan(tools));
    });

    screenTest('in English they run from the left', (tester) async {
      await _pump(tester, const Locale('en'));
      final desk = tester.getCenter(_navLabel('Desk')).dx;
      final tools = tester.getCenter(_navLabel('Tools')).dx;
      expect(desk, lessThan(tools));
    });
  });

  group('the assistant robot', () {
    screenTest('is on Home and opens the Document Assistant', (tester) async {
      await _pump(tester, const Locale('en'));
      expect(find.byType(AssistantRobot), findsOneWidget);
      await tester.tap(find.byType(AssistantRobot));
      await tester.pumpAndSettle();
      // The screen of the assistant, with the robot in the middle of it.
      expect(find.text('Ask about a document'), findsOneWidget);
      expect(find.byType(AssistantRobot), findsOneWidget);
      expect(find.text("This isn't available yet"), findsNothing);
    });

    screenTest('is not hidden in Arabic and Turkish either', (tester) async {
      for (final locale in const [Locale('ar'), Locale('tr')]) {
        await _pump(tester, locale);
        expect(find.byType(AssistantRobot), findsOneWidget);
      }
    });
  });

  group('the message "not available yet"', () {
    screenTest('goes away by itself', (tester) async {
      await _pump(tester, const Locale('en'), withLibrary: false);
      await tester.tap(find.text('Merge'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("This isn't available yet"), findsOneWidget);
      // Four seconds on screen, then the exit.
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("This isn't available yet"), findsNothing);
    });

    screenTest('one at a time: another press replaces it', (tester) async {
      await _pump(tester, const Locale('en'), withLibrary: false);
      await tester.tap(find.text('Merge'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Merge'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text("This isn't available yet"), findsOneWidget);
    });

    screenTest('does not follow the person to another place', (tester) async {
      await _pump(tester, const Locale('en'), withLibrary: false);
      await tester.tap(find.text('Merge'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("This isn't available yet"), findsOneWidget);
      await tester.tap(_navLabel('Tools'));
      await tester.pumpAndSettle();
      expect(find.text("This isn't available yet"), findsNothing);
    });

    screenTest('the Tools tab lists the tools that exist and nothing else', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await _go(tester, 'Tools');
      for (final row in [
        'Merge PDFs',
        'Split PDF',
        'Rotate pages',
        'Reorder pages',
        'Extract or delete pages',
        'Compress PDF',
        'Extract text',
        'Document Assistant',
      ]) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
      for (final row in [
        'Images to PDF',
        'PDF to images',
        'Searchable PDF',
        'These tools arrive in a later update.',
      ]) {
        expect(find.textContaining(row), findsNothing, reason: row);
      }
      expect(find.text("This isn't available yet"), findsNothing);
    });

    for (final entry in {
      'Merge PDFs': 'Choose PDFs',
      'Split PDF': 'Choose a PDF to split',
      'Rotate pages': 'Choose a PDF to rotate',
      'Reorder pages': 'Choose a PDF to reorder',
      'Extract or delete pages': 'Choose a PDF',
      'Compress PDF': 'Choose a PDF to compress',
      'Extract text': 'Choose a document to read',
      'Document Assistant': 'Ask about a document',
    }.entries) {
      screenTest('the row "${entry.key}" of the Tools tab opens its tool', (
        tester,
      ) async {
        await _pump(tester, const Locale('en'));
        await _go(tester, 'Tools');
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(find.text("This isn't available yet"), findsNothing);
        expect(find.text(entry.value), findsWidgets);
      });
    }

    screenTest(
      'the Desk shortcuts open Merge, Split and Compress, All tools goes to Tools',
      (tester) async {
        await _pump(tester, const Locale('en'));
        expect(find.text('Images to PDF'), findsNothing);
        await tester.tap(find.text('Merge'));
        await tester.pumpAndSettle();
        expect(find.text('Choose PDFs'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Split'));
        await tester.pumpAndSettle();
        expect(find.text('Choose a PDF to split'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Compress'));
        await tester.pumpAndSettle();
        expect(find.text('Choose a PDF to compress'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.text('All tools'));
        await tester.pumpAndSettle();
        expect(find.byType(ToolsScreen), findsOneWidget);
      },
    );

    screenTest('Merge PDFs opens the merge with the list of PDFs ready', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await _go(tester, 'Tools');
      await tester.tap(find.text('Merge PDFs'));
      await tester.pumpAndSettle();
      expect(find.text("This isn't available yet"), findsNothing);
      expect(find.text('Choose PDFs'), findsOneWidget);
      expect(
        find.text('There are no other PDFs in your library to add.'),
        findsOneWidget,
      );
    });

    screenTest('Rotate pages opens the list of PDFs to choose from', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await _go(tester, 'Tools');
      await tester.tap(find.text('Rotate pages'));
      await tester.pumpAndSettle();
      expect(find.text("This isn't available yet"), findsNothing);
      expect(find.text('Choose a PDF to rotate'), findsOneWidget);
      expect(
        find.text('There are no other PDFs in your library to add.'),
        findsOneWidget,
      );
    });

    screenTest('Compress PDF opens the list of PDFs to choose from', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await _go(tester, 'Tools');
      await tester.tap(find.text('Compress PDF'));
      await tester.pumpAndSettle();
      expect(find.text("This isn't available yet"), findsNothing);
      expect(find.text('Choose a PDF to compress'), findsOneWidget);
    });

    screenTest('Split PDF opens the split with the list of PDFs ready', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await _go(tester, 'Tools');
      await tester.tap(find.text('Split PDF'));
      await tester.pumpAndSettle();
      expect(find.text("This isn't available yet"), findsNothing);
      expect(find.text('Choose a PDF to split'), findsOneWidget);
      expect(
        find.text('There are no other PDFs in your library to add.'),
        findsOneWidget,
      );
    });
  });
}

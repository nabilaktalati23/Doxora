// The Home screen: what it says in each language, that it fits a small phone at
// double text size in both themes, that it mirrors in Arabic, and that nothing
// on it opens the camera or a screen that does not exist yet.
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:document_app/core/theme/theme_mode_scope.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/features/home/home_screen.dart';
import 'package:document_app/features/home/presentation/home_app_bar.dart';
import 'package:document_app/features/home/presentation/scan_hero_card.dart';
import 'package:document_app/features/settings/settings_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Words {
  const _Words({
    required this.locale,
    required this.afternoon,
    required this.morning,
    required this.evening,
    required this.privacy,
    required this.scanTitle,
    required this.scanSubtitle,
    required this.tools,
    required this.allTools,
    required this.recent,
    required this.seeAll,
    required this.merge,
    required this.split,
    required this.compress,
    required this.imagesToPdf,
    required this.notYet,
  });

  final Locale locale;
  final String morning, afternoon, evening;
  final String privacy;
  final String scanTitle, scanSubtitle;
  final String tools, allTools, recent, seeAll;
  final String merge, split, compress, imagesToPdf;
  final String notYet;
}

const _words = [
  _Words(
    locale: Locale('en'),
    morning: 'Good morning',
    afternoon: 'Good afternoon',
    evening: 'Good evening',
    privacy: 'Your documents stay on this phone',
    scanTitle: 'Scan document',
    scanSubtitle: 'Edges are detected automatically',
    tools: 'PDF tools',
    allTools: 'All tools',
    recent: 'Recent',
    seeAll: 'See all',
    merge: 'Merge',
    split: 'Split',
    compress: 'Compress',
    imagesToPdf: 'Images to PDF',
    notYet: "This isn't available yet",
  ),
  _Words(
    locale: Locale('tr'),
    morning: 'Günaydın',
    afternoon: 'İyi günler',
    evening: 'İyi akşamlar',
    privacy: 'Belgeleriniz bu telefonda kalır',
    scanTitle: 'Belge tara',
    scanSubtitle: 'Kenarlar otomatik algılanır',
    tools: 'PDF araçları',
    allTools: 'Tüm araçlar',
    recent: 'Son belgeler',
    seeAll: 'Tümünü gör',
    merge: 'Birleştir',
    split: 'Böl',
    compress: 'Sıkıştır',
    imagesToPdf: "Görselden PDF'e",
    notYet: 'Bu özellik henüz kullanılamıyor',
  ),
  _Words(
    locale: Locale('ar'),
    morning: 'صباح الخير',
    afternoon: 'مساء الخير',
    evening: 'مساء الخير',
    privacy: 'مستنداتك تبقى على هذا الهاتف',
    scanTitle: 'مسح مستند',
    scanSubtitle: 'تُكتشف الحواف تلقائياً',
    tools: 'أدوات PDF',
    allTools: 'كل الأدوات',
    recent: 'الأخيرة',
    seeAll: 'عرض الكل',
    merge: 'دمج',
    split: 'تقسيم',
    compress: 'ضغط',
    imagesToPdf: 'صور إلى PDF',
    notYet: 'هذه الميزة غير متاحة بعد',
  ),
];

Future<void> _pump(
  WidgetTester tester,
  Locale locale, {
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
  int hour = 14,
  VoidCallback? onScan,
  VoidCallback? onMerge,
  VoidCallback? onSplit,
  VoidCallback? onCompress,
  VoidCallback? onAllTools,
  VoidCallback? onAssistant,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final controller = await LocaleController.load(preferences, [locale]);
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final themeModeController = await ThemeModeController.load(preferences);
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
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SafeArea(
            child: HomeScreen(
              localeController: controller,
              clock: () => DateTime(2026, 12, 7, hour, 32),
              onScan: onScan,
              onMerge: onMerge,
              onSplit: onSplit,
              onCompress: onCompress,
              onAllTools: onAllTools,
              onAssistant: onAssistant,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  // The sections come in one after the other; the test starts when they have
  // settled.
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  for (final w in _words) {
    group('Home in ${w.locale.languageCode}', () {
      testWidgets('says everything the preview says', (tester) async {
        await _pump(tester, w.locale);
        for (final text in [
          w.afternoon,
          w.privacy,
          w.scanTitle,
          w.scanSubtitle,
          w.tools,
          w.allTools,
          w.recent,
          w.seeAll,
          w.merge,
          w.split,
          w.compress,
          'Doxora',
        ]) {
          expect(find.text(text), findsWidgets, reason: text);
        }
        expect(tester.takeException(), isNull);
      });

      for (final mode in Brightness.values) {
        testWidgets('fits 320 x 568 dp at 200% text in ${mode.name}', (
          tester,
        ) async {
          await _pump(
            tester,
            w.locale,
            mode: mode,
            textScale: 2,
            size: const Size(320, 568),
          );
          expect(tester.takeException(), isNull);
          // Everything can still be reached by scrolling.
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        testWidgets('draws at 360 x 780 dp in ${mode.name}', (tester) async {
          await _pump(tester, w.locale, mode: mode);
          expect(tester.takeException(), isNull);
          final theme = Theme.of(tester.element(find.byType(HomeScreen)));
          expect(theme.brightness, mode);
          final colors = mode == Brightness.dark
              ? DoxoraColors.dark
              : DoxoraColors.light;
          expect(theme.scaffoldBackgroundColor, colors.bgCanvas);
          // The scan card is the petrol panel, the same in both themes.
          final card = tester.widget<Material>(
            find
                .descendant(
                  of: find.byType(ScanHeroCard),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(card.color, colors.brandHero);
        });
      }

      testWidgets('greets by the hour', (tester) async {
        await _pump(tester, w.locale, hour: 8);
        expect(find.text(w.morning), findsOneWidget);
        await _pump(tester, w.locale, hour: 20);
        expect(find.text(w.evening), findsOneWidget);
        await _pump(tester, w.locale, hour: 2);
        expect(find.text(w.evening), findsOneWidget);
        await _pump(tester, w.locale, hour: 12);
        expect(find.text(w.afternoon), findsOneWidget);
      });

      testWidgets('the scan card opens the scanner through the shell', (
        tester,
      ) async {
        var opened = 0;
        await _pump(tester, w.locale, onScan: () => opened++);
        await tester.tap(find.byType(ScanHeroCard));
        await tester.pump();
        expect(opened, 1);
        // Home itself pushes nothing and says nothing: the shell opens the scanner.
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text(w.notYet), findsNothing);
      });

      testWidgets('without a scanner to open, the card says so', (
        tester,
      ) async {
        await _pump(tester, w.locale);
        await tester.tap(find.byType(ScanHeroCard));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(w.notYet), findsOneWidget);
        expect(find.byType(SettingsScreen), findsNothing);
      });
    });
  }

  testWidgets('the Images to PDF shortcut is not there (no such tool)', (
    tester,
  ) async {
    for (final w in _words) {
      await _pump(tester, w.locale);
      expect(
        find.text(w.imagesToPdf),
        findsNothing,
        reason: w.locale.toString(),
      );
      for (final text in [w.merge, w.split, w.compress]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    }
  });

  testWidgets(
    'Merge, Split, Compress and All tools open what the shell gives',
    (tester) async {
      final w = _words.first;
      final opened = <String>[];
      await _pump(
        tester,
        w.locale,
        onMerge: () => opened.add('merge'),
        onSplit: () => opened.add('split'),
        onCompress: () => opened.add('compress'),
        onAllTools: () => opened.add('all'),
      );
      for (final label in [w.merge, w.split, w.compress, w.allTools]) {
        await tester.ensureVisible(find.text(label));
        await tester.pump();
        await tester.tap(find.text(label));
        await tester.pump();
      }
      expect(opened, ['merge', 'split', 'compress', 'all']);
      expect(
        find.text(w.notYet),
        findsNothing,
        reason: 'nothing says unavailable',
      );
    },
  );

  testWidgets(
    'without the shell, a shortcut and the links say not available yet',
    (tester) async {
      final w = _words.first;
      await _pump(tester, w.locale);
      for (final label in [
        w.merge,
        w.split,
        w.compress,
        w.allTools,
        w.seeAll,
      ]) {
        // The message of the last tap would cover the next target.
        ScaffoldMessenger.of(tester.element(find.byType(HomeScreen)))
            .removeCurrentSnackBar();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.ensureVisible(find.text(label));
        await tester.pump();
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(w.notYet), findsOneWidget, reason: label);
        expect(find.byType(HomeScreen), findsOneWidget, reason: label);
      }
    },
  );

  testWidgets('the settings button opens Settings', (tester) async {
    await _pump(tester, const Locale('en'));
    await tester.tap(find.byType(DoxoraIconButton));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('the settings button has a name for a screen reader', (
    tester,
  ) async {
    await _pump(tester, const Locale('tr'));
    expect(find.byTooltip('Ayarlar'), findsOneWidget);
  });

  group('right to left', () {
    testWidgets(
      'the mark and the name are at the right, the gear at the left',
      (tester) async {
        await _pump(tester, const Locale('ar'));
        final mark = tester.getCenter(find.byType(HomeBrandMark));
        final gear = tester.getCenter(find.byType(DoxoraIconButton));
        expect(mark.dx, greaterThan(180));
        expect(gear.dx, lessThan(180));
      },
    );

    testWidgets('in English the order is the other way round', (tester) async {
      await _pump(tester, const Locale('en'));
      final mark = tester.getCenter(find.byType(HomeBrandMark));
      final gear = tester.getCenter(find.byType(DoxoraIconButton));
      expect(mark.dx, lessThan(180));
      expect(gear.dx, greaterThan(180));
    });

    testWidgets('the tools run from the right and the text is right-aligned', (
      tester,
    ) async {
      await _pump(tester, const Locale('ar'));
      final merge = tester.getCenter(find.text('دمج'));
      final compress = tester.getCenter(find.text(_words.last.compress));
      expect(merge.dx, greaterThan(compress.dx));
      expect(
        tester.getTopRight(find.text('مساء الخير')).dx,
        greaterThan(300),
        reason: 'the greeting starts at the right edge',
      );
    });

    testWidgets('the brand name is still written left to right', (
      tester,
    ) async {
      await _pump(tester, const Locale('ar'));
      expect(
        Directionality.of(tester.element(find.text('Doxora'))),
        TextDirection.ltr,
      );
    });
  });

  group('the assistant robot on Home', () {
    const titles = {
      'en': ('Document Assistant', 'Summarize a document and ask it questions'),
      'tr': ('Belge Asistanı', 'Bir belgeyi özetleyin ve ona sorular sorun'),
      'ar': ('مساعد المستندات', 'لخّص مستنداً واسأله ما تريد'),
    };
    for (final entry in titles.entries) {
      testWidgets('is on the page in ${entry.key}, under the scan card', (
        tester,
      ) async {
        await _pump(tester, Locale(entry.key));
        expect(find.byType(AssistantRobot), findsOneWidget);
        expect(find.text(entry.value.$1), findsOneWidget);
        expect(find.text(entry.value.$2), findsOneWidget);
        // Visible without scrolling on a normal phone, and below the scan card.
        final robot = tester.getRect(find.byType(AssistantRobot));
        final screen = tester.getSize(find.byType(HomeScreen));
        expect(robot.bottom, lessThan(screen.height));
        expect(
          robot.top,
          greaterThan(tester.getRect(find.byType(ScanHeroCard)).bottom),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a press on the card or on the robot opens the assistant', (
      tester,
    ) async {
      var opened = 0;
      await _pump(tester, const Locale('en'), onAssistant: () => opened++);
      await tester.tap(find.byType(AssistantRobot));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened, 1);
      await tester.tap(find.text('Document Assistant'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened, 2);
    });

    testWidgets('without the shell it says so, like the other controls', (
      tester,
    ) async {
      await _pump(tester, const Locale('en'));
      await tester.tap(find.byType(AssistantRobot));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text("This isn't available yet"), findsOneWidget);
    });

    testWidgets(
      'it is a button for a screen reader with the title and the line',
      (tester) async {
        await _pump(tester, const Locale('en'));
        final semantics = tester.getSemantics(
          find.bySemanticsLabel(
            'Document Assistant. Summarize a document and ask it questions',
          ),
        );
        expect(semantics.flagsCollection.isButton, isTrue);
      },
    );
  });
}

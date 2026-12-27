// The scanner screen (features/scanner/presentation/scanner_screen.dart): what it
// says in each language and theme, that it mirrors in Arabic but never mirrors the
// camera, each way the camera can refuse, the shutter and the light, the
// upright lock, and letting go of the camera in the background.
import 'dart:async';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/presentation/scan_frame_overlay.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import '../support/fake_scan_session.dart';

class _Words {
  const _Words(
    this.locale, {
    required this.close,
    required this.flashOff,
    required this.flashAuto,
    required this.flashTorch,
    required this.shutter,
    required this.searching,
    required this.found,
    required this.starting,
    required this.deniedTitle,
    required this.allow,
    required this.blockedTitle,
    required this.tryAgain,
    required this.noCameraTitle,
    required this.failedTitle,
    required this.one,
    required this.two,
    required this.captureFailed,
  });

  final Locale locale;
  final String close, flashOff, flashAuto, flashTorch, shutter;
  final String searching, found, starting;
  final String deniedTitle, allow, blockedTitle, tryAgain;
  final String noCameraTitle, failedTitle;
  final String one, two, captureFailed;
}

const _words = [
  _Words(
    Locale('en'),
    close: 'Close the scanner',
    flashOff: 'Flash: off',
    flashAuto: 'Flash: automatic',
    flashTorch: 'Light: on',
    shutter: 'Take a picture of the page',
    searching: 'Point at a page',
    found: 'Page found',
    starting: 'Opening the camera',
    deniedTitle: 'Camera access is off',
    allow: 'Allow the camera',
    blockedTitle: 'Camera access is blocked',
    tryAgain: 'Try again',
    noCameraTitle: 'No camera available',
    failedTitle: 'The camera could not start',
    one: '1 picture taken',
    two: '2 pictures taken',
    captureFailed: 'The picture could not be taken. Try again.',
  ),
  _Words(
    Locale('tr'),
    close: 'Tarayıcıyı kapat',
    flashOff: 'Flaş: kapalı',
    flashAuto: 'Flaş: otomatik',
    flashTorch: 'Işık: açık',
    shutter: 'Sayfanın fotoğrafını çek',
    searching: 'Bir sayfaya doğrultun',
    found: 'Sayfa bulundu',
    starting: 'Kamera açılıyor',
    deniedTitle: 'Kamera erişimi kapalı',
    allow: 'Kameraya izin ver',
    blockedTitle: 'Kamera erişimi engellendi',
    tryAgain: 'Tekrar dene',
    noCameraTitle: 'Kullanılabilir kamera yok',
    failedTitle: 'Kamera başlatılamadı',
    one: '1 fotoğraf çekildi',
    two: '2 fotoğraf çekildi',
    captureFailed: 'Fotoğraf çekilemedi. Tekrar deneyin.',
  ),
  _Words(
    Locale('ar'),
    close: 'إغلاق الماسح',
    flashOff: 'الفلاش: متوقف',
    flashAuto: 'الفلاش: تلقائي',
    flashTorch: 'الضوء: مفعّل',
    shutter: 'التقاط صورة للصفحة',
    searching: 'وجّه الكاميرا نحو صفحة',
    found: 'تم العثور على الصفحة',
    starting: 'جارٍ فتح الكاميرا',
    deniedTitle: 'الوصول إلى الكاميرا متوقف',
    allow: 'السماح بالكاميرا',
    blockedTitle: 'الوصول إلى الكاميرا محظور',
    tryAgain: 'حاول مرة أخرى',
    noCameraTitle: 'لا توجد كاميرا متاحة',
    failedTitle: 'تعذّر تشغيل الكاميرا',
    one: 'تم التقاط صورة واحدة',
    two: 'تم التقاط صورتين',
    captureFailed: 'تعذّر التقاط الصورة. حاول مرة أخرى.',
  ),
];

final _page = Quad((0.1, 0.1), (0.9, 0.12), (0.88, 0.9), (0.12, 0.88));

Future<void> _pump(
  WidgetTester tester,
  Locale locale, {
  required FakeCameraSource camera,
  FakeLiveFinder? finder,
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final f = finder ?? FakeLiveFinder([nothing]);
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
      home: ScannerScreen(
        createCamera: () => camera,
        createSession: (_) => FakeScanSession(),
        createFinder: () async => f,
      ),
    ),
  );
  // Let the camera open and the first frames go through.
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// Removes the screen, so its loop ends, and lets the last timer run out.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  for (final w in _words) {
    group(w.locale.languageCode, () {
      for (final mode in Brightness.values) {
        testWidgets('a live camera in ${mode.name} mode', (tester) async {
          final camera = FakeCameraSource();
          await _pump(tester, w.locale, camera: camera, mode: mode);
          expect(find.byKey(const Key('fake-preview')), findsOneWidget);
          expect(find.text(w.searching), findsOneWidget);
          expect(find.byTooltip(w.close), findsOneWidget);
          expect(find.byTooltip(w.flashOff), findsOneWidget);
          expect(find.bySemanticsLabel(w.shutter), findsOneWidget);
          // The camera chrome is dark whatever the theme.
          final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          final colors = mode == Brightness.dark
              ? DoxoraColors.dark
              : DoxoraColors.light;
          expect(scaffold.backgroundColor, colors.scannerChrome);
          expect(tester.takeException(), isNull);
          await _leave(tester);
        });
      }

      testWidgets('says that the camera is opening, and why it is wanted', (
        tester,
      ) async {
        final camera = FakeCameraSource()..openGate = Completer<void>();
        await _pump(tester, w.locale, camera: camera);
        expect(find.text(w.starting), findsOneWidget);
        expect(find.byKey(const Key('fake-preview')), findsNothing);
        camera.openGate!.complete();
        await tester.pump(const Duration(milliseconds: 60));
        // The note gives way to the picture with a short cross-fade.
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(w.starting), findsNothing);
        await _leave(tester);
      });

      testWidgets('the hint says when a page is found', (tester) async {
        final camera = FakeCameraSource()
          ..frames.addAll([for (var i = 0; i < 8; i++) emptyFrame()]);
        await _pump(
          tester,
          w.locale,
          camera: camera,
          finder: FakeLiveFinder([seen(_page)]),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(find.text(w.found), findsOneWidget);
        expect(find.text(w.searching), findsNothing);
        expect(find.byType(ScanFrameOverlay), findsOneWidget);
        await _leave(tester);
      });

      testWidgets('the shutter counts the pictures', (tester) async {
        final camera = FakeCameraSource();
        await _pump(tester, w.locale, camera: camera);
        await tester.tap(find.bySemanticsLabel(w.shutter));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.bySemanticsLabel(w.one), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(w.shutter));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.bySemanticsLabel(w.two), findsOneWidget);
        expect(camera.shutters, 2);
        await _leave(tester);
      });

      testWidgets(
        'the picture is clear at rest, flashes when taken, and clears again',
        (tester) async {
          final camera = FakeCameraSource();
          await _pump(tester, w.locale, camera: camera);
          // The veil of the flash: the fade that sits over the picture.
          double veil() {
            final fades = find.descendant(
              of: find.ancestor(
                of: find.byKey(const Key('fake-preview')),
                matching: find.byType(AspectRatio),
              ),
              matching: find.byType(FadeTransition),
            );
            return tester
                .widgetList<FadeTransition>(fades)
                .map((f) => f.opacity.value)
                .reduce((a, b) => a > b ? a : b);
          }

          await tester.pump(const Duration(seconds: 1));
          expect(veil(), 0, reason: 'nothing covers the camera at rest');
          await tester.tap(find.bySemanticsLabel(w.shutter));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          expect(veil(), greaterThan(0.2), reason: 'the flash');
          await tester.pump(const Duration(seconds: 1));
          expect(veil(), 0, reason: 'gone again');
          await _leave(tester);
        },
      );

      testWidgets('a failed picture is said, not hidden', (tester) async {
        final camera = FakeCameraSource()..captureFails = true;
        await _pump(tester, w.locale, camera: camera);
        await tester.tap(find.bySemanticsLabel(w.shutter));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(w.captureFailed), findsOneWidget);
        await _leave(tester);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('the light button goes round its three settings', (
        tester,
      ) async {
        final camera = FakeCameraSource();
        await _pump(tester, w.locale, camera: camera);
        await tester.tap(find.byTooltip(w.flashOff));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.byTooltip(w.flashAuto), findsOneWidget);
        await tester.tap(find.byTooltip(w.flashAuto));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.byTooltip(w.flashTorch), findsOneWidget);
        await tester.tap(find.byTooltip(w.flashTorch));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.byTooltip(w.flashOff), findsOneWidget);
        expect(camera.flashes, [
          FlashSetting.auto,
          FlashSetting.torch,
          FlashSetting.off,
        ]);
        await _leave(tester);
      });

      testWidgets('close goes back', (tester) async {
        final camera = FakeCameraSource();
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(360, 780) * 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            locale: w.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: DoxoraTheme.light(w.locale),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => openScanner(
                    context,
                    createCamera: () => camera,
                    createFinder: () async => FakeLiveFinder([nothing]),
                    createSession: (_) => FakeScanSession(),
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
        expect(find.byType(ScannerScreen), findsOneWidget);
        await tester.tap(find.byTooltip(w.close));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(ScannerScreen), findsNothing);
        expect(camera.closes, greaterThanOrEqualTo(1));
        await _leave(tester);
      });

      final refusals =
          <CameraUnavailableReason, ({String title, String? action})>{
            CameraUnavailableReason.permissionDenied: (
              title: w.deniedTitle,
              action: w.allow,
            ),
            CameraUnavailableReason.permissionBlocked: (
              title: w.blockedTitle,
              action: w.tryAgain,
            ),
            CameraUnavailableReason.noCamera: (
              title: w.noCameraTitle,
              action: null,
            ),
            CameraUnavailableReason.failed: (
              title: w.failedTitle,
              action: w.tryAgain,
            ),
          };
      for (final entry in refusals.entries) {
        testWidgets('${entry.key.name}: says what is wrong and what to do', (
          tester,
        ) async {
          final camera = FakeCameraSource(
            openError: CameraUnavailableException(entry.key),
          );
          await _pump(tester, w.locale, camera: camera);
          expect(find.text(entry.value.title), findsOneWidget);
          expect(find.byKey(const Key('fake-preview')), findsNothing);
          expect(find.byTooltip(w.close), findsOneWidget);
          final action = entry.value.action;
          if (action == null) {
            expect(find.byType(FilledButton), findsNothing);
          } else {
            expect(find.text(action), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          await _leave(tester);
        });
      }

      testWidgets('allowing the camera after a refusal opens it', (
        tester,
      ) async {
        final camera = FakeCameraSource(
          openError: const CameraUnavailableException(
            CameraUnavailableReason.permissionDenied,
          ),
        );
        await _pump(tester, w.locale, camera: camera);
        camera.openError = null;
        await tester.tap(find.text(w.allow));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(find.byKey(const Key('fake-preview')), findsOneWidget);
        expect(camera.opens, 2);
        await _leave(tester);
      });
    });
  }

  testWidgets('in Arabic the buttons mirror and the camera does not', (
    tester,
  ) async {
    final camera = FakeCameraSource();
    final en = _words.first, ar = _words.last;
    await _pump(tester, en.locale, camera: camera);
    final enClose = tester.getCenter(find.byTooltip(en.close));
    final enPreview = tester.getRect(find.byKey(const Key('fake-preview')));
    expect(enClose.dx, lessThan(180)); // at the start (left)
    await _leave(tester);

    final camera2 = FakeCameraSource();
    await _pump(tester, ar.locale, camera: camera2);
    final arClose = tester.getCenter(find.byTooltip(ar.close));
    final arPreview = tester.getRect(find.byKey(const Key('fake-preview')));
    expect(arClose.dx, greaterThan(180)); // at the start (right)
    // The picture is where it was: the camera image never mirrors.
    expect(arPreview, enPreview);
    await _leave(tester);
  });

  testWidgets('fits a small phone at double text size', (tester) async {
    final camera = FakeCameraSource();
    for (final w in _words) {
      await _pump(
        tester,
        w.locale,
        camera: camera,
        textScale: 2,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull, reason: w.locale.languageCode);
      await _leave(tester);
    }
  });

  testWidgets(
    'fits a small phone at double text size when the camera is refused',
    (tester) async {
      for (final w in _words) {
        final camera = FakeCameraSource(
          openError: const CameraUnavailableException(
            CameraUnavailableReason.permissionBlocked,
          ),
        );
        await _pump(
          tester,
          w.locale,
          camera: camera,
          textScale: 2,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull, reason: w.locale.languageCode);
        await _leave(tester);
      }
    },
  );

  group('the phone', () {
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets(
      'is held upright while the scanner is open, and set free after',
      (tester) async {
        final camera = FakeCameraSource();
        await _pump(tester, const Locale('en'), camera: camera);
        final lock = calls.lastWhere(
          (c) => c.method == 'SystemChrome.setPreferredOrientations',
        );
        expect(lock.arguments, ['DeviceOrientation.portraitUp']);
        await _leave(tester);
        final free = calls.lastWhere(
          (c) => c.method == 'SystemChrome.setPreferredOrientations',
        );
        expect(free.arguments, isEmpty);
      },
    );

    testWidgets(
      'the camera is let go in the background and taken again in front',
      (tester) async {
        final camera = FakeCameraSource();
        await _pump(tester, const Locale('en'), camera: camera);
        expect(camera.opens, 1);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(milliseconds: 60));
        expect(camera.closes, greaterThanOrEqualTo(1));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(camera.opens, 2);
        // The cross-fade between the note and the picture has finished.
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byKey(const Key('fake-preview')), findsOneWidget);
        await _leave(tester);
      },
    );
  });
}

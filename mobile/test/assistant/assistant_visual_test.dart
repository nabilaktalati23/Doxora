// The look of the assistant: the states that must not look alike (a lost
// connection, a broken server, a missing code and an unusable document), the
// steps and the bar of the work, the copy and share of an answer, the example
// questions of the empty chat, the typing dots, and reduced motion.
import 'dart:async';

import 'package:document_app/core/design/components/doxora_success_mark.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/motion/doxora_routes.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/assistant/data/assistant_server_store.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_chat_screen.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_motion.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/features/assistant/presentation/assistant_screen.dart';
import 'package:document_app/features/assistant/presentation/assistant_widgets.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_pdf_viewer.dart' show settle;

class _Store implements AssistantServerStore {
  @override
  Future<String> read() async => 'https://doxora-assistant.onrender.com';
  @override
  Future<void> write(String address) async {}
  @override
  Future<String> readCode() async => 'code';
  @override
  Future<void> writeCode(String value) async {}
}

class _Api implements AssistantApi {
  AssistantProblem? failSummary;
  AssistantProblem? failAsk;
  Completer<String>? askGate;

  @override
  Future<AssistantServerStatus> status() async =>
      const AssistantServerStatus(configured: true);

  @override
  Future<String> summarize({
    required String text,
    required String language,
    String? title,
  }) async {
    final fail = failSummary;
    if (fail != null) throw AssistantException(fail);
    return 'The lease is for one year.\n\n- Rent: 15,000';
  }

  @override
  Future<String> ask({
    required String text,
    required String question,
    required List<AssistantMessage> history,
    required String language,
    String? title,
  }) async {
    final fail = failAsk;
    if (fail != null) {
      failAsk = null;
      throw AssistantException(fail);
    }
    return askGate?.future ?? Future.value('The rent is 15,000 (p. 1).');
  }
}

class _Texts implements DocumentTextProvider {
  @override
  Future<DocumentText> load(
    Document document, {
    required Set<OcrLanguage> languages,
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async => const DocumentText(
    text: '[Page 1]\nRent: 15,000.',
    pages: 1,
    truncated: false,
    fromOcr: false,
  );
}

final _document = Document(
  id: '3f2b8d4e-1c5a-4b6d-8e7f-9a0b1c2d3e4f',
  title: 'Lease',
  originalFileName: 'lease.pdf',
  kind: DocumentKind.pdf,
  mimeType: 'application/pdf',
  source: DocumentSource.import,
  sizeBytes: 10,
  relativePath: 'pages/3f2b8d4e/lease.pdf',
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
);

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  bool dark = false,
  bool reduceMotion = false,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  theme: dark ? DoxoraTheme.dark(locale) : DoxoraTheme.light(locale),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: child!,
  ),
  home: home,
);

AssistantController _controller(_Api api, {String language = 'en'}) {
  final c = AssistantController(
    api: api,
    texts: _Texts(),
    interfaceLanguage: language,
    languages: {OcrLanguage.english},
  );
  addTearDown(c.dispose);
  return c;
}

void _small(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(360, 780) * 3;
  addTearDown(tester.view.reset);
}

/// The assistant screen, with a document already chosen and agreed to.
Future<AssistantController> _failedWith(
  WidgetTester tester,
  AssistantProblem problem, {
  bool dark = false,
  Locale locale = const Locale('en'),
}) async {
  _small(tester);
  final api = _Api()..failSummary = problem;
  final c = _controller(api, language: locale.languageCode);
  await tester.pumpWidget(
    _app(
      AssistantScreen(
        controller: c,
        pickDocument: (_) async => _document,
        serverStore: _Store(),
      ),
      dark: dark,
      locale: locale,
    ),
  );
  await settle(tester);
  c.selectDocument(_document);
  c.grantConsent();
  await c.begin();
  await settle(tester);
  return c;
}

/// The chat, with the summary already written.
Future<(_Api, AssistantController)> _chat(
  WidgetTester tester, {
  Future<void> Function(String)? copy,
  Future<void> Function(String)? share,
  bool dark = false,
  bool reduceMotion = false,
  Locale locale = const Locale('en'),
}) async {
  _small(tester);
  final api = _Api();
  final c = _controller(api, language: locale.languageCode);
  c.selectDocument(_document);
  c.grantConsent();
  await c.begin();
  await tester.pumpWidget(
    _app(
      AssistantChatScreen(
        controller: c,
        copyText: copy ?? (_) async {},
        shareText: share ?? (_) async {},
      ),
      dark: dark,
      reduceMotion: reduceMotion,
      locale: locale,
    ),
  );
  await settle(tester);
  return (api, c);
}

void main() {
  group('the kinds of trouble do not look alike', () {
    test(
      'every problem has a kind, and the four kinds differ in tone and icon',
      () {
        for (final p in AssistantProblem.values) {
          expect(assistantProblemKind(p), isA<AssistantProblemKind>());
        }
        expect(
          assistantProblemKind(AssistantProblem.noConnection),
          AssistantProblemKind.network,
        );
        expect(
          assistantProblemKind(AssistantProblem.timeout),
          AssistantProblemKind.network,
        );
        expect(
          assistantProblemKind(AssistantProblem.server),
          AssistantProblemKind.service,
        );
        expect(
          assistantProblemKind(AssistantProblem.busy),
          AssistantProblemKind.service,
        );
        expect(
          assistantProblemKind(AssistantProblem.unauthorized),
          AssistantProblemKind.access,
        );
        expect(
          assistantProblemKind(AssistantProblem.noText),
          AssistantProblemKind.document,
        );
        final icons = AssistantProblemKind.values
            .map((k) => k.icon.name)
            .toSet();
        expect(icons.length, AssistantProblemKind.values.length);
        expect(
          AssistantProblemKind.network.tone ==
              AssistantProblemKind.service.tone,
          isFalse,
        );
        expect(
          AssistantProblemKind.access.tone == AssistantProblemKind.service.tone,
          isFalse,
        );
      },
    );

    final cases = <AssistantProblem, (String, String)>{
      AssistantProblem.noConnection: ('Connection lost', 'Try again'),
      AssistantProblem.server: ('Server problem', 'Try again'),
      AssistantProblem.unauthorized: ('Access needed', 'Try again'),
      AssistantProblem.noText: (
        "This document can't be used",
        'Change document',
      ),
    };
    for (final e in cases.entries) {
      testWidgets('${e.key.name}: heading "${e.value.$1}" and its action', (
        tester,
      ) async {
        await _failedWith(tester, e.key);
        expect(find.text(e.value.$1), findsOneWidget);
        expect(find.text(e.value.$2), findsOneWidget);
        // The other kinds' headings are not there.
        for (final other in cases.entries.where((o) => o.key != e.key)) {
          expect(find.text(other.value.$1), findsNothing);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'a lost connection says which server was tried; a document does not',
      (tester) async {
        await _failedWith(tester, AssistantProblem.noConnection);
        expect(
          find.text('Server: doxora-assistant.onrender.com'),
          findsOneWidget,
        );
        await _failedWith(tester, AssistantProblem.noText);
        expect(
          find.text('Server: doxora-assistant.onrender.com'),
          findsNothing,
        );
      },
    );

    for (final dark in [false, true]) {
      for (final locale in const [Locale('en'), Locale('ar'), Locale('tr')]) {
        testWidgets(
          'every kind draws in ${dark ? 'dark' : 'light'} ${locale.languageCode} without an exception',
          (tester) async {
            for (final p in [
              AssistantProblem.noConnection,
              AssistantProblem.server,
              AssistantProblem.unauthorized,
              AssistantProblem.passwordProtected,
            ]) {
              await _failedWith(tester, p, dark: dark, locale: locale);
              expect(tester.takeException(), isNull, reason: p.name);
            }
          },
        );
      }
    }
  });

  group('the work in progress', () {
    testWidgets('the steps tick off and say where the work is', (tester) async {
      Future<void> pump(int current, {bool allDone = false}) =>
          tester.pumpWidget(
            _app(
              Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AssistantStepper(
                    labels: const ['Read', 'Analyze', 'Ready'],
                    current: current,
                    allDone: allDone,
                  ),
                ),
              ),
            ),
          );
      await pump(1);
      await tester.pump(const Duration(seconds: 1));
      final semantics = tester.getSemantics(find.byType(AssistantStepper));
      expect(semantics.label, 'Analyze');
      expect(semantics.value, '2/3');
      expect(find.text('Read'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      await pump(0, allDone: true);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSemantics(find.byType(AssistantStepper)).value, '3/3');
    });

    testWidgets(
      'the bar reads its share aloud, and without a share it has none',
      (tester) async {
        await tester.pumpWidget(
          _app(
            const Scaffold(
              body: Column(
                children: [
                  AssistantProgressBar(
                    label: 'Reading page 2 of 4',
                    value: 0.5,
                  ),
                  AssistantProgressBar(label: 'Writing the summary'),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final bars = find.byType(AssistantProgressBar);
        expect(tester.getSemantics(bars.first).value, '50%');
        expect(tester.getSemantics(bars.last).value, isEmpty);
      },
    );

    testWidgets('the document is shown with its type while the work is done', (
      tester,
    ) async {
      _small(tester);
      final api = _Api();
      final c = _controller(api);
      await tester.pumpWidget(
        _app(
          AssistantScreen(
            controller: c,
            pickDocument: (_) async => _document,
            serverStore: _Store(),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Choose a document'));
      await settle(tester);
      await tester.tap(find.text('Send'));
      await settle(tester);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('Lease'), findsOneWidget);
      expect(find.byType(DoxoraSuccessMark), findsOneWidget);
    });
  });

  group('the chat', () {
    testWidgets(
      'before the first question there are ideas, and one fills the box without sending',
      (tester) async {
        final (api, c) = await _chat(tester);
        expect(find.text('Ask anything about this document'), findsOneWidget);
        await tester.tap(find.text('What are the key points?'));
        await settle(tester);
        final box = tester.widget<TextField>(
          find.byKey(const ValueKey<String>('assistantComposer')),
        );
        expect(box.controller!.text, 'What are the key points?');
        // Nothing was sent: no question, no answer.
        expect(c.messages, isEmpty);
        expect(api.askGate, isNull);
        // After a question the ideas make way for the conversation.
        await tester.tap(find.byTooltip('Send'));
        await settle(tester);
        expect(find.text('Ask anything about this document'), findsNothing);
        expect(find.text('The rent is 15,000 (p. 1).'), findsOneWidget);
      },
    );

    testWidgets('the summary and each answer can be copied and shared', (
      tester,
    ) async {
      final copied = <String>[];
      final shared = <String>[];
      final (_, c) = await _chat(
        tester,
        copy: (t) async => copied.add(t),
        share: (t) async => shared.add(t),
      );
      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();
      expect(copied.single, startsWith('The lease is for one year.'));
      // The icon says it worked, for a moment.
      expect(find.byTooltip('Copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.byTooltip('Copy'), findsOneWidget);
      await tester.tap(find.byTooltip('Share'));
      await tester.pump();
      expect(shared.single, copied.single);
      await c.ask('Rent?');
      await settle(tester);
      // The summary's and the answer's buttons.
      expect(find.byTooltip('Copy'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Copy').last);
      await tester.pump();
      expect(copied.last, 'The rent is 15,000 (p. 1).');
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets(
      'while the assistant writes there are typing dots, and the answer takes their place',
      (tester) async {
        final (api, c) = await _chat(tester);
        api.askGate = Completer<String>();
        unawaited(c.ask('Deposit?'));
        await settle(tester);
        expect(find.byType(AssistantTypingDots), findsOneWidget);
        expect(
          find.bySemanticsLabel('The assistant is writing'),
          findsOneWidget,
        );
        api.askGate!.complete('It is 30,000.');
        await settle(tester);
        expect(find.byType(AssistantTypingDots), findsNothing);
        expect(find.text('It is 30,000.'), findsOneWidget);
      },
    );

    testWidgets(
      'a failed question shows the kind of trouble and a retry that works',
      (tester) async {
        final (api, c) = await _chat(tester);
        api.failAsk = AssistantProblem.noConnection;
        await c.ask('Deposit?');
        await settle(tester);
        expect(find.text('Connection lost'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        await tester.tap(find.text('Try again'));
        await settle(tester);
        expect(find.text('Connection lost'), findsNothing);
        expect(find.text('The rent is 15,000 (p. 1).'), findsOneWidget);
      },
    );

    for (final dark in [false, true]) {
      for (final locale in const [Locale('en'), Locale('ar'), Locale('tr')]) {
        testWidgets(
          'the chat draws in ${dark ? 'dark' : 'light'} ${locale.languageCode}',
          (tester) async {
            final (_, c) = await _chat(tester, dark: dark, locale: locale);
            await c.ask('x');
            await settle(tester);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('motion', () {
    testWidgets(
      'the typing dots rest when the motion is off, and move when it is on',
      (tester) async {
        Future<void> pump() => tester.pumpWidget(
          _app(
            const Scaffold(
              body: Center(child: AssistantTypingDots(color: Colors.teal)),
            ),
          ),
        );
        await pump();
        expect(tester.hasRunningAnimations, isFalse);
        DoxoraAmbient.enabled = true;
        addTearDown(() => DoxoraAmbient.enabled = false);
        await tester.pumpWidget(const SizedBox());
        await pump();
        expect(tester.hasRunningAnimations, isTrue);
        // The person turned animations off in the phone: they rest again.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            const Scaffold(
              body: Center(child: AssistantTypingDots(color: Colors.teal)),
            ),
            reduceMotion: true,
          ),
        );
        expect(tester.hasRunningAnimations, isFalse);
      },
    );

    testWidgets('with reduced motion things are simply there, at once', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: DoxoraAppear(
              delay: Duration(seconds: 1),
              child: Text('hello'),
            ),
          ),
          reduceMotion: true,
        ),
      );
      // No time passed, yet it is fully drawn.
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('hello'),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
    });

    testWidgets('a thing that appears starts hidden and ends whole', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const Scaffold(body: DoxoraAppear(child: Text('hello')))),
      );
      FadeTransition fade() => tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('hello'),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade().opacity.value, lessThan(0.2));
      await tester.pump(const Duration(seconds: 1));
      expect(fade().opacity.value, 1);
    });

    testWidgets('the whole chat draws with reduced motion', (tester) async {
      final (_, c) = await _chat(tester, reduceMotion: true);
      await c.ask('x');
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('The rent is 15,000 (p. 1).'), findsOneWidget);
    });
  });

  group('the shared element', () {
    testWidgets('the robot flies from the card on Home into the assistant', (
      tester,
    ) async {
      _small(tester);
      final c = _controller(_Api());
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  const Hero(
                    tag: assistantRobotHeroTag,
                    child: AssistantRobot(mood: RobotMood.idle, size: 92),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      DoxoraRoutes.rise<void>(
                        (_) => AssistantScreen(
                          controller: c,
                          pickDocument: (_) async => null,
                          serverStore: _Store(),
                        ),
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // On its way: the one robot in the air is larger than on the card and
      // smaller than it will be in the assistant.
      expect(find.byType(AssistantRobot), findsOneWidget);
      final flying = tester.getSize(find.byType(AssistantRobot)).width;
      expect(flying, greaterThan(92));
      await tester.pump(const Duration(seconds: 1));
      // Landed: the assistant shows its one robot at its own size.
      expect(find.byType(AssistantRobot), findsOneWidget);
      final landed = tester.getSize(find.byType(AssistantRobot)).width;
      expect(flying, lessThan(landed));
      expect(tester.takeException(), isNull);
    });

    testWidgets('and flies back when the assistant is left', (tester) async {
      _small(tester);
      final c = _controller(_Api());
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  const Hero(
                    tag: assistantRobotHeroTag,
                    child: AssistantRobot(mood: RobotMood.idle, size: 92),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      DoxoraRoutes.rise<void>(
                        (_) => AssistantScreen(
                          controller: c,
                          pickDocument: (_) async => null,
                          serverStore: _Store(),
                        ),
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      Navigator.of(tester.element(find.byType(AssistantScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // On its way back: smaller than in the assistant, larger than on the card.
      final landedBefore = 144.0;
      expect(find.byType(AssistantRobot), findsOneWidget);
      final flying = tester.getSize(find.byType(AssistantRobot)).width;
      expect(flying, lessThan(landedBefore));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AssistantRobot), findsOneWidget);
      expect(tester.getSize(find.byType(AssistantRobot)).width, 92);
      expect(find.byType(AssistantScreen), findsNothing);
    });
  });

  group('the buttons', () {
    testWidgets(
      'the main button is pressed, and is dead when it has no action',
      (tester) async {
        var pressed = 0;
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: Column(
                children: [
                  AssistantPrimaryButton(
                    label: 'Go',
                    onPressed: () => pressed++,
                  ),
                  const AssistantPrimaryButton(
                    label: 'Nothing',
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.text('Go'));
        await tester.pump();
        expect(pressed, 1);
        await tester.tap(find.text('Nothing'));
        await tester.pump();
        expect(pressed, 1);
        expect(
          tester.getSemantics(find.text('Go')).flagsCollection.isButton,
          isTrue,
        );
      },
    );
  });
}

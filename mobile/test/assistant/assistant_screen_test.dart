// The document assistant screen, with fakes for the service and the text of the
// document: choose a document, agree to send it (the dialog names the service
// and the server), read the summary, ask questions, and the failures with their
// retry, in English and Arabic.
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/assistant/data/assistant_server_store.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/features/assistant/presentation/assistant_screen.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_pdf_viewer.dart' show settle;

class _Store implements AssistantServerStore {
  String code = '';

  @override
  Future<String> read() async => 'https://doxora-assistant.onrender.com';

  @override
  Future<void> write(String address) async {}

  @override
  Future<String> readCode() async => code;

  @override
  Future<void> writeCode(String value) async => code = value;
}

class _Api implements AssistantApi {
  final calls = <String>[];
  AssistantException? failSummary;
  AssistantException? failAsk;
  bool configured = true;
  bool protected = false;

  @override
  Future<AssistantServerStatus> status() async =>
      AssistantServerStatus(configured: configured, protected: protected);

  @override
  Future<String> summarize({
    required String text,
    required String language,
    String? title,
  }) async {
    calls.add('summarize');
    final fail = failSummary;
    if (fail != null) {
      failSummary = null;
      throw fail;
    }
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
    calls.add('ask');
    final fail = failAsk;
    if (fail != null) {
      failAsk = null;
      throw fail;
    }
    return 'The rent is 15,000 (p. 1).';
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

Future<(_Api, AssistantController)> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Document? chosen,
  _Store? store,
  bool protected = false,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(360, 780) * 3;
  addTearDown(tester.view.reset);
  final api = _Api()..protected = protected;
  final controller = AssistantController(
    api: api,
    texts: _Texts(),
    interfaceLanguage: locale.languageCode,
    languages: {OcrLanguage.english},
  );
  addTearDown(controller.dispose);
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
      home: AssistantScreen(
        controller: controller,
        pickDocument: (_) async => chosen ?? _document,
        serverStore: store ?? _Store(),
      ),
    ),
  );
  await settle(tester);
  return (api, controller);
}

/// From the robot screen to the chat, by the button.
Future<void> _openChat(
  WidgetTester tester, [
  String label = 'Open chat',
]) async {
  await tester.tap(find.text(label));
  await settle(tester);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _ask(WidgetTester tester, String question, String send) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const ValueKey<String>('assistantComposer')),
      matching: find.byType(EditableText),
    ),
    question,
  );
  await tester.pump();
  // The send button is a round icon: it is found by its name.
  await tester.tap(find.byTooltip(send));
  await settle(tester);
}

void main() {
  testWidgets(
    'start: the explanation, the button, the online note, the server',
    (tester) async {
      await _pump(tester);
      expect(find.text('Ask about a document'), findsOneWidget);
      expect(find.text('Choose a document'), findsOneWidget);
      expect(
        find.textContaining('needs an internet connection'),
        findsOneWidget,
      );
      expect(find.text('Connected to the assistant server.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a server without its key is said at the start', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 780) * 3;
    addTearDown(tester.view.reset);
    final api = _Api()..configured = false;
    final controller = AssistantController(
      api: api,
      texts: _Texts(),
      interfaceLanguage: 'en',
      languages: {OcrLanguage.english},
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: DoxoraTheme.light(const Locale('en')),
        home: AssistantScreen(
          controller: controller,
          pickDocument: (_) async => _document,
          serverStore: _Store(),
        ),
      ),
    );
    await settle(tester);
    expect(
      find.text('The assistant server has no Gemini key yet.'),
      findsOneWidget,
    );
  });

  testWidgets('choose, agree, summary, question, answer', (tester) async {
    final (api, controller) = await _pump(tester);
    await tester.tap(find.text('Choose a document'));
    await settle(tester);
    // Before anything is sent the person is told what goes where.
    expect(find.text('Send this document?'), findsOneWidget);
    expect(find.textContaining('“Lease”'), findsOneWidget);
    expect(find.textContaining('Gemini'), findsOneWidget);
    expect(
      find.textContaining('doxora-assistant.onrender.com'),
      findsOneWidget,
    );
    expect(api.calls, isEmpty);
    await tester.tap(find.text('Send'));
    await settle(tester);
    expect(api.calls, ['summarize']);
    expect(controller.stage, AssistantStage.chat);
    // The robot says the document is ready; the summary is in the chat.
    expect(find.text('Your document is ready'), findsOneWidget);
    expect(find.text('Lease'), findsOneWidget); // the name of the file
    expect(find.text('The lease is for one year.'), findsNothing);
    await _openChat(tester);
    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('The lease is for one year.'), findsOneWidget);
    await _ask(tester, 'How much is the rent?', 'Send');
    expect(api.calls, ['summarize', 'ask']);
    expect(find.text('How much is the rent?'), findsOneWidget);
    expect(find.text('The rent is 15,000 (p. 1).'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refusing to send sends nothing and goes back to the start', (
    tester,
  ) async {
    final (api, controller) = await _pump(tester);
    await tester.tap(find.text('Choose a document'));
    await settle(tester);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(api.calls, isEmpty);
    expect(controller.stage, AssistantStage.start);
    expect(controller.document, isNull);
    expect(find.text('Ask about a document'), findsOneWidget);
  });

  testWidgets('a failed summary says why and Try again mends it', (
    tester,
  ) async {
    final (api, controller) = await _pump(tester);
    api.failSummary = const AssistantException(AssistantProblem.noConnection);
    await tester.tap(find.text('Choose a document'));
    await settle(tester);
    await tester.tap(find.text('Send'));
    await settle(tester);
    expect(controller.stage, AssistantStage.failed);
    expect(
      find.textContaining('No connection to the assistant'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(controller.stage, AssistantStage.chat);
    expect(find.text('Your document is ready'), findsOneWidget);
  });

  testWidgets('a failed question stays visible and Try again sends it again', (
    tester,
  ) async {
    final (api, controller) = await _pump(tester);
    await tester.tap(find.text('Choose a document'));
    await settle(tester);
    await tester.tap(find.text('Send'));
    await settle(tester);
    await _openChat(tester);
    api.failAsk = const AssistantException(AssistantProblem.busy);
    await _ask(tester, 'Deposit?', 'Send');
    expect(find.text('Deposit?'), findsOneWidget);
    expect(find.textContaining('busy right now'), findsOneWidget);
    expect(controller.canRetryAsk, isTrue);
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('The rent is 15,000 (p. 1).'), findsOneWidget);
    expect(controller.canRetryAsk, isFalse);
  });

  testWidgets('a new conversation clears the questions and keeps the summary', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Choose a document'));
    await settle(tester);
    await tester.tap(find.text('Send'));
    await settle(tester);
    await _openChat(tester);
    await _ask(tester, 'Rent?', 'Send');
    expect(find.text('Rent?'), findsOneWidget);
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('New conversation'));
    await settle(tester);
    expect(find.text('Rent?'), findsNothing);
    expect(find.text('The lease is for one year.'), findsOneWidget);
  });

  testWidgets('Arabic: the same flow, in Arabic, without an exception', (
    tester,
  ) async {
    final (api, controller) = await _pump(tester, locale: const Locale('ar'));
    expect(find.text('اسأل عن مستند'), findsOneWidget);
    await tester.tap(find.text('اختيار مستند'));
    await settle(tester);
    expect(find.text('إرسال هذا المستند؟'), findsOneWidget);
    await tester.tap(find.text('إرسال'));
    await settle(tester);
    expect(controller.stage, AssistantStage.chat);
    expect(find.text('مستندك جاهز'), findsOneWidget);
    await _openChat(tester, 'فتح المحادثة');
    expect(find.text('الملخص'), findsOneWidget);
    await _ask(tester, 'كم الإيجار؟', 'إرسال');
    expect(find.text('كم الإيجار؟'), findsOneWidget);
    expect(api.calls, ['summarize', 'ask']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Turkish: the start screen and the consent', (tester) async {
    await _pump(tester, locale: const Locale('tr'));
    expect(find.text('Bir belge hakkında sorun'), findsOneWidget);
    await tester.tap(find.text('Belge seç'));
    await settle(tester);
    expect(find.text('Bu belge gönderilsin mi?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the robot is in the middle of the start screen and pressing it chooses a document',
    (tester) async {
      final (_, controller) = await _pump(tester);
      final robot = find.byType(AssistantRobot);
      expect(robot, findsOneWidget);
      expect(tester.widget<AssistantRobot>(robot).mood, RobotMood.idle);
      final screen = tester.getSize(find.byType(Scaffold).first);
      // Centred across the screen.
      expect(tester.getCenter(robot).dx, closeTo(screen.width / 2, 1));
      await tester.tap(robot);
      await settle(tester);
      // The same as the button: the person is asked before anything is sent.
      expect(find.text('Send this document?'), findsOneWidget);
      expect(controller.document?.title, 'Lease');
    },
  );

  testWidgets('pressing the robot when the document is ready opens the chat', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Choose a document'));
    await settle(tester);
    await tester.tap(find.text('Send'));
    await settle(tester);
    await tester.tap(find.byType(AssistantRobot));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('Ready for your questions'), findsOneWidget);
  });

  testWidgets(
    'the robot succeeds for a moment when the summary arrives, then rests, and worries on a failure',
    (tester) async {
      final (api, _) = await _pump(tester);
      RobotMood mood() =>
          tester.widget<AssistantRobot>(find.byType(AssistantRobot)).mood;
      api.failSummary = const AssistantException(AssistantProblem.timeout);
      await tester.tap(find.text('Choose a document'));
      await settle(tester);
      await tester.tap(find.text('Send'));
      await settle(tester);
      expect(mood(), RobotMood.error);
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(mood(), RobotMood.success);
      await tester.pump(const Duration(seconds: 4));
      expect(mood(), RobotMood.idle);
    },
  );

  testWidgets(
    'the small robot of the chat is the same character and shows the mood',
    (tester) async {
      final (api, _) = await _pump(tester);
      await tester.tap(find.text('Choose a document'));
      await settle(tester);
      await tester.tap(find.text('Send'));
      await settle(tester);
      await _openChat(tester);
      expect(find.byType(AssistantRobot), findsOneWidget);
      expect(
        tester.widget<AssistantRobot>(find.byType(AssistantRobot)).size,
        lessThan(80),
      );
      api.failAsk = const AssistantException(AssistantProblem.busy);
      await _ask(tester, 'Deposit?', 'Send');
      expect(
        tester.widget<AssistantRobot>(find.byType(AssistantRobot)).mood,
        RobotMood.error,
      );
    },
  );

  testWidgets(
    'a service that asks for a code says so at the start, and the code is typed once',
    (tester) async {
      final store = _Store();
      await _pump(tester, store: store, protected: true);
      expect(
        find.textContaining('access code is missing or wrong'),
        findsOneWidget,
      );
      // The banner is below the fold of a small screen; the page scrolls.
      await tester.ensureVisible(find.text('Server address'));
      await tester.pump();
      await tester.tap(find.text('Server address'));
      await settle(tester);
      await tester.enterText(
        find
            .descendant(
              of: find.byType(DoxoraTextField).last,
              matching: find.byType(EditableText),
            )
            .first,
        'my-code-123',
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(store.code, 'my-code-123');
      // With the code set the warning is gone.
      expect(
        find.textContaining('access code is missing or wrong'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a wrong code stops the summary with a clear message and the server that was tried',
    (tester) async {
      final (api, controller) = await _pump(tester);
      api.failSummary = const AssistantException(AssistantProblem.unauthorized);
      await tester.tap(find.text('Choose a document'));
      await settle(tester);
      await tester.tap(find.text('Send'));
      await settle(tester);
      expect(controller.stage, AssistantStage.failed);
      expect(
        find.textContaining('access code is missing or wrong'),
        findsOneWidget,
      );
      expect(
        find.text('Server: doxora-assistant.onrender.com'),
        findsOneWidget,
      );
      // Try again asks for the code first (the sheet opens).
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('Access code'), findsOneWidget);
    },
  );

  testWidgets('an address that is not secure is refused in the sheet', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Server address'));
    await settle(tester);
    await tester.enterText(
      find
          .descendant(
            of: find.byType(DoxoraTextField).first,
            matching: find.byType(EditableText),
          )
          .first,
      'http://192.168.1.103:8000',
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.textContaining('starting with https://'), findsOneWidget);
  });
}

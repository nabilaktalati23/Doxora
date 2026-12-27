// The document assistant without a screen: the server address rules, the
// cleaning of an answer, the HTTP client against a real local server, and the
// controller (consent, summary, questions, failures and retries).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/assistant/data/assistant_server_store.dart';
import 'package:document_app/features/assistant/data/http_assistant_api.dart';
import 'package:document_app/features/assistant/data/server_address.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_text.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

class _Store implements AssistantServerStore {
  _Store(this.address, {this.code = ''});

  String address;
  String code;

  @override
  Future<String> read() async => address;

  @override
  Future<void> write(String value) async => address = value;

  @override
  Future<String> readCode() async => code;

  @override
  Future<void> writeCode(String value) async => code = value;
}

/// A service on the loopback address that answers with [handler] and keeps what
/// it was sent.
class _Server {
  _Server(this.handler);

  final (int, Object?) Function(String path, Map<String, Object?> body) handler;
  late final HttpServer http;
  final requests = <(String, Map<String, Object?>)>[];
  final tokens = <String?>[];

  Future<String> start() async {
    http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    http.listen((request) async {
      tokens.add(request.headers.value('x-doxora-token'));
      final raw = await utf8.decodeStream(request);
      final body = raw.isEmpty
          ? <String, Object?>{}
          : jsonDecode(raw) as Map<String, Object?>;
      requests.add((request.uri.path, body));
      final (status, reply) = handler(request.uri.path, body);
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(reply));
      await request.response.close();
    });
    return 'http://127.0.0.1:${http.port}';
  }

  Future<void> stop() => http.close(force: true);
}

class _Api implements AssistantApi {
  final calls = <String>[];
  AssistantException? failSummary;
  AssistantException? failAsk;
  Completer<void>? hold;
  List<AssistantMessage> lastHistory = const [];
  String? lastLanguage;

  @override
  Future<AssistantServerStatus> status() async =>
      const AssistantServerStatus(configured: true);

  @override
  Future<String> summarize({
    required String text,
    required String language,
    String? title,
  }) async {
    calls.add('summarize');
    lastLanguage = language;
    final fail = failSummary;
    if (fail != null) {
      failSummary = null;
      throw fail;
    }
    return 'The summary of $title.';
  }

  @override
  Future<String> ask({
    required String text,
    required String question,
    required List<AssistantMessage> history,
    required String language,
    String? title,
  }) async {
    calls.add('ask:$question');
    lastHistory = history;
    if (hold != null) await hold!.future;
    final fail = failAsk;
    if (fail != null) {
      failAsk = null;
      throw fail;
    }
    return 'Answer to $question.';
  }
}

class _Texts implements DocumentTextProvider {
  int loads = 0;
  Object? fail;
  bool wait = false;
  bool cancelledSeen = false;

  @override
  Future<DocumentText> load(
    Document document, {
    required Set<OcrLanguage> languages,
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    loads++;
    onProgress?.call(1, 3);
    if (wait) {
      while (!(isCancelled?.call() ?? false)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      cancelledSeen = true;
      throw const DocumentTextCancelled();
    }
    final problem = fail;
    if (problem != null) {
      fail = null;
      throw problem;
    }
    return const DocumentText(
      text: '[Page 1]\nRent: 15,000.',
      pages: 1,
      truncated: false,
      fromOcr: false,
    );
  }
}

void main() {
  group('the server address', () {
    test('HTTPS is accepted for any host', () {
      expect(
        parseServerAddress('https://doxora-assistant.onrender.com/')
            ?.toString(),
        'https://doxora-assistant.onrender.com',
      );
    });

    test('an address without a scheme is HTTPS', () {
      expect(
        parseServerAddress('doxora-assistant.onrender.com')?.scheme,
        'https',
      );
    });

    test('plain HTTP is accepted only for this phone itself', () {
      expect(parseServerAddress('http://127.0.0.1:8000'), isNotNull);
      expect(parseServerAddress('http://localhost:8000'), isNotNull);
      for (final no in [
        'http://192.168.1.103:8000',
        'http://10.0.0.5:8000',
        'http://172.16.4.2:8000',
        'http://pc.local:8000',
        'http://example.com',
        'http://8.8.8.8:8000',
      ]) {
        expect(parseServerAddress(no), isNull, reason: no);
      }
    });

    test(
      'a private address given without a scheme is not turned into HTTP',
      () {
        // It becomes https://192.168.1.103, which no certificate can match: the
        // connection fails and the person is told which server was tried.
        expect(parseServerAddress('192.168.1.103:8000')?.scheme, 'https');
      },
    );

    test('an empty, broken or odd address is refused', () {
      expect(parseServerAddress(''), isNull);
      expect(parseServerAddress('   '), isNull);
      expect(parseServerAddress('ftp://doxora.example.com'), isNull);
      expect(
        parseServerAddress('https://user:pass@doxora.example.com'),
        isNull,
      );
    });

    test(
      'the private hosts a delivered app must not point at are recognised',
      () {
        for (final h in [
          '192.168.1.103',
          '10.1.2.3',
          '172.20.0.1',
          '127.0.0.1',
          'localhost',
          'pc.local',
          '169.254.1.1',
        ]) {
          expect(isPrivateHost(h), isTrue, reason: h);
        }
        for (final h in [
          'doxora-assistant.onrender.com',
          '8.8.8.8',
          '172.32.0.1',
          '192.169.1.1',
        ]) {
          expect(isPrivateHost(h), isFalse, reason: h);
        }
      },
    );
  });

  group('the answer is shown as plain text', () {
    test('Markdown marks are dropped', () {
      expect(
        plainAnswer('**Rent**: 15,000\n* one\n* two'),
        'Rent: 15,000\n- one\n- two',
      );
      expect(plainAnswer('## Title\n`code`'), 'Title\ncode');
      expect(plainAnswer('  plain  '), 'plain');
    });
  });

  group('the HTTP client', () {
    late _Server server;
    late String address;

    tearDown(() => server.stop());

    test(
      'summarize sends the document and the language, and reads the summary',
      () async {
        server = _Server((path, body) => (200, {'summary': ' A lease. '}));
        address = await server.start();
        final api = HttpAssistantApi(server: _Store(address));
        final summary = await api.summarize(
          text: '[Page 1]\nمرحبا',
          language: 'ar',
          title: 'lease',
        );
        expect(summary, 'A lease.');
        final (path, body) = server.requests.single;
        expect(path, '/v1/assistant/summary');
        expect(body, {
          'text': '[Page 1]\nمرحبا',
          'language': 'ar',
          'title': 'lease',
        });
      },
    );

    test('ask sends the question and the earlier turns', () async {
      server = _Server((path, body) => (200, {'answer': 'Fifteen thousand.'}));
      address = await server.start();
      final api = HttpAssistantApi(server: _Store(address));
      final answer = await api.ask(
        text: 'doc',
        question: 'Rent?',
        history: const [
          AssistantMessage(role: AssistantRole.user, text: 'What is it?'),
          AssistantMessage(role: AssistantRole.assistant, text: 'A lease.'),
        ],
        language: 'en',
      );
      expect(answer, 'Fifteen thousand.');
      final (path, body) = server.requests.single;
      expect(path, '/v1/assistant/ask');
      expect(body['question'], 'Rent?');
      expect(body['history'], [
        {'role': 'user', 'text': 'What is it?'},
        {'role': 'assistant', 'text': 'A lease.'},
      ]);
      expect(body.containsKey('title'), isFalse);
    });

    // The service refuses a request over its limits (backend/app/schemas), and the
    // chat then failed on every question after the fifteenth.
    test(
      'a long chat, a long answer and a long title stay in the limits',
      () async {
        server = _Server(
          (path, body) => (200, {'answer': 'ok', 'summary': 'ok'}),
        );
        address = await server.start();
        final api = HttpAssistantApi(server: _Store(address));
        await api.ask(
          text: 'doc',
          question: 'Q' * 5000,
          title: 'ب' * 400,
          history: [
            for (var i = 0; i < 40; i++)
              AssistantMessage(
                role: i.isEven ? AssistantRole.user : AssistantRole.assistant,
                text: i == 39 ? '😀' * 9000 : 'turn $i',
              ),
          ],
          language: 'en',
        );
        await api.summarize(text: 'doc', language: 'en', title: 'T' * 400);
        final (_, ask) = server.requests.first;
        final turns = (ask['history']! as List).cast<Map<String, Object?>>();
        expect(turns, hasLength(30));
        expect(turns.first, {'role': 'user', 'text': 'turn 10'});
        expect((turns.last['text']! as String).runes, hasLength(8000));
        expect((ask['question']! as String).length, 4000);
        expect((ask['title']! as String).length, 300);
        expect((server.requests.last.$2['title']! as String).length, 300);
      },
    );

    test('the access code typed on the phone goes with every request, and none is sent without one', () async {
      server = _Server(
        (path, body) => (200, {'summary': 'x', 'configured': true}),
      );
      address = await server.start();
      await HttpAssistantApi(server: _Store(address, code: 'abc123')).status();
      await HttpAssistantApi(server: _Store(address, code: ' abc123 '))
          .summarize(text: 't', language: 'en');
      await HttpAssistantApi(server: _Store(address))
          .summarize(text: 't', language: 'en');
      expect(server.tokens, ['abc123', 'abc123', null]);
    });

    test(
      'a missing or wrong code is "unauthorized", by the code or by the status',
      () async {
        for (final reply in [
          (401, {'code': 'unauthorized', 'message': 'x'}),
          (401, <String, Object?>{}),
          (403, <String, Object?>{}),
        ]) {
          server = _Server((p, b) => reply);
          address = await server.start();
          await expectLater(
            HttpAssistantApi(server: _Store(address))
                .summarize(text: 't', language: 'en'),
            throwsA(
              isA<AssistantException>().having(
                (e) => e.problem,
                'problem',
                AssistantProblem.unauthorized,
              ),
            ),
            reason: '$reply',
          );
          await server.stop();
        }
        server = _Server((p, b) => (200, {}));
        address = await server.start();
      },
    );

    test(
      'a host that is still waking up is asked again, then the answer is used',
      () async {
        var calls = 0;
        server = _Server((p, b) {
          calls++;
          return calls < 3
              ? (503, <String, Object?>{})
              : (200, {'summary': 'ready now'});
        });
        address = await server.start();
        final api = HttpAssistantApi(
          server: _Store(address),
          retryPause: Duration.zero,
        );
        expect(await api.summarize(text: 't', language: 'en'), 'ready now');
        expect(calls, 3);
      },
    );

    test(
      'a host that never wakes is a lost connection after a few tries',
      () async {
        var calls = 0;
        server = _Server((p, b) {
          calls++;
          return (502, <String, Object?>{});
        });
        address = await server.start();
        final api = HttpAssistantApi(
          server: _Store(address),
          retryPause: Duration.zero,
        );
        await expectLater(
          api.summarize(text: 't', language: 'en'),
          throwsA(
            isA<AssistantException>().having(
              (e) => e.problem,
              'problem',
              AssistantProblem.noConnection,
            ),
          ),
        );
        expect(calls, 4);
      },
    );

    test(
      'an answer that is not from our service (404) says the address is wrong',
      () async {
        server = _Server((p, b) => (404, <String, Object?>{}));
        address = await server.start();
        await expectLater(
          HttpAssistantApi(server: _Store(address)).status(),
          throwsA(
            isA<AssistantException>().having(
              (e) => e.problem,
              'problem',
              AssistantProblem.badAddress,
            ),
          ),
        );
      },
    );

    test('status says whether the service asks for a code', () async {
      server = _Server(
        (p, b) =>
            (200, {'status': 'ok', 'configured': true, 'protected': true}),
      );
      address = await server.start();
      final status = await HttpAssistantApi(server: _Store(address)).status();
      expect(status.protected, isTrue);
      expect(status.configured, isTrue);
    });

    test('status reads whether the server has its key', () async {
      server = _Server(
        (path, body) => (200, {'status': 'ok', 'configured': false}),
      );
      address = await server.start();
      final status = await HttpAssistantApi(server: _Store(address)).status();
      expect(status.configured, isFalse);
    });

    test(
      'the codes of the server become the problems the person sees',
      () async {
        final cases = {
          (503, 'not_configured'): AssistantProblem.notConfigured,
          (429, 'upstream_busy'): AssistantProblem.busy,
          (413, 'too_large'): AssistantProblem.tooLarge,
          (504, 'upstream_timeout'): AssistantProblem.timeout,
          (502, 'upstream_unavailable'): AssistantProblem.noConnection,
          (422, 'blocked'): AssistantProblem.blocked,
          (500, 'server_error'): AssistantProblem.server,
        };
        for (final entry in cases.entries) {
          final (status, code) = entry.key;
          server = _Server((p, b) => (status, {'code': code, 'message': 'x'}));
          address = await server.start();
          await expectLater(
            HttpAssistantApi(server: _Store(address))
                .summarize(text: 't', language: 'en'),
            throwsA(
              isA<AssistantException>().having(
                (e) => e.problem,
                'problem',
                entry.value,
              ),
            ),
            reason: code,
          );
          await server.stop();
        }
        server = _Server((p, b) => (200, {}));
        address = await server.start();
      },
    );

    test('a server that is not there is a lost connection', () async {
      server = _Server((p, b) => (200, {}));
      address = await server.start();
      await server.stop();
      await expectLater(
        HttpAssistantApi(server: _Store(address))
            .summarize(text: 't', language: 'en'),
        throwsA(
          isA<AssistantException>().having(
            (e) => e.problem,
            'problem',
            AssistantProblem.noConnection,
          ),
        ),
      );
      server = _Server((p, b) => (200, {}));
      address = await server.start();
    });

    test(
      'an address that is missing or public plain HTTP is never contacted',
      () async {
        server = _Server((p, b) => (200, {'summary': 'x'}));
        address = await server.start();
        for (final bad in [
          '',
          'http://example.com',
          'http://192.168.1.103:8000',
        ]) {
          await expectLater(
            HttpAssistantApi(server: _Store(bad))
                .summarize(text: 't', language: 'en'),
            throwsA(
              isA<AssistantException>().having(
                (e) => e.problem,
                'problem',
                AssistantProblem.badAddress,
              ),
            ),
          );
        }
        expect(server.requests, isEmpty);
      },
    );

    test('an answer without text is an empty answer', () async {
      server = _Server((p, b) => (200, {'summary': '  '}));
      address = await server.start();
      await expectLater(
        HttpAssistantApi(server: _Store(address))
            .summarize(text: 't', language: 'en'),
        throwsA(
          isA<AssistantException>().having(
            (e) => e.problem,
            'problem',
            AssistantProblem.emptyAnswer,
          ),
        ),
      );
    });
  });

  group('the controller', () {
    late _Api api;
    late _Texts texts;
    late Document document;

    setUp(() async {
      api = _Api();
      texts = _Texts();
      final kit = await TestLibrary.open();
      addTearDown(kit.dispose);
      document = await kit.add(title: 'Lease', bytes: [1, 2, 3]);
    });

    AssistantController make({String language = 'en'}) => AssistantController(
      api: api,
      texts: texts,
      interfaceLanguage: language,
      languages: {OcrLanguage.english},
    );

    test('nothing is read or sent before the person agrees', () async {
      final c = make()..selectDocument(document);
      await c.begin();
      expect(texts.loads, 0);
      expect(api.calls, isEmpty);
      expect(c.stage, AssistantStage.start);
    });

    test(
      'after consent the document is prepared, summarized and the chat opens',
      () async {
        final c = make(language: 'ar')..selectDocument(document);
        c.grantConsent();
        await c.begin();
        expect(c.stage, AssistantStage.chat);
        expect(c.summary, 'The summary of Lease.');
        expect(api.lastLanguage, 'ar');
        expect(texts.loads, 1);
      },
    );

    test(
      'a question is answered with the earlier turns, and the history grows',
      () async {
        final c = make()..selectDocument(document);
        c.grantConsent();
        await c.begin();
        await c.ask('Rent?');
        await c.ask('Deposit?');
        expect(c.messages.map((m) => m.text), [
          'Rent?',
          'Answer to Rent?.',
          'Deposit?',
          'Answer to Deposit?.',
        ]);
        expect(api.lastHistory.map((m) => m.text), [
          'Rent?',
          'Answer to Rent?.',
        ]);
      },
    );

    test('a blank question is ignored, and one at a time', () async {
      final c = make()..selectDocument(document);
      c.grantConsent();
      await c.begin();
      await c.ask('   ');
      expect(c.messages, isEmpty);
      api.hold = Completer<void>();
      final first = c.ask('One');
      await c.ask('Two'); // ignored while the first is waiting
      expect(api.calls.where((x) => x.startsWith('ask')).length, 1);
      api.hold!.complete();
      await first;
    });

    test(
      'a failed question stays, can be sent again, and is not in the history',
      () async {
        final c = make()..selectDocument(document);
        c.grantConsent();
        await c.begin();
        api.failAsk = const AssistantException(AssistantProblem.noConnection);
        await c.ask('Rent?');
        expect(c.canRetryAsk, isTrue);
        expect(c.askProblem, AssistantProblem.noConnection);
        await c.retryAsk();
        expect(c.canRetryAsk, isFalse);
        expect(c.messages.last.text, 'Answer to Rent?.');
        expect(api.lastHistory, isEmpty);
      },
    );

    test('a failed summary is a failure that retry mends, without reading the document again', () async {
      api.failSummary = const AssistantException(AssistantProblem.timeout);
      final c = make()..selectDocument(document);
      c.grantConsent();
      await c.begin();
      expect(c.stage, AssistantStage.failed);
      expect(c.problem, AssistantProblem.timeout);
      await c.begin();
      expect(c.stage, AssistantStage.chat);
      expect(texts.loads, 1);
    });

    test('a document that cannot be read fails with its own problem', () async {
      texts.fail = const DocumentTextException(
        AssistantProblem.passwordProtected,
      );
      final c = make()..selectDocument(document);
      c.grantConsent();
      await c.begin();
      expect(c.stage, AssistantStage.failed);
      expect(c.problem, AssistantProblem.passwordProtected);
      expect(api.calls, isEmpty);
    });

    test(
      'cancelling while the document is read goes back to the start',
      () async {
        texts.wait = true;
        final c = make()..selectDocument(document);
        c.grantConsent();
        final running = c.begin();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(c.stage, AssistantStage.preparing);
        expect(c.donePages, 1);
        c.cancel();
        await running;
        expect(texts.cancelledSeen, isTrue);
        expect(c.stage, AssistantStage.start);
        expect(c.document, isNull);
        expect(api.calls, isEmpty);
      },
    );

    test(
      'a new conversation keeps the document, its summary and the consent',
      () async {
        final c = make()..selectDocument(document);
        c.grantConsent();
        await c.begin();
        await c.ask('Rent?');
        c.newChat();
        expect(c.messages, isEmpty);
        expect(c.summary, isNotNull);
        expect(c.consented, isTrue);
        await c.ask('Deposit?');
        expect(c.messages.length, 2);
        expect(texts.loads, 1);
      },
    );

    test('changing the document forgets everything, the consent too', () async {
      final c = make()..selectDocument(document);
      c.grantConsent();
      await c.begin();
      await c.ask('Rent?');
      c.changeDocument();
      expect(c.stage, AssistantStage.start);
      expect(c.document, isNull);
      expect(c.summary, isNull);
      expect(c.messages, isEmpty);
      expect(c.consented, isFalse);
      c.selectDocument(document);
      await c.begin(); // no consent yet for this one
      expect(texts.loads, 1);
    });

    test('the server check never sends a document', () async {
      final c = make();
      await c.checkServer();
      expect(c.serverReady, isTrue);
      expect(api.calls, isEmpty);
    });
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/features/assistant/data/assistant_server_store.dart';
import 'package:document_app/features/assistant/data/server_address.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';

/// [AssistantApi] over HTTPS, with `dart:io` (no package). Neither the key of
/// Gemini nor the access code is in the app: the key is on the service, the code
/// is typed by the person and read from [server] for every request. A document
/// goes out only through [summarize] and [ask], which the screen calls after the
/// person agreed.
class HttpAssistantApi implements AssistantApi {
  const HttpAssistantApi({
    this.server = const PreferencesAssistantServerStore(),
    this.requestTimeout = const Duration(seconds: 120),
    this.retryPause = const Duration(seconds: 4),
  });

  final AssistantServerStore server;

  /// The longest one attempt may take, Gemini's time included.
  final Duration requestTimeout;

  /// How long to wait before asking again when the host says it is not ready
  /// (a free host that was asleep answers 502 or 503 while it wakes up).
  final Duration retryPause;

  /// How many more times a request is made when the host is waking up.
  static const int _wakeRetries = 3;

  // What the service accepts (`backend/app/schemas/assistant.py`); it refuses a
  // request that is over, so a long chat sends its last turns only.
  static const int _maxTurns = 30;
  static const int _maxTurnLength = 8000;
  static const int _maxQuestionLength = 4000;
  static const int _maxTitleLength = 300;

  /// The first [max] characters of [text], counted as the service counts them.
  static String _cut(String text, int max) =>
      text.length <= max ? text : String.fromCharCodes(text.runes.take(max));

  @override
  Future<AssistantServerStatus> status() async {
    final body = await _send('GET', '/v1/health');
    return AssistantServerStatus(
      configured: body['configured'] == true,
      protected: body['protected'] == true,
    );
  }

  @override
  Future<String> summarize({
    required String text,
    required String language,
    String? title,
  }) async {
    final body = await _send('POST', '/v1/assistant/summary', {
      'text': text,
      'language': language,
      'title': ?_title(title),
    });
    return _textOf(body, 'summary');
  }

  @override
  Future<String> ask({
    required String text,
    required String question,
    required List<AssistantMessage> history,
    required String language,
    String? title,
  }) async {
    final body = await _send('POST', '/v1/assistant/ask', {
      'text': text,
      'question': _cut(question, _maxQuestionLength),
      'history': [
        for (final m in history.skip(math.max(0, history.length - _maxTurns)))
          {
            'role': m.role == AssistantRole.user ? 'user' : 'assistant',
            'text': _cut(m.text, _maxTurnLength),
          },
      ],
      'language': language,
      'title': ?_title(title),
    });
    return _textOf(body, 'answer');
  }

  static String? _title(String? title) =>
      title == null ? null : _cut(title, _maxTitleLength);

  String _textOf(Map<String, Object?> body, String key) {
    final value = body[key];
    if (value is! String || value.trim().isEmpty) {
      throw const AssistantException(AssistantProblem.emptyAnswer);
    }
    return value.trim();
  }

  Future<Map<String, Object?>> _send(
    String method,
    String path, [
    Map<String, Object?>? payload,
  ]) async {
    final base = parseServerAddress(await server.read());
    if (base == null) {
      throw const AssistantException(AssistantProblem.badAddress);
    }
    final uri = base.replace(path: '${base.path}$path');
    final code = (await server.readCode()).trim();
    for (var attempt = 0; ; attempt++) {
      try {
        return await _attempt(method, uri, payload, code);
      } on _HostNotReady catch (e) {
        if (attempt >= _wakeRetries) {
          throw AssistantException(AssistantProblem.noConnection, e.detail);
        }
        await Future<void>.delayed(retryPause);
      }
    }
  }

  Future<Map<String, Object?>> _attempt(
    String method,
    Uri uri,
    Map<String, Object?>? payload,
    String code,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..autoUncompress = true;
    try {
      return await _exchange(
        client,
        method,
        uri,
        payload,
        code,
      ).timeout(requestTimeout);
    } on AssistantException {
      rethrow;
    } on _HostNotReady {
      rethrow;
    } on TimeoutException {
      throw const AssistantException(AssistantProblem.timeout);
    } on SocketException catch (e) {
      throw AssistantException(AssistantProblem.noConnection, e.message);
    } on HandshakeException catch (e) {
      throw AssistantException(AssistantProblem.noConnection, e.message);
    } on HttpException catch (e) {
      throw AssistantException(AssistantProblem.noConnection, e.message);
    } on FormatException {
      throw const AssistantException(AssistantProblem.server, 'not JSON');
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, Object?>> _exchange(
    HttpClient client,
    String method,
    Uri uri,
    Map<String, Object?>? payload,
    String code,
  ) async {
    final request = await client.openUrl(method, uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (code.isNotEmpty) request.headers.set('x-doxora-token', code);
    if (payload != null) {
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(jsonEncode(payload)));
    }
    final response = await request.close();
    final raw = await utf8.decodeStream(response);
    Map<String, Object?> body = const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) body = decoded;
    } on FormatException {
      // Not JSON: the status below decides.
    }
    if (response.statusCode == 200) return body;
    final serviceCode = body['code'];
    // The host answered, but not our service: a free host that is waking up, or
    // a gateway in front of it. It is asked again after a pause.
    if (serviceCode == null &&
        const {502, 503, 504}.contains(response.statusCode)) {
      throw _HostNotReady('status ${response.statusCode}');
    }
    throw AssistantException(
      _problemOf(response.statusCode, serviceCode),
      'status ${response.statusCode}',
    );
  }

  static AssistantProblem _problemOf(int status, Object? code) {
    switch (code) {
      case 'unauthorized':
        return AssistantProblem.unauthorized;
      case 'not_configured':
        return AssistantProblem.notConfigured;
      case 'too_large':
        return AssistantProblem.tooLarge;
      case 'upstream_busy' || 'rate_limited' || 'daily_cap':
        return AssistantProblem.busy;
      case 'upstream_timeout':
        return AssistantProblem.timeout;
      case 'upstream_unavailable':
        return AssistantProblem.noConnection;
      case 'blocked':
        return AssistantProblem.blocked;
      case 'empty_answer':
        return AssistantProblem.emptyAnswer;
    }
    return switch (status) {
      401 || 403 => AssistantProblem.unauthorized,
      404 => AssistantProblem.badAddress, // not our service at this address
      413 => AssistantProblem.tooLarge,
      429 => AssistantProblem.busy,
      503 => AssistantProblem.notConfigured,
      504 => AssistantProblem.timeout,
      _ => AssistantProblem.server,
    };
  }
}

/// The host is up but the service is not ready yet (HTTP 502, 503 or 504 that
/// the service itself did not send).
class _HostNotReady implements Exception {
  const _HostNotReady(this.detail);

  final String detail;
}

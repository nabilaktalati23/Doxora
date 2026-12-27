import 'package:document_app/features/assistant/data/server_address.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the assistant service is and the access code that opens it, as the
/// person typed them.
///
/// The app is built with the address of the service
/// (`--dart-define=ASSISTANT_URL=https://...`) and, for a delivery to a person,
/// with its access code (`--dart-define=ASSISTANT_TOKEN=...`). A code typed on the
/// phone (assistant menu > Server address) takes the place of the built-in one.
/// The key of Gemini is never in the app: it lives on the service.
abstract interface class AssistantServerStore {
  /// The address of the service, or an empty string.
  Future<String> read();

  Future<void> write(String address);

  /// The access code, or an empty string.
  Future<String> readCode();

  Future<void> writeCode(String code);
}

/// [AssistantServerStore] on `shared_preferences`.
class PreferencesAssistantServerStore implements AssistantServerStore {
  const PreferencesAssistantServerStore();

  static const String _key = 'assistant.server';
  static const String _codeKey = 'assistant.code';

  /// The access code the app was built with, or an empty string.
  static const String _builtInCode = String.fromEnvironment('ASSISTANT_TOKEN');

  /// The address the app was built with, or an empty string.
  static const String _builtIn = String.fromEnvironment('ASSISTANT_URL');

  /// The built-in address as the app uses it. A delivered (release) app takes it
  /// only if it is an HTTPS address of a public host; a plain or private address,
  /// like one of the home network, is ignored there and the person is asked for a
  /// proper one, so a build can never ship pointing at a computer on a desk.
  static String get builtIn {
    if (!kReleaseMode) return _builtIn;
    final uri = parseServerAddress(_builtIn);
    final good =
        uri != null && uri.scheme == 'https' && !isPrivateHost(uri.host);
    return good ? _builtIn : '';
  }

  @override
  Future<String> read() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved != null && saved.trim().isNotEmpty) return saved;
    } catch (_) {
      // Fall back to the built-in address.
    }
    return builtIn;
  }

  @override
  Future<void> write(String address) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _key,
        address.trim(),
      );
    } catch (_) {
      // Kept for this run only.
    }
  }

  @override
  Future<String> readCode() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_codeKey);
      if (saved != null && saved.trim().isNotEmpty) return saved;
    } catch (_) {
      // Fall back to the built-in code.
    }
    return _builtInCode;
  }

  @override
  Future<void> writeCode(String code) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _codeKey,
        code.trim(),
      );
    } catch (_) {
      // Kept for this run only.
    }
  }
}

import 'package:document_app/core/design/motion/doxora_routes.dart';
import 'package:document_app/features/assistant/data/assistant_server_store.dart';
import 'package:document_app/features/assistant/data/http_assistant_api.dart';
import 'package:document_app/features/assistant/data/storage_document_text_provider.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_screen.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/presentation/open_ocr.dart';
import 'package:document_app/features/pdf_tools/presentation/pdf_picker_sheet.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the document assistant (roadmap: the document chatbot). The person
/// chooses a document of the library inside it; the text of the document is sent
/// to the service only after they agree, for that document.
///
/// The seams ([api], [texts], [serverStore], [languageStore]) are for tests; the
/// app uses the service over HTTP, the stored files and OCR on the phone, and
/// `shared_preferences`.
Future<void> openAssistant(
  BuildContext context, {
  required DocumentLibrary library,
  AssistantApi api = const HttpAssistantApi(),
  DocumentTextProvider? texts,
  AssistantServerStore serverStore = const PreferencesAssistantServerStore(),
  OcrLanguageStore languageStore = const PreferencesOcrLanguageStore(),
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final code = Localizations.localeOf(context).languageCode;
  final language = const {'ar', 'tr'}.contains(code) ? code : 'en';
  final languages = await languageStore.load() ?? defaultOcrLanguages(language);
  if (!context.mounted) return;
  final controller = AssistantController(
    api: api,
    texts: texts ?? StorageDocumentTextProvider(storage: storage),
    interfaceLanguage: language,
    languages: languages,
  );
  Future<Document?> pick(BuildContext screenContext) async {
    final candidates = [
      for (final d in await storage.documents.list())
        if (canReadText(d)) d,
    ];
    if (!screenContext.mounted) return null;
    final l10n = AppLocalizations.of(screenContext);
    final chosen = await showPdfPickerSheet(
      screenContext,
      candidates: candidates,
      room: 1,
      single: true,
      title: l10n.assistantPickerTitle,
      emptyMessage: l10n.assistantPickerEmpty,
    );
    return chosen == null || chosen.isEmpty ? null : chosen.first;
  }

  try {
    await Navigator.of(context).push<void>(
      DoxoraRoutes.rise<void>(
        (_) => AssistantScreen(
          controller: controller,
          pickDocument: pick,
          serverStore: serverStore,
        ),
      ),
    );
  } finally {
    controller.dispose();
  }
}

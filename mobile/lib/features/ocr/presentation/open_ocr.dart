import 'dart:async';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/tesseract_engine.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/ocr/data/file_ocr_page_sources.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/data/ocr_text_exporter.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/presentation/ocr_controller.dart';
import 'package:document_app/features/ocr/presentation/ocr_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/pdf_picker_sheet.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the text of [document] can be read: a PDF, a picture, or a scan.
bool canReadText(Document document) =>
    document.source == DocumentSource.scan ||
    document.kind == DocumentKind.pdf ||
    document.kind == DocumentKind.image;

/// The languages offered the first time: the ones the interface speaks, with
/// English, because a document often mixes them. It is only a starting point;
/// the person chooses, and the choice is kept.
Set<OcrLanguage> defaultOcrLanguages(String interfaceLanguage) =>
    switch (interfaceLanguage) {
      'ar' => {OcrLanguage.arabic, OcrLanguage.english},
      'tr' => {OcrLanguage.turkish, OcrLanguage.english},
      _ => {OcrLanguage.english},
    };

/// The Extract text tool (roadmap P9-T4b): asks which document of the library
/// to read (a PDF, a picture or a scan; not one in the trash, not a kind that has
/// no pictures to read), then opens its text screen. The document is only read.
/// Nothing opens if the sheet is closed.
Future<void> pickAndOpenOcr(
  BuildContext context, {
  required DocumentLibrary library,
  OcrEngine engine = const TesseractEngine(),
  OcrPageSourceFactory? sources,
  OcrLanguageStore languageStore = const PreferencesOcrLanguageStore(),
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final candidates = [
    for (final d in await storage.documents.list())
      if (canReadText(d)) d,
  ];
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final chosen = await showPdfPickerSheet(
    context,
    candidates: candidates,
    room: 1,
    single: true,
    title: l10n.ocrPickerTitle,
    emptyMessage: l10n.ocrPickerEmpty,
  );
  if (chosen == null || chosen.isEmpty || !context.mounted) return;
  await openOcr(
    context,
    library: library,
    document: chosen.first,
    engine: engine,
    sources: sources,
    languageStore: languageStore,
  );
}

/// Opens the text screen of [document], at [page] (from 1) with [query] found
/// and marked when they are given (a search result). [onOpenDocument] opens the
/// document itself from the screen's menu.
///
/// The seams ([engine], [sources], [languageStore]) are for tests; the app
/// uses Tesseract on the device, the stored files, and `shared_preferences`.
Future<void> openOcr(
  BuildContext context, {
  required DocumentLibrary library,
  required Document document,
  int page = 1,
  String query = '',
  VoidCallback? onOpenDocument,
  OcrEngine engine = const TesseractEngine(),
  OcrPageSourceFactory? sources,
  OcrLanguageStore languageStore = const PreferencesOcrLanguageStore(),
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final controller = OcrController(
    document: document,
    engine: engine,
    sources: sources ?? StorageOcrPageSources(storage),
    texts: storage.ocrText,
    documents: storage.documents,
    languageStore: languageStore,
    defaultLanguages: defaultOcrLanguages(
      Localizations.localeOf(context).languageCode,
    ),
    initialPage: page,
    initialQuery: query,
  );
  final exporter = OcrTextExporter(storage: storage.storage);
  try {
    unawaited(controller.load());
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OcrScreen(
          controller: controller,
          exporter: exporter,
          onOpenDocument: onOpenDocument,
        ),
      ),
    );
  } finally {
    controller.dispose();
  }
}

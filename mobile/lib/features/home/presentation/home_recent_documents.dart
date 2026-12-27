import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/data/file_picker_document_picker.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/documents/presentation/document_thumbnail_view.dart';
import 'package:document_app/features/documents/presentation/import_summary.dart';
import 'package:document_app/features/home/presentation/recent_documents_strip.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The Recent section of Home, from the documents that are really in the
/// library: the ones opened or added last, newest first. With none, it says so
/// and offers to import one. It shows nothing made up, and never changes a file
/// or a record.
class HomeRecentDocuments extends StatefulWidget {
  const HomeRecentDocuments({
    super.key,
    required this.library,
    required this.onOpen,
    this.picker = const FilePickerDocumentPicker(),
    this.limit = 8,
  });

  final DocumentLibrary library;

  /// Opens a document of the strip.
  final void Function(Document document) onOpen;

  /// What the import of the empty state chooses files with.
  final DocumentPicker picker;

  /// The most documents shown.
  final int limit;

  @override
  State<HomeRecentDocuments> createState() => _HomeRecentDocumentsState();
}

class _HomeRecentDocumentsState extends State<HomeRecentDocuments> {
  StreamSubscription<List<Document>>? _subscription;
  DocumentStorage? _watching;
  List<Document>? _documents;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    widget.library.addListener(_onLibrary);
    _onLibrary();
  }

  @override
  void dispose() {
    widget.library.removeListener(_onLibrary);
    _subscription?.cancel();
    super.dispose();
  }

  void _onLibrary() {
    final storage = widget.library.storage;
    if (storage == null || identical(storage, _watching)) return;
    _subscription?.cancel();
    _watching = storage;
    _subscription = storage.documents.watch().listen(
      (documents) {
        if (!mounted) return;
        setState(() => _documents = _newestFirst(documents));
      },
      onError: (Object _) {
        if (mounted) setState(() => _documents = const []);
      },
    );
  }

  List<Document> _newestFirst(List<Document> all) {
    DateTime seen(Document d) => d.lastOpenedAt ?? d.createdAt;
    final sorted = [...all]..sort((a, b) => seen(b).compareTo(seen(a)));
    return sorted.take(widget.limit).toList();
  }

  File? _imageOf(Document document) {
    final storage = widget.library.storage?.storage;
    if (storage == null || document.kind != DocumentKind.image) return null;
    return storage.resolve(document.thumbnailPath ?? document.relativePath);
  }

  Future<void> _import() async {
    final storage = widget.library.storage;
    if (storage == null || _importing) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _importing = true);
    try {
      final chosen = await widget.picker.pickDocuments();
      if (chosen.isEmpty) return;
      final report = await storage.importer.importAll(chosen);
      if (mounted) {
        showDoxoraSnackbar(context, message: importSummary(l10n, report));
      }
    } catch (_) {
      if (mounted) {
        showDoxoraSnackbar(context, message: l10n.filesActionFailed);
      }
    } finally {
      try {
        await widget.picker.releaseTemporaryFiles();
      } catch (_) {}
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final documents = _documents;
    // Still opening: nothing yet (the screen does not jump when it arrives).
    if (documents == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    if (documents.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
        child: DoxoraEmptyState(
          icon: DoxoraIcons.file,
          title: l10n.filesEmptyTitle,
          message: l10n.filesEmptyImportMessage,
          actionLabel: l10n.filesImport,
          onAction: _importing ? null : _import,
        ),
      );
    }
    return RecentDocumentsStrip(
      documents: [
        for (final d in documents)
          RecentDocument(
            preview: DocumentPreviewView(document: d, imageFile: _imageOf(d)),
            title: d.title,
            pages: d.pageCount != null
                ? l10n.pagesCount(d.pageCount!)
                : formatLabel(d),
            date: formatDocumentDate(context, d.lastOpenedAt ?? d.createdAt),
            onPressed: () => widget.onOpen(d),
          ),
      ],
    );
  }
}

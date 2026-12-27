import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_search_field.dart';
import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_reveal.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/layout/screen_title_bar.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/pdf_tools/data/channel_device_resources.dart';
import 'package:document_app/features/pdf_tools/data/pdfrx_page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/open_merge.dart';
import 'package:document_app/features/pdf_tools/presentation/open_compress.dart';
import 'package:document_app/features/pdf_tools/presentation/open_extract.dart';
import 'package:document_app/features/pdf_tools/presentation/open_reorder.dart';
import 'package:document_app/features/pdf_tools/presentation/open_rotate.dart';
import 'package:document_app/features/pdf_tools/presentation/open_split.dart';
import 'package:document_app/features/pdf_tools/presentation/compress_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/extract_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/reorder_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/split_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/documents/presentation/open_trash.dart';
import 'package:document_app/features/ocr/presentation/open_ocr.dart';
import 'package:document_app/features/pdf_viewer/presentation/open_pdf_viewer.dart';
import 'package:document_app/features/scanner/presentation/scan_pages_screen.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/documents/presentation/document_grid_card.dart';
import 'package:document_app/features/documents/presentation/document_thumbnail_view.dart';
import 'package:document_app/features/documents/presentation/files_controller.dart';
import 'package:document_app/features/documents/presentation/files_sheets.dart';
import 'package:document_app/features/documents/presentation/import_summary.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The Files tab: the documents of the library as they are in the database,
/// as a list or a grid, with a search by name, a filter by category, an order,
/// selection, and rename, share and delete (with undo) for each document or for
/// several. A button brings documents in from the phone.
///
/// Opening a document, to read it, is not built yet, and pressing one says so.
/// The state and the work are the [FilesController]'s; this class is only how
/// it looks and where a press goes. The tab keeps its state (search text,
/// category, order, layout, selection) while another tab is shown.
class FilesScreen extends StatefulWidget {
  const FilesScreen({
    super.key,
    required this.library,
    required this.onSettings,
    this.picker,
    this.sharer,
    this.editorProcessor,
    this.pdfOpener = const PdfrxOpener(),
    this.pdfView = const PdfrxReadingView(),
    this.pageAssembler,
    this.deviceResources,
  });

  final DocumentLibrary library;
  final VoidCallback onSettings;

  /// For tests: what chooses files. By default the picker of the system.
  final DocumentPicker? picker;

  /// For tests: what shares. By default the share sheet of the system.
  final DocumentSharer? sharer;

  /// For tests: the image engine the editor opens a scan with.
  final ImageProcessor? editorProcessor;

  /// For tests: what opens a PDF and what draws its pages (PDFium by default).
  final PdfOpener pdfOpener;
  final PdfReadingView pdfView;

  /// For tests: what puts the pages of PDFs together and what reads the free
  /// space and memory of the phone for a merge (PDFium and Android by default).
  final PdfPageAssembler? pageAssembler;
  final DeviceResources? deviceResources;

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  /// Which documents have come in already: a list plays its entrance once.
  final DoxoraEntranceLedger _entrance = DoxoraEntranceLedger();
  FilesView? _shownView;

  late final FilesController _controller = FilesController(
    library: widget.library,
    picker: widget.picker,
    sharer: widget.sharer,
  );
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    _controller.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  void _say(String message, {String? actionLabel, VoidCallback? onAction}) {
    showDoxoraSnackbar(
      context,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void _failed() => _say(_l10n.filesActionFailed);

  // What a press does.

  void _open(Document document) {
    final found = _controller.contentMatchOf(document.id);
    if (_controller.selecting) {
      _controller.toggleSelection(document.id);
    } else if (found != null) {
      // A result of the search in the text: show the text at that page, with
      // the words marked. The document itself is a menu away.
      _openText(document, page: found.pageNumber, query: _controller.query);
    } else if (document.source == DocumentSource.scan) {
      // A scan opens in the editor, with the edits it was given; there is no PDF
      // to show yet. Its original photos are in the page's menu.
      openDocumentEditor(
        context,
        library: widget.library,
        documentId: document.id,
        processor: widget.editorProcessor ?? const DartImageProcessor(),
      );
    } else if (document.kind == DocumentKind.pdf) {
      _viewPdf(document);
    } else {
      _say(_l10n.filesPreviewNotAvailable);
    }
  }

  Future<void> _openText(
    Document document, {
    int page = 1,
    String query = '',
  }) => openOcr(
    context,
    library: widget.library,
    document: document,
    page: page,
    query: query,
    onOpenDocument: () => _openDocument(document),
  );

  /// Opens the document itself, ignoring any search in its text.
  void _openDocument(Document document) {
    if (document.source == DocumentSource.scan) {
      openDocumentEditor(
        context,
        library: widget.library,
        documentId: document.id,
        processor: widget.editorProcessor ?? const DartImageProcessor(),
      );
    } else if (document.kind == DocumentKind.pdf) {
      _viewPdf(document);
    } else {
      _say(_l10n.filesPreviewNotAvailable);
    }
  }

  void _viewPdf(Document document) => openPdfViewer(
    context,
    library: widget.library,
    document: document,
    opener: widget.pdfOpener,
    view: widget.pdfView,
    sharer: widget.sharer,
  );

  Future<void> _import() async {
    try {
      final report = await _controller.importDocuments();
      if (!mounted || report == null) return;
      _say(_importSummary(report));
    } catch (_) {
      if (mounted) _failed();
    }
  }

  String _importSummary(ImportReport report) => importSummary(_l10n, report);

  Future<void> _share(List<Document> documents) async {
    try {
      await _controller.share(documents);
      _controller.clearSelection();
    } catch (_) {
      if (mounted) _failed();
    }
  }

  Future<void> _rename(Document document) async {
    final name = await showRenameSheet(context, document);
    if (name == null || !mounted) return;
    try {
      await _controller.rename(document.id, name);
      _controller.clearSelection();
    } catch (_) {
      if (mounted) _failed();
    }
  }

  Future<void> _delete(List<Document> documents) async {
    try {
      final deleted = await _controller.delete(documents.map((d) => d.id));
      if (!mounted || deleted.isEmpty) return;
      _say(
        _l10n.filesDeleted(deleted.length),
        actionLabel: _l10n.filesUndo,
        onAction: () => _controller.restore(deleted).catchError((Object _) {
          if (mounted) _failed();
        }),
      );
    } catch (_) {
      if (mounted) _failed();
    }
  }

  Future<void> _more(Document document) async {
    final l10n = _l10n;
    final action = await showActionsSheet<_DocumentAction>(
      context,
      title: document.title,
      actions: [
        // A scan with no PDF has no file to send.
        if (!document.isScanWithoutPdf)
          SheetAction(
            _DocumentAction.share,
            l10n.filesActionShare,
            DoxoraIcons.share,
          ),
        // A scan opens in the editor; its PDF, once it has one, is a menu away.
        if (document.source == DocumentSource.scan &&
            !document.isScanWithoutPdf)
          SheetAction(
            _DocumentAction.viewPdf,
            l10n.filesActionViewPdf,
            DoxoraIcons.file,
          ),
        if (document.source == DocumentSource.scan)
          SheetAction(
            _DocumentAction.originals,
            l10n.pagesOriginals,
            DoxoraIcons.image,
          ),
        if (canReadText(document))
          SheetAction(
            _DocumentAction.extractText,
            l10n.ocrActionExtractText,
            DoxoraIcons.ocr,
          ),
        if (SplitController.isSplittable(document))
          SheetAction(
            _DocumentAction.split,
            l10n.splitFilesAction,
            DoxoraIcons.split,
          ),
        if (RotateController.isRotatable(document))
          SheetAction(
            _DocumentAction.rotate,
            l10n.rotateFilesAction,
            DoxoraIcons.rotate,
          ),
        if (ReorderController.isReorderable(document))
          SheetAction(
            _DocumentAction.reorder,
            l10n.reorderFilesAction,
            DoxoraIcons.drag,
          ),
        if (ExtractController.isUsable(document))
          SheetAction(
            _DocumentAction.extract,
            l10n.extractFilesAction,
            DoxoraIcons.extract,
          ),
        if (CompressController.isUsable(document))
          SheetAction(
            _DocumentAction.compress,
            l10n.toolsRowCompress,
            DoxoraIcons.compress,
          ),
        SheetAction(
          _DocumentAction.rename,
          l10n.filesActionRename,
          DoxoraIcons.edit,
        ),
        SheetAction(
          _DocumentAction.delete,
          l10n.filesActionDelete,
          DoxoraIcons.trash,
          destructive: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _DocumentAction.share:
        await _share([document]);
      case _DocumentAction.extractText:
        await _openText(document);
      case _DocumentAction.split:
        await _split(document);
      case _DocumentAction.rotate:
        await _rotate(document);
      case _DocumentAction.reorder:
        await _reorder(document);
      case _DocumentAction.extract:
        await _extract(document);
      case _DocumentAction.compress:
        await _compress(document);
      case _DocumentAction.rename:
        await _rename(document);
      case _DocumentAction.delete:
        await _delete([document]);
      case _DocumentAction.viewPdf:
        _viewPdf(document);
      case _DocumentAction.originals:
        await openScanPages(
          context,
          library: widget.library,
          document: document,
        );
    }
  }

  /// Opens the merge with the selected PDFs, in the order they were selected.
  Future<void> _merge() async {
    final documents = _controller.selectedInOrder;
    if (documents.length > MergeLimits.maxFiles) {
      _say(_l10n.mergeLimit(MergeLimits.maxFiles));
      return;
    }
    await openMerge(
      context,
      library: widget.library,
      initial: documents,
      opener: widget.pdfOpener,
      view: widget.pdfView,
      sharer: widget.sharer,
      assembler: widget.pageAssembler ?? const PdfrxPageAssembler(),
      resources: widget.deviceResources ?? const ChannelDeviceResources(),
    );
    if (mounted) _controller.clearSelection();
  }

  /// Opens the split with [document] chosen.
  Future<void> _split(Document document) => openSplit(
    context,
    library: widget.library,
    initial: document,
    opener: widget.pdfOpener,
    assembler: widget.pageAssembler ?? const PdfrxPageAssembler(),
    resources: widget.deviceResources ?? const ChannelDeviceResources(),
  );

  /// Opens the compress tool with [document] chosen.
  Future<void> _compress(Document document) => openCompress(
    context,
    library: widget.library,
    initial: document,
    opener: widget.pdfOpener,
    view: widget.pdfView,
    sharer: widget.sharer,
    assembler: widget.pageAssembler ?? const PdfrxPageAssembler(),
    resources: widget.deviceResources ?? const ChannelDeviceResources(),
  );

  /// Opens the extract or delete tool with [document] chosen.
  Future<void> _extract(Document document) => openExtract(
    context,
    library: widget.library,
    initial: document,
    opener: widget.pdfOpener,
    view: widget.pdfView,
    sharer: widget.sharer,
    assembler: widget.pageAssembler ?? const PdfrxPageAssembler(),
    resources: widget.deviceResources ?? const ChannelDeviceResources(),
  );

  /// Opens the reorder tool with [document] chosen.
  Future<void> _reorder(Document document) => openReorder(
    context,
    library: widget.library,
    initial: document,
    opener: widget.pdfOpener,
    view: widget.pdfView,
    sharer: widget.sharer,
    assembler: widget.pageAssembler ?? const PdfrxPageAssembler(),
    resources: widget.deviceResources ?? const ChannelDeviceResources(),
  );

  /// Opens the rotate tool with [document] chosen.
  Future<void> _rotate(Document document) => openRotate(
    context,
    library: widget.library,
    initial: document,
    opener: widget.pdfOpener,
    view: widget.pdfView,
    sharer: widget.sharer,
    assembler: widget.pageAssembler ?? const PdfrxPageAssembler(),
    resources: widget.deviceResources ?? const ChannelDeviceResources(),
  );

  Future<void> _moreOfSelection() async {
    final l10n = _l10n;
    final single = _controller.selectedCount == 1;
    final action = await showActionsSheet<_SelectionAction>(
      context,
      title: l10n.filesSelectedCount(_controller.selectedCount),
      actions: [
        if (!_controller.allVisibleSelected)
          SheetAction(
            _SelectionAction.selectAll,
            l10n.filesSelectAll,
            DoxoraIcons.checkCircle,
          ),
        if (_controller.selectedCount >= 2 &&
            _controller.selectedDocuments.every(MergeController.isMergeable))
          SheetAction(
            _SelectionAction.merge,
            l10n.mergeFilesAction,
            DoxoraIcons.merge,
          ),
        if (single &&
            SplitController.isSplittable(_controller.selectedDocuments.single))
          SheetAction(
            _SelectionAction.split,
            l10n.splitFilesAction,
            DoxoraIcons.split,
          ),
        if (single &&
            RotateController.isRotatable(_controller.selectedDocuments.single))
          SheetAction(
            _SelectionAction.rotate,
            l10n.rotateFilesAction,
            DoxoraIcons.rotate,
          ),
        if (single &&
            ReorderController.isReorderable(
              _controller.selectedDocuments.single,
            ))
          SheetAction(
            _SelectionAction.reorder,
            l10n.reorderFilesAction,
            DoxoraIcons.drag,
          ),
        if (single &&
            ExtractController.isUsable(_controller.selectedDocuments.single))
          SheetAction(
            _SelectionAction.extract,
            l10n.extractFilesAction,
            DoxoraIcons.extract,
          ),
        if (single &&
            CompressController.isUsable(_controller.selectedDocuments.single))
          SheetAction(
            _SelectionAction.compress,
            l10n.toolsRowCompress,
            DoxoraIcons.compress,
          ),
        if (single)
          SheetAction(
            _SelectionAction.rename,
            l10n.filesActionRename,
            DoxoraIcons.edit,
          ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _SelectionAction.selectAll:
        _controller.selectAllVisible();
      case _SelectionAction.rename:
        await _rename(_controller.selectedDocuments.single);
      case _SelectionAction.merge:
        await _merge();
      case _SelectionAction.split:
        final document = _controller.selectedDocuments.single;
        await _split(document);
        if (mounted) _controller.clearSelection();
      case _SelectionAction.rotate:
        final document = _controller.selectedDocuments.single;
        await _rotate(document);
        if (mounted) _controller.clearSelection();
      case _SelectionAction.reorder:
        final document = _controller.selectedDocuments.single;
        await _reorder(document);
        if (mounted) _controller.clearSelection();
      case _SelectionAction.extract:
        final document = _controller.selectedDocuments.single;
        await _extract(document);
        if (mounted) _controller.clearSelection();
      case _SelectionAction.compress:
        final document = _controller.selectedDocuments.single;
        await _compress(document);
        if (mounted) _controller.clearSelection();
    }
  }

  Future<void> _chooseSort() async {
    final chosen = await showSortSheet(context, _controller.sort);
    if (chosen != null) _controller.setSort(chosen);
  }

  // The screen.
  //
  // The selection bar and the import progress stay at the top; everything else,
  // the title, the search, the chips and the documents, is one scrolling page, so
  // that on a small screen with large text nothing is cut off.

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final c = _controller;
        final ready = c.status == FilesStatus.ready;
        // Back leaves selecting first, but only while this tab is the one shown.
        final shown = TickerMode.valuesOf(context).enabled;
        return PopScope(
          canPop: !(c.selecting && shown),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) c.clearSelection();
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DoxoraReveal(
                child: c.selecting
                    ? _SelectionBar(
                        count: c.selectedCount,
                        onClose: c.clearSelection,
                        onShare:
                            c.selectedDocuments.any((d) => d.isScanWithoutPdf)
                            ? null
                            : () => _share(c.selectedDocuments),
                        onDelete: () => _delete(c.selectedDocuments),
                        onMore: _moreOfSelection,
                      )
                    : null,
              ),
              DoxoraReveal(
                child: c.importing
                    ? _ImportProgressLine(progress: c.importProgress!)
                    : null,
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!c.selecting)
                            ScreenTitleBar(
                              title: l10n.navFiles,
                              actions: [
                                DoxoraIconButton(
                                  icon: DoxoraIcons.plus,
                                  semanticLabel: l10n.filesImport,
                                  onPressed: ready && !c.importing
                                      ? _import
                                      : null,
                                ),
                                DoxoraIconButton(
                                  icon: c.view == FilesView.grid
                                      ? DoxoraIcons.list
                                      : DoxoraIcons.grid,
                                  semanticLabel: c.view == FilesView.grid
                                      ? l10n.filesViewAsList
                                      : l10n.filesViewAsGrid,
                                  onPressed: () => c.setView(
                                    c.view == FilesView.grid
                                        ? FilesView.list
                                        : FilesView.grid,
                                  ),
                                ),
                                DoxoraIconButton(
                                  icon: DoxoraIcons.trash,
                                  semanticLabel: l10n.filesOpenTrash,
                                  onPressed: ready
                                      ? () => openTrash(
                                          context,
                                          library: widget.library,
                                        )
                                      : null,
                                ),
                                DoxoraIconButton(
                                  icon: DoxoraIcons.gear,
                                  semanticLabel: l10n.settingsTitle,
                                  onPressed: widget.onSettings,
                                ),
                              ],
                            ),
                          if (c.status != FilesStatus.failed) ...[
                            const SizedBox(height: DoxoraSpacing.s2),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: DoxoraSizes.gutter,
                              ),
                              child: DoxoraSearchField(
                                controller: _search,
                                hint: l10n.filesSearchHint,
                                clearLabel: l10n.filesSearchClear,
                                onChanged: c.setQuery,
                                onCleared: () => c.setQuery(''),
                              ),
                            ),
                          ],
                          if (ready && !c.isLibraryEmpty) ...[
                            _CategoryChips(controller: c),
                            _CountAndSort(
                              count: c.visible.length,
                              sort: c.sort,
                              onSort: _chooseSort,
                            ),
                          ],
                        ],
                      ),
                    ),
                    ..._content(context, c),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// What is below the search: the documents, or what says there are none.
  List<Widget> _content(BuildContext context, FilesController c) {
    final l10n = _l10n;
    switch (c.status) {
      case FilesStatus.loading:
        _entrance.reset();
        return [
          SliverToBoxAdapter(
            child: DoxoraSkeletonList(semanticLabel: l10n.filesLoadingLabel),
          ),
        ];
      case FilesStatus.failed:
        _entrance.reset();
        return [
          _statePage(
            DoxoraErrorState(
              title: l10n.filesErrorTitle,
              message: l10n.filesErrorMessage,
              actionLabel: l10n.filesRetry,
              onAction: c.retry,
            ),
          ),
        ];
      case FilesStatus.ready:
        break;
    }
    if (c.isLibraryEmpty) {
      return [
        _statePage(
          c.query.trim().isEmpty
              ? DoxoraEmptyState(
                  icon: DoxoraIcons.folder,
                  title: l10n.filesEmptyTitle,
                  message: l10n.filesEmptyImportMessage,
                  actionLabel: l10n.filesImport,
                  onAction: _import,
                )
              : DoxoraEmptyState(
                  icon: DoxoraIcons.search,
                  title: l10n.filesNoResultsTitle,
                  message: l10n.filesNoResultsMessage,
                ),
        ),
      ];
    }
    if (c.visible.isEmpty) {
      return [
        _statePage(
          DoxoraEmptyState(
            icon: DoxoraIcons.search,
            title: l10n.filesNoResultsTitle,
            message: l10n.filesNoMatchMessage,
            actionLabel: l10n.filesClearFilters,
            onAction: () {
              _search.clear();
              c.clearFilters();
            },
          ),
        ),
      ];
    }
    // A different layout of the same documents comes in again; the same layout
    // only brings in what is new (an import, an undo, a result that returns).
    if (_shownView != c.view) {
      _shownView = c.view;
      _entrance.reset();
    }
    _entrance.begin(present: [for (final d in c.visible) d.id]);
    return c.view == FilesView.grid ? _grid(c) : _list(c);
  }

  /// A state (empty, error) that takes the room left under the search, and at
  /// least enough for its text, so the page scrolls when the room is short.
  Widget _statePage(Widget state) => SliverLayoutBuilder(
    builder: (context, constraints) => SliverToBoxAdapter(
      child: SizedBox(
        height: constraints.remainingPaintExtent < 360
            ? 360
            : constraints.remainingPaintExtent,
        child: state,
      ),
    ),
  );

  List<Widget> _list(FilesController c) {
    final l10n = _l10n;
    final language = Localizations.localeOf(context).languageCode;
    return [
      SliverPadding(
        padding: const EdgeInsets.only(bottom: DoxoraSpacing.s6),
        sliver: SliverList.builder(
          itemCount: c.visible.length,
          itemBuilder: (context, index) {
            final document = c.visible[index];
            final selected = c.isSelected(document.id);
            final found = c.contentMatchOf(document.id);
            final place = _entrance.claim(document.id);
            return DoxoraAppear(
              key: ValueKey(document.id),
              index: place,
              animate: place != null,
              rise: 10,
              child: DoxoraDocumentRow(
                title: document.title,
                snippet: found?.snippet,
                highlights: found?.highlights ?? const [],
                thumbnail: DocumentThumbnailView(
                  document: document,
                  imageFile: c.fileOf(document),
                  selected: selected,
                ),
                meta: [
                  if (found != null) l10n.ocrPage(found.pageNumber),
                  if (document.isScanWithoutPdf)
                    l10n.pagesCount(document.pageCount ?? 0)
                  else ...[
                    formatLabel(document),
                    formatFileSize(document.sizeBytes, l10n, language),
                  ],
                  formatDocumentDate(context, document.updatedAt),
                ],
                selected: selected,
                onTap: () => _open(document),
                onLongPress: () => c.toggleSelection(document.id),
                onMore: c.selecting ? null : () => _more(document),
                moreLabel: l10n.filesMoreOptions,
              ),
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _grid(FilesController c) {
    final language = Localizations.localeOf(context).languageCode;
    return [
      SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.crossAxisExtent / 170).floor().clamp(
            2,
            6,
          );
          final rows = (c.visible.length / columns).ceil();
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              DoxoraSpacing.s2,
              DoxoraSpacing.s1,
              DoxoraSpacing.s2,
              DoxoraSpacing.s6,
            ),
            sliver: SliverList.builder(
              itemCount: rows,
              itemBuilder: (context, row) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < columns; column++)
                    Expanded(
                      child: row * columns + column < c.visible.length
                          ? _card(
                              c,
                              c.visible[row * columns + column],
                              language,
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ];
  }

  Widget _card(FilesController c, Document document, String language) {
    final l10n = _l10n;
    final place = _entrance.claim(document.id);
    return DoxoraAppear(
      key: ValueKey(document.id),
      index: place,
      animate: place != null,
      rise: 10,
      child: DocumentGridCard(
        document: document,
        imageFile: c.fileOf(document),
        sizeText: document.isScanWithoutPdf
            ? l10n.pagesCount(document.pageCount ?? 0)
            : formatFileSize(document.sizeBytes, l10n, language),
        dateText: formatDocumentDate(context, document.updatedAt),
        moreLabel: l10n.filesMoreOptions,
        selected: c.isSelected(document.id),
        onTap: () => _open(document),
        onLongPress: () => c.toggleSelection(document.id),
        onMore: c.selecting ? null : () => _more(document),
      ),
    );
  }
}

enum _DocumentAction {
  share,
  rename,
  delete,
  originals,
  viewPdf,
  extractText,
  split,
  rotate,
  reorder,
  extract,
  compress,
}

enum _SelectionAction {
  selectAll,
  rename,
  merge,
  split,
  rotate,
  reorder,
  extract,
  compress,
}

/// The line above the list while documents are being imported.
class _ImportProgressLine extends StatelessWidget {
  const _ImportProgressLine({required this.progress});

  final ImportProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // While the picker is open nothing is counted yet.
    final starting = progress.fileCount == 0;
    final done = starting
        ? 0.0
        : ((progress.fileIndex - 1) + (progress.fraction ?? 0)) /
              progress.fileCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSizes.gutter,
        DoxoraSpacing.s2,
        DoxoraSizes.gutter,
        0,
      ),
      child: DoxoraProgress(
        value: done,
        label: starting
            ? l10n.filesImport
            : l10n.filesImporting(progress.fileIndex, progress.fileCount),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.controller});

  final FilesController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = controller;
    // The categories that have documents, and the chosen one even when it has
    // just lost its last document, so the person can see why the list is empty.
    final kinds = {...c.availableKinds, ?c.kind}.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: Row(
        children: [
          DoxoraChip(
            label: l10n.filesFilterAll,
            selected: c.kind == null,
            onSelected: (_) => c.setKind(null),
          ),
          for (final kind in kinds) ...[
            const SizedBox(width: DoxoraSizes.chipGap),
            DoxoraChip(
              label: categoryLabel(l10n, kind),
              selected: c.kind == kind,
              onSelected: (on) => c.setKind(on ? kind : null),
            ),
          ],
        ],
      ),
    );
  }
}

/// How many documents are listed, and the order, which opens its sheet.
class _CountAndSort extends StatelessWidget {
  const _CountAndSort({
    required this.count,
    required this.sort,
    required this.onSort,
  });

  final int count;
  final FilesSort sort;
  final VoidCallback onSort;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final label = switch (sort) {
      FilesSort.newest => l10n.filesSortNewest,
      FilesSort.oldest => l10n.filesSortOldest,
      FilesSort.nameAscending => l10n.filesSortNameAsc,
      FilesSort.nameDescending => l10n.filesSortNameDesc,
      FilesSort.largest => l10n.filesSortLargest,
      FilesSort.smallest => l10n.filesSortSmallest,
    };
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: DoxoraSizes.gutterWide,
        end: DoxoraSpacing.s2,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: DoxoraSpacing.s1,
        children: [
          Text(
            l10n.filesCount(count),
            style: styles.caption.copyWith(color: colors.textSecondary),
          ),
          Semantics(
            button: true,
            label: '${l10n.filesSortTitle}: $label',
            excludeSemantics: true,
            onTap: onSort,
            child: InkWell(
              onTap: onSort,
              borderRadius: BorderRadius.circular(DoxoraRadius.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: DoxoraSizes.touchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DoxoraSpacing.s2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DoxoraIcon(
                        DoxoraIcons.sort,
                        size: DoxoraSizes.iconSmall,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: DoxoraSpacing.s2),
                      Flexible(
                        child: Text(
                          label,
                          style: styles.label.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: DoxoraSpacing.s1),
                      DoxoraIcon(
                        DoxoraIcons.chevDown,
                        size: DoxoraSizes.iconSmall,
                        color: colors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The bar that replaces the title while documents are selected: how many, and
/// what can be done with them.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.onClose,
    required this.onShare,
    required this.onDelete,
    required this.onMore,
  });

  final int count;
  final VoidCallback onClose;

  /// Null when something selected cannot be sent (a scan without a PDF): the
  /// button is then left out.
  final VoidCallback? onShare;
  final VoidCallback onDelete;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Container(
      color: colors.brandPrimaryContainer,
      constraints: const BoxConstraints(minHeight: DoxoraSizes.appBar),
      padding: const EdgeInsetsDirectional.only(
        start: DoxoraSpacing.s2,
        end: DoxoraSpacing.s2,
      ),
      child: Row(
        children: [
          DoxoraIconButton(
            icon: DoxoraIcons.close,
            semanticLabel: l10n.filesCancelSelection,
            onPressed: onClose,
          ),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                l10n.filesSelectedCount(count),
                style: styles.headline.copyWith(
                  color: colors.brandOnPrimaryContainer,
                ),
              ),
            ),
          ),
          if (onShare != null)
            DoxoraIconButton(
              icon: DoxoraIcons.share,
              semanticLabel: l10n.filesActionShare,
              onPressed: onShare,
            ),
          DoxoraIconButton(
            icon: DoxoraIcons.trash,
            semanticLabel: l10n.filesActionDelete,
            onPressed: onDelete,
          ),
          DoxoraIconButton(
            icon: DoxoraIcons.more,
            semanticLabel: l10n.filesMoreOptions,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

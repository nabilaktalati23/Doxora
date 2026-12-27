import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_highlighted_text.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_search_field.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/text_layout.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:document_app/features/documents/presentation/files_sheets.dart';
import 'package:document_app/features/ocr/data/ocr_text_exporter.dart';
import 'package:document_app/features/ocr/presentation/ocr_controller.dart';
import 'package:document_app/features/ocr/presentation/ocr_edit_screen.dart';
import 'package:document_app/features/ocr/presentation/organised_page_view.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The text of one document: choose the languages and read it, follow the
/// reading, then see it page by page, organised (headings, lists, tables) or as
/// the engine read it, correct it by hand, find words in it, copy it and send it
/// as a text file (roadmap P9-T4, T5, T8, and P9B).
class OcrScreen extends StatefulWidget {
  const OcrScreen({
    super.key,
    required this.controller,
    required this.exporter,
    this.onOpenDocument,
  });

  final OcrController controller;
  final OcrTextExporter exporter;

  /// Opens the document itself; the menu item is left out when null.
  final VoidCallback? onOpenDocument;

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

enum _Action {
  copyPage,
  copyAll,
  edit,
  restore,
  share,
  shareOriginal,
  openDocument,
  readAgain,
}

class _OcrScreenState extends State<OcrScreen> {
  late final TextEditingController _find = TextEditingController(
    text: widget.controller.query,
  );

  OcrController get _c => widget.controller;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  void _say(String message) => showDoxoraSnackbar(context, message: message);

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _say(_l10n.ocrCopied);
  }

  Future<void> _share({required bool organised}) async {
    try {
      final text = _c.exportText(
        organised: organised,
        pageLabel: _l10n.ocrPage,
      );
      await widget.exporter.share(_c.document.title, text);
    } catch (_) {
      if (mounted) _say(_l10n.filesActionFailed);
    }
  }

  /// Opens the page where the text of the page being shown is corrected, and
  /// keeps what comes back.
  Future<void> _edit() async {
    final index = _c.pageIndex;
    final page = _c.pages[index];
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => OcrEditScreen(
          pageNumber: page.pageNumber,
          initialText: _c.organisedTextOf(index),
        ),
      ),
    );
    if (result == null || !mounted) return;
    final saved = await _c.saveEdit(index, result);
    if (mounted) _say(saved ? _l10n.ocrEditSaved : _l10n.filesActionFailed);
  }

  Future<void> _restore() async {
    final restored = await _c.restoreOrganised(_c.pageIndex);
    if (mounted) {
      _say(restored ? _l10n.ocrEditRestored : _l10n.filesActionFailed);
    }
  }

  /// A new read replaces the text of every page, and with it what the person
  /// corrected by hand: that is asked first.
  Future<void> _readAgain() async {
    if (_c.pages.any((p) => p.isEdited)) {
      final l10n = _l10n;
      final yes = await showDoxoraDeleteDialog(
        context,
        title: l10n.ocrReadAgainEditedTitle,
        message: l10n.ocrReadAgainEditedMessage,
        confirmLabel: l10n.ocrReadAgain,
        cancelLabel: l10n.actionCancel,
      );
      if (!yes || !mounted) return;
    }
    _c.readAgain();
  }

  Future<void> _menu() async {
    final l10n = _l10n;
    final organised = _c.view == OcrTextView.organised;
    final edited = _c.pages[_c.pageIndex].isEdited;
    final action = await showActionsSheet<_Action>(
      context,
      title: _c.document.title,
      actions: [
        SheetAction(_Action.copyPage, l10n.ocrCopyPage, DoxoraIcons.copy),
        SheetAction(_Action.copyAll, l10n.ocrCopyAll, DoxoraIcons.copy),
        if (organised)
          SheetAction(_Action.edit, l10n.ocrEditPage, DoxoraIcons.edit),
        if (organised && edited)
          SheetAction(_Action.restore, l10n.ocrEditReset, DoxoraIcons.ocr),
        SheetAction(_Action.share, l10n.ocrShareText, DoxoraIcons.share),
        SheetAction(
          _Action.shareOriginal,
          l10n.ocrShareOriginal,
          DoxoraIcons.share,
        ),
        if (widget.onOpenDocument != null)
          SheetAction(
            _Action.openDocument,
            l10n.ocrOpenDocument,
            DoxoraIcons.file,
          ),
        SheetAction(_Action.readAgain, l10n.ocrReadAgain, DoxoraIcons.ocr),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.copyPage:
        await _copy(_c.shownTextOf(_c.pageIndex));
      case _Action.copyAll:
        await _copy(_c.fullText);
      case _Action.edit:
        await _edit();
      case _Action.restore:
        await _restore();
      case _Action.share:
        await _share(organised: true);
      case _Action.shareOriginal:
        await _share(organised: false);
      case _Action.openDocument:
        widget.onOpenDocument?.call();
      case _Action.readAgain:
        await _readAgain();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return PopScope(
      // A reading in progress is stopped by leaving: nothing is kept.
      canPop: true,
      child: Scaffold(
        backgroundColor: colors.bgCanvas,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _c,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minHeight: DoxoraSizes.appBar,
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: DoxoraSpacing.s2,
                  ),
                  child: Row(
                    children: [
                      DoxoraIconButton(
                        icon: DoxoraIcons.back,
                        semanticLabel: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: DoxoraSpacing.s2),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            _c.document.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: styles.headline.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      if (_c.state == OcrScreenState.done)
                        DoxoraIconButton(
                          icon: DoxoraIcons.more,
                          semanticLabel: _l10n.filesMoreOptions,
                          onPressed: _menu,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: DoxoraStateSwitcher(
                    animateSize: false,
                    child: KeyedSubtree(
                      key: ValueKey<Object>(_c.state),
                      child: _body(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    switch (_c.state) {
      case OcrScreenState.loading:
        return const Center(child: DoxoraSpinner());
      case OcrScreenState.setup:
        return _setup(context);
      case OcrScreenState.running:
        return _running(context);
      case OcrScreenState.failed:
        return _failed(context);
      case OcrScreenState.done:
        return _done(context);
    }
  }

  // Before reading: the languages and the button.

  static const _names = {
    OcrLanguage.arabic: 'العربية',
    OcrLanguage.turkish: 'Türkçe',
    OcrLanguage.english: 'English',
  };

  Widget _setup(BuildContext context) {
    final l10n = _l10n;
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    return ListView(
      padding: const EdgeInsets.all(DoxoraSpacing.s4),
      children: [
        Text(
          l10n.ocrSetupMessage,
          style: styles.body.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: DoxoraSpacing.s4),
        Text(
          l10n.ocrLanguagesLabel,
          style: styles.labelLarge.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        Wrap(
          spacing: DoxoraSpacing.s2,
          children: [
            for (final language in OcrLanguage.values)
              DoxoraChip(
                label: _names[language]!,
                selected: _c.languages.contains(language),
                onSelected: (on) => _c.toggleLanguage(language, on),
              ),
          ],
        ),
        if (_c.languages.contains(OcrLanguage.arabic))
          Padding(
            padding: const EdgeInsets.only(top: DoxoraSpacing.s3),
            child: DoxoraBanner(title: l10n.ocrArabicBeta),
          ),
        const SizedBox(height: DoxoraSpacing.s5),
        DoxoraButton(
          label: l10n.ocrReadButton,
          icon: DoxoraIcons.ocr,
          expand: true,
          onPressed: _c.start,
        ),
      ],
    );
  }

  // While reading.

  Widget _running(BuildContext context) {
    final l10n = _l10n;
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final total = _c.totalPages;
    return Padding(
      padding: const EdgeInsets.all(DoxoraSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DoxoraProgress(
            value: total == 0 ? 0 : _c.donePages / total,
            label: _c.cancelling
                ? l10n.ocrStopping
                : total == 0
                ? l10n.ocrPreparing
                : l10n.ocrReadingPage(
                    (_c.donePages + 1).clamp(1, total),
                    total,
                  ),
            cancelLabel: _c.cancelling ? null : l10n.actionCancel,
            onCancel: _c.cancelling ? null : _c.cancel,
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Text(
            l10n.ocrKeepOpenNote,
            style: styles.bodySmall.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  // After a failure.

  Widget _failed(BuildContext context) {
    final l10n = _l10n;
    final message = switch (_c.failure) {
      OcrFailure.unsupported => l10n.ocrErrorUnsupported,
      OcrFailure.passwordProtected => l10n.ocrErrorPassword,
      OcrFailure.unreadable => l10n.ocrErrorUnreadable,
      _ => l10n.ocrErrorEngine,
    };
    final retry = _c.failure == OcrFailure.engine;
    return DoxoraErrorState(
      title: message,
      actionLabel: retry ? l10n.filesRetry : null,
      onAction: retry ? _c.start : null,
    );
  }

  // The text.

  Widget _done(BuildContext context) {
    final l10n = _l10n;
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final index = _c.pageIndex;
    final page = _c.pages[index];
    final highlights = _c.pageHighlights;
    final organised = _c.view == OcrTextView.organised;
    // The structure is drawn for a page read with its layout and not corrected;
    // otherwise the text is shown as paragraphs.
    final structured = organised && !page.isEdited
        ? _c.structuredOf(index)
        : null;
    final drawStructure = structured != null && !structured.isEmpty;
    final paragraphs = drawStructure
        ? const <OcrParagraph>[]
        : splitParagraphs(_c.shownTextOf(index));
    final hasQuery = _c.query.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DoxoraSpacing.s4),
          child: DoxoraSearchField(
            hint: l10n.ocrFindHint,
            clearLabel: l10n.ocrFindClear,
            controller: _find,
            onChanged: _c.setQuery,
            onCleared: () => _c.setQuery(''),
          ),
        ),
        if (hasQuery)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DoxoraSpacing.s4,
              vertical: DoxoraSpacing.s1,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _c.finds.isEmpty
                        ? l10n.ocrFindNone
                        : l10n.ocrFindCount(_c.findIndex + 1, _c.finds.length),
                    style: styles.label.copyWith(color: colors.textSecondary),
                  ),
                ),
                DoxoraIconButton(
                  small: true,
                  icon: DoxoraIcons.back,
                  semanticLabel: l10n.ocrFindPrevious,
                  onPressed: _c.finds.isEmpty ? null : _c.previousFind,
                ),
                DoxoraIconButton(
                  small: true,
                  icon: DoxoraIcons.chev,
                  semanticLabel: l10n.ocrFindNext,
                  onPressed: _c.finds.isEmpty ? null : _c.nextFind,
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DoxoraSpacing.s4,
            vertical: DoxoraSpacing.s1,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: l10n.ocrViewLabel,
                  container: true,
                  child: DoxoraSegmentedControl<OcrTextView>(
                    segments: [
                      DoxoraSegment(
                        value: OcrTextView.organised,
                        label: l10n.ocrViewOrganised,
                      ),
                      DoxoraSegment(
                        value: OcrTextView.original,
                        label: l10n.ocrViewOriginal,
                      ),
                    ],
                    selected: _c.view,
                    onChanged: _c.setView,
                  ),
                ),
              ),
              if (organised) ...[
                const SizedBox(width: DoxoraSpacing.s2),
                DoxoraIconButton(
                  icon: DoxoraIcons.edit,
                  semanticLabel: l10n.ocrEditPage,
                  onPressed: _edit,
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: PageStorageKey<String>('${_c.pageIndex}-${_c.view.name}'),
            padding: const EdgeInsets.all(DoxoraSpacing.s4),
            children: [
              if (organised && page.isEdited)
                Padding(
                  padding: const EdgeInsets.only(bottom: DoxoraSpacing.s3),
                  child: Wrap(
                    spacing: DoxoraSpacing.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DoxoraChip(
                        label: l10n.ocrEdited,
                        selected: true,
                        onSelected: null,
                      ),
                      DoxoraButton(
                        label: l10n.ocrEditReset,
                        kind: DoxoraButtonKind.text,
                        size: DoxoraButtonSize.small,
                        onPressed: _restore,
                      ),
                    ],
                  ),
                ),
              if (organised &&
                  !page.isEdited &&
                  page.layout == null &&
                  page.text.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: DoxoraSpacing.s3),
                  child: DoxoraBanner(title: l10n.ocrNoLayoutNote),
                ),
              if (drawStructure)
                OrganisedPageView(
                  page: structured,
                  terms: searchTerms(_c.query),
                ),
              if (!drawStructure && paragraphs.isEmpty)
                Text(
                  l10n.ocrNoTextOnPage,
                  style: styles.body.copyWith(color: colors.textSecondary),
                ),
              for (final p in paragraphs)
                Padding(
                  padding: const EdgeInsets.only(bottom: DoxoraSpacing.s3),
                  child: Directionality(
                    textDirection: p.direction,
                    child: _paragraph(p, highlights, styles, colors),
                  ),
                ),
            ],
          ),
        ),
        _pager(context),
      ],
    );
  }

  Widget _paragraph(
    OcrParagraph p,
    List<TextRange> highlights,
    DoxoraTextStyles styles,
    DoxoraColorSet colors,
  ) {
    final style = styles.reading.copyWith(color: colors.textPrimary);
    final inside = [
      for (final r in highlights)
        if (r.start >= p.start && r.end <= p.end)
          TextRange(start: r.start - p.start, end: r.end - p.start),
    ];
    if (inside.isEmpty) {
      return SelectableText(p.text, style: style);
    }
    return DoxoraHighlightedText(
      text: p.text,
      highlights: inside,
      style: style,
      overflow: TextOverflow.visible,
    );
  }

  Widget _pager(BuildContext context) {
    final l10n = _l10n;
    final styles = DoxoraTextTheme.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final last = _c.pages.length - 1;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DoxoraSpacing.s2,
        vertical: DoxoraSpacing.s1,
      ),
      decoration: BoxDecoration(
        color: colors.bgCanvas,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          DoxoraIconButton(
            icon: DoxoraIcons.back,
            semanticLabel: l10n.ocrPreviousPage,
            onPressed: _c.pageIndex > 0
                ? () => _c.goToPage(_c.pageIndex - 1)
                : null,
          ),
          Expanded(
            child: Text(
              l10n.ocrPageOfTotal(_c.pageIndex + 1, _c.pages.length),
              textAlign: TextAlign.center,
              style: styles.labelLarge.copyWith(color: colors.textPrimary),
            ),
          ),
          DoxoraIconButton(
            icon: DoxoraIcons.chev,
            semanticLabel: l10n.ocrNextPage,
            onPressed: _c.pageIndex < last
                ? () => _c.goToPage(_c.pageIndex + 1)
                : null,
          ),
        ],
      ),
    );
  }
}

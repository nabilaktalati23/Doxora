import 'dart:async';

import 'package:document_app/core/brand/brand.dart';
import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_success_mark.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/pages_screen.dart';
import 'package:document_app/features/editor/presentation/pixels_image.dart';
import 'package:document_app/features/export/domain/export_models.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/export/presentation/export_controller.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The screen that opens from Done in the editor: the person looks the whole
/// document over, names it, picks the quality and the page size, and only then
/// chooses what to do with it. **Nothing is saved or sent until a button is
/// pressed**, and none of them changes the scan, so Continue editing is always
/// there.
class CompletionScreen extends StatefulWidget {
  const CompletionScreen({
    super.key,
    required this.export,
    required this.editor,
    this.onOpenFile,
  });

  /// The choices and the export.
  final ExportController export;

  /// The editor's state, for the pages' pictures and the preview.
  final DocumentEditorController editor;

  /// Opens the saved PDF in the viewer (Open file); none hides the button.
  final void Function(Document document)? onOpenFile;

  @override
  State<CompletionScreen> createState() => _CompletionScreenState();
}

class _CompletionScreenState extends State<CompletionScreen> {
  ExportController get _e => widget.export;
  late final TextEditingController _name = TextEditingController(text: _e.name);
  bool _touched = false;
  bool _backHint = false;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    _e.addListener(_onChanged);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _e.removeListener(_onChanged);
    _name.dispose();
    super.dispose();
  }

  void _onChanged() {
    final notice = _e.notice;
    if (notice != null) {
      _e.clearNotice();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final l10n = AppLocalizations.of(context);
        showDoxoraSnackbar(
          context,
          message: switch (notice) {
            ExportNotice.cancelled => l10n.exportCancelled,
            ExportNotice.copySaved => l10n.exportCopySaved,
            ExportNotice.copyFailed => l10n.exportCopyFailed,
            ExportNotice.shareFailed => l10n.exportErrorShare,
          },
        );
      });
    }
    // The name was settled by an export (trimmed): show what was used.
    if (_name.text != _e.name && _e.phase == ExportPhase.done) {
      _name.text = _e.name;
    }
  }

  void _preview() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FinalOrderPreview(controller: widget.editor),
      ),
    );
  }

  void _return() => Navigator.of(context).popUntil((route) => route.isFirst);

  void _continue() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_e, widget.editor]),
      builder: (context, _) {
        final running = _e.phase == ExportPhase.running;
        return PopScope(
          canPop: !running,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && running) {
              // Said next to the progress, where Cancel is, not over it.
              setState(() => _backHint = true);
              _hintTimer?.cancel();
              _hintTimer = Timer(const Duration(seconds: 3), () {
                if (mounted) setState(() => _backHint = false);
              });
            }
          },
          child: Scaffold(
            backgroundColor: colors.bgCanvas,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    constraints: const BoxConstraints(
                      minHeight: DoxoraSizes.appBar,
                    ),
                    padding: const EdgeInsetsDirectional.only(
                      start: DoxoraSpacing.s2,
                      end: DoxoraSpacing.s4,
                    ),
                    child: Row(
                      children: [
                        DoxoraIconButton(
                          icon: DoxoraIcons.back,
                          semanticLabel: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: running ? null : _continue,
                        ),
                        const SizedBox(width: DoxoraSpacing.s2),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.exportTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styles.headline.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            DoxoraSpacing.s4,
                            DoxoraSpacing.s2,
                            DoxoraSpacing.s4,
                            DoxoraSpacing.s8,
                          ),
                          child: _e.phase == ExportPhase.done
                              ? _Result(
                                  controller: _e,
                                  onReturn: _return,
                                  onContinue: _continue,
                                  onOpenFile: widget.onOpenFile,
                                )
                              : _options(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _options(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final running = _e.phase == ExportPhase.running;
    final problem = _touched ? _e.nameProblem : null;
    final all = _e.selected.length == _e.pageIds.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.exportQuestion,
          style: styles.title.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: DoxoraSpacing.s1),
        Text(
          l10n.exportNote,
          style: styles.body.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: DoxoraSpacing.s5),
        _PagesStrip(
          export: _e,
          editor: widget.editor,
          onPreview: running ? null : _preview,
        ),
        const SizedBox(height: DoxoraSpacing.s5),
        IgnorePointer(
          ignoring: running,
          child: Opacity(
            opacity: running ? 0.5 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DoxoraTextField(
                  label: l10n.exportNameLabel,
                  controller: _name,
                  hint: l10n.exportNameHint,
                  errorText: switch (problem) {
                    ExportNameProblem.empty => l10n.exportNameEmpty,
                    ExportNameProblem.tooLong => l10n.exportNameTooLong,
                    ExportNameProblem.badCharacters =>
                      l10n.exportNameBadCharacters,
                    null => null,
                  },
                  textInputAction: TextInputAction.done,
                  onChanged: (value) {
                    _touched = true;
                    _e.setName(value);
                  },
                ),
                const SizedBox(height: DoxoraSpacing.s5),
                _Choice<ExportQuality>(
                  label: l10n.exportQualityLabel,
                  selected: _e.quality,
                  onChanged: _e.setQuality,
                  segments: [
                    DoxoraSegment(
                      value: ExportQuality.high,
                      label: l10n.exportQualityHigh,
                    ),
                    DoxoraSegment(
                      value: ExportQuality.standard,
                      label: l10n.exportQualityStandard,
                    ),
                  ],
                  note: _e.quality == ExportQuality.high
                      ? l10n.exportQualityHighNote
                      : l10n.exportQualityStandardNote,
                ),
                const SizedBox(height: DoxoraSpacing.s4),
                _Choice<PdfPaper>(
                  label: l10n.exportPaperLabel,
                  selected: _e.paper,
                  onChanged: _e.setPaper,
                  segments: [
                    DoxoraSegment(
                      value: PdfPaper.fit,
                      label: l10n.exportPaperFit,
                    ),
                    DoxoraSegment(
                      value: PdfPaper.a4,
                      label: l10n.exportPaperA4,
                    ),
                    DoxoraSegment(
                      value: PdfPaper.letter,
                      label: l10n.exportPaperLetter,
                    ),
                  ],
                  note: switch (_e.paper) {
                    PdfPaper.fit => l10n.exportPaperFitNote,
                    PdfPaper.a4 => l10n.exportPaperA4Note,
                    PdfPaper.letter => l10n.exportPaperLetterNote,
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: DoxoraSpacing.s6),
        if (_e.phase == ExportPhase.failed) ...[
          DoxoraBanner(
            title: l10n.exportErrorTitle,
            message: switch (_e.error) {
              ExportErrorCode.noSpace => l10n.exportErrorNoSpace,
              ExportErrorCode.pageFailed => l10n.exportErrorPage,
              ExportErrorCode.writeFailed => l10n.exportErrorWrite,
              ExportErrorCode.shareFailed => l10n.exportErrorShare,
              ExportErrorCode.noPages => l10n.exportErrorNoPages,
              _ => l10n.exportErrorUnknown,
            },
            actionLabel: l10n.exportRetry,
            onAction: _e.retry,
            dismissLabel: l10n.exportDismiss,
            onDismiss: _e.backToOptions,
          ),
          const SizedBox(height: DoxoraSpacing.s4),
        ],
        if (running)
          _Running(controller: _e, hint: _backHint)
        else ...[
          DoxoraButton(
            label: l10n.exportSavePdf,
            icon: DoxoraIcons.download,
            size: DoxoraButtonSize.large,
            expand: true,
            onPressed: _e.canExport ? _e.savePdf : null,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          DoxoraButton(
            label: l10n.exportSharePdf,
            icon: DoxoraIcons.share,
            kind: DoxoraButtonKind.tonal,
            size: DoxoraButtonSize.large,
            expand: true,
            onPressed: _e.canExport ? _e.sharePdf : null,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          DoxoraButton(
            label: all
                ? l10n.exportImages
                : l10n.exportImagesCount(_e.selected.length),
            icon: DoxoraIcons.image,
            kind: DoxoraButtonKind.tonal,
            size: DoxoraButtonSize.large,
            expand: true,
            onPressed: _e.canExportImages ? _e.exportImages : null,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          DoxoraButton(
            label: l10n.exportPreview,
            icon: DoxoraIcons.file,
            kind: DoxoraButtonKind.text,
            expand: true,
            onPressed: _preview,
          ),
          DoxoraButton(
            label: l10n.exportContinueEditing,
            icon: DoxoraIcons.edit,
            kind: DoxoraButtonKind.text,
            expand: true,
            onPressed: _continue,
          ),
        ],
      ],
    );
  }
}

/// A named choice: a segmented control and a line that says what it means.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.segments,
    required this.selected,
    required this.onChanged,
    required this.note,
  });

  final String label;
  final List<DoxoraSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final String note;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            label,
            style: styles.labelLarge.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        DoxoraSegmentedControl<T>(
          segments: segments,
          selected: selected,
          onChanged: onChanged,
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        Text(note, style: styles.label.copyWith(color: colors.textSecondary)),
      ],
    );
  }
}

/// The strip of pages in their final order: a tap looks at the document, and
/// while choosing, a tap chooses a page for the images.
class _PagesStrip extends StatelessWidget {
  const _PagesStrip({
    required this.export,
    required this.editor,
    required this.onPreview,
  });

  final ExportController export;
  final DocumentEditorController editor;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final pages = editor.pages;
    final choosing = export.choosing;
    final running = export.phase == ExportPhase.running;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            choosing
                ? l10n.exportSelectedCount(export.selected.length)
                : '${l10n.exportPagesHeading}  ·  '
                      '${l10n.pagesCount(pages.length)}',
            style: styles.labelLarge.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: DoxoraSpacing.s1),
        Wrap(
          spacing: DoxoraSpacing.s2,
          children: [
            DoxoraButton(
              label: choosing
                  ? l10n.exportChoosePagesDone
                  : l10n.exportChoosePages,
              kind: DoxoraButtonKind.text,
              size: DoxoraButtonSize.small,
              onPressed: running ? null : () => export.setChoosing(!choosing),
            ),
            if (choosing &&
                export.selected.length < export.pageIds.length &&
                !running)
              DoxoraButton(
                label: l10n.exportPagesAll,
                kind: DoxoraButtonKind.text,
                size: DoxoraButtonSize.small,
                onPressed: export.selectAll,
              ),
          ],
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pages.length,
            separatorBuilder: (_, _) => const SizedBox(width: DoxoraSpacing.s2),
            itemBuilder: (context, i) {
              final page = pages[i];
              final chosen = export.selected.contains(page.id);
              return _StripTile(
                key: ValueKey(page.id),
                editor: editor,
                page: page,
                number: i + 1,
                choosing: choosing,
                chosen: chosen,
                onTap: choosing
                    ? (running ? null : () => export.togglePage(page.id))
                    : onPreview,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StripTile extends StatelessWidget {
  const _StripTile({
    super.key,
    required this.editor,
    required this.page,
    required this.number,
    required this.choosing,
    required this.chosen,
    required this.onTap,
  });

  final DocumentEditorController editor;
  final ScanPage page;
  final int number;
  final bool choosing;
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final radius = BorderRadius.circular(DoxoraRadius.md);
    final file = editor.thumbFileOf(page);
    final raw = editor.thumbOf(page.id);
    return SizedBox(
      width: 96,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            selected: choosing ? chosen : null,
            label: choosing
                ? (chosen
                      ? l10n.exportPageChosen(number)
                      : l10n.exportPageNotChosen(number))
                : l10n.scanViewPageNumber(number),
            excludeSemantics: true,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: radius,
                  border: Border.all(
                    color: choosing && chosen
                        ? colors.brandPrimary
                        : colors.borderSubtle,
                    width: choosing && chosen ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Opacity(
                    opacity: choosing && !chosen ? 0.45 : 1,
                    child: file != null
                        ? Image.file(
                            file,
                            fit: BoxFit.cover,
                            cacheWidth: 300,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          )
                        : raw != null
                        ? PixelsView(
                            rgba: raw.image.rgba,
                            width: raw.image.width,
                            height: raw.image.height,
                            fit: BoxFit.cover,
                          )
                        : const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: DoxoraSpacing.s1,
            bottom: DoxoraSpacing.s1,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.scannerScrim,
                  borderRadius: BorderRadius.circular(DoxoraRadius.full),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DoxoraSpacing.s2,
                    vertical: DoxoraSpacing.s1,
                  ),
                  child: Text(
                    '$number',
                    style: styles.label.copyWith(color: colors.scannerOnChrome),
                  ),
                ),
              ),
            ),
          ),
          if (choosing)
            PositionedDirectional(
              top: DoxoraSpacing.s1,
              end: DoxoraSpacing.s1,
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: chosen ? colors.brandPrimary : colors.bgSurface,
                    border: Border.all(
                      color: chosen ? colors.brandPrimary : colors.borderSubtle,
                    ),
                  ),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: chosen
                        ? Center(
                            child: DoxoraIcon(
                              DoxoraIcons.check,
                              size: 16,
                              color: colors.brandOnPrimary,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Progress while an export runs, with Cancel.
class _Running extends StatelessWidget {
  const _Running({required this.controller, required this.hint});

  final ExportController controller;

  /// Whether to say that Back is held until the export is cancelled.
  final bool hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = controller.progress;
    final total = controller.pageIds.length;
    final label = switch (p?.stage) {
      null => l10n.exportPreparingPage(1, total),
      ExportStage.preparing => l10n.exportPreparingPage(
        (p!.done + 1).clamp(1, p.total == 0 ? 1 : p.total),
        p.total == 0 ? total : p.total,
      ),
      ExportStage.writing =>
        controller.kind == ExportKind.images
            ? l10n.exportPreparingImages
            : l10n.exportWritingPdf,
    };
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DoxoraProgress(
          value: p?.fraction ?? 0,
          label: label,
          cancelLabel: l10n.actionCancel,
          onCancel: controller.cancel,
        ),
        if (hint)
          Padding(
            padding: const EdgeInsets.only(top: DoxoraSpacing.s3),
            child: Semantics(
              liveRegion: true,
              child: Text(
                l10n.exportBackBlocked,
                textAlign: TextAlign.center,
                style: styles.label.copyWith(color: colors.textSecondary),
              ),
            ),
          ),
      ],
    );
  }
}

/// What came of an export, and what to do next.
class _Result extends StatelessWidget {
  const _Result({
    required this.controller,
    required this.onReturn,
    required this.onContinue,
    required this.onOpenFile,
  });

  final ExportController controller;
  final VoidCallback onReturn;
  final VoidCallback onContinue;
  final void Function(Document document)? onOpenFile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final result = controller.result!;
    final language = Localizations.localeOf(context).languageCode;
    final (title, lines) = switch (result.kind) {
      ExportKind.savePdf => (
        l10n.exportSavedTitle,
        [
          l10n.exportSavedDetail(
            result.name,
            formatFileSize(result.sizeBytes ?? 0, l10n, language),
          ),
          l10n.pagesCount(result.pageCount),
          l10n.exportSavedNote,
        ],
      ),
      ExportKind.sharePdf => (
        l10n.exportSharedTitle,
        [l10n.exportSharedNote(result.name)],
      ),
      ExportKind.images => (
        l10n.exportImagesTitle,
        [l10n.exportImagesNote(result.pageCount)],
      ),
    };
    final saved = result.kind == ExportKind.savePdf;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: DoxoraSpacing.s6),
        // The mark pops in once, with a ring of Amber, as the export is done.
        const Center(child: DoxoraSuccessMark(size: 56)),
        const SizedBox(height: DoxoraSpacing.s4),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: styles.title.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: DoxoraSpacing.s1),
            child: Text(
              line,
              textAlign: TextAlign.center,
              style: styles.body.copyWith(color: colors.textSecondary),
            ),
          ),
        const SizedBox(height: DoxoraSpacing.s6),
        if (saved) ...[
          if (onOpenFile != null && controller.saved != null) ...[
            DoxoraButton(
              label: l10n.exportOpenFile,
              icon: DoxoraIcons.file,
              kind: DoxoraButtonKind.tonal,
              size: DoxoraButtonSize.large,
              expand: true,
              onPressed: () => onOpenFile!(controller.saved!),
            ),
            const SizedBox(height: DoxoraSpacing.s3),
          ],
          DoxoraButton(
            label: l10n.exportShare,
            icon: DoxoraIcons.share,
            kind: DoxoraButtonKind.tonal,
            size: DoxoraButtonSize.large,
            expand: true,
            onPressed: controller.shareSaved,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          DoxoraButton(
            label: l10n.exportSaveCopy,
            icon: DoxoraIcons.download,
            kind: DoxoraButtonKind.tonal,
            size: DoxoraButtonSize.large,
            expand: true,
            onPressed: controller.copying ? null : controller.saveCopyToPhone,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
        ],
        DoxoraButton(
          label: l10n.exportReturn(kBrandName),
          icon: DoxoraIcons.home,
          size: DoxoraButtonSize.large,
          expand: true,
          onPressed: onReturn,
        ),
        const SizedBox(height: DoxoraSpacing.s3),
        DoxoraButton(
          label: l10n.exportAnother,
          kind: DoxoraButtonKind.text,
          expand: true,
          onPressed: controller.backToOptions,
        ),
        DoxoraButton(
          label: l10n.exportContinueEditing,
          icon: DoxoraIcons.edit,
          kind: DoxoraButtonKind.text,
          expand: true,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

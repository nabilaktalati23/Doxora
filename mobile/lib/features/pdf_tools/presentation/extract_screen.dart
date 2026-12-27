import 'dart:async';

import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/data/extract_operation.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_page_thumbnails.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/extract_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_widgets.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The extract or delete screen: the pages of the PDF as small pictures that the
/// person taps to choose, a choice between Extract (the new file has the chosen
/// pages) and Delete (it has all the others), the name of the new file and Make
/// new file. Each choice can be undone and redone. Nothing is written until Make
/// new file is pressed; then it shows progress and Cancel, and at the end the
/// new file with Open and Share, a button that moves it to the trash (with one
/// Undo), or the error with Retry.
///
/// It is the reorder screen for another change, and many of its texts are the
/// rotate screen's (the ones that do not speak of turning). A signed file must
/// be agreed to before the new file is made. A protected file is not opened: the
/// new file cannot keep its protection, so the screen says so at once and asks
/// for no password. The screen says before saving what the new file does not
/// carry over. The controllers belong to the caller ([openExtract]).
class ExtractScreen extends StatefulWidget {
  const ExtractScreen({
    super.key,
    required this.extract,
    required this.run,
    required this.thumbnails,
    required this.createOperation,
    this.onOpenResult,
    this.onShareResult,
  });

  final ExtractController extract;
  final ToolRunController run;
  final PdfPageThumbnails thumbnails;

  /// Makes the tool for the new file called [title], with the pages to [keep]
  /// of a source that had [sourcePages], and the open [source] the screen hands
  /// over ([signed] is what the screen already knows about the signature).
  final PdfExtractOperation Function(
    String title,
    List<int> keep,
    int sourcePages,
    OpenedPdf? source,
    bool? signed,
  )
  createOperation;

  /// Opens the new PDF in the viewer; none hides the button.
  final void Function(Document document)? onOpenResult;

  /// Shares the new PDF; none hides the button.
  final Future<void> Function(Document document)? onShareResult;

  @override
  State<ExtractScreen> createState() => _ExtractScreenState();
}

class _ExtractScreenState extends State<ExtractScreen>
    with ToolRunPromptsMixin<ExtractScreen> {
  ExtractController get _c => widget.extract;
  ToolRunController get _r => widget.run;

  late final TextEditingController _name = TextEditingController(text: _c.name);
  PdfExtractOperation? _operation;
  int _keptCount = 0;

  @override
  void initState() {
    super.initState();
    startPrompts();
    _r.addListener(_onRun);
    _c.addListener(_onChange);
    unawaited(_c.open());
  }

  @override
  void dispose() {
    _r.removeListener(_onRun);
    _c.removeListener(_onChange);
    stopPrompts();
    // A document the tool never used is let go of here.
    _operation?.reclaim()?.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  ToolRunController get promptRun => _r;

  @override
  String cancelledMessage(AppLocalizations l10n) => l10n.extractCancelled;

  @override
  ToolConfirmTexts confirmTexts(
    AppLocalizations l10n,
    ToolConfirmRequest request,
  ) => ToolConfirmTexts(
    title: l10n.rotateSignedTitle,
    body: l10n.extractSignedBody,
    continueLabel: l10n.rotateSignedContinue,
  );

  /// The name of the new file follows the choice of Extract or Delete until the
  /// person writes their own.
  void _onChange() {
    if (_name.text != _c.name) _name.text = _c.name;
  }

  /// A run that ended without a result gives the pages back to the person.
  void _onRun() {
    final operation = _operation;
    if (_r.phase == ToolPhase.idle &&
        operation != null &&
        _c.phase == RotatePhase.inUse) {
      _operation = null;
      unawaited(_c.resume(operation.reclaim()));
    }
  }

  void _start() {
    if (!_c.canSave) return;
    final keep = _c.keep;
    _keptCount = keep.length;
    final operation = widget.createOperation(
      _c.title,
      keep,
      _c.pageCount,
      _c.takeSource(),
      _c.signed,
    );
    _operation = operation;
    unawaited(_r.start(operation, [_c.document.id]));
  }

  Future<void> _discard() async {
    try {
      await _r.discardResult();
    } catch (_) {
      _failed();
    }
  }

  Future<void> _undoDiscard() async {
    try {
      await _r.restoreResult();
    } catch (_) {
      _failed();
    }
  }

  void _failed() {
    if (!mounted) return;
    showDoxoraSnackbar(
      context,
      message: AppLocalizations.of(context).filesActionFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_c, _r]),
      builder: (context, _) {
        final running = _r.phase == ToolPhase.running;
        return PopScope(
          canPop: !running,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && running) {
              showDoxoraSnackbar(context, message: l10n.extractBackBlocked);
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
                      end: DoxoraSpacing.s2,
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
                              l10n.extractTitle,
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
                    // The options, the run, the result and a failure each
                    // arrive in their turn instead of replacing one another.
                    child: DoxoraStateSwitcher(
                      animateSize: false,
                      child: KeyedSubtree(
                        key: ValueKey<Object>(_r.phase),
                        child: _body(context),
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

  Widget _body(BuildContext context) => switch (_r.phase) {
    ToolPhase.running => _running(context),
    ToolPhase.done => _done(context),
    ToolPhase.failed => _error(context),
    ToolPhase.idle => _pages(context),
  };

  // The file and its pages.

  Widget _pages(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    switch (_c.phase) {
      case RotatePhase.opening || RotatePhase.inUse:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(DoxoraSizes.gutterWide),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DoxoraSpinner(size: DoxoraSizes.iconLarge),
                const SizedBox(height: DoxoraSpacing.s4),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.rotateOpening,
                    textAlign: TextAlign.center,
                    style: styles.body.copyWith(color: colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        );
      case RotatePhase.failed when _c.isProtected:
        // The controller never asks for a password; a protected file stops here.
        return DoxoraEmptyState(
          icon: DoxoraIcons.lock,
          title: _c.document.title,
          message: l10n.extractProtected,
        );
      case RotatePhase.failed || RotatePhase.needsPassword:
        return DoxoraEmptyState(
          icon: DoxoraIcons.alert,
          title: _c.document.title,
          message: l10n.rotateOpenFailed,
          actionLabel: l10n.exportRetry,
          onAction: () => unawaited(_c.retry()),
        );
      case RotatePhase.ready:
        return _ready(context);
    }
  }

  Widget _ready(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final pdf = _c.pdf;
    final height = MediaQuery.sizeOf(context).height;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DoxoraSizes.gutterWide,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _c.document.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: styles.body.copyWith(color: colors.textPrimary),
              ),
              Text(
                l10n.rotateSourceDetail(
                  l10n.rotatePageCount(_c.pageCount),
                  formatFileSize(_c.document.sizeBytes, l10n, language),
                ),
                style: styles.bodySmall.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: DoxoraSpacing.s2),
              DoxoraSegmentedControl<ExtractMode>(
                selected: _c.mode,
                onChanged: _c.setMode,
                segments: [
                  DoxoraSegment(
                    value: ExtractMode.extract,
                    label: l10n.extractModeExtract,
                  ),
                  DoxoraSegment(
                    value: ExtractMode.delete,
                    label: l10n.extractModeDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        Expanded(
          child: pdf == null
              ? const SizedBox.shrink()
              : _grid(context, pdf, widget.thumbnails),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height * 0.4),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              DoxoraSizes.gutterWide,
              DoxoraSpacing.s2,
              DoxoraSizes.gutterWide,
              0,
            ),
            child: _panel(context),
          ),
        ),
        // The action stays in view whatever the size of the text.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DoxoraSizes.gutterWide,
            DoxoraSpacing.s2,
            DoxoraSizes.gutterWide,
            DoxoraSpacing.s3,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DoxoraButton(
              label: l10n.extractAction,
              onPressed: _c.canSave ? _start : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _grid(
    BuildContext context,
    OpenedPdf pdf,
    PdfPageThumbnails thumbnails,
  ) {
    final scale = MediaQuery.textScalerOf(context).scale(14);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = DoxoraSpacing.s2;
        const gutter = DoxoraSizes.gutterWide;
        final columns = (constraints.maxWidth / 120).floor().clamp(2, 6);
        final width =
            (constraints.maxWidth - 2 * gutter - (columns - 1) * gap) / columns;
        return GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: gutter),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: width + scale * 1.5 + DoxoraSpacing.s2,
          ),
          itemCount: _c.pageCount,
          itemBuilder: (context, index) {
            final page = index + 1;
            return _PageTile(
              key: ValueKey(page),
              page: page,
              pdf: pdf,
              thumbnails: thumbnails,
              selected: _c.isSelected(page),
              onTap: () => _c.toggle(page),
            );
          },
        );
      },
    );
  }

  Widget _panel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final block = _c.block;
    final extract = _c.mode == ExtractMode.extract;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    final problem = switch (_c.selection) {
      ExtractSelection.ok => null,
      ExtractSelection.none =>
        extract ? l10n.extractNeedExtract : l10n.extractNeedDelete,
      ExtractSelection.all =>
        extract ? l10n.extractAllExtract : l10n.extractAllDelete,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          extract ? l10n.extractHintExtract : l10n.extractHintDelete,
          style: styles.bodySmall.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.rotateSelected(_c.selected.length),
                style: styles.label.copyWith(color: colors.textSecondary),
              ),
            ),
            DoxoraButton(
              label: _c.allSelected
                  ? l10n.rotateClearSelection
                  : l10n.rotateSelectAll,
              kind: DoxoraButtonKind.text,
              onPressed: _c.allSelected ? _c.clearSelection : _c.selectAll,
            ),
          ],
        ),
        Wrap(
          spacing: DoxoraSpacing.s2,
          alignment: WrapAlignment.center,
          children: [
            DoxoraButton(
              label: l10n.rotateUndo,
              kind: DoxoraButtonKind.text,
              onPressed: _c.canUndo ? _c.undo : null,
            ),
            DoxoraButton(
              label: l10n.rotateRedo,
              kind: DoxoraButtonKind.text,
              onPressed: _c.canRedo ? _c.redo : null,
            ),
          ],
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        Semantics(
          liveRegion: true,
          child: Text(
            problem ?? l10n.extractSummary(_c.keep.length, _c.pageCount),
            style: styles.label.copyWith(color: colors.textSecondary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
          child: DoxoraBanner(title: l10n.extractLosesNote),
        ),
        if (_c.signed ?? false)
          Padding(
            padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
            child: DoxoraBanner(title: l10n.rotateSignedNote),
          ),
        if (block == RotateBlock.notEnoughSpace ||
            block == RotateBlock.notEnoughMemory ||
            block == RotateBlock.resourcesUnknown)
          Padding(
            padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
            child: DoxoraBanner(
              title: switch (block) {
                RotateBlock.notEnoughSpace => l10n.rotateErrorSpace(
                  size(_c.verdict?.needed),
                  size(_c.verdict?.available),
                ),
                RotateBlock.notEnoughMemory => l10n.rotateErrorMemory(
                  size(_c.verdict?.needed),
                  size(_c.verdict?.available),
                ),
                _ => l10n.extractErrorResources,
              },
            ),
          ),
        if (_c.signed == null)
          Padding(
            padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
            child: Text(
              l10n.rotateChecking,
              style: styles.bodySmall.copyWith(color: colors.textSecondary),
            ),
          ),
        const SizedBox(height: DoxoraSpacing.s3),
        DoxoraTextField(
          label: l10n.rotateNameLabel,
          controller: _name,
          errorText: switch (_c.nameProblem) {
            ExportNameProblem.empty => l10n.exportNameEmpty,
            ExportNameProblem.tooLong => l10n.exportNameTooLong,
            ExportNameProblem.badCharacters => l10n.exportNameBadCharacters,
            null => null,
          },
          onChanged: _c.setName,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }

  // Running.

  Widget _running(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _r.progress;
    final String label;
    if (p == null || p.stage == ToolStage.preparing || p.indeterminate) {
      label = l10n.extractWorking;
    } else if (p.stage == ToolStage.checking) {
      label = l10n.rotateCheckingResult;
    } else if (p.stage == ToolStage.saving) {
      label = l10n.rotateSaving;
    } else {
      label = l10n.rotateWriting;
    }
    return ToolRunningView(
      label: label,
      fraction: p?.fraction ?? 0,
      indeterminate: p != null && p.indeterminate,
      cancelLabel: l10n.actionCancel,
      onCancel: _r.cancel,
    );
  }

  // The result.

  Widget _done(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final made = _r.result!.documents.single;
    final open = widget.onOpenResult;
    final share = widget.onShareResult;
    final discarded = _r.resultDiscarded;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DoxoraSizes.gutterWide),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: DoxoraSpacing.s6),
          Center(
            child: DoxoraIcon(
              DoxoraIcons.checkCircle,
              size: 40,
              color: colors.brandPrimary,
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              l10n.extractDoneTitle,
              textAlign: TextAlign.center,
              style: styles.title.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Text(
            made.title,
            textAlign: TextAlign.center,
            style: styles.headline.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Text(
            l10n.extractDoneDetail(_keptCount, _c.pageCount),
            textAlign: TextAlign.center,
            style: styles.body.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Text(
            l10n.rotateDoneNote,
            textAlign: TextAlign.center,
            style: styles.bodySmall.copyWith(color: colors.textSecondary),
          ),
          if (_c.signed ?? false) ...[
            const SizedBox(height: DoxoraSpacing.s2),
            Text(
              l10n.rotateDoneSigned,
              textAlign: TextAlign.center,
              style: styles.bodySmall.copyWith(color: colors.textSecondary),
            ),
          ],
          const SizedBox(height: DoxoraSpacing.s6),
          if (discarded) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.rotateDeleted,
                textAlign: TextAlign.center,
                style: styles.body.copyWith(color: colors.textSecondary),
              ),
            ),
            const SizedBox(height: DoxoraSpacing.s2),
            DoxoraButton(
              label: l10n.rotateUndo,
              kind: DoxoraButtonKind.tonal,
              onPressed: () => unawaited(_undoDiscard()),
            ),
          ] else ...[
            if (open != null)
              DoxoraButton(
                label: l10n.mergeOpenFile,
                onPressed: () => open(made),
              ),
            if (share != null) ...[
              const SizedBox(height: DoxoraSpacing.s2),
              DoxoraButton(
                label: l10n.exportShare,
                kind: DoxoraButtonKind.tonal,
                icon: DoxoraIcons.share,
                onPressed: () => unawaited(share(made)),
              ),
            ],
            const SizedBox(height: DoxoraSpacing.s2),
            DoxoraButton(
              label: l10n.rotateDeleteNew,
              kind: DoxoraButtonKind.tonal,
              icon: DoxoraIcons.trash,
              onPressed: () => unawaited(_discard()),
            ),
          ],
          const SizedBox(height: DoxoraSpacing.s2),
          DoxoraButton(
            label: l10n.mergeDone,
            kind: DoxoraButtonKind.text,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  // The error.

  Widget _error(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ToolErrorView(
      title: l10n.extractErrorTitle,
      message: _errorText(context),
      retryLabel: l10n.exportRetry,
      onRetry: () => unawaited(_r.retry()),
      backLabel: l10n.extractTitle,
      onBack: _r.backToOptions,
    );
  }

  String _errorText(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final name = _c.document.title;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    return switch (_r.error) {
      ToolErrorCode.inputMissing => l10n.rotateErrorMissing,
      ToolErrorCode.inputUnreadable => l10n.rotateErrorUnreadable(name),
      ToolErrorCode.passwordRequired ||
      ToolErrorCode.wrongPassword => l10n.rotateErrorPassword,
      ToolErrorCode.inputChanged => l10n.rotateErrorChanged,
      ToolErrorCode.outputInvalid => l10n.extractErrorInvalid,
      ToolErrorCode.noSpace => l10n.rotateErrorNoSpace,
      ToolErrorCode.notEnoughSpace => l10n.rotateErrorSpace(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.notEnoughMemory => l10n.rotateErrorMemory(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.resourcesUnknown => l10n.extractErrorResources,
      ToolErrorCode.wrongInputCount ||
      ToolErrorCode.inputKind ||
      ToolErrorCode.pagesOutOfRange ||
      ToolErrorCode.tooManyOutputs ||
      ToolErrorCode.writeFailed ||
      ToolErrorCode.tooLarge ||
      ToolErrorCode.nothingSmaller ||
      ToolErrorCode.unknown ||
      null => l10n.extractErrorUnknown,
    };
  }
}

/// One page of the grid: its picture, its number and a tick when chosen.
class _PageTile extends StatelessWidget {
  const _PageTile({
    super.key,
    required this.page,
    required this.pdf,
    required this.thumbnails,
    required this.selected,
    required this.onTap,
  });

  final int page;
  final OpenedPdf pdf;
  final PdfPageThumbnails thumbnails;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: l10n.rotatePageTile(page),
      excludeSemantics: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Material(
                    color: colors.bgSurfaceAlt,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(DoxoraRadius.md),
                      side: BorderSide(
                        color: selected
                            ? colors.brandPrimary
                            : colors.borderSubtle,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(DoxoraRadius.md),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.all(DoxoraSpacing.s2),
                        child: thumbnails.build(context, pdf, page),
                      ),
                    ),
                  ),
                ),
                if (selected)
                  PositionedDirectional(
                    start: DoxoraSpacing.s1,
                    top: DoxoraSpacing.s1,
                    child: DoxoraIcon(
                      DoxoraIcons.checkCircle,
                      size: 20,
                      color: colors.brandPrimary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s1),
          Text(
            '$page',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: styles.bodySmall.copyWith(
              color: selected ? colors.brandPrimary : colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

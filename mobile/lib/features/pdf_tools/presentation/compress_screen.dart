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
import 'package:document_app/features/pdf_tools/data/compress_operation.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/compress_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_widgets.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The compress screen: the file (its pages and size), the level of compression
/// (Light, Balanced, Strong; Balanced is chosen), what is and is not changed,
/// the name of the new file and Compress. Nothing is written until Compress is
/// pressed; then it shows progress and Cancel, and at the end the sizes before
/// and after and how much was saved, with Open and Share, a button that moves
/// the new file to the trash (with one Undo), or the error with Retry.
///
/// A signed file must be agreed to before the new file is made. A protected file
/// is not taken: the screen says so at once and asks for no password. The
/// controllers belong to the caller ([openCompress]).
class CompressScreen extends StatefulWidget {
  const CompressScreen({
    super.key,
    required this.compress,
    required this.run,
    required this.createOperation,
    this.onOpenResult,
    this.onShareResult,
  });

  final CompressController compress;
  final ToolRunController run;

  /// Makes the tool for the new file called [title] at [level] ([signed] is what
  /// the screen already knows about the signature).
  final PdfCompressOperation Function(
    String title,
    CompressLevel level,
    bool? signed,
  )
  createOperation;

  /// Opens the new PDF in the viewer; none hides the button.
  final void Function(Document document)? onOpenResult;

  /// Shares the new PDF; none hides the button.
  final Future<void> Function(Document document)? onShareResult;

  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen>
    with ToolRunPromptsMixin<CompressScreen> {
  CompressController get _c => widget.compress;
  ToolRunController get _r => widget.run;

  late final TextEditingController _name = TextEditingController(text: _c.name);

  @override
  void initState() {
    super.initState();
    startPrompts();
    unawaited(_c.open());
  }

  @override
  void dispose() {
    stopPrompts();
    _name.dispose();
    super.dispose();
  }

  @override
  ToolRunController get promptRun => _r;

  @override
  String cancelledMessage(AppLocalizations l10n) => l10n.compressCancelled;

  @override
  ToolConfirmTexts confirmTexts(
    AppLocalizations l10n,
    ToolConfirmRequest request,
  ) => ToolConfirmTexts(
    title: l10n.rotateSignedTitle,
    body: l10n.compressSignedBody,
    continueLabel: l10n.rotateSignedContinue,
  );

  void _start() {
    if (!_c.canCompress) return;
    final operation = widget.createOperation(_c.title, _c.level, _c.signed);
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
              showDoxoraSnackbar(context, message: l10n.compressBackBlocked);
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
                              l10n.toolsRowCompress,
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
    ToolPhase.idle => _options(context),
  };

  // The file and the choice.

  Widget _options(BuildContext context) {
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
          message: l10n.compressProtected,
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

  String _levelName(AppLocalizations l10n, CompressLevel level) =>
      switch (level) {
        CompressLevel.light => l10n.compressLevelLight,
        CompressLevel.balanced => l10n.compressLevelBalanced,
        CompressLevel.strong => l10n.compressLevelStrong,
      };

  Widget _ready(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final block = _c.block;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: DoxoraSizes.gutterWide,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _c.document.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: styles.headline.copyWith(color: colors.textPrimary),
                ),
                Text(
                  l10n.rotateSourceDetail(
                    l10n.rotatePageCount(_c.pageCount),
                    size(_c.sizeBytes),
                  ),
                  style: styles.body.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: DoxoraSpacing.s4),
                Text(
                  l10n.compressHint,
                  style: styles.bodySmall.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: DoxoraSpacing.s3),
                DoxoraSegmentedControl<CompressLevel>(
                  selected: _c.level,
                  onChanged: _c.setLevel,
                  segments: [
                    for (final level in CompressLevel.values)
                      DoxoraSegment(
                        value: level,
                        label: _levelName(l10n, level),
                      ),
                  ],
                ),
                const SizedBox(height: DoxoraSpacing.s2),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.compressLevelDetail(_c.level.maxDpi, _c.level.quality),
                    style: styles.label.copyWith(color: colors.textSecondary),
                  ),
                ),
                const SizedBox(height: DoxoraSpacing.s3),
                Text(
                  l10n.compressNote,
                  style: styles.bodySmall.copyWith(color: colors.textSecondary),
                ),
                if (_c.signed ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
                    child: DoxoraBanner(title: l10n.rotateSignedNote),
                  ),
                if (block == CompressBlock.tooLarge ||
                    block == CompressBlock.notEnoughSpace ||
                    block == CompressBlock.notEnoughMemory ||
                    block == CompressBlock.resourcesUnknown)
                  Padding(
                    padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
                    child: DoxoraBanner(
                      title: switch (block) {
                        CompressBlock.tooLarge => l10n.compressErrorTooLarge(
                          size(_c.sizeBytes),
                          size(CompressLimits.maxSourceBytes),
                        ),
                        CompressBlock.notEnoughSpace => l10n.rotateErrorSpace(
                          size(_c.verdict?.needed),
                          size(_c.verdict?.available),
                        ),
                        CompressBlock.notEnoughMemory => l10n.rotateErrorMemory(
                          size(_c.verdict?.needed),
                          size(_c.verdict?.available),
                        ),
                        _ => l10n.compressErrorResources,
                      },
                    ),
                  ),
                if (_c.signed == null)
                  Padding(
                    padding: const EdgeInsets.only(top: DoxoraSpacing.s2),
                    child: Text(
                      l10n.rotateChecking,
                      style: styles.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: DoxoraSpacing.s4),
                DoxoraTextField(
                  label: l10n.rotateNameLabel,
                  controller: _name,
                  errorText: switch (_c.nameProblem) {
                    ExportNameProblem.empty => l10n.exportNameEmpty,
                    ExportNameProblem.tooLong => l10n.exportNameTooLong,
                    ExportNameProblem.badCharacters =>
                      l10n.exportNameBadCharacters,
                    null => null,
                  },
                  onChanged: _c.setName,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: DoxoraSpacing.s3),
              ],
            ),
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
              label: l10n.compressAction,
              onPressed: _c.canCompress ? _start : null,
            ),
          ),
        ),
      ],
    );
  }

  // Running.

  Widget _running(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _r.progress;
    final String label;
    if (p == null || p.stage == ToolStage.preparing) {
      label = l10n.compressWorking;
    } else if (p.stage == ToolStage.checking) {
      label = l10n.rotateCheckingResult;
    } else if (p.stage == ToolStage.saving) {
      label = l10n.rotateSaving;
    } else if (p.indeterminate) {
      label = l10n.rotateWriting;
    } else {
      label = l10n.compressWorking;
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
    final language = Localizations.localeOf(context).languageCode;
    final made = _r.result!.documents.single;
    final open = widget.onOpenResult;
    final share = widget.onShareResult;
    final discarded = _r.resultDiscarded;
    final before = _c.sizeBytes;
    final saved = before <= 0
        ? 0
        : ((before - made.sizeBytes) * 100 / before).round().clamp(0, 100);
    String size(int bytes) => formatFileSize(bytes, l10n, language);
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
              l10n.compressDoneTitle,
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
            l10n.compressDoneSizes(size(before), size(made.sizeBytes)),
            textAlign: TextAlign.center,
            style: styles.body.copyWith(color: colors.textSecondary),
          ),
          Text(
            l10n.compressDoneSaved(saved),
            textAlign: TextAlign.center,
            style: styles.title.copyWith(color: colors.brandPrimary),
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
      title: l10n.compressErrorTitle,
      message: _errorText(context),
      retryLabel: l10n.exportRetry,
      onRetry: () => unawaited(_r.retry()),
      backLabel: l10n.toolsRowCompress,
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
      ToolErrorCode.outputInvalid => l10n.compressErrorInvalid,
      ToolErrorCode.noSpace => l10n.rotateErrorNoSpace,
      ToolErrorCode.notEnoughSpace => l10n.rotateErrorSpace(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.notEnoughMemory => l10n.rotateErrorMemory(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.tooLarge => l10n.compressErrorTooLarge(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.nothingSmaller => l10n.compressErrorNothing,
      ToolErrorCode.resourcesUnknown => l10n.compressErrorResources,
      ToolErrorCode.wrongInputCount ||
      ToolErrorCode.inputKind ||
      ToolErrorCode.pagesOutOfRange ||
      ToolErrorCode.tooManyOutputs ||
      ToolErrorCode.writeFailed ||
      ToolErrorCode.unknown ||
      null => l10n.compressErrorUnknown,
    };
  }
}

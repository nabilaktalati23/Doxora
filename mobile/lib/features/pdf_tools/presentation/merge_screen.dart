import 'dart:async';

import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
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
import 'package:document_app/features/pdf_tools/data/merge_operation.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/pdf_picker_sheet.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_widgets.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The merge screen: the list of PDFs in the order they will be joined (drag
/// and drop, or Move up and Move down), the name of the result, and Merge. While
/// it runs it shows progress and Cancel; at the end the result with Open and
/// Share, or the error with Retry. A protected file asks for its password in a
/// sheet, and the person must agree that the result is not protected before the
/// pages are put together.
///
/// The controllers belong to the caller ([openMerge]); the screen only shows
/// them and asks the questions.
class MergeScreen extends StatefulWidget {
  const MergeScreen({
    super.key,
    required this.merge,
    required this.run,
    required this.createOperation,
    this.onOpenResult,
    this.onShareResult,
    this.pickAtStart = false,
  });

  final MergeController merge;
  final ToolRunController run;

  /// Makes the tool for a result called [title].
  final PdfMergeOperation Function(String title) createOperation;

  /// Opens the merged PDF in the viewer; none hides the button.
  final void Function(Document document)? onOpenResult;

  /// Shares the merged PDF; none hides the button.
  final Future<void> Function(Document document)? onShareResult;

  /// Opens the list of PDFs at once when nothing is chosen (from Tools).
  final bool pickAtStart;

  @override
  State<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends State<MergeScreen>
    with ToolRunPromptsMixin<MergeScreen> {
  MergeController get _m => widget.merge;
  ToolRunController get _r => widget.run;

  late final TextEditingController _name = TextEditingController(text: _m.name);

  @override
  void initState() {
    super.initState();
    _m.addListener(_syncName);
    startPrompts();
    unawaited(_m.refreshResources());
    if (widget.pickAtStart && _m.count == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_pick());
      });
    }
  }

  @override
  void dispose() {
    _m.removeListener(_syncName);
    stopPrompts();
    _name.dispose();
    super.dispose();
  }

  /// The name follows the first file until the person types one.
  void _syncName() {
    if (_name.text != _m.name) {
      _name.value = TextEditingValue(
        text: _m.name,
        selection: TextSelection.collapsed(offset: _m.name.length),
      );
    }
  }

  @override
  ToolRunController get promptRun => _r;

  @override
  String cancelledMessage(AppLocalizations l10n) => l10n.mergeCancelled;

  @override
  ToolConfirmTexts confirmTexts(
    AppLocalizations l10n,
    ToolConfirmRequest request,
  ) => ToolConfirmTexts(
    title: l10n.mergeUnprotectedTitle,
    body: l10n.mergeUnprotectedBody,
    continueLabel: l10n.mergeUnprotectedContinue,
  );

  Future<void> _pick() async {
    final candidates = await _m.candidates();
    if (!mounted) return;
    final chosen = await showPdfPickerSheet(
      context,
      candidates: candidates,
      room: _m.room,
    );
    if (chosen != null) _m.add(chosen);
  }

  void _start() {
    if (!_m.canMerge) return;
    unawaited(_r.start(widget.createOperation(_m.title), _m.ids));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_m, _r]),
      builder: (context, _) {
        final running = _r.phase == ToolPhase.running;
        return PopScope(
          canPop: !running,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && running) {
              showDoxoraSnackbar(context, message: l10n.mergeBackBlocked);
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
                              l10n.mergeTitle,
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
    ToolPhase.failed => _failed(context),
    ToolPhase.idle => _options(context),
  };

  // The list and the options.

  Widget _options(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final block = _m.block;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _m.count == 0
              ? DoxoraEmptyState(
                  icon: DoxoraIcons.merge,
                  title: l10n.mergeEmptyTitle,
                  message: l10n.mergeEmptyBody,
                  actionLabel: l10n.mergeAdd,
                  onAction: _pick,
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: DoxoraSizes.gutterWide,
                  ),
                  itemCount: _m.count,
                  onReorderItem: _m.reorder,
                  itemBuilder: (context, index) => _MergeRow(
                    key: ValueKey(_m.items[index].id),
                    index: index,
                    total: _m.count,
                    document: _m.items[index],
                    onUp: () => _m.moveUp(_m.items[index].id),
                    onDown: () => _m.moveDown(_m.items[index].id),
                    onRemove: () => _m.remove(_m.items[index].id),
                  ),
                ),
        ),
        if (_m.count > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DoxoraSizes.gutterWide,
              DoxoraSpacing.s3,
              DoxoraSizes.gutterWide,
              DoxoraSpacing.s4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.mergeSummary(
                    l10n.mergeCount(_m.count),
                    formatFileSize(_m.sumBytes, l10n, language),
                  ),
                  style: styles.label.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: DoxoraSpacing.s2),
                if (_m.isFull)
                  Text(
                    l10n.mergeLimit(MergeLimits.maxFiles),
                    style: styles.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                if (block == MergeBlock.needTwo)
                  Text(
                    l10n.mergeNeedTwo,
                    style: styles.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                if (block == MergeBlock.notEnoughSpace ||
                    block == MergeBlock.notEnoughMemory ||
                    block == MergeBlock.resourcesUnknown)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DoxoraSpacing.s2),
                    child: DoxoraBanner(
                      title: _resourceText(l10n, language, block),
                    ),
                  ),
                const SizedBox(height: DoxoraSpacing.s2),
                DoxoraTextField(
                  label: l10n.mergeNameLabel,
                  controller: _name,
                  errorText: switch (_m.nameProblem) {
                    ExportNameProblem.empty => l10n.exportNameEmpty,
                    ExportNameProblem.tooLong => l10n.exportNameTooLong,
                    ExportNameProblem.badCharacters =>
                      l10n.exportNameBadCharacters,
                    null => null,
                  },
                  onChanged: _m.setName,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: DoxoraSpacing.s4),
                Wrap(
                  spacing: DoxoraSpacing.s2,
                  runSpacing: DoxoraSpacing.s2,
                  alignment: WrapAlignment.end,
                  children: [
                    DoxoraButton(
                      label: l10n.mergeAdd,
                      kind: DoxoraButtonKind.tonal,
                      icon: DoxoraIcons.plus,
                      onPressed: _m.isFull ? null : _pick,
                    ),
                    DoxoraButton(
                      label: l10n.mergeAction,
                      onPressed: _m.canMerge ? _start : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _resourceText(
    AppLocalizations l10n,
    String language,
    MergeBlock block,
  ) {
    final verdict = _m.verdict;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    return switch (block) {
      MergeBlock.notEnoughSpace => l10n.mergeErrorSpace(
        size(verdict?.needed),
        size(verdict?.available),
      ),
      MergeBlock.notEnoughMemory => l10n.mergeErrorMemory(
        size(verdict?.needed),
        size(verdict?.available),
      ),
      _ => l10n.mergeErrorResources,
    };
  }

  // Running.

  Widget _running(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _r.progress;
    final count = _m.count;
    String label;
    if (p == null || p.stage == ToolStage.preparing) {
      label = l10n.mergeOpening(1, count);
    } else if (p.stage == ToolStage.checking) {
      label = l10n.mergeChecking;
    } else if (p.stage == ToolStage.saving) {
      label = l10n.mergeWriting;
    } else if (p.indeterminate) {
      label = l10n.mergeAssembling;
    } else if (p.done <= PdfMergeOperation.openUnits) {
      final opened = (p.done * count ~/ PdfMergeOperation.openUnits + 1).clamp(
        1,
        count,
      );
      label = l10n.mergeOpening(opened, count);
    } else {
      label = l10n.mergeWriting;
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
              l10n.mergeDoneTitle,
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
            l10n.mergeDoneDetail(
              made.pageCount ?? 0,
              l10n.mergeCount(_m.count),
              formatFileSize(made.sizeBytes, l10n, language),
            ),
            textAlign: TextAlign.center,
            style: styles.body.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Text(
            l10n.mergeDoneNote,
            textAlign: TextAlign.center,
            style: styles.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s6),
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
            label: l10n.mergeDone,
            kind: DoxoraButtonKind.text,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  // The error.

  Widget _failed(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ToolErrorView(
      title: l10n.mergeErrorTitle,
      message: _errorText(context),
      retryLabel: l10n.exportRetry,
      onRetry: () => unawaited(_r.retry()),
      backLabel: l10n.mergeTitle,
      onBack: _r.backToOptions,
    );
  }

  String _errorText(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final index = _r.errorInput;
    final name = index != null && index >= 0 && index < _m.count
        ? _m.items[index].title
        : null;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    return switch (_r.error) {
      ToolErrorCode.wrongInputCount => l10n.mergeErrorCount(
        MergeLimits.maxFiles,
      ),
      ToolErrorCode.inputMissing =>
        name == null
            ? l10n.mergeErrorMissingGeneric
            : l10n.mergeErrorMissing(name),
      ToolErrorCode.inputKind => l10n.mergeErrorKind,
      ToolErrorCode.inputUnreadable =>
        name == null
            ? l10n.mergeErrorUnreadableGeneric
            : l10n.mergeErrorUnreadable(name),
      ToolErrorCode.passwordRequired ||
      ToolErrorCode.wrongPassword => l10n.mergeErrorPassword,
      ToolErrorCode.inputChanged => l10n.mergeErrorChanged,
      ToolErrorCode.outputInvalid => l10n.mergeErrorInvalid,
      ToolErrorCode.noSpace => l10n.mergeErrorNoSpace,
      ToolErrorCode.notEnoughSpace => l10n.mergeErrorSpace(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.notEnoughMemory => l10n.mergeErrorMemory(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.resourcesUnknown => l10n.mergeErrorResources,
      ToolErrorCode.writeFailed ||
      ToolErrorCode.pagesOutOfRange ||
      ToolErrorCode.tooManyOutputs ||
      ToolErrorCode.tooLarge ||
      ToolErrorCode.nothingSmaller ||
      ToolErrorCode.unknown ||
      null => l10n.mergeErrorUnknown,
    };
  }
}

/// One file of the list: a handle to drag, the file, Move up, Move down and
/// Remove. The whole row can also be dragged after a long press.
class _MergeRow extends StatelessWidget {
  const _MergeRow({
    super.key,
    required this.index,
    required this.total,
    required this.document,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final int index;
  final int total;
  final Document document;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final name = document.title;
    return ReorderableDelayedDragStartListener(
      index: index,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DoxoraSpacing.s1),
        child: Container(
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(DoxoraRadius.md),
            border: Border.all(color: colors.borderSubtle),
          ),
          padding: const EdgeInsetsDirectional.only(
            start: DoxoraSpacing.s1,
            end: DoxoraSpacing.s1,
            top: DoxoraSpacing.s2,
            bottom: DoxoraSpacing.s2,
          ),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: l10n.mergeDragHandle(name),
                  child: SizedBox(
                    width: DoxoraSizes.touchTarget - 8,
                    height: DoxoraSizes.touchTarget,
                    child: Center(
                      child: DoxoraIcon(
                        DoxoraIcons.drag,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              const DoxoraDocumentThumbnail(),
              const SizedBox(width: DoxoraSpacing.s3),
              Expanded(
                child: Semantics(
                  container: true,
                  label:
                      '$name, '
                      '${formatFileSize(document.sizeBytes, l10n, language)}, '
                      '${l10n.mergePosition(index + 1, total)}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles.body.copyWith(color: colors.textPrimary),
                      ),
                      Text(
                        '${index + 1} / $total · '
                        '${formatFileSize(document.sizeBytes, l10n, language)}',
                        style: styles.label.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotatedBox(
                    quarterTurns: 2,
                    child: DoxoraIconButton(
                      icon: DoxoraIcons.chevDown,
                      small: true,
                      semanticLabel: l10n.mergeMoveUp(name),
                      onPressed: index == 0 ? null : onUp,
                    ),
                  ),
                  DoxoraIconButton(
                    icon: DoxoraIcons.chevDown,
                    small: true,
                    semanticLabel: l10n.mergeMoveDown(name),
                    onPressed: index == total - 1 ? null : onDown,
                  ),
                ],
              ),
              DoxoraIconButton(
                icon: DoxoraIcons.close,
                semanticLabel: l10n.mergeRemove(name),
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

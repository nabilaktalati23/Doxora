import 'dart:async';

import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/data/split_operation.dart';
import 'package:document_app/features/pdf_tools/domain/page_ranges.dart';
import 'package:document_app/features/pdf_tools/domain/split_limits.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/pdf_picker_sheet.dart';
import 'package:document_app/features/pdf_tools/presentation/split_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_widgets.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The split screen: the file, ranges or Every page, the name the new files are
/// called after, and Split. While it runs it shows progress and Cancel; at the
/// end how many files were made, with a button that moves all of them to the
/// trash at once (and one Undo that brings them all back), or the error with
/// Retry. A protected file asks for its password in a sheet, and the person
/// must agree that the new files are not protected before any is made.
///
/// The controllers belong to the caller ([openSplit]); the screen only shows
/// them and asks the questions.
class SplitScreen extends StatefulWidget {
  const SplitScreen({
    super.key,
    required this.split,
    required this.run,
    required this.createOperation,
    this.pickAtStart = false,
  });

  final SplitController split;
  final ToolRunController run;

  /// Makes the tool for the chosen mode, ranges and name.
  final PdfSplitOperation Function(SplitController split) createOperation;

  /// Opens the list of PDFs at once when nothing is chosen (from Tools).
  final bool pickAtStart;

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen>
    with ToolRunPromptsMixin<SplitScreen> {
  SplitController get _s => widget.split;
  ToolRunController get _r => widget.run;

  late final TextEditingController _name = TextEditingController(text: _s.name);
  late final TextEditingController _ranges = TextEditingController(
    text: _s.rangesText,
  );

  @override
  void initState() {
    super.initState();
    _s.addListener(_syncName);
    startPrompts();
    if (widget.pickAtStart && _s.source == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_pick());
      });
    }
  }

  @override
  void dispose() {
    _s.removeListener(_syncName);
    stopPrompts();
    _name.dispose();
    _ranges.dispose();
    super.dispose();
  }

  /// The name follows the file until the person types one.
  void _syncName() {
    if (_name.text != _s.name) {
      _name.value = TextEditingValue(
        text: _s.name,
        selection: TextSelection.collapsed(offset: _s.name.length),
      );
    }
  }

  @override
  ToolRunController get promptRun => _r;

  @override
  String cancelledMessage(AppLocalizations l10n) => l10n.splitCancelled;

  @override
  ToolConfirmTexts confirmTexts(
    AppLocalizations l10n,
    ToolConfirmRequest request,
  ) {
    if (request.kind == ToolConfirmKind.largeResult) {
      final language = Localizations.localeOf(context).languageCode;
      return ToolConfirmTexts(
        title: l10n.splitLargeTitle,
        body: l10n.splitLargeBody(
          formatFileSize(request.bytes ?? 0, l10n, language),
          formatFileSize(_s.source?.sizeBytes ?? 0, l10n, language),
        ),
        continueLabel: l10n.splitLargeContinue,
      );
    }
    return ToolConfirmTexts(
      title: l10n.splitUnprotectedTitle,
      body: l10n.splitUnprotectedBody,
      continueLabel: l10n.splitUnprotectedContinue,
    );
  }

  Future<void> _pick() async {
    final candidates = await _s.candidates();
    if (!mounted) return;
    final chosen = await showPdfPickerSheet(
      context,
      candidates: candidates,
      room: 1,
      single: true,
    );
    if (chosen != null && chosen.isNotEmpty) {
      unawaited(_s.setSource(chosen.first));
    }
  }

  void _start() {
    final source = _s.source;
    if (source == null || !_s.canSplit) return;
    unawaited(_r.start(widget.createOperation(_s), [source.id]));
  }

  Future<void> _discard() async {
    try {
      await _r.discardResult();
    } catch (_) {
      if (mounted) {
        showDoxoraSnackbar(
          context,
          message: AppLocalizations.of(context).filesActionFailed,
        );
      }
    }
  }

  Future<void> _undo() async {
    try {
      await _r.restoreResult();
    } catch (_) {
      if (mounted) {
        showDoxoraSnackbar(
          context,
          message: AppLocalizations.of(context).filesActionFailed,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_s, _r]),
      builder: (context, _) {
        final running = _r.phase == ToolPhase.running;
        return PopScope(
          canPop: !running,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && running) {
              showDoxoraSnackbar(context, message: l10n.splitBackBlocked);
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
                              l10n.splitTitle,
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

  // The options.

  Widget _options(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final source = _s.source;
    if (source == null) {
      return DoxoraEmptyState(
        icon: DoxoraIcons.split,
        title: l10n.splitTitle,
        message: l10n.splitEmptyBody,
        actionLabel: l10n.splitChoose,
        onAction: _pick,
      );
    }
    final block = _s.block;
    final ranges = _s.mode == SplitMode.ranges;
    final count = _s.outputCount;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSizes.gutterWide,
        DoxoraSpacing.s2,
        DoxoraSizes.gutterWide,
        DoxoraSpacing.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SourceCard(
            title: source.title,
            detail: switch (_s.sourceState) {
              SplitSourceState.ready => [
                l10n.splitSourcePages(_s.pageCount ?? 0),
                formatFileSize(source.sizeBytes, l10n, language),
              ].join(' · '),
              SplitSourceState.protected => l10n.splitSourceProtected,
              SplitSourceState.failed => l10n.splitLoadFailed,
              _ => l10n.splitLoading,
            },
            changeLabel: l10n.splitChange,
            onChange: _pick,
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          DoxoraSegmentedControl<SplitMode>(
            segments: [
              DoxoraSegment(
                value: SplitMode.ranges,
                label: l10n.splitModeRanges,
              ),
              DoxoraSegment(
                value: SplitMode.everyPage,
                label: l10n.splitModeEvery,
              ),
            ],
            selected: _s.mode,
            onChanged: _s.setMode,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          if (ranges)
            DoxoraTextField(
              label: l10n.splitRangesLabel,
              hint: l10n.splitRangesHint,
              controller: _ranges,
              errorText: _problemText(l10n),
              onChanged: _s.setRanges,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
            )
          else
            Text(
              l10n.splitEveryHelp,
              style: styles.body.copyWith(color: colors.textSecondary),
            ),
          if (ranges && _s.problem == null)
            Padding(
              padding: const EdgeInsets.only(top: DoxoraSpacing.s1),
              child: Text(
                l10n.splitRangesHelp,
                style: styles.bodySmall.copyWith(color: colors.textSecondary),
              ),
            ),
          const SizedBox(height: DoxoraSpacing.s3),
          Semantics(
            liveRegion: true,
            child: Text(
              count != null
                  ? l10n.splitCount(count)
                  : (ranges && !_s.parsed.ok ? '' : l10n.splitCountUnknown),
              style: styles.label.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          if (block == SplitBlock.tooMany)
            Padding(
              padding: const EdgeInsets.only(bottom: DoxoraSpacing.s2),
              child: DoxoraBanner(
                title: ranges
                    ? l10n.splitTooManyRanges(
                        count ?? 0,
                        SplitLimits.maxOutputs,
                      )
                    : l10n.splitTooManyPages(
                        count ?? 0,
                        SplitLimits.maxOutputs,
                      ),
              ),
            ),
          if (block == SplitBlock.loadFailed ||
              block == SplitBlock.notEnoughSpace ||
              block == SplitBlock.notEnoughMemory ||
              block == SplitBlock.resourcesUnknown)
            Padding(
              padding: const EdgeInsets.only(bottom: DoxoraSpacing.s2),
              child: DoxoraBanner(title: _blockText(l10n, language, block)),
            ),
          DoxoraTextField(
            label: l10n.splitNameLabel,
            controller: _name,
            errorText: switch (_s.nameProblem) {
              ExportNameProblem.empty => l10n.exportNameEmpty,
              ExportNameProblem.tooLong => l10n.exportNameTooLong,
              ExportNameProblem.badCharacters => l10n.exportNameBadCharacters,
              null => null,
            },
            onChanged: _s.setName,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DoxoraButton(
              label: l10n.splitAction,
              onPressed: _s.canSplit ? _start : null,
            ),
          ),
        ],
      ),
    );
  }

  /// Why the typed ranges are refused, in words.
  String? _problemText(AppLocalizations l10n) {
    final p = _s.problem;
    if (p == null) return null;
    return switch (p.kind) {
      PageRangeProblemKind.empty => null,
      PageRangeProblemKind.emptyItem => l10n.splitProblemEmptyItem,
      PageRangeProblemKind.invalidItem => l10n.splitProblemInvalid(p.text),
      PageRangeProblemKind.zero => l10n.splitProblemZero(p.text),
      PageRangeProblemKind.reversed => l10n.splitProblemReversed(p.text),
      PageRangeProblemKind.outOfRange => l10n.splitProblemOutOfRange(
        p.text,
        p.pageCount ?? _s.pageCount ?? 0,
      ),
      PageRangeProblemKind.duplicate => l10n.splitProblemDuplicate(
        '${p.first}',
      ),
      PageRangeProblemKind.overlap => l10n.splitProblemOverlap(
        '${p.first}',
        '${p.second}',
      ),
    };
  }

  String _blockText(AppLocalizations l10n, String language, SplitBlock block) {
    final verdict = _s.verdict;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    return switch (block) {
      SplitBlock.loadFailed => l10n.splitLoadFailed,
      SplitBlock.notEnoughSpace => l10n.splitErrorSpace(
        size(verdict?.needed),
        size(verdict?.available),
      ),
      SplitBlock.notEnoughMemory => l10n.splitErrorMemory(
        size(verdict?.needed),
        size(verdict?.available),
      ),
      _ => l10n.splitErrorResources,
    };
  }

  // Running.

  Widget _running(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _r.progress;
    final String label;
    if (p == null || p.stage == ToolStage.preparing) {
      label = l10n.splitOpening;
    } else if (p.stage == ToolStage.checking || p.stage == ToolStage.saving) {
      label = l10n.splitSaving;
    } else if (p.total > 0) {
      label = l10n.splitMaking((p.done + 1).clamp(1, p.total), p.total);
    } else {
      label = l10n.splitOpening;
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
    final made = _r.result!.documents;
    final bytes = made.fold<int>(0, (sum, d) => sum + d.sizeBytes);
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
              l10n.splitDoneTitle,
              textAlign: TextAlign.center,
              style: styles.title.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Text(
            l10n.splitDoneDetail(
              l10n.splitFiles(made.length),
              formatFileSize(bytes, l10n, language),
            ),
            textAlign: TextAlign.center,
            style: styles.headline.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Text(
            l10n.splitDoneNote,
            textAlign: TextAlign.center,
            style: styles.bodySmall.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s6),
          if (discarded) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.splitDeleted(made.length),
                textAlign: TextAlign.center,
                style: styles.body.copyWith(color: colors.textSecondary),
              ),
            ),
            const SizedBox(height: DoxoraSpacing.s2),
            DoxoraButton(
              label: l10n.splitUndo,
              kind: DoxoraButtonKind.tonal,
              onPressed: () => unawaited(_undo()),
            ),
          ] else
            DoxoraButton(
              label: l10n.splitDeleteAll(made.length),
              kind: DoxoraButtonKind.tonal,
              icon: DoxoraIcons.trash,
              onPressed: () => unawaited(_discard()),
            ),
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
      title: l10n.splitErrorTitle,
      message: _errorText(context),
      retryLabel: l10n.exportRetry,
      onRetry: () => unawaited(_r.retry()),
      backLabel: l10n.splitTitle,
      onBack: _r.backToOptions,
    );
  }

  String _errorText(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final name = _s.source?.title;
    String size(int? bytes) => formatFileSize(bytes ?? 0, l10n, language);
    return switch (_r.error) {
      ToolErrorCode.inputMissing => l10n.splitErrorMissing,
      ToolErrorCode.inputUnreadable =>
        name == null
            ? l10n.splitErrorUnreadableGeneric
            : l10n.splitErrorUnreadable(name),
      ToolErrorCode.passwordRequired ||
      ToolErrorCode.wrongPassword => l10n.splitErrorPassword,
      ToolErrorCode.inputChanged => l10n.splitErrorChanged,
      ToolErrorCode.outputInvalid => l10n.splitErrorInvalid,
      ToolErrorCode.noSpace => l10n.splitErrorNoSpace,
      ToolErrorCode.notEnoughSpace => l10n.splitErrorSpace(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.notEnoughMemory => l10n.splitErrorMemory(
        size(_r.errorNeeded),
        size(_r.errorAvailable),
      ),
      ToolErrorCode.resourcesUnknown => l10n.splitErrorResources,
      ToolErrorCode.pagesOutOfRange => l10n.splitErrorPages(
        _r.errorAvailable ?? 0,
      ),
      ToolErrorCode.tooManyOutputs => l10n.splitErrorTooMany(
        _r.errorNeeded ?? 0,
        _r.errorAvailable ?? SplitLimits.maxOutputs,
      ),
      ToolErrorCode.wrongInputCount ||
      ToolErrorCode.inputKind ||
      ToolErrorCode.writeFailed ||
      ToolErrorCode.tooLarge ||
      ToolErrorCode.nothingSmaller ||
      ToolErrorCode.unknown ||
      null => l10n.splitErrorUnknown,
    };
  }
}

/// The file being split: its name, how many pages it has and how big it is,
/// and the way to choose another.
class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.title,
    required this.detail,
    required this.changeLabel,
    required this.onChange,
  });

  final String title;
  final String detail;
  final String changeLabel;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(DoxoraRadius.md),
        border: Border.all(color: colors.borderSubtle),
      ),
      padding: const EdgeInsets.all(DoxoraSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DoxoraIcon(DoxoraIcons.file, color: colors.textSecondary),
              const SizedBox(width: DoxoraSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: styles.body.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: DoxoraSpacing.s1),
                    Text(
                      detail,
                      style: styles.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DoxoraButton(
              label: changeLabel,
              kind: DoxoraButtonKind.text,
              onPressed: onChange,
            ),
          ),
        ],
      ),
    );
  }
}

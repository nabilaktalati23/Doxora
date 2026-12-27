import 'dart:async';

import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/utils/digits.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_password_form.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The PDF viewer: the pages of one document, read-only, with the page in view,
/// a way to go to a page, and Share. A protected file asks for its password in a
/// sheet; a file that cannot be opened says so and offers Retry.
class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({
    super.key,
    required this.controller,
    required this.view,
    this.onShare,
  });

  final PdfViewerController controller;

  /// Draws the pages: the `pdfrx` viewer in the app, a fake in tests.
  final PdfReadingView view;

  /// Shares the document; null hides the button.
  final VoidCallback? onShare;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  PdfViewerController get _c => widget.controller;
  bool _asking = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChanged);
    unawaited(_c.open());
  }

  @override
  void dispose() {
    _c.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (_c.gaveUp && !_left) {
      _left = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return;
    }
    if (_c.phase == PdfViewerPhase.needsPassword && !_asking) {
      _asking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final password = await showDoxoraBottomSheet<String>(
          context,
          title: AppLocalizations.of(context).viewerPasswordTitle,
          builder: (_) => PdfPasswordForm(
            title: _c.document.title,
            wrong: _c.wrongPassword,
          ),
        );
        _asking = false;
        if (!mounted) return;
        if (password == null) {
          _c.cancelPassword();
        } else {
          await _c.submitPassword(password);
        }
      });
    }
  }

  Future<void> _goTo() async {
    final page = await showDoxoraBottomSheet<int>(
      context,
      title: AppLocalizations.of(context).viewerGoToPage,
      builder: (_) => _GoToForm(pageCount: _c.pageCount, current: _c.page),
    );
    if (page != null) await _c.goTo(page);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final ready = _c.phase == PdfViewerPhase.ready;
        return Scaffold(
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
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
                            if (ready && _c.pageCount > 0)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  l10n.scanViewPageOf(_c.page, _c.pageCount),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: styles.label.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (ready && _c.pageCount > 1)
                        DoxoraIconButton(
                          icon: DoxoraIcons.list,
                          semanticLabel: l10n.viewerGoToPage,
                          onPressed: _goTo,
                        ),
                      if (widget.onShare != null)
                        DoxoraIconButton(
                          icon: DoxoraIcons.share,
                          semanticLabel: l10n.filesActionShare,
                          onPressed: widget.onShare,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  // Opening, the password, a failure and the pages arrive in
                  // their turn.
                  child: DoxoraStateSwitcher(
                    animateSize: false,
                    rise: false,
                    child: KeyedSubtree(
                      key: ValueKey<Object>(_c.phase),
                      child: _body(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    switch (_c.phase) {
      case PdfViewerPhase.ready:
        return widget.view.build(
          context,
          _c.pdf!,
          listener: PdfViewListener(
            pageChanged: _c.pageChanged,
            ready: _c.ready,
          ),
          background: colors.bgSurfaceAlt,
        );
      case PdfViewerPhase.failed:
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DoxoraSpacing.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DoxoraIcon(
                  DoxoraIcons.alert,
                  size: 40,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: DoxoraSpacing.s4),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    l10n.viewerFailedTitle,
                    textAlign: TextAlign.center,
                    style: styles.title.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(height: DoxoraSpacing.s2),
                Text(
                  _c.failure == PdfOpenErrorCode.unreadable
                      ? l10n.viewerFailedUnreadable
                      : l10n.viewerFailedDamaged,
                  textAlign: TextAlign.center,
                  style: styles.body.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: DoxoraSpacing.s6),
                DoxoraButton(
                  label: l10n.viewerRetry,
                  kind: DoxoraButtonKind.tonal,
                  onPressed: _c.retry,
                ),
              ],
            ),
          ),
        );
      case PdfViewerPhase.opening || PdfViewerPhase.needsPassword:
        return Center(
          child: Semantics(
            label: l10n.viewerOpening,
            liveRegion: true,
            child: DoxoraSpinner(color: colors.brandPrimary),
          ),
        );
    }
  }
}

/// The page number question.
class _GoToForm extends StatefulWidget {
  const _GoToForm({required this.pageCount, required this.current});

  final int pageCount;
  final int current;

  @override
  State<_GoToForm> createState() => _GoToFormState();
}

class _GoToFormState extends State<_GoToForm> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.current}',
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go() {
    final page = int.tryParse(asciiDigits(_controller.text.trim()));
    if (page == null || page < 1 || page > widget.pageCount) {
      setState(
        () =>
            _error = AppLocalizations.of(context)
                .viewerPageNumberInvalid(widget.pageCount),
      );
      return;
    }
    Navigator.of(context).pop(page);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: DoxoraSizes.gutterWide,
        right: DoxoraSizes.gutterWide,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DoxoraTextField(
            label: l10n.viewerPageNumberLabel,
            controller: _controller,
            errorText: _error,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              // Western, Arabic-Indic and Persian digits.
              FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
            ],
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _go(),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          // A Wrap, so that two buttons at a large text size go on two lines.
          Wrap(
            alignment: WrapAlignment.end,
            spacing: DoxoraSpacing.s2,
            runSpacing: DoxoraSpacing.s2,
            children: [
              DoxoraButton(
                label: l10n.actionCancel,
                kind: DoxoraButtonKind.text,
                onPressed: () => Navigator.of(context).pop(),
              ),
              DoxoraButton(label: l10n.viewerGo, onPressed: _go),
            ],
          ),
        ],
      ),
    );
  }
}

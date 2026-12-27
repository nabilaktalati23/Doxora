import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/data/trash_service.dart';
import 'package:document_app/features/documents/presentation/document_formatting.dart';
import 'package:document_app/features/documents/presentation/document_thumbnail_view.dart';
import 'package:document_app/features/documents/presentation/files_sheets.dart';
import 'package:document_app/features/documents/presentation/trash_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The trash: the documents that were deleted, how many days each has left,
/// and for each of them Restore or Delete for good; the menu at the top empties
/// the trash. Nothing here deletes without a confirmation.
class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key, required this.controller});

  final TrashController controller;

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

enum _Action { restore, deleteForever }

class _TrashScreenState extends State<TrashScreen> {
  /// Which documents have come in already: a list plays its entrance once.
  final DoxoraEntranceLedger _entrance = DoxoraEntranceLedger();

  TrashController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.load();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  void _say(String message) => showDoxoraSnackbar(context, message: message);

  Future<void> _choose(TrashedDocument item) async {
    final l10n = _l10n;
    final action = await showActionsSheet<_Action>(
      context,
      title: item.document.title,
      actions: [
        SheetAction(_Action.restore, l10n.trashRestore, DoxoraIcons.rotateL),
        SheetAction(
          _Action.deleteForever,
          l10n.trashDeleteForever,
          DoxoraIcons.trash,
          destructive: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.restore:
        final ok = await _c.restore(item.document.id);
        if (mounted) _say(ok ? l10n.trashRestored(1) : l10n.filesActionFailed);
      case _Action.deleteForever:
        final yes = await showDoxoraDeleteDialog(
          context,
          title: l10n.trashDeleteTitle,
          message: l10n.trashDeleteMessage(item.document.title),
          confirmLabel: l10n.filesActionDelete,
          cancelLabel: l10n.actionCancel,
        );
        if (!yes || !mounted) return;
        final ok = await _c.deleteForever(item.document.id);
        if (mounted) _say(ok ? l10n.trashDeleted(1) : l10n.filesActionFailed);
    }
  }

  Future<void> _empty() async {
    final l10n = _l10n;
    final count = _c.items.length;
    final yes = await showDoxoraDeleteDialog(
      context,
      title: l10n.trashEmptyConfirmTitle,
      message: l10n.trashEmptyConfirmMessage(count),
      confirmLabel: l10n.trashEmptyAction,
      cancelLabel: l10n.actionCancel,
    );
    if (!yes || !mounted) return;
    final result = await _c.emptyTrash();
    if (!mounted || result == null) return;
    _say(
      result.failed > 0 ? l10n.trashPartial : l10n.trashDeleted(result.deleted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final l10n = _l10n;
    return Scaffold(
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
                          l10n.trashTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: styles.headline.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    if (_c.items.isNotEmpty)
                      DoxoraIconButton(
                        icon: DoxoraIcons.trash,
                        semanticLabel: l10n.trashEmptyAction,
                        onPressed: _c.busy ? null : _empty,
                      ),
                  ],
                ),
              ),
              Expanded(child: _body(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = _l10n;
    switch (_c.status) {
      case TrashStatus.loading:
        return DoxoraSkeletonList(semanticLabel: l10n.filesLoadingLabel);
      case TrashStatus.failed:
        return DoxoraErrorState(
          title: l10n.filesErrorTitle,
          message: l10n.filesErrorMessage,
          actionLabel: l10n.filesRetry,
          onAction: _c.load,
        );
      case TrashStatus.ready:
        break;
    }
    if (_c.items.isEmpty) {
      return DoxoraEmptyState(
        icon: DoxoraIcons.trash,
        title: l10n.trashEmptyTitle,
        message: l10n.trashEmptyMessage(TrashService.defaultRetention.inDays),
      );
    }
    final language = Localizations.localeOf(context).languageCode;
    final now = _c.now;
    _entrance.begin(present: [for (final i in _c.items) i.document.id]);
    return ListView(
      padding: const EdgeInsets.only(bottom: DoxoraSpacing.s6),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DoxoraSizes.gutter,
            DoxoraSpacing.s2,
            DoxoraSizes.gutter,
            DoxoraSpacing.s2,
          ),
          child: DoxoraBanner(
            title: l10n.trashNote(TrashService.defaultRetention.inDays),
          ),
        ),
        for (final item in _c.items) _row(item, language, now),
      ],
    );
  }

  Widget _row(TrashedDocument item, String language, DateTime now) {
    final l10n = _l10n;
    final place = _entrance.claim(item.document.id);
    return DoxoraAppear(
      key: ValueKey(item.document.id),
      index: place,
      animate: place != null,
      rise: 10,
      child: DoxoraDocumentRow(
        title: item.document.title,
        thumbnail: DocumentThumbnailView(
          document: item.document,
          imageFile: _c.fileOf(item.document),
        ),
        meta: [
          l10n.trashDaysLeft(item.daysLeft(now)),
          item.document.isScanWithoutPdf
              ? l10n.pagesCount(item.document.pageCount ?? 0)
              : formatFileSize(item.document.sizeBytes, l10n, language),
        ],
        onTap: _c.busy ? null : () => _choose(item),
        onMore: _c.busy ? null : () => _choose(item),
        moreLabel: l10n.filesMoreOptions,
      ),
    );
  }
}

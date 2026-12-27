import 'package:document_app/core/design/components/doxora_grouped_list.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/layout/screen_title_bar.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The Tools tab: the tools that exist, in the groups of the approved design,
/// and nothing else. A tool that is not built has no row (Searchable PDF, Images
/// to PDF and PDF to images get theirs when they are built), so no row ever says
/// that it is not available.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({
    super.key,
    required this.onSettings,
    required this.onMerge,
    required this.onSplit,
    required this.onRotate,
    required this.onReorder,
    required this.onExtract,
    required this.onCompress,
    required this.onExtractText,
    required this.onAssistant,
  });

  final VoidCallback onSettings;

  /// Open the tool of each row.
  final VoidCallback onMerge;
  final VoidCallback onSplit;
  final VoidCallback onRotate;
  final VoidCallback onReorder;
  final VoidCallback onExtract;
  final VoidCallback onCompress;
  final VoidCallback onExtractText;
  final VoidCallback onAssistant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    DoxoraGroupRow row(DoxoraIconData icon, String label, VoidCallback onTap) =>
        DoxoraGroupRow(icon: icon, label: label, onTap: onTap);
    return ListView(
      padding: const EdgeInsets.only(bottom: DoxoraSpacing.s6),
      children: [
        // The title and the groups come in one after the other.
        DoxoraAppear(
          index: 0,
          child: ScreenTitleBar(
            title: l10n.navTools,
            actions: [
              DoxoraIconButton(
                icon: DoxoraIcons.gear,
                semanticLabel: l10n.settingsTitle,
                onPressed: onSettings,
              ),
            ],
          ),
        ),
        DoxoraAppear(
          index: 1,
          child: DoxoraGroupedList(
            title: l10n.toolsGroupAssistant,
            children: [
              row(DoxoraIcons.globe, l10n.toolsRowAssistant, onAssistant),
            ],
          ),
        ),
        DoxoraAppear(
          index: 2,
          child: DoxoraGroupedList(
            title: l10n.toolsGroupOrganize,
            children: [
              row(DoxoraIcons.merge, l10n.toolsRowMerge, onMerge),
              row(DoxoraIcons.split, l10n.toolsRowSplit, onSplit),
              row(DoxoraIcons.rotate, l10n.toolsRowRotate, onRotate),
              row(DoxoraIcons.drag, l10n.toolsRowReorder, onReorder),
              row(DoxoraIcons.extract, l10n.toolsRowExtract, onExtract),
            ],
          ),
        ),
        DoxoraAppear(
          index: 3,
          child: DoxoraGroupedList(
            title: l10n.toolsGroupOptimize,
            children: [
              row(DoxoraIcons.compress, l10n.toolsRowCompress, onCompress),
            ],
          ),
        ),
        DoxoraAppear(
          index: 4,
          child: DoxoraGroupedList(
            title: l10n.toolsGroupRecognize,
            children: [
              row(DoxoraIcons.ocr, l10n.toolsRowExtractText, onExtractText),
            ],
          ),
        ),
      ],
    );
  }
}

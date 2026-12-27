import 'package:document_app/core/design/components/doxora_section_header.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/feedback/not_available.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/home/presentation/assistant_home_card.dart';
import 'package:document_app/features/home/presentation/home_app_bar.dart';
import 'package:document_app/features/home/presentation/home_greeting.dart';
import 'package:document_app/features/home/presentation/home_recent_documents.dart';
import 'package:document_app/features/home/presentation/scan_hero_card.dart';
import 'package:document_app/features/home/presentation/tool_shortcuts_row.dart';
import 'package:document_app/features/settings/settings_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Home, the first screen at every launch and the "Desk" tab of the app shell:
/// the greeting, the scan card, the PDF tool shortcuts and the recent
/// documents.
///
/// It is the page only, a scrolling column: the shell around it gives it the
/// screen (background, safe areas, status bar) and the navigation, and needs a
/// `Material` above it, which any `Scaffold` is.
///
/// Settings, the scanner and the PDF tool shortcuts lead somewhere. The shortcuts
/// are the tools that exist (Merge, Split, Compress) and open them through
/// [onMerge], [onSplit] and [onCompress], which belong to the shell; "All tools"
/// goes to the Tools tab through [onAllTools]. The Recent section shows the
/// documents that are really in [library], or an empty state with an import
/// button. The scan card asks
/// [onScan] to open the scanner; if a callback is not given, its control says
/// so like the rest. [clock] is for tests: it decides the greeting.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.localeController,
    this.clock,
    this.onScan,
    this.onMerge,
    this.onSplit,
    this.onCompress,
    this.onAllTools,
    this.library,
    this.onOpenDocument,
    this.onSeeAll,
    this.onAssistant,
  });

  final LocaleController localeController;
  final DateTime Function()? clock;

  /// Opens the scanner.
  final VoidCallback? onScan;

  /// Open the tool of the shortcut.
  final VoidCallback? onMerge;
  final VoidCallback? onSplit;
  final VoidCallback? onCompress;

  /// Goes to the Tools tab.
  final VoidCallback? onAllTools;

  /// The documents of the person, for the Recent section; without it the
  /// section shows nothing.
  final DocumentLibrary? library;

  /// Opens a document of the Recent section.
  final void Function(Document document)? onOpenDocument;

  /// Goes to the Files tab.
  final VoidCallback? onSeeAll;

  /// Opens the document assistant (the robot).
  final VoidCallback? onAssistant;

  String _greeting(AppLocalizations l10n) {
    final hour = (clock ?? DateTime.now)().hour;
    if (hour >= 5 && hour < 12) return l10n.homeGreetingMorning;
    if (hour >= 12 && hour < 18) return l10n.homeGreetingAfternoon;
    return l10n.homeGreetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void notAvailable() => showNotAvailable(context);
    // The sections come in one after the other when Home first draws (the
    // first four in turn, the rest with the fourth): the launch of the app.
    Widget step(int index, Widget child) =>
        DoxoraAppear(index: index, child: child);
    return ListView(
      padding: const EdgeInsets.only(bottom: DoxoraSpacing.s6),
      children: [
        step(
          0,
          HomeAppBar(
            settingsLabel: l10n.settingsTitle,
            onSettings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    SettingsScreen(localeController: localeController),
              ),
            ),
          ),
        ),
        step(
          1,
          HomeGreeting(
            greeting: _greeting(l10n),
            privacy: l10n.homePrivacyLine,
          ),
        ),
        step(
          2,
          ScanHeroCard(
            title: l10n.homeScanTitle,
            subtitle: l10n.homeScanSubtitle,
            onPressed: onScan ?? notAvailable,
          ),
        ),
        const SizedBox(height: DoxoraSpacing.s3),
        step(
          3,
          AssistantHomeCard(
            title: l10n.assistantTitle,
            subtitle: l10n.homeAssistantSubtitle,
            onPressed: onAssistant ?? notAvailable,
          ),
        ),
        step(
          4,
          DoxoraSectionHeader(
            title: l10n.homePdfToolsTitle,
            actionLabel: l10n.homeAllTools,
            onAction: onAllTools ?? notAvailable,
          ),
        ),
        step(
          4,
          ToolShortcutsRow(
            tools: [
              ToolShortcut(
                icon: DoxoraIcons.merge,
                label: l10n.toolMerge,
                onPressed: onMerge ?? notAvailable,
              ),
              ToolShortcut(
                icon: DoxoraIcons.split,
                label: l10n.toolSplit,
                onPressed: onSplit ?? notAvailable,
              ),
              ToolShortcut(
                icon: DoxoraIcons.compress,
                label: l10n.toolCompress,
                onPressed: onCompress ?? notAvailable,
              ),
            ],
          ),
        ),
        step(
          5,
          DoxoraSectionHeader(
            title: l10n.homeRecentTitle,
            actionLabel: l10n.homeSeeAll,
            onAction: onSeeAll ?? notAvailable,
          ),
        ),
        if (library != null)
          step(
            5,
            HomeRecentDocuments(
              library: library!,
              onOpen: onOpenDocument ?? (_) => notAvailable(),
            ),
          ),
      ],
    );
  }
}

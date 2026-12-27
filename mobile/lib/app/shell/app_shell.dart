import 'package:document_app/app/shell/open_settings.dart';
import 'package:document_app/app/shell/shell_destinations.dart';
import 'package:document_app/app/shell/shell_navigation.dart';
import 'package:document_app/app/shell/shell_tab_stack.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/feedback/not_available.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/assistant/presentation/open_assistant.dart';
import 'package:document_app/features/documents/presentation/open_library_document.dart';
import 'package:document_app/features/ocr/presentation/open_ocr.dart';
import 'package:document_app/features/pdf_tools/presentation/open_merge.dart';
import 'package:document_app/features/pdf_tools/presentation/open_compress.dart';
import 'package:document_app/features/pdf_tools/presentation/open_extract.dart';
import 'package:document_app/features/pdf_tools/presentation/open_reorder.dart';
import 'package:document_app/features/pdf_tools/presentation/open_rotate.dart';
import 'package:document_app/features/pdf_tools/presentation/open_split.dart';
import 'package:document_app/features/documents/presentation/files_screen.dart';
import 'package:document_app/features/home/home_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tools_screen.dart';
import 'package:document_app/features/scanner/data/camerax_camera_source.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of the app: the three places (Desk, Files, Tools) and the
/// navigation between them.
///
/// Under 600 dp the navigation is a bar at the bottom; from 600 dp it is a rail
/// at the start. Each place keeps its state while another is shown, and
/// changing place fades the new one in (nothing moves with reduced motion).
/// The shell owns the one `Scaffold`, so a message such as "not available yet"
/// is drawn once, above the bar, and goes away when the place changes.
///
/// Settings opens over the shell from the button of each place, and the
/// scanner from the scan card of Desk.
/// [clock] is for tests: it decides the greeting of Desk.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.localeController,
    this.library,
    this.clock,
    this.createCamera,
    this.createFinder,
  });

  final LocaleController localeController;

  /// The documents of the app, for the Files tab. Without one the tab says
  /// that it cannot load them.
  final DocumentLibrary? library;
  final DateTime Function()? clock;

  /// Makes the camera the scanner opens (the phone's camera by default; a fake
  /// in tests).
  final CameraFactory? createCamera;

  /// Starts the scanner's page finder (a fake in tests).
  final FinderFactory? createFinder;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  ShellDestination _selected = ShellDestination.desk;

  late final DocumentLibrary _library =
      widget.library ?? DocumentLibrary.unavailable();

  void _select(ShellDestination destination) {
    if (destination == _selected) return;
    // A message belongs to the place it was said in.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _selected = destination);
  }

  /// Opens a PDF tool of the library, or says so if there is no library.
  void _tool(BuildContext context, void Function() open) =>
      _library.storage == null ? showNotAvailable(context) : open();

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final wide = MediaQuery.sizeOf(context).width >= DoxoraSizes.wideBreakpoint;
    final tabs = ShellTabStack(
      index: _selected.index,
      builders: [
        (context) => HomeScreen(
          localeController: widget.localeController,
          clock: widget.clock,
          onScan: () => openScanner(
            context,
            createCamera: widget.createCamera ?? CameraXCameraSource.new,
            createFinder: widget.createFinder,
            library: _library,
          ),
          onMerge: () => _tool(
            context,
            () => openMerge(context, library: _library, pickAtStart: true),
          ),
          onSplit: () => _tool(
            context,
            () => openSplit(context, library: _library, pickAtStart: true),
          ),
          onCompress: () =>
              _tool(context, () => openCompress(context, library: _library)),
          onAllTools: () => _select(ShellDestination.tools),
          library: _library,
          onOpenDocument: (document) => openLibraryDocument(
            context,
            library: _library,
            document: document,
          ),
          onSeeAll: () => _select(ShellDestination.files),
          onAssistant: () =>
              _tool(context, () => openAssistant(context, library: _library)),
        ),
        (context) => FilesScreen(
          library: _library,
          onSettings: () => openSettings(context, widget.localeController),
        ),
        (context) => ToolsScreen(
          onMerge: () => _tool(
            context,
            () => openMerge(context, library: _library, pickAtStart: true),
          ),
          onSplit: () => _tool(
            context,
            () => openSplit(context, library: _library, pickAtStart: true),
          ),
          onRotate: () =>
              _tool(context, () => openRotate(context, library: _library)),
          onReorder: () =>
              _tool(context, () => openReorder(context, library: _library)),
          onExtract: () =>
              _tool(context, () => openExtract(context, library: _library)),
          onCompress: () =>
              _tool(context, () => openCompress(context, library: _library)),
          onExtractText: () =>
              _tool(context, () => pickAndOpenOcr(context, library: _library)),
          onAssistant: () =>
              _tool(context, () => openAssistant(context, library: _library)),
          onSettings: () => openSettings(context, widget.localeController),
        ),
      ],
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The status bar is drawn over the page, so its icons follow the theme.
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: colors.bgCanvas.withValues(alpha: 0)),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: wide
              ? Row(
                  children: [
                    ShellNavigationRail(
                      selected: _selected,
                      onSelected: _select,
                    ),
                    Expanded(child: tabs),
                  ],
                )
              : tabs,
        ),
        bottomNavigationBar: wide
            ? null
            : ShellNavigationBar(selected: _selected, onSelected: _select),
      ),
    );
  }
}

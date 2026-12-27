import 'dart:io';

import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/features/scanner/presentation/scan_page_viewer.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the pages of a scanned document: a grid of its captured pages, and from
/// it each page in full screen. Read-only: nothing here changes a page or a file.
Future<void> openScanPages(
  BuildContext context, {
  required DocumentLibrary library,
  required Document document,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ScanPagesScreen(library: library, document: document),
    ),
  );
}

/// The same, for a scanned document known only by its id (the message after a
/// scan). Does nothing if the document or the storage is gone.
Future<void> openScanPagesById(
  BuildContext context, {
  required DocumentLibrary library,
  required String documentId,
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final document = await storage.documents.get(documentId);
  if (document == null || !context.mounted) return;
  await openScanPages(context, library: library, document: document);
}

/// What the pages screen has to show.
sealed class _PagesState {
  const _PagesState();
}

class _Loading extends _PagesState {
  const _Loading();
}

class _Failed extends _PagesState {
  const _Failed();
}

/// The pages of one scanned document, in order, as small pictures with their
/// numbers. The pictures are read from the saved originals at the size they are
/// shown, never decoded whole. Pressing one opens it in full screen.
class ScanPagesScreen extends StatefulWidget {
  const ScanPagesScreen({
    super.key,
    required this.library,
    required this.document,
  });

  final DocumentLibrary library;
  final Document document;

  @override
  State<ScanPagesScreen> createState() => _ScanPagesScreenState();
}

class _ScanPagesScreenState extends State<ScanPagesScreen> {
  _PagesState _state = const _Loading();
  Stream<List<ScanPage>>? _stream;
  DocumentStorage? _storage;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      await widget.library.start();
    } catch (_) {
      // Reported below, through the state of the library.
    }
    final storage = widget.library.storage;
    if (!mounted) return;
    if (storage == null) {
      setState(() => _state = const _Failed());
      return;
    }
    setState(() {
      _storage = storage;
      _stream = storage.pages.watchPagesOf(widget.document.id);
    });
  }

  // The photos as they were taken, never the processed pictures of an export.
  File _fileOf(ScanPage page) => _storage!.storage.resolve(page.originalPath);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stream = _stream;
    return Scaffold(
      appBar: AppBar(title: Text(widget.document.title)),
      body: SafeArea(
        child: stream == null
            ? (_state is _Failed
                  ? _Message(text: l10n.scanViewOpenFailed)
                  : const Center(child: DoxoraSpinner()))
            : StreamBuilder<List<ScanPage>>(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _Message(text: l10n.scanViewOpenFailed);
                  }
                  final pages = snapshot.data;
                  if (pages == null) {
                    return const Center(child: DoxoraSpinner());
                  }
                  if (pages.isEmpty) {
                    return _Message(text: l10n.scanViewEmpty);
                  }
                  return _Grid(
                    pages: pages,
                    fileOf: _fileOf,
                    onOpen: (index) => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) => ScanPageViewer(
                          pages: pages,
                          fileOf: _fileOf,
                          initialIndex: index,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DoxoraSpacing.s6),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: styles.body.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }
}

class _Grid extends StatefulWidget {
  const _Grid({
    required this.pages,
    required this.fileOf,
    required this.onOpen,
  });

  final List<ScanPage> pages;
  final File Function(ScanPage page) fileOf;
  final ValueChanged<int> onOpen;

  /// The width of a tile and the ratio of a sheet of paper.
  static const double _tile = 150;
  static const double _ratio = 0.72;

  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends State<_Grid> {
  /// Which pages have come in already: they come in once, not at every scroll.
  final DoxoraEntranceLedger _entrance = DoxoraEntranceLedger();

  List<ScanPage> get pages => widget.pages;
  File Function(ScanPage page) get fileOf => widget.fileOf;
  ValueChanged<int> get onOpen => widget.onOpen;

  static const double _tile = _Grid._tile;
  static const double _ratio = _Grid._ratio;

  @override
  Widget build(BuildContext context) {
    _entrance.begin(present: [for (final p in pages) p.id]);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / _tile).floor().clamp(2, 6);
        return GridView.builder(
          padding: const EdgeInsets.all(DoxoraSpacing.s3),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: DoxoraSpacing.s3,
            crossAxisSpacing: DoxoraSpacing.s3,
            childAspectRatio: _ratio,
          ),
          itemCount: pages.length,
          itemBuilder: (context, index) {
            final place = _entrance.claim(pages[index].id);
            return DoxoraAppear(
              key: ValueKey(pages[index].id),
              index: place,
              animate: place != null,
              rise: 10,
              child: _PageTile(
                number: index + 1,
                file: fileOf(pages[index]),
                onTap: () => onOpen(index),
              ),
            );
          },
        );
      },
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.number,
    required this.file,
    required this.onTap,
  });

  final int number;
  final File file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final radius = BorderRadius.circular(DoxoraRadius.md);
    return Semantics(
      button: true,
      label: l10n.scanViewPageNumber(number),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: radius,
                border: Border.all(color: colors.borderSubtle),
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Image.file(
                  file,
                  fit: BoxFit.cover,
                  cacheWidth: 360,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      '?',
                      style: styles.headline.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: DoxoraSpacing.s2,
              bottom: DoxoraSpacing.s2,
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
          ],
        ),
      ),
    );
  }
}

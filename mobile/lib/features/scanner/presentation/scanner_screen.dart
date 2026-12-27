import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_routes.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/scanner/data/camerax_camera_source.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/scanner/data/file_scan_recording.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/scan_recording.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/page_tracker.dart';
import 'package:document_app/features/scanner/presentation/scan_frame_overlay.dart';
import 'package:document_app/features/scanner/presentation/scan_page_stack.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/scanner/presentation/scan_pages_screen.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:document_app/features/scanner/presentation/scanner_controls.dart';
import 'package:document_app/features/scanner/presentation/scanner_status_view.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Makes the camera the scanner uses; replaced by a fake in tests.
typedef CameraFactory = CameraSource Function();

/// Makes the session that saves the pages of a visit; [title] names a new scan.
typedef ScanSessionFactory = ScanSession Function(ScanTitle title);

/// Opens the scanner over the whole shell, the way Settings opens: Back, the
/// close button and Done return to the tab that was open, and, if pages were
/// taken, say that they are saved. With [appendTo], the pages are added to that
/// scanned document instead of a new one.
///
/// Started from the editor, it takes the pages of a scan that exists: with
/// [appendTo] it adds pages and with [replacePageId] it takes one picture in
/// place of that page and closes (a retake). Then it only returns what was
/// saved ([openEditor] is false): the editor that started it is still there.
/// Returns the outcome, or null if nothing was saved.
Future<ScanOutcome?> openScanner(
  BuildContext context, {
  CameraFactory createCamera = CameraXCameraSource.new,
  FinderFactory? createFinder,
  DocumentLibrary? library,
  ScanSessionFactory? createSession,
  String? appendTo,
  String? replacePageId,
  int? retakeNumber,
  bool openEditor = true,
  ImageProcessor? editorProcessor,
}) async {
  final session =
      createSession ??
      (ScanTitle title) => StorageScanSession(
        openStorage: () async {
          final source = library ?? DocumentLibrary.unavailable();
          await source.start();
          final storage = source.storage;
          if (storage == null) throw StateError('the storage is not open');
          return storage;
        },
        title: title,
        appendTo: appendTo,
        replacePageId: replacePageId,
      );
  final outcome = await Navigator.of(context).push<ScanOutcome>(
    // The camera is a place of its own: it comes up, it does not slide in.
    DoxoraRoutes.rise<ScanOutcome>(
      (_) => ScannerScreen(
        createCamera: createCamera,
        createFinder: createFinder,
        createSession: session,
        retakeNumber: replacePageId == null ? null : retakeNumber,
      ),
    ),
  );
  if (!openEditor) return outcome;
  final source = library;
  // Done opens the editor on the scan at once: scan, then edit. The pages are
  // already saved, so there is nothing to wait for.
  if (outcome != null && outcome.done && source != null && context.mounted) {
    await openDocumentEditor(
      context,
      library: source,
      documentId: outcome.documentId,
      processor: editorProcessor ?? const DartImageProcessor(),
    );
    return outcome;
  }
  if (outcome != null && context.mounted) {
    final l10n = AppLocalizations.of(context);
    await showDoxoraSnackbar(
      context,
      message: l10n.scannerSaved(outcome.pageCount),
      // The pages can be opened from the message; with no library (a test or a
      // tool) there is nothing to open them from.
      actionLabel: source == null ? null : l10n.scannerView,
      onAction: source == null
          ? null
          : () {
              if (!context.mounted) return;
              openScanPagesById(
                context,
                library: source,
                documentId: outcome.documentId,
              );
            },
    );
  }
  return outcome;
}

/// The scanner: the camera inside the app, with the frame of the identity around
/// the page the finder sees, a light, and a shutter.
///
/// The screen is kept upright while it is open (the page finder and the frame
/// are laid out for a phone held upright). It lets go of the camera when the app
/// goes to the background and takes it again when it comes back, so the camera is
/// never held, or its light left on, out of sight.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.createCamera,
    required this.createSession,
    this.retakeNumber,
    this.createFinder,
    this.createTracker,
  });

  final CameraFactory createCamera;

  /// Makes the session that saves each page the moment it is taken.
  final ScanSessionFactory createSession;

  /// Set when the scanner takes one new picture of a page that exists (the
  /// number of that page): it says so, shows no stack or Done, and closes after
  /// the picture.
  final int? retakeNumber;

  /// Starts the page finder; the live one by default, a fake in tests.
  final FinderFactory? createFinder;

  /// Makes the tracker that steadies the page frame; the default one unless a
  /// test needs a page to count as still at once.
  final PageTracker Function()? createTracker;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final ScannerController _controller;

  /// The countdown to the automatic picture: it runs while the controller says
  /// the page is held still, and the picture is taken when it ends.
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: ScannerController.autoCaptureHold,
  );
  bool _wasInBackground = false;

  /// The flash of the shutter: a white veil over the picture that fades away.
  // At rest it is at 1, which is no veil; a capture runs it from 0 (a full
  // veil) up to 1.
  late final AnimationController _flash = AnimationController(
    vsync: this,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    _controller = ScannerController(
      camera: widget.createCamera(),
      session: widget.createSession(
        (now) => AppLocalizations.of(context).scannerDocumentTitle(now, now),
      ),
      finderFactory: widget.createFinder,
      tracker: widget.createTracker?.call(),
      recordingFactory: scannerRecording ? FileScanRecording.open : null,
    );
    WidgetsBinding.instance.addObserver(this);
    _controller.armed.addListener(_onArmed);
    _countdown.addStatusListener(_onCountdownStatus);
    _controller.start();
  }

  void _onArmed() {
    if (_controller.armed.value) {
      _countdown.forward(from: 0);
    } else {
      _countdown.stop();
      _countdown.value = 0;
    }
  }

  void _onCountdownStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _countdown.value = 0;
    if (_controller.armed.value && mounted) _shoot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasInBackground = true;
      _controller.pause();
    } else if (state == AppLifecycleState.resumed && _wasInBackground) {
      _wasInBackground = false;
      _controller.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.armed.removeListener(_onArmed);
    _countdown.dispose();
    _flash.dispose();
    _controller.dispose();
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  Future<void> _shoot() async {
    HapticFeedback.mediumImpact();
    final motion = DoxoraMotionTheme.of(context);
    if (!motion.reduced) {
      _flash
        ..duration = motion.moderate
        ..forward(from: 0);
    }
    final photo = await _controller.capture();
    if (photo != null && widget.retakeNumber != null && mounted) {
      _done();
      return;
    }
    if (photo == null && mounted && _controller.captureFailed) {
      final l10n = AppLocalizations.of(context);
      showDoxoraSnackbar(
        context,
        message: _controller.saveFailed
            ? l10n.scannerSaveFailed
            : l10n.scannerCaptureFailed,
      );
    }
  }

  /// Leaves the scanner. The pages taken are already saved, so closing, Back
  /// and Done all keep them; the outcome lets the screen behind say so.
  void _leave() => Navigator.of(context).pop(_controller.session.outcome);

  void _close() => _leave();

  /// Done: leaves like Close, and tells the screen behind that the person has
  /// finished taking pages, so that the editor opens.
  void _done() =>
      Navigator.of(context).pop(_controller.session.outcome?.asDone());

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => switch (_controller.stage) {
        ScannerStage.starting || ScannerStage.ready => _camera(context),
        final stage => ScannerStatusView(
          stage: stage,
          onRetry: _controller.start,
          onClose: _close,
        ),
      },
    );
  }

  Widget _camera(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final ready = _controller.stage == ScannerStage.ready;
    final flashLabel = switch (_controller.flash) {
      FlashSetting.off => l10n.scannerFlashOff,
      FlashSetting.auto => l10n.scannerFlashAuto,
      FlashSetting.torch => l10n.scannerFlashTorch,
    };
    final styles = DoxoraTextTheme.of(context);
    // A retake shows no stack and no Done: it takes one picture and closes.
    final count = widget.retakeNumber == null ? _controller.captured : 0;
    final topPage = _controller.pages.isEmpty ? null : _controller.pages.last;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: colors.scannerChrome,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: Scaffold(
          backgroundColor: colors.scannerChrome,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DoxoraSpacing.s2,
                    vertical: DoxoraSpacing.s1,
                  ),
                  child: Row(
                    children: [
                      ChromeIconButton(
                        icon: DoxoraIcons.close,
                        label: l10n.scannerClose,
                        onPressed: _close,
                      ),
                      Expanded(
                        child: widget.retakeNumber == null
                            ? const SizedBox.shrink()
                            : Center(
                                child: Text(
                                  l10n.scannerRetake(widget.retakeNumber!),
                                  style: styles.label.copyWith(
                                    color: colors.scannerOnChrome,
                                  ),
                                ),
                              ),
                      ),
                      ChromeIconButton(
                        icon: DoxoraIcons.scan,
                        label: _controller.autoCapture
                            ? l10n.scannerAutoCaptureOn
                            : l10n.scannerAutoCaptureOff,
                        active: _controller.autoCapture,
                        onPressed: ready
                            ? () => _controller.setAutoCapture(
                                !_controller.autoCapture,
                              )
                            : null,
                      ),
                      ChromeIconButton(
                        icon: _controller.flash == FlashSetting.auto
                            ? DoxoraIcons.auto
                            : DoxoraIcons.flash,
                        label: flashLabel,
                        active: _controller.flash == FlashSetting.torch,
                        onPressed: ready ? _controller.cycleFlash : null,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  // The note of the camera starting gives way to the picture
                  // with a short cross-fade.
                  child: DoxoraStateSwitcher(
                    animateSize: false,
                    alignment: Alignment.center,
                    child: KeyedSubtree(
                      key: ValueKey<bool>(ready),
                      child: ready
                          ? Center(
                              child: AspectRatio(
                                aspectRatio:
                                    _controller.camera.previewAspectRatio,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    DoxoraRadius.md,
                                  ),
                                  child: _controller.camera.buildPreview(
                                    context,
                                    overlay: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ScanFrameOverlay(
                                          page: _controller.page,
                                        ),
                                        // The flash of a capture.
                                        IgnorePointer(
                                          child: FadeTransition(
                                            opacity: ReverseAnimation(
                                              CurvedAnimation(
                                                parent: _flash,
                                                curve: DoxoraEasing.exit,
                                              ),
                                            ),
                                            child: ColoredBox(
                                              color: colors.scannerOnChrome
                                                  .withValues(alpha: 0.55),
                                            ),
                                          ),
                                        ),
                                        Align(
                                          alignment: Alignment.bottomCenter,
                                          child: Padding(
                                            padding: const EdgeInsets.all(
                                              DoxoraSpacing.s4,
                                            ),
                                            child: ListenableBuilder(
                                              listenable: Listenable.merge([
                                                _controller.page,
                                                _controller.armed,
                                              ]),
                                              builder: (context, _) => ScannerHint(
                                                found:
                                                    _controller.page.value !=
                                                    null,
                                                text: _controller.armed.value
                                                    ? l10n.scannerHintHold
                                                    : _controller.page.value !=
                                                          null
                                                    ? l10n.scannerHintFound
                                                    : l10n.scannerHintSearching,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : _Starting(
                              title: l10n.scannerStarting,
                              note: l10n.scannerStartingNote,
                            ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DoxoraSpacing.s4,
                    DoxoraSpacing.s3,
                    DoxoraSpacing.s4,
                    DoxoraSpacing.s4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: count == 0
                              ? const SizedBox.shrink()
                              : ScanPageStack(
                                  count: count,
                                  top: topPage == null
                                      ? null
                                      : _controller.session.originalFile(
                                          topPage,
                                        ),
                                  label: l10n.scannerTakenCount(count),
                                ),
                        ),
                      ),
                      ShutterButton(
                        label: l10n.scannerShutter,
                        busy: _controller.capturing,
                        countdown: _countdown,
                        onPressed: ready ? _shoot : null,
                      ),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: count == 0
                              ? const SizedBox.shrink()
                              : DoxoraAppear(
                                  rise: 6,
                                  child: DoxoraButton(
                                    label: l10n.scannerDone,
                                    onPressed: _controller.capturing
                                        ? null
                                        : _done,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dark waiting page while the camera opens, which also says why the camera
/// is wanted before the system asks.
class _Starting extends StatelessWidget {
  const _Starting({required this.title, required this.note});

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DoxoraSpacing.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DoxoraSpinner(color: colors.scannerOnChrome),
            const SizedBox(height: DoxoraSpacing.s4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: styles.headline.copyWith(color: colors.scannerOnChrome),
            ),
            const SizedBox(height: DoxoraSpacing.s2),
            Text(
              note,
              textAlign: TextAlign.center,
              style: styles.body.copyWith(
                color: colors.scannerOnChrome.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The motion lab: every animation the app has today, each with a button that
// plays it, and the controls to look at it in the ways that matter.
//
// A developer tool, not part of the app: nothing imports it and it adds no
// screen. The controls (none changes a setting of the phone):
//
//   Light / Dark and the language   the app in each of its looks
//   Reduced motion                  the app as if "Remove animations" were on
//   Slow motion x4, x8              every animation slower, to see it
//   Press effect                    Material's shader ripple, the plain ripple,
//                                   or only the state layer
//   Run the benchmark               measures every frame of every animation
//                                   (see tool/motion_bench.dart)
//
// To measure, build a profile APK that starts the benchmark by itself:
//
//   flutter build apk --profile -t tool/motion_lab.dart --dart-define=DOXORA_BENCH=auto
//
// and read the lines that begin DOXORA_BENCH from `adb logcat -s flutter`.
// Without the define, the lab waits for you to press "Run the benchmark".
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:material_ui/material_ui.dart';

import 'motion_bench.dart';

/// Whether the benchmark starts by itself when the lab opens.
const String _benchMode = String.fromEnvironment('DOXORA_BENCH');
const bool _autoBench = _benchMode == 'auto';

void main() => runApp(const MotionLabApp());

/// The looks of the lab, kept together so the benchmark can change them.
class LabControls extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  LabControls({bool dark = false}) : _dark = dark;

  bool _dark;
  String _language = 'en';
  bool _reduced = false;
  int _slow = 1;
  PressEffect _pressEffect = PressEffect.sparkle;

  bool get dark => _dark;
  String get language => _language;
  bool get reduced => _reduced;
  int get slow => _slow;
  PressEffect get pressEffect => _pressEffect;

  set dark(bool v) => _set(() => _dark = v);
  set language(String v) => _set(() => _language = v);
  set reduced(bool v) => _set(() => _reduced = v);
  set pressEffect(PressEffect v) => _set(() => _pressEffect = v);
  set slow(int v) {
    // The animations of the framework slow down by this number.
    timeDilation = v.toDouble();
    _set(() => _slow = v);
  }

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }
}

class _Words {
  const _Words({
    required this.title,
    required this.press,
    required this.chip,
    required this.options,
    required this.dialogTitle,
    required this.dialogMessage,
    required this.confirm,
    required this.cancel,
    required this.sheetTitle,
    required this.snack,
    required this.undo,
    required this.bannerTitle,
    required this.bannerMessage,
    required this.dismiss,
    required this.progress,
    required this.loading,
    required this.page,
  });

  final String title;
  final String press;
  final String chip;
  final List<String> options;
  final String dialogTitle;
  final String dialogMessage;
  final String confirm;
  final String cancel;
  final String sheetTitle;
  final String snack;
  final String undo;
  final String bannerTitle;
  final String bannerMessage;
  final String dismiss;
  final String progress;
  final String loading;
  final String page;
}

const _words = {
  'en': _Words(
    title: 'Doxora motion lab',
    press: 'Press me',
    chip: 'Images',
    options: ['Light', 'Balanced', 'Strong'],
    dialogTitle: 'Delete for good?',
    dialogMessage: 'The document and its pages are removed from this phone.',
    confirm: 'Delete',
    cancel: 'Cancel',
    sheetTitle: 'Export',
    snack: 'Document deleted',
    undo: 'Undo',
    bannerTitle: 'Can’t open the PDF',
    bannerMessage: 'It is protected with a password.',
    dismiss: 'Close the message',
    progress: 'Processing page',
    loading: 'Loading',
    page: 'The next screen',
  ),
  'tr': _Words(
    title: 'Doxora hareket laboratuvarı',
    press: 'Bas',
    chip: 'Görseller',
    options: ['Hafif', 'Dengeli', 'Güçlü'],
    dialogTitle: 'Kalıcı olarak silinsin mi?',
    dialogMessage: 'Belge ve sayfaları bu telefondan kaldırılır.',
    confirm: 'Sil',
    cancel: 'Vazgeç',
    sheetTitle: 'Dışa aktar',
    snack: 'Belge silindi',
    undo: 'Geri al',
    bannerTitle: 'PDF açılamıyor',
    bannerMessage: 'Dosya bir parolayla korunuyor.',
    dismiss: 'İletiyi kapat',
    progress: 'Sayfa işleniyor',
    loading: 'Yükleniyor',
    page: 'Sonraki ekran',
  ),
  'ar': _Words(
    title: 'مختبر حركة دوكسورا',
    press: 'اضغط',
    chip: 'صور',
    options: ['خفيف', 'متوازن', 'قوي'],
    dialogTitle: 'حذف نهائي؟',
    dialogMessage: 'يُزال المستند وصفحاته من هذا الهاتف.',
    confirm: 'حذف',
    cancel: 'إلغاء',
    sheetTitle: 'تصدير',
    snack: 'تم حذف المستند',
    undo: 'تراجع',
    bannerTitle: 'تعذّر فتح ملف PDF',
    bannerMessage: 'الملف محمي بكلمة مرور.',
    dismiss: 'أغلق الرسالة',
    progress: 'معالجة الصفحة',
    loading: 'جارٍ التحميل',
    page: 'الشاشة التالية',
  ),
};

/// The lab. [wait] and [frames] are for the tests: a test gives its own clock
/// and its own frames; on the phone they are real time and the real engine.
class MotionLabApp extends StatefulWidget {
  const MotionLabApp({
    super.key,
    this.autoBench = _autoBench,
    this.wait,
    this.frames,
    this.controls,
  });

  final bool autoBench;
  final Future<void> Function(Duration duration)? wait;
  final FrameSource? frames;
  final LabControls? controls;

  @override
  State<MotionLabApp> createState() => _MotionLabAppState();
}

class _MotionLabAppState extends State<MotionLabApp> {
  late final LabControls _controls =
      widget.controls ??
      LabControls(
        dark:
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
      );

  @override
  void dispose() {
    // A lab left in slow motion must not leave the framework slow.
    timeDilation = 1;
    if (widget.controls == null) _controls.dispose();
    super.dispose();
  }

  ThemeData _theme(ThemeData base) => base.copyWith(
    splashFactory: switch (_controls.pressEffect) {
      PressEffect.sparkle => InkSparkle.splashFactory,
      PressEffect.ripple => InkRipple.splashFactory,
      PressEffect.stateLayer => NoSplash.splashFactory,
    },
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controls,
      builder: (context, _) {
        final locale = Locale(_controls.language);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('tr'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: _theme(DoxoraTheme.light(locale)),
          darkTheme: _theme(DoxoraTheme.dark(locale)),
          themeMode: _controls.dark ? ThemeMode.dark : ThemeMode.light,
          themeAnimationDuration: DoxoraDurations.slow,
          themeAnimationCurve: DoxoraEasing.standard,
          builder: (context, child) => MediaQuery(
            // "Reduced motion" is what Android's "Remove animations" gives the
            // app; here it is a switch of the lab, and the phone is not touched.
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: _controls.reduced),
            child: child!,
          ),
          home: _LabPage(
            controls: _controls,
            autoBench: widget.autoBench,
            wait: widget.wait,
            frames: widget.frames,
          ),
        );
      },
    );
  }
}

class _LabPage extends StatefulWidget {
  const _LabPage({
    required this.controls,
    required this.autoBench,
    required this.wait,
    required this.frames,
  });

  final LabControls controls;
  final bool autoBench;
  final Future<void> Function(Duration duration)? wait;
  final FrameSource? frames;

  @override
  State<_LabPage> createState() => _LabPageState();
}

class _LabPageState extends State<_LabPage> implements BenchStage {
  final _scroll = ScrollController();
  final _buttonKey = GlobalKey();
  final _chipKey = GlobalKey();
  final _toggleKey = GlobalKey();
  final _segmentedKey = GlobalKey();

  bool _chipOn = false;
  bool _switchOn = true;
  int _segment = 1;
  bool _banner = false;
  double _progress = 0;
  int _skeletonRun = 0;
  bool _running = false;
  String _status = '';
  String _table = '';
  int _pointer = 1;

  _Words get _w => _words[widget.controls.language]!;

  @override
  void initState() {
    super.initState();
    if (widget.autoBench) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await wait(const Duration(seconds: 2));
        if (mounted) await _runBench();
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // ---- the stage of the benchmark -------------------------------------------

  @override
  Future<void> wait(Duration duration) =>
      (widget.wait ?? (d) => Future<void>.delayed(d))(duration);

  GlobalKey _keyOf(BenchTarget target) => switch (target) {
    BenchTarget.button => _buttonKey,
    BenchTarget.chip => _chipKey,
    BenchTarget.toggle => _toggleKey,
    BenchTarget.segmented => _segmentedKey,
  };

  @override
  Future<void> press(
    BenchTarget target, {
    Duration hold = const Duration(milliseconds: 120),
    Alignment where = Alignment.center,
  }) async {
    final context = _keyOf(target).currentContext;
    if (context == null) throw StateError('$target is not on the screen');
    // The targets are near the top of the lab; bring them fully into view.
    unawaited(Scrollable.ensureVisible(context, duration: Duration.zero));
    final box = context.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(where.alongSize(box.size));
    final pointer = _pointer++;
    // A real pointer event, given to the framework: the press feedback, the
    // ink and the tap are the real ones, as with a finger.
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: at),
    );
    await wait(hold);
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: at),
    );
  }

  @override
  void setPressEffect(PressEffect effect) =>
      widget.controls.pressEffect = effect;

  @override
  Future<void> setDark(bool dark) async => widget.controls.dark = dark;

  @override
  Future<void> pushPage() async {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _NextPage(title: _w.page)),
      ),
    );
  }

  @override
  Future<void> popPage() async => Navigator.of(context).pop();

  @override
  Future<void> openDialog() async {
    unawaited(
      showDoxoraDeleteDialog(
        context,
        title: _w.dialogTitle,
        message: _w.dialogMessage,
        confirmLabel: _w.confirm,
        cancelLabel: _w.cancel,
      ),
    );
  }

  @override
  Future<void> closeDialog() async => Navigator.of(context).pop(false);

  @override
  Future<void> openSheet() async {
    unawaited(
      showDoxoraBottomSheet<void>(
        context,
        title: _w.sheetTitle,
        builder: (_) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
          child: DoxoraButton(
            label: _w.confirm,
            size: DoxoraButtonSize.large,
            expand: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }

  @override
  Future<void> closeSheet() async => Navigator.of(context).pop();

  @override
  Future<void> showSnack() async {
    unawaited(
      showDoxoraSnackbar(
        context,
        message: _w.snack,
        actionLabel: _w.undo,
        onAction: () {},
      ),
    );
  }

  @override
  Future<void> hideSnack() async =>
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

  @override
  Future<void> setBanner(bool shown) async => setState(() => _banner = shown);

  @override
  Future<void> setProgress(double value) async =>
      setState(() => _progress = value);

  @override
  Future<void> reloadSkeleton() async => setState(() => _skeletonRun++);

  // ---- running the benchmark -------------------------------------------------

  Future<void> _runBench() async {
    if (_running) return;
    setState(() {
      _running = true;
      _status = 'Running: leave the phone alone, about seven minutes.';
      _table = '';
    });
    widget.controls
      ..reduced = false
      ..slow = 1;
    await _scroll.animateTo(0, duration: Duration.zero, curve: Curves.linear);
    // The lines go to the log and to a file in the cache of the app, because
    // the log of a phone is short and a long run can lose its first lines:
    //   adb exec-out run-as com.doxora.app cat cache/doxora_bench.jsonl
    final file = File('${Directory.systemTemp.path}/doxora_bench.jsonl');
    try {
      file.writeAsStringSync('');
    } on FileSystemException {
      // Without the file the log is all there is.
    }
    void log(String line) {
      debugPrint(line);
      try {
        file.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
      } on FileSystemException {
        // See above.
      }
    }

    final runner = BenchRunner(
      this,
      source: widget.frames ?? EngineFrameSource(),
      log: log,
    );
    final results = await runner.runAll();
    final table = benchTable(results);
    debugPrint('DOXORA_BENCH_TABLE\n$table');
    if (mounted) {
      setState(() {
        _running = false;
        _status = 'Done: ${results.length} cases.';
        _table = table;
      });
    }
  }

  // ---- the screen ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final c = widget.controls;
    final w = _w;
    Widget label(String text, {bool part = false}) => Padding(
      padding: EdgeInsets.fromLTRB(
        DoxoraSizes.gutter,
        part ? DoxoraSpacing.s6 : DoxoraSpacing.s3,
        DoxoraSizes.gutter,
        DoxoraSpacing.s2,
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: part
                ? styles.title.copyWith(color: colors.brandPrimary)
                : styles.bodySmall.copyWith(color: colors.textTertiary),
          ),
        ),
      ),
    );
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: child,
    );
    Widget control(Widget child) => padded(
      Padding(
        padding: const EdgeInsets.only(bottom: DoxoraSpacing.s2),
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      ),
    );
    Widget action(String text, VoidCallback onPressed) => DoxoraButton(
      label: text,
      kind: DoxoraButtonKind.tonal,
      size: DoxoraButtonSize.small,
      onPressed: onPressed,
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          controller: _scroll,
          children: [
            padded(
              Padding(
                padding: const EdgeInsets.only(top: DoxoraSpacing.s4),
                child: Text(
                  w.title,
                  style: styles.headline.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            label('The looks of the lab. None changes a setting of the phone.'),
            control(
              DoxoraSegmentedControl<bool>(
                segments: const [
                  DoxoraSegment(value: false, label: 'Light'),
                  DoxoraSegment(value: true, label: 'Dark'),
                ],
                selected: c.dark,
                onChanged: (v) => c.dark = v,
              ),
            ),
            control(
              DoxoraSegmentedControl<String>(
                segments: const [
                  DoxoraSegment(value: 'en', label: 'English'),
                  DoxoraSegment(value: 'tr', label: 'Türkçe'),
                  DoxoraSegment(value: 'ar', label: 'العربية'),
                ],
                selected: c.language,
                onChanged: (v) => c.language = v,
              ),
            ),
            control(
              DoxoraSegmentedControl<int>(
                segments: const [
                  DoxoraSegment(value: 1, label: 'Normal'),
                  DoxoraSegment(value: 4, label: 'Slow x4'),
                  DoxoraSegment(value: 8, label: 'Slow x8'),
                ],
                selected: c.slow,
                onChanged: (v) => c.slow = v,
              ),
            ),
            control(
              DoxoraSwitchRow(
                label: 'Reduced motion',
                value: c.reduced,
                onChanged: (v) => c.reduced = v,
              ),
            ),
            label('Press effect: Sparkle is Material’s own shader ripple.'),
            control(
              DoxoraSegmentedControl<PressEffect>(
                segments: const [
                  DoxoraSegment(value: PressEffect.sparkle, label: 'Sparkle'),
                  DoxoraSegment(value: PressEffect.ripple, label: 'Ripple'),
                  DoxoraSegment(value: PressEffect.stateLayer, label: 'Layer'),
                ],
                selected: c.pressEffect,
                onChanged: (v) => c.pressEffect = v,
              ),
            ),

            label('1. Touch', part: true),
            padded(
              Wrap(
                spacing: DoxoraSpacing.s3,
                runSpacing: DoxoraSpacing.s3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DoxoraButton(
                    key: _buttonKey,
                    label: w.press,
                    onPressed: () {},
                  ),
                  DoxoraChip(
                    key: _chipKey,
                    label: w.chip,
                    selected: _chipOn,
                    onSelected: (v) => setState(() => _chipOn = v),
                  ),
                  DoxoraSwitch(
                    key: _toggleKey,
                    value: _switchOn,
                    semanticLabel: w.chip,
                    onChanged: (v) => setState(() => _switchOn = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DoxoraSpacing.s3),
            padded(
              DoxoraSegmentedControl<int>(
                key: _segmentedKey,
                segments: [
                  for (var i = 0; i < w.options.length; i++)
                    DoxoraSegment(value: i, label: w.options[i]),
                ],
                selected: _segment,
                onChanged: (v) => setState(() => _segment = v),
              ),
            ),

            label('2. Screens and overlays', part: true),
            padded(
              Wrap(
                spacing: DoxoraSpacing.s2,
                runSpacing: DoxoraSpacing.s2,
                children: [
                  action('Push a screen', pushPage),
                  action('Dialog', openDialog),
                  action('Bottom sheet', openSheet),
                  action('Snackbar', showSnack),
                ],
              ),
            ),

            label('3. Feedback', part: true),
            padded(
              Wrap(
                spacing: DoxoraSpacing.s2,
                runSpacing: DoxoraSpacing.s2,
                children: [
                  action(
                    _banner ? 'Hide the banner' : 'Show the banner',
                    () => setBanner(!_banner),
                  ),
                  action(
                    'Progress +20%',
                    () => setProgress(_progress >= 1 ? 0 : _progress + 0.2),
                  ),
                ],
              ),
            ),
            if (_banner)
              Padding(
                padding: const EdgeInsets.all(DoxoraSizes.gutter),
                child: DoxoraBanner(
                  title: w.bannerTitle,
                  message: w.bannerMessage,
                  dismissLabel: w.dismiss,
                  onDismiss: () => setBanner(false),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(DoxoraSizes.gutter),
              child: DoxoraProgress(
                value: _progress,
                label: '${w.progress} ${(_progress * 12).round()} / 12',
              ),
            ),

            label('4. Loading', part: true),
            padded(action('Load again', reloadSkeleton)),
            const SizedBox(height: DoxoraSpacing.s2),
            DoxoraSkeletonList(
              key: ValueKey(_skeletonRun),
              semanticLabel: w.loading,
              count: 3,
            ),

            label('5. Benchmark (profile build only)', part: true),
            label(
              'Runs every animation again and again by itself and measures every frame. Results go to the log, lines DOXORA_BENCH.',
            ),
            padded(
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: DoxoraButton(
                  label: 'Run the benchmark',
                  onPressed: _running ? null : _runBench,
                ),
              ),
            ),
            if (_status.isNotEmpty) label(_status),
            if (_table.isNotEmpty)
              padded(
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      _table,
                      style: styles.caption.copyWith(
                        color: colors.textPrimary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: DoxoraSpacing.s12),
          ],
        ),
      ),
    );
  }
}

class _NextPage extends StatelessWidget {
  const _NextPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          title,
          style: styles.headline.copyWith(color: colors.textPrimary),
        ),
      ),
    );
  }
}

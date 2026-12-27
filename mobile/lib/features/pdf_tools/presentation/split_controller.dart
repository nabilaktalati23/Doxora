import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_ranges.dart';
import 'package:document_app/features/pdf_tools/domain/split_limits.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// Why Split is off.
enum SplitBlock {
  /// Nothing: Split can be pressed.
  none,

  /// No file is chosen.
  noSource,

  /// The pages of the file are being counted.
  loading,

  /// The file could not be read.
  loadFailed,

  /// Ranges mode and nothing typed.
  needRanges,

  /// Ranges mode and what was typed is refused; see [SplitController.problem].
  badRanges,

  /// More files than one run makes.
  tooMany,

  /// The name cannot be used.
  badName,

  /// The free space and the memory are being read.
  checking,

  /// Not enough free space for this file.
  notEnoughSpace,

  /// Not enough available memory for this file.
  notEnoughMemory,

  /// The phone could not be asked what it has.
  resourcesUnknown,
}

/// What is known of the pages of the chosen file.
enum SplitSourceState {
  /// No file chosen.
  none,

  /// Being opened to count its pages.
  loading,

  /// The count is known ([SplitController.pageCount]).
  ready,

  /// The file is protected; the count is known when the tool opens it.
  protected,

  /// The file could not be read.
  failed,
}

/// The options of a split before it runs: which PDF, ranges or Every page, the
/// name the outputs are called after, and whether the phone has what the file
/// needs (the check the tool makes again, so the screen can say why Split is
/// off before it is pressed).
///
/// The pages are taken from the record of the library when it has them and
/// otherwise counted by opening the file without a password; a protected file
/// is not asked about here (the tool asks, when the person presses Split), so
/// its count and its ranges are not checked against the page count until then.
/// Nothing here writes or changes a file.
class SplitController extends ChangeNotifier {
  SplitController({
    required this.opener,
    required this.resources,
    required this.resourcePath,
    required this.resolvePath,
    required this.loadLibrary,
    Document? initial,
  }) {
    if (initial != null) {
      // Not awaited: the screen shows the state while it is counted.
      setSource(initial);
    }
  }

  final PdfOpener opener;
  final DeviceResources resources;

  /// A path on the volume of the library, for the free space.
  final String resourcePath;

  /// The file of a document of the library.
  final String Function(Document document) resolvePath;

  /// The documents of the library (the controller picks the PDFs).
  final Future<List<Document>> Function() loadLibrary;

  Document? _source;
  SplitSourceState _state = SplitSourceState.none;
  int? _pageCount;
  SplitMode _mode = SplitMode.ranges;
  String _ranges = '';
  String _name = '';
  bool _nameEdited = false;
  MergeResourceVerdict? _verdict;
  bool _resourcesFailed = false;
  bool _checking = false;
  int _check = 0;
  int _count = 0;
  bool _disposed = false;

  /// Whether [document] can be split.
  static bool isSplittable(Document document) =>
      document.kind == DocumentKind.pdf && !document.isScanWithoutPdf;

  Document? get source => _source;
  SplitSourceState get sourceState => _state;

  /// The pages of the file, or null while they are not known.
  int? get pageCount => _pageCount;

  SplitMode get mode => _mode;
  String get rangesText => _ranges;
  String get name => _name;

  /// The name as it will be used.
  String get title => ExportName.clean(_name);

  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);

  MergeResourceVerdict? get verdict => _verdict;

  /// What the typed ranges are, or why they are refused. Only for the ranges
  /// mode; checked against the page count when it is known.
  PageRangesParse get parsed =>
      PageRanges.parse(_ranges, pageCount: _pageCount);

  /// The ranges to split by (empty when they are refused or none are typed).
  List<PageRange> get ranges => _mode == SplitMode.ranges ? parsed.ranges : [];

  /// Why the typed ranges are refused, or null (also null when nothing is
  /// typed yet).
  PageRangeProblem? get problem {
    if (_mode != SplitMode.ranges) return null;
    final p = parsed.problem;
    if (p == null || p.kind == PageRangeProblemKind.empty) return null;
    return p;
  }

  /// How many files the split makes, or null when that is not known yet.
  int? get outputCount => switch (_mode) {
    SplitMode.everyPage => _pageCount,
    SplitMode.ranges => parsed.ok ? parsed.ranges.length : null,
  };

  SplitBlock get block {
    if (_source == null) return SplitBlock.noSource;
    switch (_state) {
      case SplitSourceState.none || SplitSourceState.loading:
        return SplitBlock.loading;
      case SplitSourceState.failed:
        return SplitBlock.loadFailed;
      case SplitSourceState.ready || SplitSourceState.protected:
        break;
    }
    if (_mode == SplitMode.ranges) {
      if (_ranges.trim().isEmpty) return SplitBlock.needRanges;
      if (!parsed.ok) return SplitBlock.badRanges;
    }
    final count = outputCount;
    if (count != null && count > SplitLimits.maxOutputs) {
      return SplitBlock.tooMany;
    }
    if (nameProblem != null) return SplitBlock.badName;
    if (_checking) return SplitBlock.checking;
    if (_resourcesFailed) return SplitBlock.resourcesUnknown;
    final verdict = _verdict;
    if (verdict == null) return SplitBlock.checking;
    return switch (verdict.kind) {
      MergeResourceVerdictKind.ok => SplitBlock.none,
      MergeResourceVerdictKind.notEnoughSpace => SplitBlock.notEnoughSpace,
      MergeResourceVerdictKind.notEnoughMemory => SplitBlock.notEnoughMemory,
    };
  }

  bool get canSplit => block == SplitBlock.none;

  /// The PDFs of the library that can be chosen.
  Future<List<Document>> candidates() async {
    final all = await loadLibrary();
    return [
      for (final d in all)
        if (isSplittable(d)) d,
    ];
  }

  // The file.

  /// Chooses [document] and counts its pages (from its record when it has the
  /// count, otherwise by opening it).
  Future<void> setSource(Document document) async {
    if (!isSplittable(document)) return;
    final run = ++_count;
    _source = document;
    _pageCount = null;
    _verdict = null;
    _resourcesFailed = false;
    if (!_nameEdited) _name = ExportName.suggest(document.title);
    final known = document.pageCount;
    if (known != null && known > 0) {
      _state = SplitSourceState.ready;
      _pageCount = known;
      _notify();
      await refreshResources();
      return;
    }
    _state = SplitSourceState.loading;
    _notify();
    SplitSourceState state;
    int? pages;
    OpenedPdf? opened;
    try {
      opened = await opener.open(resolvePath(document));
      pages = opened.pageCount;
      state = SplitSourceState.ready;
    } on PdfOpenException catch (e) {
      state =
          e.code == PdfOpenErrorCode.passwordRequired ||
              e.code == PdfOpenErrorCode.wrongPassword
          ? SplitSourceState.protected
          : SplitSourceState.failed;
    } catch (_) {
      state = SplitSourceState.failed;
    } finally {
      opened?.dispose();
    }
    if (run != _count) return;
    _state = state;
    _pageCount = pages;
    _notify();
    await refreshResources();
  }

  // The options.

  void setMode(SplitMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  void setRanges(String value) {
    _ranges = value;
    notifyListeners();
  }

  /// The person typed a name: it is theirs from now on.
  void setName(String value) {
    _name = value;
    _nameEdited = true;
    notifyListeners();
  }

  // The resources.

  /// Reads the free space and the memory again and judges the file.
  Future<void> refreshResources() async {
    final run = ++_check;
    final source = _source;
    if (source == null || _state == SplitSourceState.failed) {
      _checking = false;
      _verdict = null;
      _resourcesFailed = false;
      _notify();
      return;
    }
    _checking = true;
    _notify();
    try {
      final snapshot = await resources.read(resourcePath);
      if (run != _check) return;
      _verdict = SplitResourceCheck.evaluate(source.sizeBytes, snapshot);
      _resourcesFailed = false;
    } catch (_) {
      if (run != _check) return;
      _verdict = null;
      _resourcesFailed = true;
    }
    _checking = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

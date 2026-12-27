import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/merge_naming.dart';
import 'package:material_ui/material_ui.dart';

/// Why Merge is off.
enum MergeBlock {
  /// Nothing: Merge can be pressed.
  none,

  /// Fewer than two files.
  needTwo,

  /// The name cannot be used.
  badName,

  /// The free space and the memory are being read.
  checking,

  /// Not enough free space for these files.
  notEnoughSpace,

  /// Not enough available memory for these files.
  notEnoughMemory,

  /// The phone could not be asked what it has.
  resourcesUnknown,
}

/// The list of a merge before it runs: which PDFs, in which order, under which
/// name, and whether the phone has what they need (the same check the tool
/// makes, so the screen can say why Merge is off before the person presses it).
///
/// A document is in the list once at most, at most [MergeLimits.maxFiles] are,
/// and only PDFs that have a file can be added (a scan that has no PDF yet
/// cannot). Nothing here reads or changes a file.
class MergeController extends ChangeNotifier {
  MergeController({
    required this.resources,
    required this.resourcePath,
    required this.loadLibrary,
    List<Document> initial = const [],
  }) {
    add(initial);
    _refreshName();
  }

  final DeviceResources resources;

  /// A path on the volume of the library, for the free space.
  final String resourcePath;

  /// The documents of the library (the controller picks the PDFs).
  final Future<List<Document>> Function() loadLibrary;

  final List<Document> _items = [];
  String _name = '';
  bool _nameEdited = false;
  MergeResourceVerdict? _verdict;
  bool _resourcesFailed = false;
  bool _checking = false;
  int _check = 0;
  bool _disposed = false;

  /// Whether [document] can be in a merge.
  static bool isMergeable(Document document) =>
      document.kind == DocumentKind.pdf && !document.isScanWithoutPdf;

  List<Document> get items => List.unmodifiable(_items);
  int get count => _items.length;
  int get room => MergeLimits.maxFiles - _items.length;
  bool get isFull => room <= 0;
  bool contains(String id) => _items.any((d) => d.id == id);

  /// The ids, in the order the person set.
  List<String> get ids => [for (final d in _items) d.id];

  /// The sizes of the inputs added up (S of the record 0011).
  int get sumBytes => _items.fold(0, (sum, d) => sum + d.sizeBytes);

  String get name => _name;

  /// The name as it will be used.
  String get title => ExportName.clean(_name);

  /// What is wrong with the name, or null.
  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);

  /// The last answer of the resource check, or null while there is none.
  MergeResourceVerdict? get verdict => _verdict;

  MergeBlock get block {
    if (_items.length < 2) return MergeBlock.needTwo;
    if (nameProblem != null) return MergeBlock.badName;
    if (_checking) return MergeBlock.checking;
    if (_resourcesFailed) return MergeBlock.resourcesUnknown;
    final verdict = _verdict;
    if (verdict == null) return MergeBlock.checking;
    return switch (verdict.kind) {
      MergeResourceVerdictKind.ok => MergeBlock.none,
      MergeResourceVerdictKind.notEnoughSpace => MergeBlock.notEnoughSpace,
      MergeResourceVerdictKind.notEnoughMemory => MergeBlock.notEnoughMemory,
    };
  }

  bool get canMerge => block == MergeBlock.none;

  // The list.

  /// Adds the PDFs of [documents] that are not in the list yet, while there is
  /// room, in the order given. Returns how many were added.
  int add(Iterable<Document> documents) {
    var added = 0;
    for (final document in documents) {
      if (isFull) break;
      if (!isMergeable(document) || contains(document.id)) continue;
      _items.add(document);
      added++;
    }
    if (added > 0) _changed();
    return added;
  }

  void remove(String id) {
    final before = _items.length;
    _items.removeWhere((d) => d.id == id);
    if (_items.length != before) _changed();
  }

  void moveUp(String id) => _move(id, -1);

  void moveDown(String id) => _move(id, 1);

  void _move(String id, int by) {
    final from = _items.indexWhere((d) => d.id == id);
    final to = from + by;
    if (from < 0 || to < 0 || to >= _items.length) return;
    _items.insert(to, _items.removeAt(from));
    _changed();
  }

  /// Drag and drop, with the indexes of `ReorderableListView.onReorderItem`:
  /// [newIndex] is the place in the list once the file has been taken out.
  void reorder(int oldIndex, int newIndex) {
    final to = newIndex;
    if (oldIndex < 0 || oldIndex >= _items.length) return;
    if (to < 0 || to >= _items.length || to == oldIndex) return;
    _items.insert(to, _items.removeAt(oldIndex));
    _changed();
  }

  /// The PDFs of the library that can still be added.
  Future<List<Document>> candidates() async {
    final all = await loadLibrary();
    return [
      for (final d in all)
        if (isMergeable(d) && !contains(d.id)) d,
    ];
  }

  // The name.

  /// The person typed a name: it is theirs from now on.
  void setName(String value) {
    _name = value;
    _nameEdited = true;
    notifyListeners();
  }

  // The resources.

  /// Reads the free space and the memory again and judges the list.
  Future<void> refreshResources() async {
    final run = ++_check;
    if (_items.length < 2) {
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
      _verdict = MergeResourceCheck.evaluate(sumBytes, snapshot);
      _resourcesFailed = false;
    } catch (_) {
      if (run != _check) return;
      _verdict = null;
      _resourcesFailed = true;
    }
    _checking = false;
    _notify();
  }

  void _changed() {
    _refreshName();
    notifyListeners();
    refreshResources();
  }

  /// Until the person types a name, it follows the first file.
  void _refreshName() {
    if (_nameEdited) return;
    _name = _items.isEmpty
        ? ''
        : ExportName.suggest(MergeNaming.defaultTitle(_items.first.title));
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

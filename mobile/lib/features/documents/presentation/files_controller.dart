import 'dart:async';
import 'dart:io';

import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/data/file_picker_document_picker.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/core/search/text_matcher.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextRange;

/// The order of the list.
enum FilesSort {
  newest,
  oldest,
  nameAscending,
  nameDescending,
  largest,
  smallest,
}

/// How the documents are laid out.
enum FilesView { list, grid }

enum FilesStatus {
  /// The library is opening, or its first list has not arrived.
  loading,

  /// There is a list (which may be empty).
  ready,

  /// The library could not be opened or read.
  failed,
}

/// Where the words of a search were found in the text read from a document
/// (OCR, roadmap P9-T7): the first page that has them, a short piece of its
/// text with the words' places, and how many pages have them.
class ContentMatch {
  const ContentMatch({
    required this.pageNumber,
    required this.pages,
    required this.snippet,
    required this.highlights,
  });

  /// The first page with the words, from 1.
  final int pageNumber;

  /// How many pages have them.
  final int pages;

  final String snippet;
  final List<TextRange> highlights;
}

/// What the Files screen shows and does, apart from how it looks.
///
/// It reads the documents of the library as they are in the database (the
/// repository's `watch`, so an import, a rename or an undo shows at once) and
/// works out what is visible: the search by name, the category, the order. It
/// also holds the selection, and carries out rename, delete (soft, so it can be
/// undone), share and import by asking the repository, the importer, the
/// sharer and the picker. It never touches a file or the database itself.
class FilesController extends ChangeNotifier {
  FilesController({
    required this.library,
    DocumentPicker? picker,
    DocumentSharer? sharer,
  }) : _picker = picker ?? const FilePickerDocumentPicker(),
       // ignore: prefer_initializing_formals
       _sharer = sharer {
    library.addListener(_onLibraryChanged);
    _onLibraryChanged();
  }

  /// Where the documents come from.
  final DocumentLibrary library;
  final DocumentPicker _picker;
  DocumentSharer? _sharer;

  StreamSubscription<List<Document>>? _subscription;
  DocumentStorage? _watching;
  bool _disposed = false;

  FilesStatus _status = FilesStatus.loading;
  List<Document> _all = const [];
  List<Document> _visible = const [];

  String _query = '';
  Map<String, ContentMatch> _contentMatches = const {};
  int _contentSearch = 0;
  DocumentKind? _kind;
  FilesSort _sort = FilesSort.newest;
  FilesView _view = FilesView.list;
  final Set<String> _selected = {};

  ImportProgress? _importProgress;

  FilesStatus get status => _status;

  /// Every document of the library that is not in the trash.
  List<Document> get all => _all;

  /// The documents that pass the search and the category, in order.
  List<Document> get visible => _visible;

  bool get isLibraryEmpty => _all.isEmpty;
  String get query => _query;
  DocumentKind? get kind => _kind;
  FilesSort get sort => _sort;
  FilesView get view => _view;

  /// Whether a search or a category is narrowing the list.
  bool get isFiltering => _query.trim().isNotEmpty || _kind != null;

  /// The categories that have documents, in the order of [DocumentKind].
  List<DocumentKind> get availableKinds => [
    for (final kind in DocumentKind.values)
      if (_all.any((d) => d.kind == kind)) kind,
  ];

  // Selection.

  bool get selecting => _selected.isNotEmpty;
  int get selectedCount => _selected.length;
  bool isSelected(String id) => _selected.contains(id);

  /// The selected documents, in the order of the list.
  List<Document> get selectedDocuments => [
    for (final d in _all)
      if (_selected.contains(d.id)) d,
  ]..sort((a, b) => _compare(a, b));

  /// The selected documents in the order they were selected: the order a merge
  /// starts with.
  List<Document> get selectedInOrder {
    final byId = {for (final d in _all) d.id: d};
    return [
      for (final id in _selected)
        if (byId[id] != null) byId[id]!,
    ];
  }

  bool get allVisibleSelected =>
      _visible.isNotEmpty && _visible.every((d) => _selected.contains(d.id));

  /// Adds the document if it is not selected, removes it if it is.
  void toggleSelection(String id) {
    if (!_selected.add(id)) _selected.remove(id);
    notifyListeners();
  }

  void selectAllVisible() {
    _selected.addAll(_visible.map((d) => d.id));
    notifyListeners();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  // Search, category, order, layout.

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _contentMatches = const {};
    _recompute();
    notifyListeners();
    _searchContent();
  }

  /// Where the search words are in the text of [id], or null (the document was
  /// found by its name, or there is no search).
  ContentMatch? contentMatchOf(String id) => _contentMatches[id];

  /// The first of [texts] that has every one of [terms], with where they are; when
  /// none has them all, the first that has any.
  static (String, List<TextRange>) _bestMatch(
    List<String> texts,
    List<String> terms,
  ) {
    (String, List<TextRange>)? some;
    for (final text in texts) {
      final folded = FoldedText.of(text);
      final ranges = folded.find(terms);
      if (terms.every(folded.normalized.contains)) return (text, ranges);
      if (ranges.isNotEmpty) some ??= (text, ranges);
    }
    return some ?? (texts.first, const []);
  }

  /// Looks the words up in the text read from the documents and shows what it
  /// finds with the list. A newer search makes an older answer void.
  Future<void> _searchContent() async {
    final terms = searchTerms(_query);
    final ticket = ++_contentSearch;
    final storage = library.storage;
    if (terms.isEmpty || storage == null) return;
    try {
      final pages = await storage.ocrText.search(terms);
      if (_disposed || ticket != _contentSearch) return;
      final matches = <String, ContentMatch>{};
      final counts = <String, int>{};
      for (final page in pages) {
        counts[page.documentId] = (counts[page.documentId] ?? 0) + 1;
        if (matches.containsKey(page.documentId)) continue;
        final (text, ranges) = _bestMatch(page.searchableTexts, terms);
        final snippet = snippetAround(text, ranges);
        matches[page.documentId] = ContentMatch(
          pageNumber: page.pageNumber,
          pages: 1,
          snippet: snippet.text,
          highlights: snippet.highlights,
        );
      }
      _contentMatches = {
        for (final e in matches.entries)
          e.key: ContentMatch(
            pageNumber: e.value.pageNumber,
            pages: counts[e.key]!,
            snippet: e.value.snippet,
            highlights: e.value.highlights,
          ),
      };
      _recompute();
      notifyListeners();
    } catch (_) {
      // The search by name still works without the text.
    }
  }

  void setKind(DocumentKind? value) {
    if (value == _kind) return;
    _kind = value;
    _recompute();
    notifyListeners();
  }

  void clearFilters() {
    if (!isFiltering) return;
    _query = '';
    _contentMatches = const {};
    _contentSearch++;
    _kind = null;
    _recompute();
    notifyListeners();
  }

  void setSort(FilesSort value) {
    if (value == _sort) return;
    _sort = value;
    _recompute();
    notifyListeners();
  }

  void setView(FilesView value) {
    if (value == _view) return;
    _view = value;
    notifyListeners();
  }

  // The library.

  void _onLibraryChanged() {
    if (_disposed) return;
    switch (library.status) {
      case LibraryStatus.opening:
        _status = FilesStatus.loading;
      case LibraryStatus.failed:
        _stopWatching();
        _status = FilesStatus.failed;
      case LibraryStatus.ready:
        final storage = library.storage!;
        if (!identical(storage, _watching)) _watch(storage);
    }
    notifyListeners();
  }

  void _watch(DocumentStorage storage) {
    _stopWatching();
    _watching = storage;
    _status = FilesStatus.loading;
    _subscription = storage.documents.watch().listen(
      (documents) {
        _all = documents;
        _selected.removeWhere((id) => !documents.any((d) => d.id == id));
        _status = FilesStatus.ready;
        _recompute();
        notifyListeners();
      },
      onError: (Object error) {
        _status = FilesStatus.failed;
        notifyListeners();
      },
    );
  }

  void _stopWatching() {
    _subscription?.cancel();
    _subscription = null;
    _watching = null;
  }

  /// Tries again after a failure to open or to read the library.
  Future<void> retry() async {
    if (library.status == LibraryStatus.failed) {
      await library.retry();
      return;
    }
    final storage = library.storage;
    if (storage != null) _watch(storage);
    notifyListeners();
  }

  void _recompute() {
    final terms = searchTerms(_query);
    final kind = _kind;
    final list = [
      for (final d in _all)
        if ((kind == null || d.kind == kind) &&
            (terms.isEmpty ||
                _contentMatches.containsKey(d.id) ||
                matchesAllTerms(
                  normalizeForSearch('${d.title} ${d.originalFileName}'),
                  terms,
                )))
          d,
    ]..sort(_compare);
    _visible = list;
  }

  int _compare(Document a, Document b) {
    int byId() => a.id.compareTo(b.id);
    int byName() {
      final c = normalizeForSearch(a.title)
          .compareTo(normalizeForSearch(b.title));
      return c != 0 ? c : byId();
    }

    int byDate() {
      final c = b.updatedAt.compareTo(a.updatedAt);
      if (c != 0) return c;
      final d = b.createdAt.compareTo(a.createdAt);
      return d != 0 ? d : byId();
    }

    return switch (_sort) {
      FilesSort.newest => byDate(),
      FilesSort.oldest => -byDate(),
      FilesSort.nameAscending => byName(),
      FilesSort.nameDescending => -byName(),
      FilesSort.largest =>
        b.sizeBytes != a.sizeBytes
            ? b.sizeBytes.compareTo(a.sizeBytes)
            : byDate(),
      FilesSort.smallest =>
        a.sizeBytes != b.sizeBytes
            ? a.sizeBytes.compareTo(b.sizeBytes)
            : byDate(),
    };
  }

  /// The stored file of [document], for showing its picture.
  File? fileOf(Document document) {
    final storage = library.storage?.storage;
    if (storage == null) return null;
    final path = document.kind == DocumentKind.image
        ? (document.thumbnailPath ?? document.relativePath)
        : null;
    return path == null ? null : storage.resolve(path);
  }

  // Actions.

  DocumentStorage get _storage {
    final storage = library.storage;
    if (storage == null) throw StateError('The library is not open.');
    return storage;
  }

  /// Gives a document a new name. Throws `InvalidDocumentTitleException` for a
  /// blank or too long one.
  Future<Document> rename(String id, String title) =>
      _storage.documents.rename(id, title);

  /// Puts the documents in the trash and returns them as they were, so a
  /// message can offer to bring them back. The selection is cleared.
  Future<List<Document>> delete(Iterable<String> ids) async {
    final deleted = <Document>[];
    try {
      for (final id in ids) {
        final before = await _storage.documents.get(id);
        if (before == null) continue;
        await _storage.documents.softDelete(id);
        deleted.add(before);
      }
    } finally {
      _selected.removeAll(ids);
      notifyListeners();
    }
    return deleted;
  }

  /// Takes documents out of the trash again (undo).
  Future<void> restore(Iterable<Document> documents) async {
    for (final document in documents) {
      await _storage.documents.restore(document.id);
    }
  }

  /// Sends documents to another app. Throws `DocumentShareException`.
  Future<void> share(List<Document> documents) {
    final sharer = _sharer ??= SharePlusDocumentSharer(
      storage: _storage.storage,
    );
    return sharer.share(documents);
  }

  /// How far the import under way is, or null when none is.
  ImportProgress? get importProgress => _importProgress;
  bool get importing => _importProgress != null;

  /// Opens the picker, imports what is chosen and returns what happened, or null
  /// when nothing was chosen (or an import is already under way).
  Future<ImportReport?> importDocuments() async {
    if (importing) return null;
    final storage = _storage;
    _importProgress = const ImportProgress(
      fileIndex: 0,
      fileCount: 0,
      name: '',
      stage: ImportStage.checking,
    );
    notifyListeners();
    try {
      final chosen = await _picker.pickDocuments();
      if (chosen.isEmpty) return null;
      return await storage.importer.importAll(
        chosen,
        onProgress: (progress) {
          _importProgress = progress;
          notifyListeners();
        },
      );
    } finally {
      try {
        await _picker.releaseTemporaryFiles();
      } catch (_) {}
      _importProgress = null;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    library.removeListener(_onLibraryChanged);
    _subscription?.cancel();
    super.dispose();
  }
}

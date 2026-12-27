import 'dart:async';

import 'package:document_app/core/ocr/layout_analyzer.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/search/text_matcher.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextRange;

enum OcrScreenState {
  /// Looking for the text already read.
  loading,

  /// No text yet, or the person chose to read it again: the languages and the
  /// button.
  setup,

  /// Reading.
  running,

  /// The text is there.
  done,

  /// The last read failed; see [OcrController.failure].
  failed,
}

enum OcrFailure { unsupported, passwordProtected, unreadable, engine }

/// How the text of a page is shown: with its structure worked out, or exactly as
/// the engine wrote it. The second is never lost to the first.
enum OcrTextView { organised, original }

/// A place where the search words were found: the page (from 0 in the list of
/// pages) and the range in its text.
class OcrFind {
  const OcrFind(this.pageIndex, this.range);

  final int pageIndex;
  final TextRange range;
}

/// What the text screen of one document does: reads the pages one after the
/// other (progress, cancel), keeps the text, shows it organised or as read, takes
/// the person's corrections, and finds words in it.
///
/// A read is all or nothing: the text of the pages is written in one step when
/// the last page is read, so a cancel or a failure leaves what was there
/// before. Only one page is in memory, and the engine is let go of when the job
/// ends.
class OcrController extends ChangeNotifier {
  OcrController({
    required this.document,
    required this.engine,
    required this.sources,
    required this.texts,
    required this.documents,
    required this.languageStore,
    required this.defaultLanguages,
    this.initialPage = 1,
    String initialQuery = '',
  }) : _query = initialQuery;

  final Document document;
  final OcrEngine engine;
  final OcrPageSourceFactory sources;
  final OcrTextRepository texts;
  final DocumentRepository documents;
  final OcrLanguageStore languageStore;

  /// The languages offered when the person has not chosen yet.
  final Set<OcrLanguage> defaultLanguages;

  /// The page (from 1) to show first.
  final int initialPage;

  OcrScreenState _state = OcrScreenState.loading;
  OcrFailure? _failure;
  Set<OcrLanguage> _languages = {};
  List<OcrPage> _pages = const [];
  int _pageIndex = 0;
  int _donePages = 0;
  int _totalPages = 0;
  bool _cancelling = false;
  bool _disposed = false;
  bool _cancelRequested = false;
  Completer<OcrPageResult>? _waiting;

  String _query;
  List<OcrFind> _finds = const [];
  int _findIndex = 0;

  OcrTextView _view = OcrTextView.organised;
  final Map<int, StructuredPage?> _structured = {};

  OcrScreenState get state => _state;
  OcrFailure? get failure => _failure;
  Set<OcrLanguage> get languages => Set.unmodifiable(_languages);
  List<OcrPage> get pages => _pages;
  int get pageIndex => _pageIndex;
  int get donePages => _donePages;
  int get totalPages => _totalPages;
  bool get cancelling => _cancelling;
  String get query => _query;
  List<OcrFind> get finds => _finds;
  int get findIndex => _findIndex;

  /// The ranges to mark on the page being shown.
  List<TextRange> get pageHighlights => [
    for (final f in _finds)
      if (f.pageIndex == _pageIndex) f.range,
  ];

  OcrTextView get view => _view;

  void setView(OcrTextView value) {
    if (value == _view) return;
    _view = value;
    _recomputeFinds();
    notifyListeners();
  }

  /// The structure of a page (headings, lists, tables, header and footer), worked
  /// out from where its words stood; null for a page read before that was kept.
  StructuredPage? structuredOf(int index) {
    final layout = _pages[index].layout;
    if (layout == null) return null;
    return _structured.putIfAbsent(
      index,
      () => const LayoutAnalyzer().analyze(layout),
    );
  }

  /// The organised text of a page: the person's correction when there is one,
  /// else the structure worked out (without the header, the footer and the number
  /// of the page), else the text as read.
  String organisedTextOf(int index) =>
      _pages[index].editedText ?? computedTextOf(index);

  /// The organised text before any correction: what a correction is compared
  /// with, and what is restored.
  String computedTextOf(int index) {
    final structured = structuredOf(index);
    if (structured == null || structured.isEmpty) return _pages[index].text;
    final text = structured.toPlainText();
    return text.trim().isEmpty ? _pages[index].text : text;
  }

  /// The text of a page as the screen shows it now.
  String shownTextOf(int index) => _view == OcrTextView.organised
      ? organisedTextOf(index)
      : _pages[index].text;

  /// The whole text as shown now, page after page with a blank line between,
  /// for copying.
  String get fullText =>
      _join([for (var i = 0; i < _pages.length; i++) shownTextOf(i)]);

  /// The whole organised text (corrections included).
  String get organisedFullText => exportText(organised: true);

  /// The whole text exactly as the engine read it.
  String get originalFullText => exportText(organised: false);

  /// The text for a file: the organised text (corrections included) or the text
  /// as read, page after page. With [pageLabel], and more than one page, each page
  /// starts with a line that names it (`--- Page 2 ---`), so the text keeps its
  /// link to the page of the document it came from.
  String exportText({
    required bool organised,
    String Function(int pageNumber)? pageLabel,
  }) {
    final parts = <String>[];
    for (var i = 0; i < _pages.length; i++) {
      final text = (organised ? organisedTextOf(i) : _pages[i].text).trim();
      if (pageLabel != null && _pages.length > 1) {
        parts.add('--- ${pageLabel(_pages[i].pageNumber)} ---');
      }
      if (text.isNotEmpty) parts.add(text);
    }
    return parts.join('\n\n');
  }

  static String _join(Iterable<String> parts) =>
      parts.map((p) => p.trim()).where((p) => p.isNotEmpty).join('\n\n');

  /// Keeps [text] as the person's correction of the page at [index]. Text equal
  /// to the organised text is not a correction: it is stored as none. The text as
  /// read is never touched. Returns false if it could not be saved.
  Future<bool> saveEdit(int index, String text) async {
    if (index < 0 || index >= _pages.length) return false;
    final same = text.trim() == computedTextOf(index).trim();
    return _storeEdit(index, same ? null : text);
  }

  /// Takes the correction of the page at [index] away, back to the organised text.
  Future<bool> restoreOrganised(int index) {
    if (index < 0 || index >= _pages.length) return Future.value(false);
    return _storeEdit(index, null);
  }

  Future<bool> _storeEdit(int index, String? edited) async {
    final page = _pages[index];
    try {
      await texts.saveEditedText(document.id, page.pageNumber, edited);
    } catch (_) {
      return false;
    }
    if (_disposed) return true;
    _pages = [
      for (var i = 0; i < _pages.length; i++)
        i == index ? page.withEditedText(edited) : _pages[i],
    ];
    _recomputeFinds();
    notifyListeners();
    return true;
  }

  /// Loads the chosen languages and the text already read.
  Future<void> load() async {
    _languages = await languageStore.load() ?? {...defaultLanguages};
    final List<OcrPage> pages;
    try {
      pages = await texts.pagesOf(document.id);
    } catch (_) {
      if (_disposed) return;
      _failure = OcrFailure.unreadable;
      _state = OcrScreenState.failed;
      notifyListeners();
      return;
    }
    if (_disposed) return;
    _pages = pages;
    if (pages.isEmpty) {
      _state = OcrScreenState.setup;
    } else {
      _state = OcrScreenState.done;
      _pageIndex = (initialPage - 1).clamp(0, pages.length - 1);
      _recomputeFinds(jumpToFirst: _query.isNotEmpty && initialPage == 1);
    }
    notifyListeners();
  }

  void toggleLanguage(OcrLanguage language, bool on) {
    final next = {..._languages};
    on ? next.add(language) : next.remove(language);
    if (next.isEmpty) return; // one language at least
    _languages = next;
    languageStore.save(next);
    notifyListeners();
  }

  /// Goes back to the languages and the button, to read the text again.
  void readAgain() {
    if (_state == OcrScreenState.running) return;
    _state = OcrScreenState.setup;
    _failure = null;
    notifyListeners();
  }

  /// Reads every page. The text replaces what was there only if every page is
  /// read.
  Future<void> start() async {
    if (_state == OcrScreenState.running) return;
    _state = OcrScreenState.running;
    _failure = null;
    _cancelling = false;
    _cancelRequested = false;
    _donePages = 0;
    _totalPages = 0;
    notifyListeners();
    final languages = {..._languages};
    final code = ocrLanguageCode(languages);
    OcrPageSource? source;
    try {
      await engine.keepAwake(true);
      source = await sources.open(document);
      _totalPages = source.pageCount;
      notifyListeners();
      final read = <OcrPage>[];
      for (var i = 0; i < source.pageCount; i++) {
        if (_cancelRequested) throw const OcrException(OcrErrorCode.cancelled);
        final image = await source.imageOf(i);
        if (_cancelRequested) throw const OcrException(OcrErrorCode.cancelled);
        final result = await _recognize(image, languages);
        read.add(
          OcrPage(
            documentId: document.id,
            pageNumber: i + 1,
            language: code,
            text: result.text.trim(),
            confidence: result.confidence,
            layout: result.layout,
          ),
        );
        _donePages = i + 1;
        if (!_disposed) notifyListeners();
      }
      if (_cancelRequested) throw const OcrException(OcrErrorCode.cancelled);
      await texts.replaceDocument(document.id, read);
      await _markDone();
      if (_disposed) return;
      _pages = read;
      _structured.clear();
      _pageIndex = 0;
      _state = OcrScreenState.done;
      _recomputeFinds();
    } on OcrException catch (e) {
      _finish(e.code == OcrErrorCode.cancelled ? null : OcrFailure.engine);
    } on OcrSourceException catch (e) {
      _finish(switch (e.error) {
        OcrSourceError.unsupported => OcrFailure.unsupported,
        OcrSourceError.passwordProtected => OcrFailure.passwordProtected,
        OcrSourceError.unreadable => OcrFailure.unreadable,
      });
    } catch (_) {
      _finish(OcrFailure.engine);
    } finally {
      await source?.dispose();
      await engine.keepAwake(false);
      await engine.close();
      _cancelling = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// After a cancel or a failure: back to what was there before the read.
  void _finish(OcrFailure? failure) {
    _failure = failure;
    _state = failure != null
        ? OcrScreenState.failed
        : _pages.isEmpty
        ? OcrScreenState.setup
        : OcrScreenState.done;
  }

  Future<void> _markDone() async {
    try {
      final current = await documents.get(document.id);
      if (current != null && current.ocrStatus != OcrStatus.done) {
        await documents.update(current.copyWith(ocrStatus: OcrStatus.done));
      }
    } catch (_) {
      // The text is saved; the badge can wait for the next read.
    }
  }

  /// Reads one page, but lets a cancel end the wait at once: the engine may
  /// need a while to stop the page, and the screen must not wait for it. A
  /// result that arrives after a cancel is thrown away.
  Future<OcrPageResult> _recognize(OcrImage image, Set<OcrLanguage> languages) {
    final read = engine.recognize(image, languages);
    // An answer that comes late (a result or an error) is not used.
    unawaited(read.then<void>((_) {}, onError: (Object _) {}));
    final signal = Completer<OcrPageResult>();
    _waiting = signal;
    return Future.any([read, signal.future]);
  }

  /// Stops the read at once: the wait for the page being read ends, the engine
  /// is told to stop it, and nothing of the job is kept.
  Future<void> cancel() async {
    if (_state != OcrScreenState.running || _cancelRequested) return;
    _cancelRequested = true;
    _cancelling = true;
    notifyListeners();
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) {
      waiting.completeError(const OcrException(OcrErrorCode.cancelled));
    }
    await engine.cancel();
  }

  // Pages.

  void goToPage(int index) {
    if (index < 0 || index >= _pages.length || index == _pageIndex) return;
    _pageIndex = index;
    notifyListeners();
  }

  // Find in the text.

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _recomputeFinds(jumpToFirst: true);
    notifyListeners();
  }

  void nextFind() => _stepFind(1);

  void previousFind() => _stepFind(-1);

  void _stepFind(int by) {
    if (_finds.isEmpty) return;
    _findIndex = (_findIndex + by) % _finds.length;
    if (_findIndex < 0) _findIndex += _finds.length;
    _pageIndex = _finds[_findIndex].pageIndex;
    notifyListeners();
  }

  void _recomputeFinds({bool jumpToFirst = false}) {
    final terms = searchTerms(_query);
    if (terms.isEmpty) {
      _finds = const [];
      _findIndex = 0;
      return;
    }
    final found = <OcrFind>[];
    for (var i = 0; i < _pages.length; i++) {
      for (final range in FoldedText.of(shownTextOf(i)).find(terms)) {
        found.add(OcrFind(i, range));
      }
    }
    _finds = found;
    _findIndex = 0;
    if (jumpToFirst && found.isNotEmpty) {
      // On the page asked for if it has a match, else the first one.
      final onPage = found.indexWhere((f) => f.pageIndex == _pageIndex);
      _findIndex = onPage >= 0 ? onPage : 0;
      _pageIndex = found[_findIndex].pageIndex;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_state == OcrScreenState.running) {
      _cancelRequested = true;
      final waiting = _waiting;
      if (waiting != null && !waiting.isCompleted) {
        waiting.completeError(const OcrException(OcrErrorCode.cancelled));
      }
      engine.cancel();
    }
    super.dispose();
  }
}

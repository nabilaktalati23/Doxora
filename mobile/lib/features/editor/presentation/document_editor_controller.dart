import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/isolate_runner.dart';
import 'package:document_app/core/image/jpeg_writer.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/editor/domain/crop_geometry.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';
import 'package:document_app/features/editor/domain/thumbnail_store.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter/foundation.dart';

enum EditorStatus {
  /// The pages are being read.
  loading,

  /// There are pages to edit.
  ready,

  /// The scan has no pages.
  empty,

  /// The pages could not be read.
  failed,
}

/// Something that went wrong that the screen should say, once.
enum EditorProblem {
  /// A change could not be saved; the page is as it was.
  saveFailed,

  /// A page's picture could not be made.
  pictureFailed,

  /// No page was found in the photo by Auto-detect; the whole photo was taken.
  noPageFound,
}

/// A page (or a whole scan) that was deleted and can be brought back. It does not
/// need the editor to be open: [undo] works on the stored records.
class PageDeletion {
  const PageDeletion({required this.wholeScan, required this.undo});

  /// Whether the page was the last one, so the whole scan went to the trash.
  final bool wholeScan;

  /// Brings it back, at the place it had.
  final Future<void> Function() undo;
}

/// A page that was replaced by a new picture, and how to put the old one back.
class PageReplacement {
  const PageReplacement({required this.undo});

  final Future<void> Function() undo;
}

/// What the thumbnail worker is given: the pixels of a small picture.
class _ThumbJob {
  _ThumbJob(this.rgba, this.width, this.height);

  final Uint8List rgba;
  final int width;
  final int height;
}

Uint8List _encodeThumb(_ThumbJob job) {
  final n = job.width * job.height;
  final rgb = Uint8List(n * 3);
  for (var i = 0, j = 0, k = 0; i < n; i++, j += 4, k += 3) {
    rgb[k] = job.rgba[j];
    rgb[k + 1] = job.rgba[j + 1];
    rgb[k + 2] = job.rgba[j + 2];
  }
  return encodeJpegRgb(rgb, job.width, job.height, 78);
}

/// The two sets of controls of the look of a page.
enum LookTab { filter, adjust }

/// A page as the editor draws it: raw pixels, and the recipe they were made from.
class EditorPicture {
  const EditorPicture(this.image, this.signature);

  final PreviewImage image;

  /// The parameters it was made for; it is out of date when they change.
  final String signature;
}

/// The state of the document editor, apart from how it looks: the pages in
/// order, which one is open, the straightened picture of each page and its small
/// thumbnail, and the crop being edited.
///
/// **Edits are parameters, never pixels.** A change is saved to the page's
/// record the moment it is made (Apply, rotate), so closing the editor or going
/// to another page loses nothing; the original file is only read. The first time
/// a scan is opened, each page with no crop gets its automatic crop, so a scan
/// from the camera opens already straightened.
///
/// Pictures are made one at a time in the background, the open page first, and
/// the editor keeps only the open photo and its neighbour in memory.
class DocumentEditorController extends ChangeNotifier {
  DocumentEditorController({
    required this.documentId,
    required this.repository,
    required this.originalFile,
    required this.processor,
    this.initialIndex = 0,
    this.previewSide = 1200,
    this.thumbSide = 240,
    this.cropPreviewSide = 260,
    this.interactiveSide = 800,
    this.documents,
    this.thumbnails,
  });

  final String documentId;
  final PageRepository repository;

  /// The file of a page's original.
  final File Function(ScanPage page) originalFile;
  final ImageProcessor processor;

  /// For taking a whole scan to the trash when its last page is deleted.
  final DocumentRepository? documents;

  /// Where the small pictures are kept between visits; none in tests that do not
  /// need it.
  final ThumbnailStore? thumbnails;
  final int initialIndex;
  final int previewSide;
  final int thumbSide;
  final int cropPreviewSide;

  /// The size of the preview while a slider is being dragged; the full
  /// [previewSide] is made when the finger lifts.
  final int interactiveSide;

  EditorStatus _status = EditorStatus.loading;
  List<ScanPage> _pages = const [];
  int _index = 0;
  bool _disposed = false;
  EditorProblem? _problem;

  final Map<String, EditorPicture> _previews = {};
  final Map<String, EditorPicture> _thumbs = {};
  final Set<String> _failedPictures = {};
  final Map<String, Quad> _auto = {};
  final LinkedHashMap<String, PhotoProxy> _proxies = LinkedHashMap();
  bool _working = false;
  bool _documentDeleted = false;

  // Look mode (filters and adjustments).
  bool _looking = false;
  LookTab _lookTab = LookTab.filter;
  PageParameters _lookDraft = PageParameters();
  WarpedPage? _warpFull;
  WarpedPage? _warpSmall;
  EditorPicture? _lookPreview;
  final Map<PageFilter, PreviewImage> _tiles = {};
  bool _interacting = false;
  bool _lookRendering = false;
  bool _lookDirty = false;
  int _lastLookMillis = 0;

  // Crop mode.
  bool _cropping = false;
  PhotoProxy? _cropProxy;
  Quad _draft = Quad.full();
  int _draftTurns = 0;
  bool _detecting = false;
  EditorPicture? _cropPreview;
  int _cropPreviewTicket = 0;
  Timer? _cropPreviewTimer;

  EditorStatus get status => _status;

  /// Whether the whole scan was taken to the trash (its last page was deleted).
  bool get documentDeleted => _documentDeleted;
  List<ScanPage> get pages => _pages;
  int get index => _index;
  ScanPage? get current => _pages.isEmpty ? null : _pages[_index];

  /// The last problem, until [clearProblem] is called.
  EditorProblem? get problem => _problem;

  void clearProblem() {
    if (_problem == null) return;
    _problem = null;
    notifyListeners();
  }

  /// The straightened picture of a page, or null while it is being made.
  EditorPicture? previewOf(String pageId) => _previews[pageId];

  /// The small picture of a page for the strip, or null while it is made.
  EditorPicture? thumbOf(String pageId) => _thumbs[pageId];

  /// The saved small picture of a page, if there is one for its present look.
  File? thumbFileOf(ScanPage page) =>
      thumbnails?.freshFile(page, _signature(page.parameters));

  /// Whether the picture of a page could not be made.
  bool pictureFailed(String pageId) => _failedPictures.contains(pageId);

  // Opening.

  /// Reads the pages and starts making their pictures.
  Future<void> open() async {
    try {
      final pages = await repository.pagesOf(documentId);
      if (_disposed) return;
      _pages = pages;
      if (pages.isEmpty) {
        _status = EditorStatus.empty;
      } else {
        _index = initialIndex.clamp(0, pages.length - 1);
        _status = EditorStatus.ready;
      }
    } catch (_) {
      if (_disposed) return;
      _status = EditorStatus.failed;
    }
    notifyListeners();
    if (_status == EditorStatus.ready) unawaited(_work());
  }

  // Moving between pages.

  void select(int i) {
    if (_cropping || _looking || i == _index || i < 0 || i >= _pages.length) {
      return;
    }
    _index = i;
    notifyListeners();
    unawaited(_work());
  }

  // Pictures.

  /// The recipe of a page's picture. It is [renderParametersOf], the same
  /// function the final render uses, with the crop or the turn being tried in
  /// the crop mode in place of the saved ones.
  static RenderParameters _renderParameters(
    PageParameters p, {
    int? turns,
    Quad? quad,
  }) => renderParametersOf(
    p.copyWith(corners: quad?.toList(), quarterTurns: turns),
  );

  static String _signature(PageParameters p) =>
      '${p.corners?.map((v) => v.toStringAsFixed(4)).join(',')}|'
      '${p.quarterTurns}|${p.filter.name}|${p.brightness}|${p.contrast}|'
      '${p.sharpness}|${p.shadowRemoval}';

  Future<PhotoProxy> _proxyOf(ScanPage page) async {
    final held = _proxies.remove(page.id);
    if (held != null) {
      _proxies[page.id] = held;
      return held;
    }
    final proxy = await processor.openProxy(
      originalFile(page).path,
      longSide: 1600,
    );
    _proxies[page.id] = proxy;
    // Only the page being edited and the one before it keep their photo.
    while (_proxies.length > 2) {
      _proxies.remove(_proxies.keys.first);
    }
    return proxy;
  }

  /// What still has to be made, in the order it is made: the open page, then its
  /// neighbours, then the rest.
  List<ScanPage> _order() {
    final order = <int>[_index];
    for (var d = 1; d < _pages.length; d++) {
      if (_index + d < _pages.length) order.add(_index + d);
      if (_index - d >= 0) order.add(_index - d);
    }
    return [for (final i in order) _pages[i]];
  }

  Future<void> _work() async {
    if (_working) return;
    _working = true;
    try {
      var again = true;
      while (again && !_disposed) {
        again = false;
        for (final page in _order()) {
          if (_disposed) return;
          // A page may have been changed since the order was made.
          final fresh = _pages.firstWhere(
            (p) => p.id == page.id,
            orElse: () => page,
          );
          // Closing the crop starts the work again.
          if (_cropping || _looking) return;
          if (await _makePictures(fresh)) {
            again = true;
            break;
          }
        }
      }
    } finally {
      _working = false;
    }
  }

  /// Makes whatever the page lacks. Returns true if it made something, so the
  /// order is taken again (the open page may have changed in the meantime).
  Future<bool> _makePictures(ScanPage page) async {
    if (_failedPictures.contains(page.id)) return false;
    final wantsCrop = page.parameters.corners == null;
    final wantsPreview =
        _near(page.id) &&
        _previews[page.id]?.signature != _signature(page.parameters);
    final wantsThumb =
        _thumbs[page.id]?.signature != _signature(page.parameters) &&
        thumbFileOf(page) == null;
    if (!wantsCrop && !wantsPreview && !wantsThumb) return false;
    try {
      var current = page;
      if (wantsCrop) {
        final quad = await _autoCrop(current);
        current = await _saveParameters(
          current,
          current.parameters.copyWith(corners: quad.toList()),
        );
        _replace(current);
      }
      final proxy = await _proxyOf(current);
      final render = _renderParameters(current.parameters);
      final signature = _signature(current.parameters);
      if (_near(current.id) && _previews[current.id]?.signature != signature) {
        final preview = await processor.renderPreview(
          proxy,
          render,
          longSide: previewSide,
        );
        _previews[current.id] = EditorPicture(preview, signature);
        _trimPreviews();
      }
      if (_thumbs[current.id]?.signature != signature &&
          thumbFileOf(current) == null) {
        final thumb = await processor.renderPreview(
          proxy,
          render,
          longSide: thumbSide,
        );
        _thumbs[current.id] = EditorPicture(thumb, signature);
        await _keepThumbnail(current, thumb, signature);
      }
      if (!_disposed) notifyListeners();
      return true;
    } catch (_) {
      _failedPictures.add(page.id);
      _problem = EditorProblem.pictureFailed;
      if (!_disposed) notifyListeners();
      return false;
    }
  }

  /// The open page and its neighbours: the pages whose straightened picture is
  /// kept.
  Set<String> get _nearIds => {
    for (var i = _index - 1; i <= _index + 1; i++)
      if (i >= 0 && i < _pages.length) _pages[i].id,
  };

  bool _near(String pageId) => _nearIds.contains(pageId);

  void _trimPreviews() {
    final keep = _nearIds;
    _previews.removeWhere((id, _) => !keep.contains(id));
  }

  Future<Quad> _autoCrop(ScanPage page) async {
    final known = _auto[page.id];
    if (known != null) return known;
    final proxy = await _proxyOf(page);
    final aspect = proxy.sourceWidth / proxy.sourceHeight;
    final detection = await processor.detectInPhoto(originalFile(page).path);
    final quad = detection != null && detection.isConfident
        ? CropGeometry.fromDetection(detection.corners, aspect: aspect)
        : Quad.full();
    return _auto[page.id] = quad;
  }

  Future<ScanPage> _saveParameters(
    ScanPage page,
    PageParameters parameters,
  ) async {
    try {
      return await repository.updateParameters(page.id, parameters);
    } catch (_) {
      _problem = EditorProblem.saveFailed;
      if (!_disposed) notifyListeners();
      rethrow;
    }
  }

  void _replace(ScanPage page) {
    final i = _pages.indexWhere((p) => p.id == page.id);
    if (i < 0) return;
    _pages = [..._pages]..[i] = page;
  }

  /// Saves the thumbnail so that the next visit does not make it again. A failure
  /// only costs the next visit that time.
  Future<void> _keepThumbnail(
    ScanPage page,
    PreviewImage thumb,
    String signature,
  ) async {
    final store = thumbnails;
    if (store == null) return;
    try {
      final jpeg = await runInBackground(
        _encodeThumb,
        _ThumbJob(thumb.rgba, thumb.width, thumb.height),
      );
      final saved = await store.save(page, signature, jpeg);
      _replace(saved);
    } catch (_) {
      // The picture is still in memory; it is made and saved again next time.
    }
  }

  // Managing the pages.

  bool get _managing => !_cropping && !_looking;

  /// Reads the pages again (after pages were added, replaced or brought back)
  /// and keeps the open page open if it is still there.
  Future<void> reload() async {
    try {
      final openId = current?.id;
      final pages = await repository.pagesOf(documentId);
      if (_disposed) return;
      _pages = pages;
      final ids = {for (final p in pages) p.id};
      _previews.removeWhere((id, _) => !ids.contains(id));
      _thumbs.removeWhere((id, _) => !ids.contains(id));
      _auto.removeWhere((id, _) => !ids.contains(id));
      if (pages.isEmpty) {
        _status = EditorStatus.empty;
      } else {
        _status = EditorStatus.ready;
        final at = pages.indexWhere((p) => p.id == openId);
        _index = at >= 0 ? at : _index.clamp(0, pages.length - 1);
      }
      notifyListeners();
      if (_status == EditorStatus.ready) unawaited(_work());
    } catch (_) {
      if (_disposed) return;
      _problem = EditorProblem.saveFailed;
      notifyListeners();
    }
  }

  /// Puts the page at [from] at the place [to] (an index in the list as it is
  /// after the move) and saves the order. The page that was open stays open.
  /// Returns false if nothing moved or the order could not be saved (it is then
  /// as it was).
  Future<bool> movePage(int from, int to) async {
    if (!_managing) return false;
    final last = _pages.length - 1;
    if (from < 0 || from > last || to < 0 || to > last || from == to) {
      return false;
    }
    final before = _pages;
    final openId = current?.id;
    final order = [..._pages];
    final moved = order.removeAt(from);
    order.insert(to, moved);
    _pages = order;
    _index = _pages.indexWhere((p) => p.id == openId);
    notifyListeners();
    try {
      final saved = await repository.reorder(documentId, [
        for (final p in order) p.id,
      ]);
      if (_disposed) return true;
      _pages = saved;
      _index = _pages.indexWhere((p) => p.id == openId);
      notifyListeners();
      return true;
    } catch (_) {
      if (_disposed) return false;
      _pages = before;
      _index = _pages.indexWhere((p) => p.id == openId);
      _problem = EditorProblem.saveFailed;
      notifyListeners();
      return false;
    }
  }

  /// Moves a page by [delta] places (negative is earlier).
  Future<bool> movePageBy(int index, int delta) =>
      movePage(index, (index + delta).clamp(0, _pages.length - 1));

  /// Turns the page at [index] a quarter turn clockwise and saves it.
  Future<void> rotatePage(int index) async {
    if (!_managing || index < 0 || index >= _pages.length) return;
    final page = _pages[index];
    try {
      final saved = await _saveParameters(
        page,
        page.parameters.copyWith(
          quarterTurns: (page.parameters.quarterTurns + 1) % 4,
        ),
      );
      _replace(saved);
      notifyListeners();
      unawaited(_work());
    } catch (_) {
      // Said through [problem].
    }
  }

  /// Deletes the page at [index] (softly: its record and files stay, and the
  /// pages after it move up). The last page of a scan takes the whole scan to the
  /// trash. Returns what is needed to undo it, or null if it could not be done.
  Future<PageDeletion?> deletePage(int index) async {
    if (!_managing || index < 0 || index >= _pages.length) return null;
    final page = _pages[index];
    try {
      if (_pages.length == 1) {
        final docs = documents;
        if (docs == null) return null;
        await docs.softDelete(documentId);
        _documentDeleted = true;
        notifyListeners();
        return PageDeletion(
          wholeScan: true,
          undo: () async {
            await docs.restore(documentId);
            _documentDeleted = false;
            if (!_disposed) await reload();
          },
        );
      }
      await repository.softDelete(page.id);
      if (_disposed) return null;
      final openId = current?.id;
      _pages = [
        for (final p in _pages)
          if (p.id != page.id) p,
      ];
      final at = _pages.indexWhere((p) => p.id == openId);
      _index = at >= 0 ? at : index.clamp(0, _pages.length - 1);
      _previews.remove(page.id);
      _thumbs.remove(page.id);
      notifyListeners();
      unawaited(_work());
      return PageDeletion(
        wholeScan: false,
        undo: () async {
          await repository.restore(page.id);
          if (!_disposed) await reload();
        },
      );
    } catch (_) {
      if (!_disposed) {
        _problem = EditorProblem.saveFailed;
        notifyListeners();
      }
      return null;
    }
  }

  /// After the scanner put a new picture in place of the page [oldPageId]: reads
  /// the pages again and returns how to put the old one back, or null if the page
  /// was not replaced.
  Future<PageReplacement?> afterReplace(String oldPageId) async {
    final old = await repository.get(oldPageId, includeDeleted: true);
    await reload();
    if (old == null || _pages.any((p) => p.id == oldPageId)) return null;
    if (old.position >= _pages.length) return null;
    final fresh = _pages[old.position];
    return PageReplacement(
      undo: () async {
        await repository.softDelete(fresh.id);
        await repository.restore(old.id);
        if (!_disposed) await reload();
      },
    );
  }

  // Rotating, outside the crop.

  /// Turns the open page a quarter turn clockwise and saves it.
  Future<void> rotateCurrent() async {
    final page = current;
    if (page == null || _cropping || _looking) return;
    try {
      final saved = await _saveParameters(
        page,
        page.parameters.copyWith(
          quarterTurns: (page.parameters.quarterTurns + 1) % 4,
        ),
      );
      _replace(saved);
      notifyListeners();
      unawaited(_work());
    } catch (_) {
      // Said through [problem].
    }
  }

  // Looking: filters and adjustments.

  bool get looking => _looking;
  LookTab get lookTab => _lookTab;

  /// The filter and the adjustments being tried, as parameters. The crop and the
  /// turn in it are the page's own and are never changed from here.
  PageParameters get lookDraft => _lookDraft;

  /// The page with the draft look: small while a slider is dragged, full when it
  /// is let go.
  EditorPicture? get lookPreview => _lookPreview;

  /// How long the last preview of the look took, from the request to the pixels
  /// (milliseconds).
  int get lastLookMillis => _lastLookMillis;

  /// Whether the slider being dragged is showing the small preview.
  bool get interacting => _interacting;

  /// The page with each filter, small, for the tiles; null while it is made.
  PreviewImage? tileOf(PageFilter filter) => _tiles[filter];

  /// Whether the draft differs from what is saved.
  bool get lookChanged {
    final page = current;
    if (page == null) return false;
    final saved = page.parameters;
    return saved.filter != _lookDraft.filter ||
        saved.shadowRemoval != _lookDraft.shadowRemoval ||
        saved.brightness != _lookDraft.brightness ||
        saved.contrast != _lookDraft.contrast ||
        saved.sharpness != _lookDraft.sharpness;
  }

  /// Whether the draft is the page as captured (no filter, no adjustment).
  bool get lookIsDefault {
    final d = _lookDraft;
    return d.filter == PageFilter.original &&
        !d.shadowRemoval &&
        d.brightness == 0 &&
        d.contrast == 0 &&
        d.sharpness == 0;
  }

  /// Opens the filters or the adjustments of the open page (or switches between
  /// them when they are already open). The look is only tried until Apply.
  Future<void> startLook(LookTab tab) async {
    final page = current;
    if (page == null || _cropping) return;
    if (_looking) {
      _lookTab = tab;
      notifyListeners();
      return;
    }
    _looking = true;
    _lookTab = tab;
    _lookDraft = page.parameters;
    _lookPreview = null;
    _warpFull = null;
    _warpSmall = null;
    _tiles.clear();
    _interacting = false;
    notifyListeners();
    try {
      final proxy = await _proxyOf(page);
      if (_disposed || !_looking) return;
      final base = _renderParameters(page.parameters);
      _warpFull = await processor.warpPreview(
        proxy,
        base,
        longSide: previewSide,
      );
      if (_disposed || !_looking) return;
      _warpSmall = await processor.warpPreview(
        proxy,
        base,
        longSide: interactiveSide,
      );
      if (_disposed || !_looking) return;
      _markLookDirty();
      await _makeTiles(proxy, base);
    } catch (_) {
      if (!_disposed && _looking) {
        _endLook();
        _failedPictures.add(page.id);
        _problem = EditorProblem.pictureFailed;
        notifyListeners();
      }
    }
  }

  Future<void> _makeTiles(PhotoProxy proxy, RenderParameters base) async {
    final tileWarp = await processor.warpPreview(
      proxy,
      base,
      longSide: thumbSide,
    );
    for (final filter in PageFilter.values) {
      if (_disposed || !_looking) return;
      final tile = await processor.lookPreview(
        tileWarp,
        RenderParameters(
          filter:
              RenderFilter.values.asNameMap()[filter.name] ??
              RenderFilter.original,
        ),
      );
      if (_disposed || !_looking) return;
      _tiles[filter] = tile;
      notifyListeners();
    }
  }

  void _changeLook(PageParameters draft) {
    if (!_looking) return;
    _lookDraft = draft;
    notifyListeners();
    _markLookDirty();
  }

  /// Chooses a filter. Magic Color is chosen only by this call: nothing else
  /// turns it on.
  void setLookFilter(PageFilter filter) =>
      _changeLook(_lookDraft.copyWith(filter: filter));

  void setShadowRemoval(bool on) =>
      _changeLook(_lookDraft.copyWith(shadowRemoval: on));

  void setBrightness(double value) =>
      _changeLook(_lookDraft.copyWith(brightness: value));

  void setContrast(double value) =>
      _changeLook(_lookDraft.copyWith(contrast: value));

  void setSharpness(double value) =>
      _changeLook(_lookDraft.copyWith(sharpness: value));

  /// A slider was grabbed: the preview is made small and fast until it is let go.
  void beginInteraction() {
    if (!_looking || _interacting) return;
    _interacting = true;
    notifyListeners();
  }

  /// The slider was let go: the full preview is made.
  void endInteraction() {
    if (!_looking || !_interacting) return;
    _interacting = false;
    notifyListeners();
    _markLookDirty();
  }

  /// Puts the filter and the adjustments of the draft back to those of a page as
  /// it was captured: Original, shadows left in, brightness, contrast and
  /// sharpness at 0. The crop and the turn are not touched. Like every change
  /// here it is only tried until Apply.
  void resetAdjustments() {
    if (!_looking) return;
    final captured = PageParameters.defaults();
    _changeLook(
      _lookDraft.copyWith(
        filter: captured.filter,
        shadowRemoval: captured.shadowRemoval,
        brightness: captured.brightness,
        contrast: captured.contrast,
        sharpness: captured.sharpness,
      ),
    );
  }

  /// Saves the look to the page and closes the filters. Returns false if it
  /// could not be saved (they stay open).
  Future<bool> applyLook() async {
    final page = current;
    if (page == null || !_looking) return false;
    try {
      final saved = await _saveParameters(
        page,
        page.parameters.copyWith(
          filter: _lookDraft.filter,
          shadowRemoval: _lookDraft.shadowRemoval,
          brightness: _lookDraft.brightness,
          contrast: _lookDraft.contrast,
          sharpness: _lookDraft.sharpness,
        ),
      );
      _replace(saved);
      _endLook();
      notifyListeners();
      unawaited(_work());
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Leaves the filters without saving.
  void cancelLook() {
    if (!_looking) return;
    _endLook();
    notifyListeners();
    unawaited(_work());
  }

  void _endLook() {
    _looking = false;
    _interacting = false;
    _lookDirty = false;
    _lookPreview = null;
    _warpFull = null;
    _warpSmall = null;
    _tiles.clear();
  }

  void _markLookDirty() {
    _lookDirty = true;
    if (!_lookRendering) unawaited(_pumpLook());
  }

  /// Makes the preview of the draft, one at a time: while a slider moves, only
  /// the latest value is made, from the small page; when it is let go, the full
  /// one.
  Future<void> _pumpLook() async {
    _lookRendering = true;
    try {
      while (_lookDirty && _looking && !_disposed) {
        _lookDirty = false;
        final draft = _lookDraft;
        final small = _interacting;
        final warp = small ? (_warpSmall ?? _warpFull) : _warpFull;
        if (warp == null) break;
        final clock = Stopwatch()..start();
        final image = await processor.lookPreview(
          warp,
          _renderParameters(draft),
        );
        if (_disposed || !_looking) break;
        _lastLookMillis = clock.elapsedMilliseconds;
        _lookPreview = EditorPicture(
          image,
          '${_signature(draft)}${small ? '~' : ''}',
        );
        notifyListeners();
      }
    } catch (_) {
      if (!_disposed && _looking) {
        _problem = EditorProblem.pictureFailed;
        notifyListeners();
      }
    } finally {
      _lookRendering = false;
    }
  }

  // Cropping.

  bool get cropping => _cropping;

  /// The frame being edited, as fractions of the photo.
  Quad get draft => _draft;
  int get draftTurns => _draftTurns;

  /// The open photo, for drawing the frame over it. Null until it is read.
  PhotoProxy? get cropProxy => _cropProxy;

  /// Whether Auto-detect is under way.
  bool get detecting => _detecting;

  /// The straightened result of the frame being edited, small.
  EditorPicture? get cropPreview => _cropPreview;

  /// Whether the frame is the automatic one.
  bool get draftIsAuto {
    final auto = _auto[current?.id];
    return auto != null && CropGeometry.same(auto, _draft);
  }

  /// Whether the frame differs from what is saved (something to apply).
  bool get draftChanged {
    final page = current;
    if (page == null) return false;
    final saved = page.parameters.corners == null
        ? Quad.full()
        : Quad.fromList(page.parameters.corners!);
    return !CropGeometry.same(saved, _draft, tolerance: 0.0005) ||
        _draftTurns != page.parameters.quarterTurns;
  }

  /// Opens the crop of the open page.
  Future<void> startCrop() async {
    final page = current;
    if (page == null || _cropping || _looking) return;
    _cropping = true;
    _cropProxy = null;
    final saved = page.parameters.corners;
    _draft = saved == null ? Quad.full() : Quad.fromList(saved);
    _draftTurns = page.parameters.quarterTurns;
    _cropPreview = null;
    notifyListeners();
    try {
      final proxy = await _proxyOf(page);
      if (_disposed || !_cropping) return;
      _cropProxy = proxy;
      notifyListeners();
      _scheduleCropPreview(immediately: true);
    } catch (_) {
      _cropping = false;
      _failedPictures.add(page.id);
      _problem = EditorProblem.pictureFailed;
      if (!_disposed) notifyListeners();
    }
  }

  /// The photo's width over its height, for the geometry rules.
  double get aspect {
    final proxy = _cropProxy;
    return proxy == null ? 1 : proxy.sourceWidth / proxy.sourceHeight;
  }

  /// A frame changed by the hand.
  void setDraft(Quad quad) {
    if (!_cropping) return;
    _draft = quad;
    notifyListeners();
    _scheduleCropPreview();
  }

  /// The frame the finder sees in the photo, or the whole photo when it sees no
  /// page.
  Future<void> autoDetect() async {
    final page = current;
    if (page == null || !_cropping || _detecting) return;
    _detecting = true;
    notifyListeners();
    try {
      _auto.remove(page.id);
      final quad = await _autoCrop(page);
      if (_disposed || !_cropping) return;
      _draft = quad;
      if (CropGeometry.same(quad, Quad.full(), tolerance: 0.0005)) {
        _problem = EditorProblem.noPageFound;
      }
    } catch (_) {
      _problem = EditorProblem.pictureFailed;
    } finally {
      _detecting = false;
      if (!_disposed) {
        notifyListeners();
        _scheduleCropPreview(immediately: true);
      }
    }
  }

  /// The whole photo as the frame.
  void fullPage() {
    if (!_cropping) return;
    _draft = Quad.full();
    notifyListeners();
    _scheduleCropPreview(immediately: true);
  }

  /// Turns the result a quarter turn; the frame stays where it is on the photo.
  void rotateDraft() {
    if (!_cropping) return;
    _draftTurns = (_draftTurns + 1) % 4;
    notifyListeners();
    _scheduleCropPreview(immediately: true);
  }

  /// Back to how the page was cropped when it came in: the automatic crop, not
  /// turned.
  Future<void> resetCrop() async {
    if (!_cropping) return;
    _draftTurns = 0;
    await autoDetect();
  }

  /// Saves the frame and the turn to the page and closes the crop. Returns
  /// false if it could not be saved (the crop stays open).
  Future<bool> applyCrop() async {
    final page = current;
    if (page == null || !_cropping) return false;
    try {
      final saved = await _saveParameters(
        page,
        page.parameters.copyWith(
          corners: _draft.toList(),
          quarterTurns: _draftTurns,
        ),
      );
      _replace(saved);
      _endCrop();
      notifyListeners();
      unawaited(_work());
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Leaves the crop without saving.
  void cancelCrop() {
    if (!_cropping) return;
    _endCrop();
    notifyListeners();
    unawaited(_work());
  }

  void _endCrop() {
    _cropping = false;
    _cropPreviewTimer?.cancel();
    _cropPreviewTicket++;
    _cropPreview = null;
    _cropProxy = null;
  }

  void _scheduleCropPreview({bool immediately = false}) {
    _cropPreviewTimer?.cancel();
    final ticket = ++_cropPreviewTicket;
    _cropPreviewTimer = Timer(
      immediately ? Duration.zero : const Duration(milliseconds: 120),
      () => _renderCropPreview(ticket),
    );
  }

  Future<void> _renderCropPreview(int ticket) async {
    final page = current;
    final proxy = _cropProxy;
    if (page == null || proxy == null || !_cropping) return;
    final params = page.parameters.copyWith(
      corners: _draft.toList(),
      quarterTurns: _draftTurns,
    );
    try {
      final image = await processor.renderPreview(
        proxy,
        _renderParameters(params),
        longSide: cropPreviewSide,
      );
      if (_disposed || !_cropping || ticket != _cropPreviewTicket) return;
      _cropPreview = EditorPicture(image, _signature(params));
      notifyListeners();
    } catch (_) {
      // A preview that cannot be made leaves the last one; the frame still works.
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cropPreviewTimer?.cancel();
    super.dispose();
  }
}

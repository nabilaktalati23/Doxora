import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/jpeg_info.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_document.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';

/// A [ScanSession] on the app's own storage: each capture is written to
/// `pages/<documentId>/original/` and recorded as the next page of a scanned
/// document before [save] returns.
///
/// Order of the steps, so that a failure leaves nothing half done: the file is
/// written first (atomically, from the camera's cache file, never held in
/// memory), then the document is made if this is the first page of a new scan,
/// then the page record is added. If a later step fails, the file (and a
/// document made a moment ago) is taken back.
class StorageScanSession implements ScanSession {
  /// A session that makes a new scanned document with the first page, or, with
  /// [appendTo], adds to that scanned document.
  StorageScanSession({
    required this.openStorage,
    required this.title,
    this.appendTo,
    this.replacePageId,
    DateTime Function()? clock,
  }) : assert(
         replacePageId == null || appendTo != null,
         'a page is replaced in a scan that exists',
       ),
       _clock = clock ?? DateTime.now;

  /// The storage, opened (the app opens it in the background at start).
  final Future<DocumentStorage> Function() openStorage;

  /// The name of a new document.
  final ScanTitle title;

  /// The scanned document to add to, or null for a new one.
  final String? appendTo;

  /// With [appendTo]: the page that the first picture takes the place of (it is
  /// deleted softly, so the change can be undone). Later pictures are added.
  final String? replacePageId;
  bool _replaced = false;

  final DateTime Function() _clock;

  DocumentStorage? _storage;
  String? _documentId;
  int _count = 0;
  bool _prepared = false;
  bool _documentExists = false;
  final List<ScanPage> _added = [];

  /// Saves go one after the other, so the pages keep the order of the shutter.
  Future<void> _queue = Future.value();

  @override
  String? get documentId => _documentId;

  @override
  int get pageCount => _count;

  @override
  List<ScanPage> get added => List.unmodifiable(_added);

  @override
  ScanOutcome? get outcome {
    final id = _documentId;
    if (id == null || _added.isEmpty) return null;
    return ScanOutcome(documentId: id, pageCount: _count);
  }

  @override
  File originalFile(ScanPage page) {
    final storage = _storage;
    if (storage == null) throw StateError('no page has been saved yet');
    return storage.storage.resolve(page.originalPath);
  }

  @override
  Future<ScanPage> save(CapturedPhoto photo) {
    final saved = _queue.then((_) => _save(photo));
    _queue = saved.then<void>((_) {}, onError: (_) {});
    return saved;
  }

  Future<void> _prepare(DocumentStorage storage) async {
    if (_prepared) return;
    final existing = appendTo;
    if (existing == null) {
      _documentId = DocumentId.generate();
    } else {
      final document = await storage.documents.get(existing);
      if (document == null || document.source != DocumentSource.scan) {
        throw PageDocumentNotFoundException(existing);
      }
      _documentId = existing;
      _documentExists = true;
      _count = (await storage.pages.pagesOf(existing)).length;
    }
    _prepared = true;
  }

  Future<ScanPage> _save(CapturedPhoto photo) async {
    final storage = _storage ??= await openStorage();
    await _prepare(storage);
    final documentId = _documentId!;
    final pageId = DocumentId.generate();
    final path = AppStorage.originalPagePath(documentId, pageId, 'jpg');
    final cache = File(photo.path);
    var madeDocument = false;
    try {
      final size = await storage.storage.writeAtomicFromStream(
        path,
        cache.openRead(),
      );
      final now = _clock();
      if (!_documentExists) {
        await storage.documents.create(
          ScanDocument.create(id: documentId, title: title(now), now: now),
        );
        _documentExists = true;
        madeDocument = true;
      }
      final (width, height) = await _sizeOf(cache);
      final newPage = NewPage(
        id: pageId,
        documentId: documentId,
        originalPath: path,
        originalSizeBytes: size,
        originalWidth: width,
        originalHeight: height,
      );
      final replacing = replacePageId;
      final ScanPage page;
      if (replacing != null && !_replaced) {
        page = await storage.pages.replace(replacing, newPage);
        _replaced = true;
      } else {
        page = await storage.pages.add(newPage);
        _count++;
      }
      _added.add(page);
      await _discard(cache);
      return page;
    } catch (_) {
      await storage.storage.deleteFile(path);
      if (madeDocument) {
        _documentExists = false;
        try {
          await storage.documents.softDelete(documentId);
        } catch (_) {
          // The document is empty and has no file; nothing else to undo.
        }
        _prepared = false;
      }
      await _discard(cache);
      rethrow;
    }
  }

  /// The size as seen, from the header of the file; nulls if it cannot be read.
  static Future<(int?, int?)> _sizeOf(File file) async {
    RandomAccessFile? handle;
    try {
      handle = await file.open();
      final bytes = Uint8List.fromList(await handle.read(256 * 1024));
      final (w, h) = JpegInfo.parse(bytes).orientedSize;
      return (w, h);
    } catch (_) {
      return (null, null);
    } finally {
      await handle?.close();
    }
  }

  static Future<void> _discard(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } catch (_) {
      // A cache file left behind is cleared by the system.
    }
  }
}

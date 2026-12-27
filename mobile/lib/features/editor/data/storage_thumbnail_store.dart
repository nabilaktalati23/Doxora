import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/domain/thumbnail_store.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';

/// The thumbnails of the pages in the app's storage, in
/// `pages/<documentId>/thumb/<pageId>_<fingerprint>.jpg`, recorded on the page
/// (`thumbnailPath`). Writing is atomic; the thumbnail it replaces is removed
/// (it is derived and can always be made again).
class StorageThumbnailStore implements ThumbnailStore {
  StorageThumbnailStore(this.storage);

  final DocumentStorage storage;

  static String _pathFor(ScanPage page, String signature) =>
      'pages/${page.documentId}/thumb/${page.id}_${lookFingerprint(signature)}.jpg';

  @override
  File? freshFile(ScanPage page, String signature) {
    final path = page.thumbnailPath;
    if (path == null || path != _pathFor(page, signature)) return null;
    if (!storage.storage.exists(path)) return null;
    return storage.storage.resolve(path);
  }

  @override
  Future<ScanPage> save(ScanPage page, String signature, Uint8List jpeg) async {
    final path = _pathFor(page, signature);
    final old = page.thumbnailPath;
    await storage.storage.writeAtomic(path, jpeg);
    final saved = await storage.pages.setThumbnail(page.id, path);
    if (old != null && old != path) {
      try {
        await storage.storage.deleteFile(old);
      } catch (_) {
        // A stale thumbnail left behind is only wasted space.
      }
    }
    return saved;
  }
}

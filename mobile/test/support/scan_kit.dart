import 'dart:io';

import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:image/image.dart' as img;

/// A scanned document made as the scanner makes it: [count] JPEG captures saved
/// as pages through a session. Gives the session (its pages and document) and
/// helpers to add pages to it later.
class ScanKit {
  ScanKit(this.storage, this.cache);

  final DocumentStorage storage;
  final Directory cache;
  int _shots = 0;

  /// One JPEG capture in the cache, different from the others.
  CapturedPhoto shoot({int w = 40, int h = 30}) {
    final i = _shots++;
    final image = img.Image(width: w, height: h);
    img.fill(image, color: img.ColorRgb8((30 + 37 * i) % 256, 80, 160));
    final bytes = img.encodeJpg(image);
    final file = File('${cache.path}/kit_$i.jpg')..writeAsBytesSync(bytes);
    return CapturedPhoto(
      path: file.path,
      bytes: bytes.length,
      took: Duration.zero,
    );
  }

  StorageScanSession session({
    String? appendTo,
    String? replacePageId,
    String title = 'Scan',
  }) => StorageScanSession(
    openStorage: () async => storage,
    title: (_) => title,
    appendTo: appendTo,
    replacePageId: replacePageId,
  );

  /// A new scan of [count] pages; returns its document id and the pages.
  Future<(String, List<ScanPage>)> scan(
    int count, {
    String title = 'Scan',
  }) async {
    final s = session(title: title);
    for (var i = 0; i < count; i++) {
      await s.save(shoot());
    }
    return (s.documentId!, s.added);
  }

  /// Adds [count] pages to the scan.
  Future<List<ScanPage>> append(String documentId, int count) async {
    final s = session(appendTo: documentId);
    for (var i = 0; i < count; i++) {
      await s.save(shoot());
    }
    return s.added;
  }

  /// Takes one new picture in place of [pageId].
  Future<ScanPage> replace(String documentId, String pageId) async {
    final s = session(appendTo: documentId, replacePageId: pageId);
    return s.save(shoot());
  }
}

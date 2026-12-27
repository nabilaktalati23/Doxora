import 'dart:io';

import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';

/// A [ScanSession] that keeps the pages in memory and writes no file, for the
/// tests of the scanner's controller and screen.
class FakeScanSession implements ScanSession {
  FakeScanSession({this.existing = 0, this.failWith});

  /// Pages that were already in the document (append mode).
  final int existing;

  /// If set, the next saves throw it.
  Object? failWith;

  /// The pictures handed over, in order.
  final List<CapturedPhoto> saved = [];

  final String _id = DocumentId.generate();
  final List<ScanPage> _added = [];

  @override
  String? get documentId => _added.isEmpty && existing == 0 ? null : _id;

  @override
  int get pageCount => existing + _added.length;

  @override
  List<ScanPage> get added => List.unmodifiable(_added);

  @override
  Future<ScanPage> save(CapturedPhoto photo) async {
    final error = failWith;
    if (error != null) throw error;
    saved.add(photo);
    final id = DocumentId.generate();
    final now = DateTime.utc(2026, 12, 8, 10);
    final page = ScanPage(
      id: id,
      documentId: _id,
      position: existing + _added.length,
      originalPath: 'pages/$_id/original/$id.jpg',
      originalSizeBytes: photo.bytes,
      createdAt: now,
      updatedAt: now,
    );
    _added.add(page);
    return page;
  }

  @override
  File originalFile(ScanPage page) => File('/fake/${page.originalPath}');

  @override
  ScanOutcome? get outcome => _added.isEmpty
      ? null
      : ScanOutcome(documentId: _id, pageCount: pageCount);
}

// The document record and its identifier (lib/features/documents/domain).
import 'dart:math';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:flutter_test/flutter_test.dart';

final _t0 = DateTime.utc(2026, 12, 7, 10);
const _id = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';

Document _document({
  String id = _id,
  String title = 'Rental agreement',
  int sizeBytes = 2048,
  int? pageCount,
  String relativePath =
      'pages/$_id/original/0a1b2c3d-4e5f-4a6b-9c7d-8e9f0a1b2c3d.pdf',
  String? thumbnailPath,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? deletedAt,
}) => Document(
  id: id,
  title: title,
  originalFileName: 'IMG_0042.pdf',
  kind: DocumentKind.pdf,
  mimeType: 'application/pdf',
  source: DocumentSource.import,
  sizeBytes: sizeBytes,
  pageCount: pageCount,
  relativePath: relativePath,
  thumbnailPath: thumbnailPath,
  createdAt: createdAt ?? _t0,
  updatedAt: updatedAt ?? _t0,
  deletedAt: deletedAt,
);

void main() {
  group('DocumentId', () {
    test('generates a lower-case version 4 UUID', () {
      final id = DocumentId.generate();
      expect(id, hasLength(36));
      expect(DocumentId.isValid(id), isTrue, reason: id);
      expect(id[14], '4');
      expect('89ab'.contains(id[19]), isTrue, reason: id);
    });

    test('is the same for the same seed, different for different ones', () {
      expect(DocumentId.generate(Random(1)), DocumentId.generate(Random(1)));
      expect(
        DocumentId.generate(Random(1)),
        isNot(DocumentId.generate(Random(2))),
      );
    });

    test('1,000 identifiers are all valid and all different', () {
      final ids = {for (var i = 0; i < 1000; i++) DocumentId.generate()};
      expect(ids, hasLength(1000));
      expect(ids.every(DocumentId.isValid), isTrue);
    });

    test('isValid refuses what is not a version 4 UUID', () {
      for (final value in [
        '',
        'abc',
        '3F2B8C1E-9A4D-4E6F-8B7A-1C2D3E4F5A6B',
        '3f2b8c1e-9a4d-1e6f-8b7a-1c2d3e4f5a6b',
        '3f2b8c1e-9a4d-4e6f-cb7a-1c2d3e4f5a6b',
        '3f2b8c1e9a4d4e6f8b7a1c2d3e4f5a6b',
        '../3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b',
      ]) {
        expect(DocumentId.isValid(value), isFalse, reason: value);
      }
    });
  });

  group('Document', () {
    test('keeps the title and the original file name apart', () {
      final renamed = _document().copyWith(title: 'Lease');
      expect(renamed.title, 'Lease');
      expect(renamed.originalFileName, 'IMG_0042.pdf');
    });

    test('is a value: equal when every field is equal', () {
      expect(_document(), _document());
      expect(_document().hashCode, _document().hashCode);
      expect(_document(), isNot(_document(title: 'Other')));
      expect(_document(pageCount: 3), isNot(_document()));
    });

    test('copyWith changes only what it is given', () {
      final base = _document(
        pageCount: 6,
        thumbnailPath: 'pages/$_id/thumb/a.jpg',
      );
      final changed = base.copyWith(
        sizeBytes: 9,
        updatedAt: _t0.add(const Duration(days: 1)),
      );
      expect(changed.sizeBytes, 9);
      expect(changed.updatedAt, _t0.add(const Duration(days: 1)));
      expect(changed.pageCount, 6);
      expect(changed.thumbnailPath, base.thumbnailPath);
      expect(changed.id, base.id);
      expect(changed.createdAt, base.createdAt);
    });

    test('copyWith can clear the thumbnail and the deletion time', () {
      final deleted = _document(
        thumbnailPath: 'pages/$_id/thumb/a.jpg',
        deletedAt: _t0,
      );
      expect(deleted.isDeleted, isTrue);
      final back = deleted.copyWith(
        clearThumbnailPath: true,
        clearDeletedAt: true,
      );
      expect(back.thumbnailPath, isNull);
      expect(back.deletedAt, isNull);
      expect(back.isDeleted, isFalse);
    });

    test('refuses an id that is not a UUID', () {
      expect(() => _document(id: 'x'), throwsArgumentError);
    });

    test('refuses a blank title, a negative size, a page count under 1', () {
      expect(() => _document(title: '   '), throwsArgumentError);
      expect(() => _document(sizeBytes: -1), throwsArgumentError);
      expect(() => _document(pageCount: 0), throwsArgumentError);
      expect(_document(sizeBytes: 0).sizeBytes, 0);
    });

    test('refuses a path that is absolute or leaves the storage', () {
      expect(() => _document(relativePath: '/data/x.pdf'), throwsArgumentError);
      expect(() => _document(relativePath: '../x.pdf'), throwsArgumentError);
      expect(() => _document(thumbnailPath: '../x.jpg'), throwsArgumentError);
    });

    test('refuses a time that is not UTC', () {
      expect(
        () => _document(createdAt: DateTime(2026, 12, 7)),
        throwsArgumentError,
      );
      expect(
        () => _document(updatedAt: DateTime(2026, 12, 7)),
        throwsArgumentError,
      );
      expect(
        () => _document(deletedAt: DateTime(2026, 12, 7)),
        throwsArgumentError,
      );
    });

    test('keeps titles in any script as they are', () {
      for (final title in [
        'فاتورة Atlas Market',
        'Kira sözleşmesi İı',
        '日本語',
      ]) {
        expect(_document(title: title).title, title);
      }
    });
  });
}

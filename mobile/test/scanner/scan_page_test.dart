// The records of a scanned page (scan_page.dart, scan_document.dart): what is
// chosen for a page, how it is written down, and what a page may be.
import 'dart:convert';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/scanner/domain/scan_document.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';

const _doc = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const _page = '0a1b2c3d-4e5f-4a6b-9c7d-8e9f0a1b2c3d';

final _quad = [0.1, 0.1, 0.9, 0.12, 0.88, 0.95, 0.08, 0.9];

ScanPage _scanPage({
  String? processed,
  PageParameters? parameters,
  int position = 0,
  DateTime? deletedAt,
}) => ScanPage(
  id: _page,
  documentId: _doc,
  position: position,
  originalPath: 'pages/$_doc/original/$_page.jpg',
  originalSizeBytes: 4000000,
  originalWidth: 3000,
  originalHeight: 4000,
  processedPath: processed,
  parameters: parameters,
  createdAt: DateTime.utc(2026, 12, 7),
  updatedAt: DateTime.utc(2026, 12, 7),
  deletedAt: deletedAt,
);

void main() {
  group('PageParameters', () {
    test(
      'the defaults are the page as captured: original look, nothing set',
      () {
        final defaults = PageParameters.defaults();
        expect(defaults.filter, PageFilter.original);
        expect(defaults.corners, isNull);
        expect(defaults.quarterTurns, 0);
        expect(defaults.brightness, 0);
        expect(defaults.contrast, 0);
        expect(defaults.sharpness, 0);
        expect(defaults.isDefault, isTrue);
      },
    );

    test('Magic Color is only ever chosen, never a default', () {
      expect(PageParameters().filter, isNot(PageFilter.magicColor));
      expect(PageParameters.defaults().filter, isNot(PageFilter.magicColor));
      expect(PageParameters.fromJson('{}').filter, PageFilter.original);
      expect(PageParameters.fromJson('not json').filter, PageFilter.original);
      expect(PageParameters(filter: PageFilter.magicColor).isDefault, isFalse);
    });

    test('the filters are the ones decided: original, colour, grayscale, black and white, Magic Color', () {
      expect(PageFilter.values.map((f) => f.name), [
        'original',
        'color',
        'grayscale',
        'blackWhite',
        'magicColor',
      ]);
    });

    test('everything survives being written and read', () {
      final chosen = PageParameters(
        corners: _quad,
        quarterTurns: 3,
        filter: PageFilter.blackWhite,
        brightness: -0.25,
        contrast: 0.5,
        sharpness: 0.75,
      );
      final back = PageParameters.fromJson(chosen.toJson());
      expect(back, chosen);
      expect(back.hashCode, chosen.hashCode);
      expect(back.corners, _quad);
    });

    test(
      'is a value: equal when every field is equal, and copyWith changes one',
      () {
        expect(PageParameters(corners: _quad), PageParameters(corners: _quad));
        expect(PageParameters(corners: _quad), isNot(PageParameters()));
        final base = PageParameters(corners: _quad, filter: PageFilter.color);
        final changed = base.copyWith(brightness: 0.1);
        expect(changed.filter, PageFilter.color);
        expect(changed.corners, _quad);
        expect(changed.brightness, 0.1);
        expect(base.copyWith(clearCorners: true).corners, isNull);
      },
    );

    test('the corners cannot be changed after they are made', () {
      final corners = [..._quad];
      final parameters = PageParameters(corners: corners);
      corners[0] = 0.5;
      expect(parameters.corners![0], 0.1);
      expect(() => parameters.corners![0] = 0.2, throwsUnsupportedError);
    });

    test('refuses what cannot be a crop, a turn or an adjustment', () {
      expect(() => PageParameters(corners: [0.1, 0.2]), throwsArgumentError);
      expect(
        () => PageParameters(corners: [..._quad.take(7), 1.5]),
        throwsArgumentError,
      );
      expect(
        () => PageParameters(corners: [..._quad.take(7), -0.1]),
        throwsArgumentError,
      );
      expect(
        () => PageParameters(corners: [..._quad.take(7), double.nan]),
        throwsArgumentError,
      );
      expect(() => PageParameters(quarterTurns: 4), throwsArgumentError);
      expect(() => PageParameters(quarterTurns: -1), throwsArgumentError);
      expect(() => PageParameters(brightness: 1.1), throwsArgumentError);
      expect(() => PageParameters(contrast: -1.1), throwsArgumentError);
      expect(() => PageParameters(sharpness: -0.1), throwsArgumentError);
      expect(() => PageParameters(sharpness: 1.1), throwsArgumentError);
      expect(
        PageParameters(brightness: -1, contrast: 1, sharpness: 1).contrast,
        1,
      );
    });

    test('a record that cannot be read gives the defaults, never an error', () {
      for (final bad in [
        '',
        'null',
        '[]',
        '"text"',
        '{"filter": 7}',
        '{"corners": [1, 2, 3]}',
        '{"corners": "x"}',
        '{"quarterTurns": 9}',
        '{"brightness": 5}',
        '{"brightness": "high"}',
        '{"filter": "sepia"}',
      ]) {
        final read = PageParameters.fromJson(bad);
        expect(read.corners, isNull, reason: bad);
        expect(read.isDefault, isTrue, reason: bad);
      }
    });

    test('a newer app\'s extra fields and unknown filter are tolerated', () {
      final read = PageParameters.fromJson(
        jsonEncode({
          'v': 7,
          'filter': 'hologram',
          'contrast': 0.4,
          'somethingNew': {'a': 1},
        }),
      );
      expect(read.filter, PageFilter.original);
      expect(read.contrast, 0.4);
    });

    test('holds no path and no picture', () {
      final json = jsonDecode(PageParameters(corners: _quad).toJson()) as Map;
      expect(json.keys.toSet(), {
        'v',
        'corners',
        'quarterTurns',
        'filter',
        'brightness',
        'contrast',
        'sharpness',
        'shadowRemoval',
      });
    });

    test('the shadow setting is kept, defaults to off, and reads as off from an older record', () {
      expect(PageParameters().shadowRemoval, isFalse);
      expect(PageParameters().isDefault, isTrue);
      final on = PageParameters(shadowRemoval: true);
      expect(on.isDefault, isFalse);
      expect(PageParameters.fromJson(on.toJson()).shadowRemoval, isTrue);
      expect(on, isNot(PageParameters()));
      expect(on.hashCode, isNot(PageParameters().hashCode));
      expect(on.copyWith(shadowRemoval: false).shadowRemoval, isFalse);
      expect(on.copyWith(brightness: 0.1).shadowRemoval, isTrue);
      // A record written before the setting existed has no such key.
      final older = PageParameters.fromJson(
        '{"v":1,"corners":null,"quarterTurns":1,"filter":"color","brightness":0.2,"contrast":0,"sharpness":0}',
      );
      expect(older.shadowRemoval, isFalse);
      expect(older.filter, PageFilter.color);
      expect(older.quarterTurns, 1);
      // Anything that is not true is off.
      expect(
        PageParameters.fromJson('{"v":1,"shadowRemoval":"yes"}').shadowRemoval,
        isFalse,
      );
    });
  });

  group('ScanPage', () {
    test(
      'a page as captured has no processed picture and shows its original',
      () {
        final page = _scanPage();
        expect(page.hasProcessed, isFalse);
        expect(page.isEdited, isFalse);
        expect(page.currentPath, page.originalPath);
        expect(page.parameters.isDefault, isTrue);
        expect(page.isDeleted, isFalse);
      },
    );

    test(
      'an edited page shows the processed picture, and keeps its original',
      () {
        final page = _scanPage(
          processed: 'pages/$_doc/processed/$_page.jpg',
          parameters: PageParameters(corners: _quad),
        );
        expect(page.hasProcessed, isTrue);
        expect(page.isEdited, isTrue);
        expect(page.currentPath, 'pages/$_doc/processed/$_page.jpg');
        expect(page.originalPath, 'pages/$_doc/original/$_page.jpg');
      },
    );

    test('a page with only parameters is already edited', () {
      expect(
        _scanPage(parameters: PageParameters(quarterTurns: 1)).isEdited,
        isTrue,
      );
    });

    test('is a value', () {
      expect(_scanPage(), _scanPage());
      expect(_scanPage(), isNot(_scanPage(position: 1)));
      expect(_scanPage().hashCode, _scanPage().hashCode);
    });

    test('refuses what cannot be a page', () {
      ScanPage make({
        String id = _page,
        String documentId = _doc,
        int position = 0,
        String originalPath = 'pages/x/original/y.jpg',
        int size = 1,
        int? width,
        String? processed,
        DateTime? created,
      }) => ScanPage(
        id: id,
        documentId: documentId,
        position: position,
        originalPath: originalPath,
        originalSizeBytes: size,
        originalWidth: width,
        processedPath: processed,
        createdAt: created ?? DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      expect(() => make(id: 'x'), throwsArgumentError);
      expect(() => make(documentId: 'x'), throwsArgumentError);
      expect(() => make(position: -1), throwsArgumentError);
      expect(() => make(size: -1), throwsArgumentError);
      expect(() => make(width: 0), throwsArgumentError);
      expect(() => make(originalPath: '../x.jpg'), throwsArgumentError);
      expect(() => make(originalPath: '/data/x.jpg'), throwsArgumentError);
      expect(() => make(processed: 'a/../../b.jpg'), throwsArgumentError);
      expect(() => make(created: DateTime(2026)), throwsArgumentError);
      expect(make(), isA<ScanPage>());
    });
  });

  group('paths of the pages', () {
    test('originals and processed pictures are in different folders', () {
      expect(AppStorage.originalFolder(_doc), 'pages/$_doc/original/');
      expect(AppStorage.processedFolder(_doc), 'pages/$_doc/processed/');
      expect(
        AppStorage.processedPagePath(_doc, _page),
        'pages/$_doc/processed/$_page.jpg',
      );
      expect(
        AppStorage.processedPagePath(_doc, _page),
        isNot(AppStorage.originalPagePath(_doc, _page, 'jpg')),
      );
    });

    test('the PDF of a scan has a place of its own', () {
      expect(AppStorage.scanPdfPath(_doc), 'pages/$_doc/document.pdf');
    });

    test('ids that are not UUIDs are refused', () {
      expect(() => AppStorage.originalFolder('../x'), throwsArgumentError);
      expect(() => AppStorage.processedFolder(''), throwsArgumentError);
      expect(
        () => AppStorage.processedPagePath(_doc, 'x'),
        throwsArgumentError,
      );
      expect(() => AppStorage.scanPdfPath('x/y'), throwsArgumentError);
    });
  });

  group('ScanDocument', () {
    test('is an ordinary document of source scan, with no PDF yet', () {
      final document = ScanDocument.create(
        id: _doc,
        title: 'Scan 7 Dec 2026',
        now: DateTime(2026, 12, 7, 10, 30),
      );
      expect(document.source, DocumentSource.scan);
      expect(document.kind, DocumentKind.pdf);
      expect(document.mimeType, 'application/pdf');
      expect(document.sizeBytes, 0);
      expect(document.pageCount, isNull);
      expect(document.relativePath, AppStorage.scanPdfPath(_doc));
      expect(document.extension, 'pdf');
      expect(document.createdAt.isUtc, isTrue);
      expect(document.isDeleted, isFalse);
    });
  });
}

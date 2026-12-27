// How a file is recognised for import (lib/features/documents/data/import_format.dart).
import 'package:document_app/features/documents/data/import_format.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _ascii(String text) => text.codeUnits;

void main() {
  group('by name', () {
    test('knows the four formats, whatever the case of the extension', () {
      expect(ImportFormat.forName('a.pdf'), ImportFormat.pdf);
      expect(ImportFormat.forName('A.PDF'), ImportFormat.pdf);
      expect(ImportFormat.forName('a.jpg'), ImportFormat.jpeg);
      expect(ImportFormat.forName('a.JPEG'), ImportFormat.jpeg);
      expect(ImportFormat.forName('a.png'), ImportFormat.png);
      expect(ImportFormat.forName('a.WebP'), ImportFormat.webp);
      expect(ImportFormat.forName('فاتورة.pdf'), ImportFormat.pdf);
      expect(ImportFormat.forName('my.scan.final.png'), ImportFormat.png);
    });

    test('refuses everything else', () {
      for (final name in [
        '',
        'a',
        'a.',
        'a.heic',
        'a.gif',
        'a.pdf.exe',
        'pdf',
      ]) {
        expect(ImportFormat.forName(name), isNull, reason: name);
      }
    });

    test('the picker is offered exactly the accepted extensions', () {
      expect(ImportFormat.allExtensions.toSet(), {
        'pdf',
        'jpg',
        'jpeg',
        'png',
        'webp',
        'doc',
        'docx',
        'odt',
        'rtf',
        'xls',
        'xlsx',
        'csv',
        'ods',
        'ppt',
        'pptx',
        'odp',
        'txt',
        'md',
      });
    });

    test('a PDF is a pdf document and a picture is an image', () {
      expect(ImportFormat.pdf.kind, DocumentKind.pdf);
      for (final f in [
        ImportFormat.jpeg,
        ImportFormat.png,
        ImportFormat.webp,
      ]) {
        expect(f.kind, DocumentKind.image);
      }
      expect(ImportFormat.jpeg.storedExtension, 'jpg');
    });
  });

  group('by the type the system reports', () {
    test('a missing or empty type agrees', () {
      expect(ImportFormat.pdf.acceptsMimeType(null), isTrue);
      expect(ImportFormat.pdf.acceptsMimeType(''), isTrue);
    });

    test('a type that says nothing agrees', () {
      for (final type in [
        'application/octet-stream',
        'binary/octet-stream',
        '*/*',
      ]) {
        expect(ImportFormat.png.acceptsMimeType(type), isTrue, reason: type);
      }
    });

    test('the right type agrees, in any case and with parameters', () {
      expect(ImportFormat.pdf.acceptsMimeType('application/pdf'), isTrue);
      expect(ImportFormat.pdf.acceptsMimeType('Application/PDF'), isTrue);
      expect(
        ImportFormat.pdf.acceptsMimeType('application/pdf; charset=binary'),
        isTrue,
      );
      expect(ImportFormat.jpeg.acceptsMimeType('image/jpg'), isTrue);
      expect(ImportFormat.pdf.acceptsMimeType('application/x-pdf'), isTrue);
    });

    test('another type disagrees', () {
      expect(ImportFormat.pdf.acceptsMimeType('image/png'), isFalse);
      expect(ImportFormat.png.acceptsMimeType('application/pdf'), isFalse);
      expect(ImportFormat.jpeg.acceptsMimeType('text/plain'), isFalse);
    });
  });

  group('by the first bytes', () {
    test('a PDF starts with %PDF-, even a little after the start', () {
      expect(ImportFormat.pdf.matchesHead(_ascii('%PDF-1.7\n')), isTrue);
      expect(
        ImportFormat.pdf.matchesHead([
          ...List.filled(100, 0),
          ..._ascii('%PDF-1.4'),
        ]),
        isTrue,
      );
      expect(
        ImportFormat.pdf.matchesHead([
          ...List.filled(1100, 0),
          ..._ascii('%PDF-1.4'),
        ]),
        isFalse,
        reason: 'the header must be within the first 1,024 bytes',
      );
      expect(ImportFormat.pdf.matchesHead(_ascii('hello world')), isFalse);
      expect(ImportFormat.pdf.matchesHead(const []), isFalse);
    });

    test('JPEG, PNG and WebP signatures', () {
      expect(ImportFormat.jpeg.matchesHead([0xFF, 0xD8, 0xFF, 0xE0]), isTrue);
      expect(ImportFormat.jpeg.matchesHead([0xFF, 0xD8]), isFalse);
      expect(
        ImportFormat.png.matchesHead([
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0,
        ]),
        isTrue,
      );
      expect(ImportFormat.png.matchesHead([0x89, 0x50, 0x4E, 0x47]), isFalse);
      expect(
        ImportFormat.webp.matchesHead([
          ..._ascii('RIFF'),
          1,
          2,
          3,
          4,
          ..._ascii('WEBP'),
        ]),
        isTrue,
      );
      expect(
        ImportFormat.webp.matchesHead([
          ..._ascii('RIFF'),
          1,
          2,
          3,
          4,
          ..._ascii('WAVE'),
        ]),
        isFalse,
      );
      expect(ImportFormat.webp.matchesHead(_ascii('RIFF')), isFalse);
    });

    test('a signature of one format is not another', () {
      final png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      expect(ImportFormat.jpeg.matchesHead(png), isFalse);
      expect(ImportFormat.pdf.matchesHead(png), isFalse);
    });
  });
}

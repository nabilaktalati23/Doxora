// Small, valid-enough sample files of every supported format, made from bytes
// in code (no file in the project, no dependency), for the import tests and
// for tool/import_check.dart on the phone.
//
// They are as real as the importer looks: a ZIP with the parts of a Word,
// Excel or PowerPoint file (stored, with no CRC), an OpenDocument ZIP whose
// first entry is its `mimetype`, an OLE2 file whose directory names the main
// stream, RTF and text. No application is meant to open them.
import 'dart:convert';
import 'dart:typed_data';

/// A ZIP archive with [entries] stored (not compressed), in the order given.
Uint8List buildZip(Map<String, List<int>> entries) {
  final body = BytesBuilder();
  final directory = BytesBuilder();
  var count = 0;
  entries.forEach((name, data) {
    final nameBytes = utf8.encode(name);
    final offset = body.length;
    final local = ByteData(30)
      ..setUint32(0, 0x04034B50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint32(18, data.length, Endian.little)
      ..setUint32(22, data.length, Endian.little)
      ..setUint16(26, nameBytes.length, Endian.little);
    body
      ..add(local.buffer.asUint8List())
      ..add(nameBytes)
      ..add(data);
    final central = ByteData(46)
      ..setUint32(0, 0x02014B50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, 20, Endian.little)
      ..setUint32(20, data.length, Endian.little)
      ..setUint32(24, data.length, Endian.little)
      ..setUint16(28, nameBytes.length, Endian.little)
      ..setUint32(42, offset, Endian.little);
    directory
      ..add(central.buffer.asUint8List())
      ..add(nameBytes);
    count++;
  });
  final end = ByteData(22)
    ..setUint32(0, 0x06054B50, Endian.little)
    ..setUint16(8, count, Endian.little)
    ..setUint16(10, count, Endian.little)
    ..setUint32(12, directory.length, Endian.little)
    ..setUint32(16, body.length, Endian.little);
  return (BytesBuilder()
        ..add(body.toBytes())
        ..add(directory.toBytes())
        ..add(end.buffer.asUint8List()))
      .toBytes();
}

List<int> _text(String text) => utf8.encode(text);

/// A Word, Excel or PowerPoint (Open XML) file: [mainPart] is
/// `word/document.xml`, `xl/workbook.xml` or `ppt/presentation.xml`.
Uint8List buildOpenXml(String mainPart) => buildZip({
  '[Content_Types].xml': _text('<Types/>'),
  '_rels/.rels': _text('<Relationships/>'),
  mainPart: _text('<main>Doxora sample</main>'),
});

Uint8List buildDocx() => buildOpenXml('word/document.xml');
Uint8List buildXlsx() => buildOpenXml('xl/workbook.xml');
Uint8List buildPptx() => buildOpenXml('ppt/presentation.xml');

/// An OpenDocument file: its first entry is the uncompressed `mimetype`.
Uint8List buildOpenDocument(String mimeType) => buildZip({
  'mimetype': _text(mimeType),
  'content.xml': _text('<office:document-content/>'),
  'META-INF/manifest.xml': _text('<manifest/>'),
});

Uint8List buildOdt() =>
    buildOpenDocument('application/vnd.oasis.opendocument.text');
Uint8List buildOds() =>
    buildOpenDocument('application/vnd.oasis.opendocument.spreadsheet');
Uint8List buildOdp() =>
    buildOpenDocument('application/vnd.oasis.opendocument.presentation');

/// An OLE2 compound file whose directory names one stream. Not a complete
/// compound file: it has what the importer looks for, the signature and the
/// stream name in UTF-16.
Uint8List buildOle2(String streamName, {int paddingBytes = 2048}) {
  final bytes = BytesBuilder()
    ..add(const [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])
    ..add(Uint8List(512 - 8))
    ..add(Uint8List(paddingBytes));
  for (final unit in streamName.codeUnits) {
    bytes
      ..addByte(unit & 0xFF)
      ..addByte(unit >> 8);
  }
  bytes
    ..add(const [0, 0])
    ..add(Uint8List(512));
  return bytes.toBytes();
}

Uint8List buildDoc() => buildOle2('WordDocument');
Uint8List buildXls() => buildOle2('Workbook');
Uint8List buildPpt() => buildOle2('PowerPoint Document');

/// A password-protected Office Open XML file: an OLE2 file with this package.
Uint8List buildEncryptedOpenXml() => buildOle2('EncryptedPackage');

Uint8List buildRtf() => Uint8List.fromList(
  _text(r'{\rtf1\ansi\deff0 {\fonttbl{\f0 Arial;}} Hello \par }'),
);

Uint8List buildText(String text) => Uint8List.fromList(_text(text));

Uint8List buildCsv() =>
    buildText('name,amount\nAtlas Market,4280.00\nKira,12000\n');

Uint8List buildMarkdown() => buildText('# Title\n\nSome *markdown* text.\n');

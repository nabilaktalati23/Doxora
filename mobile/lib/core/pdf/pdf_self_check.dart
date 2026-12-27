import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/pdf_engine.dart';

/// What the writer put in the stream of one picture, for the check to compare
/// with what is in the file.
class WrittenImage {
  const WrittenImage({
    required this.width,
    required this.height,
    required this.length,
  });

  final int width;
  final int height;

  /// The size of the JPEG, which is the `/Length` of its stream.
  final int length;
}

/// The object numbers of a PDF made by the writer: 1 the catalog, 2 the page
/// tree, 3 the info, then a page, its content and its picture for each page.
int imageObjectOf(int pageIndex) => 6 + 3 * pageIndex;

/// Reads a PDF that was just written and checks its structure against what the
/// writer meant to write: the end of the file, the cross-reference table and
/// every offset in it, the page count, and each picture's stream (its length, the
/// JPEG's first bytes and the end of the stream), without loading the file.
///
/// Throws [PdfErrorCode.verificationFailed] with the first thing that is wrong.
Future<void> verifyWrittenPdf(File file, List<WrittenImage> images) async {
  final raf = await file.open();
  try {
    await _verify(raf, images);
  } on PdfException {
    rethrow;
  } on RangeError catch (e) {
    throw PdfException(PdfErrorCode.verificationFailed, 'file too short: $e');
  } on FormatException catch (e) {
    throw PdfException(PdfErrorCode.verificationFailed, e.message);
  } finally {
    await raf.close();
  }
}

Never _fail(String why) =>
    throw PdfException(PdfErrorCode.verificationFailed, why);

Future<Uint8List> _readAt(RandomAccessFile raf, int at, int count) async {
  await raf.setPosition(at);
  final bytes = await raf.read(count);
  if (bytes.length != count) _fail('short read at $at');
  return bytes;
}

Future<void> _verify(RandomAccessFile raf, List<WrittenImage> images) async {
  final size = await raf.length();
  final objects = 4 + 3 * images.length; // 0 is the free entry

  // The end: startxref, the offset of the table, %%EOF.
  final tailLength = size < 64 ? size : 64;
  final tail = latin1.decode(await _readAt(raf, size - tailLength, tailLength));
  final end = RegExp(r'startxref\n(\d+)\n%%EOF\n$').firstMatch(tail);
  if (end == null) _fail('no startxref at the end');
  final xrefAt = int.parse(end.group(1)!);
  if (xrefAt <= 0 || xrefAt >= size) _fail('startxref is outside the file');

  // The table.
  final head = 'xref\n0 $objects\n';
  final tableLength = head.length + 20 * objects;
  final table = await _readAt(raf, xrefAt, tableLength);
  if (latin1.decode(table, allowInvalid: true).substring(0, head.length) !=
      head) {
    _fail('the table does not start with "$head"');
  }
  final offsets = <int>[0];
  for (var n = 0; n < objects; n++) {
    final entry = latin1.decode(
      table.sublist(head.length + 20 * n, head.length + 20 * (n + 1)),
      allowInvalid: true,
    );
    if (n == 0) {
      if (entry != '0000000000 65535 f \n') _fail('bad free entry');
      continue;
    }
    if (!RegExp(r'^\d{10} 00000 n \n$').hasMatch(entry)) {
      _fail('bad entry for object $n');
    }
    final at = int.parse(entry.substring(0, 10));
    if (at <= offsets.last || at >= xrefAt) _fail('offset of object $n');
    offsets.add(at);
  }

  // The trailer.
  final trailerAt = xrefAt + tableLength;
  final trailer = latin1.decode(
    await _readAt(raf, trailerAt, size - trailerAt),
    allowInvalid: true,
  );
  if (!trailer.startsWith('trailer\n<< /Size $objects /Root 1 0 R')) {
    _fail('bad trailer');
  }

  // Every offset leads to its object.
  for (var n = 1; n < objects; n++) {
    final label = '$n 0 obj\n';
    final at = await _readAt(raf, offsets[n], label.length);
    if (latin1.decode(at, allowInvalid: true) != label) {
      _fail('object $n is not at its offset');
    }
  }

  // Every picture's stream.
  const after = '\nendstream\nendobj\n';
  for (var i = 0; i < images.length; i++) {
    final n = imageObjectOf(i);
    final image = images[i];
    final window = size - offsets[n] < 400 ? size - offsets[n] : 400;
    final text = latin1.decode(
      await _readAt(raf, offsets[n], window),
      allowInvalid: true,
    );
    final stream = text.indexOf('stream\n');
    if (stream < 0) _fail('object $n has no stream');
    final dictionary = text.substring(0, stream);
    for (final part in [
      '/Width ${image.width} ',
      '/Height ${image.height} ',
      '/Filter /DCTDecode',
      '/Length ${image.length} >>\n',
    ]) {
      if (!dictionary.contains(part)) _fail('object $n lacks "$part"');
    }
    final start = offsets[n] + stream + 7;
    final soi = await _readAt(raf, start, 2);
    if (soi[0] != 0xFF || soi[1] != 0xD8) _fail('picture $i does not start');
    final closing = latin1.decode(
      await _readAt(raf, start + image.length, after.length),
      allowInvalid: true,
    );
    if (closing != after) _fail('stream of object $n has the wrong length');
    if (n + 1 < objects) {
      if (offsets[n + 1] != start + image.length + after.length) {
        _fail('object ${n + 1} does not follow object $n');
      }
    } else if (xrefAt != start + image.length + after.length) {
      _fail('the table does not follow the last object');
    }
  }
}

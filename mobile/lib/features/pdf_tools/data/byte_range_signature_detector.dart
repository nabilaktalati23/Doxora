import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';

/// [PdfSignatureDetector] that reads the file in chunks looking for
/// `/ByteRange` (0.5 s for 24 MB and 3.3 s for 218 MB on the TECNO CM5).
class ByteRangeSignatureDetector implements PdfSignatureDetector {
  const ByteRangeSignatureDetector();

  static final Uint8List _pattern = Uint8List.fromList('/ByteRange'.codeUnits);

  @override
  Future<bool> isSigned(File file) async {
    var tail = Uint8List(0);
    await for (final chunk in file.openRead()) {
      final data = Uint8List(tail.length + chunk.length)
        ..setRange(0, tail.length, tail)
        ..setRange(tail.length, tail.length + chunk.length, chunk);
      if (_contains(data)) return true;
      final keep = _pattern.length - 1;
      tail = Uint8List.sublistView(
        data,
        data.length > keep ? data.length - keep : 0,
      );
    }
    return false;
  }

  static bool _contains(Uint8List data) {
    final last = data.length - _pattern.length;
    for (var i = 0; i <= last; i++) {
      if (data[i] != 0x2F) continue;
      var k = 1;
      while (k < _pattern.length && data[i + k] == _pattern[k]) {
        k++;
      }
      if (k == _pattern.length) return true;
    }
    return false;
  }
}

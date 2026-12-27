import 'dart:io';

/// Says whether a PDF carries a digital signature. A signature dictionary
/// always has a `/ByteRange` in plain bytes (it is never inside a compressed
/// object stream), so the file is read for it; no PDF library is needed.
abstract interface class PdfSignatureDetector {
  /// True if [file] has a signature; throws a [FileSystemException] if it
  /// cannot be read.
  Future<bool> isSigned(File file);
}

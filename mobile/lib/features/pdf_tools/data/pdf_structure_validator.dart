import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/tool_models.dart';

/// The check every result passes without any PDF library: the file is not empty,
/// starts with `%PDF-` and ends with `%%EOF` (trailing whitespace allowed). A
/// check that opens the file with the PDF reader and compares the page count
/// with [ToolOutputFile.pageCount] is added by the viewer task and wraps this.
class PdfStructureValidator implements ToolOutputValidator {
  const PdfStructureValidator();

  @override
  Future<void> validate(ToolOutputFile output) async {
    Never fail(String why) =>
        throw ToolException(ToolErrorCode.outputInvalid, why);

    final RandomAccessFile handle;
    try {
      handle = await output.file.open();
    } on FileSystemException {
      fail('the result is not there');
    }
    try {
      final length = await handle.length();
      if (length < 16) fail('the result is too short to be a PDF');
      final head = await handle.read(8);
      if (head.length < 5 ||
          String.fromCharCodes(head.sublist(0, 5)) != '%PDF-') {
        fail('the result does not start with %PDF-');
      }
      final tailLength = length < 1024 ? length : 1024;
      await handle.setPosition(length - tailLength);
      final Uint8List tail = await handle.read(tailLength);
      var end = tail.length;
      while (end > 0 &&
          (tail[end - 1] == 0x0A ||
              tail[end - 1] == 0x0D ||
              tail[end - 1] == 0x20 ||
              tail[end - 1] == 0x00)) {
        end--;
      }
      if (end < 5 ||
          String.fromCharCodes(tail.sublist(end - 5, end)) != '%%EOF') {
        fail('the result does not end with %%EOF');
      }
    } finally {
      await handle.close();
    }
  }
}

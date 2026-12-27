import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/documents/data/import_format.dart';

/// Looks inside a stored copy to see that it is really what its extension
/// says, without opening it as a document: a ZIP is asked for its list of
/// parts, an OLE2 file for the name of its main stream. Nothing is unpacked,
/// run or parsed beyond that, so a damaged or hostile file can only be refused.
///
/// Returns null when the file is as expected, or a short reason for the log.
/// Formats whose first bytes already say everything (PDF, pictures, RTF, text)
/// have nothing more to check here.
Future<String?> validateStoredFile(ImportFormat format, File file) async {
  try {
    return switch (format.container) {
      ImportContainer.zip => await _validateZip(format, file),
      ImportContainer.ole2 => await _validateOle2(format, file),
      _ => null,
    };
  } on FileSystemException catch (error) {
    return 'the copy could not be read: ${error.message}';
  }
}

/// The largest central directory that will be read.
const int _maxDirectoryBytes = 16 * 1024 * 1024;

Future<String?> _validateZip(ImportFormat format, File file) async {
  final handle = await file.open();
  try {
    final length = await handle.length();
    if (length < 22) return 'too short to be a ZIP archive';

    // A password-protected Office Open XML file is an OLE2 file with an
    // encrypted package, not a ZIP: it is a real document, kept as it is.
    if (format.mayBeEncrypted) {
      await handle.setPosition(0);
      final head = await handle.read(8);
      if (head.length == 8 &&
          head[0] == 0xD0 &&
          head[1] == 0xCF &&
          head[2] == 0x11 &&
          head[3] == 0xE0) {
        return await _hasUtf16Name(handle, 'EncryptedPackage')
            ? null
            : 'an OLE2 file without an encrypted package';
      }
    }

    // The end-of-central-directory record is in the last 22 + 65,535 bytes.
    final tailLength = length < 65557 ? length : 65557;
    await handle.setPosition(length - tailLength);
    final tail = await handle.read(tailLength);
    var eocd = -1;
    for (var i = tail.length - 22; i >= 0; i--) {
      if (tail[i] == 0x50 &&
          tail[i + 1] == 0x4B &&
          tail[i + 2] == 0x05 &&
          tail[i + 3] == 0x06) {
        eocd = i;
        break;
      }
    }
    if (eocd < 0) return 'no ZIP end record (a damaged or cut-off file)';
    final view = ByteData.sublistView(tail, eocd);
    final entries = view.getUint16(10, Endian.little);
    final directorySize = view.getUint32(12, Endian.little);
    final directoryOffset = view.getUint32(16, Endian.little);
    if (entries == 0xFFFF ||
        directorySize == 0xFFFFFFFF ||
        directoryOffset == 0xFFFFFFFF) {
      return 'ZIP64 archives are not supported';
    }
    if (entries == 0) return 'an empty ZIP archive';
    if (directorySize > _maxDirectoryBytes ||
        directoryOffset + directorySize > length) {
      return 'the ZIP directory is outside the file';
    }

    await handle.setPosition(directoryOffset);
    final directory = await handle.read(directorySize);
    if (directory.length != directorySize) {
      return 'the ZIP directory is cut off';
    }
    final parts = _directoryEntries(directory, entries);
    if (parts == null) return 'the ZIP directory is damaged';

    for (final required in format.zipParts) {
      if (!parts.containsKey(required)) return 'the archive has no $required';
    }
    final odf = format.odfMimeType;
    if (odf != null) {
      final entry = parts['mimetype'];
      if (entry == null) return 'the archive has no mimetype entry';
      final stated = await _readStoredEntry(handle, entry, length);
      if (stated == null) return 'the mimetype entry cannot be read';
      if (stated.trim() != odf) {
        return 'the mimetype entry says "${stated.trim()}", not "$odf"';
      }
    }
    return null;
  } finally {
    await handle.close();
  }
}

class _ZipEntry {
  const _ZipEntry(this.localOffset, this.method, this.size);

  final int localOffset;
  final int method;
  final int size;
}

/// The parts named in a central directory, or null if it does not hold up.
Map<String, _ZipEntry>? _directoryEntries(Uint8List directory, int count) {
  final view = ByteData.sublistView(directory);
  final parts = <String, _ZipEntry>{};
  var position = 0;
  for (var i = 0; i < count; i++) {
    if (position + 46 > directory.length) return null;
    if (view.getUint32(position, Endian.little) != 0x02014B50) return null;
    final method = view.getUint16(position + 10, Endian.little);
    final size = view.getUint32(position + 24, Endian.little);
    final nameLength = view.getUint16(position + 28, Endian.little);
    final extraLength = view.getUint16(position + 30, Endian.little);
    final commentLength = view.getUint16(position + 32, Endian.little);
    final localOffset = view.getUint32(position + 42, Endian.little);
    final nameEnd = position + 46 + nameLength;
    if (nameEnd > directory.length) return null;
    final name = utf8.decode(
      directory.sublist(position + 46, nameEnd),
      allowMalformed: true,
    );
    parts[name] = _ZipEntry(localOffset, method, size);
    position = nameEnd + extraLength + commentLength;
  }
  return parts;
}

/// The text of an uncompressed entry (an ODF `mimetype`), or null.
Future<String?> _readStoredEntry(
  RandomAccessFile handle,
  _ZipEntry entry,
  int fileLength,
) async {
  if (entry.method != 0 || entry.size > 256) return null;
  if (entry.localOffset + 30 > fileLength) return null;
  await handle.setPosition(entry.localOffset);
  final header = await handle.read(30);
  if (header.length < 30) return null;
  final view = ByteData.sublistView(header);
  if (view.getUint32(0, Endian.little) != 0x04034B50) return null;
  final nameLength = view.getUint16(26, Endian.little);
  final extraLength = view.getUint16(28, Endian.little);
  final dataStart = entry.localOffset + 30 + nameLength + extraLength;
  if (dataStart + entry.size > fileLength) return null;
  await handle.setPosition(dataStart);
  final data = await handle.read(entry.size);
  return utf8.decode(data, allowMalformed: true);
}

Future<String?> _validateOle2(ImportFormat format, File file) async {
  final handle = await file.open();
  try {
    for (final stream in format.oleStreams) {
      if (await _hasUtf16Name(handle, stream)) return null;
    }
    return 'no ${format.oleStreams.join(' or ')} stream in the file';
  } finally {
    await handle.close();
  }
}

/// Whether the directory of an OLE2 file names [name]: its UTF-16 text, then a
/// terminating NUL, found anywhere in the file. A check on the name of the main
/// stream is enough to tell a Word file from an Excel one; it is not a parse.
Future<bool> _hasUtf16Name(RandomAccessFile handle, String name) async {
  final pattern = Uint8List.fromList([
    for (final unit in name.codeUnits) ...[unit & 0xFF, unit >> 8],
    0,
    0,
  ]);
  await handle.setPosition(0);
  const chunk = 256 * 1024;
  var carry = Uint8List(0);
  while (true) {
    final read = await handle.read(chunk);
    if (read.isEmpty) return false;
    final window = Uint8List(carry.length + read.length)
      ..setRange(0, carry.length, carry)
      ..setRange(carry.length, carry.length + read.length, read);
    if (_indexOf(window, pattern) >= 0) return true;
    final keep = pattern.length - 1;
    carry = window.length > keep
        ? Uint8List.sublistView(window, window.length - keep)
        : window;
  }
}

int _indexOf(Uint8List bytes, Uint8List pattern) {
  final first = pattern[0];
  final last = bytes.length - pattern.length;
  var start = bytes.indexOf(first);
  while (start >= 0 && start <= last) {
    var match = true;
    for (var i = 1; i < pattern.length; i++) {
      if (bytes[start + i] != pattern[i]) {
        match = false;
        break;
      }
    }
    if (match) return start;
    start = bytes.indexOf(first, start + 1);
  }
  return -1;
}

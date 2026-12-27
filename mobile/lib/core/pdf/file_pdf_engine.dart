import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_self_check.dart';

/// The [PdfEngine] with a small own writer (decision D-38): PDF 1.4, one picture
/// per page, each JPEG copied into its stream byte for byte (`DCTDecode`).
///
/// Memory is one chunk of a file at a time, however many pages there are. The
/// file is written to `<output>.tmp`, checked by [verifyWrittenPdf], and renamed
/// over the output only then.
class FilePdfEngine implements PdfEngine {
  const FilePdfEngine();

  /// How much of a picture is copied before the job looks at its cancel token.
  static const int _chunk = 128 * 1024;

  /// Enough of the start of a file for the header of any camera JPEG.
  static const int _headBytes = 256 * 1024;

  @override
  Future<PdfResult> imagesToPdf(
    PdfJob job, {
    void Function(PdfProgress progress)? onProgress,
    CancelToken? cancel,
  }) async {
    _validate(job);
    final pages = job.pages;

    // Look at every picture first: a file that cannot be carried is found
    // before a byte is written.
    final images = <_Picture>[];
    for (var i = 0; i < pages.length; i++) {
      _throwIfCancelled(cancel);
      images.add(await _inspect(i, pages[i]));
    }

    final output = File(job.outputPath);
    final temporary = File('${job.outputPath}.tmp');
    RandomAccessFile? handle;
    try {
      await output.parent.create(recursive: true);
      handle = await temporary.open(mode: FileMode.write);
      final out = _Out(handle);
      onProgress?.call(PdfProgress(done: 0, total: pages.length));

      out.text('%PDF-1.4\n');
      out.add(Uint8List.fromList(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]));

      final offsets = <int>[0]; // slot 0 is the free entry
      void object(int number, String body) {
        assert(number == offsets.length);
        offsets.add(out.position);
        out.text('$number 0 obj\n$body\nendobj\n');
      }

      final title = job.title?.trim() ?? '';
      object(
        1,
        '<< /Type /Catalog /Pages 2 0 R'
        '${title.isEmpty ? '' : ' /ViewerPreferences << /DisplayDocTitle true >>'}'
        ' >>',
      );
      final kids = [for (var i = 0; i < pages.length; i++) '${4 + 3 * i} 0 R'];
      object(
        2,
        '<< /Type /Pages /Count ${pages.length} /Kids [${kids.join(' ')}] >>',
      );
      // No author and no date: only what the person typed and who made the file.
      object(
        3,
        '<<${title.isEmpty ? '' : ' /Title ${_textString(title)}'}'
        ' /Producer (Doxora) >>',
      );

      for (var i = 0; i < images.length; i++) {
        _throwIfCancelled(cancel);
        final image = images[i];
        final n = 4 + 3 * i;
        final place = PdfPlacement.of(
          job.layout,
          image.width,
          image.height,
          image.rotation,
        );
        object(
          n,
          '<< /Type /Page /Parent 2 0 R'
          ' /MediaBox [0 0 ${PdfPlacement.number(place.mediaWidth)}'
          ' ${PdfPlacement.number(place.mediaHeight)}]'
          '${place.rotate == 0 ? '' : ' /Rotate ${place.rotate}'}'
          ' /Resources << /XObject << /Im0 ${n + 2} 0 R >>'
          ' /ProcSet [/PDF /ImageB /ImageC] >>'
          ' /Contents ${n + 1} 0 R >>',
        );
        object(
          n + 1,
          '<< /Length ${place.content.length} >>\n'
          'stream\n${place.content}\nendstream',
        );
        offsets.add(out.position);
        out.text(
          '${n + 2} 0 obj\n'
          '<< /Type /XObject /Subtype /Image /Width ${image.width}'
          ' /Height ${image.height}'
          ' /ColorSpace ${image.components == 1 ? '/DeviceGray' : '/DeviceRGB'}'
          ' /BitsPerComponent 8 /Filter /DCTDecode /Length ${image.length} >>\n'
          'stream\n',
        );
        await _copy(image, out, cancel);
        out.text('\nendstream\nendobj\n');
        onProgress?.call(PdfProgress(done: i + 1, total: pages.length));
      }

      final xref = out.position;
      final table = StringBuffer('xref\n0 ${offsets.length}\n')
        ..write('0000000000 65535 f \n');
      for (var n = 1; n < offsets.length; n++) {
        table.write('${offsets[n].toString().padLeft(10, '0')} 00000 n \n');
      }
      out.text(
        '$table'
        'trailer\n<< /Size ${offsets.length} /Root 1 0 R /Info 3 0 R >>\n'
        'startxref\n$xref\n%%EOF\n',
      );
      await out.flush();
      await handle.flush();
      final size = out.position;
      await handle.close();
      handle = null;

      await verifyWrittenPdf(temporary, [
        for (final p in images)
          WrittenImage(width: p.width, height: p.height, length: p.length),
      ]);
      _throwIfCancelled(cancel);
      await temporary.rename(output.path);
      return PdfResult(path: output.path, pageCount: pages.length, bytes: size);
    } on FileSystemException catch (e) {
      await _discard(handle, temporary);
      throw PdfException(
        _storageFull(e) ? PdfErrorCode.noSpace : PdfErrorCode.outputFailed,
        '${e.message} (${e.path ?? job.outputPath})',
      );
    } catch (_) {
      await _discard(handle, temporary);
      rethrow;
    }
  }

  /// Whether a failure to write is because the storage is full: ENOSPC and
  /// EDQUOT on Android, the disk-full errors on Windows.
  static bool _storageFull(FileSystemException e) =>
      const {28, 122, 39, 112}.contains(e.osError?.errorCode);

  // The job.

  static void _validate(PdfJob job) {
    if (job.pages.isEmpty) {
      throw const PdfException(PdfErrorCode.noPages, 'no pages');
    }
    for (final page in job.pages) {
      if (page.rotation % 90 != 0 || page.rotation < 0 || page.rotation > 270) {
        throw ArgumentError.value(
          page.rotation,
          'rotation',
          'not 0/90/180/270',
        );
      }
    }
    final layout = job.layout;
    if (layout.paper != PdfPaper.fit &&
        (!(layout.marginMm >= 0) || layout.marginMm > 50)) {
      throw PdfException(
        PdfErrorCode.invalidLayout,
        'a margin of ${layout.marginMm} mm is not possible',
      );
    }
    final target = _normal(job.outputPath);
    for (var i = 0; i < job.pages.length; i++) {
      if (_normal(job.pages[i].path) == target ||
          _normal(job.pages[i].path) == '$target.tmp') {
        throw PdfException(
          PdfErrorCode.outputIsInput,
          'the output is also a picture',
          pageIndex: i,
        );
      }
    }
  }

  static String _normal(String path) {
    final p = File(path).absolute.path.replaceAll('\\', '/');
    return Platform.isWindows ? p.toLowerCase() : p;
  }

  static void _throwIfCancelled(CancelToken? cancel) {
    if (cancel?.isCancelled ?? false) throw const PdfCancelled();
  }

  /// Closes and removes what a stopped job leaves; never touches the output.
  static Future<void> _discard(RandomAccessFile? handle, File temporary) async {
    try {
      await handle?.close();
    } catch (_) {}
    try {
      if (await temporary.exists()) await temporary.delete();
    } catch (_) {}
  }

  // One picture.

  static Future<_Picture> _inspect(int index, PdfPageInput page) async {
    final RandomAccessFile file;
    try {
      file = await File(page.path).open();
    } on FileSystemException catch (e) {
      throw PdfException(
        PdfErrorCode.unreadableImage,
        '${e.message} (${page.path})',
        pageIndex: index,
      );
    }
    try {
      final length = await file.length();
      final head = await file.read(math.min(length, _headBytes));
      final JpegInfo info;
      try {
        info = JpegInfo.parse(head);
      } on ImageProcessingException catch (e) {
        throw PdfException(
          PdfErrorCode.unsupportedImage,
          e.message,
          pageIndex: index,
        );
      }
      if (!info.isPdfEmbeddable) {
        throw PdfException(
          PdfErrorCode.unsupportedImage,
          'a JPEG a PDF cannot carry as it is (frame 0x'
          '${info.frameMarker.toRadixString(16)}, ${info.precision} bits, '
          '${info.components} components)',
          pageIndex: index,
        );
      }
      final tail = math.min(length, 4096);
      await file.setPosition(length - tail);
      if (!JpegInfo.endsWithEndMarker(await file.read(tail))) {
        throw PdfException(
          PdfErrorCode.unsupportedImage,
          'the JPEG is cut short or has data after its end',
          pageIndex: index,
        );
      }
      return _Picture(
        path: page.path,
        length: length,
        width: info.width,
        height: info.height,
        components: info.components,
        rotation: page.rotation,
        index: index,
      );
    } on FileSystemException catch (e) {
      throw PdfException(
        PdfErrorCode.unreadableImage,
        '${e.message} (${page.path})',
        pageIndex: index,
      );
    } finally {
      await file.close();
    }
  }

  /// Copies the file into the stream, a chunk at a time, looking at [cancel]
  /// between chunks.
  static Future<void> _copy(
    _Picture image,
    _Out out,
    CancelToken? cancel,
  ) async {
    final RandomAccessFile source;
    try {
      source = await File(image.path).open();
    } on FileSystemException catch (e) {
      throw PdfException(
        PdfErrorCode.unreadableImage,
        '${e.message} (${image.path})',
        pageIndex: image.index,
      );
    }
    try {
      await out.flush();
      var copied = 0;
      while (true) {
        _throwIfCancelled(cancel);
        final Uint8List chunk;
        try {
          chunk = await source.read(_chunk);
        } on FileSystemException catch (e) {
          throw PdfException(
            PdfErrorCode.unreadableImage,
            '${e.message} (${image.path})',
            pageIndex: image.index,
          );
        }
        if (chunk.isEmpty) break;
        await out.writeThrough(chunk);
        copied += chunk.length;
      }
      if (copied != image.length) {
        throw PdfException(
          PdfErrorCode.unreadableImage,
          'the file changed while it was read',
          pageIndex: image.index,
        );
      }
    } finally {
      await source.close();
    }
  }

  /// A PDF text string: UTF-16 with a byte order mark, as hexadecimal, so that
  /// every script is kept and nothing in the text needs escaping.
  static String _textString(String text) {
    final hex = StringBuffer('<FEFF');
    for (final unit in text.codeUnits) {
      hex.write(unit.toRadixString(16).toUpperCase().padLeft(4, '0'));
    }
    hex.write('>');
    return hex.toString();
  }
}

class _Picture {
  const _Picture({
    required this.path,
    required this.length,
    required this.width,
    required this.height,
    required this.components,
    required this.rotation,
    required this.index,
  });

  final String path;
  final int length;
  final int width;
  final int height;
  final int components;
  final int rotation;
  final int index;
}

/// The file being written: small pieces are gathered and written together, a
/// picture's chunks go straight through, and the position is always known.
class _Out {
  _Out(this._file);

  final RandomAccessFile _file;
  final BytesBuilder _pending = BytesBuilder(copy: false);

  /// Bytes written so far, pending ones included.
  int position = 0;

  void text(String s) => add(ascii.encode(s));

  void add(Uint8List bytes) {
    _pending.add(bytes);
    position += bytes.length;
  }

  Future<void> flush() async {
    if (_pending.isEmpty) return;
    await _file.writeFrom(_pending.takeBytes());
  }

  Future<void> writeThrough(Uint8List bytes) async {
    await _file.writeFrom(bytes);
    position += bytes.length;
  }
}

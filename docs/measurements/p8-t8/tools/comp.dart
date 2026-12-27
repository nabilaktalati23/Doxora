// Scenarios of the P8-T8 spike (compressing the images inside a PDF). Part of main.dart.
// Nothing here is in the Doxora project: this app is outside the repository.
part of 'main.dart';

// Levels: the largest effective resolution (dpi) an image keeps, and the JPEG quality it is written with.
class Level {
  const Level(this.name, this.maxDpi, this.quality);
  final String name;
  final double maxDpi;
  final int quality;
}

const levels = {
  'L': Level('Light', 220, 85),
  'B': Level('Balanced', 150, 70),
  'S': Level('Strong', 110, 50),
};

final _pdfium = pdfium_bindings.getPdfium(modulePath: Pdfrx.pdfiumModulePath);

class CompStats {
  int images = 0, replaced = 0, skippedSmall = 0, skippedNotBigger = 0, failed = 0;
  int rawBefore = 0, rawAfter = 0;
  int maxPixels = 0;
  double maxBitmapMb = 0;
}

// The handle of the native document inside pdfrx (a private class: read through dynamic).
pdfium_bindings.FPDF_DOCUMENT nativeDoc(PdfDocument doc) => (doc as dynamic).document as pdfium_bindings.FPDF_DOCUMENT;

Uint8List? _jpegData;

int _getBlock(Pointer<Void> param, int position, Pointer<UnsignedChar> buf, int size) {
  final data = _jpegData!;
  buf.cast<Uint8>().asTypedList(size).setRange(0, size, data, position);
  return 1;
}

/// Re-encodes the image objects of every page of [doc] in place (in memory). Returns what was done.
CompStats compressImages(PdfDocument doc, Level level, {bool log_ = false}) {
  final stats = CompStats();
  final handle = nativeDoc(doc);
  final meta = calloc<pdfium_bindings.FPDF_IMAGEOBJ_METADATA>();
  final pagesPtr = calloc<pdfium_bindings.FPDF_PAGE>(1);
  final fa = calloc<pdfium_bindings.FPDF_FILEACCESS>();
  final callable = NativeCallable<Int Function(Pointer<Void>, UnsignedLong, Pointer<UnsignedChar>, UnsignedLong)>.isolateLocal(
    _getBlock,
    exceptionalReturn: 0,
  );
  fa.ref.m_GetBlock = callable.nativeFunction;
  fa.ref.m_Param = nullptr;
  try {
    final count = doc.pages.length;
    for (var pi = 0; pi < count; pi++) {
      final page = _pdfium.FPDF_LoadPage(handle, pi);
      if (page == nullptr) {
        stats.failed++;
        continue;
      }
      var changed = false;
      final n = _pdfium.FPDFPage_CountObjects(page);
      for (var oi = 0; oi < n; oi++) {
        final obj = _pdfium.FPDFPage_GetObject(page, oi);
        if (_pdfium.FPDFPageObj_GetType(obj) != 3) continue; // FPDF_PAGEOBJ_IMAGE
        stats.images++;
        if (_pdfium.FPDFImageObj_GetImageMetadata(obj, page, meta) == 0) {
          stats.failed++;
          continue;
        }
        final w = meta.ref.width, h = meta.ref.height;
        final dpi = meta.ref.horizontal_dpi;
        if (w * h > stats.maxPixels) stats.maxPixels = w * h;
        final raw = _pdfium.FPDFImageObj_GetImageDataRaw(obj, nullptr, 0);
        stats.rawBefore += raw;
        // Small images are not worth it.
        if (raw < 20 * 1024 || w < 100 || h < 100) {
          stats.skippedSmall++;
          stats.rawAfter += raw;
          continue;
        }
        final bmp = _pdfium.FPDFImageObj_GetBitmap(obj);
        if (bmp == nullptr) {
          stats.failed++;
          stats.rawAfter += raw;
          continue;
        }
        try {
          final bw = _pdfium.FPDFBitmap_GetWidth(bmp), bh = _pdfium.FPDFBitmap_GetHeight(bmp);
          final stride = _pdfium.FPDFBitmap_GetStride(bmp);
          final fmt = _pdfium.FPDFBitmap_GetFormat(bmp);
          final buf = _pdfium.FPDFBitmap_GetBuffer(bmp).cast<Uint8>();
          final mb = stride * bh / 1048576;
          if (mb > stats.maxBitmapMb) stats.maxBitmapMb = mb;
          final channels = fmt == 1 ? 1 : (fmt == 2 ? 3 : 4);
          final bytes = Uint8List.fromList(buf.asTypedList(stride * bh));
          img.Image im;
          if (channels == 1) {
            im = img.Image.fromBytes(width: bw, height: bh, bytes: bytes.buffer, rowStride: stride, numChannels: 1);
          } else {
            im = img.Image.fromBytes(
              width: bw,
              height: bh,
              bytes: bytes.buffer,
              rowStride: stride,
              numChannels: channels,
              order: channels == 3 ? img.ChannelOrder.bgr : img.ChannelOrder.bgra,
            );
          }
          if (channels == 4) im = im.convert(numChannels: 3); // the page is opaque; the mask is a separate object of the image
          var target = im;
          if (dpi > level.maxDpi * 1.1) {
            final scale = level.maxDpi / dpi;
            target = img.copyResize(im, width: (bw * scale).round(), interpolation: img.Interpolation.average);
          }
          final jpg = img.encodeJpg(target, quality: level.quality);
          if (jpg.length >= raw * 0.9) {
            stats.skippedNotBigger++;
            stats.rawAfter += raw;
            continue;
          }
          _jpegData = jpg;
          fa.ref.m_FileLen = jpg.length;
          pagesPtr[0] = page;
          final ok = _pdfium.FPDFImageObj_LoadJpegFileInline(pagesPtr, 1, obj, fa);
          if (ok == 0) {
            stats.failed++;
            stats.rawAfter += raw;
          } else {
            stats.replaced++;
            stats.rawAfter += jpg.length;
            changed = true;
          }
        } finally {
          _pdfium.FPDFBitmap_Destroy(bmp);
        }
      }
      if (changed) _pdfium.FPDFPage_GenerateContent(page);
      _pdfium.FPDF_ClosePage(page);
    }
  } finally {
    callable.close();
    calloc.free(meta);
    calloc.free(pagesPtr);
    calloc.free(fa);
  }
  return stats;
}

Future<int> saveDoc(PdfDocument doc, String outPath) async {
  final f = await File(outPath).open(mode: FileMode.write);
  try {
    return await doc.saveTo((chunk, pos) async {
      await f.writeFrom(chunk);
      return chunk.length;
    });
  } finally {
    await f.close();
  }
}

// ---------------------------------------------------------------------------------------------------------------

const _files = {
  'st': 'c_scan_text.pdf', // a scan of Turkish and Arabic text pages (made by c_prep), 220 dpi, JPEG q90
  'bs': 'b_scan12.pdf', // 12 noisy synthetic scans from Doxora's exporter, 200 dpi
  'rb': 'c_rich_big.pdf', // links, bookmarks, labels, form, Info, XMP, with a big JPEG on every page
  'tx': 'e_text_tr_ar.pdf', // vector text in Turkish and Arabic, no images
  'd2': 'd_pages200.pdf', // 200 pages, uncompressed 600x607 RGB images, 218 MB
};

Future<void> runComp(String outPath) async {
  if (scenario == 'c_prep') return prepScan(outPath);
  // c_<file>_<level>_<mode>: mode inplace (save the edited document) or new (import its pages into a new document)
  final p = scenario.split('_');
  final file = _files[p[1]]!;
  final level = levels[p[2]]!;
  final mode = p[3];
  final measure = p.length > 4 ? p[4] : '';
  await compressCase(file, level, mode, outPath, measure: measure);
}

Future<void> compressCase(String name, Level level, String mode, String outPath, {String measure = ''}) async {
  final src = File('$dirPath/$name');
  final doc = await openDoc(name);
  log('open', {'file': name, 'src_bytes': src.lengthSync(), 'pages': doc.pages.length});
  final sw = Stopwatch()..start();
  final stats = compressImages(doc, level);
  log('images re-encoded', {
    'level': level.name,
    'ms': sw.elapsedMilliseconds,
    'images': stats.images,
    'replaced': stats.replaced,
    'skippedSmall': stats.skippedSmall,
    'skippedNotBigger': stats.skippedNotBigger,
    'failed': stats.failed,
    'rawImageBytesBefore': stats.rawBefore,
    'rawImageBytesAfter': stats.rawAfter,
    'maxImagePixels': stats.maxPixels,
    'maxBitmapMb': stats.maxBitmapMb.toStringAsFixed(1),
  });
  sw.reset();
  int written;
  if (mode == 'inplace') {
    written = await saveDoc(doc, outPath);
  } else {
    final out = await PdfDocument.createNew(sourceName: 'c.pdf');
    out.pages = [...doc.pages];
    written = await saveDoc(out, outPath);
    out.dispose();
  }
  final outBytes = File(outPath).lengthSync();
  log('saved', {'mode': mode, 'ms': sw.elapsedMilliseconds, 'out_bytes': outBytes, 'ratio': (outBytes / src.lengthSync()).toStringAsFixed(3)});
  doc.dispose();
  // Check: reopen the result, count pages, extract the text of every page and compare with the source.
  final orig = await openDoc(name);
  final out = await PdfDocument.openFile(outPath);
  var sameText = 0, total = 0, textChars = 0;
  for (var i = 0; i < orig.pages.length && i < out.pages.length; i++) {
    final a = (await orig.pages[i].loadText())?.fullText ?? '';
    final b = (await out.pages[i].loadText())?.fullText ?? '';
    total++;
    textChars += a.length;
    if (a == b) sameText++;
  }
  log('check', {
    'pages_src': orig.pages.length,
    'pages_out': out.pages.length,
    'pagesWithSameText': '$sameText/$total',
    'textCharsSrc': textChars,
  });
  if (measure == 'q') await quality(orig, out, level.name);
  orig.dispose();
  out.dispose();
}

// Renders pages of the source and of the result at 150 dpi and compares them (PSNR on the grey level);
// writes a PNG of the same text area of both so that the legibility can be looked at.
Future<void> quality(PdfDocument a, PdfDocument b, String levelName) async {
  final pagesToCheck = [1, 3, 5].where((i) => i < a.pages.length).toList();
  for (final i in pagesToCheck) {
    final pa = a.pages[i], pb = b.pages[i];
    final w = (pa.width / 72 * 150).round(), h = (pa.height / 72 * 150).round();
    final ia = await pa.render(fullWidth: w.toDouble(), fullHeight: h.toDouble());
    final ib = await pb.render(fullWidth: w.toDouble(), fullHeight: h.toDouble());
    if (ia == null || ib == null) continue;
    final ba = ia.pixels, bb = ib.pixels;
    var sum = 0.0, edgeA = 0.0, edgeB = 0.0;
    final n = w * h;
    for (var k = 0; k < n; k++) {
      final la = (ba[k * 4] * 29 + ba[k * 4 + 1] * 150 + ba[k * 4 + 2] * 77) >> 8;
      final lb = (bb[k * 4] * 29 + bb[k * 4 + 1] * 150 + bb[k * 4 + 2] * 77) >> 8;
      final d = (la - lb).toDouble();
      sum += d * d;
      if (k % w < w - 1) {
        final la2 = (ba[(k + 1) * 4] * 29 + ba[(k + 1) * 4 + 1] * 150 + ba[(k + 1) * 4 + 2] * 77) >> 8;
        final lb2 = (bb[(k + 1) * 4] * 29 + bb[(k + 1) * 4 + 1] * 150 + bb[(k + 1) * 4 + 2] * 77) >> 8;
        edgeA += (la - la2).abs();
        edgeB += (lb - lb2).abs();
      }
    }
    final mse = sum / n;
    final psnr = mse == 0 ? 99.0 : 10 * (log10(255 * 255 / mse));
    log('quality page ${i + 1}', {'level': levelName, 'psnr_db': psnr.toStringAsFixed(1), 'edgeEnergyRatio': (edgeB / (edgeA == 0 ? 1 : edgeA)).toStringAsFixed(3), 'size': '${w}x$h'});
    {
      // A crop of the upper text lines of both, side by side, as a PNG.
      final cw = 640.clamp(0, w), ch = 300.clamp(0, h);
      final x0 = (w * 0.06).round(), y0 = (h * 0.05).round();
      final crop = img.Image(width: cw * 2 + 10, height: ch, numChannels: 3);
      img.fill(crop, color: img.ColorRgb8(255, 0, 0));
      for (var y = 0; y < ch; y++) {
        for (var x = 0; x < cw; x++) {
          final o = ((y0 + y) * w + (x0 + x)) * 4;
          crop.setPixelRgb(x, y, ba[o + 2], ba[o + 1], ba[o]);
          crop.setPixelRgb(x + cw + 10, y, bb[o + 2], bb[o + 1], bb[o]);
        }
      }
      File('$dirPath/crop_${scenario}_p${i + 1}.png').writeAsBytesSync(img.encodePng(crop));
    }
  }
}

double log10(double x) => math.log(x) / math.ln10;

// A scan of text pages: renders pages of e_text_tr_ar.pdf at 220 dpi, writes JPEG q90 and a minimal PDF with one image per page.
Future<void> prepScan(String outPath) async {
  final src = await openDoc('e_text_tr_ar.pdf');
  final jpgs = <Uint8List>[];
  final sizes = <(int, int, double, double)>[];
  for (var i = 0; i < src.pages.length; i++) {
    final p = src.pages[i];
    final w = (p.width / 72 * 220).round(), h = (p.height / 72 * 220).round();
    final im = await p.render(fullWidth: w.toDouble(), fullHeight: h.toDouble());
    if (im == null) continue;
    final rgb = img.Image.fromBytes(width: w, height: h, bytes: im.pixels.buffer, numChannels: 4, order: img.ChannelOrder.bgra).convert(numChannels: 3);
    jpgs.add(img.encodeJpg(rgb, quality: 90));
    sizes.add((w, h, p.width, p.height));
    log('page rendered', {'page': i + 1, 'jpeg_bytes': jpgs.last.length});
  }
  src.dispose();
  final o = BytesBuilder();
  final offs = <int>[];
  void obj(int n, List<int> body) {
    offs.add(o.length);
    o.add(utf8.encode('$n 0 obj\n'));
    o.add(body);
    o.add(utf8.encode('\nendobj\n'));
  }

  o.add(utf8.encode('%PDF-1.7\n'));
  final n = jpgs.length;
  // 1 catalog, 2 pages, then per page: page, contents, image
  obj(1, utf8.encode('<< /Type /Catalog /Pages 2 0 R >>'));
  obj(2, utf8.encode('<< /Type /Pages /Kids [${[for (var i = 0; i < n; i++) '${3 + i * 3} 0 R'].join(' ')}] /Count $n >>'));
  for (var i = 0; i < n; i++) {
    final pg = 3 + i * 3, ct = pg + 1, im = pg + 2;
    final (w, h, pw, ph) = sizes[i];
    obj(pg, utf8.encode('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $pw $ph] /Contents $ct 0 R /Resources << /XObject << /Im $im 0 R >> >> >>'));
    final c = utf8.encode('q $pw 0 0 $ph 0 0 cm /Im Do Q');
    obj(ct, [...utf8.encode('<< /Length ${c.length} >>\nstream\n'), ...c, ...utf8.encode('\nendstream')]);
    obj(im, [...utf8.encode('<< /Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${jpgs[i].length} >>\nstream\n'), ...jpgs[i], ...utf8.encode('\nendstream')]);
  }
  final x = o.length;
  final total = 3 + n * 3;
  final xr = StringBuffer('xref\n0 $total\n0000000000 65535 f \n');
  for (final off in offs) {
    xr.write('${off.toString().padLeft(10, '0')} 00000 n \n');
  }
  o.add(utf8.encode('${xr}trailer\n<< /Size $total /Root 1 0 R >>\nstartxref\n$x\n%%EOF\n'));
  File('$dirPath/c_scan_text.pdf').writeAsBytesSync(o.toBytes());
  log('c_scan_text.pdf written', {'bytes': o.length, 'pages': n});
}

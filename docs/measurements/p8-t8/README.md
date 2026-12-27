# P8-T8 (compress PDF): spike on the TECNO CM5

Taken on 2026-12-13 on the reference phone (TECNO CM5, Android 16) with an **isolated release app outside the project** (`com.doxora.spike.merge_spike`, `pdfrx` 3.2.0 / `pdfrx_engine` 0.10.0 / `pdfium_dart` 0.4.4, the same engine as Doxora; the spike app also uses the `image` package 4.13.1, which Doxora already has). **Nothing in the Doxora project, its Roadmap or its dependencies was changed.** One scenario per process (`VmHWM` is the peak of that scenario). The phone was idle (screen off) for the later runs. Source files are in `tools/comp.dart` (the spike) and `tools/genc.py` (the test file); every line of the runs is in `raw/results_all_runs.jsonl`.

## The question

Can the images inside a PDF be compressed with the engine Doxora has, **without turning the whole file into pictures**, keeping text, vector content, links, bookmarks and the other data, and producing a new file while the original stays as it is?

## What was tried

The page objects of the open document are read through PDFium's own API (the `pdfium_dart` bindings that `pdfrx` already uses): for every page, every **image object** is read (`FPDFImageObj_GetBitmap`, which PDFium decodes), turned down in resolution if it has more than the level allows (`FPDFImageObj_GetImageMetadata` gives its effective dpi on the page), written as a JPEG of the level's quality (`image` package, pure Dart) and **put back in the same object** (`FPDFImageObj_LoadJpegFileInline`; the image keeps its place and size on the page), then the page content is regenerated (`FPDFPage_GenerateContent`) and the document is saved with `saveTo` as Rotate does. An image whose new data is not smaller than 90% of the old is left alone; images under 20 KB are left alone. Text and vector content are never touched.

| Level (spike values) | Keeps at most | JPEG quality |
|---|---|---|
| Light | 220 dpi | 85 |
| Balanced | 150 dpi | 70 |
| Strong | 110 dpi | 50 |

Two ways of saving were compared: **in place** (the edited document is saved) and **new document** (its pages imported into a new document, as Split and Reorder do).

## Test files

| File | What it is |
|---|---|
| `c_scan_text.pdf` (886 KB) | A scan of 6 pages of Turkish and Arabic text: the pages of the text file rendered at 220 dpi and written as JPEG q90, one image per page (made on the phone by the spike). |
| `b_scan12.pdf` (23.7 MB) | 12 synthetic noisy scans of 1654 x 2339 pixels (200 dpi) from Doxora's exporter. Noise: the worst case for compression, and its "text" is blocks, so legibility cannot be judged on it. |
| `c_rich_big.pdf` (918 KB) | The rich 12-page file of the P8-T6 spike (bookmarks, link to a page, web link, note, form, page labels, Info, XMP, rotations) with a real JPEG scan page behind the text of every page (6 different JPEGs, each used by two pages). |
| `e_text_tr_ar.pdf` (65 KB) | Turkish and Arabic text, no images. |
| `d_pages200.pdf` (218.6 MB) | 200 pages, one uncompressed 600 x 607 RGB image each. |

## Results

### Size, time and memory (in place)

| File and level | Size after | Ratio | Time (images / save) | Peak memory (RSS / PSS) |
|---|---|---|---|---|
| scan of text, Light | 886,139 B | **1.000** (no image changed: already 220 dpi and q90) | 3.6 s / 0.07 s | 248 / 127 MB |
| scan of text, **Balanced** | 406,980 B | **0.459** | 3.2 s / 0.04 s | 256 / 105 MB |
| scan of text, **Strong** | 220,749 B | **0.249** | 2.6 s / 0.05 s | 232 / 112 MB |
| noisy scan 23.7 MB, Light | 23,676,575 B | **1.000** | 8.3 s / 1.0 s | 263 / 143 MB |
| noisy scan, **Balanced** | 9,902,986 B | **0.418** | 7.2 s / 0.4 s | 236 / 112 MB |
| noisy scan, **Strong** | 3,686,361 B | **0.156** | 5.4 s / 0.2 s | 239 / 118 MB |
| 200 pages, 218.6 MB, Balanced | 84,284,671 B | **0.386** | 18.8 s / 4.4 s | **457 / 338 MB** (the whole document stays open) |
| text only, Balanced | 66,995 B | 1.001 (no image, nothing changed) | 6 ms / 0.24 s | 180 / 59 MB |

The first run of the noisy file at Balanced took 61 s and the repeat 7 s (the phone was in doze when it ran; the cause was not confirmed); the repeat of 7 s is the figure to rely on. A page image is decoded to a bitmap of 11 to 13 MB at a time (the 1.4 MP images of the 200-page file, 1 MB each).

### Quality (150 dpi render of the original against the result, `c_scan_text.pdf`, pages 2, 4, 6 with text; `raw/crop_*.png` put the same area side by side)

| Level | PSNR on the grey level | Sharpness (edge energy of the result against the original) | Looked at |
|---|---|---|---|
| Balanced | 33.2 / 36.1 / 35.2 dB | 1.09 to 1.15 | Turkish text with its marks and Arabic text with its dots and joins: legible, no visible loss at 150 dpi. |
| Strong | 36.8 / 39.1 / 39.6 dB | 0.93 to 0.97 | Legible; a little softer; the Arabic dots and the Turkish marks are still there. |

PSNR does not fall from Balanced to Strong (the lower resolution is smoother when drawn at 150 dpi); it is only a rough guide. The text in these pages is body size and a title. **Not tested:** small print (7 to 9 pt) in a scan, photographs, colour scans of poor quality, and a viewing size above 150 dpi.

### What the result keeps (independent reader, `c_rich_big.pdf`, Balanced)

| | In place | New document (pages imported) |
|---|---|---|
| Text (extracted page by page) | **same on 12 of 12 pages** | same on 12 of 12 |
| Rotation of every page | kept | kept |
| Bookmarks, page labels, form (AcroForm), XMP, language, Info author | **kept** (catalog: AcroForm, Lang, Metadata, Outlines, PageLabels) | **lost** |
| Link to a page (destination) | **kept** (`Link:Dest`) | the link stays, destination lost |
| Web link (URI), text note, form field | kept | kept |

So the in-place way keeps what a new document loses, as it does for Rotate (P8-T6).

### The original and the result

The source files are byte for byte the same after all the runs (SHA-256 on the phone against the PC copies and the recorded values). Every run wrote a separate output file; the source was opened for reading only. The results opened and rendered again in the same engine (the quality step); they were not opened in a separate viewer app.

## Where it does not work, or not yet

1. **An image used by several pages (a shared image) makes a file bigger.** `c_rich_big.pdf` has 6 JPEGs each used by two pages: the result at Balanced is **1.41 times the source** (1,296,482 against 917,586 bytes) and at Strong 1.22: the second use of each image reads the already replaced data and is left alone, so one page keeps the old stream and the other gets a new one, both are written. The result must be compared with the source and **refused ("this file cannot be made smaller") when it is not smaller**. This also means the size cannot be promised before the work is done.
2. **Light changes nothing in a file that is already at 200 to 220 dpi with a decent JPEG** (both scans above): the level only works on images above 220 dpi or of high quality. Its figures would need to be set after a test with a phone camera scan (300 dpi and more), which was not made.
3. **Not covered by the spike, so not claimed:** images with a transparency mask (the bitmap has an alpha channel; the spike drops it, so such an image must be **skipped**), one-bit and indexed-colour images and the formats made for black-and-white scans (CCITT, JBIG2: JPEG makes them worse and bigger, so they must be skipped), images inside form XObjects or patterns (only the images drawn directly on a page were visited), a protected file (the in-place save keeps the protection in the P8-T6 spike; the images of a protected scan were not tried), a signed file (any full save breaks the signature, as in Rotate) and a file above 218 MB (memory grows with the document: 338 MB PSS for 218 MB).
4. **The estimate of the size** can be made before the work only roughly (from the number of images, their pixels and the level); the figures above are 0.42 and 0.16 for a noisy scan and 0.46 and 0.25 for a text scan. An honest estimate is a range, and the exact size is known when the file has been made; it is then shown before it replaces anything and the new file is only kept when it is smaller.
5. The re-encoding is pure Dart: about 0.3 to 0.6 s for a 2 to 4 megapixel page on this phone (6 pages in 3 s, 12 in 7 s, 200 small images in 19 s). A Kotlin encoder through a channel would be faster but is more code; it is not needed for these sizes.

## What this means for the feature

- Compression of the embedded images **is possible with the current engine and no new dependency**, without rasterizing the pages, keeping text and vector content exactly and, **in place, keeping the bookmarks, links, labels, form, metadata and the protection** (the rest of the document).
- A result of about 0.4 (Balanced) and 0.15 to 0.25 (Strong) on scans was measured; Light does nothing on a scan that is already moderate.
- **Safe simple way for 1.0** (for your decision): in-place compression of the images drawn on the pages, one level choice (Light / Balanced / Strong), the original untouched and the result a new document of the library; skip every image that is small, has a mask, is one-bit or indexed, or does not get at least 10% smaller; refuse the result when the whole file is not smaller; a signed file asks first; the same resource guard as Rotate with the memory of the whole document counted (about 1.5 times the file in PSS here, and nothing above 218 MB measured). The level values above are a start and need the test with a camera scan.

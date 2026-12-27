# P8-T6 (rotate pages): spike on the TECNO CM5

Taken on 2026-12-12 on the reference phone (TECNO CM5, Android 16, 148 GB free) with an isolated release app outside the project (`com.doxora.spike.merge_spike`, `pdfrx` 3.2.0 / `pdfrx_engine` 0.10.0, the same engine as the project). Nothing in the project was changed and no dependency was added. One scenario per process; PSS is the process's proportional memory; "tmp" and "out" are the peaks of the spool folder and of the output file. The spike's files live in the app's external folder (`/sdcard/Android/data/...`, which goes through the phone's FUSE layer), **not** in the private storage Doxora uses, so the times below can be slower than the app's; they are measured again in Doxora.

Outputs were pulled to the PC and read by an independent reader written for this spike (`tools/pdfinspect.py`, which shares no code with Doxora or `pdfrx`); signatures were checked with `openssl cms -verify` against the file's own `/ByteRange` (`tools/sigcheck.py`).

## What was tried

| Path | How |
|---|---|
| **In place** | open the source, `doc.pages = [page.rotatedBy(...)]`, `doc.saveTo(...)` (a full rewrite) |
| **In place, incremental** | the same with `incremental: true` |
| **In place, remove security** | the same with `removeSecurity: true` |
| **createNew** | `PdfDocument.createNew` + `pages =` + `saveTo`: what Merge and Split use |

The rotation is written as the page's `/Rotate`; the page content is not drawn again.

## Test files (made for the spike, in `tools/`)

| File | What it has |
|---|---|
| `r_rich12.pdf` (30 KB) | 12 pages; own `/Rotate` 90, 180, 270, 0, 180 on some pages and **an inherited `/Rotate 90`** on a page-tree node; Letter, A4 and landscape pages; a MediaBox that does not start at 0 and a smaller CropBox; a 3-item outline (Turkish and Arabic titles); page labels (roman then decimal with a prefix); a goto link and a URI link; a text note; a form text field with a value; Info with a Turkish and Arabic title and author; XMP; `/Lang`; two Flate images |
| `r_objstm12.pdf` | the same content with a cross-reference stream and object streams (the structure of modern PDFs) |
| `r_signed.pdf` | 2 pages, a signature field, a **real CMS signature** (openssl, SHA-256) over its `/ByteRange` |
| `j_protected_known.pdf` | RC4 128-bit, user password |
| `r_prot_aes128.pdf`, `r_prot_aes256.pdf` | AES-128 (V4/R4) and AES-256 (V5/R6), made from the specification |
| `b_scan12.pdf` (23.7 MB, 12 pages) | JPEG pages, from Doxora's own exporter |
| `d_pages200.pdf` (218.6 MB, 200 pages) | 200 uncompressed 600 x 607 RGB images (the size of the P8-T5 test file) |

## 1. Orientation and content

Rotation of every page of `r_rich12.pdf` by (page number mod 4) quarter turns: **0 of 12 pages with a wrong rotation**, read with `pdfrx` after reopening and with the independent reader (the expected value is the page's effective rotation, inherited or own, plus the turn). Page sizes as seen swap correctly (595x842 becomes 842x595). Pages rendered from the outputs show the text turned a quarter clockwise, the images and the form field turned with the page, and the unturned page unchanged. The 200-page file: 0 of 200 wrong; the 12-page scan: 0 of 12 wrong.

## 2. What the output keeps (independent reader, source against output)

| | In place | createNew (Merge, Split) |
|---|---|---|
| Content streams of every page | identical (after decoding) | identical |
| Image data | JPEG streams **byte for byte** (12 of 12); Flate images identical; **unfiltered streams are given a lossless Flate filter, the decoded pixels are identical (200 of 200)** | the same |
| MediaBox, CropBox (also a non-zero origin), mixed sizes | kept | kept |
| Outline (bookmarks) | **kept (3 of 3, also in Turkish and Arabic)** | **lost** |
| Page labels | **kept** | **lost** |
| AcroForm and the form field | **kept** | **AcroForm lost** (the widget stays on the page) |
| Info (title, author), XMP, `/Lang` | **kept** | **lost** (Info replaced by PDFium's producer, XMP and `/Lang` gone) |
| Links | goto and URI links kept (2 on page 1, counted by `pdfrx` too) | the **goto link is demoted** (no destination) |
| Notes (text annotation) | kept | kept |
| File with a cross-reference stream and object streams | all of the above kept; the file is written with a classic table (113 % of the source) | |
| Size | 98 % of the source (rich), 100.00 % (12-page scan), 100.03 % (200 pages) | 96 %, 100.00 %, 100.04 % |

**The createNew path, which Merge and Split use, drops the bookmarks, page labels, forms and title/author of the source.** This was not stated before; it is not a defect of P8-T6 but it is a limit of P8-T4 and P8-T5 that you should know about.

## 3. Protected files

| Source | In place (default) | In place with `removeSecurity` | createNew |
|---|---|---|---|
| RC4 128-bit | **still protected**; opens only with the same password; rotation correct | unprotected | unprotected |
| AES-128 | **still protected**; opens only with the password; the page decrypts and renders (the text is turned and readable) | unprotected | not run |
| AES-256 (R6) | **still protected**; the same | unprotected | unprotected |

So the rotation can **keep** the protection, and nothing is removed unless the code asks for it. Not tried: public-key encryption, owner-only passwords, and whether the permission flags (printing, copying) are kept (not read).

## 4. Digital signatures

`r_signed.pdf` was rotated on page 1 and also saved without any change:

| Save | Result of `openssl cms -verify` on the output | The signed bytes |
|---|---|---|
| In place, full rewrite (also with no rotation at all) | **invalid**: the file is rewritten, and the old `/ByteRange` points into other data | not kept |
| createNew | invalid, and the signature field is lost | not kept |
| **In place, incremental** | **valid for the revision that was signed**; the file now has more bytes after the signature (a viewer shows "modified after signing") | **kept, byte for byte** (the output starts with the whole source) |

Any change of a page, rotation included, makes a signed document "changed after signing". A full save leaves a broken signature behind without saying so. **The incremental save keeps the signature verifiable for what was signed and shows honestly that the file was changed.** Its cost is size: this file grew from 17.7 to 18.8 KB, but a file with many pages written incrementally grew to **x 2.0** (the 200-page file: 437 MB, and 33.8 s).

Detecting a signature: a file contains `/ByteRange` in plain bytes (a signature dictionary is never inside a compressed object stream). Reading the whole file for it took **0.54 s for 23.7 MB and 3.3 s for 218.6 MB** (a simple chunked scan in Dart, found in `r_signed.pdf`, not found in the other three).

## 5. Memory, time and space on the phone

| Scenario | Time of the save | PSS (open, peak) | Tmp peak | Out peak | Output / source |
|---|---|---|---|---|---|
| 12 pages, 23.7 MB, **in place** | 0.94 s | 78, 97 MB | 23 MB | 23 MB | 100.00 % |
| 12 pages, createNew | 0.90 s | 77, 115 MB | 23 MB | 23 MB | 100.00 % |
| 200 pages, 218.6 MB, **in place** | **23.9 s** | 268, **278 MB** | 209 MB | 209 MB | 100.03 % |
| 200 pages, createNew | 23.4 s | 269, **486 MB** | 209 MB | 209 MB | 100.04 % |
| 200 pages, in place, incremental | 33.8 s | 272, 280 MB | 417 MB | 417 MB | **200.03 %** |

- **In place costs the memory of the open source** (about its own size plus 60 MB); createNew costs about twice that.
- **The disk is needed twice**: `saveTo` writes a whole spool file first and then the output (209 MB and 209 MB for a 218.6 MB source), so the peak is about **2 x S**; the incremental save of a large file needs about 4 x S.
- All rotations of the 200-page file were written in 23.9 s on the phone's external storage (9 MB/s); to be measured again in the app's private storage.
- **Cancel during the save** (200 pages, requested at 2.5 s): the save stopped **68 ms** later in place (63 ms createNew), the spool folder was empty (0 MB), no output remained. After an in-place run **the opened document is changed in memory** (its pages carry the new rotations), so it must be opened again before another run.
- **The grid of thumbnails of the 200-page file**: 200 thumbnails of 160 px in 1.0 s (median 4 ms per page, 34 ms the slowest), keeping the last 40; PSS 274 to 285 MB (+10 MB over the open document); after the document is released the process gave the memory back (PSS 105 MB within 3 s). The 12-page scan: 12 thumbnails in 0.89 s.
- **A save while the grid's own document is open** (a second copy opened by the operation): PSS **495 MB** (about 2 x S); the grid's document was not changed and still rendered. So the tool must not open a second copy while the first is open (see the plan).

## What was not measured

- The run in Doxora's own storage (times, the real spool folder); an independent viewer app on the phone (done in the device test of the task); AES variants other than the two above; a signed and protected file together; permission flags; page counts above 200; a file whose page tree is damaged; the thumbnails in a Flutter grid with scrolling (only rendering was measured).

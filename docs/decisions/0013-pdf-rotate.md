# 0013 PDF rotate (P8-T6): save path, protected and signed files, and the limits

| Field | Value |
|---|---|
| Status | **accepted for implementation** (your message of 2026-12-12 after the spike; implemented and tested on the TECNO CM5 on 2026-12-12; accepted by you on 2026-12-12 after your own test in an independent viewer) |
| Date | 2026-12-12 |
| Register ID | D-45 |
| Phase | 8 (P8-T6) |
| Approval | Your message of 2026-12-12 (nine decisions, below). The save path, the handling of signed files, the hand-over of the open document and the limits wait for your answer |

## Context

P8-T6 rotates the pages of a PDF and produces a new document. You decided (D-45): rotation only (reordering is P8-T6b); the rotation is written through the page's rotation metadata, with no rasterization and no recompression; the original is never changed; the choices can be undone before saving and a cancel leaves no partial file; 12-page and 200-page files are measured; quality, size, orientation, links, bookmarks and metadata are checked; protected files and digital signatures are checked and nothing is removed silently; three languages, right to left, both themes; no dependency, permission or Manifest change.

The engine is `pdfrx_engine` 0.10.0 (PDFium). A page can be turned with `page.rotatedBy(...)`; the turn is applied by `FPDFPage_SetRotation` when the pages of a document are assembled. Merge (ADR 0011) and Split (ADR 0012) save a new document built with `PdfDocument.createNew` and `pages =`.

## Spike (2026-12-12, TECNO CM5, isolated app; measurements in `docs/measurements/p8-t6/`)

1. **Orientation is correct**: 0 wrong pages of 12 (own, inherited and mixed rotations, mixed page sizes, a MediaBox with a non-zero origin and a CropBox), 12 of the 12-page scan and 200 of the 200-page file, read with `pdfrx` and with an independent reader; rendered pages are turned as expected.
2. **Quality**: the content stream of every page is identical; JPEG streams are byte for byte identical; unfiltered streams get a lossless Flate filter and their decoded pixels are identical (200 of 200). The output is 98 % to 100.03 % of the source.
3. **The path matters for what else the file keeps.** Saving **the opened document in place** (`doc.pages = [rotated pages]` then `saveTo`) keeps the outline (also Turkish and Arabic titles), the page labels, the AcroForm and its field, Info (title, author), XMP, `/Lang` and the goto and URI links, also for a file written with object streams. The **createNew path loses** the outline, the page labels, the AcroForm, Info, XMP and `/Lang`, and demotes the goto link. This is true of Merge and Split today (a known limit of P8-T4 and P8-T5, not fixed here).
4. **Protected files**: an in-place save without `removeSecurity` **keeps the protection** (RC4 128-bit, AES-128 and AES-256 tested): the output opens only with the same password and its pages decrypt and render. With `removeSecurity` the output is unprotected.
5. **Digital signatures**: any full save invalidates a signature (the old `/ByteRange` then points into other data, and the file still looks signed). An **incremental** save keeps the signed bytes exactly (the output starts with the whole source) and the signature verifies for that revision; the file is then "modified after signing", which is the truth. The incremental save of a file with many pages doubles its size (the 200-page file: x 2.0, 33.8 s).
6. **Resources** (200 pages, 218.6 MB, external storage): in-place save 23.9 s, PSS 278 MB (about S + 60 MB); createNew 23.4 s and PSS 486 MB; the spool and the output are both written, so the disk peak is about 2 x S (209 MB + 209 MB). Cancel stopped the save in 68 ms and left no spool. After an in-place run the open document is changed in memory.
7. **Thumbnails** of the 200-page file: 1.0 s for all (median 4 ms), +10 MB. Saving through a second copy of the document while the first one is open peaked at 495 MB (about 2 x S).

## Proposal

1. **Save path: the opened document, in place** (`rotatedBy` on its pages, then `saveTo`). The createNew path is not used for rotation, because it drops what the person did not ask to change. *Evidence: items 2, 3 and 6.*
2. **Protected files keep their protection** (no `removeSecurity`). The password is asked as in the viewer, used to open the file and kept nowhere. There is no "unprotected" notice because nothing is removed. If the saved file cannot be reopened with the same password the run fails and keeps nothing. *Evidence: item 4. Not tried: public-key encryption.*
3. **Signed files (asked).** Before the run the file is read for `/ByteRange` (0.5 s for 24 MB, 3.3 s for 218 MB). If it is there the person is told, and must agree, that the new file will no longer be the signed document: the signature stays verifiable for the signed revision but the file is shown as changed after signing, and the original keeps its signature. The save is incremental for such files. Without the answer yes nothing is made. *Alternative: refuse to rotate a signed file.*
4. **Hand-over of the open document (asked).** The screen opens the file (the password is asked once) to show the thumbnails and hands that document to the tool when Rotate is pressed (the screen shows only the progress while it runs); the tool turns the pages and saves it, then lets it go. After a cancel or a failure the screen opens the file again (a protected file asks for its password again). This keeps the memory near S. *Alternative: the tool opens its own copy: about 2 x S of memory.*
5. **Limits (asked).** Memory: available memory at least S + 150 MB. Space: free space at least 2 x S + 5 % + 50 MB (the spool and the output; the same rule as Merge), and for a signed file 4 x S + 10 % + 50 MB (the incremental output can be twice as large). No cap on pages (the thumbnails are drawn when they scroll into view); the range measured is 200 pages and 218.6 MB, and a bigger file is not claimed to be safe.
6. **Progress and cancel** as in Merge: the encoding is without a percentage, the writing has bytes; Cancel returns the screen at once and no file or spool remains. Every result is reopened and the page count and the rotation of every page are compared with what was asked (and a protected result is reopened with its password).
7. **Undo.** Before saving, the choices of the person (each turn, Rotate all, Reset) can be undone and redone step by step. After saving, the result screen deletes the new document with one Undo (the mechanism of P8-T5).
8. **A new document each time**, called `<name> - Rotated` (editable; a taken name gets a number; nothing is replaced). The original is never opened for writing.

## Consequences

- Nothing in Merge or Split changes. Their loss of bookmarks, page labels, forms and title/author stays and is recorded as a known limit (a follow-up decision for you).
- A signed document cannot be rotated without the signature showing as changed; this is the nature of the format and is said before it happens.
- Time on the phone is about 9 MB/s of output for large image files; the figure in the app's own storage is measured in the device test.
- Not measured, and stated as such: the app's own storage, an independent viewer app on the phone (the device test), AES variants other than the two, a signed and protected file together, the permission flags, more than 200 pages.

## Follow-up in the roadmap

- Register entry D-45 (first part decided, the rest asked).
- P8-T6b, reordering, is split from P8-T6.
- No dependency added (section 14 unchanged).

## Implementation status (2026-12-12)

Implemented as proposed, with these points to know:

- **Signed files**: detected by reading `/ByteRange` (`ByteRangeSignatureDetector`); the person must agree before anything is opened or saved; the wording says the new file is not the signed document and its signature must not be relied on as valid (it does not say the signature stays valid); the save is incremental so the signed bytes stay as they were; the original keeps its signature.
- **Protected files**: the protection is kept (no `removeSecurity`). The password is asked once when the pages are opened and never kept; **to check the result the tool opens it again and asks for the password a second time through the existing sheet**, because the password is kept nowhere. After a cancel or a failure that used the document, opening the pages again asks once more.
- **Hand-over**: the screen hands its open document to the tool (`takeSource`), which turns the pages in it and lets it go; a run that ends without using it gives it back untouched (`reclaim`), otherwise the file is opened again; the choices of the person survive.
- **Check of the result**: same page count, the rotation of every page equals the source's plus the turn, the bookmark count equals the source's, and a protected source gives a protected result. Anything else is refused and nothing is kept.
- **Limits**: memory S + 150 MB; disk 2 x S + 5 % + 50 MB, and 4 x S + 10 % + 50 MB for a signed file; no cap on pages. The range measured is 200 pages and 218.6 MB; a bigger file is not claimed to be safe.
- **Undo**: before saving, each turn, Turn all and Reset can be undone and redone (up to 100 steps); after saving, the new file can be moved to the trash with one Undo.
- **Known limit, not changed here**: Merge and Split still drop bookmarks, page labels, forms and title/author (see the spike).
- **Device tests (2026-12-12, record in `docs/measurements/p8-t6/device/README.md`)**: 12, 200 (208 MB, about 17 s, disk peak +380 MB) and 262 pages (401 MB, about 13 s, disk peak +804 MB, PSS 609 MB); cancel leaves nothing (+0 MB after); Undo/Redo/Reset; delete the new file and Undo; protected (the password is asked a second time, the result stays protected); signed (warning on the screen and a confirmation before saving, the original unchanged); damaged file refused; the five originals are byte for byte unchanged (the app's SHA-256 duplicate check); no crash or ANR.
- **Not tested**: a separate PDF viewer app (nothing on the phone can be reached from Doxora without sending the file out), bookmarks/links/comments/metadata read on the phone (only the in-app bookmark count check ran), files above 401 MB, a phone with less memory, the refusals for a full disk or low memory, AES and signed-and-protected files, Arabic/English/light theme on the phone.
- **Independent viewer**: you opened the result of P8-T6 in an independent PDF viewer on the phone and it was correct (recorded as passed on your word; I did not see it).
- **Bookmarks, links, comments and metadata of the result on the phone**: not read there; you decided not to spend time on it because no problem is known and no acceptance criterion needs it. The evidence is the PC spike (independent reader, the same engine and save path) and the in-app check of the bookmark count. Not a pass, a recorded limit.
- **Status**: done; known limits as listed above.


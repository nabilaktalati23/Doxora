# P8-T7 (extract or delete pages): device tests on the TECNO CM5

Run on 2026-12-13 (14:30 to 15:00) on the reference phone with the Release APK **SHA-256 `9f27c0a975d148681d300c6675176449fc3c6e810ede9bfd2aedca68ad68a7b9`** (the phone's installed `base.apk` equals the PC build). UI in Turkish, dark theme, driven by `adb` taps. Results were saved to `/sdcard/Download` through Google Files and read on the PC with the independent reader of the P8-T6 spike (`order.py` over `pdfinspect.py`: which page of the source each place of the output holds, by the hash of its content stream; `inspector_output.txt`). Memory and the used space of `/data` were sampled about every 0.8 s during the big runs (`mon_*.txt`, `seg.py` of `../../p8-t6/device/`). No code was changed during the tests.

The tool makes a new document of the pages to keep through `savePages` (the pages are imported, as in Split and Reorder), because the engine cannot remove or move pages inside one document (see `../../p8-t6b/device/README.md`). A protected file is refused before anything is made.

## Result of each test

| Test | Result | What was seen |
|---|---|---|
| Install | Passed | `adb install -r` Success; hash equal. (The adb server stopped once during the tests; it was restarted with `adb start-server` and the phone was still authorized.) |
| The Tools row | Passed | "Sayfa çıkar veya sil" opens the tool (the row was "not available" before); the picker lists the PDFs. |
| Choosing pages, Undo, Redo | Passed | Pages 2, 5, 6 chosen: "3 sayfa seçili", "Yeni dosyada 12 sayfadan 3 tanesi olacak"; Undo gives 2, Redo gives 3. |
| **Extract** pages 2, 5, 6 of the 12-page labelled file | **Passed** | Result "Yeni dosyadaki sayfa: 12 sayfadan 3". Independent reader: place i holds source page `[2, 5, 6]`, 3 pages, 1,568 bytes. |
| **Delete** page 4 of the same file | **Passed** | 11 pages; independent reader: `[1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12]`. The name follows the mode (`- Extracted`, `- Pages removed`). |
| File with links, a note, a form, bookmarks and mixed rotations (`dxr_t6_rich12`), Extract pages 1 and 3 | **Passed** for pages and rotation | `[1, 3]`; rotations `[0, 180]` (the source's pages 1 and 3). |
| Turkish and Arabic text file, Delete pages 1 and 2 | **Passed** | 4 pages; distinct pages 4 and 6 are in places 2 and 4 (`['dup', 4, 'dup', 6]`; pages 3 and 5 have identical content and cannot be told apart). The in-app check by text passed. |
| Protected file (`j_protected_known`) | **Passed** | The screen says at once, with a lock, that the file is protected and the new file cannot keep the protection; no password asked; no Make button; no file. |
| Signed file (`dxr_t6_signed`) | **Passed** | Banner "Bu dosya dijital olarak imzalı…" on the pages; pressing Make asks "Bu dosya dijital olarak imzalı" ("Bazı sayfalardan yeni bir dosya yapmak belgeyi değiştirir…"); İptal returns to the pages with the choice kept; "Yeni kopya oluştur" makes the file and the result says the original keeps its signature and that signature is not valid for the new file. |
| 200 pages, 208 MB (`d_pages200`), Delete pages 1 to 3 | **Passed** | 197 pages in about **10 s**; result 205 MB. Memory: 407 MB before, **peak PSS 610 MB** (RSS 672 MB); disk **peak +359 MB, +205 MB at the end** (the one output). |
| 401 MB, 262 pages (`b_scan12 - Merged (2)`), Delete page 1 | **Passed** | 261 pages in about **22 s**; result 400 MB. **Peak PSS about 1,012 MB** (RSS 1,080 MB), disk **peak +782 MB, +400 MB at the end**. |
| Cancel during the write (401 MB file, about 6 s in) | **Passed** | The screen came back at once with the choice kept ("261 of 262"); disk peak +227 MB and **+0 MB** afterwards; no extra document in the library. |
| The originals unchanged | **Passed** | Re-imported from Download: the labelled file, the Turkish/Arabic file, the rich file, the signed file and the protected file: "already in the library" for each (same SHA-256 as the library copy). The 200-page and 401 MB files were not imported again. |
| Crash, ANR | **Passed** | Nothing in `logcat` (crash buffer, FATAL EXCEPTION, ANR, out of memory). |

## What a result keeps and loses (independent reader, `rich12`)

Same as Reorder (`../../p8-t6b/device/README.md`): pages, content, rotation, web links (URI) and notes are kept; bookmarks, page labels, the form (AcroForm; the field's widget stays on the page), title, author, XMP, language, tag structure and the destination of links to pages are lost. The screen's note for this tool names all of them (bookmarks, links to pages, page labels, form fields, title, author, accessibility tags; it says web links and notes are kept). The document language is not named on the screen.

## Known limits

1. **Size of the result can exceed the source.** The Turkish/Arabic file went from 66,927 bytes to 124,620 for 4 of its 6 pages (the engine copies the resources shared by pages once for each page); the labelled file's 11 pages are 4.5 KB against 3.4 KB. Image files did not grow (205 MB for 197 of 200 pages).
2. **Memory is high for a big file:** peak PSS 610 MB for 208 MB and **about 1,012 MB for 401 MB** (2.5 times the file). The guard asks for free memory of the file plus 150 MB, which was met here (the phone had about 2 GB available), but it does not count the source document that stays open while the new one is built. Nothing above 401 MB was tried.
3. Pages without text and of one size cannot be told apart by the check of the result; their identity rests on the import path, which the tests above show to be right.
4. A 200-page file by its thumbnails: the grid shows six pages at a time; choosing many pages is by tapping or Select all.
5. **Not tested:** a separate PDF viewer app on the results of this tool, a file above 401 MB, the interface in Arabic and English and the light theme on the phone (covered by the widget tests), a phone with less memory, the refusals for low space or memory.

## Mistakes during the tests (mine, nothing lost)

- The picker's list of PDFs scrolls inside a sheet and my first scripted swipes started outside it; the test helper was fixed (the tool was not touched).
- A first attempt to cancel a 199-page run came too late (the run had finished in under 3 s) and made `d_pages200 - Pages removed (2)`; the cancel test was done on the 401 MB file instead.

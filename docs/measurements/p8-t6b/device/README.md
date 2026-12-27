# P8-T6b (reorder pages): device tests on the TECNO CM5

Run on 2026-12-13 (13:25 to 13:40) on the reference phone with the Release APK **SHA-256 `61920e24b8b914bdc2419c30ec1ccdd21a6993a0e3b05a39b2a1e26d26b1163a`** (the phone's installed `base.apk` and the PC build are identical). The app was driven by `adb` taps (UI in Turkish, dark theme). Memory (PSS/RSS of the app) and the used space of `/data` were sampled about every 0.8 s during the 200-page runs (`mon_*.txt`, summarised with the `seg.py` of `../../p8-t6/device/`). Results were saved to `/sdcard/Download` through Google Files and read on the PC with the independent reader of the P8-T6 spike (`../../p8-t6/tools/pdfinspect.py`, no code shared with Doxora or `pdfrx`); `order.py` finds, for every place of an output, which page of the source it holds by the hash of its content stream (`inspector_output.txt`).

## Why the first build failed and what changed

The first build set the new order on `document.pages` of the open document and saved it. On the device the result kept the original order. Cause (read in `pdfrx_engine` 0.10.0, the same code in 0.10.6): the pages are renumbered with their **new** place, and `doShufflePagesInPlace` compares each page's number with its place, finds them equal and saves "no change"; moving pages inside one document is not done by this engine. The check of the first build (sizes and rotations of the pages) could not see it because every page of the test file had one size.

The fix (approved 2026-12-12): the pages are imported into a **new document** in the chosen order (`savePages`, the path of Split and Merge), a **protected file is refused before anything is made**, and the result is checked by reading each place's text, size and rotation against the page it should hold.

## Result of each test

| Test | Result | What was seen |
|---|---|---|
| Install | Passed | `adb install -r` Success; hash on the phone equals the build. |
| Reorder a 12-page labelled file by arrows and by dragging the handle | **Passed** | Both change the order; the summary says how many pages changed place. |
| Undo, Redo, Reset, Undo of Reset | **Passed** | Each step as expected; nothing is saved by any of them. |
| Save and read the result | **Passed** | Chosen order 2, 3, 1, 4 to 12. Independent reader: place i holds source page `[2, 3, 1, 4, 5, 6, 7, 8, 9, 10, 11, 12]`, all rotations 0, same 12 pages. In the viewer: p02, p03, p01, p04, p05, p06, p07. |
| Turkish and Arabic text file (6 pages) | **Passed** | Chosen order 2, 3, 1, 4, 5, 6. Distinct pages 2, 4 and 6 are in their places (`[2, dup, dup, 4, dup, 6]`; pages 1, 3 and 5 have identical content, so they cannot be told apart). The in-app check by text passed. |
| File with mixed sizes and rotations, links, note, form and bookmarks (`dxr_t6_rich12`) | **Passed** for order and rotation | Place i holds `[2, 3, 1, 4 … 12]`; rotations went with the pages (`[90, 180, 0, 270, 0, 0, 90, 90, 90, 90, 0, 180]`, the source's `[0, 90, 180, 270, …]` moved). |
| Protected file (`j_protected_known`) | **Passed** | The screen says at once, with a lock, that the file is protected and cannot be reordered because the new file cannot keep the protection; no password is asked; no Save button; no result in the library. |
| 200 pages, 208 MB (`dxr_s_img200`), pages 1 to 3 changed | **Passed** | About 21 s; result 209 MB, "3 / 200". Memory: 389 MB before Save, **peak PSS 603 MB** (RSS 682 MB); disk **peak +374 MB, +209 MB at the end** (the one output). |
| Cancel during the write (same file) | **Passed** | The screen came back at once with the pages and the move kept ("2 pages changed place"); disk peak +63 MB, **+0 MB** afterwards; no extra document in the library. |
| The originals unchanged | **Passed** | Five originals imported again from Download (lab12, the Turkish/Arabic file, rich12, the protected file, the 200-page file): the app said "already in the library" for each (same SHA-256 as the library copy; the Download copies also hash to the recorded values). |
| Crash, ANR | **Passed** | Nothing in `logcat` (crash buffer, FATAL EXCEPTION, ANR, out of memory); the app is in front. |

## What a result keeps and loses (independent reader, `rich12` and the Turkish/Arabic file)

| In the source | In the result |
|---|---|
| Pages, their content and rotation, sizes (mixed A4 / Letter / landscape) | **Kept**, in the chosen order |
| Images | Not drawn again (the 200-page result is 209 MB for a 208 MB source) |
| Link to a web address (URI) | **Kept** |
| Text note (comment) | **Kept** |
| Bookmarks (3) | **Lost** |
| Page labels | **Lost** |
| Form (AcroForm); the field's widget stays on the page | **Lost** as a form |
| Title, author and XMP metadata; `Lang` | **Lost** (only the producer and the creation date remain) |
| Link to a page of the document | The link annotation stays, **its destination is lost** |
| Tag structure for screen readers (`StructTreeRoot`, `MarkInfo`) of the text file | **Lost** |
| Password protection | **Not kept: the tool refuses a protected file before making anything** |
| A digital signature | The new file is never the signed document (confirmation before saving, as in Rotate) |

## Known limits (accepted by you on 2026-12-13)

1. The on-screen note says the new file does not keep **bookmarks, page labels or form fields**. It does **not** name the lost title and author, the destination of internal links, the language and the tag structure: those losses are recorded here and not on the screen.
2. The size of a text file can grow: the Turkish/Arabic file went from 66,927 to 186,597 bytes (2.8 times) and the 12-page labelled file from 3.5 to 4.8 KB (the engine copies the resources shared by pages once for each page). Image files did not grow (208 to 209 MB).
3. Memory at Save is about twice the file (603 MB PSS for 208 MB) because the source stays open while the new document is built (rotate: 390 MB for the same file). Measured up to 208 MB and 200 pages only; the 401 MB file was not reordered.
4. Pages with the same size and no text (a scan of equal pages) cannot be told apart by the check of the result; their order rests on the import path itself, which the tests above and the Split/Merge tests showed to be right.
5. The page list shows two or three rows at a time on this screen (the note and the controls take the lower part); a file of many pages is reordered mostly by dragging.
6. **Not tested:** a separate PDF viewer app on the result of this tool, a file above 208 MB, the interface in Arabic and English on the phone, light theme, large text on the phone (covered by the widget tests).

## Mistakes during the tests (mine, nothing lost)

- The first attempt to drag by a long swipe scrolled the list and moved a page further than intended; the order was set again with the arrows and then read from the result.
- The leftover from the first build, `dxr_s_lab12 - Reordered`, has the source's order (it was made by the build that could not move pages); it is still in the library, untouched.

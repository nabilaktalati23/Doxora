# P8-T6 (rotate pages): device tests on the TECNO CM5

Run on 2026-12-12 (20:17 to 20:35) on the reference phone (TECNO CM5, Android 16, 148 GB free, charging, battery 78 to 82 %) with the Release APK of the task, **SHA-256 `44b8e238d43e562eee3915603150c08c9968b60632e8ec8d82c206715c0f9456`** (the phone's installed `base.apk` and the PC build are identical; `lastUpdateTime` 2026-12-12 19:10:36). The app was driven by `adb` taps (UI language: Turkish), screens were read with `uiautomator`, memory (PSS/RSS of `com.doxora.app`) and the used space of `/data` were sampled about every 0.8 s while a run was going (`mon_*.txt`, summarised by `seg.py`). No code was changed during the tests. The phone was awake, unlocked and on the home screen when the tests began.

## Result of each test

| # | Test | Result | What was seen |
|---|---|---|---|
| 1 | Rotate a 12-page PDF (`dxr_s_lab12`, 3.4 KB) | **Passed** | Pages 1 and 3 turned right 90 degrees (selected, "Turn right"), page 2 turned 180 degrees with its own button (twice). Result `dxr_s_lab12 - Rotated`, 3.8 KB, "3 / 12 pages turned". Opened in Doxora: page 1 and 3 landscape with the text running top to bottom (90 degrees clockwise), page 2 upside down, pages 4 to 10 untouched (portrait, text at the top left). |
| 2 | Rotate a 200-page PDF (`dxr_s_img200`, 208 MB) | **Passed** | All 200 pages turned right. Done in about **17 s** (write about 15 s, about 2 s to check the result). Output 209 MB, "200 / 200 pages turned". Opened in Doxora: 200 pages, landscape. Memory and space below. |
| 2b | Rotate a 401 MB, 262-page file (`b_scan12 - Merged (2)`) | **Passed** | All 262 pages turned right. Done in about **13 s**. Output 401 MB, "262 / 262". Memory and space below. |
| 3 | Select several pages and turn them | **Passed** | Two pages selected by tapping, "2 pages selected", one turn right changed both ("1 . 90", "3 . 90"); "Select all" turned 200, 262, 12 and 3 pages; one page turned with its own button; the summary said "3 pages will be turned" and matched the result. |
| 4a | Undo, Redo, Reset before saving | **Passed** | Undo took "2 pages will be turned" back to "Turn at least one page", Redo brought it back, Reset cleared it, Undo of the Reset brought the turns back. Nothing was saved by any of these (the library list has no extra file). |
| 4b | Cancel while the file is being written | **Passed** | Cancel pressed about 5.4 s into the 200-page run. The screen came back at once with the 200 pages, the selection and the turns kept ("200 pages will be turned"). The used space of `/data` rose by at most **+67 MB** and went back to **+0 MB** (no partial file); the library has no extra document. |
| 4c | Delete the new file, then Undo | **Passed** (by accident, see the note) | "Delete new file" moved `dxr_t6_signed - Rotated` to the trash ("New file moved to the trash"), "Undo" brought it back; it is in the library with 18 KB. |
| 4d | Cancel the signed-file confirmation | **Passed** | "Cancel" returned to the pages with the turns kept; the library has one `dxr_t6_signed - Rotated` only (the one made later). |
| 5 | A password-protected file (`j_protected_known`, RC4 128) | **Passed** | The password sheet appeared on opening; a wrong password gave "This password did not work. Try again."; the right one opened 3 pages. All three turned left. **The password was asked a second time** (the check of the result needs it; it is stored nowhere). Result `j_protected_known - Rotated`, 1.6 KB, 3 / 3. **Opening the result asks for the password again** (still protected) and, with it, the three pages show turned left 90 degrees with their text readable. |
| 6 | A digitally signed file (`dxr_t6_signed`, a real CMS signature) | **Passed** | On opening, before pressing Rotate, a red banner: "This file is digitally signed. The new file will not be a signed document." On Rotate a sheet "This file is digitally signed" ("Turning pages changes the document. The new file is not the signed document and its signature must not be trusted as valid. The original file does not change and keeps its signature.") with "Cancel" and "Create new copy". After the copy: "The original keeps its signature. This signature is not valid for the new file." The text never says the signature is still valid. The result opens (page 1 turned, page 2 untouched). |
| 7 | A damaged file (`dxr_s_damaged`) | **Passed** | The screen showed "This file could not be opened. The file may be damaged." with "Try again"; no crash, no file made. |
| 8 | SHA-256 of the originals | **Passed** | The five original files were imported again from Download (their SHA-256 are the ones recorded before the tests; the app compares the SHA-256 of what is imported with the library). The app answered "1 file was already in the library" for `dxr_s_lab12`, `dxr_t6_signed`, `dxr_s_prot` (the protected file), `dxr_s_damaged` and `dxr_s_img200`: the library copies are byte for byte the originals, so no original was changed. The 4 Download files themselves also still hash to the recorded values (`sha256sum` on the phone). |
| 9 | Memory, space, time inside the app | **Passed** (numbers below) | See the table. |
| 10a | Open the result in Doxora | **Passed** | 12, 200, 2 and 3-page results opened and showed the right orientation. |
| 10b | Open the result in a separate PDF viewer | **Passed (your own manual test, 2026-12-12; I did not see it)**. My attempt: | The phone has Google Drive's viewer, WPS Office and Files by Google, but none of them can be reached from Doxora: the row menu has Share, Split, Rotate, Rename and Delete only, and the share sheet lists messaging and transfer apps (Quick Share, WhatsApp, ChatGPT, Bluetooth, Gmail, Messenger, WeChat and others), no viewer. Sending the file out through one of those would publish it outside the phone, so it was not done. |
| 11 | Links, bookmarks, comments and metadata | **Partly tested; the rest not tested, accepted by you as not blocking (2026-12-12)** | The result check inside the app compares the number of bookmarks of the result with the source and refuses the file on a difference; all runs passed it, including `dxr_t6_rich12` (12 pages with bookmarks, links and own/inherited rotations, all 12 turned). The Doxora viewer has no bookmark list or link inspection, so what the result holds could not be read on the phone. The PC spike (independent reader, same engine and same save path) found bookmarks, labels, forms, Info, XMP, links and protection kept by this save, and that is the only evidence for links, comments and metadata. |
| 12 | Crashes, ANR | **Passed** | `logcat` (crash buffer and a search for FATAL EXCEPTION, ANR, out of memory, process death) found nothing; the app is running (pid 13734) and in front. |

## Memory, space and time (app's own storage, Release build)

| File | Pages / size | Before Rotate (screen with the pages open) | During the run | After | Time of the run | Space |
|---|---|---|---|---|---|---|
| `dxr_s_img200` | 200 / 208 MB | PSS 392 MB, RSS 493 MB | PSS **390 to 395 MB**, RSS 496 MB at most (no rise from the hand-over) | PSS 211 MB | about 17 s | **peak +380 MB** (1.8 x the file), **+209 MB** at the end (the one output) |
| `b_scan12 - Merged (2)` | 262 / 401 MB | PSS 608 MB, RSS 677 MB | PSS **587 to 609 MB**, RSS 694 MB at most | PSS 219 MB | about 13 s | **peak +804 MB** (2.0 x the file), **+402 MB** at the end (the one output) |
| `dxr_s_img200`, cancelled at 5.4 s | 200 / 208 MB | PSS 410 MB | PSS 433 MB at most | PSS 410 MB | cancelled | peak +67 MB, **+0 MB** after |

Reading of the numbers:
- The memory of the run is the memory the pages screen already holds (the open document and its thumbnails): the hand-over keeps the run from opening the file a second time, so the run adds almost nothing. The cost is that the screen itself uses **about 1.9 x the size of the file in PSS** (392 MB for 208 MB, 608 MB for 401 MB). This is a figure for this phone (7.9 GB, about 2.3 GB available when the tests began) and **is not a safe budget for a phone with less memory**: the guard requires the free memory to be at least the size of the file plus 150 MB, which these two runs met, but the guard does not count the thumbnails. It is a limit to watch, not a proof that larger files are safe.
- The disk peak is the file written twice (the library spools the output, then keeps it), which is the 2 x S the guard asks for; nothing was left behind.
- The Rotate run is about 12 to 15 s for 200 to 400 MB, which is the 9 to 30 MB/s of the spike.

## Not tested (stated, not assumed)

- A separate PDF viewer app (10b).
- Bookmarks, links, comments and metadata read on the phone itself (11); the only on-phone evidence is the in-app bookmark count check.
- A file larger than 401 MB or 262 pages; a phone with less memory than the reference phone; a full disk (the "not enough space" refusal was not provoked, the guard's arithmetic is covered by unit tests); the "not enough memory" refusal.
- AES-protected files and a signed file that is also protected (the spike covered AES-128 and AES-256 on the PC only; the AES files have no known password in this session's notes).
- Arabic, English, light theme and large text on the phone for this screen (covered by widget tests; the phone was driven in Turkish and in the dark theme only).

## Observations (nothing was changed)

1. **The signed-file banner is below the fold at the first screen.** The panel is scrollable; on a 2-page file the banner is cut off at the bottom edge until the panel is scrolled (the confirmation sheet at Rotate says the same in full, so the person is warned before anything is saved).
2. While the signed-file confirmation sheet is open, the screen behind it already says "Writing new file" with a progress bar; nothing is written until "Create new copy" is pressed (the wording is that of the running state).
3. The result of a rotated PDF is a little larger than the source (3.4 KB to 3.8 KB; 208 MB to 209 MB; 17 KB to 18 KB) because the engine rewrites the file.
4. The password is asked a second time for a protected file (known and documented).

## Mistakes made during the tests (mine, no data lost)

- After the signed copy was made I tapped at a place that, on that screen, was "Delete new file" instead of "Done": the new file went to the trash and I pressed "Undo"; it is back in the library (4c).
- During the 401 MB run I tapped "Cancel" at a place where the finished screen's "Share" button was (the run had already ended): the system share sheet opened, nothing was sent, and I closed it with Back. The cancel test was repeated on the 200-page file (4b).
- The share sheet showed the phone owner's contacts for a moment; the screenshot was deleted.

## Follow-up of 2026-12-12 (21:00 to 21:30)

I tried to carry a result out of the app for an independent viewer through Google Files (Save to Downloads); Files showed a first-run terms screen and you pressed Devam yourself. `dxr_t6_rich12_mixed.pdf` (30,860 bytes; pages 1, 2, 3 turned left, 180 and right) is now in `/sdcard/Download`. You then tested a result in an independent viewer by hand and it was correct, so 10b is recorded as passed on your word. The comparison of the bookmarks and links before and after on the PC was **not run** (your decision); that file is in Download if it is wanted later. One more tap of mine went to Gemini by mistake (a changed list), nothing was sent; I closed it with Back.

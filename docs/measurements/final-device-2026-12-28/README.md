# Device test of Doxora 1.0.0 on the TECNO CM5, 2026-12-28

**Result: the main functions work on the phone, with one gap. A scan made and saved with this build has not been confirmed (section 5).** No crash and no "app not responding" was recorded. The app code was not changed during the test.

How to read the tables:

- **Seen** = observed or measured in this session, over USB.
- **Reported** = tested by hand and reported by the project owner; not observed here.

| | |
|---|---|
| Phone | TECNO CM5 (CAMON 40), Android 16 (API 36), arm64, 7.87 GB RAM |
| APK | `delivery/Doxora-1.0.0.apk`, SHA-256 `5f9ee92d4807f1e65d6e5ec7c1d37f2174193b754eb9d3c3a338a47f36a3adbe` (the same on the phone) |
| Package | `com.doxora.app` 1.0.0 (1), signed with the debug key, permissions CAMERA and INTERNET |
| Installed over | the build of 2026-12-17; all 83 documents were still there afterwards |

## 1. Summary

| Area | Result | Basis |
|---|---|---|
| Installation, start, update of an existing library | Passed | Seen: cold start 0.38 to 0.65 s |
| Interface in Turkish and Arabic (right to left) | Passed, one minor fault (F5) | Seen. The English interface was not opened |
| OCR in Arabic, Turkish and English | Passed, with limits (section 2) | Seen and reported |
| Correcting, searching and copying recognised text | Passed | Seen |
| PDF: view, merge, split, rotate, reorder, extract, delete pages, compress | Passed | Seen and reported |
| PDF: share | Partly tested: the share sheet opens with the right file; nothing was sent | Seen |
| Assistant: summary and questions, live | Passed (section 4) | Seen and reported |
| Scanner: camera opens | Passed | Seen |
| Scanner: capture, crop, save, reopen | **Not confirmed** (section 5) | Reported as passed; the saved scan was not found |

## 2. OCR

Wrong characters are measured against a checked transcription; spacing and line breaks do not count. The time runs from the tap to the end of the work. All pages are printed pages or generated test pages imported as files. **None is a photograph taken with this phone.**

| Page | Wrong characters | Time |
|---|---|---|
| Arabic law, page 10 / page 48 | 1.8 % / 2.5 % | 14.8 s / 15.3 s |
| Arabic law, page 10, simulated photograph | 2.4 % | 15.8 s |
| Arabic, two columns / table (generated) | 2.8 % / 2.5 % | 4.8 s / 4.8 s |
| Older Arabic print, 4 pages imported as pictures | 7.1 %, 10.9 %, 22.8 %, 27.8 % | 8.8 to 15.3 s |
| Turkish: notice / report / novel | 1.6 % / 2.0 % / 1.1 % | 2.8 to 4.3 s |
| English: book / two columns with tables / two columns | 0.3 % / 2.5 % / 6.1 % | 3.8 to 5.8 s |
| Arabic, Turkish and English on one page (generated) | 0.2 % | 6.2 s |
| Mixed PDF, 6 pages | 0.3 % to 2.8 % a page | 41.3 s in all |

Memory in use by the app while reading: at most 542 MB.

- **Pictures and PDFs differ.** Three of the older Arabic pages were read again as pages of a PDF: 22.8 % became 10.4 %, 27.8 % became 22.5 %, and 10.9 % became 13.7 %. In the first of these, the picture had lost a whole table.
- **Very long pages fail.** A page as long as two A4 sheets had 1.2 % wrong characters, three sheets 9.7 %, five sheets **77.5 %**.
- **Corrections are kept.** A corrected word was found by the search in the text and in the library, was in the copied text, and was still there after reopening. The original reading stays available, and reading again asks before replacing a correction. The content of the shared text file was not checked.

## 3. PDF tools

Two files whose pages carry their own labels were used, so the order of the pages could be read back from each result.

| Tool | Checked result |
|---|---|
| Merge, 10 + 5 pages | 15 pages in the right order |
| Reorder, undo, redo | Page 1 moved to third place, the rest unchanged |
| Split `1-3,5,8-10` | Three files with exactly these pages; overlapping, reversed and missing pages are refused with a clear message |
| Rotate pages 2 and 4 | Only these two turned, 90 degrees clockwise |
| Extract 2, 4, 6 / delete 1, 5 | Exactly the expected pages |
| Compress, 6 scanned pages | 2.1 MB to 1.0 MB; the first two pages were looked at and are sharp |
| 200 pages, 208 MB | Opens and jumps to page 200; the app used up to 678 MB |
| Cancel on a 171 MB file | Stops; the app reports that nothing was saved |
| Protected, damaged and false PDF | Password asked, a wrong one refused, the right one opens; the other two are explained |

The test files in the phone's Download folder have the same SHA-256 before and after. The copies inside the app cannot be hashed from outside.

## 4. Assistant

Seen on the phone, with the six-page test PDF, through `https://doxora-assistant.onrender.com`:

1. **First attempt, 01:39: refused.** The access code saved then was not the one the server expected (401). The app said so clearly.
2. **After the code was changed on Render and in the app: passed.** The summary came within 8 s. Both questions were answered correctly within 13 s, each with the right page:

| Question | Answer | Page |
|---|---|---|
| Annual fee and first instalment of the middle stage (English) | 21,500 and 7,500: correct | 2: correct |
| Telephone of student affairs (Turkish) | 0212 555 01 11: correct | 3: correct |

An OCR error reaches the assistant: the page says "10%", OCR read "9610", and the summary repeated "9610".

## 5. Scanner: what is not confirmed

The owner reported a scan saved as `test_scan`. The check afterwards (01:49 to 01:51) did not find it:

- The library holds 115 documents: the 83 from before and the 32 made by this test. A search for `test_scan` gives none, the trash does not hold it, and no file with this name is in the phone's shared storage.
- Android's camera log shows one use of the camera by Doxora that night, at 01:38, when the camera was opened for this test without taking a picture.

So neither the saved file nor its quality could be checked. One scan made from inside Doxora and found again in Files closes this point.

## 6. Open problems

| No. | Problem | How to see it | Priority |
|---|---|---|---|
| F1 | Scan and save not confirmed with this build | Section 5 | **Before hand-in** |
| F2 | The app's source code is not on GitHub. At the time of the test 1 of 277 Dart files of `mobile/lib` was committed; since then everything is saved in a local commit on the development computer, not pushed | `git status` (ahead of `origin/main`) | **Before hand-in** |
| F3 | Secrets must stay out of the hand-in: `backend/.env`, and the four older APKs in `delivery/`, which contain an access code. Two old Git objects with the Gemini key were deleted after the test | Section 7 | **Before hand-in** |
| F4 | A number can be read wrongly on a clean page ("10%" as "9610") | Read page 2 of the test PDF | High: name it as a limit |
| F5 | The keyboard opens over the tab bar | Search in Files, open Settings, go back | Medium |
| F6 | Leaving the text editor with Cancel drops unsaved changes without asking | Edit a page, tap Cancel | Medium |
| F7 | A page longer than about three A4 sheets gives useless text, without a warning | Section 2 | Medium |
| F8 | The access code is shown in plain text in the server settings | Assistant, menu, server address | Medium |
| F9 | Older Arabic print and tables in pictures are read weakly | Section 2 | Low: known limit |
| F10 | New files get English endings ("Merged", "Rotated") in every language | Any PDF tool | Low |
| F11 | The APK is signed with the debug key | | Low for a hand-in; needed for Google Play |

## 7. Search for secrets

Searched for key patterns and for the real values in `backend/.env`, without printing any value:

| Place | Result |
|---|---|
| 2,152 project files that Git tracks or would add | None |
| Every commit of the project, and GitHub (private repository) | None |
| Final APK `5f9ee92d…` | None |
| `backend/.env` | Holds the real values; ignored by Git, never committed |
| Local Git objects `013985d841` and `0af04ddaa5` (17 December) | Old copies of `backend/.env.example`, into which the real Gemini key had been typed for a while, one also with an access code. **Deleted on 2026-12-28** with the owner's approval |
| Older APKs: `final-render`, `motion-upgrade`, `visual-upgrade`, `ocr-layout-2026-12-18` | Each contains the access code that is in `backend/.env` |

The two deleted objects were in no commit of the project and were never pushed. Six automatic snapshots that a Claude Code plugin had made in the local `.git` folder on 17 December refer to them; these snapshots are on no branch and now lack that one file.

An access code entered on the phone was also shown by mistake in the output of the test session. The owner has since changed the code on Render and in the app.

## 8. Not tested

- OCR on real photographs from the phone's camera.
- In the scanner: automatic capture, several pages, filters, retake, reorder, delete, and whether the original picture is kept.
- Sharing a file into another app, and saving a copy on the phone.
- In the assistant: more than 15 questions in one conversation, a start of the sleeping server, a lost connection, time-outs, corrected text, and a question in Arabic (not observed here).
- Using the app without a connection, TalkBack, large text on the phone, and any other phone.

Pictures: [Arabic](pictures/ocr_arabic.jpg), [Turkish](pictures/ocr_turkish.jpg), [English](pictures/ocr_english.jpg), [long page](pictures/ocr_long_page_fails.jpg), [rotated PDF](pictures/pdf_rotated.jpg), [protected PDF](pictures/pdf_protected.jpg), [summary](pictures/assistant_summary.jpg), [answers](pictures/assistant_answers.jpg).

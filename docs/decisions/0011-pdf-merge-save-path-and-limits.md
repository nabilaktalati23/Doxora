# 0011 PDF merge (P8-T4): how the result is saved, and the limits before a merge starts

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-10 |
| Register ID | D-42 |
| Phase | 8 (P8-T4) |
| Approval | Your message of 2026-12-10, approving the P8-T4 plan with six decisions (protected inputs through the existing password sheet with a notice before the merge; no duplicate document in the list; the Home shortcut waits for P8-T10; drag and drop with Move Up and Move Down; the name "<first file> - Merged"; at most 20 files and a check of space, memory and size before the merge). Your message of 2026-12-10 (second): `saveTo` instead of `encodePdf`; the proposed memory and space limits as initial limits (measured values recorded, adjustable later; no merge starts if the resources are not enough); resources read with Android `StatFs` (space) and `ActivityManager.MemoryInfo` (memory), never `StatFs` for RAM, and no fixed values that are not proven on the device; the password confirmation after all inputs are open and before the merge; the order of the selection in Files, reorderable by hand; no dependency, no change of the Android manifest or permissions, no `encodePdf` in the merge, no partial file, originals never changed, the limit of 20 files not raised, no Home shortcut (P8-T10) |

## Context

- Merging uses `pdfrx` 3.2.0 and `pdfrx_engine` 0.10.0 (ADR 0010): the pages of the open inputs are set on a new document (`PdfDocument.createNew`, then `pages =`), and the document is saved. The inputs must stay open until the save ends.
- `PdfDocument.encodePdf` collects the whole result in a `BytesBuilder` and copies it with `toBytes()`: its memory grows with the size of the result (read in `pdfrx_pdfium.dart` of `pdfrx_engine` 0.10.0).
- The same package has `PdfDocumentSaving.saveTo` with a cancellation token. The PDFium backend implements it (`PdfDocumentStreamingSaver`): it encodes into a temporary file (`Directory.systemTemp`), then hands the bytes to a callback in chunks of 64 KB. It is part of the approved package; PDFium and the vendored hook are not changed.
- The reference phone (TECNO CM5) has 7.5 GB of RAM and about 2.1 to 2.5 GB available with the usual background apps; Android's low-memory killer was seen killing background apps during the runs below.

## Spike (2026-12-10, TECNO CM5, Android 16)

An isolated release app outside the repository (`com.doxora.spike.merge_spike`, `pdfrx` 3.2.0 and `pdfrx_engine` 0.10.0, one process per scenario, memory read from `/proc/self`). It was installed for the runs and uninstalled afterwards; no file of the project was changed. Inputs: the test PDFs of P8-T3 (12 pages 23.7 MB, 50 pages 179.4 MB, 200 pages 217.9 MB). PSS in MB, peaks sampled every 120 ms.

| Scenario | Result |
|---|---|
| Process with nothing open | PSS 56 to 63 |
| Open the inputs (kept open) | 12 pages: PSS 92 (open 0.15 s); +50 pages: 268 (0.4 s); +200 pages: 471 (0.47 s). About one times the file size in PSS for these image-heavy files |
| `saveTo`, 12 + 50 pages | 62 pages, 203,092,313 bytes (the inputs add up to 203,092,248); 9.3 s; peak PSS **465** (RSS 574); temporary file and output each 194 MB at the peak; temporary file gone afterwards |
| `encodePdf`, the same | 1.3 s; peak PSS **993** (RSS 1,104): about 3.5 times the result on top of the open inputs; a background app was killed by the system during the run |
| `saveTo`, 12 + 50 + 200 pages | 262 pages, 420,943,514 bytes (the inputs add up to 420,942,716); 29.8 s (about 21 s of encoding into the temporary file with no callback, then about 8 s of delivery); peak PSS **877** (RSS 983); disk peak **802 MB** (temporary file 401 MB and output 401 MB); no file left; the output reopens with 262 pages |
| Cancel during encoding | the save stopped 77 ms after the request; no chunk written; no temporary file left |
| Cancel during delivery | stopped 190 ms after the request; the partly written output (3 MB) has to be removed by the caller; no temporary file left |
| A protected input (opened with its password) merged with an unprotected one | 15 pages; the output reopens with no password and is not encrypted |
| Resources | `/proc/meminfo` (`MemAvailable`) is readable by the app and `df -k <path>` runs in the app (exit 0), but the decision uses `StatFs` and `ActivityManager.MemoryInfo`. The temporary file is in `code_cache` on the same file system (`/data`) as the library |

Not shown by the spike: that the merged pages carry the right content (to be tested with labelled pages in the task), the behaviour with a full disk, a merge of inputs that share fonts or images (the result is then smaller than the sum), and how long the process keeps its native memory after the documents are closed (PSS was still about 880 MB right after closing; to be measured in the app).

## Options considered

| Option | Evidence | Verdict |
|---|---|---|
| A. `saveTo` into a temporary file in the run's work folder, then the runner's check and atomic keep | Peak PSS 465 and 877 MB for 203 and 421 MB of result in the spike; the same merge in Doxora peaked at 1,010 MB PSS (see "Measured in Doxora"); no leftover | **Chosen** (approved 2026-12-10, confirmed in the app) |
| B. `encodePdf` | 993 MB peak for a 203 MB result (measured); about 2 GB for 421 MB (extrapolated, not run), on a phone with 2.1 to 2.5 GB available | Rejected |
| C. Change PDFium or the vendored hook | Not needed: A is in the approved public API | Rejected |

## Decision

Merge with `saveTo`, never `encodePdf`. Before a merge starts, estimate from the inputs (the result is about the sum of their sizes, S): disk needed **2 x S plus 5 % and 50 MB** (temporary file and output), memory needed **2 x S plus 150 MB** against `ActivityManager.MemoryInfo.availMem` (the spike measured 2 x S + 60 MB of peak PSS: 466 against 465 and 900 against 877, with `MemAvailable`; the relation of `availMem` to `MemAvailable` on the phone is recorded during the task) and the free space from `StatFs` of the library's volume, both through one small Kotlin method channel (a change in `MainActivity.kt`, none in the manifest). `StatFs` is used for space only and `MemoryInfo` for memory only, at most 20 files. If either check fails the merge does not start, nothing is written, and the person is told what is missing (space to free, or fewer or smaller files). The thresholds are initial limits: the measured values are recorded in the task and the limits may be adjusted later with a new record. Progress: the opening of the inputs counts files; the encoding phase has no progress (about two thirds of the time), so the screen says so honestly; the delivery phase is measured against S.

## Measured in Doxora (2026-12-10, release build `d6954d77…d4e35`, TECNO CM5)

Files and method are in `docs/measurements/p8-t4/`.

| What | Result |
|---|---|
| 12 + 50 + 200 pages (421 MB, 262 pages) | About 19 s; assembling with no percentage until about 16 s, then writing about 3 s |
| Peak PSS | **1,010 MB** (RSS 1,112) against 227 MB before: +783 MB, under the 952 MB the check asks for |
| After the merge | PSS **230 MB at once**; about 25 minutes later 282 MB, idle |
| Disk | +752 MB at the peak (temporary file and output), +402 MB afterwards (the result), no leftover |
| Low-memory killer | Once in three big runs (23:32:21, the second in which the memory of the second run began to rise; the log cannot show the cause): four cached background processes (`smartmessage`, `store`, `appmanager`, `tech.palm.id`). None visible, none of Doxora |
| Cancel while assembling | The screen at once; the background work stopped after about 4 s; disk and PSS back to the level before |
| Cancel while writing | Not measured in Doxora (the press came after the work ended) |
| Refusals | 1.5 GiB + 1 KB: needed 3.1 GB, 2.7 GB available; 20 files of 1.2 GB: needed 2.5 GB, 2.4 GB available |
| Protected input | Asked for the password, wrong password said, the question about an unprotected result shown before anything was saved, the result opens with no password; no password in the app's lines of Logcat |
| Originals | Unchanged after the merges: importing a copy of each (the three big inputs, the protected file, A, B and C) added no document, because the importer compares the bytes and found them identical (the message "already in the library" was read for four of the seven; for the other three the unchanged count of 35 documents is the evidence) |

## Consequences

- A merge of N MB of inputs needs about 2 x N MB of free disk and about 2 x N MB of available memory; a 1 GB merge is refused on a phone with 2 GB available.
- Cancel: in the spike the save stopped 77 ms (encoding) and 190 ms (delivery) after the request. In Doxora the screen returns at once and the background work stopped about 4 seconds after a cancel in the assembling phase (assembling cannot be interrupted); a cancel in the writing phase was **not measured in Doxora**. The run's work folder is removed by the runner, so a partial output never reaches the library.
- A merge is not free of risk for the rest of the phone: a 421 MB merge takes the process to about 1 GB of PSS for about 15 seconds and the system may then kill cached background processes (it killed four in one of three big runs). The check protects against the merges that would need more than the phone has available, not against this.
- The process gave its native memory back at once after the merge in Doxora (230 MB against 227 MB before), unlike the spike process (about 880 MB right after closing). The trigger to revisit stays: if PSS stays above 600 MB five minutes after a merge of the test set, look at running the merge in a short-lived isolate.
- The thresholds (2 x S) are measured on image-heavy files only. Text-only PDFs were not measured; they are expected to be lighter, which is not shown.
- On this phone, with the apps open at the time, the check refused a merge whose inputs added up to 1.2 GB (it needed 2.5 GB and 2.4 GB were available). The headroom the check uses (`availMem` minus the system threshold) was 0.6 to 0.9 GB lower than `MemAvailable`. The limits stay as they are; changing them needs a new record.

## Follow-up in the roadmap

- Register entry D-42 (decisions of 2026-12-10); D-43 (TalkBack of the viewer deferred to P11-T6).
- P8-T4 plan, tests and acceptance criteria as in the final plan sent to you.
- No dependency added (section 14 unchanged).

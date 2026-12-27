# 0012 PDF split (P8-T5): modes, names, all-or-nothing, undo, and the limits

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-11 |
| Register ID | D-44 |
| Phase | 8 (P8-T5) |
| Approval | Your messages of 2026-12-11: the ten decisions (below), then "I approve the four decisions of P8-T5 and the proposed resource limits, including the growth warning, the `page_007` form and the group delete with Undo" |

## Context

- P8-T4 built the shared parts a tool needs: `PdfToolRunner` (inputs only read, results written into a work folder, checked, kept all or none, no partial file), `ToolRunController` (progress, Cancel, password, the question about an unprotected result, Retry), `PdfPageAssembler` with PDFium `saveTo` (ADR 0011), the opener with passwords, and the resource check (`StatFs`, `ActivityManager.MemoryInfo`).
- `PdfPageAssembler.save` joins all the pages of all its sources; split needs a chosen list of pages of one source, saved once per output.
- Each output carries what its pages use. Pages that share a font or a picture each get a copy, so the outputs can add up to more than the source (measured below).

## Your decisions of 2026-12-11

1. **Two modes.** Split by ranges (one file per range) and Every page (one PDF per page).
2. **Entering ranges.** `1-3,5,8-12` is accepted, with Arabic-Indic and Western digits. Ranges that overlap, repeat, are empty or fall outside the page count are **refused**, with the reason said.
3. **Names.** The name of the original file with a sequential suffix such as `_part_001`; in Every page the number of the original page. A name that is already taken gets an automatic suffix and nothing existing is replaced. (Proposed wording: `<name>_part_001` for ranges, `<name>_page_007` for Every page; digits padded to the width of the count, at least 3.)
4. **Protected files.** The existing password sheet; the password is not stored or logged; a clear notice, before anything is saved, that the resulting files are not protected.
5. **The original** is never changed or replaced.
6. **All or nothing.** If any part fails or the run is cancelled, none of the outputs is kept; only the temporary files the run made are cleaned.
7. **Undo.** All the outputs of a run can be restored if the person deletes them, with the delete and restore that exist (the soft delete and `restore` of the library). Proposed shape: the result screen offers to delete all the outputs, with Undo that restores all of them at once. Deleting one output later in Files keeps the existing single-document Undo; there is no group record, so no "restore the whole run" from Files.
8. **Resources.** A spike on the TECNO CM5 first: the 200-page file in Every page; PSS, time and space measured; realistic limits then set. No repeated or heavy measurements without need.
9. **Reuse** `PdfToolRunner`, `ToolRunController`, `PdfPageAssembler` and PDFium as far as possible, without duplicating code and without changing the behaviour of Merge or the viewer.
10. **No new dependency and no new Android permission.**

## Spike (2026-12-11, TECNO CM5)

An isolated release app outside the repository, as for ADR 0011; files and method in `docs/measurements/p8-t5/`. For every part: a new document, its pages set from the one open source, `saveTo` into a file, dispose; at the end every output is reopened and its page count compared with the plan.

| Scenario | Outputs | Time | Sum of the outputs against the source | PSS |
|---|---|---|---|---|
| Every page, 200 pages of images (218 MB) | 200 | **13.0 s** (56 ms median) | 217.94 MB against 217.85 MB (+0.04 %) | 284 after opening, 285 after the 200th output (flat) |
| Every page, 50 pages of images (179 MB) | 50 | 10.1 s (211 ms median) | +0.01 % | 247 to 254 |
| Every page, 12 pages of images (24 MB) | 12 | 1.2 s | +0.02 % | 94 to 105 |
| Every page, 50 pages (0.8 MB) | 50 | 0.6 s | +2.7 % | 69 to 82 |
| Every page, 6 pages of text with embedded fonts (67 KB) | 6 | 0.16 s | **x 2.8** (189 KB) | 69 to 76 |
| Every page, worst case: 200 pages sharing one 3 MB picture (3.07 MB) | 200 | **65.8 s** (332 ms median) | **x 196** (600 MB) | 74 to 91 |
| 20 ranges of 10 pages, 200-page file | 20 | 13.6 s | +0.004 % | 274 to 291 |
| Cancel between outputs (200-page file, at 4 s, 47 done) | | stopped **47 ms** after the request | | no temporary file left |

Every output of every run reopened with the right number of pages. The temporary space of a save was 1 MB (3 MB for the 3 MB outputs) and went back to 0. After the source was disposed the process gave its native memory back within about 3 seconds (PSS 285 to 114 MB).

## Options considered

| Option | Evidence | Verdict |
|---|---|---|
| A. One source opened once; each part saved with `saveTo` into the work folder; the runner checks and keeps all the outputs or none | The spike: flat memory over 200 outputs, 13 s for the 200-page file, cancel in 47 ms, no leftover | **Chosen** (approved 2026-12-11) |
| B. Open the source again for every part | Costs the open of the source (0.47 s for the 218 MB file) 200 times for nothing | Rejected |
| C. Put several parts in one `PdfDocument` and save it once | Not what the modes need (one file per part); no saving | Rejected |
| D. Check only the free space before the run, as for merge | Cannot see the growth: a 3 MB file would make 600 MB | Rejected: a guard while the outputs are made is added |

## Decision (approved limits)

Split with option A. Reuse of the shared parts as in decision 9; the assembler gains `savePages` (a chosen list of pages of one source), added beside `save`, which keeps its behaviour. The limits:

1. **Memory before the run: available memory (`MemoryInfo`, above the system threshold) at least S + 150 MB**, S the size of the source. Measured: the open source costs about its own size (221 MB for 218 MB), the outputs add a few MB, and nothing builds up.
2. **Space before the run: free space (`StatFs`) at least 1.1 x S + 50 MB.** The outputs of a split are made in the work folder and renamed into the library on the same volume, so the peak is the outputs plus one temporary file, not twice.
3. **A guard while the outputs are made.** After the third output, then after every fifth, and after any output larger than 20 MB, the free space is read again and the sum of the outputs is projected (the average so far times the number of outputs); if the free space is below the projected remaining size x 1.1 + 50 MB the run stops with "not enough space" (the needed and the available shown) and keeps nothing.
4. **A growth warning (approved).** If the projection says the outputs will be more than 5 x S and more than 100 MB, the person is asked before the run goes on, with the projected size, using the question mechanism of the runner.
5. **At most 200 outputs per run** (what was measured). Every page on a document of more than 200 pages is refused with the advice to use ranges; so are more than 200 ranges. A higher limit needs a new measurement and a new record.
6. **Every output is reopened and its page count checked** before the outputs are kept (0.4 s for 200 outputs in the spike).
7. **Progress is determinate** ("part i of N"); Cancel is looked at between outputs and inside each save, and the screen returns at once; a cancel or a failure keeps nothing.

## Consequences

- A split of a scan takes about the time of its size (17 to 18 MB per second of output, plus 10 to 60 ms per output): the 200-page, 218 MB file in about 13 s, and the memory of the source only.
- A document whose pages share large resources is slow (9 MB per second of output) and large (the worst case, x 196). The guard stops it before the disk fills and the warning (if approved) lets the person decide first. A document of ordinary text may grow x 2 to x 3 and is small.
- The limit of 200 outputs is a measured limit and not a design limit.
- Not measured, and stated as such: more than 200 outputs, the keep step of the runner with hundreds of documents, a protected source, a disk that fills during the run, and the text-only documents of many pages.
- Deleting the outputs moves them to the trash; the trash cannot be emptied until Phase 10, so the space does not come back at once. Undo does not change this.

## Follow-up in the roadmap

- Register entry D-44 (DECIDED 2026-12-11).
- P8-T5 plan, tests and acceptance criteria in the final plan sent to you.
- No dependency added (section 14 unchanged).

## Implementation status (2026-12-11)

Implemented as approved: `SplitLimits`, `SplitResourceCheck` and `SplitSpaceGuard` (domain), `PdfSplitOperation` (reads the resources, opens the source with the shared password loop, plans the parts, asks for the unprotected notice, saves each part with `savePages`, reopens it, runs the guard), `PdfToolRunner.discard/restore` and `ToolRunController.discardResult/restoreResult` (one transaction each), and the split screen with the entries in Files (the row menu and the selection menu, one PDF) and Tools. Tested with fakes on the PC (parser, plan, names, limits, guard, the tool run by the real runner on a real library, the screen in three languages at double text size). **Not yet measured in Doxora on the TECNO CM5**: the 200-page Every page run, memory, a space guard stop, Cancel and Undo; the spike figures above are from the isolated app.

**2026-12-12: approved by you after your tests on the TECNO CM5; P8-T5 is Done.** The device measurements in this record remain those of the isolated spike; the figures from your own tests are yours and are not copied here.

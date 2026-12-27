# P8-T5 (PDF split): spike on the TECNO CM5

Taken on 2026-12-11 on the reference phone (TECNO CM5, Android 16, 7.5 GB RAM, 148 GB free, 3.2 GB of memory available at the start). An isolated release app outside the project (`com.doxora.spike.merge_spike`, `pdfrx` 3.2.0 and `pdfrx_engine` 0.10.0, one process per scenario, memory read from `/proc/self`), installed for the runs and uninstalled afterwards. Nothing in Doxora was changed. The five source files were copied from `pdf_gate` into the spike's own folder (the originals were not touched; their hashes are the same as at the start of the sessions) and the copies were removed with the app.

The spike does what the tool will do: open the source once; for every part make a new document (`PdfDocument.createNew`), set its pages from the source, save it with `saveTo` into a file, dispose it; then reopen every output and compare its page count with the plan.

## Files here

| File | What it is |
|---|---|
| `tools/spike_split_main.dart.txt` | The spike app (the scenarios `s_*` are new; the `m_*` ones are the merge spike of P8-T4) |
| `tools/patch_spike_split.py` | The patch that added the split scenarios to the merge spike |
| `tools/mkshared.py` | The generator of the worst-case file: 200 pages that all draw one 3 MB picture |

The raw lines of the runs were read live from Logcat and not saved; the figures are in the tables below. The runner of P8-T4 (`../p8-t4/tools/spike_run.sh`) was used.

## Results (PSS in MB; times in the spike process)

| Scenario | Source | Outputs | Time | Median per output | Sum of the outputs | Against the source | PSS: open, end of loop |
|---|---|---|---|---|---|---|---|
| Every page, 200 pages of images (`d_pages200`) | 217,850,468 | 200 | **12.97 s** | 56 ms (p95 112, max 120) | 217,938,800 | +0.04 % | 284, 285 (flat; peak 289) |
| Every page, 50 pages of images (`c_big50`) | 179,415,817 | 50 | 10.06 s | 211 ms (p95 269, max 313) | 179,437,900 | +0.01 % | 247, 254 |
| Every page, 12 pages of images (`b_scan12`) | 23,676,431 | 12 | 1.18 s | 103 ms | 23,681,316 | +0.02 % | 94, 105 |
| Every page, 50 pages (`a_fifty_small`) | 803,550 | 50 | 0.61 s | 10 ms | 825,346 | +2.7 % | 69, 82 |
| Every page, 6 pages of text with embedded fonts (`e_text_tr_ar`) | 66,927 | 6 | 0.16 s | 15 ms | 188,798 | **x 2.8** | 69, 76 |
| Every page, worst case: 200 pages sharing one 3 MB picture | 3,066,996 | 200 | **65.8 s** | 332 ms (p95 375, max 407) | **600,396,812** | **x 196** | 74, 86 (peak 91) |
| 20 ranges of 10 pages on `d_pages200` | 217,850,468 | 20 | 13.6 s | 702 ms | 217,858,840 | +0.004 % | 274, 291 |

- Every output of every run was reopened and had the pages it should (0 bad of 200 + 50 + 12 + 50 + 6 + 200 + 20); reopening all 200 outputs of the 200-page file took 0.40 s (1.24 s for the 600 MB ones).
- **The memory does not build up over the outputs:** with the 200-page file PSS was 284 MB after opening and 285 MB after the 200th output. The cost is the cost of the open source, about its own size (284 - 63 = 221 MB for 218 MB), and a few MB more. The temporary space of the save was 1 MB (3 MB for the 3 MB outputs) and always went back to 0.
- After the source was disposed the process gave its native memory back within about 3 seconds (PSS 285 to 114 MB for the 200-page file).
- **Cancel between outputs** (Every page on 200 pages, cancel requested at 4.0 s, 47 outputs done): the loop stopped **47 ms** after the request, and no temporary file was left (the 47 outputs of the spike are the spike's own and were deleted with it; in Doxora the runner would remove them).
- The speed is about 17 to 18 MB/s of output for image pages (200-page file, 50-page file) and about 9 MB/s for the 3 MB outputs; every output also costs about 10 to 60 ms of its own.

## What it shows

- Scans and pages with their own pictures split with no growth, quickly, and in the memory of the open source.
- **The size of the outputs is the open question for the disk.** A document whose pages share a font or a picture gets one copy of it in every output: x 2.8 on a small text file, x 196 on the worst case. The sum of the outputs cannot be known before the work; it can be projected after the first few outputs.
- The number of outputs itself is not a problem for the time at the sizes tried (200 outputs, 13 s), nor for the memory.
- Not measured: more than 200 outputs; the keep step of the runner with hundreds of documents (renames and records); the screen's list of results; a protected source; a disk that fills during the run.

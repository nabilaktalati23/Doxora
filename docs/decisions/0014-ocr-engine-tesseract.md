# 0014 On-device OCR: Tesseract, bundled languages, and the Arabic beta

| Field | Value |
|---|---|
| Status | **accepted for implementation, pending your review of the Phase 9 results** |
| Date | 2026-12-14 |
| Register ID | D-13 (engine and gate G-OCR), D-14 (language packs) |
| Phase | 9 |
| Approval | Language setting: your message of 2026-12-14 (final decision, point 3 of the decision below). Engine and gate G-OCR: your message of 2026-12-14 ("the approved engine", "no AI, LLM or cloud service", "OCR fully offline") was read as approval of the Tesseract recommendation of `spikes/ocr_compare/RESULTS.md` and as the answer to gate G-OCR: Arabic ships on the device, labelled beta. If that reading is wrong, this record must be changed |

## Context

- The spike (`spikes/ocr_compare/RESULTS.md`, TECNO CM5, 23 generated pages) compared Tesseract 5.5.1 (Tesseract4Android 4.9.0) with PP-OCRv5 on ONNX Runtime. Tesseract was more accurate on Arabic with its `best` model (7.6 to 8.0 % on clean pages against 9.7 %), better on Turkish letters, mixed text and Latin runs, 3 to 4 times faster, smaller and gave words and direction. No engine met the proposed Arabic thresholds (5 % clean, 12 % noisy).
- Version 1.0 has no `INTERNET` permission, and you excluded cloud services, so the server OCR of Phase 12 is not an option for this delivery.
- Tesseract4Android is not published on Maven Central (the build failed to resolve it); the spike took it from JitPack.

## Options considered

| Option | Evidence | Verdict |
|---|---|---|
| Tesseract 5.5.1, Arabic `best`, Turkish and English `fast`, bundled in the APK | Spike and the device check of 2026-12-14 (`docs/measurements/p9-ocr/`) | **Chosen** |
| PaddleOCR (ONNX) | Spike: worse on Arabic digits and Latin, 37.5 MB, 4.7 to 6.4 s a page, needs its own pipeline | Rejected |
| Online OCR (Phase 12) | Needs `INTERNET` and consent UX | Not used (your instruction) |
| Language packs downloaded or delivered by Play | Needs the network or a Play asset-pack module | Not used: all three languages are bundled (about 21 MB raw) |

## Decision

1. The engine is Tesseract through `OcrChannel.kt`, behind the `OcrEngine` interface (`core/ocr/`). The AAR is kept in `mobile/android/app/libs/` with its SHA-256 (`bce5d641…2cb2a`, in `libs/SHA256SUMS`) and loaded with `files(...)`, so the build needs no extra repository.
2. Arabic, Turkish and English models are in the APK assets (`ara` best 12.6 MB, `tur` fast 4.6 MB, `eng` fast 4.1 MB). They are copied once per install to the app's private folder.
3. The person chooses the languages (one to three, remembered); the interface language only sets the first suggestion. Arabic shows a beta note. **Language setting decided by you on 2026-12-14:** with an Arabic interface the first suggestion stays **Arabic + English**, and **Arabic alone stays available** as a manual choice (the chips) for documents that are pure Arabic text. Reasons: Arabic alone is better on some clean Arabic pages, Arabic + English is clearly better on mixed pages, and real documents often hold numbers, codes, links and Latin names. English only for an English interface and Turkish + English for a Turkish one are unchanged. No code was changed for this decision.
4. Text is stored per page in `ocr_pages` (database version 3) in one transaction per document; nothing is kept from a cancelled or failed read.
5. Search folds case, Turkish `İ ı`, accents, Arabic marks, tatweel and alef/yeh variants, with an AND over the words and a SQL `contains` (no FTS5 index).

## Consequences

- The APK grows by about 37 MB (31.6 to 68.3 MB). The AAR also carries `armeabi-v7a` and `x86_64` libraries that an arm64 phone never loads (about 5 to 7 MB); `abiFilters` would remove them.
- Arabic accuracy is as measured, not as proposed. Combining Arabic with English or Turkish makes Tesseract read some Arabic words as Latin letters.
- `stop()` of Tesseract does not abort a page quickly, so the app does not wait for it: a cancel answers at once (measured 2 ms, and the screen is back within a second), the page being read ends on its own, its result is thrown away, and a new read waits behind it (up to one page of delay).
- Arabic alone and Arabic + English trade accuracy: neither wins on every page (see the roadmap, update of 2026-12-14, and `docs/measurements/p9-ocr/lang_compare_table.md`). Arabic alone loses numbers, codes and Latin words; Arabic + English keeps them but turns some Arabic words into Latin letters and is about a third slower. The first suggestion for an Arabic interface (Arabic + English) stays as decided on 2026-12-14; Arabic alone remains a manual choice.
- Revisit if real pages (kept in `spikes/ocr_compare/_real/`, still empty) give a much worse Arabic figure, or if the cancel time or the Latin-in-Arabic errors are not acceptable.

## Follow-up in the roadmap

- D-13 and D-14 marked DECIDED with a link to this file; gate G-OCR implemented as the labelled beta.
- Phase 9 results are in the verification record of the roadmap.
- Dependency: `tesseract4android` 4.9.0 (vendored AAR). No Dart dependency was added.

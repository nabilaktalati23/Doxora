# 0017 OCR quality: reading settings, page layout analysis, and the stored correction

| Field | Value |
|---|---|
| Status | **implemented and tested on the computer; waiting for the device test and your review** |
| Date | 2026-12-18 |
| Register ID | none (follows from record 0014) |
| Phase | 9 (P9B, quality and layout) |
| Approval | Your request of 2026-12-18 (OCR quality and layout). No dependency was added; the database change is additive. Nothing is committed |

## Context

The doctor's remark after trying the app: the text was found but not organised. The audit
(see `docs/measurements/p9b-ocr-layout/README.md`) found:

- The engine was given no resolution, so it assumed 70 dpi.
- Its row-noise filter dropped whole lines of Arabic pages (a title, the last line of a
  paragraph, a bullet) while the same lines are in the picture.
- A lone page number at the foot of a page was never read.
- The app kept only the flat text: no place of any word, so no structure could be worked
  out afterwards, and no correction was possible.

## Decision

1. **Reading settings** (only when the app asks for `layout`; the measurement tool of
   earlier phases is unchanged): `user_defined_dpi = 200`, `textord_noise_rejrows = 0`,
   page mode 3. The engine also returns its hOCR (the place of every word) and a **second
   reading of the foot of the page** (last 12 %, as one block), merged only where the first
   reading found nothing (`MarginPass`). Both settings are set on every page, so a page read
   for a measurement does not inherit them.
2. **Layout analysis in pure Dart, offline** (`core/ocr/hocr_parser.dart`,
   `layout_analyzer.dart`): headers, footers and page numbers; tables; reading order by
   recursive cuts (right to left for Arabic columns); headings by size (Arabic size is taken
   from the height of the words, not the engine's estimate, which jumps), lists, paragraphs
   by the measured line spacing; the order of mixed Arabic and Latin lines from where the
   words stand; the tilt of a photographed page undone in the boxes only. It never changes
   or drops a word (tested).
3. **Three things are stored apart** in `ocr_pages` (database **4**, two nullable columns,
   additive migration; no row is rewritten): `content` (the text as the engine read it, never
   changed after the read), `layout` (compact JSON of the words and their boxes, from which
   the organised text is worked out again whenever it is shown, so a better analysis later
   improves old pages without a new read), `edited_text` (the person's correction, null
   until they correct a page). The search follows the correction (`normalized_text` is made
   from the edited text, and from the text as read again when the correction is removed).
4. **The screen** shows each page *organised* or *original* (a switch), organised being the
   default; a page can be corrected by hand and restored; copy follows what is shown; the
   text file exports the organised text (header, footer and page number left out), and a
   second action exports the original text; in a file of several pages every page starts with
   a `--- Page N ---` line, which keeps the link between the text and its page. A page read before this phase has no layout: it
   is shown as paragraphs with a note, and reading it again organises it.

## Added later (final stage, 2026-12-27)

What changed after 2026-12-18, each because of a fault measured on real pages
(`docs/measurements/p9b-ocr-layout/real/README.md`):

1. **Second Arabic reading** (`latin_fix.dart`). With Arabic and English chosen together the
   engine turns Arabic words into Latin letters, so a page with such doubts is read again with
   Latin letters forbidden. The two readings are now matched line by line; they were matched
   by place, which mixed and repeated the words of neighbouring rows.
2. **Picture sent to the engine.** The resolution is told only for PDF pages. PDF pages are
   drawn at 200 dpi, with a long side of 1,640 to 2,600 pixels: small pages read badly
   (18.8 % at 1,087 pixels, 13.5 % at 200 dpi), and very long pages were refused by the native
   side, so they could not be read at all. A page turned by 1 to 10 degrees is straightened.
3. **Layout.** Paragraphs are also told by the indent of their first line and by a larger step
   after a short last line; a centred line over a paragraph is a heading (`المادة 142`); an Arabic
   line of running text is not made a heading by its measured height; text printed up the side
   of the page, and tall marks from the edge of a photograph, come after the page instead of
   mixing its lines; a table no longer loses a piece of a line that stands above its row.
4. **One text everywhere.** The search, the snippet in Files and the assistant use the text the
   person sees: the correction, else the organised text. Before, they used the text as read.
5. **Reading again asks first** when a page was corrected by hand, because it replaces the
   correction.

## Options not taken

| Option | Why not |
|---|---|
| Store only the organised text | The original result could be lost, and a better analysis later could not be applied |
| Image filters (denoise, contrast, deskew of the picture) | No measured gain, and a filter can erase the dots and marks of Arabic letters; the tilt is undone in the layout instead |
| Sparse page mode for the whole page | Better organised text on Latin pages but unreadable raw text and no gain on Arabic; the idea survived as the foot strip |
| Sauvola / Otsu thresholding of the engine | Worse on photos (measured) |
| A library for layout or tables | Not needed; no new dependency |

## Consequences

- Migration impact studied: version 3 files keep every row and its text (tested with a real
  version 3 file and the schema snapshots of versions 1, 2, 3 and 4). A database written by
  a newer app is still refused. The layout of a page is small: 2.2 to 5.1 KB of JSON (median 3.2 KB) on the 13 study pages, so a 50-page document adds roughly 150 KB.
- Reading again replaces the pages of that document, **including a correction**; the app asks
  first when there is one (2026-12-27).
- The foot strip adds one small recognition per page; its time on the phone is measured in
  the device test, not assumed.
- Known limits (measured, in the report): Arabic on tilted, shadowed photographs stays weak
  (13 % CER on the study set); paragraphs are sometimes split; page numbers on photos are
  found on 6 of 13 pages.

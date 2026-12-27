# P9B: OCR quality and document layout (2026-12-18)

> **Later results:** `real/README.md` (2026-12-27) measures 22 real pages and repeats this
> generated corpus with the final code. This page is kept as the record of 2026-12-18; two of
> its statements changed since: the resolution is told to the engine only for PDF pages, and
> pages turned by 1 to 10 degrees are now straightened.

What was measured, how, what it showed, and what it does **not** show. Nothing here is
an assumed figure: every number is the output of the commands below, kept in `raw/`.

## What these numbers are, and are not

- They were measured **on this computer**, not on the phone. The reader is the same
  Tesseract 5.5.0 (the app uses 5.5.1 through Tesseract4Android 4.9.0) with the **same
  language files the app bundles** (`ara` best, `tur` and `eng` fast), run in Docker
  (`spikes/ocr_compare/tool/layout_run.*`).
- The pages are a **generated corpus of 13 pages** (`spikes/ocr_compare/corpus_src/structured.py`),
  drawn by a browser at 200 dpi, with exact ground truth for the text, the reading
  order and the kind of every block (heading, paragraph, list, table, header, footer,
  page number). 8 pages are Arabic or Arabic with English (one of them a 3-page school
  guide), 2 Turkish, 3 English, 1 of the Arabic-set mixes all three languages.
- A second set, **"phone photo"**, is the same 13 pages degraded by
  `spikes/ocr_compare/tool/degrade.dart` (tilt of up to 2.5 degrees, uneven light and
  shadow, noise, blur, JPEG).
- Passing the software tests proves nothing about accuracy. These numbers do not
  replace a test on the phone with **your real documents**, which is still to do, and a
  generated page is easier than a crumpled receipt. Treat them as a comparison between
  the settings, not as the accuracy you will see.
- The 13 pages were used both to choose the settings and to report the result (there
  was no separate held-out set). With so few pages, differences of a point or two are
  not meaningful; the large ones are.

## How the numbers are made

`mobile/tool/ocr_layout_eval.dart` compares each result with the truth:

| Measure | Meaning |
|---|---|
| CER, WER | Character and word error rate on text with spacing and line breaks folded away (a different line break is not an error) |
| missing, extra | Share of the real words absent from the result; share of the result's words that are not on the page (invented, doubled, noise) |
| order | Of the blocks that could be found in the result, the share of pairs in the right order (and how many could be found) |
| structure | Recall and precision of each kind of block, matched by their text |

"Raw" is the text of the engine (what the app showed until now); "organised" is the text
after the layout analysis (`lib/core/ocr`), with the header, footer and page number
included so that it is compared with the whole page.

## What was tried, and kept or dropped

Mean CER of the 13 clean pages (raw text of the engine unless said), `raw/` for the rest:

| Setting | Raw CER | Kept? |
|---|---|---|
| Before: automatic page analysis (psm 3), resolution not given | 14.5 % | (the baseline) |
| Tell the engine the resolution, 200 dpi (`user_defined_dpi`) | 11.3 % | **Yes** (without it the engine assumes 70 dpi) |
| ... and switch off the engine's row-noise filter (`textord_noise_rejrows=0`) | **6.9 %** | **Yes.** Cause of the lost Arabic lines found by looking at the hOCR: with the filter on, the engine dropped whole lines (a title, the last line of a paragraph, a bullet) of 8 Arabic pages; Turkish and English are unchanged |
| Keep inter-word spaces (`preserve_interword_spaces=1`) | worse (15.4 %) | No |
| Page mode 4 (columns), 6 (one block) | 23.0 %, 30.1 % | No |
| Sparse mode 11 or 12 on the whole page | raw 21 % but organised 3.9 % | No: raw text is unreadable (lines in scattered order); it was the idea of the second pass that survived, see below |
| Otsu thresholding of the engine (`thresholding_method=1`) on photos | 55 % (broken) | No |
| Sauvola thresholding (`thresholding_method=2`) | clean raw 5.7 % (a little better than 6.9 %), but the Turkish pages came out at 33 % once organised, and photos 16.6 % against 12.6 % | No |
| A second reading of the **foot strip** (last 12 %) as a block, merged where the first pass found nothing | page numbers found: 8 of 13 -> **13 of 13** on clean pages | **Yes** |

On the phone the app already flattens the background of unevenly lit pages
(`bgnorm`, P9 measurement: Arabic photo CER 66 % -> 31 %); that is unchanged. **Not
isolated as separate experiments in this phase:** explicit deskew, contrast stretching
and denoising of the picture. The engine copes with the 2.5 degree tilt of the photo set
by itself, and a filter that changes pixels can erase thin Arabic marks (the dots, the
diacritics), so none was added without a measured gain. The tilt is instead undone **in
the layout analysis** (only the boxes, never the picture or the text).

## Results

Final settings against the previous behaviour, mean over the pages of each language group
(per page in `raw/*.txt`):

### Clean pages

| Group | Raw CER before | Organised CER now | WER before -> now | Missing words now |
|---|---|---|---|---|
| Arabic and Arabic+English (8 pages) | 23.2 % | **4.3 %** | 30.3 -> 10.9 % | 9.9 % |
| Turkish (2) | 0.5 % | **0.0 %** | 1.7 -> 0.0 % | 0.0 % |
| English (3) | 0.8 % | **0.2 %** | 2.7 -> 1.1 % | 1.1 % |
| All 13 | 14.5 % | **2.7 %** | 19.5 -> 7.0 % | 6.3 % |

Duplicated/invented words ("extra") stay at 6.8 % overall, mostly Arabic words the engine
misread (they count as an extra word and a missing one). Reading order: 91.2 % -> 93.3 %
of block pairs in the right order (the remaining errors are in the 3-page school guide,
see below).

### Phone-photo variants

| Group | Raw CER before | Organised CER now | WER before -> now |
|---|---|---|---|
| Arabic and Arabic+English (8) | 19.8 % | **13.0 %** | 31.1 -> 24.7 % |
| Turkish (2) | 8.2 % | **1.5 %** | 10.4 -> 2.9 % |
| English (3) | 1.1 % | 0.9 % | 3.7 -> 2.9 % |
| All 13 | 13.7 % | **8.4 %** | 21.6 -> 16.3 % |

**Arabic on a tilted, shadowed photo stays weak** (13 %): one page, the finance table
`s_ar_table` with a large Arabic title, reads at 42 % even now, and Arabic words are
still turned into Latin letters or other Arabic words (see `errors.md`). This is the
limit of the Arabic model, not something the layout work removes.

### Structure of the organised text (matched by text)

| Kind | Clean: recall / precision | Photo: recall / precision |
|---|---|---|
| Heading | 97 % / 91 % | 97 % / 77 % |
| Paragraph | 97 % / 80 % | 83 % / 50 % |
| List | 100 % / 100 % | 83 % / 71 % |
| Table | 100 % / 100 % (cells right: 97 of 100) | 67 % / 100 % |
| Header | 100 % / 100 % | 88 % / 78 % |
| Footer | 88 % / 100 % | 63 % / 83 % |
| Page number | 100 % / 100 % | 46 % / 75 % |
| Heading level right | 26 of 30 | 26 of 30 |

Before this phase none of these existed: the app showed the text of the engine as
paragraphs.

## Known errors and limits (measured)

- **Arabic photos**: see above. Arabic with English (the first suggestion for an Arabic
  interface) still sometimes turns Arabic words into Latin letters.
- **Page numbers on photos** are found on 6 of 13 pages: the strip pass reads the foot of
  a tilted page in a cut that may also cut the number.
- **Paragraph precision** (clean 80 %, photo 50 %) is the weakest structure number: a
  paragraph is sometimes split into two. No words are lost by this: `LayoutAnalyzer` never
  changes or drops a word (a test checks it).
- **Reading order of the 3-page school guide** scores 76 to 81 % of the block pairs in the
  right order on its three pages. The text is complete. Part of this is probably the
  measure itself: the header of these pages repeats words of their title, so the blocks
  are hard to find by their text. Not investigated further.
- **A numbered section title the same size as the text** is recognised only when it is
  larger, short, on a line of its own and not ending like a sentence.
- The corpus is generated, English/Turkish/Arabic fonts are the browser's; handwriting,
  stamps, crumpled paper and real mobile photographs are **not covered**.
- Speed was not measured here. The second reading adds one small block to every page
  (the last 12 %); its cost on the phone is part of the device test.

## Files

- `raw/clean_before.txt`, `raw/clean_after.txt`, `raw/photo_before.txt`, `raw/photo_after.txt`:
  the full per-page output of the evaluation tool (the `after` files list, for each page,
  the elements found beside the true ones).
- `examples.md`: four real pages, the truth, the text the app showed before and the
  organised text now (Arabic, Arabic with English, Turkish, an Arabic photo).
- `errors.md`: every line of the truth not found exactly in the organised text, with the
  closest line the engine gave, by language.
- `organised_clean/`, `organised_photo/`: the organised text of each page.

## Repeat

```
# the corpus (once)             python spikes/ocr_compare/corpus_src/structured.py <out>
# read it (Docker, Tesseract)   spikes/ocr_compare/tool/layout_run.ps1 ... --dpi 200 -c textord_noise_rejrows=0
# the foot strip                spikes/ocr_compare/tool/strip.dart then layout_run.ps1 ... --psm 6
# measure                       dart run tool/ocr_layout_eval.dart --truth <truth> --ocr <ocr> --strips <strips>
```

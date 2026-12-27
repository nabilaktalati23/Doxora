# OCR on real pages (measured 2026-12-27)

The other report in this folder (`../README.md`) measures a **generated** corpus. This one
measures **real printed pages**. The two are never averaged together.

**In short:** clear Turkish and English print reads well (about 0.3 to 4 % of the characters
wrong). Clear modern Arabic print reads at about 2 %. Old Arabic print (5 to 30 %), Arabic
tables and typewritten pages stay weak and must be checked by a person. Nothing here was
measured on the phone.

## The pages

22 pages from Wikisource, compared with a transcription that was corrected by hand against
the picture of each page.

| Set | Pages | Used to choose rules? |
|---|---|---|
| Development (`r_`) | 5 Arabic (three old books), 5 Turkish (a report, a novel, a poster, a typewritten letter), 4 English (two-column manual with tables, two books) | Yes |
| Held-out (`h_`) | 2 pages of a Moroccan law, an Arabic and an English page of a Jordanian thesis, 3 pages of a 1955 report with tables, 1 page of a history book | Not for the recognition settings. Their layout faults were seen, and the heading rule of 2026-12-27 was written with these pages in view, so their **structure** figures are not independent |

"Photo" is the same page turned by 1.4 to 2.6 degrees with uneven light, blur, noise and
JPEG loss, made by `spikes/ocr_compare/tool/degrade_real.dart`. **It is a simulation: no
real phone photograph was measured.** An earlier version of that program painted every
shade lighter than middle grey as paper and rubbed out thin letters; it was corrected
before these figures (with it, the mean was 21.1 %, not 11.4 %).

The engine is Tesseract 5.5.0 on this computer, with the language files of the app and the
app's steps (size, straightening, flattening, foot strip, second Arabic reading) repeated by
`spikes/ocr_compare/tool/run_set.py`. "Before" and "after" use the **same readings**: only
the app's own code differs (the state of 2026-12-18 and that of 2026-12-27).

## Characters wrong (CER), lower is better

| Pages | Clean: engine | before | **after** | words wrong | Photo: engine | before | **after** | words wrong |
|---|---|---|---|---|---|---|---|---|
| Arabic, old print (5) | 33.9 % | 23.4 % | **20.9 %** | 74.5 % | 43.1 % | 28.6 % | **24.5 %** | 80.3 % |
| Turkish (5) | 6.0 % | 5.2 % | **5.2 %** | 18.5 % | 5.9 % | 5.1 % | **5.1 %** | 17.5 % |
| English (4) | 2.8 % | 2.2 % | **2.2 %** | 5.9 % | 4.8 % | 4.1 % | **3.1 %** | 7.7 % |
| Held-out: 7 Arabic, 1 English (8) | 18.1 % | 11.9 % | **9.8 %** | 28.2 % | 16.4 % | 17.7 % | **11.3 %** | 31.5 % |
| All 22 | 16.2 % | 11.2 % | **9.9 %** | 32.4 % | 18.0 % | 14.8 % | **11.4 %** | 35.1 % |

The Turkish mean is one typewritten letter (21.3 %); the other four are at 0.3 to 2.0 %.
"Words wrong" is much higher than "characters wrong" because one wrong letter makes the
whole word wrong.

| Page | Clean: engine | before | **after** | Photo: engine | before | **after** |
|---|---|---|---|---|---|---|
| `h_ar_law10` law | 3.1 | 1.8 | **1.8** | 2.4 | 1.2 | **1.2** |
| `h_ar_law48` law | 4.0 | 2.3 | **2.3** | 2.9 | 2.0 | **1.7** |
| `h_ar_jua3` thesis | 14.2 | 12.5 | **2.5** | 12.0 | 47.8 | **4.2** |
| `h_ar_rum5` book | 15.9 | 7.1 | **7.3** | 22.4 | 19.0 | **12.4** |
| `h_ar_rep25` 1955 report | 49.9 | 18.5 | **18.5** | 25.0 | 17.8 | **17.4** |
| `h_ar_rep44` report, table | 16.9 | 12.3 | **12.5** | 17.0 | 9.9 | **9.9** |
| `h_ar_rep49` report, table | 40.8 | 34.0 | **33.1** | 39.0 | 33.8 | **33.5** |
| `h_en_jua4` thesis | 0.3 | 7.0 | **0.2** | 10.1 | 9.9 | **9.9** |
| `r_ar_qutb61` old book | 20.7 | 9.9 | **9.9** | 29.7 | 25.7 | **20.2** |
| `r_ar_qutb71` old book | 24.5 | 20.4 | **14.8** | 36.4 | 31.2 | **23.6** |
| `r_ar_amthal177` old book | 39.3 | 31.7 | **26.6** | 34.7 | 22.2 | **22.1** |
| `r_ar_amthal531` old book | 44.7 | 25.2 | **23.4** | 59.3 | 31.7 | **24.7** |
| `r_ar_lab36` old book | 40.4 | 29.9 | **29.7** | 55.6 | 32.0 | **31.7** |
| `r_tr_madonna25` novel | 2.6 | 0.9 | **0.9** | 2.5 | 0.8 | **0.8** |
| `r_tr_madonna107` novel | 2.3 | 0.3 | **0.3** | 2.4 | 0.4 | **0.4** |
| `r_tr_covid` poster | 1.4 | 1.4 | **1.4** | 2.4 | 2.4 | **2.4** |
| `r_tr_biyogaz9` report | 2.0 | 2.0 | **2.0** | 2.0 | 2.0 | **2.0** |
| `r_tr_mektup` typewritten | 21.9 | 21.3 | **21.3** | 20.3 | 20.0 | **20.0** |
| `r_en_indian228` book | 0.4 | 0.3 | **0.3** | 0.3 | 0.3 | **0.3** |
| `r_en_uksign14` two columns, tables | 4.0 | 2.5 | **2.5** | 3.4 | 7.0 | **3.3** |
| `r_en_uksign15` two columns | 3.6 | 1.9 | **1.9** | 4.0 | 2.4 | **2.4** |
| `r_en_dnb152` two columns | 3.0 | 4.2 | **4.2** | 11.5 | 6.7 | **6.3** |

Two clean pages are 0.2 points worse than before; no photo page is worse. A change of the
picture size by one pixel in 200 moves a page by 1 to 3 points, so a difference of that size
on one page means nothing.

## Structure (found / real; precision = share of the results that are right)

| Kind | Clean before | Clean **after** | Photo before | Photo **after** |
|---|---|---|---|---|
| Heading | 4 of 31, 11 % | **15 of 31, 45 %** | 7 of 31, 16 % | **16 of 31, 44 %** |
| Paragraph | 59 of 141, 54 % | **82 of 141, 55 %** | 54 of 141, 38 % | **76 of 141, 46 %** |
| Table | 1 of 8 | 1 of 8 | 3 of 8 | 3 of 8 |
| Page number | 4 of 15 | 4 of 15 | 2 of 15 | 2 of 15 |
| Blocks in the right order (pairs) | 95.5 % | 95.6 % | 92.1 % | 93.3 % |

**Tables on real pages are not solved**: the text is there, but the cells are mostly not.

## The generated corpus with the same code (13 pages, a separate and easier set)

| | before | after |
|---|---|---|
| Clean | 2.1 % | **1.8 %** |
| Simulated photos | 6.7 % | **6.3 %** (the Arabic finance table is still at 40.9 %) |

## Time and memory (this computer, not the phone)

One page at a time, six pages: one reading takes 1.2 to 2.6 s. An Arabic page can need three
(the page, its foot, and again with Latin letters forbidden): 3.5 to 5.8 s. Turkish and
English pages: 1.5 to 2.2 s. The process of the engine used 35 to 73 MB at most (the drawing
of the page is not included). **The time and memory on the phone after these changes are not
measured.** The app's own steps after the reading take under 15 ms a page here.

## No text is lost

`tool/ocr_lossless_check.dart` over 92 results (98,966 letters and digits): nothing repeated
and no letter or digit lost. Five single marks (`|`, `°`, `.`, `'`, `)`) are left out on purpose:
marks of one or two signs that the engine itself doubts.

## What is still not known

- Real phone photographs, crumpled paper, receipts, handwriting: not measured.
- No real Arabic page in two columns was found; that case is covered by generated pages only.
- Documents read before these changes keep their old search index until they are read again.

## Repeat

The pages and results are in `spikes/ocr_compare/_work/real2` (not in Git: they are other
people's scans). `raw/` holds the full output for every table above.

```
cd spikes/ocr_compare && sh tool/run_set.sh final final && sh tool/run_set.sh photo2 photo2
cd ../../mobile && sh ../spikes/ocr_compare/tool/eval_set.sh final
sh ../spikes/ocr_compare/tool/eval_set.sh photo2 --suffix _photo
```

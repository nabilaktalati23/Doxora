# Arabic alone against Arabic + English (2026-12-14, TECNO CM5, release build)

The same 12 pages of the spike corpus (and the 11 phone photos), the same code (`tool/ocr_check.dart`, mode `mode_languages`), the same text as ground truth. Each setting is run for all pages in a row after one read that is not counted (it loads the language data). `ms` is the read of one page; `cer` is the character error rate in percent; `alien` is the number of Latin words in the result that the page does not have (Arabic read as Latin letters; meaningful only for the Arabic pages, because the Turkish letters break the pattern); `codes` is how many of the numbers, codes, addresses and Latin words of the page came out exactly as written. The Turkish and English pages are in the table because they were asked for, but neither setting has the Turkish model, so their figures only show what Arabic alone does to them. Raw lines: `lang_compare_results.txt`; the text of every read: `lang_compare/`.

```
page | ara: ms cer alien codes | ara+eng: ms cer alien codes
ar1        |  2469   2.8   0 2/2 |  3313   5.5   5 2/2
ar1_photo  |  1737  59.8   0 1/2 |  2154  66.8  10 1/2
ar2        |  2322   9.6   0 2/4 |  2986   3.8   3 4/4
ar2_photo  |  2445  10.2   0 2/4 |  2962   6.9   7 4/4
ar3        |  1927  15.2   0 9/16 |  2538   8.4   3 15/16
ar3_photo  |  2261  16.9   0 6/16 |  2438  12.4   5 13/16
ar4        |  3909   1.3   0 4/4 |  5283   3.8  10 4/4
ar4_photo  |  3271  19.3   0 3/4 |  4209  22.1   9 3/4
en1        |  2329  90.2   0 7/69 |   785   0.0   0 69/69
en1_photo  |  2850  89.0   0 6/69 |  1290   0.3   0 69/69
en2        |  1318  85.1   0 1/41 |   521   0.0   0 41/41
en2_photo  |  1285  84.1   0 1/41 |   539   0.0   0 41/41
mx1        |  1481  58.1   0 5/30 |  1842  11.4  16 29/30
mx1_photo  |  1651  57.4   0 5/30 |  1891  14.7  16 27/30
mx2        |  1200  23.6   0 3/8 |  1469   9.4   1 6/8
tr1        |  3463  94.6   0 3/82 |  4190  10.6  45 82/82
tr1_photo  |  4031  92.1   0 2/82 |  4484  10.8  44 82/82
tr2        |  2794  96.2   0 2/71 |  3137  13.4  43 71/71
tr2_photo  |  3335  92.7   0 2/71 |  2814  12.4  45 70/71
tr3        |  1661  85.7   0 4/45 |  1642   6.5  15 45/45
tr3_photo  |  1870  84.4   0 4/45 |  1562   6.8  15 45/45
tr4        |  4266  94.4   0 5/115 |  4998  10.2  60 114/115
tr4_photo  |  5738  90.8   0 3/115 |  5800  11.3  61 110/115

Arabic   clean n=4 | ara: cer mean 7.2 ms mean 2657 alien 0 codes 17/26 | ara+eng: cer mean 5.4 ms mean 3530 alien 21 codes 25/26
Arabic   photo n=4 | ara: cer mean 26.5 ms mean 2428 alien 0 codes 12/26 | ara+eng: cer mean 27.1 ms mean 2941 alien 31 codes 21/26
Turkish  clean n=4 | ara: cer mean 92.7 ms mean 3046 alien 0 codes 14/313 | ara+eng: cer mean 10.2 ms mean 3492 alien 163 codes 312/313
Turkish  photo n=4 | ara: cer mean 90.0 ms mean 3744 alien 0 codes 11/313 | ara+eng: cer mean 10.3 ms mean 3665 alien 165 codes 307/313
English  clean n=2 | ara: cer mean 87.7 ms mean 1824 alien 0 codes 8/110 | ara+eng: cer mean 0.0 ms mean 653 alien 0 codes 110/110
English  photo n=2 | ara: cer mean 86.5 ms mean 2068 alien 0 codes 7/110 | ara+eng: cer mean 0.1 ms mean 914 alien 0 codes 110/110
Mixed    clean n=2 | ara: cer mean 40.9 ms mean 1340 alien 0 codes 8/38 | ara+eng: cer mean 10.4 ms mean 1656 alien 17 codes 35/38
Mixed    photo n=1 | ara: cer mean 57.4 ms mean 1651 alien 0 codes 5/30 | ara+eng: cer mean 14.7 ms mean 1891 alien 16 codes 27/30
```


### Run `tess_best_bylang`
Engine start 439 ms; PSS before 87762 KB, after start 133323 KB. Whole run 81721 ms for 23 pages; PSS at the end 359791 KB.

| Page | Lang | CER % | WER % | Arabic words found % | Latin/digit words found % | Turkish letters ok | CER if words reversed % | ms | Peak PSS MB |
|---|---|---|---|---|---|---|---|---|---|
| ar1 | ara+eng | 8.2 | 14.8 | 85.5 | 100.0 | - | 69.5 | 6117 | 243 |
| ar2 | ara+eng | 4.0 | 9.2 | 92.0 | 66.7 | - | 67.4 | 4905 | 246 |
| ar3 | ara+eng | 10.9 | 15.8 | 88.2 | 83.3 | 0/1 | 74.7 | 4594 | 254 |
| ar4 | ara+eng | 7.6 | 14.4 | 85.6 | 85.7 | - | 71.4 | 8970 | 256 |
| tr1 | tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 2537 | 302 |
| tr2 | tur+eng | 0.0 | 0.0 | - | 100.0 | 75/75 | 71.5 | 2016 | 304 |
| tr3 | tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 1174 | 307 |
| tr4 | tur+eng | 0.0 | 0.0 | - | 100.0 | 101/101 | 73.8 | 3276 | 315 |
| en1 | eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 2197 | 339 |
| en2 | eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 1157 | 342 |
| mx1 | ara+tur+eng | 1.5 | 5.3 | 85.7 | 100.0 | 25/25 | 72.6 | 3353 | 406 |
| mx2 | ara+eng | 8.9 | 16.4 | 89.1 | 77.8 | - | 72.2 | 2479 | 412 |
| ar1_photo | ara+eng | 35.7 | 63.6 | 59.1 | 0.0 | - | 72.2 | 6757 | 413 |
| ar2_photo | ara+eng | 3.1 | 10.1 | 90.2 | 100.0 | - | 66.8 | 4780 | 414 |
| ar3_photo | ara+eng | 8.9 | 17.9 | 88.2 | 77.8 | 0/1 | 74.5 | 3914 | 414 |
| ar4_photo | ara+eng | 21.1 | 30.0 | 76.5 | 85.7 | - | 68.8 | 6999 | 412 |
| tr1_photo | tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 2140 | 413 |
| tr2_photo | tur+eng | 0.3 | 2.3 | - | 97.7 | 75/75 | 71.6 | 1957 | 413 |
| tr3_photo | tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 1169 | 412 |
| tr4_photo | tur+eng | 0.2 | 1.3 | - | 99.3 | 101/101 | 73.6 | 2771 | 414 |
| en1_photo | eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 1881 | 413 |
| en2_photo | eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 1119 | 413 |
| mx1_photo | ara+tur+eng | 8.4 | 17.5 | 81.0 | 91.4 | 25/25 | 70.3 | 2448 | 412 |

| Group | Pages | CER % | WER % | Median ms | Max ms | Max peak PSS MB |
|---|---|---|---|---|---|---|
| Arabic clean | 4 | 7.6 | 13.7 | 6117 | 8970 | 256 |
| Arabic photo | 4 | 19.3 | 33.1 | 6757 | 6999 | 414 |
| Turkish clean | 4 | 0.0 | 0.0 | 2537 | 3276 | 315 |
| Turkish photo | 4 | 0.1 | 1.0 | 2140 | 2771 | 414 |
| English clean | 2 | 0.0 | 0.0 | 2197 | 2197 | 342 |
| English photo | 2 | 0.0 | 0.0 | 1881 | 1881 | 413 |
| Mixed | 3 | 6.2 | 13.0 | 2479 | 3353 | 412 |
| All | 23 | 6.5 | 12.7 | 2537 | 8970 | 414 |

Turkish special letters correct over all pages: 602 of 604 (99.7 %).

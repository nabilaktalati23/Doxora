
### Run `tess_fast_all3`
Engine start 4 ms; PSS before 35043 KB, after start 121899 KB. Whole run 44278 ms for 23 pages; PSS at the end 197188 KB.

| Page | Lang | CER % | WER % | Arabic words found % | Latin/digit words found % | Turkish letters ok | CER if words reversed % | ms | Peak PSS MB |
|---|---|---|---|---|---|---|---|---|---|
| ar1 | ara+tur+eng | 11.1 | 17.9 | 83.0 | 100.0 | - | 69.5 | 3311 | 245 |
| ar2 | ara+tur+eng | 17.1 | 21.8 | 79.5 | 50.0 | - | 65.8 | 2479 | 246 |
| ar3 | ara+tur+eng | 11.2 | 17.9 | 84.2 | 88.9 | 1/1 | 74.9 | 2272 | 251 |
| ar4 | ara+tur+eng | 13.4 | 18.0 | 82.3 | 85.7 | - | 71.4 | 4243 | 254 |
| tr1 | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 1342 | 253 |
| tr2 | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | 75/75 | 71.5 | 1040 | 253 |
| tr3 | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 630 | 249 |
| tr4 | ara+tur+eng | 0.2 | 0.7 | - | 99.3 | 101/101 | 73.7 | 1802 | 253 |
| en1 | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 1308 | 252 |
| en2 | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 597 | 250 |
| mx1 | ara+tur+eng | 2.0 | 3.5 | 90.5 | 100.0 | 25/25 | 72.6 | 1184 | 253 |
| mx2 | ara+tur+eng | 17.8 | 18.2 | 91.3 | 66.7 | - | 73.9 | 1178 | 252 |
| ar1_photo | ara+tur+eng | 41.2 | 71.6 | 54.7 | 0.0 | - | 70.7 | 3520 | 254 |
| ar2_photo | ara+tur+eng | 18.2 | 21.8 | 78.6 | 66.7 | - | 66.5 | 2328 | 253 |
| ar3_photo | ara+tur+eng | 28.1 | 30.5 | 69.7 | 88.9 | 1/1 | 73.0 | 1864 | 252 |
| ar4_photo | ara+tur+eng | 25.4 | 34.0 | 70.8 | 85.7 | - | 69.0 | 3634 | 254 |
| tr1_photo | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 1546 | 254 |
| tr2_photo | ara+tur+eng | 0.4 | 3.5 | - | 97.7 | 75/75 | 72.1 | 1206 | 254 |
| tr3_photo | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 754 | 253 |
| tr4_photo | ara+tur+eng | 0.2 | 1.3 | - | 99.3 | 101/101 | 73.6 | 1804 | 256 |
| en1_photo | ara+tur+eng | 0.3 | 2.1 | - | 97.9 | - | 71.0 | 1269 | 255 |
| en2_photo | ara+tur+eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 656 | 254 |
| mx1_photo | ara+tur+eng | 5.8 | 14.0 | 85.7 | 91.4 | 24/25 | 67.8 | 1265 | 253 |

| Group | Pages | CER % | WER % | Median ms | Max ms | Max peak PSS MB |
|---|---|---|---|---|---|---|
| Arabic clean | 4 | 13.2 | 18.7 | 3311 | 4243 | 254 |
| Arabic photo | 4 | 28.4 | 40.9 | 3520 | 3634 | 254 |
| Turkish clean | 4 | 0.1 | 0.2 | 1342 | 1802 | 253 |
| Turkish photo | 4 | 0.2 | 1.2 | 1546 | 1804 | 256 |
| English clean | 2 | 0.0 | 0.0 | 1308 | 1308 | 252 |
| English photo | 2 | 0.2 | 1.4 | 1269 | 1269 | 255 |
| Mixed | 3 | 8.3 | 11.8 | 1184 | 1265 | 253 |
| All | 23 | 10.0 | 16.0 | 1342 | 4243 | 256 |

Turkish special letters correct over all pages: 603 of 604 (99.8 %).

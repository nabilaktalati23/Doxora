
### Run `tess_fast_bylang`
Engine start 3 ms; PSS before 55313 KB, after start 123842 KB. Whole run 37107 ms for 23 pages; PSS at the end 269277 KB.

| Page | Lang | CER % | WER % | Arabic words found % | Latin/digit words found % | Turkish letters ok | CER if words reversed % | ms | Peak PSS MB |
|---|---|---|---|---|---|---|---|---|---|
| ar1 | ara+eng | 10.4 | 17.3 | 83.6 | 100.0 | - | 69.6 | 2724 | 243 |
| ar2 | ara+eng | 15.0 | 20.2 | 80.4 | 66.7 | - | 65.4 | 1837 | 241 |
| ar3 | ara+eng | 11.4 | 18.9 | 84.2 | 83.3 | 0/1 | 74.9 | 1665 | 246 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3192 | 249 |
| tr1 | tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 1411 | 277 |
| tr2 | tur+eng | 0.0 | 0.0 | - | 100.0 | 75/75 | 71.5 | 931 | 278 |
| tr3 | tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 594 | 275 |
| tr4 | tur+eng | 0.3 | 1.3 | - | 98.6 | 101/101 | 73.7 | 1446 | 279 |
| en1 | eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 1163 | 288 |
| en2 | eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 524 | 287 |
| mx1 | ara+tur+eng | 2.0 | 3.5 | 90.5 | 100.0 | 25/25 | 72.6 | 1487 | 323 |
| mx2 | ara+eng | 17.8 | 18.2 | 91.3 | 66.7 | - | 73.9 | 918 | 322 |
| ar1_photo | ara+eng | 42.3 | 73.5 | 55.3 | 0.0 | - | 71.8 | 2735 | 322 |
| ar2_photo | ara+eng | 17.4 | 21.0 | 79.5 | 66.7 | - | 66.4 | 1822 | 323 |
| ar3_photo | ara+eng | 25.8 | 30.5 | 71.1 | 83.3 | 0/1 | 73.2 | 1511 | 323 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2779 | 323 |
| tr1_photo | tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 1292 | 324 |
| tr2_photo | tur+eng | 0.4 | 3.5 | - | 97.7 | 75/75 | 72.1 | 1015 | 324 |
| tr3_photo | tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 689 | 324 |
| tr4_photo | tur+eng | 0.2 | 1.3 | - | 99.3 | 101/101 | 73.6 | 1498 | 327 |
| en1_photo | eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 929 | 325 |
| en2_photo | eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 578 | 325 |
| mx1_photo | ara+tur+eng | 5.8 | 14.0 | 85.7 | 91.4 | 24/25 | 67.8 | 1262 | 325 |

| Group | Pages | CER % | WER % | Median ms | Max ms | Max peak PSS MB |
|---|---|---|---|---|---|---|
| Arabic clean | 4 | 12.1 | 17.9 | 2724 | 3192 | 249 |
| Arabic photo | 4 | 27.8 | 41.2 | 2735 | 2779 | 323 |
| Turkish clean | 4 | 0.1 | 0.5 | 1411 | 1446 | 279 |
| Turkish photo | 4 | 0.2 | 1.2 | 1292 | 1498 | 327 |
| English clean | 2 | 0.0 | 0.0 | 1163 | 1163 | 288 |
| English photo | 2 | 0.0 | 0.0 | 929 | 929 | 325 |
| Mixed | 3 | 8.3 | 11.8 | 1262 | 1487 | 325 |
| All | 23 | 9.6 | 15.8 | 1411 | 3192 | 327 |

Turkish special letters correct over all pages: 601 of 604 (99.5 %).


### Run `tess_mixed_bylang`
Engine start 195 ms; PSS before 109726 KB, after start 129832 KB. Whole run 50880 ms for 23 pages; PSS at the end 289814 KB.

| Page | Lang | CER % | WER % | Arabic words found % | Latin/digit words found % | Turkish letters ok | CER if words reversed % | ms | Peak PSS MB |
|---|---|---|---|---|---|---|---|---|---|
| ar1 | ara+eng | 9.7 | 17.3 | 83.0 | 100.0 | - | 69.1 | 3879 | 237 |
| ar2 | ara+eng | 3.8 | 9.2 | 92.0 | 66.7 | - | 66.8 | 3275 | 236 |
| ar3 | ara+eng | 11.4 | 18.9 | 84.2 | 83.3 | 0/1 | 74.9 | 2823 | 242 |
| ar4 | ara+eng | 7.6 | 15.6 | 84.4 | 85.7 | - | 71.5 | 5575 | 242 |
| tr1 | tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 1394 | 274 |
| tr2 | tur+eng | 0.0 | 0.0 | - | 100.0 | 75/75 | 71.5 | 912 | 277 |
| tr3 | tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 590 | 273 |
| tr4 | tur+eng | 0.3 | 1.3 | - | 98.6 | 101/101 | 73.7 | 1417 | 277 |
| en1 | eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 992 | 290 |
| en2 | eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 525 | 289 |
| mx1 | ara+tur+eng | 2.0 | 3.5 | 90.5 | 100.0 | 25/25 | 72.6 | 2195 | 338 |
| mx2 | ara+eng | 7.2 | 14.5 | 89.1 | 88.9 | - | 71.7 | 1618 | 341 |
| ar1_photo | ara+eng | 35.3 | 65.4 | 57.9 | 33.3 | - | 72.3 | 4418 | 341 |
| ar2_photo | ara+eng | 7.3 | 16.8 | 87.5 | 33.3 | - | 66.9 | 3447 | 342 |
| ar3_photo | ara+eng | 9.5 | 18.9 | 88.2 | 72.2 | 0/1 | 74.5 | 2689 | 342 |
| ar4_photo | ara+eng | 21.8 | 30.4 | 76.1 | 85.7 | - | 69.0 | 4643 | 343 |
| tr1_photo | tur+eng | 0.0 | 0.0 | - | 100.0 | 77/77 | 73.6 | 1285 | 344 |
| tr2_photo | tur+eng | 0.4 | 3.5 | - | 97.7 | 75/75 | 72.1 | 1010 | 344 |
| tr3_photo | tur+eng | 0.0 | 0.0 | - | 100.0 | 23/23 | 64.6 | 681 | 344 |
| tr4_photo | tur+eng | 0.2 | 1.3 | - | 99.3 | 101/101 | 73.6 | 1484 | 346 |
| en1_photo | eng | 0.0 | 0.0 | - | 100.0 | - | 71.0 | 924 | 345 |
| en2_photo | eng | 0.0 | 0.0 | - | 100.0 | - | 69.8 | 578 | 343 |
| mx1_photo | ara+tur+eng | 7.9 | 17.5 | 85.7 | 88.6 | 23/25 | 70.1 | 1637 | 345 |

| Group | Pages | CER % | WER % | Median ms | Max ms | Max peak PSS MB |
|---|---|---|---|---|---|---|
| Arabic clean | 4 | 8.0 | 15.3 | 3879 | 5575 | 242 |
| Arabic photo | 4 | 20.4 | 35.1 | 4418 | 4643 | 343 |
| Turkish clean | 4 | 0.1 | 0.5 | 1394 | 1417 | 277 |
| Turkish photo | 4 | 0.2 | 1.2 | 1285 | 1484 | 346 |
| English clean | 2 | 0.0 | 0.0 | 992 | 992 | 290 |
| English photo | 2 | 0.0 | 0.0 | 924 | 924 | 345 |
| Mixed | 3 | 5.7 | 11.8 | 1637 | 2195 | 345 |
| All | 23 | 6.8 | 13.6 | 1484 | 5575 | 346 |

Turkish special letters correct over all pages: 600 of 604 (99.3 %).

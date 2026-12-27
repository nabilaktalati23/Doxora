
### Run `tess_fast_stress`
Engine start 3 ms; PSS before 44490 KB, after start 110796 KB. Whole run 50202 ms for 16 pages; PSS at the end 173748 KB.

| Page | Lang | CER % | WER % | Arabic words found % | Latin/digit words found % | Turkish letters ok | CER if words reversed % | ms | Peak PSS MB |
|---|---|---|---|---|---|---|---|---|---|
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3546 | 227 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2758 | 227 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3274 | 229 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2793 | 226 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3198 | 228 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2780 | 227 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3180 | 229 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2765 | 228 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3179 | 230 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2759 | 229 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3175 | 231 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2767 | 230 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3194 | 232 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2766 | 231 |
| ar4 | ara+eng | 12.0 | 16.8 | 83.1 | 85.7 | - | 71.3 | 3182 | 233 |
| ar4_photo | ara+eng | 24.5 | 34.0 | 71.2 | 85.7 | - | 68.9 | 2760 | 232 |

| Group | Pages | CER % | WER % | Median ms | Max ms | Max peak PSS MB |
|---|---|---|---|---|---|---|
| Arabic clean | 8 | 12.0 | 16.8 | 3194 | 3546 | 233 |
| Arabic photo | 8 | 24.5 | 34.0 | 2766 | 2793 | 232 |
| All | 16 | 18.3 | 25.4 | 3175 | 3546 | 233 |

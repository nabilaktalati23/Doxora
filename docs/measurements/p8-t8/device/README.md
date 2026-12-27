# P8-T8 (compress PDF): device tests on the TECNO CM5

Run on 2026-12-13 (16:10 to 16:50) on the reference phone with the Release APK **SHA-256 `0705bdf8e4088e4228cab73f73ee19ed007e158406abec5cdb0b2c5d7d5e02cd`** (the phone's installed `base.apk` equals the PC build). UI in Turkish, dark theme, driven by `adb` taps. Results that needed a closer look were saved to `/sdcard/Download` through Google Files and read on the PC with the independent reader of the P8-T6 spike (`../../p8-t6/tools/pdfinspect.py`, no code shared with Doxora or `pdfrx`). Memory (PSS/RSS) and the used space of `/data` were sampled about every 0.8 s during the big runs (`mon_*.txt`). No code was changed during the tests. The spike that preceded the task is in `../README.md`.

## Test files

| File (in the library) | What it is |
|---|---|
| `dxr_c_scan_text` (865 KB, 6 pages) | A scan of Turkish and Arabic text (220 dpi, JPEG quality 90), one image per page. |
| `dxr_c_rich_own` (1.7 MB, 12 pages) | Bookmarks (3), a link to a page, a web link, a note, a form field, page labels, Info and XMP, rotations, **a JPEG scan page of its own behind the text of every page**. |
| `dxr_c_rich_big` (896 KB, 12 pages) | The same file, but its 6 JPEGs are **shared**, two pages each. |
| `d_pages200` (208 MB, 200 pages) | 200 noisy synthetic A4 scans of the library (JPEG, about 1 MB a page, 200 dpi). *This is not the file of the same name in the spike, whose images were 600 x 607 pixels and uncompressed.* |
| `b_scan12 - Merged (2) - Rotated` (401 MB) | Above the largest file the tool takes. |
| `i_links_text` (29 KB), `dxr_t6_signed`, `j_protected_known` | A text file without large images, a signed file, a protected file. |

## Result of each test

| Test | Result | What was seen |
|---|---|---|
| Install | Passed | `adb install -r` Success; hash on the phone equals the build. |
| The Tools row and the screen | Passed | "PDF'i sıkıştır" opens the list of PDFs, then the screen: pages and size, the three levels (Balanced chosen), "Resimler en fazla 150 dpi, JPEG kalitesi 70", what is and is not changed, the name of the new file, Compress. |
| **Balanced** on the text scan | **Passed** | 865 KB to **397 KB, "%54 tasarruf edildi"**, about 6 s. The screen shows "Önce: 865 KB · Sonra: 397 KB". |
| **Strong** on the text scan | **Passed** | 865 KB to **216 KB, "%75 tasarruf edildi"**, about 6 s. |
| **Light** on the text scan | **Passed as designed** | "Sıkıştırılamadı: this file could not be made noticeably smaller (no large pictures, or already small)", **no file made**: the scan is already at 220 dpi and quality 90, which Light does not go below (the same as the spike). |
| Legibility, Arabic and Turkish | **Passed** | The result of Strong (the strongest) opened in Doxora: the Arabic page (title and body, with the dots, the joins and the Arabic digits) is legible at the width of the phone; the Turkish page has its marks (checked in the spike at 150 dpi for Balanced and Strong against the original: edge sharpness 0.93 to 1.15, `../README.md`). |
| Structure kept, Balanced, one image a page (`dxr_c_rich_own`) | **Passed** | 1.7 MB to **870 KB (-51%)**, about 9 s. Independent reader, source against result: rotations of the 12 pages, annotations (link to a page `Link:Dest`, web link `Link:URI`, note `Text`, form field `Widget`), catalog (AcroForm, Lang, Metadata, Outlines, PageLabels), the three bookmarks, page labels, the form field's value, the note, the web link, XMP, and the Info title, author and subject: **all kept**. |
| Shared images (`dxr_c_rich_big`), Balanced | **Passed as designed** | Refused with the same "could not be made noticeably smaller" message and **no file made** (the spike showed such a file would have become 1.41 times bigger). |
| A text file without large images | **Passed** | Refused with the same message, no file. |
| **200 pages, 208 MB**, Balanced | **Passed** | **157 MB, "%24 tasarruf"** (noisy scans save little: the result is 200 JPEGs of 1240 pixels, 150 dpi, read from the output). About **98 s** in all (the images take about 0.45 s a page on this phone; the last few seconds are the writing and the check). Memory: 213 MB before, **peak PSS 553 MB, RSS 597 MB** (rising from 431 to 545 MB through the run); disk **peak +273 MB, +158 MB at the end** (the one output). The screen stayed responsive and showed the bar. |
| A file above the largest taken (401 MB) | **Passed** | The screen says "Bu dosya (401 MB), bu telefonda bu aracın alabileceği en büyük dosyadan (250 MB) büyük" and **Compress is off**. |
| Protected file (`j_protected_known`) | **Passed** | The screen says at once, with a lock, that compressing was not made safe for protected files; no password asked; no Compress button; no file. |
| Signed file (`dxr_t6_signed`) | **Passed** | The banner "Bu dosya dijital olarak imzalı…" and, on Compress, the question "Sıkıştırma dosyanın tamamını yeniden yazar. Yeni dosya imzalı belge değildir…" with İptal and "Yeni kopya oluştur" before anything is done. (This file has no image, so after the answer it was refused as not smaller; the signed result itself was not made.) |
| Cancel (200 pages, pressed at about 6 s) | **Passed** | The screen came back with its choices; the memory fell from 420 to **209 MB within about 5 s**; used space **+0 MB**; no file. |
| The originals unchanged | **Passed** | Re-imported from Download: the text scan, `dxr_c_rich_big`, `dxr_c_rich_own`, the signed file and the protected file: "already in the library" for each (the same SHA-256 as the library copy). The 200-page and 401 MB files were not imported again; the tool never opens a source for writing. |
| Files of the library | Passed | After all runs: `d_pages200 - Compressed_B`, `dxr_c_rich_own - Compressed_B`, `dxr_c_scan_text - Compressed_S` and `_B` and nothing else new (the refusals and the cancel left nothing). |
| Crash, ANR | Passed | No crash, FATAL EXCEPTION, ANR or out-of-memory line for Doxora; the app was alive (pid 4463) throughout. (The crash buffer has one line of 15:24 from a system process, before these tests.) |

## Known limits (as measured)

1. **Light changes nothing on a file that is already at 220 dpi or less with a decent JPEG** (the text scan, the noisy scans), and the screen then says it could not make it noticeably smaller. It acts only on images above 220 dpi or of high quality; it was **not tried on a camera scan of 300 dpi or more**.
2. **A noisy scan saves little** (24% on the 200-page file) because noise does not compress; the text scan saved 54% (Balanced) and 75% (Strong), the one-image-a-page rich file 51%.
3. **Memory is high for a big file: peak PSS 553 MB (RSS 597 MB) for 208 MB, about 2.7 times the file.** The guard asks for free memory of twice the file plus 150 MB (566 MB for this file), which the phone met (about 2 GB available) and which is **close to the peak measured**; nothing above 208 MB was compressed, and the largest taken is 250 MB.
4. The 200-page file took **about 98 s** (the images are written again one at a time, about 0.45 s a page here). The bar moves with the pages.
5. A file whose images are **shared by several pages** cannot be made smaller by this way and is refused; so is a file with no large image.
6. Images inside forms and patterns, images with a transparency mask, one-bit and indexed images and CCITT, JBIG2 and JPEG 2000 images are left alone (the rules are tested on the PC; none of these kinds was in a file tried on the phone).
7. **Not tested:** a protected file (refused), a signed file that has images (the signed result was not made), a file above 208 MB, a separate PDF viewer app on the result, the interface in Arabic and English and the light theme on the phone (the widget tests cover them), and the size **before** the work: the tool shows the size before and after and the saving, **it does not estimate the size in advance**.

## Mistakes during the tests (mine, nothing lost)

- My scripted taps once typed swipe-text into the name field of another file's screen and once pressed Compress on `dxr_c_rich_big` (refused as not smaller); neither made a file.
- The test helper that finds a row in the list of PDFs failed twice on names with brackets or when the list had scrolled; I picked the rows by hand.

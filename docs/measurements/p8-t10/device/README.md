# P8-T10 + P8-T11 (Tools tab and Home shortcuts; protected-file policy): device tests on the TECNO CM5

Run on 2026-12-13 (23:28 to 23:31) on the reference phone with the Release APK **SHA-256 `299563e6b71dcca5cd2deb395698a6bd14d2754602332949929a2bf1c1fbf16a`** (the `base.apk` installed on the phone has the same hash as the PC build, checked before and after `adb install -r`). UI in Turkish, dark theme, driven by `adb` taps; the phone was on its launcher before the first touch. No code was changed during the tests. `logcat` was cleared before the install and read at the end.

## Result of each test

| Test | Result | What was seen |
|---|---|---|
| ADB and authorization | Passed | The device is listed as `device`. |
| Install and hash | Passed | `Success`; the hash on the phone equals the build. |
| Home | Passed | Three shortcuts (Birleştir, Böl, Sıkıştır); "Görselden PDF'e" is gone. |
| Home: Merge, Split, Compress shortcuts | Passed | Each opens the list of PDFs of its tool; Back returns to Home (Merge and Split need one Back for the list and one for the tool's screen). |
| Home: "Tüm araçlar" | Passed | Goes to the Tools tab. |
| Tools tab | Passed | "Düzenle": merge, split, rotate, reorder, extract or delete; "Optimize et": compress. No "soon" line, no row that says it is not available. |
| Each of the six rows | Passed | Each opens the list of PDFs of its own tool; Back returns to the Tools tab. |
| Other tabs and Settings | Passed | Files, Home, Settings (and Back) and the Tools tab again work. |
| Crash, ANR | Passed | `logcat` (main, crash, system): 0 `FATAL EXCEPTION`, 0 ANR, 0 process death; Doxora alive (pid 25167) at the end. One `E` line from a system animation controller names the package; it is not from Doxora. |

## Images to PDF (what is and is not so)

There is **no tool that turns images chosen from the gallery into a PDF** (P6-T7 is not built). The "Images to PDF" row of the Tools tab was a shell: it only said "not available". It was removed from Tools together with the Home shortcut, so no working function was lost. The PDF writer used by the scanner's export (P8-T1) is untouched and works as before.

## Not tested on the phone

An actual run inside each tool (done in the earlier tasks; their logic did not change), Arabic and English and the light theme on the phone (widget tests cover them), and the Home "Son belgeler" strip and its "Tümünü gör" link, which are still sample data and still say "not available" (document manager, later).

## Protected-file policy (P8-T11, D-20): checked in the code on 2026-12-13

| Tool | Behaviour | Where |
|---|---|---|
| Viewer | Asks for the password, never stores it, says when it is wrong. | P8-T3 |
| Merge | Asks for each protected input's password; the person must agree that the result is not protected, "no" is a cancel. | `merge_operation.dart` (`confirmUnprotectedResult`) |
| Split | Same: asks, and the person must agree that the outputs are not protected. | `split_operation.dart` |
| Rotate | Asks; saves the opened document in place, so the protection stays; the result is opened again and refused if the source was protected and the result is not. | `rotate_operation.dart` (`_verify`) |
| Reorder, Extract or delete | Refused before anything is made (the new document would not be protected). | `reorder_operation.dart`, `extract_operation.dart` |
| Compress | Refused before anything is made (never tried with a protected file). | `compress_operation.dart` |

Nothing opens a protected file without its password, nothing stores a password, and the protection is never dropped without the person's agreement or lost without a refusal.

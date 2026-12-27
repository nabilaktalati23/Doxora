# P8-T4 (PDF merge): measurements on the TECNO CM5

Taken on 2026-12-10 on the reference phone (TECNO CM5, Android 16, 7.5 GB RAM, 4 KB pages). Nothing here is a budget: the limits stay the initial limits of `docs/decisions/0011-pdf-merge-save-path-and-limits.md`. Read with the verification record of P8-T4 in the roadmap.

## What is in this folder

| File | What it is |
|---|---|
| `raw/mon_big.txt` | The big merge (12 + 50 + 200 pages, 421 MB) in Doxora, sampled about every second: epoch time, PSS and RSS of Doxora (KB), and the `df -k /data` line. 23:28:20 to 23:30:09 (phone time) |
| `raw/mon_cancel1.txt` | The same merge, cancelled while the screen said "putting the pages together". 23:31:07 to 23:31:57 |
| `raw/mon_cancel2.txt` | The same merge, run a second time (the Cancel pressed in the writing phase came too late and the merge finished). 23:32:19 to 23:33:18. **The disk column of this file is not usable**: it grows by 2.7 GB, far more than the merge writes, so other apps were writing to `/data` at the same time. Its PSS column is usable |
| `raw/flutter_test_report_1894_tests.json.gz` | The JSON report of the complete `flutter test` run of 2026-12-10 (1,894 tests, 0 failed, 0 skipped) |
| `tools/monitor.sh`, `tools/mon_summ.py` | The sampler and the summary of the three files above |
| `tools/summ.py` | The summary of a `flutter test --reporter json` file |
| `tools/spike_merge_main.dart.txt`, `tools/spike_run.sh` | The isolated spike app (outside the project) and its runner; see "The spike" |
| `tools/mkbig.py`, `tools/mklabeled.py`, `tools/mkenc.py` | The generators of the test PDFs: the 1.5 GiB file for the refusal, the labelled A/B/C pages, the encrypted file |

Not kept: the complete Logcat of the session (it holds what the phone's other apps did; it was searched and then deleted, the findings are below) and the raw lines of the spike (they were read live from Logcat; the figures are in the ADR).

## In Doxora (release build of 2026-12-10, `d6954d77…d4e35`)

Big merge, `raw/mon_big.txt` (PSS in MB):

| Moment | PSS | Disk (`/data` used, difference from the start) |
|---|---|---|
| Before | 227 (RSS 328) | 0 |
| Opening the three files, then "putting the pages together" | about 1,006 at 6 s | +91 at 6 s |
| Peak | **1,010** (RSS 1,112) at about 16 s | **+752** (about twice the result: temporary file and output) |
| Right after the merge | **230 to 231** | **+402** (the result; no temporary file left) |

- Time from the tap to the result: about 19 s (the screen was read about once a second): assembling with no percentage until about 16 s, writing about 3 s.
- PSS rose by about 783 MB over the 227 MB before, against 802 MB of 2 x S (S = 401 MB) and the 952 MB the check asks for.
- After the merge the process went back to the level before it at once. About 25 minutes later, idle on the settings screen after viewing and other tests, it was 282 MB (a reading, not a trend).

Cancel during assembling, `raw/mon_cancel1.txt`: peak PSS 1,015; the disk grew to +268 MB, then dropped to 0 (differences of 4 MB or less are noise); PSS back to 241 to 253 after the stop. The screen returned at once; the background work stopped about 4 seconds after the press (the press is not logged to the second; assembling cannot be interrupted).

Second big merge, `raw/mon_cancel2.txt`: peak PSS 1,019 (RSS 1,079). The Cancel pressed in the writing phase came after the work was done, so **a cancel in the writing phase was not measured in Doxora**.

Resource refusals (the numbers are what the screen showed, from `StatFs` and `ActivityManager.MemoryInfo`, headroom = available memory minus the system threshold):

| Merge list | Needed | Available | Result |
|---|---|---|---|
| 1.5 GiB file + a 1 KB file | about 3.1 GB memory | 2.7 GB | refused, Merge off |
| 20 files, 1.2 GB together | about 2.5 GB memory | 2.4 GB | refused, Merge off |
| 12 + 50 + 200 pages, 401 MB | 0.95 GB memory | more | allowed |

At the start of the session `/proc/meminfo` said `MemAvailable` 3.36 GB; the headroom the check uses was about 0.6 to 0.9 GB lower. With what was open on the phone then, a merge of inputs larger than about 1.1 to 1.2 GB is refused.

Low-memory kills: in the Logcat of the whole session (about 142,000 lines) the system's low-memory killer acted once, at **23:32:21**, in the second in which the memory of the second big merge began to rise (the sampler shows PSS 240 MB at 23:32:20.9, 380 MB at 23:32:21.6, 813 MB at 23:32:22.4 and 1,011 MB at 23:32:23.5); the log cannot show whether the merge was the cause, and the other apps of the phone were using memory too. It killed four cached background processes, `com.transsion.smartmessage`, `com.transsnet.store`, `com.facebook.appmanager` (oom_score_adj 985) and `tech.palm.id` (975). No visible or foreground app and no process of Doxora was killed. The first big merge (23:28) and the cancelled one (23:31) caused none, although they peaked as high.

## The spike (isolated app, not Doxora)

The figures of the ADR 0011 table (`saveTo` against `encodePdf`, 12 + 50 and 12 + 50 + 200 pages, the cancel, the protected input) come from the isolated app `com.doxora.spike.merge_spike`, one process per scenario, installed on the same phone and uninstalled afterwards. **The cancel figures (77 ms during encoding, 190 ms during delivery) are real measurements of that app on the TECNO CM5, not of Doxora.** In Doxora the cancel during assembling was measured as above (about 4 s for the background work to stop) and the cancel during writing was not measured.

## Method and limits of these numbers

- PSS and RSS from `dumpsys meminfo com.doxora.app` (`TOTAL PSS`, `TOTAL RSS`), disk from `df -k /data`, one sample about every 0.4 s plus the time the commands take, so the peak can be higher than the highest sample.
- Phone times come from the phone's clock; the screen-state times (about 19 s, about 4 s) come from reading the screen about once a second and are good to one or two seconds.
- One phone, one moment, with the apps that were open then. The available memory changes with what is open.

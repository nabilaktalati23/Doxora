# 0015 Backup of the documents: Android's automatic backup is off (D-18)

| Field | Value |
|---|---|
| Status | **accepted and implemented** (2026-12-14) |
| Date | 2026-12-14 |
| Register ID | D-18 (and the open point D-33 about a reinstall) |
| Phase | 5 (decided late, with the first release candidates) |
| Approval | Your message of 2026-12-14: option A, `allowBackup="false"`, to keep the documents private; a manual backup is not built now and may be studied later as a feature of its own |

## Context

- Since 2026-12-07 the documents live in the app's private storage: the database `doxora.db` (documents, pages, recognised text) and the folder `pages/` with every capture, picture and PDF.
- **Verified before the change:** the manifest had no `allowBackup`, `fullBackupContent` or `dataExtractionRules`, and the installed package on the TECNO CM5 showed the flag `ALLOW_BACKUP`. Android's automatic backup was therefore on by default: with the phone's own backup enabled, the data of the app was copied to the person's Google account without the app saying so, up to about 25 MB for an app (above that the backup is skipped, which is why the reference phone, with 3.9 GB, was never saved, while a phone with a few documents would have been saved whole).
- The Home screen says the documents stay on the phone, and the documents of the intended user may be clinical. A copy in a cloud account that the app did not announce contradicts that line.
- A restored backup can also be older than the files the person has added since, and it restores the settings (language, theme, the OCR languages, the intro flag) without the documents.

## Options considered

| Option | Effect on the person | Verdict |
|---|---|---|
| A. Off (`android:allowBackup="false"`) | No copy leaves the phone. After a reinstall, a cleared storage or a new phone **nothing is restored by itself** | **Chosen** |
| B. Only the settings are saved (backup rules) | The language and theme come back; the documents never do | Not chosen: two more files for little gain |
| C. Left on | A partial, silent copy of private documents | Rejected: privacy |
| D. The person chooses in a setting | More work and more text to explain | Not chosen: outside the minimum |

## Decision

The `<application>` of `mobile/android/app/src/main/AndroidManifest.xml` has `android:allowBackup="false"`, and no backup rule, agent or extraction rule exists. A test (`test/scanner/android_manifest_test.dart`) fails if either changes.

## Consequences

- **No automatic restore of the data of the app** when the person changes the phone, reinstalls Doxora or clears its storage: the documents, their recognised text, the trash and the settings are gone (the intro, when it exists, will show again). The only copies are the ones the person has shared or exported.
- The same setting also keeps the app's data out of Android's phone-to-phone transfer and of `adb backup`.
- Nothing changes in daily use, and an app that is updated keeps its data as before.
- A manual backup and restore (for instance an export of the library to one file) is **not built** and may be studied later as a feature of its own; it needs its own decision.
- The text of the privacy statement, when it is written, should say that the documents are kept only on the phone and that there is no cloud copy.
- Debug builds keep the `INTERNET` permission of the Flutter tool in their own manifest; the release manifest does not have it.

## Follow-up in the roadmap

- D-18 marked DECIDED with a link to this file; D-33 answered for the reinstall (nothing is restored, so the intro and the language return to their defaults).
- Section 5's default "backup of the document folder is off" is now true of the build.

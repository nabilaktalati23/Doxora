# 0001 Application ID: com.doxora.app

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-04 |
| Register ID | D-04 |
| Phase | 2 (task P2-T1) |
| Approval | Your messages of 2026-12-04: the choice of `com.doxora.app`, then the approval of P2-T1 with the label `Doxora`, the version `1.0.0+1` and the Dart package name `document_app` kept |

## Context

The starter project used the placeholder `com.example.document_app` as both the application ID and the Android namespace, with the launcher label `document_app`. The application ID identifies the app on a device and on Google Play. It becomes permanent with the first upload to Google Play.

Facts checked on 2026-12-04:

- `com.doxora.app` is valid: two or more segments, each starting with a letter, only letters, digits and underscores, no Java keyword, 14 characters.
- It is **not published** on Google Play (the store URL returns 404; a published control app returns 200). The other candidates were not published either.
- Only the old placeholder and the new ID existed on the test phone, so the two apps install side by side.
- **A different app named "Doxora" is published on Google Play** (ID `in.roypa.doxora`, developer "ROY P A", category Productivity, description "Convert images to PDF, PDF to Word and PDF to JPG, privately on your phone"). This is a clash of the *name*, not of the ID. It is tracked as D-34 and R17 in the roadmap.
- The domain `doxora.com` has been registered since 2015-09-16 (GoDaddy), and `doxora.app` since 2026-11-07 (Porkbun). Public records hide the owner. Whether you own either has not been verified. Google does not check domain ownership; the reverse-domain form is a convention that lowers the chance of collisions.

## Options considered

| Option | Evidence or measurement | Verdict |
|---|---|---|
| `com.doxora.app` | Valid, unpublished on Google Play; follows the `doxora.com` reverse domain | **Chosen** |
| `app.doxora.android` | Valid, unpublished; follows the `doxora.app` reverse domain | Rejected |
| `io.github.nabilaktalati23.doxora` | Valid, unpublished; ties the ID to the GitHub handle, long | Rejected |
| `com.nabilaktalati.doxora` | Valid, unpublished; ties the ID to a personal name | Rejected |
| Keep `com.example.document_app` | Placeholder; the old name | Rejected |

## Decision

The application ID and the Android namespace are `com.doxora.app`. The launcher label is `Doxora` in every language (the brand name is not translated). The version stays `1.0.0+1`. The Dart package name stays `document_app`.

## Consequences

- Easier: the identity is fixed before any icon, share provider, signing or Play Console work refers to it, while no data or users depend on it.
- Harder: after the first upload to Google Play the ID can never change. It contains the brand name, so a later rename of the product would leave `doxora` in the ID.
- The new ID is a new app to Android. It installs next to `com.example.document_app`, starts with no data and does not inherit the old app's stored language. Nothing needed migrating.
- The iOS, macOS, Windows, Linux and web folders still carry `com.example` names. They are not product targets and were left unchanged.
- To watch: the name clash (D-34) should be settled before more brand work (P2-T2) and at the latest before the Play Console app is created (Phase 8). Revisit this record if the name changes before the first upload.

## Execution results (2026-12-04)

- Changed: `build.gradle.kts` (namespace, applicationId), `MainActivity.kt` (moved to `com/doxora/app/`, package line updated), `AndroidManifest.xml` (label). No Dart file, dependency, permission or signing setting changed.
- A dry run in a scratch copy built successfully before the project was touched.
- `dart format`, `flutter analyze` (no issues), `flutter test` (30 of 30), `flutter build apk --debug` (exit 0) all passed in the project. The APK reports package `com.doxora.app`, label `Doxora`, version 1.0.0 (1), launch activity `com.doxora.app.MainActivity`.
- Installed on the TECNO CM5 next to the old app, which was not touched. The first launch (no stored data) opened on Home in Turkish, the device language, with no language screen. The three languages, the right-to-left layout and the persistence after a real force-stop and relaunch were checked on the phone. Both apps appear in the app drawer.
- Details: see the P2-T1 verification record in section 11 of [the roadmap](../DOXORA_DEVELOPMENT_ROADMAP.md#phase-2-brand-identity-and-design-system-implementation).

## Follow-up in the roadmap

- D-04 in section 13 is marked DECIDED with a link to this file.
- D-34 (name clearance) and R17 added; P2-T1 recorded.
- Dependencies: none added or removed.

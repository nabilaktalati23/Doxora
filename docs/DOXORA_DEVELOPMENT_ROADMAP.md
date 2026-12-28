# Doxora Development Roadmap

> The single source of truth for the Doxora project, from the current state to the first production release on Google Play and beyond. Every task, decision and status change is recorded here.

| Field | Value |
|---|---|
| Document version | 1.0.77 (phase structure approved 2026-12-03; budgets and thresholds marked **proposed** remain proposed) |
| Last updated | 2026-12-28 |
| Current phase | **Version 1.0.0 is built, tested in part on one phone, and prepared for the university hand-in.** Phase 0 is complete, Phase 5 is built, and Phase 8 is closed for the scope of 1.0. Phases 1 to 4, 6, 7, 9 and 10 are built in part; Phase 11 (store release) has not started. The state of each phase is in the executive summary |
| Current task | None in development. The last work was the device test of the final build and the publication of the source on GitHub (both 2026-12-28, records in Phase 9) |
| Next task | Confirm one scan that is saved with the final build and found again in Files. After that, by your decision: the open problems of the device test, then Phases 10 and 11 |
| Reference device | TECNO CM5 (retail name CAMON 40), Android 16 (API 36), arm64-v8a, about 7.5 GiB RAM, 4 KB memory pages. Verified over `adb` and `flutter devices` on 2026-12-04. |
| Source code | Private GitHub repository `Doxora`, branch `main`. Commit `eb8923a518fa1c76738a8e78bdd1927b6c129db0` (2026-12-28) holds the whole project: app, server, tests, decision records and measurements |
| Released versions | None in a store. The final APK of 1.0.0 (2026-12-27) has SHA-256 `5f9ee92d4807f1e65d6e5ec7c1d37f2174193b754eb9d3c3a338a47f36a3adbe` |

## Executive summary

**Vision.** Doxora is a smart document and PDF assistant for Android. It scans paper, straightens and cleans it, turns it into PDFs and searchable text in **Arabic, Turkish and English**, and keeps everything organised. All of it runs on the phone, with no account, and nothing leaves the device without an explicit yes. *(Since December 2026 one function is online by its nature: the Document Assistant.)*

**Where the project stands (28 December 2026).** Version 1.0.0 exists as a release APK for 64-bit ARM Android phones. It was tested on one phone, the TECNO CM5. It is not published in a store, and it is signed with a debug key.

| Area | State |
|---|---|
| Scanner | Built: live edge detection, automatic and manual capture, several pages, crop, filters, page management, export as PDF or images. **A scan saved with the final build is not confirmed** |
| PDF tools | Built and checked page by page on the phone: view, merge, split, rotate, reorder, extract or delete pages, compress |
| Text recognition | Built and measured in Arabic, Turkish and English, on the phone. Clear modern print reads well; older Arabic print, tables and some numbers do not |
| Library | Built: import, search by name and by recognised text, sort, filter by type, rename, share, trash with restore |
| Document Assistant | Built: summary and answers through a small server and Google Gemini, after the person agrees. Tested live on the phone |
| Interface | English, Turkish and Arabic (right to left), light and dark |
| Not built | Searchable PDF, PDF to images, pictures from the gallery into a scan or a PDF, undo and redo, onboarding, folders or tags, "Open with Doxora", language packs, a store release |

**How far it was tested.** 2,675 automated tests for the app and 37 for the server; character errors measured on 22 real printed pages on the computer and on further pages on the phone; one device test of the final build. **Not tested:** recognition on photographs taken with the phone, use without a connection, screen readers, a second phone, and most scanner functions with the final build. Section 6.0 has the details.

**Release scope**

| Release | Contents | Phase |
|---|---|---|
| MVP, internal alpha | Scan with live edge detection, multi-page sessions, crop and enhance, images to PDF, merge, split, compress, rotate, reorder, extract, import and preview PDFs, library, share; three interface languages with correct right-to-left; light, dark and reduced-motion support | 8 |
| **1.0, Google Play** | Everything above, plus on-device OCR for Arabic, Turkish and English, search inside document text, searchable PDF, filters, trash, multi-select, "Open with Doxora", storage management, tablet layouts, a first-launch animated onboarding. No `INTERNET` permission. | 11 |
| 1.1, optional | Stateless FastAPI service for higher-accuracy online OCR, used only with consent for each request and **off by default** | 12 |
| 1.x, deferred | Extraction of dates and amounts, classification, tables, summarisation; separate approval required | 13 |

*This table is the plan of 2026-12-03, kept as written. The delivered 1.0.0 differs from it: it is not on Google Play; it has the `INTERNET` permission, used only by the Document Assistant; summarisation, planned for 1.x, is in it; and searchable PDF, "Open with Doxora", storage management and the onboarding are not.*

Not planned: accounts, advertising, analytics SDKs, automatic uploads. Open product decisions (folders or tags, password-protected PDFs, app lock, business model) are listed in section 13.

**Phases**

| # | Phase | Planned outcome | State on 2026-12-28 |
|---|---|---|---|
| 0 | Project safety and baseline | Git history, verified fresh-clone build | Complete (2026-12-04) |
| 1 | Flutter foundation and localization | English, Turkish, Arabic with correct RTL; language switch in Settings | Built in part. Three languages and right to left are in use; per-app language and a native-speaker review are not done |
| 2 | Brand identity and design system | Tokens, fonts, themes and core components in Flutter | Built in part. Tokens, fonts, themes, icons, components and motion are in use; golden tests are not written |
| 3 | App shell, settings and Home | Branded, accessible navigation, Home and the first-launch onboarding foundation | Built in part. Navigation, Home, Files, Tools and Settings are in use; no onboarding, licences or privacy page |
| 4 | Technical spikes | Measured decisions for camera and detection, OCR, PDF and search | Done in part. Camera, page detection, PDF and OCR were measured; search and the device matrix were not |
| 5 | Local data foundation | Documents persist on the device; Files list | Built and in use |
| 6 | Smart scanner | Capture, live detection, multi-page, signature animation | Built in part. Not built: signature animation, gallery import, session recovery |
| 7 | Image processing | Perspective, crop, filters; non-destructive edits | Built in part. Not built: before and after, undo and redo. The memory target is not met |
| 8 | PDF engine and tools | **MVP**: scan to PDF to library to share | Closed for 1.0 (2026-12-13). PDF to images deferred |
| 9 | On-device OCR and search | Three-language OCR, search inside documents, searchable PDF | Built in part, measured and tested on the phone. Not built: searchable PDF, language packs, low-confidence marks |
| 10 | Document manager completion | Feature-complete library; beta | Built in part: search, sort, type filter, multi-select, trash |
| 11 | Hardening and release | Security, accessibility, store listing, **v1.0 on Google Play** | Not started |
| 12 | Optional backend and online OCR | Consented online OCR (1.1) | Online OCR not started. A server was built for the Document Assistant instead |
| 13 | Advanced intelligence | Deferred past 1.0 | Deferred, except summarisation, built early as the Document Assistant |

**How we work.** One small task at a time: I propose it, list the files that will change and why, you approve, I implement only that, test and report, and we update this roadmap. No phase starts without approval. Detail is in sections 9 to 11; the open decisions are in section 13.

## 1. How to read and maintain this document

**Status vocabulary.** The words below are used consistently. A feature is never described with a stronger word than it has earned.

| Status | Meaning |
|---|---|
| IMPLEMENTED | Exists in product code (`mobile/` or `backend/`), its phase acceptance criteria are met, and the work has been reviewed and approved. |
| BUILT | In the product code with automated tests, and part of version 1.0.0. Something is still open: an acceptance criterion of its phase, a device test, or a recorded approval. *(Added 2026-12-28.)* |
| BUILT IN PART | Some of it is BUILT; the entry says what is missing. *(Added 2026-12-28.)* |
| NOT BUILT | Planned for this version or an earlier one, and no product code exists. *(Added 2026-12-28.)* |
| DESIGNED | Specified in `design-preview/` (screens, tokens, motion). No product code exists. |
| PLANNED | Described in this roadmap only. |
| DEFERRED | Deliberately postponed past the first production release. |
| OPEN / DECIDED | Used in the decision register (section 13). |

**Maintenance rules.**

1. This file is updated at the end of every task, before the next task is proposed. The status block at the top and the change log (end of file) are always updated.
2. A statement of fact about the project must be verifiable from the repository, the toolchain or a cited source. Targets and thresholds are labelled **proposed** until approved.
3. Numbers marked **proposed** are budgets to be calibrated on the reference device during Phase 4 and revised through a decision record, not promises.
4. When a decision is made, it moves from section 13 into a decision record in `docs/decisions/` and the register entry is marked DECIDED with a link.
5. Dates are deliberately absent from the phases. Effort is given in relative sizes (S, M, L, XL). Calendar dates will be added after Phases 1 to 3 have shown the real working pace.

**Reading the records.** A verification record states what was true on its date and is not rewritten later. For example, "nothing is committed" was true until 2026-12-28, when commit `eb8923a` saved all of that work. In the records, "you" is the project owner and "I" is the development assistant (Claude Code, section 9.7).

## 2. Vision and purpose

**Doxora is a smart document and PDF assistant for Android.** It scans paper, cleans it up, turns it into PDFs and searchable text, and keeps it organised, entirely on the phone by default.

It combines four tools that people normally juggle separately:

1. A **document scanner** that finds the page, straightens it and makes it readable.
2. A **PDF toolkit**: merge, split, compress, rotate, reorder, extract, convert.
3. An **OCR engine** that reads **Arabic, Turkish and English**, with correct right-to-left handling.
4. A **local document library** with search that looks inside the text of documents.

The purpose is to be the app people trust with their most ordinary and most sensitive paperwork: contracts, invoices, identity copies, lecture notes. It must be fast, reliable and calm, and it must never send a document anywhere without a clear, explicit yes.

Doxora is not a clone of any existing scanner or PDF tool. It has its own identity (section 7), its own navigation and its own workflows.

## 3. Target users and their problems

| User | Typical documents | The problem Doxora solves |
|---|---|---|
| Students and researchers | Lecture notes, book pages, printed papers | Turning pages into clean, searchable, shareable PDFs quickly, then finding a sentence later |
| Office and administrative workers (Turkey, the Arab world) | Forms, official letters, stamped paperwork, ID copies | Fast, tidy scans of mixed Arabic, Turkish and English documents; merging many pages into one file |
| Freelancers and small-business owners | Invoices, contracts, receipts | Filing paperwork the moment it arrives; finding an invoice by what is written on it |
| Bilingual and diaspora families | Bilingual contracts, school and municipal documents | OCR that reads both scripts in one document and an interface that is native in each language |
| Anyone privacy-conscious | Medical, legal and financial papers | A tool that works offline and asks before anything leaves the phone |

**Problems the design is built against.**

- Arabic treated as an afterthought: wrong direction, broken joining, English layouts merely translated.
- Tools that need an account or an upload before they do anything useful.
- Scans that are crooked, shadowed or low-contrast, so OCR fails.
- Too many taps between "I have a page" and "I have a saved PDF".
- A library you can browse but not search by content.

The user population includes owners of mid-range Android phones, so performance and storage are first-class requirements, not polish.

## 4. Product principles

1. **Offline-first.** Every v1.0 feature works with no network. Version 1.0 is intended to ship without the `INTERNET` permission, which makes the privacy claim verifiable by anyone who inspects the app. **Changed in December 2026:** version 1.0.0 has the `INTERNET` permission, for the Document Assistant only. The other functions are built to work without a connection, but this was not tested on the phone.
2. **Privacy-first.** No accounts, no analytics, no advertising identifiers, no third-party SDKs that phone home. Documents live in app-private storage. Nothing is uploaded automatically. Any online processing (Phase 12) needs explicit, per-request consent and states what is sent and where. **As built in 1.0.0:** before the text of a document goes to the Document Assistant, the app asks and names what is sent and to which server.
3. **Three languages, equally.** English, Turkish and Arabic are designed together. Interface language and OCR language are independent. The brand name is **Doxora** in every language.
4. **Few taps.** A single-page scan to saved PDF takes four taps. Defaults carry the work.
5. **Non-destructive.** Original photos are never modified. Crop, filter and rotation are parameters applied on export.
6. **Honest feedback.** Determinate progress where work is measurable, clear errors with a recovery action, undo instead of confirmation where possible.
7. **Calm and precise.** One dominant action per screen. Motion confirms what happened or what was found, and nothing else.
8. **Small and boring dependencies.** Few packages, each justified, licence-checked and pinned. No dependency is added without approval.
9. **Reduced motion and accessibility are requirements,** not later improvements.

## 5. Feature inventory

The "Implementation" column shows the state of version 1.0.0 on **2026-12-28**, in the words of section 1; until document version 1.0.76 it said PLANNED for every feature except B10. "Approved" means that your approval is recorded in the task. The "Design" column shows what has been designed in `design-preview/`. The "Release" column is the planned first release containing the feature.

Releases: **MVP** = internal alpha (end of Phase 8); **1.0** = first production release (Phase 11); **1.1** = optional online processing (Phase 12); **1.x** = later (Phase 13).

### A. Smart scanner and image processing

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| A1 | Camera capture with a custom interface | MVP | DESIGNED | BUILT (P6-T1, P6-T2) |
| A2 | Live document edge and four-corner detection | MVP | DESIGNED | BUILT, approved 2026-12-08 (P6-T3) |
| A3 | Auto-capture when the page is stable | MVP | DESIGNED | BUILT, approved 2026-12-08 (P6-T4) |
| A4 | Multi-page scanning session | MVP | DESIGNED | BUILT, approved 2026-12-08 (P6-T5) |
| A5 | Import photos from the gallery | MVP | Not designed | NOT BUILT for a scan (P6-T7). Pictures can be imported as documents of the library (P5-T5) |
| A6 | Perspective correction | MVP | DESIGNED | BUILT (P7-T1) |
| A7 | Crop editor with draggable corners and loupe | MVP | DESIGNED | BUILT, approved 2026-12-08 (P7-T2) |
| A8 | Enhancement filters (Original, Color, Grayscale, Black and white; decision D-36) | MVP | DESIGNED | BUILT, approved 2026-12-08 (P7-T3); the Color filter is called Auto in the app |
| A9 | Shadow removal, brightness, contrast | MVP | DESIGNED | BUILT, approved 2026-12-08 (P7-T3) |
| A10 | Rotate pages | MVP | DESIGNED | BUILT, approved 2026-12-08 (P7-T2, P7-T5) |
| A11 | Reorder, delete and add pages | MVP | DESIGNED | BUILT, approved 2026-12-08 (P7-T5) |
| A12 | Signature scan-frame animation and haptics | MVP | DESIGNED (motion board) | NOT BUILT as designed (P6-T6); the shutter shows the ring of auto-capture |
| A13 | **Magic Color** filter: colour kept, paper evened and whitened, ink contrast raised (requirement E9; **optional and never on by itself**, decision D-36) | MVP | Not designed | BUILT, approved 2026-12-08 (P7-T3) |
| A14 | **Sharpness** control next to brightness and contrast (E9; not in the approved design, so it needs the designer's approval first) | MVP | Not designed | BUILT, approved 2026-12-08 (P7-T3) |
| A15 | **Reset** the crop, and reset every adjustment, back to the original capture, which is never changed (E9) | MVP | Not designed | BUILT, approved 2026-12-08 (P7-T2, P7-T3) |
| A16 | **Replace** a page of a scan: recapture it or take another picture from the gallery (E9) | MVP | Not designed | BUILT IN PART: a page can be taken again (P7-T5); a picture from the gallery cannot replace it |
| A17 | **Add pages to an existing scan** later, not only during the session that made it (E9) | MVP | Not designed | BUILT, approved 2026-12-08 (P7-T5) |
| A18 | **Choose the pages to include**, and preview the whole document, before saving (E9) | MVP | Partly designed (review screen) | BUILT IN PART: pages are chosen and previewed for each export (P8-T2); the choice is not kept with the scan (P7-T8) |
| A19 | **Export single pages of a scan as images** at full quality, besides the PDF (E9) | MVP | Not designed | BUILT, approved 2026-12-09 (P8-T2) |

### B. PDF tools

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| B1 | Images to PDF, save and share | MVP | DESIGNED | BUILT IN PART: the pages of a scan (P8-T1, P8-T2, approved); pictures from the gallery are not turned into a PDF |
| B2 | Merge PDFs | MVP | DESIGNED | BUILT, approved 2026-12-11 (P8-T4) |
| B3 | Split PDF | MVP | Not designed | BUILT, approved 2026-12-12 (P8-T5) |
| B4 | Compress PDF | MVP | DESIGNED | BUILT, tested on the phone 2026-12-13 (P8-T8) |
| B5 | Rotate and reorder pages | MVP | Not designed | BUILT, tested on the phone 2026-12-12 and 2026-12-13 (P8-T6, P8-T6b) |
| B6 | Extract or delete pages | MVP | Not designed | BUILT, accepted 2026-12-13 (P8-T7) |
| B7 | PDF to images | Post 1.0 *(deferred by you on 2026-12-13)* | Not designed | DEFERRED |
| B8 | Import and preview PDFs | MVP | Not designed | BUILT, approved 2026-12-10 (P8-T3) |
| B9 | Searchable PDF (invisible text layer from OCR) | 1.0 | DESIGNED (entry point) | NOT BUILT (P9-T9) |
| B10 | Password-protected PDFs | DECIDED 2026-12-13 (D-20) | Policy per tool, see P8-T11 | IMPLEMENTED (viewer, merge, split, rotate; the other three refuse) |

### C. OCR

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| C1 | On-device text recognition for Arabic, Turkish and English | 1.0 | DESIGNED | BUILT (P9-T1); Arabic is a labelled beta |
| C2 | View recognised text with per-paragraph direction | 1.0 | DESIGNED | BUILT (P9-T4) |
| C3 | Copy and export as text file | 1.0 | DESIGNED | BUILT (P9-T5) |
| C4 | Find within recognised text | 1.0 | DESIGNED | BUILT (P9-T8) |
| C5 | OCR language chosen independently of interface language | 1.0 | DESIGNED | BUILT (P9-T4) |
| C6 | Low-confidence word marking and correction | 1.0 | DESIGNED | BUILT IN PART: correction by hand (P9B); no marks on uncertain words |
| C7 | Language pack management | 1.0 | Not designed | NOT BUILT; the three languages are inside the app |

### D. Document manager

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| D1 | Browse recent and all documents (list and grid) | MVP | DESIGNED | BUILT (P5-T6) |
| D2 | Search by name | 1.0 | DESIGNED | BUILT (P5-T6) |
| D3 | Search inside document text | 1.0 | DESIGNED | BUILT (P9-T7, P9-T8) |
| D4 | Filter by type, date and source; sort | 1.0 | DESIGNED | BUILT IN PART: by type, and six orders; not by date or source |
| D5 | Rename and delete with undo; trash | MVP (basic), 1.0 (trash) | DESIGNED | BUILT (P5-T6, P10-T4) |
| D6 | Organise (folders or tags) | OPEN (decision D-19) | Not designed | NOT BUILT |
| D7 | Document details | 1.0 | Not designed | NOT BUILT |
| D8 | Share as PDF, images or text | MVP | DESIGNED | BUILT IN PART: a document as its file, a scan as PDF or images (P8-T2), recognised text as a text file (P9-T5) |
| D9 | "Open with Doxora" for PDFs and images from other apps | 1.0 | Not designed | NOT BUILT |
| D10 | Storage usage and cleanup | 1.0 | Not designed | NOT BUILT |
| D11 | Multi-select actions (merge, share, delete) | 1.0 | DESIGNED | BUILT (P5-T6, P8-T4) |

### E. Platform and experience

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| E1 | Interface languages English, Türkçe, العربية: device language on the first launch, change in Settings, instant switch, persistence | MVP | Specified | IMPLEMENTED, approved 2026-12-04 (P1-T1) |
| E2 | Correct right-to-left layout and mixed-script text | MVP | DESIGNED | BUILT: right-to-left screens in Arabic; no helper for mixed text (P1-T3) |
| E3 | Light, dark and system themes from the approved tokens | MVP | DESIGNED | BUILT (P2-T5) |
| E4 | Reduced-motion support | MVP | DESIGNED | BUILT (P2-T6, record [0016](decisions/0016-motion-system.md)); tests only |
| E5 | Android per-app language setting | 1.0 | Not designed | NOT BUILT |
| E6 | Settings, privacy statement, open-source licences | MVP | Not designed | BUILT IN PART: language and theme; no privacy statement and no licence page |
| E7 | Tablet and foldable layouts (navigation rail) | 1.0 | Specified | BUILT IN PART: a navigation rail from 600 dp, by tests; not seen on a tablet |
| E8 | **First-launch animated onboarding** (approved requirement, 2026-12-04): shown automatically once after install; an animated identity intro plus five feature scenes (Smart Scanner, Image Enhancement, PDF Tools, OCR, Document Library); Skip and Get Started; completion stored locally; replayable from Settings; English, Turkish, Arabic and right-to-left; **no language chooser at launch** | MVP (foundation), 1.0 (all five scenes) | Not designed (storyboard task P3-T0) | NOT BUILT; the feature scenes are deferred to after 1.0 (2026-12-13) |
| E9 | **A complete scanning workflow of the class of CamScanner** (approved requirement, 2026-12-07): smart camera capture, a crop and geometry editor, image enhancement that keeps the original, a multi-page editor, and export to one PDF or to page images saved into the Files system. Built across Phases 6, 7 and 8, each capability in its own task, in five separate modules (section 8.3.1). The map is section 10.4. | MVP | Partly designed | BUILT IN PART; the map in section 10.4 shows the tasks, and section 11 their state |

### F. Optional backend

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| F1 | FastAPI service, stateless, no document storage | 1.1 | Not designed | BUILT IN PART: a stateless service for the Document Assistant (record in Phase 12); no OCR on the server |
| F2 | Online OCR with per-request consent | 1.1 (earlier if gate G-OCR fails) | Consent UX not designed | NOT BUILT |
| F3 | Capabilities endpoint and client negotiation | 1.1 | n/a | NOT BUILT |

### G. Advanced document intelligence

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| G1 | Dates, amounts and names extraction | 1.x | Not designed | DEFERRED |
| G2 | Document classification | 1.x | Not designed | DEFERRED |
| G3 | Table extraction | 1.x | Not designed | DEFERRED. Text recognition rebuilds simple tables (P9B); on real pages 1 of 8 |
| G4 | Summarisation | 1.x | Not designed | BUILT early, online, as the Document Assistant (record in Phase 12) |
| G5 | Questions answered from one document, with page numbers *(added 2026-12-28; built with the Document Assistant)* | 1.0.0 | Not designed in `design-preview/` | BUILT, online (record in Phase 12) |

## 6. Current project state

Section 6.0 describes version 1.0.0. Sections 6.1 to 6.3 are the starting point, verified from the repository, the toolchain and the connected environment on **2026-12-03**, and are kept as they were written.

### 6.0 Version 1.0.0 on 2026-12-28

| Area | Fact | Evidence |
|---|---|---|
| App | 277 Dart files in `mobile/lib`, in the features scanner, editor, documents, PDF viewer, PDF tools, OCR, assistant, export, home and settings | Commit `eb8923a` |
| Data on the phone | SQLite through Drift, schema version 4, with a stored schema of every version | `mobile/drift_schemas/` |
| Server | FastAPI service with three routes (health, summary, question), hosted on Render | `backend/`, `render.yaml` |
| Automated tests | App: 2,675. All passed on 2026-12-27. On 2026-12-28, from a clean copy of the source, 2,674 passed and one failed because of its own timing (record in Phase 9). Server: 37 passed | Records in Phase 9 |
| Static checks | `flutter analyze` without issues, `dart format` without changes (2026-12-28). `ruff` was not run | Record in Phase 9 |
| Final APK | `Doxora-1.0.0.apk`, 69,097,558 bytes, SHA-256 `5f9ee92d…36a3adbe`; package `com.doxora.app`; Android 7.0 (API 24) or newer, arm64 only; permissions `CAMERA` and `INTERNET`; debug signature | Checksum file in `delivery/` |
| Repository | Private GitHub repository, `main`. Commit `eb8923a` holds 2,158 files | Pushed and compared on 2026-12-28 |

**What was tested, and what was not**

| Area | Tested | Not tested |
|---|---|---|
| Final build on the TECNO CM5 | Installation over an earlier version with 83 documents kept; start; Turkish and Arabic interface; recognition in three languages; seven PDF functions; the assistant with a summary and two questions | The English interface; any other phone |
| Scanner | During development, by hand on the phone (2026-12-08): automatic capture, several pages, crop, filters, page management. With the final build: the camera opens | **With the final build, a saved scan is not confirmed**: it was reported, and it was not found in the library. The other functions were not repeated |
| Text recognition | 22 real printed pages and generated pages, measured against a checked transcription | Photographs taken with the phone's camera; handwriting |
| Connection | The assistant online, and a refused access code | Use of the app without a connection; time-outs and a sleeping server on the phone |
| Accessibility | Text at twice the size and small screens, by automated tests | TalkBack; large text on the phone |
| Sharing | The system share sheet opens with the right file | A file received by another app |

Known problems of the final build are listed in `docs/measurements/final-device-2026-12-28/README.md`, section 6.

### 6.1 What existed at the start (2026-12-03)

| Area | Fact | Evidence |
|---|---|---|
| Flutter app | The unmodified Flutter counter starter. Title "Flutter Demo". Not Doxora yet. | `mobile/lib/main.dart` is the only source file |
| Mobile dependencies | `material_ui ^1.1.0` (locked 1.12.0), `cupertino_icons ^1.0.8`, `flutter_lints ^6.0.0` (dev) | `mobile/pubspec.yaml` |
| Mobile tests | One test: the starter's counter smoke test | `mobile/test/widget_test.dart` |
| Android configuration | `applicationId` and namespace `com.example.document_app`; label `document_app`; minSdk 24, compileSdk 36, targetSdk 36 (Flutter 3.50 defaults); NDK 28.2.13676358; release builds signed with the **debug** key; no permissions declared | `mobile/android/app/build.gradle.kts`, `AndroidManifest.xml`, Flutter SDK `FlutterExtension.kt` |
| Android build toolchain | AGP 9.3.1, Gradle 9.5.0, Kotlin plugin 2.4.20, Java 17 source and target, flags `android.newDsl=false` and `android.builtInKotlin=false` | `settings.gradle.kts`, `gradle-wrapper.properties`, `gradle.properties` |
| Platform folders | `ios/`, `macos/`, `linux/`, `windows/`, `web/` exist but are not product targets | `mobile/` |
| Backend | A Python package skeleton of 18 empty `__init__.py` files (`api/v1/endpoints`, `core`, `models`, `ocr/{engines,extractors,languages}`, `processing/{image,pdf,scanner}`, `repositories`, `schemas`, `services`, `utils`). No `requirements.txt`, no `pyproject.toml`, no `main.py`. The virtual environment contains only `pip`. `backend/tests/` is empty. | `backend/` |
| Documentation | `docs/ARCHITECTURE.md` is a short pointer to this roadmap and the decision records; `docs/decisions/0000-template.md` is the decision record template (both added by P0-T5) | `docs/` |
| Design assets | Approved identity and motion system as HTML boards and PNG exports; 105-check token verification passing; 15 logo SVG sources (1 withdrawn proposal archived) | `design-preview/` |
| Version control | Git 2.55.0. Branch `main`, backed up to a private GitHub repository `Doxora` (remote `origin`, verified by a fresh clone on 2026-12-04). **Initial commit `7f489d0` contains the 228 baseline files plus this roadmap.** A repository-local author identity was set on 2026-12-03; global Git configuration is unchanged. A root `.gitignore` covers Flutter, Dart, Python, Android, signing material and secrets. A root `.gitattributes` sets the LF line-ending policy (P0-T4). | `git status`, `.gitignore`, `.gitattributes` |

### 6.2 Toolchain and environment

| Item | Value |
|---|---|
| Flutter / Dart | 3.50.1 (stable) / 3.14.0 |
| Android SDK | 37.0.0 (platform android-37, build-tools 37.0.0), licences accepted |
| Java | OpenJDK 25.0.4.1 (Android Studio runtime) |
| Python | 3.13.15 (backend virtual environment) |
| Node | 26.10.0 (design tooling scripts only; no Node packages) |
| OS | Windows 11 (25H2) |
| Reference device | TECNO CM5 (retail name CAMON 40), Android 16 (API 36), arm64-v8a, about 7.5 GiB RAM, 4 KB memory pages. Verified on 2026-12-04 over `adb` and `flutter devices`; details in the Phase 0 record. |
| Known unrelated warning | Flutter doctor reports Visual Studio components missing. Windows desktop is not a product target. |

### 6.3 What did not exist at the start (2026-12-03)

No localization, theme, navigation, fonts, icons or launcher icon in the app. No camera, scanning, image processing, PDF, OCR or storage code. No backend code or dependencies. No tests beyond the starter's. No signing configuration for release. No privacy policy, store listing or Play Console app. No CI. No remote repository.

## 7. Approved visual identity

Approved on 2026-12-03. The authoritative source is `design-preview/tokens/doxora.tokens.json` (version 1.0.0, status approved). Everything below is a summary; if they ever disagree, the token file wins. Verified by `design-preview/tokens/verify-tokens.js`: 105 checks, all passing (decisions, generated files, light and dark contrast, reduced motion).

### 7.1 Approved decisions

1. The **D-frame** mark, including its optical-size variants (standard, small, micro).
2. **Petrol** `#0E6B73` is the primary brand colour.
3. **Amber** `#F7BD2F` is the exclusive "document found" accent: page edges, search matches, the scan trigger. Never a status colour.
4. **Warning** `#B54A00` is a separate semantic colour.
5. **Information** uses Petrol.
6. **Readex Pro** for English, Turkish and Arabic, subject to licence verification (done: SIL Open Font License 1.1) and **local bundling** (never downloaded at runtime).
7. The motion **duration scale** and the **signature scan-frame animation**.
8. The wordmark is **Doxora** in every interface language. It is never translated or transliterated, and is isolated as a left-to-right run inside right-to-left text.

### 7.2 Colour (light / dark)

| Role | Light | Dark |
|---|---|---|
| Canvas | `#F2F5F4` | `#0A1214` |
| Surface | `#FFFFFF` | `#111C1F` |
| Text primary / secondary / tertiary | `#0F1C1E` / `#4A5E60` / `#5F7274` | `#E7F0EF` / `#A3B7B8` / `#8AA0A2` |
| Primary (Petrol) | `#0E6B73` | `#5BC4CC` |
| Primary container | `#D6EAEB` | `#12383D` |
| Marker (Amber) | `#F7BD2F` | `#F7BD2F` |
| Success | `#1E7B3A` | `#5FD083` |
| Warning | `#B54A00` | `#FF9B5E` |
| Error | `#C0392F` | `#FF8A80` |
| Information | Petrol | Petrol |
| Control outline (`border.strong`) | `#738789` | `#5F797C` |

The control outline exists because verification showed that the decorative outline (`border.default`) is only 1.3 to 1.6:1 and cannot identify a field or chip; `border.strong` meets 3:1 on every surface it touches. All text and container pairs meet 4.5:1 in both themes. The tightest is light `text.tertiary` on canvas at 4.62:1.

### 7.3 Typography

**Readex Pro**, one family designed with matching Latin and Arabic letterforms, including Turkish glyphs. Licence: SIL OFL 1.1, verified 2026-12-03 from Google's font repository (copyright "The Readex Pro Project Authors"; reserved font name "RevReading Lexend"). Weights used: 400, 500, 600, 700. The Google source is a variable font with weight and expansion axes; the bundling plan is static instances of the four weights unless the variable file proves reliable (decision D-10).

Scale (dp, size / line height): display 28/34, title 20/26, headline 16/22, body 15/22, reading 16/26, body small 13.5/20, label large 15/20, label 13.5/18, caption 12/16. Arabic runs one step larger with 15% more line height, no letter-spacing, no uppercase, no italics. Numerals are Western (0 to 9). Turkish casing is locale-aware (i to İ, ı to I).

### 7.4 Shape, space, depth

Radius scale 6, 12, 16, 20, 28, full. Spacing on a 4 dp grid. Screen gutter 16 dp (20 dp from 600 dp wide). Touch targets never below 48 dp. Elevation is tonal first; shadows only for floating elements (raised, floating, modal, sheet).

### 7.5 Motion

Durations: instant 0, fast 120, base 200, moderate 280, slow 400, signature 520 ms. Curves: standard, enter, exit, settle, lock (the only one that overshoots, by about 3%), linear. The **signature animation** is the corner frame finding, holding, locking and releasing a page: glide 280 ms, hold 700 ms, lock 520 ms, flash 120 ms, flatten 200 ms, flight 280 ms, badge bump 200 ms, 1,720 ms in total. **Reduced motion** (Android "Remove animations", reported by Flutter as `MediaQuery.disableAnimations`) collapses every duration to zero; state, text and haptics remain.

### 7.6 Where the identity lives

| Artifact | Path |
|---|---|
| Token source of truth | `design-preview/tokens/doxora.tokens.json` |
| Brand identity board | `design-preview/brand.html` |
| Motion design board | `design-preview/motion.html` |
| Token reference | `design-preview/tokens.html` |
| Screen previews | `design-preview/{home,scanner,editor,tools,library,ocr}.html` |
| Editable logo sources | `design-preview/brand/svg/` |
| Token verification report | `design-preview/tokens/verification-report.txt` |
| Rendered boards (PNG) | `design-preview/png/` |

## 8. Target architecture

### 8.1 Shape of the system

```
+--------------------------- Android app (Flutter) ----------------------------+
|  presentation   screens, widgets, controllers          (features/*)          |
|  domain         entities, repository and engine interfaces (only where logic)|
|  data           repositories, database, file store, engine adapters          |
|  core           design system, locale, storage, native bridge, errors        |
|                                                                              |
|  native layer (Kotlin, only if the spike decides so): camera analysis,       |
|  OpenCV, PDF manipulation. Typed bridge generated with Pigeon.               |
+-------------------------------------+----------------------------------------+
                                      |  optional, consented, Phase 12 only
                                      v
                       +--- FastAPI backend (Python) ---+
                       |  stateless OCR and analysis    |
                       |  no accounts, no storage       |
                       +--------------------------------+
```

**As built in 1.0.0.** The app has the four layers above. The native part is one small Kotlin bridge to Tesseract, plus calls for storage and memory; Pigeon and OpenCV are not used, because page finding and image processing are written in Dart. The server is the one of the Document Assistant: it receives the text of one document over HTTPS, asks Google Gemini, returns the answer and stores nothing. It does no OCR.

The backend is a **separate server**. It never runs on the phone. Every capability it offers has a local equivalent or is explicitly marked online-only, and the app is fully usable without it.

### 8.2 Mobile responsibilities

- Camera, detection, perspective correction, enhancement, PDF operations, OCR, storage and search all run on the device.
- A **document** is an ordered list of **pages**. A page keeps its original photo and its edit parameters (corners, filter, rotation, brightness, contrast). Processed images and PDFs are rendered from those parameters; the original is never changed.
- Heavy work runs off the UI thread (Dart isolates for Dart code, native threads for Kotlin code). Detection never blocks drawing.
- All user-visible text comes from localization. All colours, radii, spacing and durations come from the design tokens. A test enforces both once the design system exists.

### 8.3 Engine interfaces (the seams that make the plan safe)

Capabilities that depend on an unresolved technical choice sit behind interfaces, so a decision can change without touching screens:

| Interface | Purpose | First implementations |
|---|---|---|
| `DocumentRepository` | Create, read, update, delete documents and pages | Drift database plus file store |
| `PageDetector` | Find the page quad in a camera frame | Chosen by spike S1 |
| `ImageProcessor` | Perspective transform, filters, thumbnails | Chosen by spike S1 |
| `PdfEngine` | Build, merge, split, rotate, reorder, extract, compress, render | Chosen by spike S3 |
| `OcrEngine` | Recognise text with language, boxes, confidence and direction | Local engine from spike S2; `RemoteOcrEngine` in Phase 12 |
| `Clock`, `HapticsService`, `PermissionService` | Test seams for time, touch feedback, permissions | Thin platform wrappers |

### 8.3.1 The scanner as five modules (requirement E9)

The scanner is not one feature. It is five modules that meet only at the interfaces below, so each can be built, tested and replaced alone. **Pictures never cross a module boundary as bitmaps: files, paths and small parameter records do.** That is what keeps a long session from holding every page in memory.

| Module | Where | Interface | Takes | Gives | Never |
|---|---|---|---|---|---|
| Camera capture | `features/scanner/data` | `CameraSource` | torch, focus, shutter | the full-resolution JPEG of a capture as a file, its orientation, and a stream of small preview frames | decodes a full-size picture in Dart; knows about pages or documents |
| Document detection | `core/image` (per spike S1) | `PageDetector` | one downscaled preview frame | four corners (0 to 1) and a confidence | runs on the UI thread; touches the camera or storage |
| Image processing | `core/image` (per spike S1) | `ImageProcessor` | an original file and a parameter record (corners, rotation, filter, brightness, contrast, sharpness) | a preview of at most 1,600 px, a thumbnail, a full-resolution JPEG written to a file | edits an original in place; keeps pictures between calls; has state |
| Page management | `features/editor/domain` and the `pages` table (task P6-T0) | `PageSession` over `DocumentRepository` | add, remove, replace, reorder, rotate, change parameters | the ordered list of page records (id, position, original path, parameters, cache and thumbnail paths) | holds pixels; decodes images |
| PDF export | `core/pdf` (per spike S3) | `PdfEngine` | the ordered paths of page images, page size and margins | a PDF written through a temporary file, and page images exported as files | loads the whole document; recompresses a page that did not change |

Rules: the user interface talks to page management and to the modules it needs, never to a plugin; the scanner saves through `DocumentRepository` and changes nothing in the Files screen except what a scan needs to be listed (its first page as the picture); every module has a fake for tests. The Files system keeps working as it is: the only change to it is additive (schema version 2, with a real migration test from the version 1 snapshot).


### 8.4 Local storage layout

App-private files only. Nothing is written to shared storage except through the system share sheet or the Storage Access Framework, at the user's request. The app never requests broad file access.

```
<app documents dir>/
  doxora.db                  SQLite via Drift (documents, pages, settings, search index)
  pages/<documentId>/
    original/<pageId>.jpg    untouched capture or import
    thumb/<pageId>.jpg       small preview
  exports/<exportId>/        generated PDFs and images awaiting share
  trash/                     soft-deleted documents until purged
```

### 8.5 Backend role (Phase 12, optional)

A stateless FastAPI service: it receives images with an explicit language list, runs OCR and optional analysis in memory, returns text and layout, and keeps nothing. No accounts. Requests are size- and time-limited, rate-limited, never logged with content, and made only after per-request consent. Python 3.13 packages needed for this (FastAPI, Uvicorn, Pydantic, PaddleOCR, PaddlePaddle, ONNX Runtime, OpenCV headless) publish Python 3.13 wheels; runtime behaviour is verified in Phase 12, not assumed.

### 8.6 Target repository layout

*Plan of 2026-12-03, kept as written. The layout as built is in the `README.md` at the root of the repository.*

```
Doxora/
  .gitignore                      exists
  .gitattributes                  exists (LF policy)
  docs/
    DOXORA_DEVELOPMENT_ROADMAP.md this file
    ARCHITECTURE.md               exists: short pointer to this roadmap and the records
    decisions/                    exists: 0000-template.md; records numbered from 0001
    RELEASE_RUNBOOK.md            Phase 11
  design-preview/                 exists: approved identity, tokens, boards
  mobile/                         exists (Flutter starter)
    lib/
      main.dart                   bootstrap only
      app/                        app widget, router, shell
      l10n/                       ARB files and generated localizations
      core/
        design/                   tokens, theme, components, motion
        locale/  storage/  native/  pdf/  ocr/  errors/  utils/
      features/
        onboarding/  home/  scanner/  editor/  documents/
        pdf_tools/  ocr/  settings/
    assets/fonts/                 Readex Pro static weights and OFL text
    android/                      native code only if a spike requires it
    test/  integration_test/  tool/   (token generator, checks)
  backend/                        exists (skeleton)
    app/ main.py, api/v1/endpoints/, core/, schemas/, services/, ocr/engines/
    tests/  requirements.txt (or pyproject.toml)
  tools/                          exists: check.ps1, the local verification script (P0-T8)
  spikes/                         Phase 4 only: isolated experiments, never imported by the app
```

Folders are created by the task that first needs them. No empty scaffolding is added in advance.

## 9. Working methodology

Doxora is built **one small task at a time**. The loop never changes:

1. **Propose.** I propose exactly one small implementation task.
2. **Explain.** I state which files will be created or modified, which will not be touched, and why.
3. **Approve.** You review and approve (or adjust) it. Nothing starts without approval.
4. **Implement.** I implement only that task.
5. **Test and report.** I run the checks, report the results and any problem exactly as it happened.
6. **Update and continue.** We update this roadmap, then move to the next task.

**Never implement multiple phases without approval.** Only one phase is active at a time. A task never reaches into the next phase.

### 9.1 What a task proposal contains

| Item | Content |
|---|---|
| ID and title | For example P1-T1, Language foundation |
| Objective | One sentence |
| Why now | The dependency or risk that puts it here |
| Files created / modified | Exact paths |
| Files deliberately untouched | Especially `mobile/android/`, unless the task is about it |
| Dependencies | Exact package names and versions, each needing approval |
| Tests and checks | The exact commands and device steps |
| Acceptance criteria | Measurable, copied from the phase |
| Risks and stop rules | What would make me stop and report instead of improvising |
| Rollback | How to undo it (a single commit revert) |

### 9.2 Task rules

- **Size.** A task fits in one working session, touches a small set of files, is testable on its own and can be reverted as a unit.
- **Definition of Ready.** The task is in this roadmap, its dependencies are approved, its files are listed, and its acceptance criteria are measurable.
- **Approval is required for:** every task; every new dependency (package name and version); any change under `mobile/android/` beyond the task's stated files; changing the application ID; changing the architecture; changing this roadmap's scope.
- **Stop rule.** If a test, analysis or build fails, I stop and report the exact error. I do not hide it, work around it or make unrelated changes to make it pass.
- **Inspect, do not assume.** Before a task, I read the actual files it touches.
- **Preserve what works.** The existing Android configuration is changed only by a task that says so and is approved.

### 9.3 Standard verification

Run at the end of every mobile task, and the results are reported verbatim:

```
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```

Backend tasks use `ruff format --check`, `ruff check` and `pytest`. `tools/check.ps1` runs all of these (`powershell -NoProfile -ExecutionPolicy Bypass -File tools\check.ps1`; `-SkipBuild` for quick loops, `-Strict` for release checks). While the backend has no code, tools or tests, its steps are reported as SKIP with the reason; SKIP is not PASS. Device checks (reference device) are listed in each task. Every task report states: files created and modified, dependencies added with exact versions, the commit hash, test and build results, and unresolved issues.

Design tokens: after any edit of `design-preview/tokens/doxora.tokens.json`, run `dart run tool/gen_tokens.dart` from `mobile/` and commit the regenerated `lib/core/design/tokens.g.dart`; the token tests fail until it is done. The size of `app-debug.apk` on disk is only a rough figure: a live `flutter run` session overwrites the same file with an arm64-only build, and the file keeps unused space between builds (at P2-T4 its entries added up to 76.0 MB while the file was 163.2 MB). To see what an asset adds, read its entry with `unzip -v`.

### 9.4 Version control workflow

- `main` always builds and passes its tests.
- Each task is one commit with the message format `P<phase>-T<task>: <summary>`, ending with the required attribution line. Commits are made only after you approve the task.
- Milestones are tagged: `m1-foundation`, `m2-decisions`, `m3-mvp-alpha`, `m4-beta`, `v1.0.0`.
- Secrets, keystores, `.env` files and local properties are never committed (enforced by `.gitignore`, verified by a scan in Phase 0).
- No force-push, no history rewriting, once a remote exists.
- The private GitHub repository `Doxora` (remote `origin`) is the off-machine backup. Commits are pushed with a plain `git push` only after you approve them, and the repository stays private; making it public needs your explicit approval and a review of the history (see the P0-T6 record).

### 9.5 Decision records

Anything that changes architecture, a dependency family or a user-visible behaviour is recorded as a short decision record in `docs/decisions/NNNN-title.md` (context, options, evidence, decision, consequences). Section 13 lists what is still open. Technical choices that depend on measurement are settled by the Phase 4 spikes, with data, not by opinion.

### 9.6 Global Definition of Done

A task is done only when all of these are true:

1. Its acceptance criteria are met and the evidence is recorded in the task report.
2. `dart format`, `flutter analyze` and `flutter test` pass with zero issues, and the debug APK builds.
3. New behaviour has automated tests. Visible behaviour is checked on the reference device when the task says so.
4. No hard-coded user-visible strings or design values (once the design system exists).
5. Documentation and this roadmap are updated, including the change log.
6. No unrelated change, no new unapproved dependency, no new permission without approval.
7. You have reviewed and approved the result.

### 9.7 Live development session (permanent rule, approved 2026-12-04)

While Doxora is being developed, the app stays running on the reference device (TECNO CM5), so every change can be seen at once.

- The app is started on the phone in a debug session, and the session is **left open**. It is not stopped or restarted without a reason.
- A change to Dart code or widgets is applied with **hot reload**. When a change needs a **hot restart** (for example `main()`, constants, enums or state initialisation) or a **rebuild** (a new package, native or Android files), I do it and say so. Changed ARB files need `flutter gen-l10n` first, then a reload.
- Each change is checked on the phone as soon as it is made. Testing does not wait for the end of a phase.
- If the phone disconnects or locks, or the preview fails, I report the cause plainly, for example "screen locked", "device unauthorized" or "build failed" with the error.
- **How it runs.** Claude Code cannot operate the Android Studio window. The session is the same Flutter tool Android Studio uses (`flutter run`, in machine mode), driven by a small controller script kept outside the repository, which also receives the reload and restart commands. Android Studio can still be used to read and edit the code, or to attach to the session with Flutter Attach. **Do not start a second run on the same phone from Android Studio while this session is open:** the second run replaces the first.
- **The phone.** It must be awake and unlocked for on-screen checks. Its screen timeout is 2 minutes, and a locked phone shows the lock screen over the app. Keeping it awake while it charges (Developer options, "Stay awake") is recommended; it is your setting to change.
- At the end of every task the debug APK is built (`flutter build apk --debug`), installed on the phone and tested there, in addition to hot reload during the work. Nothing moves to another task without your test and approval.
- The session ends when you ask, when the app is closed on the phone (swiping it away ends its debug session), when the tool is closed, or when a change forces a rebuild; a new session is then started.

## 10. Phase overview

### 10.1 Phases in order

| Phase | Name | Size | Release | Depends on | Exit gate |
|---|---|---|---|---|---|
| 0 | Project safety and baseline | S | n/a | none | First commit exists; a fresh clone builds |
| 1 | Flutter foundation and localization | M | n/a | 0 | App opens on Home; language switch in Settings works, persists, RTL correct |
| 2 | Brand identity and design system implementation | L | n/a | 1 | Tokens, fonts, themes, components verified by tests |
| 3 | App shell: navigation, settings, Home | M to L | n/a | 2 | Branded, accessible shell on the device; first-launch onboarding foundation |
| 4 | Technical spikes and architecture decisions | M to L | n/a | 3 | Decision records for camera/CV, OCR, PDF, storage |
| 5 | Local data foundation | M | n/a | 4 | Documents persist; Files list works |
| 6 | Smart scanner: capture and detection | L | n/a | 5 | Multi-page capture with live detection and the signature animation |
| 7 | Image processing: crop, perspective, enhance | L | n/a | 6 | Non-destructive edit pipeline meets quality and speed budgets |
| 8 | PDF engine and tools | L | **MVP, internal alpha** | 7 | Scan to PDF to library to share works end to end |
| 9 | On-device OCR and multilingual search | XL | 1.0 | 8 | Arabic, Turkish, English OCR meets thresholds; search inside documents |
| 10 | Document manager completion and polish | M | 1.0 | 9 | Library feature-complete |
| 11 | Hardening, security, accessibility, store readiness, **Google Play release** | L | **1.0** | 10 | v1.0.0 live on Google Play |
| 12 | Optional backend and online OCR | XL | 1.1 | 11 (earlier if gate G-OCR fails) | Consented online OCR works; privacy verified |
| 13 | Advanced document intelligence | XL | 1.x | 12 decision | Per-feature accuracy thresholds met |

Sizes are relative effort, not time: S is a few tasks, M roughly 6 to 10, L roughly 10 to 18, XL more. Calendar dates are added after Phase 3.

### 10.2 Why the order differs from the original list

*Written on 2026-12-03. Two points changed later: Phase 5 was started before the spikes of Phase 4, and a small server was built before the release (point 9), for the Document Assistant.*

The original list was: foundation, navigation, scanner, image processing, PDF, OCR, document manager, backend, intelligence, release. The order above changes it in these places, each for a technical reason:

1. **Project safety first (Phase 0).** The project had no version control. Nothing else is safe to start until a baseline exists.
2. **Localization before the design system (Phase 1 before 2).** Direction, plurals and number formats are the most expensive things to retrofit into finished screens.
3. **Design system before the shell (Phase 2 before 3).** Every later screen consumes the tokens, so they must exist and be verified first.
4. **A new spikes phase before any scanner code (Phase 4).** The hardest decisions (how to detect pages, which OCR engine reads Arabic well enough, which PDF library can manipulate existing files under an acceptable licence) are uncertain. Building around a guess would be expensive to undo. Measuring first is cheap.
5. **Storage before the scanner (Phase 5 before 6).** The scanner needs somewhere to save pages. The document manager is therefore **split**: the foundation (storage, basic list) comes early; the finished manager (search, filters, trash, share targets) comes after OCR, because search inside documents needs OCR text.
6. **Scanner and image processing stay separate (6 and 7).** Capture and detection are one problem (real-time, camera, battery); editing and enhancement are another (quality, memory). Keeping them apart keeps tasks small.
7. **PDF after processing (Phase 8).** PDF export consumes processed pages. "Images to PDF" is done first so the **MVP loop** (scan, edit, PDF, library, share) is closed as early as possible.
8. **OCR after PDF (Phase 9).** A searchable PDF needs the PDF engine, and OCR quality depends on the image processing. OCR engine selection still happens early, in Phase 4.
9. **Release before backend and intelligence (Phase 11 before 12 and 13).** Version 1.0 is fully offline, which gives the simplest and most credible privacy position. The backend is optional by definition, and it adds a network permission, a hosting cost and a store-compliance surface. Advanced intelligence was always described as a future expansion.
10. **Gate G-OCR can reorder this.** If the Phase 4 and Phase 9 measurements show that on-device Arabic OCR cannot meet its threshold, Phase 12 (online OCR) moves ahead of Phase 11 and becomes a release requirement for Arabic. That is the only condition under which the backend precedes release.
11. **The Play closed-test clock starts early.** New personal developer accounts need a closed test with at least 12 testers opted in for 14 continuous days before production access (see section 16). The test track is created at the end of Phase 8 so those 14 days overlap Phases 9 and 10.

### 10.3 Milestones

| Milestone | Reached at | Meaning |
|---|---|---|
| M0 Baseline | End of Phase 0 | Project is under version control and reproducible. **Reached 2026-12-04** at `5998681`; no tag was created. |
| M1 Foundation | End of Phase 3 | A branded, localized, accessible shell exists. **State 2026-12-28:** not declared; the onboarding foundation and the accessibility pass are missing. |
| M2 Decisions | End of Phase 4 | Technical unknowns replaced by measured decisions. **State 2026-12-28:** not declared; spikes S4 and S5 were not run. |
| M3 MVP alpha | End of Phase 8 | Scan, edit, PDF, library and share work end to end; internal testing track. **State 2026-12-28:** the functions exist; the 20 runs of P8-AC9 were not made and nothing was tagged. |
| M4 Beta | End of Phase 10 | Feature-complete for 1.0; closed testing |
| M5 v1.0 | End of Phase 11 | Production release on Google Play |
| M6 v1.1 | End of Phase 12 | Optional consented online OCR |

### 10.4 The complete scanning workflow (requirement E9): where each capability is built

*The column "Status in the plan" is the plan of 2026-12-07. State on 2026-12-28: every row is built except the pictures from the gallery, undo (P7-T7) and keeping the choice of pages with the scan (P7-T8).*

Approved 2026-12-07. The scanner must be a whole workflow, not a camera screen. **Nothing below is built before you approve it, and no task takes over another's work:** the order stays Phase 4 spikes, then 6, 7 and 8. Most of the workflow was already in the phases; this map shows where, and **only the rows marked amended or new change anything**.

| Capability asked for | Built in | Status in the plan | Proved by |
|---|---|---|---|
| Automatic document edge detection | P6-T3 (A2) | In the plan | P6-AC2, P6-AC3 |
| Four-corner detection (corners kept with the capture) | P6-T3, P6-T5, and the corners feed P7-T2 | In the plan | P6-AC3, P7-AC1 |
| Manual and automatic capture | P6-T2 (shutter and auto toggle), P6-T4 (auto-capture) | In the plan | P6-AC5 |
| Flash control | P6-T2, hints in P6-T8 | In the plan | P6-T2 tests on the device |
| Multi-page scanning sessions | P6-T2, P6-T5, P6-T8, and the `pages` table in **P6-T0 (new)** | Amended and new | P6-AC6, **P6-AC13** |
| Automatic crop | P7-T2 (auto-detect), from the corners of P6-T3 | In the plan | P7-AC1 |
| Four corners adjustable by hand | P7-T2 | In the plan | P7-T2 tests |
| Perspective correction | P7-T1 | In the plan | P7-AC1 |
| Rotation (crop editor and page) | P7-T2, P7-T5 | Amended | P7-AC4, P7-AC5 |
| Reset crop | P7-T2 | **Amended** | **P7-AC12** |
| Original, Color, Grayscale, Black and white, with a preview before they are applied | P7-T3 | In the plan | P7-AC2, P7-AC6 |
| **Magic Color**, **sharpness** | P7-T3 | **Amended.** Magic Color is optional and never on by itself (D-36); sharpness needs design approval | P7-AC2, P7-AC6 |
| Brightness, contrast | P7-T3 | In the plan | P7-AC2 |
| The original capture is kept; edits can be adjusted or reset | P7-T4 (non-destructive pipeline), P7-T7 (undo), reset in P7-T2 and P7-T3 | In the plan, reset **amended** | P7-AC4, P7-AC5, **P7-AC12** |
| Page thumbnails | P5-T4 (thumbnails), P7-T8 (grid) | In the plan | P7-AC8, **P7-AC11** |
| Drag-and-drop reordering, and a way without dragging | P7-T5 | In the plan | P7-AC8 |
| Delete and rotate single pages | P7-T5 | In the plan | P7-T5 tests |
| **Replace** a page | P7-T5 | **Amended** | P7-T5 tests |
| **Add more pages** to an existing scan | P6-T5 (append mode), P7-T5 | **Amended** | P6-T5, P7-T5 tests |
| **Choose the pages**, and preview the whole document before saving | P7-T8 | **Amended** | P7-T8 tests |
| Combine the chosen pages into one PDF | P8-T1 | Implemented (engine only; P8-AC6 pending your two-viewer test) | P8-AC6, **P8-AC13** |
| **Export single pages as images** | P8-T2 | **Amended** | **P8-AC14** |
| Save the result into the Files system | P7-T8 (the scan as pages), P8-T1 and P8-T2 (its PDF), through `DocumentRepository` | In the plan; the form of a scanned document is decision **D-35** | P8-AC8, P8-AC9 |

**What you can test on the phone, in order.** After Phase 6: scan several pages with live detection and see them survive a restart. After Phase 7: crop, correct, enhance, reorder, replace and delete pages, and reset any of it. After Phase 8: one PDF, or page images, in the Files list, and shared. Each phase ends on the TECNO CM5 with its measurements.

**Memory and quality rules for every task of the scanner.**

1. **A session holds records and thumbnails, not pictures.** Every capture is a JPEG file written at once; at most two full-size pictures are decoded at the same time (the page being processed and the next); thumbnails come from a cache limited in bytes. Large photos are decoded at reduced size unless the final render needs more.
2. **No quality is given away.** Capture keeps the camera's full JPEG resolution. Processing is a pure function of the original and a parameter record, run once from the original (never from an earlier result), so the only lossy step between the original and the page is one JPEG encode at a fixed, high quality (the value is set from the Phase 4 corpus). A page that has not been edited goes into the PDF with its original JPEG bytes, unchanged.
3. **PDF and page export stream** page by page through a temporary file that replaces the target only when complete.
4. **Everything is measured on the TECNO CM5**, in profile mode, five runs with the median and the worst case, against the budgets of section 12.2, plus the three large-session criteria added here: P6-AC13, P7-AC11 and P8-AC13.
5. **Offline.** No step needs a network; no package is added without your approval and a decision record.

**Open points for your decision.** D-35 and D-36 were decided by you on 2026-12-07 (see section 13); what is still open is the designer's approval of the sharpness control and of the editor board with the decided filter set (Auto and Document of the approved board are not in your list, so they are not planned; tell me if you want them kept). The spikes S1 and S3 gain two measurements each (see their rows), and the scanner dependencies (D-12, D-15) stay undecided until the spikes have run.


---

## 11. Phases

Every phase lists the same nine items. Acceptance criteria are numbered (for example P1-AC3) so reports can cite them. Thresholds marked **proposed** are calibrated in Phase 4 and fixed by a decision record.

### Phase 0: Project safety and baseline

| | |
|---|---|
| Status | **Completed 2026-12-04.** All tasks (P0-T1 to P0-T8) and acceptance criteria are met, and you approved closing the phase. Initial commit `7f489d0` (baseline plus roadmap, repository-local identity); fresh-clone build verified (P0-T2); line-ending policy `d5da8fe` (P0-T4); decision-record template and architecture pointer `ad9bb54` (P0-T5); off-machine backup on a private GitHub remote (P0-T6); reference device verified `84dbd8f` (P0-T7); local check script `5762808` (P0-T8). |
| Size | S |
| Depends on | Nothing |

**Objective.** A recoverable, reproducible baseline: the untouched working application and the approved design assets under version control, verified to rebuild from a fresh clone.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P0-T1 | Create the initial commit of the staged baseline (228 files) together with this roadmap, using a repository-local identity | Done 2026-12-03, commit `7f489d0` |
| P0-T2 | Fresh-clone verification: clone to a temporary folder, then `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Proves Gradle wrapper files (ignored by the Flutter template) regenerate and nothing required was left out | Done 2026-12-03: all four commands exit 0 (record below) |
| P0-T3 | Include this roadmap in the initial commit (approved 2026-12-03, replaces the earlier plan for a second commit) | Done with P0-T1 |
| P0-T4 | Decide the line-ending policy and add a root `.gitattributes` (system config sets `core.autocrlf=true`) | Done 2026-12-03, commit `d5da8fe` (D-03 decided; record below) |
| P0-T5 | Add `docs/decisions/0000-template.md` and turn `docs/ARCHITECTURE.md` into a short pointer to section 8 | Done 2026-12-04, commit `ad9bb54` (record below) |
| P0-T6 | Choose and configure a private remote for off-machine backup (D-01); push | Done 2026-12-04: private GitHub repository `Doxora`, verified by a fresh clone (record below) |
| P0-T7 | Reference-device readiness: connect the TECNO CM5 with USB debugging, confirm `flutter devices` lists it, record model, Android version, ABI and RAM; decide on a second test device or emulator (D-27) | Done 2026-12-04, commit `84dbd8f`, for the device record (below); D-27 stays OPEN |
| P0-T8 | Add a local check script (`tools/check.ps1`) that runs the standard verification for mobile and backend | Done 2026-12-04, commit `5762808` (record below) |

**Technical implementation details.** Plain Git. First commit message: "Initial commit: untouched Flutter starter app, backend skeleton, docs and design-preview assets", with the attribution line. The Gradle wrapper (`gradlew`, `gradlew.bat`, `gradle-wrapper.jar`) is ignored by the Flutter template and regenerated by the tooling; the pinned version in `gradle-wrapper.properties` is tracked. The empty `backend/tests/` directory cannot be tracked by Git; a placeholder file is added only when backend work begins.

**Expected folders and files.** `.git/` (exists), `.gitignore` (exists), `.gitattributes` (exists), `docs/decisions/0000-template.md`, `tools/check.ps1`.

**Dependencies.** Git 2.55.0 (installed). A name and email for commits. Optionally a private remote host.

**Testing requirements.** Fresh-clone build (P0-T2). Secret scan of tracked files: private-key headers, cloud and API token formats, hard-coded credentials. `git status` clean.

**Acceptance criteria**

- P0-AC1: `git rev-list --count HEAD` is at least 1 and the first commit contains exactly the reviewed baseline plus this roadmap.
- P0-AC2: After P0-T1, `git status --short` prints nothing.
- P0-AC3: A fresh clone completes `flutter pub get`, `flutter analyze`, `flutter test` and `flutter build apk --debug` with exit code 0 and no manual file copying.
- P0-AC4: The secret-pattern scan of tracked files returns 0 matches.
- P0-AC5: No tracked path matches `.venv`, `build/`, `.dart_tool`, `local.properties`, `*.jks`, `*.keystore`, `.env`.
- P0-AC6: The decision template exists and `docs/ARCHITECTURE.md` is no longer empty.

**Definition of Done.** All acceptance criteria met; commit hash recorded in the change log; the reference device is listed by `flutter devices` (or the absence is recorded as a known issue).

**Risks.** Identity not configured (current blocker). CRLF churn on Windows. History growth from PNG exports (about 24 MB now; every re-export of the boards adds new binaries, so routine re-exports should not be committed). No off-machine copy until a remote exists.

**Deliverables.** First commit; verified fresh-clone build; decision template; reference-device record.

**Verification record, P0-T2 (2026-12-03).** Clone of commit `7f489d0` into `C:\Users\nabil\AppData\Local\Temp\dx-p0t2` (229 files). Commands were run in `mobile/` with no manual file copying and no source changes.

| Step | Result | Time |
|---|---|---|
| `flutter pub get` | Exit 0. "Got dependencies!". `pubspec.lock` unchanged. 4 packages have newer, incompatible versions (informational). | 5.8 s |
| `flutter analyze` | Exit 0. "No issues found!" | 109.9 s |
| `flutter test` | Exit 0. 1 test passed ("Counter increments smoke test"). | 35.3 s |
| `flutter build apk --debug` | Exit 0. Built `build\app\outputs\flutter-apk\app-debug.apk`, 150.7 MB (debug build). | 922.5 s |

Findings:

1. **Nothing required was excluded by `.gitignore`.** The files absent after cloning (`gradlew`, `gradlew.bat`, `gradle-wrapper.jar`, `local.properties`, `GeneratedPluginRegistrant.java`) were all regenerated by the Flutter tooling.
2. **Line endings (D-03).** After `flutter pub get`, seven tracked generated files (Linux, macOS and Windows plugin registrants) showed as modified in the clone, but `git diff --ignore-space-at-eol` reports no content change. The files are checked out as CRLF (`core.autocrlf=true`), Flutter then rewrites them with LF, and Git flags them although the content equals the committed blobs. It will appear in any Windows clone; P0-T4 removes the cause.
3. **First build on a clean clone is slow.** The debug build took about 15 minutes, which is longer than the 10-minute limit of a foreground command in this environment. Run builds in the background and budget for this when planning verification steps.
4. The original project was not changed by the verification: `git status` was clean at `7f489d0` before this roadmap update.

**Verification record, P0-T4 (2026-12-03).** Policy: root `.gitattributes`, 17 lines, LF endings: `* text=auto eol=lf`; `.bat` and `.cmd` as CRLF; PNG, ICO, JAR, TTF, OTF, WOFF2 and PDF as binary. `core.autocrlf` was not changed.

| Check | Result |
|---|---|
| `git add --renormalize .` in the project | Exit 0. 0 files staged. The index tree equals the HEAD tree, so **no tracked file content changed**. |
| Same command in a clone that contains the policy | 0 files staged. |
| Fresh checkout of a commit that contains the policy (temporary clone `dx-p0t4d`) | 139 text files LF in index and working tree, 72 binary files untouched, 19 files without line endings. `git status` clean. |
| `flutter pub get` in that checkout | Exit 0, 3.5 s. `git status` stays clean. The seven generated files were not rewritten (modification time equals checkout time), because they already match what Flutter generates. In the P0-T2 clone, which was checked out as CRLF, they were rewritten and flagged. |
| `git check-attr` | Dart, Python and Markdown paths resolve to `text=auto eol=lf`. `.bat` and `.cmd` resolve to `eol=crlf`. PNG resolves to `binary`. |

Notes:

1. The project has no commit containing `.gitattributes` yet, so the policy commit was simulated in temporary clones with a throwaway commit and a placeholder identity. The file tested is byte-identical to the project's file (SHA-256 match).
2. **Not normalized.** 100 working-tree files in the project (85 under `mobile/`, 15 under `design-preview/`) are still CRLF or mixed. Git treats them as clean. They become LF only through a deliberate re-checkout, which needs separate approval and is not planned.
3. Temporary directories, all under the user temp folder and all kept: `dx-p0t2` (P0-T2 clone), `dx-p0t4` and `dx-p0t4b` (first experiment), `dx-p0t4c` and `dx-p0t4d` (verification).

**Verification record, P0-T5 (2026-12-04).** Only `docs/` was changed. P0-AC6 is met.

| Check | Result |
|---|---|
| `docs/decisions/0000-template.md` | Created: 40 lines, LF. Follows Appendix B (status, date, context, options considered, decision, consequences) and adds a register ID, phase, approval and a roadmap follow-up checklist. |
| `docs/ARCHITECTURE.md` | Was 0 bytes; now 26 lines, LF. A map to roadmap sections 4, 7, 8, 8.3, 8.4, 8.6, 9.5, 13 and 14 and to the decision records. It repeats no architecture content, so it cannot drift from section 8. |
| Links | 13 relative links and anchors checked against the roadmap's headings and the file system: 13 resolve. The only unresolved path in the template is the placeholder `NNNN-short-title.md`, by design. |
| Consistency edits in this file | Section 6.1 (documentation and version-control rows), section 8.6 (layout), D-03 note, Appendix B (points to the maintained template). |
| Not done | P0-T6, P0-T7 and P0-T8. No decision record has been written yet; the Phase 4 spikes produce the first ones. |

**Verification record, P0-T7 (2026-12-04).** Read from the phone over `adb` (read-only `getprop` and `/proc/meminfo`) after USB debugging was authorized. Nothing was installed on or changed on the phone. An earlier attempt the same day found the device `unauthorized` and recorded nothing.

| Item | Verified value |
|---|---|
| `flutter devices` | `TECNO CM5 (mobile)`, `android-arm64`, `Android 16 (API 36)` |
| Manufacturer and brand | TECNO and TECNO |
| Model | `TECNO CM5` (retail name `TECNO CAMON 40`; product `CM5-OP`, device `TECNO-CM5`) |
| Android | Release 16, API level 36, security patch 2026-09-05, build `CM5-16.3.0.155SP15(OP007PF001AZ)`, first API level 35 |
| ABI | `arm64-v8a` only (no 32-bit entry in the ABI list; kernel reports `aarch64`) |
| Platform | `mt6789` (`ro.hardware` and `ro.board.platform`) |
| RAM | `MemTotal` 7,871,232 kB (about 7.5 GiB); swap 7,871,228 kB |
| Memory page size | 4,096 bytes |
| Display | 1080 x 2436 px at 440 dpi, about 393 x 886 dp (calculated from the reported size and density) |

Findings:

1. The earlier roadmap statement (TECNO CM5, Android 16, API 36, arm64) is now confirmed by the device itself. "CM5" is the device's model name; the retail name is CAMON 40.
2. **The device uses 4 KB memory pages, so it cannot reveal 16 KB page-size problems (risk R7).** Another way to test 16 KB support is needed; this is added to D-27 and belongs to spike S5.
3. With about 7.5 GiB of RAM and swap, memory budgets measured on this device may be optimistic for low-RAM phones. D-27 (a lower-RAM device or emulator) stays OPEN, as it is your decision.
4. The Definition of Done item "the reference device is listed by `flutter devices`" is met.

**Verification record, P0-T8 (2026-12-04).** `tools/check.ps1`: 225 lines, ASCII, LF, parses without errors in Windows PowerShell 5.1. It runs the section 9.3 checks for `mobile/` and `backend/`, installs nothing and rewrites no source file. Options: `-Mobile`, `-Backend`, `-SkipBuild`, `-Strict`. Exit code 0 when no step failed, 1 otherwise. The script prints a PASS, FAIL or SKIP summary, and SKIP is never counted as PASS.

The script was run in the project and in throwaway copies outside it:

| Test | Where | Result |
|---|---|---|
| A. `-SkipBuild` | Project | Exit 0. `pub get`, `dart format`, `analyze`, `test` PASS; build SKIP (requested); 3 backend SKIP ("no Python code yet (18 .py files, all empty)"). 88.8 s. |
| B. Default options (includes the build) | Project | Exit 0. 5 PASS, including `flutter build apk --debug` (103.5 s, incremental); 3 backend SKIP. 142.8 s. |
| C. Unformatted Dart file injected | Throwaway clone | Exit 1. `dart format` FAIL naming `lib\zz_bad_format.dart`; the other steps still ran; `RESULT: FAIL`. |
| D. `-Backend -Strict` on the empty backend | Project | Exit 1. The 3 unrequested SKIP count as failures. |
| E. Backend with code but no ruff, pytest or tests | Throwaway copy | Exit 0. SKIP with reasons: "ruff is not installed in the backend environment", "no tests yet". |
| F. As E, plus a test file, with `-Strict` | Throwaway copy | Exit 1. pytest SKIP: "pytest is not installed in the backend environment". |
| G. Stub `ruff` and `pytest` modules exiting 0, then 1 | Throwaway copy | Exit 0 with 3 PASS, then exit 1 with 3 FAIL. Shows the script calls `ruff format --check .`, `ruff check .` and `pytest`, and carries their exit codes. |

Notes:

1. **Real `ruff` and `pytest` were not run.** Neither is installed (the backend `.venv` holds only `pip`), and installing needs approval. Test G proves the script's plumbing, not that the tools pass on real code. The backend gets real checks when Phase 12 adds code, a dependency file and tests (P12-B1).
2. **Not covered by the script:** the repository hygiene checks P0-AC4 (secret-pattern scan) and P0-AC5 (no forbidden tracked paths), which remain manual.
3. The script runs under `-ExecutionPolicy Bypass` for its own process only; no system or user policy was changed.
4. After the tests, `git status` shows no change under `mobile/` or `backend/`. The injected file existed only in a throwaway clone.
5. Temporary directories, all kept: `dx-p0t8c` (clone with the injected file) and `dx-p0t8-backend` (stub and mini-repo tests), in addition to those listed under P0-T4.

**Verification record, P0-T6 (2026-12-04).** The backup is a private GitHub repository named `Doxora`, added as remote `origin` over HTTPS. It was created empty with `gh repo create --private`, with no README, licence or generated files. `gh` was already authenticated; no credential was typed or pasted into chat, and global Git configuration is unchanged. The push was a plain `git push -u origin main`: no force, no history rewrite. The three task commits were built from exact roadmap snapshots, and the final working tree was proven byte-identical (SHA-256) to the files before they were split.

| Check | Result |
|---|---|
| Review before pushing | 6 commits, 232 tracked files. No forbidden path in any commit (`.venv`, builds, `local.properties`, keystores, `.env`, signing files, APKs, caches). Secret-pattern scan of every commit: 0 matches. The `mobile/`, `backend/` and `design-preview/` trees were identical before and after the three task commits. Largest file about 3 MB. |
| Commits uploaded | `7f489d0`, `86f63e8`, `d5da8fe` (existing, unchanged), then `ad9bb54` (P0-T5, 3 files), `84dbd8f` (P0-T7, 1 file), `5762808` (P0-T8, 2 files). |
| Push | Exit 0, `[new branch] main -> main`, tracking set; `main` level with `origin/main`. |
| Remote HEAD against local HEAD | Both `5762808dd0bafcad342983904f158e4a99ceb259`. GitHub lists 6 commits on `main` and the same tree hash as local. |
| Visibility | `PRIVATE` (`isPrivate: true`) before and after the push. |
| Fresh clone from GitHub | Same `HEAD` and tree hash; `git ls-tree -r` identical to local (232 paths, identical blob hashes); `git fsck --full` clean; no ignored or excluded folder present; text files LF as set by P0-T4. |

Notes:

1. **P0-AC4 and P0-AC5 are met.** The scans covered every commit, not only the current tree. With P0-AC1 to AC3 and AC6, all Phase 0 acceptance criteria are met; Phase 0 closes on your approval.
2. **Accepted disclosures in the history.** Commit metadata contains the author email, and the P0-T2 record (commit `86f63e8`) contains a Windows temporary path with the user name. You accepted this on 2026-12-04 on the condition that the repository stays private. History is not rewritten once a remote exists (section 9.4). Revisit this before the repository is ever made public.
3. No token, device serial or credential appears in any committed file.
4. Push authentication used the system's Git Credential Manager; no credential helper was added to the configuration.
5. This roadmap update (1.0.8) is not committed, so it is not on GitHub yet.
6. Temporary directory, kept: `dx-p0t6clone` (the fresh clone from GitHub), in addition to those listed above.

**Phase 0 completion record (2026-12-04).** Phase 0 was closed on your approval. State at closing: `main` at `5998681` (v1.0.8 of this roadmap), identical on the private GitHub backup (same HEAD and tree hash, 7 commits, 232 tracked files, clean working tree).

| Criterion | Result | Evidence |
|---|---|---|
| P0-AC1 | Met | First commit `7f489d0` holds the reviewed baseline plus this roadmap (229 files). |
| P0-AC2 | Met | `git status --short` was empty after `7f489d0` and after every later commit, including `5998681`. |
| P0-AC3 | Met | Fresh clone: `pub get`, `analyze`, `test` and `build apk --debug` all exit 0 (P0-T2). |
| P0-AC4 | Met | Secret-pattern scan of every commit: 0 matches (P0-T6). |
| P0-AC5 | Met | No forbidden path in any commit (P0-T6). |
| P0-AC6 | Met | Decision template and a non-empty `ARCHITECTURE.md` in `ad9bb54` (P0-T5). |
| Definition of Done | Met | Commit hashes recorded in the change log; the reference device is listed by `flutter devices` (P0-T7). |

Carried forward from Phase 0 (still OPEN in section 13, each needing your decision):

1. **D-02, branch and commit workflow.** Section 9.4 was followed and approved task by task, but the register entry stays OPEN until you confirm it.
2. **D-01, hosted CI.** The local `tools/check.ps1` is in place.
3. **D-27, second test device or emulator,** now including a way to test 16 KB memory pages (needed by Phase 4).

Clean-up: the eight temporary directories named in the P0-T4, P0-T6 and P0-T8 records (about 2.5 GB) were deleted on 2026-12-04 with your approval. Nothing inside the project was deleted. No milestone tag was created for M0.

---

### Phase 1: Flutter foundation and localization

| | |
|---|---|
| Status | In progress. P1-T1 done and approved 2026-12-04; P1-T2 to P1-T5 proposed. The exit gate of section 10.1 is met by P1-T1; doing P1-T2 to P1-T5 now or deferring them is your decision. **State 2026-12-28:** the three languages and right to left are used on every screen of 1.0.0; the rows below say what is missing. |
| Size | M |
| Depends on | Phase 0 |

**Objective.** Replace the counter starter with a minimal Doxora app that supports **English, Turkish and Arabic only**, switches language instantly without a restart, persists the choice, handles right-to-left correctly and keeps the brand name unchanged. No design system, fonts, themes or navigation yet.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P1-T1 | **Language foundation** (approved scope, below) | **Done 2026-12-04** (revised the same day: opens on Home, language in Settings; record below) |
| P1-T2 | Plural, number and date rules: ICU plurals in the ARB files (Arabic has six plural forms), Western numerals by default, tests for all three languages | **Built in part**, without a task of its own: 33 messages use ICU plurals, in Arabic with its own forms. No rules for numbers and dates are recorded |
| P1-T3 | Mixed-script helper: isolate Latin runs (names, sizes, numbers) inside Arabic text; brand-name rule; tests | Not built (2026-12-28) |
| P1-T4 | Android per-app language (locale configuration so Android 13+ lists English, Turkish, Arabic). Touches `mobile/android/`, so it needs its own approval | Not built (2026-12-28; feature E5) |
| P1-T5 | Native-speaker review process for Turkish and Arabic strings, recorded per release | Not done (2026-12-28; D-30 is open) |

**P1-T1 specification (approved with adjustments)**

- **Dependencies approved:** `flutter_localizations` (SDK), `intl`, `shared_preferences`. **`flutter_riverpod` is not added.** The language controller is a lightweight `ChangeNotifier` or `ValueNotifier`. State management is revisited in Phase 3 (D-07).
- The existing `material_ui` dependency is preserved. Verified facts: `material_ui` exports its own `GlobalMaterialLocalizations`; its `delegates` list contains the Cupertino, Material and Widgets delegates; it ships Material strings for English, Turkish and Arabic. `flutter_localizations` still builds its Material delegate on the **deprecated** `package:flutter/material.dart`.
- **Explicit delegates:** `[AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates]`, with `GlobalMaterialLocalizations` from `material_ui`. The generated `AppLocalizations.localizationsDelegates` list is **not** used, because it would pair the app with the deprecated SDK delegate and leave built-in widget text in English.
- **Locales:** English, Turkish, Arabic only. On the **first launch only**, the device language is used if it is one of the three, otherwise English. After that the stored choice always wins; changing the device language never overrides it.
- **Behaviour (revised 2026-12-04, approved by you):** the app opens directly on a placeholder **Home** screen at every launch, the first one included; **no language screen is shown at launch**. The language is changed in **Settings**: Home, then Settings, then Language, a list with "English", "Türkçe", "العربية" in their own scripts, never translated. Choosing one switches the whole app at once, with no restart, and the layout flips for Arabic. The choice is stored the moment it is made. Home, Settings and the list are plain placeholders; Phase 3 replaces them with the real shell (P3-T3, P3-T4) and keeps this language screen.
- **Brand name:** `kBrandName = 'Doxora'` in `lib/core/brand/brand.dart`, drawn left to right in every language, absent from every ARB file.
- **Persistence:** `shared_preferences`, loaded before `runApp`.
- **Android configuration is preserved:** no change under `mobile/android/`.
- **Onboarding:** not part of P1-T1. The first-launch animated onboarding (feature E8) stays in Phase 3.

**Technical implementation details.** `l10n.yaml` points `gen_l10n` at `lib/l10n/` (this SDK writes generated files there). The controller is created in `main`, handed to the app widget and listened to by `MaterialApp.locale`. A test reads the three ARB files and asserts identical keys and no brand name. Copy for the three strings (settings title, language label, home placeholder) is unreviewed and needs native review before release (D-30).

**Expected folders and files.**

| Created | Modified |
|---|---|
| `mobile/l10n.yaml`; `mobile/lib/l10n/app_en.arb`, `app_tr.arb`, `app_ar.arb` and the generated `app_localizations*.dart`; `mobile/lib/app/app.dart`; `mobile/lib/core/brand/brand.dart`; `mobile/lib/core/locale/locale_controller.dart`; `mobile/lib/features/home/home_screen.dart`; `mobile/lib/features/settings/settings_screen.dart` and `language_screen.dart`; `mobile/test/l10n_parity_test.dart` and `mobile/test/locale_controller_test.dart` | `mobile/pubspec.yaml` (three packages, `flutter: generate: true`), `mobile/lib/main.dart`, `mobile/test/widget_test.dart` (becomes the language-switch test) |

**Dependencies.** Packages (versions verified on pub.dev on 2026-12-03, exact resolved versions are recorded in the task report): `intl` 0.20.3 (the SDK's `flutter_localizations` requires `^0.20.3`), `shared_preferences` 2.5.6. Both fit Dart 3.14 and Flutter 3.50.

**Testing requirements.** Standard verification (section 9.3) plus the tests below, plus device steps: select each language and watch it switch instantly; force-stop and relaunch to confirm persistence; change the system language and confirm the app's choice is not overridden.

**Acceptance criteria**

- P1-AC1: `flutter analyze` reports 0 issues; `dart format --set-exit-if-changed` is clean.
- P1-AC2: All tests pass, including at least these: ARB key parity across the three files; no brand name in any ARB; `Directionality` is right-to-left for Arabic and left-to-right for English and Turkish; live switch changes visible text in one pump; persistence survives a new controller instance; first-launch fallback logic (supported device language, unsupported device language); a built-in Material string resolves to a non-English value for Arabic and for Turkish.
- P1-AC3: ARB key parity is 100%.
- P1-AC4: The language change is visible within 300 ms on the reference device (proposed).
- P1-AC5: `git diff --stat -- mobile/android` is empty, the manifest declares no new permission, and `flutter build apk --debug` succeeds.
- P1-AC6: `pubspec.yaml` gains exactly the three approved packages and no others.

**Definition of Done.** All criteria met; the debug build installed on the reference device and the three device checks passed; report delivered; roadmap updated; you approved the result.

**Risks.** `shared_preferences_android` and the project's AGP 9 settings: the latest releases migrated to built-in Kotlin for AGP 9, but this project sets `android.builtInKotlin=false`. If the debug build fails here, work stops and the exact error is reported (no workaround without approval). Arabic and Turkish copy is unreviewed. `material_ui` is new, so its localization behaviour is covered by an explicit test rather than assumed.

**Deliverables.** A working three-language chooser with persistence and correct RTL; the ARB files; the tests; a task report.

**Verification record, P1-T1 (2026-12-04).** Revised the same day at your direction: the app opens directly on Home and the language is changed in Settings. You tested it on the TECNO CM5 and accepted the interface behaviour, the language switching, the right-to-left layout and the language persistence. After the final build, install and run you approved the result (2026-12-04).

| Step | Result |
|---|---|
| `flutter pub get` | Exit 0 |
| `dart format` (check only) | Clean, 0 files changed |
| `flutter analyze` | Exit 0, no issues |
| `flutter test` | Exit 0, **30 of 30** tests pass |
| `flutter build apk --debug` | Exit 0 (Gradle 34.6 s). `app-debug.apk`, 187.1 MB, version 1.0.0 (1), targetSdk 36, ABIs `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| `adb install -r` of that APK, then launch | Success (9 s). A new process started and opened directly on Home, in Turkish |
| `tools/check.ps1` (all steps) | 5 passed, 0 failed, 3 skipped (the backend has no code), RESULT: OK, 71.4 s |

Dependencies, exact resolved versions: `flutter_localizations` (SDK), `intl` 0.20.3, `shared_preferences` 2.5.6. Transitive: `shared_preferences_android` 2.5.5, `shared_preferences_foundation` 2.6.2, `shared_preferences_linux` 2.4.1, `shared_preferences_platform_interface` 2.4.2, `shared_preferences_web` 2.4.3, `shared_preferences_windows` 2.4.1, and support packages (`jni`, `ffi`, `path_provider_*` and others). `material_ui` stays at 1.12.0. No `flutter_riverpod`.

| Criterion | Result | Evidence |
|---|---|---|
| P1-AC1 | Met | `flutter analyze` 0 issues; `dart format` clean |
| P1-AC2 | Met | 30 tests: key parity, no brand name in any ARB, right-to-left for Arabic only, live switch in one pump, persistence across a new controller, first-launch fallback (supported and unsupported device language), built-in Material text differs for Turkish and Arabic |
| P1-AC3 | Met | ARB key parity 100% (test) |
| P1-AC4 | Accepted, not timed | Not measured with a timer. The switch is synchronous in the tests (one pump) and you accepted the on-device behaviour |
| P1-AC5 | Met | `git diff` under `mobile/android/` is empty; the manifest-merger report shows the debug-only `INTERNET` from the template's debug manifest, an `androidx.core` internal permission, and none from `shared_preferences_android`; the debug build succeeds |
| P1-AC6 | Met | `pubspec.yaml` gained exactly the three approved packages, plus `flutter: generate: true` |

Device checks:

1. **Switching and right-to-left:** accepted by you after your own test. The stored language changed to `ar` at 10:09 and to `tr` at 10:16; I sent no taps.
2. **Persistence:** a hot restart kept Arabic (10:11). The app was then closed and reopened on the phone (10:18). After my install over the existing data (10:20), a brand-new process read `tr` and opened Home in Turkish.
3. **System language change not overriding the choice:** not tried on the device, because it would change your phone's settings. Covered by the controller test "changing the device language never overrides the choice".
4. A true first launch (no stored data) was not reproduced on the device, because it needs the app data cleared. Covered by tests.

Findings:

1. **No Gradle failure today.** The only failed build on record is from 2026-12-03 12:23: NDK 28.2.13676358 was missing. That NDK is installed now (checked), and every build since has succeeded, including this one. The risk named for this task (`shared_preferences_android` with AGP 9 and `builtInKotlin=false`) did not materialise.
2. The generated localization code references the deprecated SDK delegates. `header: "// ignore_for_file: deprecated_member_use"` in `l10n.yaml` limits the suppression to generated files; `app.dart` uses the `material_ui` delegates.
3. Mutation check: seven deliberate breakages (generated delegate list, no persistence, a missing ARB key, the brand in an ARB, brand drawn right to left, broken first-launch fallback, forced left-to-right layout) were each caught by specific tests.
4. The revision removed three obsolete strings (title, hint, continue) and added two (Settings, Language). The copy of the three remaining strings is unreviewed (D-30).
5. The debug APK is 187 MB because it carries three ABIs; that is not a release size.
6. `WidgetTester.pageBack` does not recognise `material_ui`'s back button, so the widget tests use their own helper.
7. The live session ended once, when the app was closed on the phone, and a new one was started (section 9.7).

---

### Phase 2: Brand identity and design system implementation

| | |
|---|---|
| Status | In progress. P2-T1 to P2-T4 approved 2026-12-04 (P2-T3 accepted by your approval of the start of P2-T4); P2-T5 implemented and verified 2026-12-04, waiting for your approval; P2-T6 approved 2026-12-05; P2-T7 done and approved by you 2026-12-06; P2-T8 split into P2-T8a to P2-T8d on 2026-12-06; P2-T8a done and approved by you 2026-12-06; P2-T8b done and approved by you 2026-12-06; P2-T8c and P2-T8d implemented and verified by tests 2026-12-06, waiting for the phone test and your approval; P2-T9 and P2-T10 not started. **State 2026-12-28:** the design system is used by the whole app. A shared motion system was added on 2026-12-17 (record at the end of this phase). P2-T9 is not built and P2-T10 is built in part. |
| Size | L |
| Depends on | Phase 1 |

**Objective.** Turn the approved identity into code that every later screen inherits: tokens, bundled fonts, light and dark themes, motion primitives, icons and core components, verified by tests, plus the app's real name and icon.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P2-T1 | Identity housekeeping: choose and set the application ID (D-04; permanent after publication), set the launcher label to "Doxora", set the version scheme | Done and approved by you 2026-12-04 (record below). Touched `mobile/android/` |
| P2-T2 | Launcher icon (adaptive: background, foreground, monochrome), notification icon, Android 12 splash, from `design-preview/brand/svg/` | Done and approved by you 2026-12-04, after your own test on the TECNO CM5 (record below, including what I could not check myself). Touched `mobile/android/app/src/main/res/` only |
| P2-T3 | Token pipeline: generate Dart constants from the token file; tests prove parity (D-09) | Done 2026-12-04; accepted when you approved the start of P2-T4 (record below). No Android, screen or dependency change |
| P2-T4 | Bundle Readex Pro static weights (400, 500, 600, 700) with the OFL text; verify Arabic joining and Turkish glyphs on the device (D-10) | Done and approved by you 2026-12-04 after your test on the TECNO CM5 (record below, including what I did not check myself). No Android, `ThemeData`, screen or dependency change |
| P2-T5 | Light and dark `ThemeData` plus theme extensions for colours, spacing, radius, elevation and motion | Implemented and verified 2026-12-04, with limits, waiting for your approval (record below). Touches `app.dart`, `main.dart` and adds one row to the temporary Settings screen. **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P2-T6 | Motion primitives: durations and curves from tokens, press feedback, direction-aware page transition, reduced-motion switch | Done and approved by you 2026-12-05 after your test on the TECNO CM5 (record below, including what I did not check myself). Touches `theme.dart`, `app.dart` and `doxora_motion.dart` |
| P2-T7 | Icon set delivery (D-11) | Done and approved by you 2026-12-06 after your review of the icons on the TECNO CM5 (record below, including what I did not see myself). New files only: no screen, `ThemeData`, Android or `pubspec.yaml` change |
| P2-T8 | Core components: buttons, icon buttons, chips, fields and search, segmented control, list row with document thumbnail, switch, slider, snackbar, bottom sheet, dialog, progress, empty and error states, skeleton, static scan-frame painter | Split into P2-T8a to P2-T8d (your decision, 2026-12-06); status in the four rows below |
| P2-T8a | Core components, first group: buttons (primary, tonal, text), icon buttons, chips, segmented control, text field, search field, switch, slider; Material component themes from the tokens; 27 missing sizes added to the token file (D-09 pipeline) | Done and approved by you 2026-12-06 after your review on the TECNO CM5 (record below, including what I did not see myself). Touches `theme.dart`, the token file and its generated files; no screen, Android or `pubspec.yaml` change |
| P2-T8b | List row with document thumbnail, grouped list rows, section header, highlighted search text; 13 missing tokens added (D-09 pipeline) | Done and approved by you 2026-12-06 after your review on the TECNO CM5 (record below, including what I did not see myself). Touches the token file and its generated files, `doxora_icon_button.dart` (one optional parameter) and the component sheet; no screen, `ThemeData`, Android or `pubspec.yaml` change |
| P2-T8c | Snackbar with Undo, bottom sheet, dialog (permanent delete only), determinate progress; 7 missing sizes added to the token file (D-09 pipeline); Material themes for the four | Implemented and verified by tests 2026-12-06, with limits, waiting for the phone test and your approval (record below). Touches the token file and its generated files, `theme.dart` (four lines), `component_themes.dart`, `doxora_button.dart` (a `danger` kind and `autofocus`) and the component sheet; no screen, Android, localization or `pubspec.yaml` change. **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P2-T8d | Empty state, error state, error banner, skeleton (three slow pulses), static scan frame (searching, found, locked) and the corner brackets of the Home card; 19 missing tokens added (D-09 pipeline) | Implemented and verified by tests 2026-12-06, with limits, waiting for the phone test and your approval (record below). Touches the token file and its generated files, the generator's list of counts, `doxora_motion.dart` (three getters) and the component sheet; no screen, `ThemeData`, Android, localization, `pubspec.yaml` or earlier-component change. **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P2-T9 | Debug-only token and component gallery; golden tests in light, dark, left-to-right and right-to-left | Not built (2026-12-28). A component sheet exists for development (`mobile/tool/component_check.dart`); there are no golden tests |
| P2-T10 | Design guard tests: no hard-coded colours, radii, durations or user-visible strings outside their homes | **Built in part:** tests forbid colours, durations and curves written by hand in the shared components (record [0016](decisions/0016-motion-system.md)), and the three language files are compared. The screens are not covered |

**Technical implementation details.** The token JSON is the only source. A Dart generator (so mobile contributors need no Node) writes `tokens.g.dart`; the existing Node generator keeps serving the previews. A test loads the JSON and fails if the Dart values differ. Theme extensions expose tokens through `Theme.of(context)`. `ThemeMode.system` is the default, with a setting. The motion extension returns zero durations when `MediaQuery.disableAnimations` is true. Fonts are declared in `pubspec.yaml` and loaded from assets; the `google_fonts` package is not used (it downloads at runtime, which breaks offline-first). The signature animation itself is Phase 6; this phase only builds the static frame painter and the motion primitives it will use.

**Expected folders and files.** `mobile/assets/fonts/` (four TTF files, `OFL.txt`); `mobile/lib/core/design/` (`tokens.g.dart`, `theme.dart`, `extensions/`, `components/`, `icons/`, `motion/`); `mobile/tool/gen_tokens.dart`; `mobile/test/design/`; Android launcher resources under `mobile/android/app/src/main/res/`; `docs/decisions/` entries for D-04, D-09, D-10, D-11.

**Dependencies.** Preferably none. D-11 may require an SVG or path-rendering package; that is decided and approved before use. Golden testing uses Flutter's built-in `matchesGoldenFile` (`golden_toolkit` is discontinued).

**Testing requirements.** Token parity test; Dart port of the contrast checks; reduced-motion test; golden suite (light, dark, LTR, RTL, English and Arabic); font rendering check on the device; launcher icon check on the device under circle and squircle masks and as a themed icon; airplane-mode run to prove no runtime font download.

**Acceptance criteria**

- P2-AC1: Token parity is 100%: every colour, size, radius, spacing, duration and curve in the JSON exists in Dart with an equal value.
- P2-AC2: The contrast tests report 0 failures in light and dark, with the same pairs as `verify-tokens.js`.
- P2-AC3: A guard test finds 0 hard-coded colour literals, radius numerals and duration literals outside `core/design`, and 0 hard-coded user-visible strings in `features/`.
- P2-AC4: `pubspec.yaml` declares four Readex Pro weights; `OFL.txt` is bundled; no `google_fonts` dependency; the app renders correctly in airplane mode.
- P2-AC5: With animations disabled the motion extension returns zero durations (test).
- P2-AC6: The golden suite covers at least 12 components in four variants and is green.
- P2-AC7: The launcher shows "Doxora" with the adaptive icon on the reference device; the themed icon renders; screenshots are kept as evidence.
- P2-AC8: Fonts add at most 2 MB to the APK (proposed).

**Definition of Done.** Criteria met; design guard tests in the default test run; D-04, D-09, D-10, D-11 recorded as decisions; you approved the gallery on the device.

**Risks.** The variable font's `HEXP` axis and variable-font behaviour on Android (mitigation: static weights). Arabic vertical metrics differing from Latin (mitigation: per-script line-height tokens, already defined). Golden files varying across machines (mitigation: bundled fonts, tolerance, regenerate rules). Changing the application ID is a breaking change for any installed build (acceptable now; impossible after publication).

**Deliverables.** The design system package inside the app, the gallery, the real icon and label, decision records.

**Verification record, P2-T1 (2026-12-04).** Implemented after your approval of the plan, verified on the TECNO CM5, and approved by you after testing. Decisions applied: application ID and namespace `com.doxora.app`; launcher label `Doxora`; version `1.0.0+1` unchanged; Dart package `document_app` unchanged. Scope: `mobile/android/`, the decision record and this roadmap. No Dart file, dependency, permission or signing setting changed.

| File | Change |
|---|---|
| `mobile/android/app/build.gradle.kts` | `namespace` and `applicationId` set to `com.doxora.app`; the resolved TODO comment removed |
| `mobile/android/app/src/main/kotlin/com/doxora/app/MainActivity.kt` | moved from `com/example/document_app/`, `package` line updated, the old empty folders removed (a plain move, nothing staged) |
| `mobile/android/app/src/main/AndroidManifest.xml` | `android:label` is `Doxora` |
| `docs/decisions/0001-application-id.md` | new decision record for D-04 |
| `docs/DOXORA_DEVELOPMENT_ROADMAP.md` | v1.0.14 |

| Step | Result |
|---|---|
| Backup before editing | The 4 files, a patch and fingerprints of all 24 changed files, kept outside the repository |
| Dry run in a scratch copy | Built (101 s), APK inspected, scratch deleted; the project was untouched |
| `dart format` | 0 files changed |
| `flutter pub get`, `flutter analyze`, `flutter test` | Exit 0; no issues; **30 of 30** pass |
| `flutter build apk --debug` | Exit 0 (Gradle 36.9 s), no `flutter clean` needed; 155.6 MB |
| APK (`aapt2`) | package `com.doxora.app`, versionName 1.0.0, versionCode 1, label `Doxora`, launch activity `com.doxora.app.MainActivity`, targetSdk 36; permissions only the debug-only `INTERNET` and the `androidx.core` internal one |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 67.5 s |
| Install | `adb install` without replace or uninstall: Success. `com.example.document_app` is untouched and its stored language intact |

Checked on the TECNO CM5 by a script that reads the real screen (22 checks; 21 pass, and the 22nd is explained below):

1. **First launch** of the fresh install (no data): opened directly on Home in Turkish, the device language, with no language screen. The language was stored automatically (`tr`); this also happened while the screen was off.
2. **Settings, then Language** lists English, Türkçe and العربية, and the Language row shows the current language.
3. **Arabic:** the text switched at once, the title moved to the right, the Home screen mirrored (title right, settings gear left), and the brand name stayed `Doxora`. English and Turkish also switched at once.
4. **Persistence after a real restart:** the app was force-stopped (process gone) and relaunched as a new process (pid 21697 to 22529). It opened on Home in Arabic, and the stored language was `ar`. Turkish was then restored.
5. **Launcher:** **Doxora** and **document_app** are both listed in the app drawer, and the system lists both launcher entries. The 22nd check looked only at the visible launcher page, where the old icon is not shown, so it failed as written; the app drawer check above settles it.
6. **Live session** on the new app: started, hot reload answered (no code change, 0 libraries, 417 ms).

Findings and remaining issues:

1. **Name clash, open (D-34, R17):** a different app named Doxora is on Google Play. The application ID is not affected.
2. **Domain ownership** of `doxora.com` and `doxora.app` is not verified.
3. **The old app** `com.example.document_app` is still installed, by your rule. Removing it needs your approval and would delete only its stored language.
4. The first run of the phone script was interrupted when two back gestures were made on the phone itself (the system log shows them without matching `input` events); the run was repeated from a clean state.
5. Nothing is committed. All changes since the last commit are still in the working tree (P1-T1, P2-T1 and the roadmap updates).

**Verification record, P2-T2 (2026-12-04).** Implemented after your approval of the plan, verified, and approved by you after your own test on the TECNO CM5. Decisions applied: Petrol `#0E6B73` is the launcher and splash background, and Amber `#F7BD2F` stays as the small accent (both your choices). Scope: Android resources only. No Dart file, dependency, `pubspec.yaml`, translation file, manifest, Gradle file, application ID or version changed, and the existing `values/styles.xml` and `values-night/styles.xml` are unchanged. Sources: the five original SVG files in `design-preview/brand/svg/` (fingerprints taken before and after: unchanged) and `doxora-mark.svg` for the legacy icons. No new logo was drawn.

| File, under `mobile/android/app/src/main/res/` | Change |
|---|---|
| `values/colors.xml` | new: `doxora_petrol` and `doxora_marker`, the values of the token file |
| `drawable/ic_launcher_foreground.xml` | new: adaptive icon foreground, converted from `android-adaptive-foreground.svg` |
| `drawable/ic_launcher_monochrome.xml` | new: themed icon layer, converted from `android-adaptive-monochrome.svg` |
| `drawable/ic_stat_doxora.xml` | new: 24 dp white notification icon, converted from `android-notification-24.svg` (no code uses it yet) |
| `drawable/splash_icon.xml` | new: splash mark, converted from `android-splash-icon.svg` |
| `mipmap-anydpi-v26/ic_launcher.xml` | new: adaptive icon (Petrol background, foreground, monochrome) |
| `values-v31/styles.xml`, `values-night-v31/styles.xml` | new: Android 12 and newer splash, Petrol background and the splash mark, the same in light and dark |
| `drawable/launch_background.xml`, `drawable-v21/launch_background.xml` | replaced: launch window for Android 7 to 11, Petrol plus the 288 dp splash mark |
| `mipmap-mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi` `/ic_launcher.png` | replaced: legacy icons for Android 7.x (48, 72, 96, 144, 192 px), rendered from `doxora-mark.svg` |

8 files are new and 7 are replaced; `docs/DOXORA_DEVELOPMENT_ROADMAP.md` is the only other file this task touched.

| Step | Result |
|---|---|
| Backup before editing | The 7 files to be overwritten, fingerprints of 28 files and the 29-entry Git status, kept outside the repository |
| Conversion proof | Each vector was rendered and compared pixel by pixel with its original SVG. Foreground, monochrome and notification icon: 0 pixels differ. Splash mark: at most 5 of 255 on any channel, 0 of 331,776 pixels differ by more than 8 |
| Dry run in a scratch copy | Built, then the scratch copy was deleted; the project was untouched until the files were applied |
| `dart format`, `flutter analyze`, `flutter test` | 0 files changed; no issues; **30 of 30** pass |
| `flutter build apk --debug` | Exit 0; 192.7 MiB, three ABIs (corrected on 2026-12-04, see the P2-T3 record) |
| APK (`aapt2`) | Adaptive icon with three layers (background, foreground, monochrome); `values-v31` and `values-night-v31` carry the splash attributes with Petrol; five legacy icon densities; label `Doxora`; permissions unchanged (the debug-only `INTERNET` and the `androidx.core` internal one) |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 120.4 s |
| Install | `adb install -r` over the existing Doxora: the stored language (`tr`) was kept. `com.example.document_app` is untouched and its language is still `tr` |

Checked on the TECNO CM5 by me, with a script that reads the real screen (raw `screencap` frames and `uiautomator`):

1. **Cold start** (the process was stopped first): 4 splash frames were captured. The background is 99% Petrol, the white frame and the Amber bar are in the centre, and the mark is about 72 dp wide and centred. The app then opened on Home in Turkish with the stored language kept. 6 checks, all passed.
2. **Live session:** hot reload answered after the install (no code change).

Not checked by me:

1. **Launcher icon on the device.** The script ran 8 checks. The 6 above are valid. One more "pass" (Doxora listed in the launcher) matched the app's own title bar, not the launcher, so I do not count it. The last check, launcher icon colours, failed because the screen was still the app. A second attempt found the app still in front: the Home key did not leave it, and the system showed the toast "Kilidi açmak için tekrar kaydırın" (swipe again to unlock). I did not find the cause. I did not unlock the phone or change any setting.
2. **Themed icon and mask shapes** (circle, squircle): the phone's themed-icons setting is off and I left it off.
3. **Notification icon:** the app posts no notification yet, so the file was only built and inspected.
4. **Android 7 to 11 launch window and icons:** the reference device runs Android 16. The files are in the APK, but no older device was used.
5. **Light-mode splash:** the phone is in dark mode. Light and dark use the same colours and the same drawable.

Your test: you tested P2-T2 on the TECNO CM5 and accepted the result. This record keeps your acceptance as you gave it and does not list which items you looked at. P2-AC7 (the launcher shows "Doxora" with the adaptive icon, the themed icon renders, screenshots are kept as evidence) is therefore accepted by you, but **I hold no screenshot of the launcher icon or the themed icon**. Adding that evidence later is optional and needs the home screen to be reachable from `adb`.

Findings and remaining issues:

1. A bug in my icon converter was caught before anything was applied: the splash disc was placed inside the scaled group and would have drawn 2.6 times too large. The pixel comparison showed it (largest difference 241 of 255 across about 109,000 pixels); it was fixed and compared again.
2. **Name clash, still open (D-34, R17):** the Google Play app named Doxora remains a risk for the name, not for the icon files.
3. **The old app** `com.example.document_app` is still installed, by your rule.
4. Nothing is committed. 44 changed entries are in the working tree (P1-T1, P2-T1, P2-T2, the decision record and this roadmap), none staged. A check found no file unrelated to these three tasks, and `design-preview/`, `backend/` and `tools/` have no change.

**Verification record, P2-T3 (2026-12-04).** Implemented after your approval of the plan and verified on the TECNO CM5. Decisions applied: D-09 option A (the token file stays in `design-preview/tokens/`, a Dart generator reads it from there), the `brand` section skipped for now, contrast tests left to P2-T5, and a check that `colors.xml` equals the tokens; record [0002](decisions/0002-token-source-and-dart-generation.md). Scope: three new Dart files, the decision record and this roadmap. No Android file, screen, `pubspec.yaml`, translation file or dependency changed. Nothing in the app imports the generated file yet, so **nothing changes on screen**; the first consumer is the theme task (P2-T5).

| File | Change |
|---|---|
| `mobile/tool/gen_tokens.dart` | new, 867 lines: the generator (`dart run tool/gen_tokens.dart`, or `--check`); only `dart:io` and `dart:convert`; strict about anything it does not know |
| `mobile/lib/core/design/tokens.g.dart` | new, 898 lines, generated: palette, light and dark colour sets, state opacities, font weights, type scale, Arabic adjustments, spacing, radii, shadows, sizes, durations, easing curves, timings, distances, and a registry keyed by the JSON path |
| `mobile/test/design/token_parity_test.dart` | new, 11 tests: parity, coverage, freshness, approved identity colours, `colors.xml`, and the generator's refusals |
| `docs/decisions/0002-token-source-and-dart-generation.md` | new decision record for D-09 |
| `docs/DOXORA_DEVELOPMENT_ROADMAP.md` | v1.0.16 |

| Step | Result |
|---|---|
| Backup before editing | Fingerprints of 28 files (all token files, `pubspec.yaml`, `pubspec.lock`, `colors.xml`, `main.dart`, `tools/check.ps1`), a copy of the roadmap and the 44-entry Git status, kept outside the repository |
| Token parity | **239 of 239** tokens equal their value in the token file. The test reads the JSON with its own code and takes the alpha of `rgba(...)` from Flutter's `Color.fromRGBO`, not from the generator |
| Coverage and freshness | No token missing from or invented in the Dart file; the committed file is byte for byte what the generator writes |
| Three deliberate failures | Run on edited copies of the token file kept outside the repository. A changed Petrol value: parity and freshness tests fail (expected `…6B74`, actual `…6B73`). A new spacing token: parity, coverage and freshness fail, naming `spacing.20`. A new section: the tests stop with "this test does not know". The project files were not touched |
| Generator | Two runs give identical bytes (SHA-256 `4864a6c2aba39476…`); `--check` exits 0; 0 carriage-return bytes. It refuses an unknown section, a missing colour reference, an unreadable colour and an unclassified timing value (4 tests), and writes the same text every time (1 test) |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **41 of 41** (the 30 earlier tests and the 11 new ones) |
| `flutter build apk --debug` | Exit 0 (36.5 s); 192.7 MiB (202,105,628 bytes), three ABIs |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 66.1 s |
| Protected files | 28 of 28 fingerprints identical (the list also names one folder, which has no fingerprint): every token file, the brand SVGs, `pubspec.yaml`, `pubspec.lock`, `colors.xml`, `main.dart`, `tools/check.ps1`. The only new Git entries are the four files above |
| Install | `adb install -r`: Success. The stored language (`tr`) was kept in both apps; `com.example.document_app` is untouched |

Checked on the TECNO CM5 by me:

1. The app runs from the new install: process alive, its window has focus, the lock screen is not showing, and it is on Home in Turkish (labels `Doxora`, `Ayarlar` and `Belgeleriniz bu telefonda kalır`, read with `uiautomator`).
2. A new live session was started (21:31:26, the app started at 21:32:01) and a hot reload answered (0 libraries, 434 ms, code 0).
3. Not checked, because there is nothing to see: no screen reads the tokens yet, so there is no visual change to compare.

P2-AC1 (token parity is 100% for colours, sizes, radii, spacing, durations and curves) is met by the 239 of 239 result. The test also covers typography, shadows, state opacities and distances. The skipped part is named in the decision record.

Findings and remaining issues:

1. **Correction to the P2-T2 record.** It gave 155.6 MiB as the size of `flutter build apk --debug`. That was the file my live session had just rewritten: `flutter run` builds for the phone's architecture only (arm64, 155.6 MiB) and writes to the same path as `flutter build apk --debug`, which builds three architectures (192.7 MiB; the P2-T2 build was reported as 192.7 MB, and today's build gives the same figure). The P2-T2 row is fixed. The 155.6 MB in the P2-T1 record probably has the same cause; it was not re-measured and was left as it was.
2. The live session of the previous task ended at 19:34 with "Lost connection to device" (cause not found; the phone was connected again afterwards). A restart then failed once because of a mistyped folder path in my command, and was repeated correctly. The project was not affected.
3. `letterSpacing` is stored in em, as in the previews; converting it to pixels is for P2-T5. The `brand` geometry is not available in Dart until P2-T7 or P2-T8 needs it.
4. Nothing is committed. 48 changed entries are in the working tree (P1-T1, P2-T1, P2-T2, P2-T3, two decision records and this roadmap), none staged. P2-T3 added only the four files above.

**Verification record, P2-T4 (2026-12-04).** Implemented after your approval of the plan and verified, with the limits stated below. Decisions applied: D-10, static weights; record [0003](decisions/0003-font-bundling.md). Scope: the font files, the `fonts:` entry of `pubspec.yaml`, the typography settings, a font specimen tool, tests, the decision record and this roadmap. No Android file, `ThemeData`, screen, navigation or dependency changed, so **nothing changes in the app's own screens yet**: putting the font into the themes is P2-T5.

**The project had no font files.** The design previews load Readex Pro from Google Fonts over the web. The files were taken from the designer's repository, which is the upstream of the Google Fonts entry, and checked before use.

| File | Change |
|---|---|
| `mobile/assets/fonts/ReadexPro-Regular.ttf`, `-Medium.ttf`, `-SemiBold.ttf`, `-Bold.ttf` | new: the designer's static files, unchanged (only `bold` was renamed `Bold`), identical byte for byte to the verified downloads |
| `mobile/assets/fonts/OFL.txt` | new: the SIL Open Font License text, the same in the designer's repository and in Google Fonts |
| `mobile/pubspec.yaml` | changed: one `fonts:` family with four weights and an `assets:` entry for `OFL.txt`; 19 lines added, none removed or altered |
| `mobile/lib/core/design/typography.dart` | new: `doxoraTextStyle`, `DoxoraTextStyles` and `usesArabicScale`; Arabic one size step up, 15% more line height, no tracking, no italic |
| `mobile/tool/font_check.dart` | new: a font specimen for the phone (a developer tool with no route in the app; `flutter run -t tool/font_check.dart`) |
| `mobile/test/design/font_assets_test.dart`, `typography_test.dart`, `font_check_test.dart`, `font_file.dart` | new: 20 tests and a small font-file reader they use |
| `docs/decisions/0003-font-bundling.md` | new decision record for D-10 |
| `docs/DOXORA_DEVELOPMENT_ROADMAP.md` | v1.0.17 |

| Step | Result |
|---|---|
| Source check | 5 files downloaded to an empty folder outside the project; each Git blob hash equals the one GitHub lists; `OFL.txt` is the same in both repositories; the upstream commit `563dfbb…` is the one Google Fonts points to |
| Inside the fonts | Weights 400, 500, 600, 700; static; embedding allowed; the SIL Open Font License 1.1 is written inside each file; the same 1,061 glyphs and 761 code points in all four; Latin, the Turkish letters, the Arabic letters, marks and digits are covered; Arabic joining forms (`init`, `medi`, `fina`) and `rlig` ligatures, mark placement and the Turkish `locl` feature are present. Persian and Urdu letters are not covered (not needed) |
| Backup before editing | Fingerprints of 11 files, the 48-entry Git status and a copy of `pubspec.yaml` and the roadmap, kept outside the repository |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **61 of 61** (the 41 earlier tests and 20 new ones: 11 on the files, 7 on the text styles, 2 on the specimen) |
| Four deliberate faults | Run on throwaway copies of the project outside the repository: a declared file deleted (Flutter refuses to build the asset bundle, exit 1); SemiBold replaced by a copy of Regular (3 tests fail); an undeclared font file added (2 fail); the variable font in place of Bold (3 fail) |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 59.1 s |
| APK | Build exit 0. The APK holds the four fonts and `OFL.txt` (526,484 bytes, **287,231 bytes compressed, 0.27 MiB**, under the proposed 2 MB limit of P2-AC8) and its font manifest lists `Readex Pro` with weights 400, 500, 600 and 700. Permissions unchanged (the debug-only `INTERNET` and the `androidx.core` internal one) |
| Protected files | 10 of 11 fingerprints identical: `pubspec.lock`, `main.dart`, `app.dart`, `tokens.g.dart`, `analysis_options.yaml`, `build.gradle.kts`, `AndroidManifest.xml`, the token file and `tools/check.ps1` (the 11th, `pubspec.yaml`, changed as listed); the only new Git entries are the 12 files above |
| Install | `adb install -r`: Success. The stored language (`tr`) was kept in both apps; `com.example.document_app` is untouched |

Checked on the TECNO CM5 by me:

1. **The font specimen was run on the phone** (live session, started 21:57:28, app started 21:58:14) and **five full screens were captured and read**. The dark mode of the phone was in use. What the screens show: Readex Pro in English, with four clearly different weights (400, 500, 600, 700) in a Latin, Turkish and Arabic line; the whole type scale in English and Turkish; the Turkish letters drawn correctly (dotted capital İ, dotless ı, Ğ ğ Ş ş Ç ç Ö ö Ü ü); the Arabic scale right to left and right aligned, with joined letters, the lam-alef ligature and the marks (tashkeel) in place; the Arabic sizes and line heights as decided (for example body 16 / 25.3 against 15 / 22 in Latin, display 29 / 39.1 against 28 / 34); Western and Arabic-Indic digits.
2. A hot reload answered (1 of 650 libraries, 1.6 s) after I changed the specimen (finding 2).
3. **The comparison with the system font, after you had approved the task (22:13 to 22:16).** My first fix (`inherit: false`) did not reach the screen: a capture before it and one after it were pixel-identical, so the "system font" lines were still drawn in Readex Pro. After I also named the generic family (`fontFamily: 'sans-serif'`) and hot reloaded, a new capture shows them in the phone's own font: a slightly wider Latin line with different letterforms, and a thinner, smaller Arabic.

Not checked by me, and so not claimed:

1. **The real app after the install.** It started (process alive), but the notification panel was open over it and I could not read its screen. It does not use the new font yet, so it should look as before.
2. **Airplane mode** (P2-AC4): changing a phone setting was not approved. The APK has no font download path (no `google_fonts`, fonts and licence are in the APK), but a run with the network off was not done.
3. The specimen was seen in dark mode only, and at the phone's normal font size.

**Your test:** you tested P2-T4 on the TECNO CM5 and approved the result. This record keeps your acceptance as you gave it and does not list which items you looked at, so the items above stay "not checked by me".

Findings and remaining issues:

1. **Premise corrected:** there were no original font files in the project (see above).
2. **A bug in my specimen, found from the screenshots:** the "system font" lines inherited Readex Pro from the root text style. My first fix, `inherit: false`, was not enough: the screen did not change (two captures were identical). With `inherit: false` and `fontFamily: 'sans-serif'` the lines now draw in the phone's own font (seen at 22:16). Worth knowing for P2-T5: once the fonts were bundled, a text style that names no family drew in Readex Pro here. The text styles of `material_ui` for Android name `Roboto` explicitly (read in the package), so the app's own screens are not affected today, and the theme will name `Readex Pro` itself.
3. **A correction to my own measurement:** I first gave the fonts as 0.84 MiB; that figure wrongly included the Material Icons font that is in every build. The fonts are 0.27 MiB compressed. Also, the size of `app-debug.apk` on disk is not a reliable measure: it grew by only 493 bytes between the P2-T3 and P2-T4 builds, and the entries of the APK add up to 76.0 MB while the file is 163.2 MB, so the file holds unused space. Section 9.3 now says so. The sizes given for earlier tasks are file sizes on disk.
4. **The live session now runs the specimen** (`tool/font_check.dart`), not the real app, so the installed app on the phone is the specimen build until the session is switched back. That needs one command from me, on request.
5. The phone was in your hands during the check (WhatsApp, then the notification panel). One screen dump read while the panel was open included the text of notifications; I did not use or record it.
6. Not part of this task: the Turkish casing rule (i to İ), the `brand` geometry, and showing `OFL.txt` in the app's licence list (Phase 3).
7. Nothing is committed. 60 changed entries are in the working tree (P1-T1, P2-T1 to P2-T4, three decision records and this roadmap), none staged.

**Verification record, P2-T5 (2026-12-04).** Implemented after your approval of the plan and your five conditions. Verified by tests (123 of 123) and in part on the TECNO CM5, with the limits stated below. Record [0004](decisions/0004-theme-mapping.md) holds the mapping from the tokens to Material. Decisions applied as recommended: the appearance setting gets one row in the temporary Settings screen, `secondary` and `tertiary` follow Petrol (Amber stays out of Material), and only the components the screens use are themed (the rest is P2-T8).

| Your condition | How it is met |
|---|---|
| 1. Approved colours tied to the token file, values unchanged | Every Material colour role equals its token, read from the JSON by the test itself, in light and dark; the theme holds no colour that is not in the token file; the theme code has no colour literal; the token file and `tokens.g.dart` are byte for byte unchanged |
| 2. `LocaleController` independent of `ThemeModeController` | Two classes, two storage keys (`app_locale`, `app_theme_mode`), no import between them (a test reads the import lines), choosing one never changes, notifies or stores the other; `locale_controller.dart` is unchanged; only `DoxoraApp` puts them together |
| 3. Light, dark and system, the choice kept after a restart | `ThemeModeController` (default system; stored as `system`, `light`, `dark`; an unknown stored value means system); tests for each mode, for the live follow of the phone, and for a restart rebuilt from the stored values, in the controller and in the whole app |
| 4. Readex Pro in every text style of `ThemeData`, Arabic and right to left | All fifteen text slots, in `textTheme` and `primaryTextTheme`, in English, Turkish and Arabic, light and dark; Arabic one size step up with 15% more line height and no tracking; Material's own widgets (app bar, list, buttons, field, chip) draw in Readex Pro; right to left in Arabic |
| 5. No Home or Settings screens, nothing outside P2-T5 | `HomeScreen` and `LanguageScreen` are unchanged. **The only interface change** is the one "Theme" row in the existing temporary Settings screen and its selection screen, which condition 3 needs so that a choice can be made; tell me if you want it removed |

| File | Change |
|---|---|
| `mobile/lib/core/design/theme.dart` | new: the light and dark themes, built once per mode and script (four) |
| `mobile/lib/core/design/extensions/` (6 files) | new: colours, text, spacing and sizes, radii, shadows, motion, through `Theme.of(context)` |
| `mobile/lib/core/theme/theme_mode_controller.dart`, `theme_mode_scope.dart` | new: the appearance choice and a scope that lets any screen read it without changing a constructor |
| `mobile/lib/features/settings/theme_screen.dart` | new: the appearance options screen |
| `mobile/lib/app/app.dart`, `mobile/lib/main.dart` | changed: the themes, `themeMode` and the second controller are passed in |
| `mobile/lib/features/settings/settings_screen.dart` | changed: one "Theme" row |
| `mobile/lib/l10n/app_{en,tr,ar}.arb` and the four generated files | changed: four messages in each language (Theme, System default, Light, Dark) |
| `mobile/test/` (5 test files, 1 support file), `widget_test.dart` | new tests; `widget_test.dart` changed only where it builds the app |
| `docs/decisions/0004-theme-mapping.md`, this roadmap (v1.0.19) | new and updated |

| Step | Result |
|---|---|
| Backup before editing | 16 files, fingerprints of 44 files and the 60-entry Git status, kept outside the repository |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **123 of 123** (the 61 earlier tests and 62 new ones) |
| Contrast (P2-AC2) | The 40 pairs of `verify-tokens.js` pass in light and dark; tightest 4.62:1 (needs 4.5) in light and 3.39:1 (needs 3.0) in dark; the pairs the theme puts together pass too |
| Reduced motion (P2-AC5) | With animations disabled the six animation durations are zero; curves and waits are not changed |
| Six deliberate faults | Run on throwaway copies of the project outside the repository, all caught: an edited token file, a pale text colour, Amber on `secondary`, a text slot on the default font, the two controllers importing each other, reduced motion not collapsing |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 79.1 s |
| APK | Build exit 0; permissions unchanged (the debug-only `INTERNET` and the `androidx.core` internal one) |
| Protected files | 33 of 44 fingerprints identical. The 11 that changed are exactly `app.dart`, `main.dart`, `settings_screen.dart`, the three ARB files, the four generated translation files and `widget_test.dart`. Unchanged: `HomeScreen`, `LanguageScreen`, `LocaleController`, `pubspec.yaml`, `pubspec.lock`, Android, the fonts, the token file and `tokens.g.dart` |
| Install | `adb install -r`: Success (22:41:11). The stored language (`tr`) was kept; `com.example.document_app` is untouched |

Checked on the TECNO CM5 by me:

1. The live session started on the real app (22:42:55). The app was closed on the phone at 22:43:51, which ended the session as it always does; I started a new one (22:45:16, app started 22:45:47).
2. **A screenshot of the real Home screen in Dark (22:43).** The title and the text are in Readex Pro; the app bar pixel is (17, 28, 31) and the page pixel is (10, 18, 20), which are `bg.surface` and `bg.canvas` of the dark token set.
3. **What the app stored.** Read from the app's own storage at 22:44: `app_theme_mode` = `dark` and `app_locale` = `tr`. The `dark` value was already there when my script first read it, and the app writes that key only through the new Theme row, so it came from your own use of the row; I did not set it. The old app still has `app_locale` = `tr`.
4. My script then force-stopped the app and started it again: the app opened in Dark, as stored. This is consistent with the choice surviving a restart, but **it is not proof**: the phone itself is in dark mode, so Dark and "follow the system" look the same.

Not checked by me, and so not claimed:

1. **Light mode on the phone**, and a restart that keeps a Light choice (the one check that would tell the stored choice from the system).
2. **The Settings row and the Theme screen on the phone**, in Turkish, Arabic and English, and right to left on the new screens. The tests cover them; my on-device run did not reach them (see finding 1).
3. System mode following the phone's switch to light, live.
4. Anything at another font size, and any Android older than 16.

**Your test:** the app's storage shows that the Theme row was used on the phone before my run, so you had started testing. You have not yet told me the result; this record waits for it.

Findings and remaining issues:

1. **My automated phone run was invalid and disturbed you.** I ran a tap-and-screenshot script while you were using the phone: its first dump caught your notification panel, it mishandled the screen labels (merged lines such as "Dil, Türkçe"), 10 of its 15 checks failed, and its last "back" key presses took the app to the home screen. Its output printed some text of your notifications; I did not use or record it. It did not change your language or your appearance (both were as you had left them). I stopped, and will not repeat the run while the phone is in use. The pixel readings in items 2 and 4 are the only parts I rely on.
2. **A Material detail found by the tests:** `ListTile` paints the title and the subtitle with the same colour if the theme sets `textColor`, which turned the secondary subtitle into primary text. The theme leaves it unset and gives each style its own colour.
3. **Not themed yet, by design:** buttons, fields, chips, dialogs and sheets get Doxora's colours and font but keep Material's shapes and state-layer strengths until P2-T8.
4. **Your appearance on the phone is now Dark** (your choice). It stays as it is.
5. Nothing is committed. 77 changed entries are in the working tree (P1-T1, P2-T1 to P2-T5, four decision records and this roadmap), none staged.

**Verification record, P2-T6 (2026-12-04).** Implemented after your approval of the plan and your ten conditions, and after your answer on the one conflict with the token file (below). Verified by tests (165 of 165); **not yet seen working on the phone** (see the limits). Record [0005](decisions/0005-motion-primitives.md).

**The conflict, and your decision.** The motion board splits the screen transition at 35% (the old screen leaves in 98 ms, the new one enters in 182 ms) and that number is not in the token file. Your condition 1 makes the token file the only source, so I stopped and asked. You chose to derive the split from tokens that exist: the old screen leaves during `fast` (120 ms) and the new one enters in the rest of `moderate` (160 ms). No new number was written in Dart and no approved file was edited; the result is 22 ms away from the board. The 400 ms of the theme change is not a new duration: it is the token `slow`, whose stated use in the token file includes "theme change".

| Your condition | How it is met |
|---|---|
| 1. The token file is the only source of durations and curves | Every duration, curve and distance is read from `tokens.g.dart`; a test reads the Dart of the motion code, the theme and the app and fails on a `Duration(`, a `Cubic(`, a stock curve, `milliseconds` or any motion number; the token file is unchanged |
| 2. Only approved durations | Only `fast`, `base`, `moderate` and `slow`; the 400 ms is `slow`; the split is derived (above) |
| 3. Right to left and left to right, tested | The transition is tested in English, Turkish and Arabic at five moments of the push and five of the way back; the slide sign comes from the `Directionality` of the screen; Home to Settings in the real app in English and Arabic |
| 4. `MediaQuery.disableAnimations` honoured | The transition does not slide or fade, press feedback does not scale, and the durations are zero; tested at every frame, and when the setting changes while the app runs; Flutter's own animations shorten themselves (a test documents it) |
| 5. Press feedback as a reusable element, no new interface | `DoxoraPressFeedback`, tested (14 tests); applied to no screen |
| 6. No dependency, no Android or `pubspec.yaml` change | None; fingerprints identical |
| 7. No signature animation, no new Settings screens | None |

| File | Change |
|---|---|
| `mobile/lib/core/design/motion/doxora_page_transitions.dart` | new: the shared-axis screen transition that follows the reading direction |
| `mobile/lib/core/design/motion/doxora_press_feedback.dart` | new: the reusable press feedback |
| `mobile/lib/core/design/extensions/doxora_motion.dart` | changed: also gives the distances and scales of the token file |
| `mobile/lib/core/design/theme.dart` | changed: the transition registered for every platform, nothing else |
| `mobile/lib/app/app.dart` | changed: the theme change takes `slow` with the `standard` curve |
| `mobile/test/design/page_transition_test.dart`, `press_feedback_test.dart`, `motion_primitives_test.dart` | new: 23, 14 and 5 tests |
| `mobile/tool/motion_check.dart` | new: a developer tool that runs the real app eight times slower, to look at the transitions on a phone; not part of the app |
| `docs/decisions/0005-motion-primitives.md`, this roadmap (v1.0.20) | new and updated |

| Step | Result |
|---|---|
| Backup before editing | 4 files, fingerprints of 60 files and the 77-entry Git status, kept outside the repository |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **165 of 165** (the 123 earlier tests and 42 new ones) |
| Eight deliberate faults | Run on throwaway copies of the project outside the repository, all caught: the slide ignoring right to left, the transition ignoring reduced motion, a press scale, a duration and the split written by hand, press feedback ignoring reduced motion, no canvas behind the leaving screen, the theme change set to 200 ms by hand |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 69.1 s |
| APK | Build exit 0; permissions unchanged (the debug-only `INTERNET` and the `androidx.core` internal one) |
| Protected files | 57 of 60 fingerprints identical; the 3 that changed are exactly `app.dart`, `doxora_motion.dart` and `theme.dart`. Unchanged: every screen, both controllers, `pubspec.yaml`, `pubspec.lock`, Android, the token file, `tokens.g.dart`, the typography and the fonts |
| Install | `adb install -r`: Success (23:28:53). The stored language and appearance (`en`, `system`) and the old app (`tr`) were kept |

Checked on the TECNO CM5 by me:

1. The APK was installed over the existing app, and the live session was started on the real app (see the status of the session in the findings).

Not checked by me, and so not claimed:

1. **The screen transitions on the phone**, in either direction of writing, at full speed or slowed by `tool/motion_check.dart`; the transition between the old and the new screen with no flash of the window background; and how it feels.
2. **Press feedback on the phone:** it is applied to no screen yet, so there is nothing to press.
3. **Reduced motion on the phone.** Turning "Remove animations" on is a change of a phone setting, which I did not make without your approval.
4. The 400 ms light and dark switch on the phone.
5. Smoothness (frame times). Widget tests cannot measure it.

**Your test:** you tested P2-T6 on the TECNO CM5 and approved it (2026-12-05). This record keeps your acceptance as you gave it and does not list what you looked at, so the items above stay "not checked by me". I did not run any automated tap-and-screenshot test on the phone, because it was in use.

Findings and remaining issues:

1. **A conflict with the token file was raised and settled** (above): one number of the board was not in the source. If you later want the board's exact 98/182 split, it is one new token and one line (option B of the record).
2. **Predictive back is untouched.** The custom transition replaces Android's default builder, whose in-app gesture is off anyway because the manifest does not opt in. Turning it on needs a change to the Android manifest, which was not asked for.
3. **The ripple keeps Material's own timing.** I did not measure whether it matches the board's 280 ms; matching it exactly would need a custom splash. Not done.
4. **Every screen that opens another one now slides along the reading direction** (Home to Settings, Settings to Language and Theme), with no screen file edited. A light and dark switch fades over 400 ms instead of Flutter's 200 ms.
5. **The live session** of the previous task ended at 23:25:28 when the app was closed on the phone, and a new one was started after the install (23:29). Your stored language is now English and your appearance the system, as you left them; the old app still has Turkish.
6. **A stray file in Git:** `mobile/android/.kotlin/sessions/*.salive` is a marker of the Kotlin compiler's session that Gradle created while the live session builds. It is not part of this task and was not touched; it goes away when that compiler process stops. Adding `.kotlin/` to `.gitignore` would keep it out of future status lists.
7. Nothing is committed. 85 changed entries are in the working tree (P1-T1, P2-T1 to P2-T6, five decision records, this roadmap, and the stray Kotlin marker), none staged.

**Verification record, P2-T7 (2026-12-05; approved 2026-12-06).** Implemented after your approval of decision D-11 (custom Dart icons, no dependency) and your instructions. Verified by tests (215 of 215), by a one-time comparison with Chrome, and by one screenshot of the icon sheet on the phone (43 of the 48 icons clearly); the rest of the sheet has not been looked at by me (see the limits). Record [0006](decisions/0006-icon-delivery.md). Where you did not answer a point of the plan, the recommended option was applied: the stroke width and the tonal fill are read from `doxora.css`, all 48 icons are included, no current screen is changed, and the logo mark and scan frame stay with P2-T8.

| Your instruction | How it is met |
|---|---|
| Use the original assets of `icons.js` | The generator reads `icons.js`, the `.ic` rules of `doxora.css` and `screens.js` as they are; none of them is changed (fingerprints identical) |
| The 48 icons identical to the approved designs | 48 of 48 names in the design order; all 102 shapes compared with lengths computed exactly from the original and with edges measured by Chrome; a pixel comparison with Chrome: at worst 25 of 9,216 pixels differ noticeably, in the dashed ring of `gear` |
| `DoxoraIcon`, the generator and the tests | Created (below), 50 new tests |
| Test right to left, sizes, colours, `semanticLabel` | `back` and `chev` mirror and are the mirror image of their left-to-right picture; the other 46 are identical in both directions; 20, 24 and 28 dp (the token sizes) with no icon clipped and the stroke scaling with the size; explicit, theme and opacity colours read from the real pixels; active fill only on the four icons that have it; one labelled image for a screen reader, and silence without a label |
| No change to `ThemeData`, Android or `pubspec.yaml` | None; fingerprints identical |
| No dependency | None |

| File | Change |
|---|---|
| `mobile/tool/gen_icons.dart` | new: the generator (`dart run tool/gen_icons.dart`, or `--check`); strict about anything it does not know |
| `mobile/lib/core/design/icons/icons.g.dart` | new, generated, 1,305 lines: `DoxoraIcons` (the 48 icons and `values`) and `DoxoraIconStyle` (grid, stroke width, tonal opacity, read from the design) |
| `mobile/lib/core/design/icons/doxora_icon_data.dart`, `doxora_icon.dart` | new: the shape and icon data, and the `DoxoraIcon` widget |
| `mobile/tool/icon_check.dart` | new: a developer sheet of all the icons for the phone; not part of the app |
| `mobile/test/design/icon_parity_test.dart`, `icon_generator_test.dart`, `icon_widget_test.dart`, `icon_check_test.dart` | new: 9, 20, 19 and 2 tests |
| `mobile/test/design/fixtures/icons_reference.json` | new: the reference measurements (about 11 KB), with how they were made written inside |
| `docs/decisions/0006-icon-delivery.md`, this roadmap (v1.0.21) | new and updated |

| Step | Result |
|---|---|
| Backup before editing | The roadmap and fingerprints of 73 files (including the three design files and the token file), kept outside the repository |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **215 of 215** (the 165 earlier tests and 50 new ones) |
| Shapes against the original | Lengths of 102 shapes within 0.206%, edges of 48 icons within 0.065 grid units |
| Pixels against Chrome (once, not kept) | 48 icons at 96 px: worst icon `gear`, 25 of 9,216 pixels differ by more than 64 of 255 (0.27%); largest mean difference 0.92 of 255; total ink +0.012% |
| Ten deliberate faults | Run on throwaway copies of the project outside the repository, all caught (see the record) |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 109.1 s |
| APK | Build exit 0; permissions unchanged (the debug-only `INTERNET` and the `androidx.core` internal one) |
| Protected files | 73 of 73 fingerprints identical |
| Install | `adb install -r`: Success (19:27:04). The stored language and appearance (`tr`, `system`) and the old app (`tr`) were kept; the installed app started (process alive, in front at 19:27:14) |

Checked on the TECNO CM5 by me:

1. The new APK installed over the existing app and started; the live session was then started on the icon sheet (`tool/icon_check.dart`, started 19:28:50, no errors) so that the icons can be seen, because no screen of the app uses them yet.
2. **A real screenshot of the first screen of the sheet (19:29, dark mode):** 43 of the 48 icons, from `scan` to `globe` without `adjust`, are drawn crisply with one stroke weight, round ends and joins; the corner brackets of `scan` and `ocr`, the camera, the folder, the lock and the others read as the design; the ring of the gear shows its dashes. A floating button of the phone's system covers `adjust` in the picture, so I did not judge that one.

Not checked by me, and so not claimed:

1. **The rest of the sheet on the phone.** The log showed touches on the sheet seconds before I looked, so I did not scroll it. I have not seen `adjust`, `alert`, `checkCircle`, `moon` and `sun`, nor the sections for the three sizes, the active state, the colours, right to left and the comparison with the Material icons, nor the sheet in light mode.
3. **The app's own screens after the install.** The installed app started, but I did not read its screen. No screen was changed, so it should look as before, with Material icons.
4. Accessibility with TalkBack on the phone (semantics are tested only in the test framework).
5. Another Android version or screen density.

**Second visual review (2026-12-05, after your request to deal with visual differences).** I found no visual difference to fix: the ten items in my earlier report were deliberate faults that the tests caught, not differences in the icons. To check the icons by eye anyway, the 48 were drawn by Flutter and by Chrome at 144 px and laid over each other (Flutter only in magenta, Chrome only in green): the overlay shows no coloured edge anywhere. Counting pixels that differ by more than a third of the range: `gear` 9 and 4, `search` 3, `filters` 1, `checkCircle` 1, every other icon 0, out of 20,736 pixels per icon. Nothing is clipped, `gear` keeps its dashes, `back` and `chev` point as in the design in left to right (their mirroring is covered by the tests). No file was changed by this review, so the APK on the phone is still the one installed at 19:27.

**Your test:** you reviewed the icons on the TECNO CM5 and approved P2-T7 on 2026-12-06. I do not have a list of what you looked at, so the "not checked by me" items above stay as written. The live session on the icon sheet ended twice by itself, when the phone lost its USB connection (19:39:05 and 20:31:09); nothing in the project changed because of it.

Findings and remaining issues:

1. **A measurement trap, found and avoided.** Both Chrome and Flutter measure the length of a curve coarsely at the size of the 24 grid (a circle of radius 3.3 came out 2.5% short in Chrome, and `scan` 1.4% short in Flutter). The dashes of the gear are therefore cut on a larger copy of the path, the tests measure on a larger copy, and the reference lengths come from an exact calculation rather than from Chrome.
2. **The icons are not used by any screen yet.** The app still draws its four icons from the Material icon font (about 593 KB compressed in the APK); that stays until the components of P2-T8 or the screens of Phase 3 adopt the set. The icon sheet is the only place they can be seen today.
3. **The live session now runs the icon sheet** (`tool/icon_check.dart`), not the real app, so the installed app on the phone is the sheet build until the session is switched back.
4. **Mirror comparison tolerance.** A mirrored icon differs from its left-to-right picture by up to 9 of 255 on an anti-aliased edge (the pencil), so the test allows 16; a real mirroring fault differs by the full range.
5. **P2-T5 is still marked as waiting for your approval** in this roadmap; I recorded P2-T6 as approved because you said so.
6. **The stray Kotlin marker** (`mobile/android/.kotlin/sessions/*.salive`) of the last task disappeared by itself; a new one appeared while Gradle was building and was gone again when I counted at the end. It is not mine and not part of the task.
7. Nothing is committed. 95 changed entries are in the working tree (P1-T1, P2-T1 to P2-T7, six decision records and this roadmap), none staged; the count was 96 while the Kotlin marker existed.

**Verification record, P2-T8a (2026-12-06; approved 2026-12-06).** Implemented after your approval of the split of P2-T8 and your three decisions: Material component themes made from the Doxora tokens (the current theme and the existing screens kept), only the missing tokens added to the token file, and the replacement of the Material icons in Home and Settings left for a separate task. Verified by tests (302 of 302), by a rendering of the sheet in light and dark, and by thirteen deliberate faults; **I have not looked at the components on the phone** (see the limits). Record [0007](decisions/0007-core-components.md), which also lists where the preview and the tokens disagree and what was chosen.

| Your instruction | How it is met |
|---|---|
| Backup you can restore | Before any change: the changed files and fingerprints of 3,027 files, kept outside the repository with a restore note |
| Look at the current files and the Git diff | Done; 95 entries in the working tree before (all earlier tasks, uncommitted) |
| Material component themes from the tokens, current theme kept | `component_themes.dart`: filled and tonal buttons, text buttons, icon buttons, switch colours, slider, text field; `theme.dart` only gains the lines that call it (checked by comparing with the backup) |
| Add only the missing tokens, change or delete nothing | 27 sizes added to the `size` group of `doxora.tokens.json`, each read from `doxora.css`; the file's diff is additions and one comma; `verify-tokens.js`: ALL CHECKS PASSED; `tokens.g.dart` regenerated, parity 266 of 266 |
| Existing screens unaffected | No screen file changed. One visible effect: the `IconButton` of Home takes the text colour of the theme |
| Icons in Home and Settings | Not touched, as decided |
| No Commit or Push, nothing else started | Done; P2-T8b to P2-T8d not started |

| File | Change |
|---|---|
| `design-preview/tokens/doxora.tokens.json` | 27 sizes added; `tokens.js` and `verification-report.txt` regenerated (`tokens.css` is identical) |
| `mobile/lib/core/design/tokens.g.dart`, `extensions/doxora_spacing.dart` | regenerated; 27 getters added; `test/design/theme_test.dart` lists them |
| `mobile/lib/core/design/component_themes.dart`, `theme.dart` | new; lines added to the theme |
| `mobile/lib/core/design/components/` | new, nine files: `doxora_button`, `doxora_icon_button`, `doxora_chip`, `doxora_segmented_control`, `doxora_text_field`, `doxora_search_field`, `doxora_switch` (with the row), `doxora_slider` (thumb, track, row), `doxora_collapsed_decoration` |
| `mobile/test/design/components/` | new, nine files, 87 tests |
| `mobile/tool/component_check.dart` | new: a sheet of all the components, working, in English and in Arabic (right to left), for the phone; not part of the app |
| `docs/decisions/0007-core-components.md`, this roadmap (v1.0.23) | new and updated |

| Step | Result |
|---|---|
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **302 of 302** (the 215 earlier tests, 87 new) |
| What the tests look at | The real pixels of each component in light and dark: heights and widths against the tokens, colours, outlines and rings, corners, the switch thumb position, the slider track and thumb; press scale; right to left (order, mirrored positions, slider direction); reduced motion; touch targets; screen-reader labels and states |
| Thirteen deliberate faults | Run on a throwaway copy outside the repository (deleted), all caught: wrong button radius, no press scale, switch thumb 2 dp off, wrong chip fill, wrong dark segment colour, no 48 dp clear target, 1 dp focus ring, slider track 2 dp thicker, chip animating under reduced motion, a hand-written duration, a lost icon-button label, a thumb placed from the left, and a token changed without regenerating |
| Defects the tests found in my own first version | Chip fill was white when off (not transparent); a chip crashed the layout under reduced motion (an `AnimatedSize` without a duration); the slider's filled track was 6 dp, not 4; the text field drew a second outline taken from the theme; a slider with a long label overflowed; the chip sat in the middle under a fixed width |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 109.6 s |
| Protected files | Unchanged: `pubspec.yaml`, `pubspec.lock`, Android, every screen, the controllers, the fonts, the icons and the three icon design files. Changed on purpose: the token file and its generated files, `theme.dart`, `doxora_spacing.dart`, `theme_test.dart` |
| Install | `adb install -r`: Success (10:41:03). The stored language and appearance (`tr`, `system`) and the old app (`tr`) were kept |
| Live session | Started 10:41:06 on the component sheet (`tool/component_check.dart`); the app started 10:42:11; no error in the log; the app was in front of the phone |

Checked on the TECNO CM5 by me:

1. The new APK installed over the existing app; the live session started on the component sheet and the app was running with no error in the log.

Not checked by me, and so not claimed:

1. **How the components look and feel on the phone.** Touch events were arriving on the phone when I looked, so I took no screenshot and sent no touch. I have not seen the sheet on the real screen: the fonts, the sharpness, the press feedback, the switch and slider by finger, the keyboard with the fields, or Arabic text.
2. The installed app (`main.dart`) after the install: no screen of it uses the new components, so it should look as before, but I did not look.
3. Light mode on the phone, TalkBack on the phone, another Android version or screen density.
4. The rendering of the sheet that I did look at (an image drawn by the test framework) has placeholder blocks instead of letters, because tests carry no fonts; it showed the shapes, colours and mirroring only.

**Your test:** you reviewed the components on the TECNO CM5 and approved P2-T8a on 2026-12-06. I do not have a list of what you looked at, so the "not checked by me" items above stay as written. You did not ask for a change to the three differences between the preview and the tokens, or to the 44 dp segmented control, so they stand as recorded.

Findings and remaining issues:

1. **Preview against tokens.** Three differences, resolved for the token file (button label 15 dp 500 against the preview's 14.5 dp 600 for the primary; text in the fields 15 dp; search field 52 dp). Each is a one-line change if you prefer the preview.
2. **Touch targets.** A chip row is 48 dp tall, the small button and the clear button sit in 48 dp targets, and the segmented control stays 44 dp tall as designed (below the 48 dp advice). Say if the segmented control should be 48.
3. **Not yet themed or built:** snackbar, bottom sheet, dialog, progress, lists, empty and error states, skeleton and the scan frame (P2-T8b to P2-T8d); the gallery and golden files (P2-T9); the guard tests for the whole app (P2-T10, only the new files are guarded for now).
4. **The live session runs the component sheet** (`tool/component_check.dart`), not the real app, so the installed app on the phone is the sheet build until the session is switched back.
5. **P2-T5 is still marked as waiting for your approval** in this roadmap.
6. Nothing is committed. The working tree has the changes of P1-T1, P2-T1 to P2-T8a, seven decision records, this roadmap and the token files, none staged.

**Verification record, P2-T8b (2026-12-06; approved 2026-12-06).** Implemented after your approval of the plan and your eight conditions. Verified by tests (382 of 382), by a rendering of the sheet in light and dark, and by twelve deliberate faults. **The phone was disconnected when the build finished; after it was reconnected the APK was installed and the app runs (see the table), but I have not seen the lists on the phone.** Details and the choices made are in [0007](decisions/0007-core-components.md), section P2-T8b.

| Your condition | How it is met |
|---|---|
| 1. The five components only | `DoxoraDocumentThumbnail`, `DoxoraDocumentRow`, `DoxoraHighlightedText`, `DoxoraGroupedList` (with its row) and `DoxoraSectionHeader`; nothing else was built (the one change to an earlier component is an optional icon size on `DoxoraIconButton`) |
| 2. Existing tokens only, no fixed colours or sizes in the components | No colour, size, radius, duration or curve is written in a component: a test reads the files and fails on any (and was shown to catch one). The 13 numbers the lists needed were not in the token file and were added to it, as your approved plan listed (record 0007); no existing token changed |
| 3. Light, dark, right to left; Arabic, Turkish, English | Every component is tested in light and dark; the three languages are tested for order, mirroring, long text and the arrow; the picture of a document is not mirrored |
| 4. No dependency, no Android change | None |
| 5. Temporary sample data, no document storage | The sheet draws made-up rows and a few grey lines on white paper; no document is stored or read |
| 6. Long text, empty values, errors | Long titles in three languages, an empty title, no facts, many facts, a very long label and header, an empty group, a group with no title, ranges that are empty, reversed, out of bounds or overlapping, a picture that fails to load |
| 7. `dart format`, `flutter analyze`, `flutter test`, `tools/check.ps1` | All run, below |
| 8. Build and install the APK, check it runs, give you the experience | The APK (built 11:11:56) was installed with `adb install -r` at 15:39:30: `Success`. A live session on the component sheet was then started on the TECNO CM5 (15:41:12, `app.started`, no error or exception in its log), and the app is in front. **Not done by me: looking at the lists on the screen**, see below |

| File | Change |
|---|---|
| `design-preview/tokens/doxora.tokens.json` | 12 sizes and 1 state opacity added; `tokens.js` regenerated; `tokens.g.dart` regenerated (parity 279 of 279) |
| `mobile/lib/core/design/extensions/doxora_spacing.dart`, `test/design/theme_test.dart` | 12 getters and their test entries |
| `mobile/lib/core/design/components/` | new, five files: `doxora_document_thumbnail`, `doxora_document_row`, `doxora_highlighted_text`, `doxora_grouped_list`, `doxora_section_header`; `doxora_icon_button.dart` gains `iconSize` |
| `mobile/test/design/components/` | new, four files (thumbnail, row, highlighted text, grouped list and header), 80 tests; the sheet test is rewritten |
| `mobile/tool/component_check.dart` | **the temporary preview** (see "Preview request" below): a bar with Light/Dark and English/Turkish/Arabic switches, the five components in every case, made-up sample documents |
| `docs/decisions/0007-core-components.md`, this roadmap (v1.0.25) | updated |

| Step | Result |
|---|---|
| Backup before editing | The changed files and fingerprints of 1,254 files, kept outside the repository with a restore note |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **399 of 399** (the 302 earlier tests, 97 new); it was 382 before the preview request and 385 before the pages request |
| `tools/check.ps1` | Run after each request, the last time after the pages request (67.0 s): 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK |
| Twelve deliberate faults | On a throwaway copy (deleted): the paper mirroring, no dimming in dark, a broken picture showing nothing, the highlighter trusting any range, no 2 dp bar, a wrong gap, a title of three lines, no dividers, an empty group drawing its title, a header link without a 48 dp target, a colour written by hand, a token changed without regenerating. All are caught, after two tests were made stricter because they missed the first run (the paper mirror test used a fixed left side; a screen-reader test was added). One planned fault (merging the row's reading differently) changes nothing a screen reader hears, so it is not a fault |
| Defect the preview found | A very long link in the section header overflowed its row (878 px). The link now takes at most half the line and wraps in two lines at most (`doxora_section_header.dart`), and a test covers it. Found because the preview has a case my tests did not have |
| Defect the tests found in my first version | The highlighted text with no line limit was cut to one line by its ellipsis |
| Protected files | Unchanged: `pubspec.yaml`, `pubspec.lock`, Android, every screen, the controllers, the fonts, the icons, the theme (`theme.dart` is unchanged by this task). Changed on purpose: the token file and its generated files, `doxora_spacing.dart`, `theme_test.dart`, `doxora_icon_button.dart`, the component sheet |
| Install and live session | `adb devices`: TECNO CM5 `device` (not `unauthorized`). First install `adb install -r`: Success (15:39:30); a live session on the sheet ran 15:41 to 15:52 and answered your touch. At 15:52 I stopped it and installed the **preview build** (`-t tool/component_check.dart`, `adb install -r`: Success, started, has focus); at 16:14 and again at 16:20 the build with the drawn pages (Success, started, has focus). No live session is open now |

Checked on the TECNO CM5 by me: the install succeeded, the app started and has focus, and its log has no error. I took no screenshot and sent no touch, because your finger was on the phone.

**Preview request (2026-12-06, after your first look at the phone).** You asked for a temporary preview of the five components with made-up data and switches for Light/Dark and English/Turkish/Arabic, without changing the app's screens or adding a feature. It is `mobile/tool/component_check.dart` (a developer entry point nothing imports; `lib/main.dart` and every screen are unchanged). A bar at the top switches Light/Dark and the language (the app is then really in that language: Arabic is right to left) and shows the last thing you touched. The five components appear in these cases: thumbnails with a page, a picture, a picture that fails to load, and empty; rows with a page, a picture, a failing picture, a very long title, a search result with the match marked (short and long), no title, no facts, many facts, and no page; the highlighted text short, long with no limit, in two lines, and with unusable ranges; a group with a disabled row, one with a very long label and no title, and an empty group; section headers with a link, without, and with a very long title and link. The sample picture is a bitmap built in the code. The earlier components follow, for comparison. Nothing is saved or read.

The build with this preview is a **separate APK**: `flutter build apk --debug -t tool/component_check.dart`, installed with `adb install -r` at 15:53 over the app (same package `com.doxora.app`, so its saved settings stay). While it is installed the phone shows the preview, not the app; installing the normal build (`tools/check.ps1` builds it, or `flutter run`) puts the app back. A copy of the installed file is kept outside the project, and `tools/check.ps1` afterwards rebuilt the normal APK in `build/`. The log of the first start shows one image-decoding error, the failing-picture sample, on purpose.

**Pages request (2026-12-06, after your look at the preview).** You found no document pictures to inspect and asked for three or four, an Arabic one among them, shown in `DoxoraDocumentThumbnail`. `mobile/tool/sample_pages.dart` draws four pages: an English letter (text from the left), an invoice (table, totals), an Arabic contract (right to left, text from the right) and a wide receipt (a circle and a square, to see squeezing). They are 420 by 594 px (an A4 sheet) and 594 by 420, none 3 by 4, so every thumbnail has to crop. **They are not image files in an assets folder:** an assets folder needs an entry in `pubspec.yaml`, which this project keeps untouched, so each page is drawn when the sheet opens, with the app's own typeface (so the Arabic is shaped by the real font), and encoded as PNG; the thumbnails decode it like any picture. If you want real files in an `assets` folder instead, that is a `pubspec.yaml` change I will make only on your word. No dependency, no network. The sheet shows them in the thumbnails (English, invoice, Arabic, wide) and in rows (an English document with an English search result, an Arabic one with an Arabic search result, the invoice, the wide page), whatever the language of the app, so you can see the text direction of a document inside every language of the app.

Tests (14 new, `sample_pages_test.dart` and the sheet test): sizes and PNG format; the English text hangs from the left margin and the Arabic from the right (ink measured, with the real typeface loaded); the Arabic page has real letters, not blocks; in a thumbnail, in light and dark: 48 by 64 dp, a portrait page cropped from the top edge to edge, a wide page showing its middle with the circle and the square still round and square (within 1 dp) and at the right place, the paper dimmed in dark; the heading of each page stays on its own side in an English and an Arabic app. Deliberate faults, each caught: the picture stretched instead of cropped (`BoxFit.fill`), cropped from the middle instead of the top, the Arabic body drawn left to right, the Arabic heading drawn left to right. Looked at by me: the four pages and the thumbnails in dark as images drawn by the test framework with the real typeface (the Arabic is shaped and right to left, the invoice and the crop are as expected). On the phone: the first start with the pages logs one decoding error, the failing-picture sample, so the four PNGs decode there. Not checked by me: how it looks on the screen of the phone.

Not checked by me, and so not claimed:

1. **How it looks and feels on the phone:** the rows, the highlight and the groups, the fonts, Arabic and Turkish text, light and dark on the real screen, long text, TalkBack. I have not seen any of it; it is for your test.
2. The rendering I did look at was drawn by the test framework, with placeholder blocks for letters: it showed the layout, the colours, the dimmed paper in dark, the highlight, the dimmed disabled row and the mirrored order, not the type.

**Your test:** you reviewed the components on the TECNO CM5 (the preview with the drawn pages) and approved P2-T8b on 2026-12-06. I do not have a list of what you looked at, so the "not checked by me" items above stay as written. You did not ask for a change to the points under "Findings and remaining issues" (list rows do not scale on press, the section header with a link is about 3 dp taller than the preview, the 13 tokens added), so they stand as recorded. The temporary preview stays in `mobile/tool/component_check.dart` for the next tasks; the phone still has the preview build installed until the normal build is installed again.

Findings and remaining issues:

1. **Tokens and your second condition.** The lists needed 13 numbers that were not in the token file. I read your condition as "no number or colour inside a component" and added them to the token file, as the approved plan said. If you meant that no token may be added, say so and I will revisit.
2. **Press feedback:** list rows do not scale on press; buttons and chips do.
3. **The section header with a link** is about 3 dp taller than the preview, for the 48 dp target.
4. **The live session** of P2-T8a ended with the phone's disconnection; there is no session now.
5. **P2-T5 is still marked as waiting for your approval** in this roadmap.
6. Nothing is committed.

**Verification record, P2-T8c (2026-12-06).** Implemented after your approval of the plan "exactly within the proposed scope". Verified by tests (533 of 533), by fifteen deliberate faults, and by the standard checks. **The phone screen was off and locked (ambient display, keyguard) when I installed and launched, so the apps are installed and running but I have not seen the components on the screen.** Details and the choices made are in [0007](decisions/0007-core-components.md), section P2-T8c.

| Your condition | How it is met |
|---|---|
| Within the proposed scope | Snackbar with Undo, dialog (permanent delete only), bottom sheet, determinate progress, their interaction states, the Material themes of the four, seven tokens, the preview section. Nothing else was built |
| Existing tokens and component architecture | Colours, radii, shadows, durations, curves, the scale of the dialog and the 4 seconds all come from the generated tokens; the guard test that reads every file of `components/` found no value written by hand (and was shown to catch one) |
| No new dependency; no Android, localization or unrelated component change | None: `pubspec.yaml`, `pubspec.lock`, Android, `lib/l10n` and every screen are byte-identical to before. `DoxoraButton` (T8a) gained a `danger` kind and an `autofocus` flag, announced in the plan's "dialog" part and below |
| Light and dark; English, Turkish, Arabic right to left | Every component is tested in light and dark and in the three languages (order, mirroring, the bar growing from the right in Arabic, text at the start); the sheet switches the three languages and both themes and presses every control |
| Automated tests and standard checks | Below |
| Fresh APK, installed and launched | Below, with what I could not see |

| File | Change |
|---|---|
| `mobile/lib/core/design/components/` | new, four files: `doxora_snackbar.dart`, `doxora_dialog.dart`, `doxora_bottom_sheet.dart`, `doxora_progress.dart`; `doxora_button.dart` gains the `danger` kind (red, for the confirmation of a permanent delete) and `autofocus` |
| `mobile/lib/core/design/component_themes.dart`, `theme.dart` | four Material themes (snackbar, dialog, bottom sheet, progress) written from the tokens and wired in four lines; nothing in the existing theme changed |
| `design-preview/tokens/doxora.tokens.json`, `tokens.js`, `mobile/lib/core/design/tokens.g.dart`, `extensions/doxora_spacing.dart`, `test/design/theme_test.dart` | 7 sizes added (`sheetHandleWidth` 36, `sheetHandleHeight` 4, `sheetPaddingTop` 18, `sheetPaddingBottom` 30, `sheetGap` 12, `overlayMaxWidth` 360, `progressTrack` 6); parity 286 of 286; no existing value changed |
| `mobile/test/design/components/` | new, seven files: `snackbar_test`, `dialog_test`, `bottom_sheet_test`, `progress_test`, `button_danger_test`, `overlay_themes_test`, `overlay_harness` (helpers) |
| `mobile/tool/component_check.dart`, `component_check_test.dart` | the preview gains section 6 (delete with Undo, the dialog, the export sheet and a long list, a progress of 12 pages with Cancel) in the three languages and both themes; its test presses all of it |
| `docs/decisions/0007-core-components.md`, this roadmap (v1.0.29) | updated |

| Step | Result |
|---|---|
| Backup before editing | The files to change and fingerprints of 1,244 files, kept outside the repository with a restore note |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **533 of 533** (the 399 earlier tests, 134 new) |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 57.8 s |
| Fifteen deliberate faults | On a throwaway copy (deleted), each caught by the tests: a snackbar that ignores the 4 seconds, Undo pressable twice, the wrong Petrol, Cancel without the first focus, a tap outside that confirms, a dialog that scales with reduced motion, a sheet without the keyboard room, a clipped sheet shadow, a progress value not clamped, a bar that grows from the left in Arabic, a second screen-reader node on the bar, a danger button in Petrol, a colour written by hand, a token changed without regenerating, and a sheet with 20 dp corners. The last one **was missed at first** (the corner test could not tell 20 from 28) and the test was made stricter. One planned fault was not a fault: the extra `Material` I had put around the snackbar for the ink of Undo is not needed (the button has its own), so I removed it |
| Defects the tests and the preview found in my first versions | A snackbar with an action did not time out (Material keeps it until it is pressed; the bar now says it does not, except with a screen reader). A very long title overflowed the dialog and the sheet (the title now scrolls with the content). The sheet clipped its own shadow (its clip is now off). A second press of Undo during the exit ran the action again (guarded) |
| Protected files | Unchanged: `pubspec.yaml`, `pubspec.lock`, Android, `lib/l10n`, `main.dart`, every screen. Changed on purpose: the files in the table above |
| Phone | `adb devices`: TECNO CM5 `device`. Normal debug APK (17:13) `adb install -r`: Success, launched: `MainActivity` resumed, process alive, the Flutter engine started, no error in the log. Preview debug APK (`-t tool/component_check.dart`, 17:14) installed over it: Success, launched the same way. The phone is now showing nothing: it was in ambient display with the lock screen, which I did not touch. No live session is open |

Checked on the TECNO CM5 by me: the two installs succeeded and the two launches reached a resumed `MainActivity` with a running Flutter engine and no error in the log. I took no screenshot and sent no touch, because the phone was locked (and it had been in use a few minutes before).

Not checked by me, and so not claimed:

1. **Everything on the screen:** how the snackbar, dialog, sheet and bar look and feel, the fonts, Arabic and Turkish text, light and dark on the real screen, the drag of the sheet, the system back gesture, TalkBack, and that the sample picture and pages draw there.
2. The rendering I rely on was drawn by the test framework (real pixels, placeholder blocks for letters unless a test loads the typeface), so it shows layout, colours and states, not the type.

**Your test:** pending. The phone has the preview build: open the app, scroll to "6. Snackbar, dialog, bottom sheet, progress", switch Light/Dark and the language at the top.

Findings and remaining issues:

1. **The preview has no snackbar or dialog.** The identity's preview describes only the behaviour ("Undo for 4 seconds", "dialog for a permanent delete only"). The colours and shapes are my choice from the tokens: a deep Petrol bar (`petrol.900`, white text 13:1, amber Undo 7.4:1; Petrol 700 gave the amber only 3.6:1), 16 dp corners and the floating shadow; a dialog on the surface colour with 20 dp corners and the modal shadow. Tell me if you want them different.
2. **A screen reader keeps the snackbar until it is dismissed or answered** (four seconds is too short to find the button by swiping). This differs from the plain four seconds of the motion page and is deliberate; the outcome is then `dismissed`, not `timedOut`.
3. **`DoxoraButton` changed (T8a):** a `danger` kind and `autofocus`; the other kinds are untouched and their tests pass.
4. **Sheet handle** is on by default (36 by 4 dp); it is not in the design's export sheet. It can be switched off.
5. **The theme now has four more Material themes**, so a plain Material snackbar, dialog, bottom sheet or progress indicator already looks like Doxora; no screen uses them yet.
6. **The phone has the preview build installed, not the app.** `tools/check.ps1` rebuilt the normal APK in `build/` before the last install.
7. **P2-T5 is still marked as waiting for your approval.**
8. Nothing is committed.

---

**Verification record, P2-T8d (2026-12-06).** Implemented after your approval of the plan and your nine points. Verified by tests (621 of 621), by fifteen deliberate faults, by the standard checks, and by a look at `git status` and the fingerprints. **The phone was unlocked with the app in front, but I took no screenshot and sent no touch (it was in use), so the apps are installed and running and I have not seen the components on the screen.** Details and the choices made are in [0007](decisions/0007-core-components.md), section P2-T8d.

| Your point | How it is met |
|---|---|
| 1. The four components and the static scan frame | `DoxoraEmptyState` and `DoxoraErrorState`, `DoxoraBanner`, `DoxoraSkeleton` (with box, row and list), `DoxoraScanFrame` (with its painter) and `DoxoraCornerBrackets`; nothing else was built |
| 2. No dependency | None: `pubspec.yaml` and `pubspec.lock` are byte-identical to before |
| 3. No shimmer, nothing heavy in the skeleton | One fade of opacity between 55% and 100%, driven by one controller, three slow pulses (6 s) and then still; no gradient, no shader, no sweep, no custom painter; none at all with reduced motion; it stops by itself when the screen is not showing. A test reads the file and fails on any of those words (and was shown to catch a gradient) |
| 4. Existing tokens, no colour by hand | Every colour is a token (`errorContainer`, `errorSolid`, `scannerFrame`, `scannerFrameLocked`, `brandHero`, `brandOnHero`, `bgSurfaceStrong`...); no colour token was added. The numbers (bracket lengths and strokes, the dash, the fills, the disc, the pulses) were not in the token file and were added to it by the generator pipeline, as the approved plan listed, from `doxora.css` and the motion page; no existing token changed. The guard test that reads every file of `components/` found no value written by hand (and was shown to catch one) |
| 5. English, Turkish, Arabic, right to left, light and dark | Every component is tested in light and dark and in the three languages (centring, start and end, the bars, the thumbnail of the skeleton at the right in Arabic); the scan frame is not mirrored and a test proves it; the sheet switches both and presses every control |
| 6. Earlier components untouched | `git status` and the fingerprints: no file of T8a, T8b or T8c changed (their code, tests and themes). Only additions to `doxora_motion.dart`, `doxora_spacing.dart`, `tokens.g.dart` and the token tests |
| 7. No camera | The scan frame is a painter and a widget that only draw; a test reads the file and fails if it mentions the camera package or a permission, or if it holds an animation controller |
| 8. Tests, format, analyze, APK, install, launch | Below |
| 9. `git diff`, unintended files, no commit | `git status` lists the same 49 entries as before I began (new files are in untracked folders); no scratch, log, image or APK file is in the repository; `git diff` shows only the changes of the earlier tasks and the token files. Nothing is committed or pushed |

| File | Change |
|---|---|
| `mobile/lib/core/design/components/` | new, four files: `doxora_empty_state.dart` (both states), `doxora_banner.dart`, `doxora_skeleton.dart`, `doxora_scan_frame.dart` |
| `design-preview/tokens/doxora.tokens.json`, `tokens.js`, `mobile/lib/core/design/tokens.g.dart` | 19 tokens added: 12 sizes (`scanBracketLength` 24, `scanBracketStroke` 5, `scanEdgeStroke` 2, `scanDash` 7, `scanDashGap` 6, `heroBracketSize` 22, `heroBracketStroke` 2.5, `heroBracketRadius` 10, `heroBracketInset` 10, `stateIconTile` 72, `skeletonTitleShare` 0.7, `skeletonMetaShare` 0.45), 4 state values (`scanFillSearching` 0.06, `scanFillFound` 0.14, `heroBracketAlpha` 0.3, `skeletonPulseMin` 0.55), 1 count (`skeletonPulses` 3) and 2 distances (`bannerSlide` 12, `bannerIconFrom` 0.8); parity 305 of 305 |
| `mobile/tool/gen_tokens.dart`, `test/design/token_parity_test.dart` | `skeletonPulses` added to the list of counts (not durations) |
| `mobile/lib/core/design/extensions/doxora_motion.dart`, `doxora_spacing.dart`, `test/design/motion_theme_test.dart`, `theme_test.dart` | getters for the new tokens and their checks |
| `mobile/test/design/components/` | new, four files: `empty_state_test`, `banner_test`, `skeleton_test`, `scan_frame_test` |
| `mobile/tool/component_check.dart`, `component_check_test.dart` | the preview gains section 7 (the empty state with and without an action, the error state, the banner with its buttons, the skeleton with a reload button, the scan frame in its three states and a page at an angle, the corner brackets) in the three languages and both themes |
| `docs/decisions/0007-core-components.md`, this roadmap (v1.0.30) | updated |

| Step | Result |
|---|---|
| Backup before editing | The files to change and fingerprints of 1,255 files, kept outside the repository |
| `dart format` (check only), `flutter analyze` | 0 changes; no issues |
| `flutter test` | **621 of 621** (the 533 earlier tests, 88 new) |
| `tools/check.ps1` | 5 passed, 0 failed, 3 skipped (backend has no code), RESULT: OK, 89.7 s |
| Fifteen deliberate faults | On a throwaway copy (deleted), each caught: the edge never dashed, a locked page still Amber, arms half as long, the frame mirrored in right to left, square brackets, a title not centred, an error not announced, a colour written by hand, a banner with no fade, the title and sentence read apart, a pulse that ends dim, a skeleton that moves with reduced motion, a gradient in the skeleton, a thumbnail of 52 dp, a token changed without regenerating. Three **were missed or invalid at first** (a chamfer I had called "square", a mutation that changed nothing a screen reader hears, and a gradient that failed to compile) and were redone properly |
| Defects the tests found in my first versions | Texts of the empty state and of the banner were merged into one reading with the buttons (a screen reader could not reach them separately): each is now its own node, with the title and sentence of the banner read as one; a `const` constructor with an assertion on a list length did not compile |
| Protected files | Unchanged: `pubspec.yaml`, `pubspec.lock`, Android, `lib/l10n`, `main.dart`, every screen, `theme.dart`, `component_themes.dart` and every component of T8a to T8c |
| Phone | `adb devices`: TECNO CM5 `device`, unlocked, awake. Normal debug APK (19:31) `adb install -r`: Success, launched: `MainActivity` the top resumed activity, process alive, the Dart VM service started, no error in the log. Preview debug APK (`-t tool/component_check.dart`, 19:32) installed over it: Success, launched the same way; the log shows the one decoding error of the sample picture that fails on purpose and no other error. The phone now has the preview build. No live session is open |

Checked on the TECNO CM5 by me: the two installs succeeded and the two launches reached the top resumed `MainActivity` with a running Flutter engine and no error in the log (the decoding error of its failing sample picture, which is on purpose, shows that the sheet was drawing). I took no screenshot and sent no touch.

Not checked by me, and so not claimed:

1. **Everything on the screen:** how the states, the banner, the skeleton and the frames look and feel, the fonts, Arabic and Turkish text, light and dark on the real screen, the three pulses to the eye, TalkBack.
2. The rendering I rely on was drawn by the test framework (real pixels, placeholder blocks for letters unless a test loads the typeface), so it shows layout, colours and states, not the type.

**Your test:** pending. The phone has the preview build: open the app, scroll to "7. Empty and error states, banner, skeleton, scan frame", switch Light/Dark and the language at the top.

Findings and remaining issues:

1. **The identity's preview has no picture of an empty or error state.** Their looks come from the tokens: an icon on a 72 dp disc (light Petrol, or light red with the red alert), a `headline` title, a `body` sentence, one primary button, centred, at most 360 dp wide. The banner follows the motion page (light red container, 12 dp corners, alert, bold line, sentence, 12 dp slide and fade, icon settling 80% to 100%), with the action and close button of my choice. Tell me if you want any of it different.
2. **The skeleton's pulse is my reading** of the motion page (55% to 100% in 1.2 s): 1.2 s up and 1.2 s down is one pulse, three pulses, ending at full opacity, 6 seconds in all.
3. **The locked frame's fill** is the locked colour at 14%; the preview's CSS uses a slightly lighter green for the fill than for the edge. One colour is simpler and the difference is small.
4. **The scan frame has no animation, no detection and no camera:** those are Phase 6. The breathing loader of the motion page is not built here either.
5. **The phone has the preview build, not the app**; `tools/check.ps1` rebuilt the normal APK in `build/` before the last install.
6. **P2-T8c and P2-T5 are still marked as waiting for your approval.**
7. Nothing is committed.

---

**Record, motion system (2026-12-17).** Decision record [0016](decisions/0016-motion-system.md). Lists, states, loading marks, progress and success marks of the whole app use a few shared motion pieces built on the design tokens, and all of them stand still with reduced motion. No dependency was added and no logic was changed. Covered by automated tests; the smoothness of the motion was not measured on the phone.

---

### Phase 3: App shell: navigation, settings and Home

| | |
|---|---|
| Status | **Built in part (state 2026-12-28).** Navigation, Home, Files, Tools and Settings are in use in 1.0.0 (P3-T2, P3-T3, P3-T5). The onboarding (P3-T0, P3-T7, P3-T8) is not built. No approval of the phase is recorded |
| Size | M to L (with the onboarding requirement, E8) |
| Depends on | Phase 2 |

**Objective.** A branded, accessible, bilingual app shell with the approved navigation (Home, Tools, Files, plus a Scan action) and a Home dashboard, using no mock features.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P3-T0 | **Onboarding design (approval gate, E8).** A storyboard in `design-preview/` for the six scenes (identity intro, Smart Scanner, Image Enhancement, PDF Tools, OCR, Document Library), Skip, Next, Get Started and the Settings entry: light and dark, left to right and right to left, a reduced-motion frame set, and copy in three languages. No implementation before you approve it (D-32). It can be done at any point before P3-T7 | Not done (2026-12-28) |
| P3-T1 | Decision records for navigation and state management (D-07, D-08), evaluated against real needs | No decision record is written (2026-12-28). In use: `ChangeNotifier` and `ValueNotifier`, and the navigator of Flutter; no package |
| P3-T2 | Shell: three-tab navigation bar below 600 dp, navigation rail from 600 dp, tab state preserved, predictive back | **Built:** three places, a bar below 600 dp and a rail from 600 dp, each place keeps its state (tests). Predictive back was not checked, and the rail was not seen on a tablet |
| P3-T3 | Home: welcome line, privacy line, hero scan card with the corner frame, tool shortcuts, recents (empty state until Phase 5) | **Built:** greeting, privacy line, scan card, tool shortcuts, a card for the assistant, and the recent documents of the real library |
| P3-T4 | Settings: language (reusing Phase 1), theme (system, light, dark), about, open-source licences, privacy statement | **Built in part:** language and theme. No page about the app, no licences and no privacy statement |
| P3-T5 | Tools and Files tabs: honest empty states. A **tool registry** lists only implemented tools; nothing is shown as available before it works | **Built:** the Tools tab lists only tools that work (accepted with P8-T10 on 2026-12-13); Files has its empty state |
| P3-T6 | Accessibility and responsive pass: semantics labels, 200% text, 320 dp width, TalkBack script | **Built in part:** automated tests at 320 x 568 dp and at twice the text size. TalkBack was not tested |
| P3-T7 | **Onboarding foundation (E8).** First-run gate (completion flag in `shared_preferences`), launch routing (intro, then Home), a pager with Skip, Next and Get Started, the scene registry, the animated identity scene, three-language copy, right-to-left paging, the reduced-motion path. The launch flow becomes intro, then Home (the language chooser has been outside the launch path since the P1-T1 revision) | Not built (2026-12-28) |
| P3-T8 | **Replay from Settings (E8).** "Show intro again" in Settings. A replay never changes the completion flag and returns to Settings | Not built (2026-12-28) |

**Technical implementation details.** Navigation follows the approved structure: scanning is an action (hero on Home, floating action on Files), never a tab. Edge-to-edge rendering with correct insets. All directional layout uses start/end, never left/right. If a router package is chosen it is approved first; the built-in navigator remains an option.

**Onboarding technical design (E8).** The intro is shown once: a boolean `onboarding_completed` in `shared_preferences` (approved in P1-T1), read before `runApp` next to the language. Skip and Get Started both set it and open Home. A replay from Settings (P3-T8) runs the same flow without touching the flag. The intro's language comes from the first-launch rule of P1-T1 (device language, English fallback); there is no language screen at launch, and the chooser lives in Settings (P3-T4). Scenes are listed in a **scene registry**, like the tool registry: a feature scene exists only once its feature works. Phase 3 ships the identity scene; the Smart Scanner, Image Enhancement, PDF Tools, OCR and Document Library scenes ship with Phases 6, 7, 8, 9 and 10 (D-31). Animations are drawn in code with Flutter's animation system, using the token durations and curves (P2-T6), Petrol `#0E6B73` and the scan-frame mark. Amber `#F7BD2F` appears only at the moment a document is found. No video, Lottie or Rive asset and no new package unless you approve one (D-32). The scripted scan-frame sequence (glide, hold, lock, flash) is one reusable component in `core/design/motion/`; P6-T6 later extends it with live detection, flatten, flight, badge bump and haptics. Paging mirrors in right-to-left. With reduced motion every scene shows its final state, and the pager, Skip and Get Started still work.

**Expected folders and files.** `mobile/lib/app/{app.dart,router.dart,shell/}`, `mobile/lib/features/home/`, `mobile/lib/features/settings/`, `mobile/lib/features/documents/presentation/` (empty states only), `mobile/lib/features/onboarding/{domain,presentation,scenes}/` (the Phase 1 chooser is reused by Settings), the scan-frame sequence in `mobile/lib/core/design/motion/`, the storyboard `design-preview/onboarding.html` with its PNG exports (P3-T0), tests under `mobile/test/` and `mobile/test/onboarding/`.

**Dependencies.** Candidates (verified 2026-12-03): `go_router` 18.1.5 (published 2026-11-30). Anything added needs approval and a decision record. No state-management package is assumed. The onboarding needs none: `shared_preferences` is approved (P1-T1) and the animations are drawn in code (D-32).

**Testing requirements.** Widget tests in English, Turkish and Arabic; navigation tests; semantics tests; goldens for the shell in light, dark and right-to-left; manual TalkBack script (12 steps); start-up timing on the reference device in release mode. For the onboarding: first-run gate tests with in-memory preferences, reduced-motion tests, goldens of each scene's final frame in three languages, light and dark, a fresh-install check on the device, and frame timing in profile mode.

**Acceptance criteria**

- P3-AC1: Switching tabs preserves each tab's scroll position and state (test).
- P3-AC2: Back navigation returns from a nested screen to the tab root and then exits; predictive back animates on an API 34 or newer device.
- P3-AC3: No overflow at 320 x 568 dp and at 200% font scale, in all three languages.
- P3-AC4: The right-to-left shell matches its golden; navigation items run right to left.
- P3-AC5: Every actionable element has a localized semantic label; the TalkBack script passes.
- P3-AC6: Cold start is at most 2.0 s at the 90th percentile over 10 release-mode runs on the reference device (proposed).
- P3-AC7: A live theme switch completes within 400 ms.
- P3-AC8: All Phase 2 guard tests remain green.
- P3-AC9: The navigation rail appears at 600 dp and wider (test).
- P3-AC10: On a fresh install the intro appears once. After Skip or Get Started it never appears again, including after the app is killed and restarted three times (test with in-memory preferences; device check).
- P3-AC11: Skip and Get Started both store the completion flag and open Home (test). A replay from Settings never changes the flag and returns to Settings (test).
- P3-AC12: No language selection screen appears at launch. The first-launch language is the device language with English as fallback (the P1-T1 rule), and the chooser is reachable only from Settings (true since the P1-T1 revision; test that the launch tree contains no `LanguageScreen`).
- P3-AC13: The intro works in English, Turkish and Arabic: paging runs right to left in Arabic (test), and the final frame of each scene matches its golden, left to right and right to left, light and dark, with no overflow at 320 dp width and 200% font scale.
- P3-AC14: With animations removed, every scene shows its final state without motion, and Skip, Next and Get Started still work (reduced-motion test).
- P3-AC15: Scene animation build and raster time stays within 16.6 ms at the 95th percentile in profile mode on the reference device (proposed).
- P3-AC16: Amber appears only in "found" moments, and the P2-T10 guard tests pass for the onboarding: no hard-coded colours, durations or user-visible strings.
- P3-AC17: Every scene has a localized text description for TalkBack; Skip, Next and Get Started are at least 48 dp; no new dependency is added without approval (D-32).

**Definition of Done.** Criteria met; the shell approved on the device in light and dark, English and Arabic; D-07 and D-08 recorded; the onboarding storyboard approved before its implementation, and the first-launch flow approved on the device in English, Turkish and Arabic; D-31 and D-32 decided.

**Risks.** Locking in a router or state approach too early (mitigation: decision records with evidence). The temptation to show placeholder features (mitigation: the empty-registry rule). An onboarding that promises features which do not exist yet (mitigation: the scene registry rule, R15). Animation jank on weaker phones (mitigation: code-drawn animation, the 16.6 ms budget, the reduced-motion path, D-27; R16).

**Deliverables.** The shell, Home, Settings, empty states, the first-launch onboarding foundation with its approved storyboard, accessibility evidence, M1.

---

### Phase 4: Technical spikes and architecture decisions

| | |
|---|---|
| Status | **Done in part (state 2026-12-28).** S1 (camera, page detection) and the PDF part of S3 were measured on 2026-12-07 (record below); S2 (OCR) by 2026-12-14 (`spikes/ocr_compare/RESULTS.md`, record [0014](decisions/0014-ocr-engine-tesseract.md)); the PDF tools had spikes of their own in Phase 8 (records 0010 to 0013). S4 (search) and S5 (device matrix) were not run, and no decision record is written for the camera, page detection and storage |
| Size | M to L |
| Depends on | Phase 3 |

**Objective.** Replace assumptions with measurements for the four decisions the rest of the project depends on. The output is **decision records and data**, not product code.

**Features and tasks**

| ID | Spike | Question it answers |
|---|---|---|
| P4-T0 | Setup: `spikes/` folder with a README, an isolated Flutter project per spike, a synthetic and redacted test corpus policy (no personal data in the repository) | n/a |
| P4-S1 | **Camera and detection.** Compare: (A) the `camera` plugin (CameraX backend) with frame analysis in a Dart isolate using `opencv_dart`; (B) a custom Kotlin CameraX analyzer with OpenCV, bridged with Pigeon; (C) the ML Kit document scanner UI as a fallback. | Which path gives live four-corner detection at acceptable speed, size and control? Also settles how OpenCV is integrated and the minimum SDK. **Added for E9:** decode and rescale a 12-megapixel capture for a 1,600 px preview and for the final render with the chosen library, and measure the peak memory of a 50-page session that keeps only records and thumbnails. |
| P4-S2 | **OCR.** Compare Tesseract (the `tesseract_ocr` package or a native Tesseract binding), ML Kit text recognition (whose Arabic support must be re-verified), PaddleOCR through ONNX Runtime on the device, and PaddleOCR on a server. | Which engine meets the thresholds for Arabic, Turkish and English? Is gate G-OCR triggered? |
| P4-S3 | **PDF.** Test `pdf` and `printing` or `pdfrx` for creation and rendering; test manipulation of existing PDFs (merge, split, rotate, reorder, extract, compress) with candidates including a Kotlin PDFBox port; confirm whether `pdfrx` can manipulate pages. Reject licences that are incompatible with a closed-source store app (Syncfusion is commercial; PyMuPDF is AGPL). | Which library, under which licence, does each PDF operation? **Added for E9:** embed a JPEG page in a PDF **without re-encoding** it, and build a 50-page PDF page by page, measuring peak memory and checking that the bytes of an unchanged page are intact. |
| P4-S4 | **Storage.** Drift with `drift_flutter` and SQLite full-text search (FTS5) on Android: Arabic and Turkish tokenisation, diacritic and İ/ı folding, migrations, performance with 5,000 documents. `sqlite3_flutter_libs` is end-of-life, so the current Drift setup is used. | Does the search design work for all three scripts? |
| P4-S5 | **Device matrix.** Decide the minimum SDK (default 24) and the second test device or emulator image (API 24 to 28, low RAM) | What is the supported floor and how is it tested? |
| P4-T6 | Consolidate: one decision record per spike, update sections 13 and 14, revise the **proposed** budgets in section 12 with measured values | n/a |

**Technical implementation details.** Each spike has a written method, a dataset, metrics and pass thresholds, all agreed before running.

| Spike | Dataset | Metrics | Proposed pass threshold |
|---|---|---|---|
| S1 | 40 page photos (varied backgrounds, light, shadows, angles, curled pages) plus synthetic pages with a known perspective | Detection success (quad overlap with ground truth of at least 0.9), per-frame latency, preview frame rate, memory, size added per ABI, 16 KB alignment of native libraries | Success at least 90%; latency p95 at most 100 ms on frames of 640 px; preview at least 24 fps with the overlay |
| S2 | 60 pages: 20 Arabic (including Latin and digits, diacritics, noisy scans), 20 Turkish (all of İ ı ğ ş ç ö ü), 20 English, with typed ground truth | Character error rate per language, reading-order correctness for Arabic and mixed lines, time per page, memory, size of the models | Clean printed text: Arabic at most 5%, Turkish at most 3%, English at most 2%. Noisy scans: Arabic at most 12%. At most 6 s per A4 page. |
| S3 | 12 PDFs (1, 10, 200 pages; scanned and text; one with an unusual structure) | Correctness of page counts and content after each operation, time, peak memory, size reduction, validity in two independent viewers | Operations correct on all files; merge of 60 pages at most 5 s; compression at least 50% on scans at 150 dpi |
| S4 | 5,000 synthetic documents with Arabic, Turkish and English text | Query time, correctness of diacritic and case folding, index size, migration safety | First results at most 200 ms; at least 95% recall on a 30-query set |

**Gate G-OCR.** If no on-device engine meets the Arabic threshold, the choice is made explicitly: ship Arabic OCR as a labelled beta on-device, or move the backend (Phase 12) ahead of release. The outcome is recorded; this is a decision for you, based on the data.

**Expected folders and files.** `spikes/<name>/` (README, results, scripts, isolated project); `docs/decisions/0001` to `0006`; updated `docs/ARCHITECTURE.md`. Spike code is never imported by `mobile/`. Test documents that could contain personal data stay outside the repository and are ignored by Git.

**Dependencies.** Spike dependencies live only inside the spike projects. Candidates (verified 2026-12-03): `camera` 0.12.2 with `camera_android_camerax` 0.7.6+4; `opencv_dart` 2.3.3 (the older `opencv_core` is discontinued); `pdf` 3.13.1; `printing` 5.15.1; `pdfrx` 3.2.0; `google_mlkit_text_recognition` 1.0.3; `google_mlkit_document_scanner` 0.7.2; `tesseract_ocr` 0.6.0 (replaces the discontinued `flutter_tesseract_ocr`); `drift` 2.35.4 with `drift_flutter` 0.3.1; `pigeon` 30.0.4. Native candidates to be checked at spike time: OpenCV for Android, a Tesseract Android binding, a PDFBox port for Android, ONNX Runtime for Android. Each dependency still needs approval before it enters `mobile/`.

**Spike record 2026-12-07: P4-S1 (camera, page detection, image processing) and the PDF part of P4-S3.** Measured on the TECNO CM5 (Android 16, API 36, arm64 only, 7.5 GB of RAM, 4 KB pages) with release builds, in isolated projects under `spikes/` that `mobile/` never imports. The production app, its `pubspec.yaml` and its Android files were not touched. **No decision is made**: the choice is yours, and real photos of documents are still to be tried.

| Question | Measured result |
|---|---|
| Camera (`camera` 0.12.2, CameraX 1.6.2) on Android 16 | Works. A still at the top preset is 3048 x 4064 (12.4 MP), 2.2 to 3.5 MB; the first shot takes about 1.2 s and the next ones about 0.55 s each; eight in a row were stable (RSS 338 MB, peak 366 MB). The analysis stream is 1600 x 1200 at about 15 fps (28 fps in good light) and copying one frame takes 1.9 ms. Focus, flash off and zoom 1x to 15x work. |
| Camera limits | The plugin's manifest declares `RECORD_AUDIO` even when audio is off; removing it is an Android change that needs your approval. A photo carries its orientation in EXIF only, and PDF viewers ignore EXIF, so the processed copy must apply it. |
| PDF creation, 30 pages of 2.2 MB JPEG (67 MB) | `pdf` package: 1.4 s, peak 512 MB (memory grows with the output size). `pdf` with each JPEG read while writing: 1.3 s, peak 454 MB. A minimal own writer (about 80 lines, no dependency, JPEG passed through without re-encoding, written straight to the file): **0.17 s, memory flat** (peak 257 MB against a 241 MB base). The own writer's file structure was checked (all cross-reference offsets, stream lengths, JPEG start bytes); a check in a real viewer is still to be done with the PDF library of D-15. |
| PDFium (for viewing, D-15) | Android arm64 library 6.6 MB (about 3.5 MB inside the APK), 16 KB aligned, fetched at build time from GitHub with a checksum. Not run on the device. |
| 16 KB pages and offline | Every arm64 library in every spike APK is aligned to 16 KB or more. Everything runs offline at run time. |

**Controlled comparison of the page finders.** The same 12 pictures (3048 x 4064, drawn with known corners) and the same rules for both: 10 documents (easy; rotated about 35 degrees; shadow; low contrast; strong perspective; low light; an object and a pen across the page; the page filling the frame; two pages; a narrow receipt) and 2 pictures with no document (wood grain; objects). Detection works on a 640 px copy. A document is **correct** if the mean corner error is at most 1.5% of the diagonal and the overlap with the true page at least 0.95. A finder only "finds" a page when a fixed rule is met (edge support at least 55%, weakest side at least 30%), set before the run. The two apps' copies of the pictures were checked identical by SHA-256. Pages are saved at 200 dpi (long side 2,339 px), JPEG quality 85.

| Measure | Pure Dart (Canny, Hough, region cue) | OpenCV 4.12 through `opencv_dart` 2.3.3 (Canny, Otsu, contours) |
|---|---|---|
| Documents found correctly | **8 of 10** | 7 of 10 |
| Confident but wrong | 1 (object and pen across the page) | 1 (the same picture) |
| Missed | 1 (low contrast) | 2 (low contrast; two pages merged into one) |
| Pictures with no document rejected | 2 of 2 | 2 of 2 |
| Corner error of the correct ones | median 0.19%, worst 0.32% | median 0.14%, worst 0.49% |
| Page finding, median (worst) | 78 ms (90 ms) | **7.2 ms** (28.8 ms, the first call) |
| Straighten, three filters and four JPEGs, one page | 1.5 to 2.8 s | **0.25 to 0.44 s** |
| Peak memory of the process | 487 MB | **309 MB** |
| Size added to the release APK (arm64) | about 1 to 2 MB | about 11 MB, or 7.7 MB with tree-shaking on |

Reading of the table. On this set the accuracy is equal in practice; the difference is speed (about 11 times for finding the page and about 7 times for one saved page), memory and size. In the low-contrast picture **both finders drew the right outline** and the fixed confidence rule rejected it, so the failure is in the rule, not in the geometry. In the two-pages picture OpenCV's recipe merged both pages and the Dart finder chose the right one. In the occlusion picture both were wrong with high confidence, so the editor must always let the person drag the corners. For strong perspective the output proportions are off by about 13% in both, because the size comes from the longest sides; a proper estimate of the page's aspect ratio is needed with either choice. Against the proposed S1 thresholds: latency p95 at most 100 ms is met by both (Dart at the edge), success of at least 90% is met by neither on this deliberately hard set.

**Build and Android facts.** `opencv_dart` 2.x compiles OpenCV from source on Android by default (a download of about 100 MB from GitHub, which failed after 16 minutes here); it can instead use a prebuilt OpenCV 4.12 (55 MB archive) through an `opencv_dir` entry under `hooks` in `pubspec.yaml`, which is the way it was measured. The pure-Dart path needs nothing at build time. A one-minute stall seen once on the camera test screen happened while the phone was under severe memory pressure (the system was killing dozens of background apps, and its own UI stalled for 80 s); no exception, no ML Kit and no Play Services were involved (the spike has none). The cause inside the app was not isolated; the screen now logs every step, reports a failure instead of spinning, releases the camera before the heavy work and decodes at the output size, and has not yet been repeated on a real photo. A real bug found in the spike code: a closure sent to an isolate carries every variable of its scope (a transferable that was already consumed, or `this`), so every isolate call now passes one argument object.

**Limits of this record.** The pictures are drawn, not photographed; there are 12 of them; one phone; the OpenCV finder is a standard recipe and not tuned (OpenCV also offers line detection that was not tried); no real photos have been measured yet.

**Proposed, for your decision (not decided).** Page finder: start with the pure-Dart finder behind the `PageDetector` and `ImageProcessor` interfaces of the five-module design, because accuracy matched on this set, it adds 1 to 2 MB instead of 8 to 11 MB, and it needs no build-time download or NDK build; always keep the four draggable corners; reduce the cost of a saved page by encoding only the chosen filter and rendering the full page once in the background. Keep OpenCV as the planned replacement behind the same interfaces if the real-photo trials show fewer than 90% of pages found correctly without hand correction, or if Phase 7 needs its denoising or advanced filters. PDF: the minimal own writer for export and PDFium (D-15) only for viewing. Camera: the `camera` plugin, with the `RECORD_AUDIO` entry removed after your approval.


**Testing requirements.** Repeat every measurement at least five times on the reference device and report the median and worst case. Record the device state (temperature, battery saver off, release or profile build). Each decision record shows the data table behind the decision.

**Acceptance criteria**

- P4-AC1: Decision records exist for the camera and detection path, the OCR engine, the PDF libraries, and storage and search, each with options, measured data, a decision and consequences.
- P4-AC2: Every threshold in the table above has a measured result next to it, pass or fail.
- P4-AC3: Gate G-OCR is evaluated and its outcome recorded.
- P4-AC4: The minimum SDK and the test device matrix are decided.
- P4-AC5: No file under `mobile/` or `backend/` changed during this phase, and no spike package appears in `mobile/pubspec.yaml`.
- P4-AC6: Section 12's budgets are updated from **proposed** to calibrated values.

**Definition of Done.** All records approved by you; roadmap sections 5, 8, 13, 14 updated to match; M2 reached.

**Risks.** Scope creep inside a spike (mitigation: written pass thresholds and a time box per spike). Single-device bias (mitigation: S5). Test data: real documents carry personal data (mitigation: synthetic and redacted pages only). A decision that needs a paid or restrictive licence (mitigation: licence check is part of every spike).

**Deliverables.** Decision records, raw results, the calibrated budgets, M2.

---

### Phase 5: Local data foundation

| | |
|---|---|
| Status | **Built (2026-12-07 and 2026-12-14) and in use in 1.0.0.** No approval of the phase is recorded; P5-T2 is closed. Open: pictures of PDF and Office files (P5-T4), the check for records whose files are missing (P5-T2), and the measurement with 5,000 documents (P5-AC6) |
| Size | M |
| Depends on | Phase 4 |

**Objective.** Durable local storage and a basic Files list, so the scanner has somewhere to save and the MVP loop can close.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P5-T1 | Database schema (documents, pages, settings) and migration framework | Implemented 2026-12-07, waiting for your review: Drift database `doxora.db`, schema 1 with the `documents` table (the `pages` and `settings` tables come with the work that needs them), migration framework (downgrade refused, snapshot `drift_schemas/drift_schema_v1.json`, verified by `SchemaVerifier`). No real migration exists yet, so P5-AC5 is not proven. **State 2026-12-28:** the schema is at version 4, and the migrations are tested from the stored schemas. |
| P5-T2 | App-private file store following section 8.4, with safe writes and orphan clean-up | Partly implemented 2026-12-07: the layout of section 8.4, safe relative paths, atomic writes, `exports/` emptied at start. **Done and verified on the phone 2026-12-14 (closed; see the controlled test below):** the start-up clean-up of leftovers: `*.tmp` files and folders of `pages/` that no document owns, with safety limits; record after the P10-T4 record. Still not done: the reverse check (a record whose files are missing) |
| P5-T3 | `DocumentRepository` with create, read, rename, delete with undo, list and sort | Implemented 2026-12-07, waiting for your review: create, get, list (four orders), watch, recent, update, rename, soft delete, restore, mark opened, find by size. No purge (D-19). "Delete with undo" is the soft delete and the restore. **State 2026-12-28:** deleting for good came with the trash (P10-T4). |
| P5-T4 | Thumbnail generation off the UI thread | Proposed. The Files tab shows the stored picture of an image, resized when decoded; there is no thumbnail generation and nothing is drawn from a PDF or an Office file. **State 2026-12-28:** unchanged for PDF and Office files; the pages of a scan have small pictures (P7-T5). |
| P5-T5 | Import images and PDFs with the system picker (no broad storage permission) (D-17) | Implemented 2026-12-07, waiting for your review, and wider than written: `file_picker` 13.5.0, no permission; PDF, JPEG, PNG, WebP, Word (doc, docx, odt, rtf), spreadsheets (xls, xlsx, csv, ods), presentations (ppt, pptx, odp), text (txt, md); checks, copy, duplicate detection by content, clean-up. HEIC evaluated and not added |
| P5-T6 | Files tab: list and grid, empty state, rename and delete with undo; Home recents | Implemented 2026-12-07, waiting for your review: list and grid, search by name, category chips, six orders, selection, rename, delete with undo, empty, loading and error states, import button. **Home recents still show the three drawn samples** **State 2026-12-28:** Home shows the recent documents of the real library. |
| P5-T7 | Share through the system share sheet with correct file permissions | Implemented 2026-12-07, waiting for your review: `share_plus` 13.3.1, a copy named after the title in `exports/`, removed afterwards. Several documents can be shared in one go. Checked on the phone as far as the system chooser opening; no receiving app was tried |

**Technical implementation details.** The schema is shaped for the non-destructive pipeline: `documents` (id, title, created, updated, kind, page count, size, source, OCR status, deleted-at) and `pages` (id, document, position, original path, thumbnail path, corner points, filter, rotation, brightness, contrast, OCR text and language, width, height). The full-text index is added with OCR in Phase 9, but the schema leaves room for it. All queries go through the repository interface, so screens never touch the database. Deletion is soft: a 4-second undo, then the trash policy of Phase 10. Auto-backup of the document folder is a privacy decision (D-18), made here: the default is that scans are **not** backed up to the cloud.

**Expected folders and files.** `mobile/lib/core/storage/`; `mobile/lib/features/documents/{data,domain,presentation}/`; `mobile/test/storage/`; a decision record for D-17 and D-18.

**Dependencies.** Candidates (verified 2026-12-03): `drift` 2.35.4, `drift_flutter` 0.3.1 and its code generator as a development dependency; `path_provider` 2.1.6; `share_plus` 13.3.1; `image_picker` 1.2.4 or `file_picker` 13.4.1 (D-17). Exact choices follow the Phase 4 records and need approval.

**Testing requirements.** Repository tests against an in-memory database; migration tests from each earlier version; file-store tests in temporary directories, including interrupted writes; widget tests for the Files tab in three languages and right-to-left; a performance test with 5,000 documents.

**Acceptance criteria**

- P5-AC1: Create, read, rename, delete and restore pass for documents and pages; line coverage of the data layer is at least 80%.
- P5-AC2: Delete followed by undo within 4 s restores the document and its files.
- P5-AC3: Nothing is written outside the app-private directory except through the share sheet or the system picker.
- P5-AC4: The manifest declares no storage permission, and no broad file access is requested.
- P5-AC5: A migration test passes from every earlier schema version.
- P5-AC6: A list of 5,000 documents scrolls with at most 2% of frames over 16.6 ms, and queries return in under 50 ms.
- P5-AC7: Killing the app during a write never leaves a document that the database lists but the disk lacks (or the reverse) after the next start.

**Definition of Done.** Criteria met; share works to at least two receiving apps; D-17 and D-18 recorded.

**Risks.** Schema churn once edit parameters arrive (mitigation: migrations from day one). Database and file inconsistency (mitigation: write order and a start-up reconciliation job). Backup policy affecting privacy (mitigation: decided explicitly).

**Deliverables.** Storage layer, Files tab, Home recents, share, tests.

**Verification record, Phase 5 so far (2026-12-07).** Built in five steps at your direction, each reported to you when it was done: the local data foundation (schema, storage, repository), the import, the import of 18 formats, and the Files tab. The Phase 4 spikes were **not** run first, although this phase depends on them; the order was your decision. Nothing here is committed.

| Check | Result |
|---|---|
| `dart format`, `flutter analyze` | 0 changes, no issues |
| Tests | **1,005 of 1,005** (891 before the Files tab, so 114 new): the Files controller 36, the Files screen on a real database 34, sharing and the library holder 17, the search by name 10, formatting and the selection of the row 17; the older suites pass except for the assertions listed in the next row |
| Existing assertions changed | 5 import tests that said `.txt` and `.docx` were unsupported, and the list of picker extensions; the shell test that pressed "Scan document" in Files; the guard that no language repeats English (units and the names PDF and Word are the same everywhere); the Arabic Latin-letters guard (allows PDF, Word, Office, the units and the words of plural syntax) |
| Decision guards | The `DoxoraDocumentRow` change (long press, selected) holds the guard that no colour is written by hand in the components |
| Device, TECNO CM5 (Android 16) | The debug APK installed and launched; real SQLite 3.54.1 and `libsqlite3.so` 16 KB aligned; import of 18 formats from files (12 checks); the system picker used by you, with a JPG and a PDF; the Files tab in Arabic and light and in English and dark, list and grid, selection, delete and undo, the actions sheet, the system share chooser opened; the message after a delete disappeared by itself after about four seconds. Twelve test documents were put in the real database and storage for the check and removed afterwards; **your own imported PDF is still in the library** |
| Permissions | The merged manifest declares no storage permission. `share_plus` adds a provider that is not exported; `file_picker` adds only `<queries>` for the system pickers. `INTERNET` is the debug-only one |
| Android | No file under `mobile/android/` was edited; `GeneratedPluginRegistrant.java` is regenerated by Flutter |

Dependencies added, exact versions: `drift` 2.35.4, `drift_flutter` 0.3.1, `path_provider` 2.1.6, `file_picker` 13.5.0, `share_plus` 13.3.1, and for development `drift_dev` 2.35.3 and `build_runner` 2.17.1. Transitive: `sqlite3` 3.9.3 (with the two empty end-of-life stubs `sqlite3_flutter_libs` and `sqlcipher_flutter_libs`).

**Limits and open points.** (1) **D-18 is open:** the manifest does not turn off Android's automatic backup, so documents kept in the app's storage are in it; recommended: off, which needs your approval of a manifest change. (2) D-17 is in practice decided (`file_picker`) but its record (proposed number 0009; 0008 is kept for the motion record) is not written. (3) Opening a document is not built: pressing one says so. PDF and Office files show an icon and their format; only pictures show themselves. (4) Search is by name only, with a simple folding of Turkish, Arabic and accents; the search of the words inside documents waits for spike S4 and D-16. (5) The name order is by folded letters, not by the rules of a language. (6) Deleted documents stay in the trash with their files; there is no purge or trash screen (D-19, Phase 10). (7) The view, the order and the category are not remembered after the app is closed. (8) The start-up clean-up of orphan files is not built. (9) The new Turkish and Arabic texts have had no review by a native speaker (D-30). (10) The name "Desk" of the first tab, in Turkish ("Masa") and in Arabic, is mine and unreviewed; the approved preview said "Home". (11) Sharing was checked up to the system chooser; no receiving app was tried. (12) The picker was used by you for a JPG and a PDF; the other formats were checked from files, not through the picker, and I could not confirm that the picker's filter lists `md`, `rtf` or `odt`.

---

### Phase 6: Smart scanner: capture and detection

| | |
|---|---|
| Status | **Built in part (2026-12-07 and 2026-12-08; state 2026-12-28).** P6-T0 to P6-T5b are built, and P6-T3, P6-T4, P6-T5 and P6-T5b are approved. P6-T6, P6-T7 and P6-T9 are not built. With the final build the camera was seen to open; **a scan saved with it is not confirmed**. The acceptance criteria that need a long session or a soak test were not measured |
| Size | L |
| Depends on | Phase 5 |

**Objective.** A fast, reliable camera scanner: live page detection, auto-capture, multi-page sessions and the signature scan-frame animation, saving every captured page safely.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P6-T0 | **The page store (schema version 2).** The `pages` table of the Phase 5 schema, its repository and the scan-session store (record of every page of a session, with its original file and its parameters), as the first real migration with a test from the version 1 snapshot. Additive: the Files system and the `documents` table are unchanged *(amended 2026-12-07, scanner scope E9)* | **Implemented 2026-12-07, waiting for your review.** Schema 2 with `pages` and its index, migration from version 1 verified on the real database of the phone; `PageRepository` (add, order, edit, process, reset, replace, soft delete, restore); `PageParameters`; `ScanDocument`; the pages never touch a file; see the verification record below. **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P6-T1 | Camera permission flow: in-context rationale, denied and permanently-denied states, link to system settings | **Implemented 2026-12-07 (Phase B), waiting for your review.** The system dialog is the permission flow; a refusal and a permanent refusal each have their own screen with the way out (retry, or the system settings). **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P6-T2 | Camera screen: preview, flash, auto toggle, single and multi-page mode, the approved dark camera chrome | **Implemented 2026-12-07 (Phase B), waiting for your review.** Preview, light (off, automatic, on), shutter with a count, dark chrome, portrait lock, camera released in the background. **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P6-T3a | **The pure-Dart image engine (`core/image`), scanner Phase A.** `PageDetector` and `ImageProcessor` with their pure-Dart implementations: page finding (Canny, a Hough transform on edges, a region cue, two independent confidence measures), the perspective transform with an estimate of the real proportions of the page, the filters (original, color, grayscale, black and white, magic color, brightness, contrast), the quarter turns, the decoder with the EXIF orientation applied once, a JPEG writer, and one function to run work off the UI thread. No camera, no editor, no PDF *(added 2026-12-07)* | **Implemented 2026-12-07, waiting for your review.** See the verification record below. **State 2026-12-28:** in use in 1.0.0; no separate approval is recorded. |
| P6-T3 | Detection pipeline per the Phase 4 decision, with corner smoothing and a dead zone | **Implemented 2026-12-08 (Phase C) and approved by you the same day.** The tracker and its replay on the real recording are in the record below; the on-phone numbers after the change need one more recording |
| P6-T4 | Stability detection and auto-capture (700 ms) with the shutter ring | **Implemented 2026-12-08 and approved by you the same day after the test on the phone.** The readiness signal (Phase C) now drives the automatic shutter: a page held still starts a 700 ms ring on the shutter and the picture is taken when it is full; an Auto-capture toggle on the top bar; the manual shutter is unchanged. The haptic tick at the lock and the lock animation belong to P6-T6 |
| P6-T5 | Capture, write the original page immediately, page stack with count badge, Done; append mode: the session adds pages to an existing scan *(amended 2026-12-07, scanner scope E9)* | **Implemented 2026-12-08 and approved by you the same day after the test on the phone** (pages are saved; the gap you found, no way to open a saved scan, is P6-T5b). The page store of P6-T0 is used for the first time: every capture is written as an original and recorded as the next page of a scanned document before the shutter returns; stack with count; Done; append mode in the session (no screen offers it yet, see the record) |
| P6-T5b | **Read-only scan viewer** *(new, added 2026-12-08 on your request after the phone test of P6-T5; the read-only part of P7-T8 brought forward)*. Open a saved scan from Files; a grid of its captured pages in order; one page full screen with swipe and zoom; "Page 3 of 7"; a View action on the message after a scan; Share hidden for a scan with no PDF; originals only read, never changed. Not PDF viewing, not editing | **Implemented 2026-12-08 and approved by you the same day after the test on the phone.** See the verification record below |
| P6-T6 | The signature animation (glide, hold, lock, flash, flatten, flight, badge bump), haptics, reduced-motion path. Extends the scripted scan-frame sequence built in P3-T7 | Not built (2026-12-28) |
| P6-T7 | Import from the gallery into the session | Not built (2026-12-28) |
| P6-T8 | Lifecycle, orientation, low-light and torch hints, memory limits, crash-safe session recovery | Not built as a task (2026-12-28). The camera is released in the background and the screen is locked upright (P6-T2) |
| P6-T9 | **Onboarding scene: Smart Scanner (E8).** The scan-frame finds a page, holds and locks, using the P6-T6 component in scripted mode; copy in three languages. The scene is registered only when this task is done | Not built; deferred to after 1.0 with the other scenes (2026-12-13) |

**Technical implementation details.** The architecture follows decision record S1. Whatever the path, detection runs off the UI thread on a downscaled frame and the painter eases toward the latest result with a fixed smoothing factor; it never waits for detection. The frame is drawn by one custom painter on its own repaint layer and repaints only when a corner moves by more than 2 dp. Timings come from the motion tokens (hold 700 ms, lock 520 ms). Every captured page is written to storage at once, so a crash loses at most the page being captured. Haptics: a light tick at the lock, a confirm at capture. If native code is needed, the bridge is typed with Pigeon and native libraries must be 16 KB page-aligned.

**Expected folders and files.** `mobile/lib/features/scanner/{data,domain,presentation}/`; `mobile/lib/core/native/`; Kotlin sources and Pigeon definitions under `mobile/android/` and `mobile/pigeons/` only if decision S1 requires native code; `AndroidManifest.xml` gains the camera permission and the camera feature declaration (marked not required, so devices without a camera are not excluded from the listing).

**Dependencies.** Per decision S1 (for example `camera` and `opencv_dart`, or native CameraX and OpenCV). `permission_handler` 13.0.2 or the plugin's own permission handling. All need approval. This phase adds the first runtime permission to the app: `CAMERA`.

**Testing requirements.** Unit tests for the smoothing, stability and state machine with a fake clock; widget tests for the screen states; golden tests of the animation frames from the motion engine's frame times; permission-flow tests with a fake `PermissionService`; reference-device tests: 30-minute soak, 20-page session, memory trace, profile-mode frame timing.

**Acceptance criteria**

- P6-AC1: Preview runs at least 24 fps while detecting (target 30) on the reference device in profile mode.
- P6-AC2: Detection latency at the 95th percentile is at most 100 ms (calibrated in Phase 4).
- P6-AC3: Detection success is at least 90% on the Phase 4 test set.
- P6-AC4: From the shutter to the thumbnail appearing in the stack takes at most 1.0 s.
- P6-AC5: Auto-capture fires within 900 ms of the page becoming stable.
- P6-AC6: A 20-page session peaks under the calibrated memory budget (proposed 400 MB) with no out-of-memory event.
- P6-AC7: A 30-minute soak produces no crash and no ANR.
- P6-AC8: The signature animation's build and raster time stays within 16.6 ms at the 95th percentile in profile mode.
- P6-AC9: Camera permission denied, denied permanently and granted are each tested; the only new manifest permission is `CAMERA`.
- P6-AC10: With animations removed, the frame turns solid, "Captured" is announced and the thumbnail appears in the stack with no flight (reduced-motion test).
- P6-AC11: The controls mirror correctly in right-to-left; the camera image never mirrors.
- P6-AC12: The Smart Scanner onboarding scene exists in English, Turkish and Arabic and meets P3-AC13, P3-AC14 and P3-AC15. **Status 2026-12-13: deferred with P8-T14 (after release 1.0).**
- P6-AC13: A 50-page session on the reference device peaks under the calibrated memory budget (proposed 400 MB), every page is on disk the moment it is captured, and after the app is killed in the middle of the session every page captured so far is back (test and device run, scanner scope E9).

**Definition of Done.** Criteria met on the reference device; a captured session survives an app kill; you approved the feel of the signature animation on the device.

**Risks.** Device and camera fragmentation; autofocus and exposure differences; thermal throttling on a mid-range phone; native library size and 16 KB alignment; the single reference device.

**Deliverables.** The scanner, the signature animation, session recovery, device measurements.

**Verification record, P6-T0 (2026-12-07).** Implemented after your approval of D-35 and D-36 and of the scanner plan. Only this task of Phase 6 was built: the camera, the detection, the editor, the filters and the PDF are not started, and P6-T1 onward wait for the Phase 4 spikes S1 and S3. Nothing is committed.

| Check | Result |
|---|---|
| `dart format`, `flutter analyze` | 0 changes, no issues |
| Tests | **1,063 of 1,063** (1,005 before, so 58 new). Page records and parameters 19; the page repository 37; the migration 2 more and the version assertions of the database tests updated |
| Migration | Verified three ways: a new database matches the snapshot of version 2; a version 1 database becomes version 2 and matches it (`SchemaVerifier`); a version 1 database holding documents, one of them in the trash, keeps every row, and the `pages` table is empty. The downgrade guard now says 2 |
| Existing assertions changed | The database tests that said "version 1", "the documents table" and "two indexes" now say version 2, both tables and three indexes (the schema grew), and the migration test of version 1 now migrates to 2 |
| Device, TECNO CM5 | The database of the phone (version 1, two documents of yours) was **backed up first** and then opened by the new build: it became version 2 with the three indexes, `PRAGMA foreign_key_check` clean, and the two documents are identical row for row to the backup. A check app made a scanned document of its own with five pages and capture files, edited, processed, reset, reordered, replaced, deleted and restored them: 12 checks passed, every original was byte for byte what was written, and your documents were untouched; it removed only what it made |
| D-35 as built | The original path of a page is set once; the repository has no method that changes or deletes it, and refuses a processed path that is not directly in `pages/<documentId>/processed/`, so an original can never be given out as the processed picture. Reset clears the processed path and the parameters and leaves the original. A deleted page keeps its record and files; the repository never reads or writes a file |
| D-36 as built | `PageFilter` is `original`, `color`, `grayscale`, `blackWhite`, `magicColor`; the default is `original`; a record that cannot be read, or names an unknown filter, reads as the defaults, never an error. The preview before applying belongs to P7-T3 |
| Android and dependencies | No file under `mobile/android/` was edited and no dependency was added |

**Limits.** (1) A scanned document is recorded with the PDF path of the future PDF, 0 bytes and no PDF file, so until P8-T1 the Files list would show it as an empty PDF; no scanned document exists yet, and the Files screen was not changed. (2) Nothing cleans up the processed files of a reset page or the files of deleted pages (the clean-up and the purge policy come with D-19 and the orphan clean-up of P5-T2). (3) The corners, the turn and the adjustments are only recorded; nothing applies them until Phase 7. (4) Positions are kept without gaps by the repository, not by a database constraint.

**Verification record, P6-T3a, the image engine (2026-12-07).** Built after your approval of the pure-Dart direction and of Phase A only. Not built: the camera, any permission, `AndroidManifest.xml`, the editor, the filters screen, the PDF, OpenCV. Nothing is committed.

| Check | Result |
|---|---|
| `dart format`, `flutter analyze` | 0 changes, no issues |
| Tests | **1,228 of 1,228** (1,063 before, so 165 new): geometry and corner order 18; frames, quarter turns and the eight EXIF orientations 20; JPEG header and EXIF 10; perspective and proportions 14 (the estimate is within 2% over 30 angled views of pages of six shapes); straightening 10; filters 16; JPEG writer 8; page detection 25 (11 kinds of picture, blank, black and gradient frames, the isolate path, invalid sizes); the processor 25 (every filter, turns, previews, refusals, an unwritable output); the real decoder 14 (orientations 1, 3, 6 and 8 on the engine's own codecs, files that are not pictures, the whole path from a JPEG file to a page file with the original byte for byte unchanged); the isolate runner 5 |
| Files | `mobile/lib/core/image/`: 20 files, 2,787 lines. Tests in `mobile/test/core/image/` and `mobile/test/support/`. The benchmark is `mobile/tool/image_bench.dart` |
| Dependencies and Android | One dependency added to `mobile/pubspec.yaml`: `image` 4.13.1 (pure Dart, used only to write JPEG). No Android file was edited, no permission added, no OpenCV |
| APK size | The real app's release APK (arm64) is **20.3 MiB, unchanged**, because nothing in the app uses the engine yet. With the engine linked in, the compiled code is about **145 KB** (89 KB ours, 55 KB the `image` package after tree-shaking); the benchmark app is 17.7 MiB in all |

**Measured on the TECNO CM5** (release build, the engine called as the app will call it, the same 12 pictures and `truth.json` as the comparison of the spikes, checked identical by SHA-256; each picture is 3048 x 4064):

| Measure | Result |
|---|---|
| Page finding, 10 documents and 2 pictures with no page | At 640 px: **10 of 10 correct**, the 2 without a page rejected, corner error median 0.20% (worst 0.27%) of the diagonal. The same at 480, 360 and 270 px (worst 0.42%). The spike finder had 8 of 10 |
| Time to find the page | 640 px: median 89 ms (max 140); 480 px: 49 ms; 360 px: 24 ms; **270 px: 16 ms (max 32)**. The live preview can use 270 x 360 on every second or third frame |
| One saved page (200 dpi, about 1650 x 2339, one filter) | Median **0.92 s** (original), 0.96 s (color), 0.93 s (grayscale), 1.0 s (black and white), 1.17 s (magic color): decode 0.24 to 0.39 s, straighten 0.15 to 0.22 s, filter 0.03 to 0.28 s, encode 0.37 to 0.50 s. Against 2.6 s for the same page in the spike, which made four filters |
| One page at 300 dpi (2243 x 3180) | 1.6 s: inside the proposed 2.5 s budget for a 12 MP page |
| Interactive preview (883 x 1252, raw pixels, no JPEG) | Median 67 ms (grayscale), 83 (original), 90 (color), 96 (black and white), 167 (magic color); the proxy of the photo opens in 144 to 181 ms, once. Inside the proposed 150 ms except magic color |
| Memory, fresh process each time | One page: peak **339 MB** (a page filling the frame) and **468 MB** (a rotated page, which needs nearly the whole 12 MP photo decoded). 20 pages in a row: 19.9 s, memory flat (201 to 323 MB), **peak 394 MB**. 50 pages: 49.6 s (1.0 s a page), memory flat (203 to 326 MB), **peak 397 MB**. The idle app and engine are about 135 to 200 MB of that |
| Output sizes | 1650 x 2339 for a sheet photographed head on; the proportions come from the estimate, never from the photo; never larger than the photo holds |
| EXIF orientation | Applied once, by the engine itself, on this device: values 1, 3, 6 and 8 give the right picture and size |

Against the proposed budgets: the 50-page session stays at the 400 MB scanning budget (397 MB, and flat), but a single page of a turned sheet reaches 468 MB, so the budget of 400 MB is **not** kept for that case; with the camera and the screens of Phase B added the margin will be smaller. The final render (0.9 to 1.6 s) and the preview (under 100 ms for four of five filters) keep their budgets.

**What the work found and fixed** (each has a test): the first version of the finder missed busy pages, because the printed text supplied all of the strongest edges and the threshold rose above the border of the page (the finder now removes thin dark marks before looking for edges); a smooth gradient was accepted as a page on one visible side (now a page needs three visible sides for the contrast measure); corner order broke for a page turned exactly 45 degrees (now by angle around the centre); the last row and column of a straightened page came out white; the `image` package reads a one-channel picture as red only, so grayscale and black and white JPEGs came out red (now written through a gray palette); the sizes of 4 or fewer pixels and collinear corners are refused with a clear error; and the first benchmark of the memory held the decoded photo in two isolates longer than needed (both now release it as early as possible).

**Limits.** (1) The 12 pictures are drawn, not photographed, and the finder was improved after its failures on them, so they are no longer an independent test: the accuracy on real photographs is **not yet known**; the decision of the finder is final only after real photos. (2) A grayscale or black and white JPEG written by the `image` package has three components with empty colour, so it is not a third the size of a colour page, and encoding (0.4 to 0.5 s) is now the largest cost of a page; a smaller and faster route exists (a one-component writer, or a one-bit page in the PDF) and is left for Phase 8 and 7. (3) Decoding cannot move off the main isolate (the codecs are not reachable from another one, measured), so the 12 MP photo is decoded on native threads and then copied once to a worker. (4) Magic color is the slowest filter (0.28 s) and its window is a fixed size in pixels: a large black area on a page can come out too light. (5) The confidence thresholds are fixed by design, but they have been checked only on drawn pictures. (6) The estimate of a page's proportions assumes square pixels and the centre of the photo as the optical centre; with a page almost head on it falls back to the side lengths.



**Verification record, scanner Phase B and Phase C (2026-12-08).** Phase B was approved on 2026-12-07 and the jitter and Phase C requests followed on 2026-12-08. Nothing is committed. Not built: the editor, the filters screen, the PDF, the auto-capture, OpenCV. No dependency was added by Phase C. The Android manifest changed only in Phase B (the camera permission, three merged permissions removed, the camera feature not required).

*Phase B, what was measured.* The release build (arm64) is 22,371,211 bytes (21.3 MB; the image engine linked in adds about 145 KB). The camera works inside Doxora from Home, Scan, without a separate application. **Not measured and therefore not claimed:** memory in use with the camera open, frame jank of the preview, the latency of the shutter, and the two refusal screens on the phone with `pm revoke`. They are still to do.

*The jitter, from your real recording.* Recorded on the TECNO CM5 on 2026-12-08: 275 analyses over 25.9 s, the page finder at 300 x 400 pixels. Findings, in the order of how much they cost the eye:

| What the data showed | Number |
|---|---|
| The finder was confident on only | 165 of 275 answers (60%), with 36 switches between confident and not, and runs of 14 to 17 answers in a row not confident |
| Answers that jumped by more than 25 px between two consecutive answers | 9 in what was shown to you, the largest 317 px: the finder outlined another thing (a pen and a box, a sheet next to the page, a half of the desk) with enough confidence |
| Answers where the shape was not a page | the whole frame as corners, a triangle-like quad across the table, outlines of two sheets together |
| The slow noise on a page that does not move | small: 0.6 px median between answers on the 300 x 400 picture, about 2 px on the screen; this was **not** the visible problem |
| Time of one search on the phone | median 59.8 ms and at worst 234.7 ms (16 to 25 ms on the bench: the camera and the preview take the processor) |
| What the old frame did with them | followed every confident answer with a fixed easing; appeared or vanished 11 times; a lag of 4 px or more while the phone moved |

So the visible jitter was mostly **jumping between different outlines and flicker of confidence**, not the sub-pixel noise of the corners. A smoother alone could not fix it; the answers had to be judged first.

*Phase C, what was built.* In `features/scanner/domain`: `PageTracker` (new), `OneEuroFilter` (new); `CornerSmoother` is no longer used by the screen (left in place with its tests). The controller feeds each answer of the finder, with its time, to the tracker. In the order an answer meets it: (1) an answer counts only if the finder is confident **and** the shape is a sheet (convex, 10% to 99% of the frame, corners between 45 and 135 degrees, no sliver); (2) a page appears only after 3 confident answers within 0.8 s agree to within 6% of the frame (the region cue, which also outlines a whole desk, needs 0.9 confidence to start, the straight-edge cue 0.65); (3) once held, an answer farther than 10% of the frame is not followed unless 3 answers agree on that other place; (4) accepted corners go through a 1 euro filter per coordinate (heavy when still, light when moving, so no lag behind a moving page), with a dead zone of 0.4% of the frame; (5) when the answers stop, the last steady frame is held for 0.9 s and then removed; (6) `steady` turns true after the page stays within 1.5% of the frame for 0.5 s. The loop now waits 20 ms between analyses instead of 80 ms, so the finder runs as often as the phone allows. All of it runs in the same call as before: no new thread, no queue, the camera is never waiting for it.

*Before and after, the same 275 real answers replayed on the PC (`tool/stability_lab.dart`).*

| | Before (the old frame logic, the same as shown on the phone) | After (the tracker) |
|---|---|---|
| Answers with a frame on screen | 222 of 275 | 176 of 275 (it waits for agreement and is not drawn for wrong shapes) |
| Frame appeared or vanished | 11 times | 7 times |
| Jumps over 25 px between two frames | 9 (largest 317 px) | **0** (largest 20 px) |
| Still window 12 to 18 s: step between frames, median / p90 | 0.62 / 1.44 px | 0.00 / 1.73 px |
| Still window: jitter around its local average | 0.78 px | 0.96 px (about 0.2 px worse: the old fixed dead zone and easing froze it harder; with the 1 euro filter and the dead zone a little stair-stepping shows) |
| Moving window 6 to 10 s: distance of the frame from the finder's own answer, median / p90 | 4.65 / 9.34 px | **3.15 / 4.57 px** |
| Moving window 22 to 26 s: same, median | 2.52 px | 2.25 px (the p90 rises on purpose: the tracker refuses answers that jumped away, which the old logic followed) |

These are measures on the 300 x 400 picture; the screen is about 3.6 times larger. The "still" window of a hand-held phone is not perfectly still, so its numbers are an upper bound on the jitter.

*Latency added.* The tracker adds no time of its own (it is arithmetic on eight numbers inside the existing call). Three things do change what you see: a page appears after 3 agreeing answers, about 0.2 to 0.3 s after it comes into view instead of at the first confident answer; the hold after the answers stop is 0.9 s instead of 0.6 s; and the finder now runs without the 80 ms rest. The effect of that last change on the phone (analysis rate, effect on the preview) is **not yet measured**; it needs the new recording.

*Phase C on the TECNO CM5 (2026-12-08, measuring build, 500 analyses over 33 s, the recording stops at its cap of 500).* I cannot hold the phone: the camera saw whatever was in front of it, it was still after the first seconds, and the protocol (15 s still, then slow movement) was **not** controlled; the numbers are one honest run, not a proof. Against your recording of the old build:

| | Old build (your recording, 275 analyses) | New build (this run, 500 analyses) |
|---|---|---|
| Analyses per second | 10.9 (period median 91 ms, p90 127, max 264) | 15.6 (period median 65 ms, p90 84, max 131) |
| Time of one search | median 59.8 ms, p90 91.0, max 234.7 | median 50.7 ms, p90 71.2, max 117.1 |
| Confident answers | 60% | 64% |
| Frame on screen | 222 of 275 | 393 of 500 |
| Frame appeared or vanished | 11 times | **1 time** |
| Jumps over 25 px on screen | 9 (largest 317 px) | **0** (largest 20 px) |
| The same answers through the old frame logic | | 7 appear or vanish, 6 jumps over 25 px (largest 198 px) |

*Per window of the new run, jitter (rms from the local average) of what was shown against the old logic on the same answers:* 12 to 18 s 0.60 against 8.92 px (the old logic jumped there); 18 to 24 s 1.17 against 1.00; 24 to 30 s 1.77 against 0.83. So the tracker removes the jumps, but on a page that is only slowly drifting it is **not quieter than the old easing**; its dead zone (0.4% of the frame) makes small steps of about 1.2 px on the picture. The overlay's 110 ms glide hides much of that on the screen, but it has not been judged by eye. In the fast part (6 to 8 s) the shown frame was 4.24 px from the finder's answer against 3.96 px for the old logic: no gain in lag there.

*Appearance delay.* 194 ms from the first answer of a steady run to the frame (3 agreeing answers at 65 ms). When the phone was moving at the start (6.1 to 7.3 s) the frame took **1.2 s** to appear, because 5 confident answers in a row did not agree to within 6% of the frame while it moved. This is a real limit of the admission rule: a page is not drawn until the phone is steady for three answers.

*Responsiveness.* No gap between two analyses longer than 131 ms in 500 analyses, so the loop never stalled, and the shorter pause raised the rate by 43% as planned. The preview itself could not be measured: `gfxinfo` counts no frames for a Flutter view (0 of 0), so its smoothness is not measured, only the absence of stalls in the analysis loop. CPU of the application while scanning: 274% of 800% in one sample (the camera service another 107%); it was not measured on the old build, and the faster loop certainly costs some of it. Memory with the camera open: 368 to 378 MB PSS (481 to 491 MB RSS) after 33 s, and 330 MB PSS (435 MB RSS) in a second 25 s run; not measured on the old build, and under the proposed 400 MB budget. Also fixed: the measuring log printed `Closure: () => String` instead of its summary (`scanner_stats.dart`); it will print correctly in the next measuring build.

*Left out on purpose.* A refinement of the corners by fitting the four lines to the edge pixels (planned) was not built: the real data showed the corner noise is small (0.6 px), so it would have cost time per frame for no visible gain.

*Checks.* `dart format`, `flutter analyze` and the whole suite: 1,356 of 1,356 pass (26 new tests for the tracker and the filter; the scanner controller and screen tests changed to feed three answers). Release build installed on the TECNO CM5 (replacing the Phase B recording build; it is a measuring build with `DOXORA_SCANNER_STATS` and `DOXORA_SCANNER_RECORD`, so it records frames on the phone and must be replaced by a normal build before any release). Not launched, because you were using other applications.

**Verification record, P6-T4 second half, auto-capture (2026-12-08).** Built after your approval of Phase C and your choice of this task. Only the trigger was built. Not built: the page stack, the editor, the lock animation, the haptic at the lock, the saving of captured pages (the pictures of a visit are still discarded when the scanner closes, as before), the setting that remembers the choice of the toggle. Nothing is committed. No dependency, no Android change.

*How it works.* The tracker's `steady` signal (the page has stayed within 1.5% of the frame for 0.5 s, Phase C) arms the countdown. While armed, a ring fills clockwise around the shutter in 700 ms (`ScannerController.autoCaptureHold`); when it is full the screen takes the picture through the same function as the manual shutter (same haptic, same failure message). The hint reads "Hold still" while the ring runs. The countdown stops at once when the page moves, is lost, the toggle is turned off, the camera is not ready, or a picture is being taken. After any picture, the same page is not taken again until it has moved or left the view (otherwise a page left on the table would be taken every 700 ms). The Auto-capture toggle is a button on the top bar, on by default for each visit to the scanner; its state is filled when on and its label says on or off (English, Turkish, Arabic). The manual shutter works at any time, as before.

*Timing against P6-AC5 (auto-capture within 900 ms of the page becoming stable).* From "steady" to the picture: 700 ms plus the camera's own shutter time. From the page stopping to the picture: about 0.5 s (steady) plus 0.7 s (ring) plus the analysis period, about 1.3 s. Whether this counts as meeting P6-AC5 depends on reading "stable" as the tracker's steady signal (met) or as the moment the page stops moving (about 1.3 s): **your call, and it needs your test on the phone**.

*Files.* New strings `scannerAutoCaptureOn`, `scannerAutoCaptureOff`, `scannerHintHold` in the three languages; `scanner_controller.dart` (`armed`, `autoCapture`, the release rule); `scanner_controls.dart` (the ring on `ShutterButton`, drawn by one painter on its own repaint layer); `scanner_screen.dart` (the countdown, the toggle, the hint); `ScannerScreen.createTracker` (so tests can have a page count as still at once). New `test/scanner/auto_capture_test.dart`, 14 tests: the controller (on by default, arms only for a still page, never arms when off, stops when the page goes, a manual picture disarms and the same page is not retaken, arms again after the page leaves and comes back, off when the camera is not ready) and the screen (taken after 700 ms, not taken again, the toggle leaves only the manual shutter, cancelled when the page leaves, a page that keeps moving is never taken, the toggle labelled in all three languages).

*Checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, dart format, analyze and all tests pass (1,370 of 1,370; 14 new). A fresh normal release APK (arm64, 21.3 MB, no measuring flags) was built and installed on the TECNO CM5 on 2026-12-08; the new strings are in the build. Not launched because you were using another application. **Not measured:** the real time from the page stopping to the picture on the phone, the look of the ring, and false captures on the phone: these are what the phone test is for.

**Verification record, P6-T5, capture and page stack (2026-12-08).** Built after your approval of P6-T4 and your instruction to do this task only. Not built: the import from the gallery (P6-T7), the editor, the crop, the filters, the PDF, the lock animation and haptics of P6-T6, reordering or deleting a page in the stack, thumbnails written to disk. Nothing is committed. No dependency, no Android change, no change to the database (schema 2 as built in P6-T0).

*What it does.* The first picture of a visit makes a scanned document (the `documents` row of D-35, source `scan`, titled "Scan", the date and the time, in the language of the phone) and each picture is added to it at once: the camera's file is copied into `pages/<documentId>/original/<pageId>.jpg` by an atomic write (a temporary file, flushed, then renamed; the file is streamed and never held in memory), then its `pages` record is added at the end, with the size of the file and the size of the picture read from its JPEG header. Only then is the camera's cache file removed and the page shown in the stack. Pages are saved one after the other, so their order is the order of the shutter even when two pictures are taken in quick succession. Manual and automatic capture go through the same function and are both saved. If the file cannot be written, or the record cannot be added, the file (and a document made a moment before for that page) is taken back, the message "The page could not be saved. Check the free space on your phone, then try again." is shown, the page is not counted, and the next picture works. A visit that takes no picture leaves nothing behind. **Closing the scanner, Back and Done all keep every page already saved**; the screen behind then says "N pages saved". Done is a button on the end side of the shutter bar, shown once there is a page; the stack (the last page on top, two sheets behind when there are more, a badge with the count) is on the start side. The thumbnail on top is read from the saved original at its display size, so a full capture is never decoded for it.

*Append mode.* `StorageScanSession(appendTo: <documentId>)`, passed to `openScanner(appendTo: ...)`, adds pages after those already in that scanned document, counts them (the stack shows the total), and refuses a document that does not exist, is in the trash, or is not a scan, writing nothing. **No screen opens the scanner in this mode yet:** there is no screen of a scanned document until Phase 7 (P7-T5, "add more pages"), and the Files list was not changed. It is tested, not testable by hand on the phone.

*Files.* New `scan_session.dart` (the interface and `ScanOutcome`), `storage_scan_session.dart`, `scan_page_stack.dart`; `ScannerController` now saves through a session (`capture()` returns the saved page, `saveFailed`, `pages`) and no longer discards pictures on leaving; `scanner_screen.dart` (the stack, Done, Back handled like Close, `openScanner` returns when it has closed and says what was saved); `AppShell` passes its library to the scanner; `ScannerStats` records how long saving took; five strings in the three languages (`scannerDone`, `scannerSaved`, `scannerSaveFailed`, `scannerDocumentTitle`; the old count string now labels the stack for the screen reader). One guard changed: the Arabic Latin-letters test now also lets the placeholder names `date` and `time` through, as it already did `count`.

*Tests.* 1,397 of 1,397 pass (1,370 before, 27 new, and the scanner tests changed to use a session). `test/scanner/storage_scan_session_test.dart` (the real storage, a database in memory and a real folder): nothing exists before the first page; the first page makes the document and the original is on the disk byte for byte as captured, with its size and position, and the cache file is gone; five pages keep their order and the document's page count; saves started together keep their order; after "a kill" (a new look at the storage) every page and file is back; append mode adds after the existing pages, counts them and leaves earlier originals untouched, and refuses a missing document or one that is not a scan with nothing written; a missing capture file leaves no document, no file and no page, the next page still works, and a failure in the middle of a scan leaves the other pages in order; a file that is not a JPEG is still saved with its size unknown. `test/scanner/scan_page_stack_test.dart`: the controller (saved before the shutter returns, in order; a save that fails is not counted and says so; a camera that fails is not a save that fails; append counts the old pages) and the screen (no stack or Done before a page; the stack and count grow; Done leaves and says "2 pages saved"; Close and Back keep the pages and say so; closing with no page says nothing; a save that fails is said and not counted; append starts from the old count; Done and the saved message in English, Turkish and Arabic).

*Checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, dart format, analyze and all tests pass. A fresh normal release APK (arm64, 22,436,747 bytes, 21.4 MB, 65 KB more than before) was installed on the TECNO CM5 and launched on 2026-12-08. **Not measured, and so not claimed:** the time from the shutter to the thumbnail on the phone (P6-AC4, at most 1.0 s), a 20-page or 50-page session and its memory (P6-AC6, P6-AC13), a kill of the app on the phone in the middle of a session; the on-phone stats line now prints the save time in a measuring build.

*Limit that affects you.* The scanned document is in the Files list at once, **as a PDF of 0 bytes with no file** (limit 1 of P6-T0): the file is built only in P8-T1. Its title is "Scan" with the date and time, and its page count is correct. Opening or sharing it will not work until then. If you do not want scans to appear in Files before the PDF exists, that is a decision for you (hide documents whose file is missing, or wait for P8-T1).

*Not saved yet.* The corners the finder saw at the moment of the picture are not stored with the page (the preview and the photograph differ in framing, so storing them as they are would be wrong); the editor in Phase 7 finds the page again from the saved original.

**Verification record, P6-T5b, the read-only scan viewer (2026-12-08).** Added after your phone test of P6-T5 (pages saved, but a saved scan could not be opened) and approved by you with the scope proposed, plus the hiding of actions that cannot work for a scan with no PDF. The roadmap placed browsing a scan only in P7-T8 (after the editor), so this is a new task that brings its read-only part forward; P7-T8 reuses its grid and pager. Not built: PDF viewing or generation, editing, reorder, rotate, delete or share from the viewer, an "add pages" button (P7-T5). Nothing is committed. No dependency, no Android change, no database change.

*What it does.* In Files, pressing a scanned document opens its pages (any other document still says that opening is not available). The pages screen has the scan's title, a grid of its pages in order with a number on each (two columns on a phone, more on a wider screen), read from the saved originals at the size shown. Pressing a page opens it full screen on the dark of the camera: swipe to the next or previous page, pinch or double-tap to zoom (a zoomed page is moved, not swiped away; a second double-tap brings it back), and the title reads "Page 3 of 7". Closing the page returns to the grid; Back returns to Files. In Arabic the pages go the other way and the pictures are not mirrored. A page whose saved picture is gone shows "The picture of this page is missing." and the others still show; a scan with no pages says so; a failure to read the storage says so. After a scan, the message "N pages saved" has a **View** action that opens the same screen.

*Files for a scan with no PDF.* The row and the grid card say "3 pages" instead of "PDF, 0 B". **Share is hidden** in the document's menu and in the selection bar (also when a scan is part of a mixed selection, because the others would be sent without it). **Rename and delete are kept**: both work correctly for a scan, as they only change the record and can be undone. The test is `Document.isScanWithoutPdf` (source scan, 0 bytes), which P8-T1 turns false when it writes the PDF. Scans stay visible in Files.

*Originals.* The viewer uses only reads: no repository method that writes, no file write. A test opens every page of a three-page scan, swipes through them and closes everything, then checks that the set of files is the same and that every original is byte for byte what the scanner wrote, and that the page records are unchanged.

*Files changed.* New `scan_pages_screen.dart` (`openScanPages`, `openScanPagesById`, the grid) and `scan_page_viewer.dart`; `files_screen.dart` (the way in, Share hidden, the page count); `document.dart` (`isScanWithoutPdf`); `scanner_screen.dart` (the View action); six strings in the three languages (`scannerView`, `scanViewPageOf`, `scanViewPageNumber`, `scanViewPictureMissing`, `scanViewEmpty`, `scanViewOpenFailed`). Test support: the Arabic guard also lets the placeholder name `number` through, and the document test kit retries the removal of its temporary folder (on Windows a picture read a moment ago can still hold its file).

*Tests.* 1,412 of 1,412 pass (1,397 before, 15 new in `test/scanner/scan_viewer_test.dart`, on the real storage and real files): a scan shows its page count; pressing it opens the pages with every page in the grid; another document is unchanged; a scan offers rename and delete and not share while a PDF offers all three; selecting a scan, alone or with a PDF, hides Share; a page opens full screen and swiping goes both ways, then closing and Back return in turn; double-tap zooms, a zoomed page is not swiped away and a second double-tap resets it; a missing picture is said and the others show; a scan with no pages says so; browsing leaves every original and file as it was; English, Turkish and Arabic (the swipe direction follows the language); a 320 dp screen at double text; and View after a real scan (a camera that writes a real JPEG, Done, then View) opens the pages.

*Checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, dart format, analyze and all tests pass. A fresh release APK (arm64, 22,567,819 bytes, 21.5 MB, 131 KB more than before) was installed on the TECNO CM5 on 2026-12-08. **Not launched**, because you were using Instagram. **Not measured:** how fast a large scan opens on the phone, the memory of a 50-page grid and of a zoomed page, and the look of the screens on the phone; the pictures are decoded at a reduced size (360 px wide in the grid, up to twice the screen width in full screen, at most 2,400 px), which is the safeguard, not a measurement.

*Limits.* (1) The detail screen of a scan has no actions yet: no rename, delete, share or add pages from inside it (rename and delete are in Files). (2) Zoom is applied to a picture decoded at twice the screen width, so a very deep zoom on a large page is soft; a sharper tile-based zoom is a later improvement if you need it. (3) The thumbnail of a scan in Files is still the generic PDF sheet; a real thumbnail (P5-T4) is not part of this task.

**Verification record, P7-T1 and P7-T2, the crop editor (2026-12-08).** Phase 7 started after your approval of P6-T5b. I checked the roadmap and the code first: **P7-T1 (perspective at full resolution, output size estimated, tested over 30 synthetic views) was already built and tested in Phase A**, so it is recorded as met and nothing was rebuilt. The first task left was P7-T2, the crop editor; your approved design (`design-preview/editor.html`) and the three decisions (Reset crop is the automatic crop, a straightened preview is included, the order of the tasks) were followed. Not built: filters, adjustments, undo, reorder, delete, replace, add pages, before and after, the Export bar, PDF. Nothing is committed. No dependency, no Android change, no database change.

*Done opens the editor.* In the scanner, **Done** now closes the camera and opens the document editor on the scan at once (no Files, no View). Close and Back with pages keep their behaviour (the message "N pages saved" with View). Leaving the editor returns to the screen the scan was started from.

*The editor.* Dark photo area, page strip and toolbar on the surfaces of the theme, in both themes and in English, Turkish and Arabic (page 1 at the right of the strip in Arabic). The title says "Edit scan" and "Page 2 of 5". Each page is shown **straightened** (a preview made from the original and its saved crop and turn, 1,200 px, in memory only, never written), swipe or press the strip to change page. Only the tools that work are offered: **Crop** and **Rotate**. Rotate turns the open page a quarter turn and saves it.

*The crop.* Opens on the original photo with the saved frame: four round corner handles, four edge bars, a thirds grid that follows the frame, the outside dimmed, a **loupe** that magnifies the dragged corner (3x, placed in the corner away from the finger), and the **small straightened result** in the corner of the photo, updated while a corner moves. A corner follows the finger without jumping; an edge is pushed across its own direction. The frame **cannot leave the photo, fold, cross itself, turn round or become tiny** (`CropGeometry`); a drag that would break it stops at the limit and slides along it. Buttons: **Auto-detect** (the frame the finder sees, or the whole photo, with a message, when it sees no page), **Full page**, **Reset crop** (the automatic crop and no turn, as decided), Rotate (turns the result, the frame stays), **Apply** (saves) and the cross (cancels). Back cancels the crop first and then leaves the editor.

*Automatic crop.* When a scan is opened, each page with no saved crop is searched for a page in the background (the open page first) and the result, or the whole photo when the finder is not confident, is **saved as its crop**, so a scan from the camera opens already straightened. A crop that is already saved is not searched for again.

*Safe edits.* Every change (Apply, Rotate, the automatic crop) is saved to the page's parameters at once, so closing the editor, going to another page or killing the app loses nothing; only a crop not yet applied is dropped when cancelled. If a save fails the message "The change could not be saved. Try again." is shown, the page stays as it was, and a failed Apply keeps the crop open. **The originals are only read**: the editor writes no picture yet. A test runs **100 edit operations** (rotate, hand crops, full page, auto-detect, reset, cancel) over three pages and checks that the **SHA-256 of every original is the same** and that no file was added (P7-AC4, with a SHA-256 written out in the tests and checked against known values).

*Files.* New `features/editor/domain/crop_geometry.dart`; `presentation/document_editor_controller.dart`, `document_editor_screen.dart`, `crop_frame.dart` (frame and loupe), `page_strip.dart`, `pixels_image.dart`; `scanner_screen.dart` and `scan_session.dart` (Done tells the screen behind, `openScanner(editorProcessor:)` for tests); fourteen strings in the three languages. Test support: `fake_editor_processor.dart`, `sha256.dart`.

*Tests.* 1,497 of 1,497 pass (1,412 before, 85 new in `test/editor/`): the frame rules (25), the controller on a real storage with a fake engine (31: the automatic crop, the pictures, moving between pages, every part of the crop, rotating, failed saves, the 100-operation SHA-256 check), the screen (25: the strip and pager, dragging a corner and an edge, the loupe, Apply, cancel, Back, Rotate, Arabic and English strip order, both themes, three languages, 320 dp at double text, an empty scan, and Done opening the editor), and the editor on the **real image engine** (4: pages of three synthetic photos are found within 5% corner error, a straightened picture is made, crop, rotate and reset run, the original keeps its SHA-256, and a photo with no page becomes the whole photo). Two layout faults found by the small-screen test at double text were fixed (the page strip and the title overflowed).

*Checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, dart format, analyze and all tests pass. A fresh release APK (arm64, 22,764,427 bytes, 21.7 MB, 197 KB more than before) was installed on the TECNO CM5 on 2026-12-08. **Not launched**, because you were using Instagram. **Not measured, and so not claimed:** how long the automatic crop and the first pictures take for a 12-megapixel photo on the phone, the memory of a 20-page scan in the editor (P7-AC7), the speed of the preview while a corner is dragged, and how the crop feels under the finger (the loupe's size and place, the reach of a handle). Those are what the phone test is for.

*Phone test and approval (2026-12-08).* You tested the build on the TECNO CM5 and approved P7-T2. The measurements listed above as not measured (timings of the automatic crop for a 12-megapixel photo, the memory of a 20-page scan, the smoothness of the drag) were not taken by me and stay open for P7-T4 and the large-session criteria P7-AC7 and P7-AC11.

*Limits.* (1) The crop has no non-drag way to move a corner (a screen-reader alternative with nudge buttons) yet. (2) The straightened picture is made at the size of the screen, not the final size; the final render belongs to P7-T4 and P8-T1. (3) A page that cannot be read shows a message in place of its picture. (4) The corners of the frame are saved as fractions of the photo with its orientation applied, as the engine reads it; the phone's camera orientation was not tested with a rotated capture on the phone.

**Verification record, P7-T3, filters and adjustments (2026-12-08).** Built after your approval of the plan and its six decisions. Not built: the before and after comparison (P7-T6), undo and redo (P7-T7), the final-size render in the editor (P7-T4), the OCR measure of the filters (P7-T9), an "apply to all pages" button (left out as decided). Nothing is committed. No dependency, no Android change, no database change.

*The decisions as built.* (1) The tiles are **Original, Auto, Grayscale, Black and white and Magic Color**; Auto is the D-36 "Color" filter (the brightness stretched so the darkest 1% is black and the lightest 1% white, colours kept); a page starts as **Original**. (2) The **Remove shadows** switch divides the light falling on the page out before Auto, Grayscale or Black and white; under Original it is off and unavailable, under Magic Color it is shown on and fixed, because Magic Color always does it. (3) **Sharpness** is built as the third slider (an unsharp mask, 0 to 1, 0 changes nothing). (4) Filter and Adjust are **draft modes like the crop**: the page shows the result live, the top bar has Apply and the cross, and nothing is saved until Apply; Back cancels first. (5) No apply-to-all. (6) While a slider is dragged the preview is made from a **smaller page (800 px)**, and the **full one (1,200 px) is made when the finger lifts**; a burst of changes is made one at a time and only the last counts.

*Magic Color never turns on by itself.* A page is Original; the draft starts from the saved look; only a press on its tile chooses it; Cancel drops it; every test that applies other looks checks that no page ends up with it unless it was chosen and applied. Its tile is drawn like the others for the person to see, which is not a choice.

*Reset adjustments.* A button on the Adjust tab, available only when the look differs from the capture. It puts the **filter, the shadow switch, brightness, contrast and sharpness back to the values of a page as captured** (`PageParameters.defaults()`: Original, shadows left in, 0, 0, 0) and **never changes the crop corners or the turn**. Like every change here it is tried first and kept on Apply; a test applies it to a page that has a look, a hand crop and a turn and checks that only the look went back.

*Engine.* `RenderParameters` gains `sharpness` and `shadowRemoval`; the page parameters gain `shadowRemoval`, stored inside the same JSON text (no migration: an older record reads as off; the test of the record's keys is updated). A new two-step preview, `warpPreview` (straighten and turn once) and `lookPreview` (only the look), is what makes the sliders fast; the one-step preview and the final render use the same look code, so the saved page will carry exactly what the preview showed (a test checks that the two-step preview equals the one-step preview for every filter, and that sharpness and shadows reach the file written by `renderPage`).

*Originals.* The look is made only from the in-memory photo and page; **no picture is written by the editor**. The 100-operation test now includes filters, Magic Color tried and cancelled, sliders dragged, resets, crops and turns, and checks that **the SHA-256 of every original is unchanged** and that no file was added (P7-AC4); the same check runs once more on the real engine.

*Measured on the TECNO CM5 (2026-12-08).* Release build of `tool/look_bench.dart`, one synthetic photo of 1,200 x 1,600 drawn in Dart (the editor works from a photo of at most 1,600 px on its long side), the whole request as the editor sees it (worker isolate and copy of the pixels included), median of 9 runs after a warm-up, device CM5 with 8 cores. The page in the photo gives previews of 873 x 1,200 (full) and 582 x 800 (small).

| Step or look | Full preview 1,200 px | Small preview 800 px (while a slider moves) |
|---|---|---|
| Straightening the page, once per tool opened | 72.8 ms | 40.8 ms (240 px for the tiles: 15.4 ms) |
| Original | 15.6 ms | 9.0 ms |
| Auto | 28.1 ms | 14.2 ms |
| Grayscale | 22.6 ms | 8.6 ms |
| Black and white | 55.6 ms | 29.3 ms |
| Magic Color | 97.9 ms | 47.6 ms |
| Auto + shadows | 111.0 ms | 53.6 ms |
| Grayscale + shadows | 105.9 ms | 46.3 ms |
| Black and white + shadows | 138.2 ms | 71.6 ms |
| Auto + sharpness 1 | 106.0 ms | 43.8 ms |
| Original + brightness and contrast | 34.0 ms | 11.9 ms |
| Black and white + shadows + sharpness + adjustments (everything on) | 172.5 ms | 82.2 ms |
| For comparison, the one-step preview of Phase C and T2 (straighten and look together): Auto, Magic Color | 102.7 ms, 180.4 ms | not made |

Against **P7-AC2** (a filter or adjustment preview within 150 ms at 1,600 px, proposed): the sizes I measured are 1,200 px and 800 px, **not 1,600 px**, so the criterion is not shown at its own size. At the 1,200 px the editor uses, every look I measured is within 150 ms (138 ms at most) except the recipe with everything on at once (172 ms); while a slider moves, the small preview is at most 82 ms for any recipe. The old one-step preview of Magic Color (180 ms) is now 98 ms. **Not measured, and so not claimed:** memory with the look open on a 20-page scan (P7-AC7, P7-AC11), the speed at 1,600 px, the time of the full-size final render with these looks (P7-T4), and the OCR accuracy of the filters (P7-AC6, P7-T9): the filters were chosen on how the pages look and on synthetic pages, not yet on the OCR corpus.

*Files.* `core/image/dart/filters.dart` (`sharpen`, `rgbToGray`), `image_processor.dart` (the two new parameters, `WarpedPage`, `warpPreview`, `lookPreview`), `dart_image_processor.dart` (one look function for the preview and the final render); `scan_page.dart` (`shadowRemoval`); `document_editor_controller.dart` (the look mode, the small and full previews, Reset adjustments); `document_editor_screen.dart` (Filter and Adjust in the toolbar, the filter tiles, the shadow switch, the sliders); twelve strings in the three languages; `tool/look_bench.dart` (the benchmark). Tests and support: `fake_editor_processor.dart`, `sha256.dart` already existed.

*Tests.* 1,567 of 1,567 pass (1,497 before, 70 new or changed): the engine (23: sharpening, the grey conversion, the two-step preview equal to the one-step one for every filter, the warped page unchanged by looks, shadows evening the light, brightness, contrast, sharpness, Original untouched, the look reaching the saved file), the parameter record (the shadow setting kept, off by default, off in an older record), the editor's state (23: opening the filters, Original and Magic Color, Apply and Cancel, every control saved with the crop and the turn untouched, small preview while dragging and full after, coalescing of quick changes, Reset adjustments restoring the capture look exactly, one tool at a time, failures, and the 100-operation SHA-256 test), the screen (22: the tools, the tiles, the switch rules, the sliders, Reset, Apply, Cancel, Back, English, Turkish and Arabic with the first filter at the right, both themes, 320 dp at double text on both tabs), and the real engine (one more case: filters, shadows, sharpness, interaction, Apply and Reset on a photo, original unchanged). A layout fault found by the small-screen test (the filter tiles) was fixed.

*Checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, dart format, analyze and all tests pass. A fresh release APK (arm64, 22,961,035 bytes, 21.9 MB, 197 KB more than before) was installed and launched on the TECNO CM5 on 2026-12-08, with the phone free; the benchmark app was installed first, run, and replaced by the release build, and the app's data was kept.

*Limits.* (1) The tiles show each filter on the open page at 240 px; they are made after the first preview, so they appear a moment later. (2) The filter strip scrolls sideways: at 360 dp the fifth tile, Magic Color, is partly out of view until it is scrolled. (3) The sharpness and shadow settings are not in the approved design board; they follow the approved components (slider rows, switch row). (4) With everything on at once the full preview takes about 170 ms.

**Verification record, P7-T5, page management (2026-12-08).** Built after your approval of the seven decisions and of the new sequence (D-37). Not built: replacing a page from the gallery (it needs the gallery import of P6-T7), the final render and the PDF, undo and redo, the review screen and its save bar. Nothing is committed. No dependency, no Android change, no database change.

*Files opens the editor.* Pressing a scan in Files opens the editor on it with the edits it was given (the crops, the looks and the turns are read from the saved records). The read-only view of the **original photos** stays: in the scan's menu in Files ("Original photos") and in the menu of the Pages screen. A scan that is not edited yet is cropped automatically when it is opened.

*The Pages screen* (a grid button in the editor's top bar). All the pages as they are edited, numbered, in order (page 1 at the start: at the right in Arabic), and, last, a tile **Add page**. At the top: the number of pages, a hint, **Preview in order** and the menu with the original photos.
- **Drag to reorder.** Hold a page (about a third of a second), it lifts a little, drag it over another and let go; an amber bar shows at which side of the target it will land; near the top or the bottom the grid scrolls by itself. With **reduced motion** the lift is at once (the animation time is the identity's motion token, which collapses to zero) and the move still happens.
- **Without dragging.** Each page has a 48 dp options button with: Move earlier, Move later, Move to the start, Move to the end (only those that make sense for its place), Rotate, Retake this page, Delete page. **The same actions are offered to a screen reader** on each page, and a move is announced ("Page moved to position 3").
- **Delete.** A soft delete: the page leaves the scan, its record and its original stay, the pages after it move up, and the message "Page deleted" has **Undo**, which brings it back where it was with all its edits. **Deleting the last page** takes the **whole scan to the trash**, closes the editor and says "Scan deleted" with Undo, which brings the scan and its page back. Undo works even after the editor is closed.
- **Add pages.** The tile opens the camera on this scan (the add mode of P6-T5); when it closes, the new pages are at the end, cropped automatically, and the grid shows them. The scanner does not open a second editor: it hands back what it saved.
- **Retake.** From a page's menu: the camera opens for that page ("Retake page 3"), shows no stack or Done, takes **one** picture, closes, and the new page is in the old one's place. The old page is only set aside, its original untouched; the message "Page replaced" has Undo, which puts the old page back. (Retaking from the gallery waits for P6-T7.)
- **Preview in order.** A full-screen pager over the whole scan from its first page, as edited and in the order it has now ("Final order", "Page 2 of 5"), swiping the way the language reads; read-only.
- **Tapping a page** goes back to the editor on that page.

*Edits are kept.* Moving, deleting, restoring, retaking and adding only change the order or set pages aside; each page keeps its own crop, look, turn and original. Tests move pages, reopen the scan and compare every page's settings with what they were.

*The thumbnails (derived, in `thumb/`).* A small JPEG per page, made after the page's look changes and named after a fingerprint of that look (`<pageId>_<fingerprint>.jpg`), recorded on the page. A scan that is opened again shows the saved thumbnails and **does not make its pictures again**; a thumbnail that no longer matches the page's settings is not used and is made again; the one it replaces is removed. They are not originals and are never exported.

*Originals.* A test runs **100 page operations** (moves, moves by a number of places, turns, deletes, Undo, adding, retaking, looks, crops) and checks that the **SHA-256 of every original is unchanged, including those of pages that were deleted or replaced, that none of them was removed**, that the only other files in `pages/` are the small thumbnails, and that the pages left are numbered without gaps.

*Measured on the TECNO CM5 (2026-12-08).* Release build of `tool/pages_bench.dart`, a scan of **50 photos of 12 megapixels (3,000 x 4,000)**, in a storage folder of its own inside the app's external folder (the documents of the person were not touched; the folder was removed at the end), the real engine and the real Pages screen. One drawn photo (a JPEG of 3.0 MB) was saved fifty times, so the photos are smoother than a camera's and probably quicker to decode than real ones; **the numbers say how the screen and the pipeline behave, not how long your own photos take**. Memory is the resident size of the whole process.

| What | Result |
|---|---|
| Saving each of the 50 captures as a page (copy and record) | median 27 ms, worst 66 ms |
| **First opening of the 50-page scan** (no thumbnail yet): first page shown | 473 ms |
| ... all 50 cropped automatically and thumbnailed | 17.9 s (about 0.36 s a page, in the background; the editor is usable from the first page) |
| **Opening it again** (saved thumbnails): first page shown | 236 ms; all 50 thumbnails read from files |
| Scrolling the grid of 50 pages, four passes of 4 s (5,783 px each way) | **961 frames, none over 16.6 ms** in build or raster; build median 0.7 ms, 99th percentile 4.4 ms; raster median 3.6 ms, 99th percentile 5.7 ms; whole frame 99th percentile 11.6 ms |
| Reordering: first page to the end; a page from the middle | 16.8 ms; 5.9 ms |
| Trying a filter on one page: open Filter, then choose Black and white | 171 ms to the first look; 66 ms for the choice; Apply 1.2 ms |
| Deleting a page and bringing it back | 5.4 ms |
| Memory of the process | 167 MB at the start, 216 MB after saving, **peak 335 MB** while the 50 pages were first opened, 281 to 298 MB afterwards |
| The 50 originals afterwards | all the same size as the photo saved |

Against **P7-AC11** (opening, scrolling, filtering one page and reordering a 50-page scan under the calibrated 350 MB budget, proposed; at most 2% of frames over 16.6 ms in profile mode): the peak of 335 MB is under 350 MB, **but it includes the benchmark's own work of drawing and encoding the 12-megapixel photo (the process was already at 278 MB before the editor opened), so it is an upper bound for the editor, not a clean figure**; no frame in 961 was over 16.6 ms, but this is a **release build, not a profile build**, on one synthetic scan. **Not measured:** a profile-mode run, a scan of real camera photos, the time of the first opening with real 12-megapixel camera files (likely longer than 17.9 s), and the memory of the editor alone.

*Files.* New `features/editor/domain/thumbnail_store.dart`, `data/storage_thumbnail_store.dart`, `presentation/pages_screen.dart` (the grid, drag, actions, preview in order), `presentation/page_face.dart` (the page picture, shared with the editor); `document_editor_controller.dart` (moving, rotating any page, deleting with Undo, retaking, reloading, saved thumbnails); `document_editor_screen.dart` (the Pages button, leaving when the scan goes to the trash); `page_strip.dart` (saved thumbnails); `files_screen.dart` (the scan opens the editor; Original photos in its menu); `scanner_screen.dart` (retake mode, `openScanner` returning the outcome and not opening an editor when started from one), `storage_scan_session.dart` (a first picture that replaces a page); 18 new strings in the three languages; `tool/pages_bench.dart`. Tests: `test/editor/pages_controller_test.dart` (25), `pages_screen_test.dart` (28), `test/scanner/retake_test.dart` (9), support `scan_kit.dart`, and the viewer tests now open the original photos from the menu.

*Tests.* 1,629 of 1,629 pass (1,567 before). They cover the order saved and kept after reopening and every page's settings, the page that was open staying open, failures putting the order back, no picture made again after a move, nothing possible while the crop or the filters are open, rotating any page, delete and Undo with its edits and after the editor closed, the last page and the trash, retake and its Undo, adding, the thumbnails (made, recorded, decodable, not remade on reopening, replaced when the look changes, ignored when stale), a scan of 50 pages, the 100-operation SHA-256 test, the grid on screen (drag to move forward and back, a short press is only a tap, reduced motion, the menu actions and their limits at the first and last page, the screen-reader actions working, 48 dp buttons, delete and Undo, add, retake, the preview in order, the original photos action), **Arabic with page 1 at the right and a drag that works there**, English and Turkish, both themes, 320 dp at double text, and Files opening the editor.

*Checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, dart format, analyze and all tests pass. A fresh release APK (arm64, 23,026,571 bytes, 22.0 MB, 65 KB more than before) was installed and launched on the TECNO CM5 on 2026-12-08 with the phone free; the benchmark app was installed first, run, and replaced by the release build, and the app's data was kept.

*Limits.* (1) A deleted page keeps its files until the trash policy (D-19) decides, so a scan that is edited a lot grows on disk. (2) The first opening of a big scan makes its crops and thumbnails in the background, a fraction of a second a page on this phone with these photos; the page shown first is ready at once. (3) The automatic scroll while dragging near the edge, and the feel of the drag, were tested by gesture simulation, not by hand on the phone. (4) The Pages grid shows two columns on a phone; the add tile is always last.

**Verification record, P7-T4, the final render of a scan with its cache (2026-12-08).** Built after your approval of the export flow and of D-38 to D-40. Not built, as asked: the PDF (P8-T1), the export and completion screens (P8-T2), any export. Nothing is committed. **No dependency added and no Android file changed** (`open_filex` was only read, see below).

*What it does* (`features/editor/domain/final_renderer.dart`, `data/storage_final_renderer.dart`). `FinalRenderer.renderDocument(scanId, quality, onProgress, cancel)` takes the pages of a scan that are not deleted, in their order, and gets each one ready, **one at a time**:
- **Same recipe as the editor.** One function, `renderParametersOf`, turns a page's saved settings into the recipe for the editor's preview and for the final render, so the page that is exported is the page that was shown. Tests give the same recipe to the engine directly and get **the same file, byte for byte**, and compare the final page with the preview's look at the same size (they differ only by JPEG rounding).
- **Reuse of the original JPEG.** A page whose crop is the whole photo (within 0.2% at each corner) and whose look is Original, with no brightness, contrast or sharpness, is **not re-encoded**: its original file is used as it is, and a **rotation** says how a viewer must turn it: the phone's orientation (1, 3, 6, 8) plus the quarter turns the person gave the page. A photo with a mirrored orientation, a file that is not a JPEG, and anything edited are rendered instead.
- **Cache by fingerprint.** A rendered page is a JPEG in `processed/` named `<pageId>_<16 hex>.jpg`; the 16 digits are made from everything that decides the picture (crop, turn, filter, brightness, contrast, sharpness, the shadow switch where it matters, the size and the JPEG quality, and a version number) and from nothing else: equal pictures have equal names (no crop is the whole photo; the shadow switch does not matter to Original or Magic Color). A picture is valid when its name is the one asked for and the file is there and readable; a second render of an unchanged scan makes **nothing**; after an edit only the changed page is made, and the picture it replaces is removed. The name is recorded on the page (`processedPath`).
- **Atomic, cancellable, with progress.** The engine writes each page through a temporary file and a rename. Progress is reported before the first page and after each ("12 of 50"). **Cancel** stops after the page being made (a page is made as a whole), keeps the pages already made, leaves no `.tmp` file, and the next render goes on from there. A page that cannot be made stops the render and leaves nothing of itself; a page edited while it was being made is not kept.
- **Quality.** `FinalQuality.high` (A4 at 200 dpi, 2,339 px, JPEG 85, the default) and `standard` (150 dpi, 1,754 px, JPEG 80).
- **The original photos viewer now reads the originals** (it used `processedPath` before it could ever be set).

*Originals.* The renderer reads originals and writes only in `processed/`. A test renders a scan **100 times with the pages changing each time** and checks the SHA-256 of every original is unchanged and that the processed folder holds at most one picture per page and no temporary file; another checks that deleted and replaced pages keep their originals.

*Memory: what was found.* Measured on the TECNO CM5 with a release build (`tool/render_bench.dart`; two photos of 3,048 x 4,064, drawn in a worker so the main isolate holds none of the drawing; the resident size of the process sampled every 10 ms).
- **The 468 MB of Phase A is reproduced** (a page turned about 35 degrees: peaks of 464 to 541 MB; a straight page 371 to 424 MB; 30 pages in a row peaked at 493 to 550 MB and ended where they began, about 405 to 420 MB, so **nothing leaks**). The time of a page is 0.95 to 1.55 s (P7-AC3 asks at most 2.5 s).
- **Most of the peak is not the render.** Before a render starts the process already holds **270 to 430 MB** (it was 138 MB at launch): memory that earlier work freed but that the allocator keeps. What a render adds on top is **about 30 to 210 MB**, the largest for a turned page, because a turned page spreads over most of the photo and so needs the photo decoded at 2,755 x 3,673 (40 MB) for a page of 1,646 x 2,339.
- **Where the added memory goes** (a stage probe of one turned page): the decoded photo in the main isolate about +42 MB (and a second copy when it is handed to the worker); in the worker, straightening +9 MB, Auto +11 MB, Magic Color +11 MB; the JPEG encoder frees more than it takes. So the floor of a page is decode (about 80 MB with the copy) plus about 30 to 60 MB of work.
- **The decoder cannot move to the worker.** I tried: the engine's image decoder is not available on a worker isolate on this phone ("Failed to access the internal image decoder registry on this isolate"), so the large decode stays in the main isolate. This closes the one change that would have taken the photo out of the main isolate's heap.
- **What I changed:** the filters now work in place (Auto and Magic Color no longer make a second copy of the page; sharpening uses three rows of memory instead of a copy of the page), and the look code no longer copies the page between steps. Tests show the in-place filters give **the same pixels** as the copying ones and that the sharpening equals the plain version. **Measured effect on the phone, honestly: small.** The worst case, a turned page with Magic Color, went from 541 to 498 MB, and with every setting on from 519 to 476 MB (about 40 MB less); the other cases are within the noise of the measurement (for instance a turned Original page 515 to 510 MB, straight pages 371 to 424 against 381 to 398). The peak of a single page is therefore **still about 480 to 510 MB in this benchmark process**, which has a baseline of 270 to 430 MB. I could not bring it under the proposed 400 MB budget for a turned page by these changes, and I did not measure the smaller `standard` size on the phone, which should need roughly half the memory of a page. I have **not** claimed a result I did not measure.
- **The 50-page run of the new renderer on the phone did not complete.** The benchmark's first attempt failed on a programming error of mine (an isolate message that carried the screen's state); the second attempt stopped after its first lines (the phone's log shows only the probe of the decoder in a worker) while the phone was being used and while my own polling command on the PC was stopped by the system for low memory; I did not run it a third time. **So there is no measured memory or time for a 50-page render of the new `FinalRenderer` on the phone.** What is measured is 30 pages one after the other through the same engine (above), which stays level. The renderer itself was tested on the PC on a scan of 50 pages (one at a time, progress 0 to 50, all from the cache the second time).
- **Options I recommend you decide on** (they change nothing yet): (1) keep the default at 200 dpi and tell the export screen to say that a long scan is made one page at a time with progress; (2) offer **Standard (150 dpi)** in the export screen as a choice for large scans; (3) ask me to run the 50-page measurement again (it needs the phone free for about 10 minutes and a PC with enough memory).

*What `open_filex` would add (not installed; read from `open_filex` 5.0.0, BSD licence, `ffi` is already in the project).* **Dart/Android:** one dependency in `pubspec.yaml` (`open_filex`), and its Android library adds `androidx.appcompat:appcompat:1.6.1` to the build. **Merged manifest, what it brings:** (1) four permissions: `READ_EXTERNAL_STORAGE` (up to Android 12L), `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_AUDIO`; (2) a `FileProvider` named `com.crazecoder.openfile.FileProvider`, authority `<applicationId>.fileProvider.com.crazecoder.openfile`, `exported="false"`, `grantUriPermissions="true"`, whose path list exposes the app's files, cache, external files, external cache, external storage **and the root path** ("."), which is broad (only the files our own code gives it are ever opened, and it is not exported); (3) no `<queries>` entry is needed to start a viewer. **What it does with permissions at run time:** for a file inside the app's own folders (our storage is) it asks for **no** permission and starts a `VIEW` intent with the file's content address and the `application/pdf` type; it asks for a permission only for a file outside the app (not our case), and it never declares `MANAGE_EXTERNAL_STORAGE` or `REQUEST_INSTALL_PACKAGES`. **Changes I would then make to the Android files (needing your approval):** the four permissions removed with `tools:node="remove"`, as is already done for the camera plugin's (so P8-AC10, no permission beyond `CAMERA`, stays true), and optionally the provider's path list narrowed to the app's own folders. **Nothing was changed.** The alternative (D-39) is to wait for the in-app viewer of P8-T3.

*Files.* New `features/editor/domain/final_renderer.dart`, `data/storage_final_renderer.dart`; `core/image/dart/filters.dart` (in-place filters, three-row sharpening), `dart_image_processor.dart` (the look in place), `document_editor_controller.dart` (uses the shared recipe), `scan_pages_screen.dart` (reads originals); tests `test/editor/final_renderer_test.dart` (24) and in-place tests in `test/core/image/look_test.dart` (4); `tool/render_bench.dart`.

*Tests and checks.* 1,657 of 1,657 pass (1,629 before; 28 new). `tools/check.ps1 -Mobile -SkipBuild`: pub get, format, analyze and all tests pass. A fresh release APK (arm64, 23,026,571 bytes, 22.0 MB) was installed and launched on the TECNO CM5 on 2026-12-08 when the phone was free; **the app has no new screen** (P7-T4 has no interface), so there is nothing new to test by hand in it.

**Verification record, P8-T1, the PDF engine (2026-12-08).** Built after your approval of the plan and its four decisions. Not built, as asked: any screen, the export orchestration (render, then PDF, one progress), the High/Standard and layout choices (P8-T2). Nothing is committed. **No dependency added and no Android file changed** (`pubspec.yaml` and `android/` untouched).

*What it does* (`lib/core/pdf/`). `PdfEngine.imagesToPdf(job, onProgress, cancel)`, implemented by `FilePdfEngine` with a small own writer (D-38): PDF 1.4, one picture per page, **each JPEG copied into its stream byte for byte** (`DCTDecode`, never decoded or re-encoded), in the order of the list.
- **Layout (decisions 1 and 2).** *Fit to page* is the default: each page has the shape of its picture, long side an A4 length (841.89 pt), **no margin**. *A4* and *Letter* are available for P8-T2: portrait or landscape to suit the picture, the picture scaled to fit inside a margin of **10 mm by default** (any 0 to 50 mm), centred. The layout depends on the picture's shape only, never on its pixel count, so a High and a Standard export have the same pages.
- **Orientation.** The rotation of each page (the phone's orientation plus the person's turn, from the final render) is written as the page's `/Rotate`; the picture file is never changed. The independent reader of the tests found a mistake of mine here (the first version drew rotated pages unturned); it was fixed and the four rotations are now tested on Fit, A4 and Letter pages.
- **Title and information (decision 3).** The title is stored as a UTF-16 string with a byte order mark, written in hexadecimal, so Turkish, Arabic, mixed text, emoji, brackets and backslashes are kept exactly. The information has the **Title** (if any) and the **Producer "Doxora"** and nothing else: **no Author, no creation date, no modification date, no creator, no path or user name** (tested).
- **Only JPEGs a PDF can carry as they are (decision 4).** `JpegInfo` now reads the frame type, the precision and the number of components. A file is embedded only if it is **baseline or progressive, 8 bits, with 1 or 3 components, and ends with its end marker** (zero padding allowed; cut short or data after the end, as in a motion photo, is not). The engine refuses any other file with a typed error naming the page, and **the final renderer's passthrough applies the same rule**, so such a file is rendered into a compatible JPEG instead (tests for baseline, progressive, grey, extended, arithmetic, 12-bit, CMYK, cut short, appended data, zero padding).
- **Atomic, and an existing PDF is never harmed.** Pictures are checked first (a bad file is found before a byte is written); the PDF is written to `<output>.tmp`, then **checked by the writer itself** (end of file, cross-reference table and every offset, page count, each picture's width, height, stream length, JPEG start and the end of its stream), and only then renamed over the output. On any failure or cancel the temporary file is removed and the existing PDF is byte-for-byte as it was (tested: cancel before, between pages and in the middle of a picture; a picture that disappears or changes in the middle; a folder in the way; the output being one of the pictures).
- **Cancellation and progress.** Progress is reported before the first page and after each. Cancel is looked at before each page **and every 128 KB inside a picture**, so it stops within one chunk (a test shows it stops at the next chunk of a 1 MB picture). Memory is one chunk, however many pages.
- **The link with P7-T4.** `pdfPagesOf(finalPages, resolve)` turns a `FinalRenderer` result into the pictures of a job (path and rotation), in order. `CancelToken` moved to `core/utils/cancel_token.dart` (re-exported by the renderer, nothing else changed).

*Independent validation.* (1) `test/support/pdf_reader.dart` reads a PDF from the end, as a viewer does, sharing no code with the writer: header and binary comment, `startxref`, the table, the page tree, each page's box and rotation, content, picture dictionary and stream; every test reads its PDF back with it and compares each picture's SHA-256 with its source. (2) A separate Python script (`p8t1_check.py`, outside the project) read the 50-page PDF the test wrote: 153 objects, 0 bad offsets, 100 streams, 0 length mismatches, 50 pages, 50 JPEG streams starting with FFD8 and 50 ending with FFD9, rotations as written, the title with its Turkish and Arabic text, no Author, date or creator, every table entry 20 bytes. (3) **A real PDF viewer was NOT run**: this PC has no PDF library, and headless Chrome showed nothing, so **P8-AC6 is not claimed**.

*Measured (PC, not the phone).* A 50-page PDF of 50 different pictures (600 x 800), in order, byte for byte, with rotations: valid. **A 50-page PDF of 50 large pictures (1600 x 1200, 171 MB of JPEG): written in 2.2 to 2.4 s, the process's memory grew by 1.2 to 3.5 MB**, the PDF 171.1 MB, every picture identical to its source. The writer keeps one 128 KB chunk, so its memory does not grow with the number of pages. **The 300 MB PDF budget of P8-AC13 is not measured on the phone** (the final render before it is what costs memory, see P7-T4), so P8-AC13 and P8-AC20 stay open.

*Files.* New `core/pdf/pdf_engine.dart` (types, layout, placement), `file_pdf_engine.dart` (the writer), `pdf_self_check.dart`; `core/utils/cancel_token.dart`; `features/editor/domain/final_pages_pdf.dart`; changed `core/image/jpeg_info.dart`, `features/editor/data/storage_final_renderer.dart`, `features/editor/domain/final_renderer.dart`; tests `test/pdf/pdf_engine_test.dart` (29), `test/support/pdf_reader.dart`, 3 in `jpeg_info_test.dart`, 2 in `final_renderer_test.dart` (the passthrough rule and the end-to-end: renderer, then PDF, with originals, settings and order unchanged), and the 2 High/Standard tests added at the P7-T4 review (36 new tests in all since 1,657).

*Tests and checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, format, analyze, **1,693 of 1,693 tests** pass (1,657 before). A fresh release APK (arm64, 23,026,571 bytes, the same size as before because **no screen reaches the engine yet**, so there is nothing new to try by hand in the app) was installed on the TECNO CM5 on 2026-12-08 at 23:24; **it was not launched, because the phone was in use** (Instagram was in front).

*Limits.* (1) No screen can create a PDF until P8-T2, so you cannot test it by hand yet; P8-AC6 waits for that. (2) The scanned document's record still points at a PDF path with no file (limit 1 of P6-T0); P8-T2 writes the file. (3) A crash during a write can leave a `<name>.pdf.tmp` behind; the start-up clean-up of P5-T2 should remove it. (4) A page the person turned is not re-encoded, so a very large original (a 12 MP photo) is carried at its full size; the Standard quality of P8-T2 applies to rendered pages only, and an untouched page keeps its original size by design (P8-AC13). (5) Only JPEG pictures are supported; PNG or other inputs are rendered into JPEG by P7-T4 before they get here.

**Verification record, P8-T2, the completion and export experience (2026-12-09).** Built under the approved plan and its six decisions. Not built, as agreed: Open file (P8-T3), the "edited since export" note, remembered choices. Nothing is committed. **No dependency added and no Android file changed** (`file_picker` 13.5.0 and `share_plus`, already in the project, are used; `FilePicker.saveFileFromStream` writes a copy through the system save dialog in chunks, so a large PDF is not held in memory).

*The path.* Scan, shutter, Done (the scanner opens the editor), **Done (new button in the editor's top bar)**, the completion screen, then Save as PDF: **five interactions** (an automated test counts them: P8-AC8). Done in the editor only opens the screen; **no file exists until a button is pressed** (P8-AC15, tested: no PDF and nothing in `exports/` before Save as PDF).

*The completion screen* (`features/export/presentation/completion_screen.dart`, `export_controller.dart`). The question "Happy with this document?", the pages in their final order (a strip of thumbnails; a tap opens the preview), a **file name** field, **Quality** (High 200 dpi, the default; Standard 150 dpi), **Page size** (Fit to page, the default; A4; Letter, 10 mm margin) with a line under each saying what it means, and the actions: **Save as PDF**, **Share PDF**, **Export as images**, **Preview the complete document** (the existing final-order pager of P7-T5), **Continue editing**. Choices are not remembered: High and Fit to page every time (decision 5).
- **Name (D-40).** One name for the document, the PDF and the images; `.pdf` and `-01.jpg` are added, never typed. Checked as you type: empty, more than 100 characters, `\ / : * ? " < > |`, control characters or a dot at the end each say what is wrong and stop the export. It starts from the document's title made safe (a colon in the time becomes a dot). The document takes the name **after any successful export** (decision 6), never before.
- **Save as PDF** writes the document's own PDF (`pages/<id>/document.pdf`), replacing the last one only when the new one is complete, then records its size and page count in Files; a scan with a PDF is no longer "empty" in Files and can be shared from there. **Share PDF** makes the PDF in `exports/`, gives it to the share sheet and deletes the copy; **nothing is added to Files** (decision 1). **Export as images** shares the chosen pages as JPEG files named `<name>-01.jpg` (the number is the page's place in the scan); a page the person turned is rendered with the turn in its pixels, the others are the original files.
- **Choosing pages for images (decision 2, P8-AC14).** "Choose pages" turns the strip into a selection (all chosen at first, All pages to choose again); the button says "Export 3 images"; none chosen switches it off. The PDF is always the whole document.
- **Standard (decision 3).** A page that needs no work keeps its original JPEG in High (P8-AC13); in Standard an untouched original larger than 1,754 px is rendered down so that a smaller export is smaller for every page. Standard is never chosen for the person.
- **Progress, Cancel, errors.** A bar with "Preparing page 12 of 50", then "Writing the PDF…", and Cancel. **Cancel gives the options back at once** with "Export cancelled. Nothing was saved." while the page being made finishes in the background; **the next export waits for it, so two never overlap** (decision 4; tested). Back is held during an export and says so next to the progress. A failure says what happened (storage full, a page could not be made, the file could not be written, the share sheet could not open, no pages) with **Retry** and Dismiss; the options stay (tested for each).
- **Result.** After Save as PDF: "PDF saved", the name and size, the page count, **Share**, **Save a copy to phone** (the system save dialog), **Return to Doxora**, Continue editing, Back to options. After Share PDF and images: a short result and Return. **Open file is not offered** (P8-T3).

*Nothing of the scan changes (P8-AC16).* The tests compare the SHA-256 of every original, every page's saved settings and their order before and after each kind of export, and a cancel or failure leaves an earlier PDF byte for byte as it was and no `.tmp` file.

*Languages and layout.* English, Turkish and Arabic (right to left), light and dark, and a 320 dp screen at double text size, in every state (options, running, result, error, and the editor's top bar with Done). 61 new strings in all three languages; the brand name stays out of the ARB files (the Return button takes it as a placeholder), and the localization parity test now allows the paper names A4 and Letter and the `pdf` extension.

*Changes to earlier code.* `FinalRenderer.renderDocument` takes a page subset and a flag that bakes turns into pixels; `FinalQuality` has `keepOriginals` (true for High); the PDF engine reports a full storage as its own error; `FakeEditorProcessor` can write a real small JPEG for a final render (tests only).

*Tests and checks.* `tools/check.ps1 -Mobile -SkipBuild`: pub get, format, analyze and **1,741 tests** pass (48 new since 1,693: the renderer's subset, turn and size rules; the export service on real storage with the real renderer and PDF engine; the name rules; the controller and screen in every state and language; the five-interaction path). A fresh release APK (arm64, 23,157,643 bytes). the build is installed on the TECNO CM5 (2026-12-09) but NOT launched, because the phone's screen was off and locked state could not be checked, so open Doxora yourself.

*Limits.* (1) Share and the copy to the phone cannot be exercised by the tests against the real Android system dialogs; they are tested with fakes, so **your hands-on test of the share sheet and the save dialog on the TECNO CM5 matters**. (2) A cancel is immediate for the person, but the page being made finishes first (up to about 1.5 s on the phone, see P7-T4); P8-AC5's "within 1 s" is met by the screen, not by the engine. (3) The PDF is a snapshot: after a later edit, Files still holds the earlier PDF until Save as PDF is pressed again (the "edited since export" note comes later). (4) The memory of a 50-page export on the phone is not measured here (P8-AC20, planned). (5) A PDF exported by Doxora from real scans has not yet been opened in two viewers on the phone: P8-AC6 stays pending for it.

**Gate record, P8-T3, the PDF viewer (2026-12-09).** Decisions approved by you on 2026-12-09: (1) `pdfrx` **3.2.0** with `pdfrx_engine` **0.10.0**, pinned exactly (D-15); (2) the build-time download of PDFium from GitHub is acceptable if its hash is verified and the build fails safely; (3) password-protected PDFs: ask for the password, never store it, say clearly when it is wrong (D-20); (4) links inside PDFs off; (5) text selection and copying out of scope; (6) a scan with an exported PDF still opens the editor, with "View PDF" added to its menu; (7) scope: the viewer only; PDF thumbnails, image viewing, OCR, editing, annotation and text search stay out. The gate was run first, as asked, in the project itself and then undone.

*What was done.* The two packages were added with exact versions (`pdfrx: 3.2.0`, `pdfrx_engine: 0.10.0`; 11 packages added in all: `pdfium_flutter` 0.4.4, `pdfium_dart` 0.4.4, `http`, `rxdart`, `synchronized`, `url_launcher` and its Android, iOS and macOS parts). A harness (`tool/pdf_gate.dart`, kept outside the project afterwards) was built as its own release app, and test PDFs were made: the 50-page sample, a 12-page A4 scan (24 MB), 50 pages of noise (179 MB), 200 pages (218 MB), a Turkish and Arabic text PDF made with Chrome, a damaged PDF and a text file called `.pdf`.

*Passed.*
- **Integrity of the packages.** All 11 added packages: the SHA-256 in `pubspec.lock` is the one `pub.dev` publishes for that version.
- **Integrity of PDFium.** The build hook downloads `pdfium-android-arm64.tgz` of release `chromium/8125` from GitHub and **throws, which fails the build, unless its SHA-256 equals the digest pinned inside `pdfium_dart` 0.4.4** (`0495e571...97b4`). I downloaded the same file myself: 3,448,248 bytes, the same SHA-256.
- **The Android build.** `flutter build apk --release --target-platform android-arm64` succeeded (the first build took 581 s: the download and the compile of a small C library with the NDK 28.2).
- **The merged manifest.** The only difference from the P8-T2 build is **one added activity, `io.flutter.plugins.urllauncher.WebViewActivity`, not exported** (from `url_launcher`). **The permissions are identical: only `CAMERA`** (and the app's own non-exported receiver permission). P8-AC10 holds.
- **Native libraries.** `libpdfium.so` (6,598,376 bytes) and `libpdfrx_pdfium_gate.so` (5,240 bytes) are in `lib/arm64-v8a/`, stored uncompressed, every PT_LOAD segment aligned to 16 KB (0x4000), and `zipalign -P 16` verifies the APK. No PDFium for armeabi-v7a or x86_64 is bundled (the app is arm64-only).
- **Licences.** `pdfrx`, `pdfrx_engine`, `pdfium_flutter` and `pdfium_dart` are MIT; PDFium's own licences (in the archive) still have to be added to the app's licence page.

*Failed: the tests and any `dart run` on this PC.* With `pdfrx` in the dependency graph, `flutter test` fails before running anything: **"Building native assets failed ... Running build hooks failed" in `pdfium_dart-0.4.4/hook/build.dart`**, because the hook compiles `pdfrx_pdfium_gate` for the **host (Windows)** too and the PC has no MSVC (`flutter doctor`: Visual Studio is missing "Desktop development with C++": C++ CMake tools for Windows and the Windows 10 SDK; only SQL Server Management Studio's Visual Studio shell is installed). `dart run tool/...` fails the same way. **Switching native assets off does not help**: Flutter then refuses, because `sqlite3` (drift) and `pdfium_dart` need them. So the 1,741 tests could not be run with the dependency in place. Everything was **reverted**: `pubspec.yaml` and `pubspec.lock` are byte-identical to before (checked), a test runs again, and the setting `enable-native-assets` is true as it was. The harness was moved out of `tool/`.

*Not done.* The opening of a PDF on the TECNO CM5 and the real size delta. The harness and the fixtures are on the phone (`/sdcard/Android/data/com.doxora.app/files/pdf_gate/`, 430 MB) but **the phone was in use throughout (Snapchat, WhatsApp, the notification shade), so nothing was launched**; the P8-T2 build was put back without being launched. The gate APK is 25,800,733 bytes against 23,157,643 for P8-T2, but they are different apps, so that is not the delta; PDFium itself is 6.6 MB stored (about 3.4 MB compressed as shipped). The delta of the real app is measured when it is built.

*Options for you to choose (nothing is decided).*
1. **Install the C++ build tools on this PC** (Visual Studio Build Tools, workload "Desktop development with C++", with the Windows SDK; several GB, a change to your PC that I will not make without your approval). It keeps `pdfrx` 3.2.0 as approved, makes `flutter test` and `dart run` work, and it is also what a Windows build machine would need. Then I rerun the gate, including the phone test when the phone is free.
2. **Keep `pdfrx` but isolate it** so that the tests do not need the host build. I have found no clean way for `flutter test` to skip the hook, so this means more design work; I would first look for one and report.
3. **Change the library** to Android's built-in `PdfRenderer` through a small Kotlin channel (no native hook, no download, no size added, no host build); it is less capable and is code of ours to maintain. This changes your decision 1, so it needs your approval.

**Resolution of the gate (2026-12-09).** You approved Option A. The decision, its evidence and its consequences are in `docs/decisions/0010-pdf-viewer-library-and-vendored-hook-patch.md`.

**Verification record, P8-T3, the in-app PDF viewer (2026-12-10).** Built under the seven approved decisions and Option A. Tested on the TECNO CM5 (Android 16, 4 KB pages, 7.5 GB RAM) with `app-release.apk` built on 2026-12-10 at 00:01 (30,650,993 bytes, SHA-256 `1b5cd9236d8941e4bc59937e9487a293fd080b2c66a7ff5d12fb941f98568067`). No code was changed during the tests. Nothing is committed.

*On the PC.* `flutter analyze`: no issues. `flutter test`: 1,814 tests passed (2026-12-10); the 37 tests of `test/pdf_viewer` include a SHA-256 comparison of a file before and after the controller ran.

*The APK.* Permissions: `CAMERA` only (plus the app's own non-exported receiver permission); no `INTERNET`. 16 KB: `zipalign -c -P 16` passed and every `PT_LOAD` segment of the 17 native libraries is aligned to 0x4000 or more (`libapp.so` and `libflutter.so` to 0x10000). Largest parts: `libflutter.so` 11.3 MB, `libapp.so` 8.6 MB, `libpdfium.so` 6.6 MB, `libsqlite3.so` 1.7 MB. The phone's own page size is 4 KB, so a run on a 16 KB device was not done. The signature was not verified (`apksigner` needs `JAVA_HOME`, which is not set).

*On the phone: passed.*
- **Start and stability.** Cold start 380 to 388 ms; no crash, ANR or fatal log in the whole session (crash buffer empty, exit records show only my own force-stops).
- **Opening.** The 12-page scan, the 50-page file (171 MB), the 200-page file (208 MB), the Turkish and Arabic text file and `i_links_text` all open. Method: a screen hash taken on the phone every 0.3 to 0.5 s, so every time below is an upper bound with that resolution, and each includes about 85 to 100 ms of the tap command. First page with content: 12 pages 0.33 to 0.37 s (cold and warm); 50 pages (171 MB, warm) a white page at 0.82 s and the content by 1.33 s; 200 pages (208 MB) cold a white page at 0.85 s and the content by 1.43 s, warm by 0.86 to 0.96 s (two runs). The times were not compared with a threshold of this roadmap.
- **Memory** (`dumpsys meminfo`, PSS): 313 MB with the 12-page file; 518 to 528 MB just after opening the 200-page file; 585 to 590 MB while scrolling pages 21 to 81 (60 swipes), flat within 5 MB; 519 MB with the 50-page file; 326 MB after returning to a small file. Device: 7.5 GB RAM, 2.3 GB available.
- **Go to page.** Page 150 of 200 works; 201 gives "enter a page between 1 and 200". **Arabic-Indic digits:** typed with Gboard's Arabic layout and pasted into the field, "١٢" went to page 12 of 50; "1١٢" was read as 112 and refused as out of range.
- **Links and text selection are off.** Two link taps stayed in Doxora (no `VIEW` intent); a long press on text showed no selection and no toolbar.
- **Protected PDFs.** A protected file asks for the password in a sheet; a wrong one says so and asks again; Cancel returns to Files. With a correct password (a 3-page RC4-128 file made for the test with a known password, imported through the picker) the file opens and draws. The password is asked again after closing and after a force stop (it is not kept). A full logcat of the run (12,066 lines) holds the password only in `adbd`'s record of my own `input text` command, never from the app. The app does log one line per opened document (`PdfDocument initial load: PdfDocumentRefKey(file%/data/user/0/com.doxora.app/app_flutter/pages/<id>/original/<id>.pdf)`), with the internal path and no password; to be reviewed in Hardening.
- **A damaged file** shows "This PDF cannot be opened" with Retry; no crash. (The text file called `.pdf` was not in the library and was not opened.)
- **The three entry points, each on its own.** Files (`b_scan12`, 0.34 s); the scan's menu, "View PDF" (0.36 s); Open file after Save as PDF (0.34 s). Tapping the scan itself opens the editor, as designed.
- **Languages.** The Turkish page (Ğ ğ Ş ş ı İ Ö ö Ü ü Ç ç) and the Arabic page (joined letters, right-to-left lines, Arabic-Indic digits) draw correctly; pages 1, 3 and 5 of that file are blank in the source (three empty content streams). With the app in Arabic the viewer mirrors: back arrow, title and "page n of m" at the right, Share and Go to page at the left.
- **Share** opens the system share sheet; nothing was sent and the content of the share sheet was not inspected.
- **Originals unchanged.** The viewer opens the library's copies, and the app cannot open an external file (the only intent filter is `MAIN`; a `VIEW` intent for a `file://` or `content://` PDF cannot be resolved), so the check was made in two ways. (1) Three test PDFs were copied into Download and hashed with `sha256sum` before and after: `e_text_tr_ar` `e0af0b80…c046`, `b_scan12` `1ebae8be…755d`, `a_fifty_small` `7d1f1079…ddb8`; identical before and after, and equal to the files in `pdf_gate`. (2) Importing those copies compares their bytes with the library documents of the same size: before viewing and again after viewing and closing, all three were reported "already in the library" (identical bytes), so the library copies did not change. A PDF exported by Doxora, saved to Download before and after it was opened and scrolled in the viewer, has the same SHA-256 both times (`8120d469f39d1ba51c9a693219ac3799b626535eefda21f6e08f3233209a23c9`, 2,838,136 bytes). This is not a SHA-256 of the library files themselves, which cannot be read on a release build.

*Deferred.* **TalkBack and accessibility of the viewer, by your decision of 2026-12-10, to Phase 11, task P11-T6, the accessibility audit (D-43; not failed).** What was only observed, without TalkBack, from the accessibility tree: the buttons (Back, Go to page, Share) have names and are 48 dp (132 px at 440 dpi); the title and the page counter are focusable; the pages are named "Page 1", "Page 2" in English whatever the app language; the text of a PDF page is exposed as readable nodes, and in one node the Arabic words come in visual (reversed) order, which may be the test file's own encoding. These are to be checked with TalkBack in P11-T6. TalkBack was switched on once by me for a few minutes on 2026-12-10 and was found switched off afterwards (I did not touch it after your order to stop).

*Not tested.* Frame rate or jank (`gfxinfo` does not see Flutter's frames); the content and type of what Share hands over; a run on a 16 KB-page device; the APK signature; the viewer on a file outside the library (not possible by design); a protected file with a password containing non-ASCII characters; the text file called `.pdf`.

*Left on the phone.* In Download: `dxr_t_a_fifty_small.pdf`, `dxr_t_b_scan12.pdf`, `dxr_t_e_text_tr_ar.pdf` (test copies). In the library: `j_protected_known` (the protected test file; its password is `Zx9Qp-Lk4w`) and an export of the 3-page scan; the first-session files in `pdf_gate` are untouched. The clipboard holds "١٢".

**Verification record, P8-T4, PDF merge (2026-12-10).** Built in stages after your approvals of 2026-12-10 (D-42, ADR 0011). Tested on the TECNO CM5 (Android 16, 7.5 GB RAM) with `app-release.apk` (30,978,673 bytes, SHA-256 `d6954d77ffa6169332f0a964064e0da1d9d5b513c5e9966f3feba632bc0d4e35`). Nothing is committed. The measurement files, the generators of the test files and the compressed test report are in `docs/measurements/p8-t4/`.

*What was built.* The result is saved with `saveTo` (never `encodePdf`); before anything is opened the free space (`StatFs`) and the available memory (`ActivityManager.MemoryInfo`, minus the system threshold) are read through one Kotlin method channel and compared with 2 x S + 5 % + 50 MB and 2 x S + 150 MB (S: the sum of the input sizes); at most 20 files, no document twice; the password sheet of the viewer is shared; when a protected input was opened the person must agree that the result is unprotected before the pages are put together; the order of the selection in Files, drag and drop and Move up and Move down; the name "<first file> - Merged"; entries from Files and Tools (the Home shortcut waits for P8-T10). No dependency; the manifest and the permissions are unchanged (`CAMERA` only; `zipalign -P 16` passes).

*On the PC.* `dart format`: no change. `flutter analyze`: no issues. `flutter test`: **1,894 tests pass** (1,814 before P8-T4), 0 failed, 0 skipped; the JSON report is kept. `scan_viewer_test` was run 6 times in a row and 4 times in parallel: 10 of 10 green. In an earlier complete run two `l10n_parity_test` tests failed (a brand name in an ARB text, and placeholder names that are Latin letters in the Arabic file); both were fixed before the phone test.

*On the phone: passed.*
- **From Files, in the order of the selection.** C, A and B selected in that order opened the merge in that order; B was moved up twice; the 9 pages came out as B1 B2 C1 C2 C3 C4 A1 A2 A3 (the text of the pages, read in the viewer). The name followed the first file.
- **From Tools.** The list of PDFs opened at once; A and B, renamed `Tools_merged`: A1 A2 A3 B1 B2.
- **A protected input.** A wrong password was said and asked again; after the right one the question "the merged PDF will not be protected" came **before** anything was saved; Cancel kept nothing ("Nothing was saved"); Continue made a 6-page file (3 + 3) that opens with no password, pages in order. In the Logcat of the session (about 142,000 lines) both passwords appear only in the record of my own `adb` commands, in no line of the app.
- **A damaged input** (`f_damaged`): "f_damaged could not be read. It may be damaged." with Retry, no document made; the library kept its count.
- **12 + 50 + 200 pages (262 pages, 421 MB):** done, opens as "page 1 of 262" (the first page with content within 0.93 s), and page 262 opens. Times and memory below.
- **Cancel while assembling:** the screen returned at once, nothing was kept, disk and memory went back (below).
- **Resource refusals:** a 1.5 GiB test file with a small one was refused (needs about 3.1 GB, 2.7 GB available) and Merge was off; so was a list of 20 files of 1.2 GB (needs 2.5 GB, 2.4 GB available). The test file was made for this, copied into a separate folder of Download and deleted from there, after its path, size and hash were checked.
- **The limit of twenty:** the list stopped at 20 files, the picker took only what room was left, a message said so, and Add PDFs was off. From a Files selection Merge is not offered when the selection holds a scan that has no PDF (select all of the 34 PDFs did not offer it).
- **The originals are unchanged:** after all the merges, importing a copy of each input (the three big ones, the protected file, A, B and C) added no document, because the importer compares the bytes and found them identical; the library kept its 35 documents. The hashes of the files of `pdf_gate` equal the ones of the start of the session.
- **Languages:** the Turkish screens were used throughout; the Arabic screen was looked at (right-to-left: the arrow and the title at the right, the buttons and counters mirrored) and the language was put back to Turkish. English was not looked at on the phone (tests cover it). The Home shortcut still says it is not available, as decided.
- **Stability:** no crash, ANR or unhandled error in the session; Doxora's process was never killed.

*Measured on the phone (the big merge of 421 MB).* About 19 s (assembling with no percentage until about 16 s, then writing about 3 s). PSS from 227 MB to a **peak of 1,010 MB** (RSS 1,112), which is +783 MB, under the 952 MB the check asks for; the other big runs peaked at 1,015 and 1,019 MB. **After the merge the process went back to 230 MB at once** (about 25 minutes later, idle, 282 MB). Disk: +752 MB at the peak (temporary file and output), +402 MB afterwards, no temporary file left (that run only: the disk column of the third run is spoiled by other apps writing at the same time). **The system's low-memory killer killed four cached background processes** (`com.transsion.smartmessage`, `com.transsnet.store`, `com.facebook.appmanager`, `tech.palm.id`) at 23:32:21, in the second in which the memory of the second big merge began to rise (the log cannot show whether the merge was the cause); the first big merge and the cancelled one were followed by none; no visible or foreground app and no process of Doxora was killed. The details and the method are in `docs/measurements/p8-t4/README.md`.

*What this means (stated plainly).* **A big merge is not free of risk for the rest of the phone.** A 421 MB merge takes Doxora to about 1 GB of PSS for about fifteen seconds, and that can make the system close cached background apps, as it did once in three runs. The check refuses what the phone cannot give at that moment: on this phone, with the apps that were open, inputs above about 1.1 to 1.2 GB were refused. The headroom the check uses was 0.6 to 0.9 GB lower than `MemAvailable`, so it is the stricter of the two. The limits stay the initial limits of ADR 0011; they were measured on image-heavy files on one phone, and changing them needs a new record. No memory budget of section 12 is marked as met.

*The spike and the 190 ms.* The cancel figures of ADR 0011 (77 ms while encoding, 190 ms while delivering) were measured on the TECNO CM5 in the isolated spike app, not in Doxora. In Doxora a cancel while assembling was measured (the work stopped after about 4 s); a cancel while writing was **not** measured, because the press came after the work had ended. It was not repeated.

*Not tested.* A cancel while writing, in Doxora; a merge of 20 files carried out (the biggest list was refused for memory); a disk that fills during the merge; text-only PDFs; English on the phone; the refusal inside the tool itself on the phone (the screen stops the merge first; the tool's own check is covered by tests with fakes); the result in two independent viewers (P8-AC6, your test); TalkBack (deferred to P11-T6, D-43).

*Left on the phone.* In the library: `dxr_m_A`, `dxr_m_B`, `dxr_m_C` and the results `dxr_m_B - Merged`, `Tools_merged`, `j_protected_known - Merged`, `b_scan12 - Merged` and `b_scan12 - Merged (2)` (401 MB each). The 1.5 GiB test document was deleted in Files, which only moves it to the trash; **the app has no way to empty the trash yet, so its copy of about 1.5 GiB is probably still in the app's storage** (the free space fell by about 3 GiB in the session, which fits; the size of the app's data could not be read directly). It goes when the trash purge exists (Phase 10) or if you tell me another way. In Download: the three copies of the earlier task (`dxr_t_a_fifty_small.pdf`, `dxr_t_b_scan12.pdf`, `dxr_t_e_text_tr_ar.pdf`), untouched; the folder made for this task was emptied and removed. The language, the keyboard and TalkBack are as they were; the sources in `pdf_gate` are untouched.

---

### Phase 7: Image processing: crop, perspective, enhance

| | |
|---|---|
| Status | In progress: P7-T1 met by Phase A; P7-T2, P7-T3 and P7-T5 done and approved by you 2026-12-08; P7-T4 implemented and complete (memory target unresolved, not met); the order of the rest is P8-T1, P8-T2, then P7-T6 to P7-T8. **State 2026-12-28:** P7-T6, P7-T7, P7-T9 and P7-T10 are not built, P7-T8 is built in part, and the memory target is still not met. |
| Size | L |
| Depends on | Phase 6 |

**Objective.** A non-destructive edit pipeline that turns a captured photo into a clean, straight, readable page: perspective correction, crop, filters and page management, within the speed and memory budgets.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P7-T1 | Perspective transform at full resolution with output-size estimation, tested against synthetic pages with a known homography | **Already met by the Phase A engine (P6-T3a) and recorded as done on 2026-12-08.** The perspective transform at full resolution with the estimate of the real proportions, and the test over 30 synthetic angled views within the 2% limit of P7-AC1, were built and run in Phase A; nothing was rebuilt |
| P7-T2 | Crop editor: draggable corners, edge handles, loupe, thirds grid, auto-detect and full-page buttons; rotate from the editor, and Reset crop *(amended 2026-12-07, scanner scope E9)* | **Done and approved by you on 2026-12-08, after your own test on the TECNO CM5.** See the verification record below |
| P7-T3 | Filters (Original, Color, Grayscale, Black and white; decided in D-36) with a **preview before a filter or an adjustment is applied**, brightness, contrast, shadow removal; Magic Color as an **optional** filter that is never on by itself (D-36); a sharpness control (needs the designer's approval first); and reset of every adjustment to the capture *(amended 2026-12-07, scanner scope E9)* | **Done and approved by you on 2026-12-08, after your own test on the TECNO CM5** ("the filters and adjustments work well"). The plan and its six decisions were approved by you the same day. See the verification record below |
| P7-T4 | **The final render of a scan, with its cache** *(amended 2026-12-08)*. The interactive preview (built in P7-T3 and P7-T5) and the **final render at full resolution** of every page of a scan, in order, to JPEG files in `processed/` named after a fingerprint of the page's saved parameters. A page whose crop is the whole photo and whose look is Original is **not re-encoded**: its original JPEG bytes are reused, with the turn and the phone's orientation given to the PDF to apply. Atomic writes, one page at a time, progress, cancellation, no partial file, only changed pages rendered again; the memory of one page measured and brought down (the Phase A peak was 468 MB). No PDF and no export screen | **Implementation complete 2026-12-08, direction approved by you. The memory target is UNRESOLVED: the proposed 400 MB for a render was not met on the TECNO CM5 and the 50-page run of the new renderer on the phone was not completed.** A comparison of High and Standard with real measurements is planned for later. See the verification record below |
| P7-T5 | Page management: rotate 90 degrees, reorder (drag, plus a non-drag alternative), delete, add; replace a page (recapture it, or take another picture from the gallery) *(amended 2026-12-07, scanner scope E9)* | **Done and approved by you on 2026-12-08, after your own test on the TECNO CM5.** Order set by you: P7-T5, then P7-T4, P8-T1, P8-T2, then P7-T6 to P7-T8. Scope approved by you with seven decisions: Files opens the editor with its saved edits (the read-only viewer stays reachable); a Pages screen with drag reorder and a way without dragging, add pages, delete with Undo (deleting the last page soft-deletes the scan with Undo), replace by recapture (gallery replace waits for P6-T7), and a preview of the whole scan in its final order (a slice of P7-T8 brought forward); small derived thumbnails kept in `thumb/` See the verification record below |
| P7-T6 | Before and after comparison | Not built (2026-12-28) |
| P7-T7 | Undo and redo (20 steps) | Not built (2026-12-28) |
| P7-T8 | **Choose the pages to include** in the saved document *(amended 2026-12-08: the review and completion screen with its page pager and grid, the automatic file name, the preview of the whole document before saving and the save bar is built in P8-T2; the pager and the grid already exist from P7-T5)*. Kept here: a way to leave a page out of the document without deleting it, kept in the page records (D-35) | **Built in part (2026-12-28):** the pages are chosen for each export (P8-T2); the choice is not kept with the scan |
| P7-T9 | Quality harness: measure OCR accuracy before and after each filter on the Phase 4 corpus | Not built (2026-12-28) |
| P7-T10 | **Onboarding scene: Image Enhancement (E8).** A page straightens and a filter sweeps from shadowed to clean | Not built; deferred to after 1.0 with the other scenes (2026-12-13) |

**Technical implementation details.** The pipeline is a pure function of the original photo and a small parameter record: orientation, then perspective, then filter, then adjustments. Parameters are stored per page (Phase 5 schema); processed images are cached and regenerated, never edited in place. Images are decoded with down-sampling so a 12-megapixel photo never needs its full size in memory unless the final render demands it. EXIF orientation is applied once. Algorithms (illumination normalisation, adaptive thresholding, contrast-limited equalisation) are chosen against the Phase 4 corpus, with OCR accuracy as the objective quality measure, not appearance alone. Work runs off the UI thread. Output is JPEG at a fixed quality.

**Expected folders and files.** `mobile/lib/features/editor/{data,domain,presentation}/`; `mobile/lib/core/image/` (the `ImageProcessor` interface and its implementation per S1); the editing parameters in the Phase 5 schema; `mobile/test/editor/`.

**Dependencies.** Per decision S1 (OpenCV through `opencv_dart` or native). `image` 4.13.1 is a pure-Dart candidate for light tasks only. Approval required.

**Testing requirements.** Synthetic perspective tests with exact expected geometry; golden-image tests with a similarity tolerance; serialisation tests for the parameter record; hash checks that originals never change; performance tests on the reference device; the OCR quality harness; accessibility tests for the non-drag reorder.

**Acceptance criteria**

- P7-AC1: Over 30 synthetic perspective cases, the output aspect-ratio error is at most 2%.
- P7-AC2: A filter or adjustment preview updates within 150 ms at 1,600 px on the reference device (proposed).
- P7-AC3: The final render of a 12-megapixel page takes at most 2.5 s (proposed).
- P7-AC4: The SHA-256 of every original is unchanged after 100 edit operations (test).
- P7-AC5: Undo and redo restore the exact parameters for 20 steps (test).
- P7-AC6: With the Color and Black and white filters, character error rate is not worse than the original on any language of the Phase 4 corpus, and improves by at least 20% relative on its shadowed subset (proposed).
- P7-AC7: Editing a 20-page document stays under the calibrated memory budget (proposed 350 MB).
- P7-AC8: Reordering works without dragging (semantic actions) and the grid runs right to left in Arabic with page 1 at the right (test).
- P7-AC9: Reduced motion removes the before and after slide and the drag lift animation but keeps their state changes.
- P7-AC10: The Image Enhancement onboarding scene exists in English, Turkish and Arabic and meets P3-AC13, P3-AC14 and P3-AC15.
- P7-AC11: Opening, scrolling the thumbnails of, filtering one page of and reordering a 50-page document peaks under the calibrated editing budget (proposed 350 MB), and the thumbnail grid scrolls with at most 2% of frames over 16.6 ms in profile mode (scanner scope E9).
- P7-AC12: Reset crop and reset of every adjustment return a page to the parameters of its capture exactly, and the original is byte-for-byte unchanged (test; scanner scope E9).
- P7-AC13 *(added 2026-12-08)*: The final page matches the saved parameters exactly (the same recipe gives the same pixels as the preview's look), a page whose crop is the whole photo and whose look is Original carries its original JPEG bytes unchanged, a second render of an unchanged scan makes no new picture, a changed page is the only one made again, a cancelled render leaves no partial file and keeps the pages already made, the SHA-256 of every original is unchanged, and the peak memory of a render of a 50-page scan is measured on the reference device (tests and device run). **Status 2026-12-08: the tests are met; the memory clause is NOT met and not marked as passed:** the proposed 400 MB for a render was exceeded in the benchmark (464 to 541 MB for a turned page, with a process baseline of 270 to 430 MB) and the 50-page run on the phone was not completed; to be settled by the planned comparison of High and Standard (P8-AC20).

**Definition of Done.** Criteria met on the reference device; a before and after gallery of the corpus reviewed by you.

**Risks.** Memory pressure on large photos. Algorithm quality on difficult scans. OpenCV size in the final bundle. Time spent tuning appearance instead of OCR accuracy (mitigation: the OCR-based measure).

**Deliverables.** The edit pipeline, the editor UI, the quality harness and its results.

---

### Phase 8: PDF engine and tools (MVP)

| | |
|---|---|
| Status | **Closed 2026-12-13 for release 1.0 scope** (T1 to T8, T10 and T11 done; T9, T13 and T14 deferred to after 1.0; T12 moved to the final test; M3 not yet tagged, see the changelog). **State 2026-12-28:** the tools were checked again with the final build and passed (record in Phase 9). The 20 runs of P8-T12 were not made, and M3 is not tagged. |
| Size | L |
| Depends on | Phase 7 |
| Milestone | **M3, MVP internal alpha** |

**Objective.** Export and manage PDFs, closing the loop **scan, edit, PDF, library, share** for the first time, and make the PDF tools real.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P8-T1 | `PdfEngine` interface and **images to PDF with a small own writer (decision D-38)**: the JPEG of each page passed through without re-encoding, fit-to-image, A4 and Letter, margins, the quality of the final render, document title, the page rotation; written to a temporary file, checked, then renamed; progress and cancellation; no screen | **Implemented and approved by you 2026-12-08** (P8-AC6 pending your viewer test). See the verification record below |
| P8-T2 | **The completion and export experience** *(amended 2026-12-08)*. **Done in the editor (a new button) opens the completion screen; nothing is exported until a button is pressed, and the scan, its pages and its edits are never deleted or changed by an export.** The screen: the pages in their final order, a name field (it renames the document too, D-40), **Preview the complete document** (the pager of P7-T5), **Save as PDF** (into Doxora's storage, shown in Files, with an optional copy to the phone through the system file picker), **Share** (the PDF is made first, then the system share sheet), **Export as images** (every page at full quality, shared through the system share sheet), **Continue editing**. Real progress ("Page 12 of 50") with Cancel, errors with Retry. After a successful export: **Share and Return to Doxora**; **Open file** comes with the in-app viewer of P8-T3 (D-39: `open_filex` is not used and no Android manifest change is made for it). **Quality: High (200 dpi) is the default and Standard (150 dpi) is an option the person chooses; the quality is never lowered automatically (D-41).** In Arabic right to left, Turkish, English, light and dark | **Done and approved by you on 2026-12-09, after your own hands-on test on the TECNO CM5.** See the verification record below |
| P8-T3 | Import and preview PDFs | **Done and approved by you on 2026-12-10, after the device verification and the SHA-256 check.** TalkBack and accessibility testing deferred to Phase 11 (P11-T6, D-43). See the gate record and the verification record below |
| P8-T4 | Merge, with drag-to-order and entry from both Files and Tools | **Done and approved by you on 2026-12-11, after the tests on the TECNO CM5 (2026-12-10).** Plan and six decisions approved (D-42); `saveTo`, not `encodePdf` (ADR 0011, accepted). The measured memory limits and what was not tested are in the verification record below; a big merge is not free of risk for the other apps of the phone |
| P8-T5 | Split (ranges, every page) | **Done and approved by you on 2026-12-12, after your tests on the TECNO CM5; nothing is committed** |
| P8-T6 | Rotate pages *(scope set by you on 2026-12-12: rotation only; reordering moves to P8-T6b)*; rotation through the page's `/Rotate`, never drawn again; a new document each time | **Done 2026-12-12 (ADR 0013), tested on the PC and on the TECNO CM5 (record: `docs/measurements/p8-t6/device/README.md`); the result opened correctly in an independent PDF viewer in your own test; known limits: bookmarks, links, comments and metadata of the result were not read on the phone (accepted by you as not blocking; the PC spike covers them), nothing above 401 MB or 262 pages was tried, the password of a protected file is asked a second time; nothing is committed** |
| P8-T6b | Reorder pages *(split from P8-T6 by your decision of 2026-12-12)* | **Completed 2026-12-13, tested on the TECNO CM5 and accepted by you (record `docs/measurements/p8-t6b/device/README.md`).** A new document each time; the order of the result was read with an independent reader and matches the chosen order (12 pages, a Turkish/Arabic text file, a file with mixed sizes and rotations); the original is unchanged (SHA-256); cancel leaves nothing; a protected file is refused before anything is made. **Known limits:** the new file does not keep the bookmarks, page labels, form, title and author, language, tag structure or the destination of internal links (web links and notes are kept); the screen's note names the first three only; a text file can grow (up to 2.8 times in the test); memory at Save is about twice the file (603 MB for 208 MB); nothing above 208 MB was tried; no separate viewer app was used on this result; nothing is committed |
| P8-T7 | Extract and delete pages | **Completed 2026-12-13, tested on the TECNO CM5 and accepted by you (record `docs/measurements/p8-t7/device/README.md`).** A new document each time from the pages to keep; Extract (2, 5, 6) and Delete (4) of a 12-page file, Extract of a file with links, Delete in a Turkish/Arabic text file: the pages of the result were read with an independent reader and are the right ones; the original is unchanged (SHA-256 of five files); cancel leaves nothing; a protected file is refused before anything is made; a signed file asks first. **Known limits:** the new file does not keep the bookmarks, links to pages, page labels, forms, title and author, language or tag structure (web links and notes are kept); a text file can be larger than its source (66,927 to 124,620 bytes for 4 of 6 pages); **memory at the run is about 2.5 times the file: peak PSS 610 MB for a 208 MB file and about 1,012 MB for a 401 MB file; the guard asks for the file plus 150 MB of free memory and does not count the source kept open; nothing above 401 MB was tried;** no separate viewer app was used on the results; nothing is committed |
| P8-T8 | Compress (Light, Balanced, Strong) with an honest size estimate and "keep original" | **Completed 2026-12-13, tested on the TECNO CM5 (records `docs/measurements/p8-t8/README.md`, the spike, and `docs/measurements/p8-t8/device/README.md`).** The images drawn on the pages are written again as JPEG in the document itself (Light 220 dpi / quality 85, Balanced 150 / 70 the default, Strong 110 / 50) and saved as a new document; no page is turned into a picture; text, drawings, bookmarks, links, page labels, forms and metadata are kept (checked with an independent reader); the original is unchanged; the screen shows the size before and after and the saving (text scan: Balanced -54%, Strong -75%; a 200-page noisy scan of 208 MB: -24%). A file that does not get at least 5% smaller (no large image, images shared by pages, Light on a scan already at 220 dpi) is refused and nothing is made; a protected file is refused; a signed file asks first; a file above 250 MB is refused. **Known limits:** Light was not tried on a camera scan of 300 dpi or more; **memory about 2.7 times the file (peak PSS 553 MB for 208 MB) while the guard asks for twice the file plus 150 MB; nothing above 208 MB was compressed**; 98 s for 200 pages; no estimate of the size before the work (only before and after); a signed file with images, a protected file and images in forms were not tried; nothing is committed |
| P8-T9 | PDF to images | **Deferred to after release 1.0 by your decision of 2026-12-13** (feature B7 is a 1.0 extra, not MVP; nothing depends on it; the Tools tab shows no row for it) |
| P8-T10 | Tools tab: the registry now lists the implemented tools; progress, cancel and error recovery for all *(merged with P8-T11 by your decision of 2026-12-13; scope: organise the PDF tools interface and wire the tools that exist, no tool rebuilt)* | **Completed 2026-12-13, tested on the TECNO CM5 and accepted by you (record `docs/measurements/p8-t10/device/README.md`).** The Tools tab lists only the six tools that exist (Merge, Split, Rotate, Reorder, Extract or delete, Compress) and no row says "not available"; the Home shortcuts Merge, Split and Compress open the real tools and "All tools" goes to the Tools tab; the Home "Images to PDF" shortcut is gone. **"Images to PDF" is not available from Tools either: its row was a shell with no tool behind it (P6-T7 is not built), so nothing that worked was lost.** Progress, cancel and error recovery are the shared ones of the six tools; nothing was rebuilt, no dependency, no permission. 2,308 tests pass, analyze and format clean; Release APK `299563e6…1fa` (hash on the phone equals the build); device: install, Home, the three shortcuts, All tools, the six rows and Back, the other tabs and Settings all passed; logcat: 0 FATAL, 0 ANR. Known and untouched: the Home recent documents are sample data and its "See all" still says not available (document manager step); nothing is committed |
| P8-T11 | Behaviour for password-protected PDFs (D-20) | **Completed 2026-12-13, merged into P8-T10 (policy reviewed in the code and accepted by you; table in `docs/measurements/p8-t10/device/README.md`).** Nothing was built: viewer asks for the password and never stores it; Merge and Split ask and need your agreement that the result is not protected; Rotate asks, keeps the protection and refuses an unprotected result; Reorder, Extract or delete and Compress refuse a protected file before making anything. Not tested on the phone in this task (the earlier tasks did, per tool); Compress was never tried with a protected result because it refuses |
| P8-T12 | End-to-end MVP script and test run | **Deferred to the final test (your decision of 2026-12-13); not a stand-alone task.** No PDF tool depends on it: each tool has its tests and its device tests (page order, originals by SHA-256, cancel, big files). What it adds is the 20 consecutive scan-to-share runs of P8-AC9, which test the scan, export and share loop; they go into the final full test (and P11-T1) after Phase 9 |
| P8-T13 | **[Deferred by your decision of 2026-12-13; note: with a personal account (D-05 is still open) the closed test of 12 testers for 14 days is needed before production access, so release 1.0 on Play waits for it]** Create the Play Console app with internal and closed testing tracks; recruit testers and open the closed test as soon as a build is installable, which starts the 14-day clock if D-05 requires it (see section 16) | **Deferred to after release 1.0** |
| P8-T14 | **Onboarding scene: PDF Tools (E8).** Pages merge, split and shrink into one PDF | **Deferred to after release 1.0 by your decision of 2026-12-13**, with the other onboarding scenes |

**Technical implementation details.** Each operation takes input files, writes to a temporary file in app-private cache, validates by re-opening, then renames into place, so a cancelled or failed operation never leaves a partial result. Operations stream pages rather than loading whole documents. Work runs off the UI thread with a progress stream and a cancellation token; progress is determinate wherever pages can be counted. Compression re-encodes the page images to the target resolution and quality; scanned PDFs are dominated by images, so this is where the size is. Libraries and licences follow decision S3; incompatible licences (commercial, AGPL) are excluded. Any native PDF library needs shrinker rules and 16 KB-aligned binaries.

**Expected folders and files.** `mobile/lib/core/pdf/` (interface and implementation); `mobile/lib/features/pdf_tools/{data,domain,presentation}/`; updates in `features/documents/`; `mobile/test/pdf/` with fixture PDFs; Android native code only if decision S3 requires it.

**Dependencies.** Per decision S3. Candidates (verified 2026-12-03): `pdf` 3.13.1, `printing` 5.15.1, `pdfrx` 3.2.0 (requires Dart 3.14, which the project has). Approval required.

**Testing requirements.** A unit test per operation on the fixture corpus with page-count and content parity checks; a second, independent validator for output files; memory and time tests on the reference device; flow tests with cancellation at several points; an automated tap-count test; the 20-run MVP script.

**Acceptance criteria**

- P8-AC1: Merging three PDFs totalling 60 pages takes at most 5 s on the reference device (proposed).
- P8-AC2: Split, extract, rotate and reorder produce correct page counts and visually identical page content on the 12-file corpus.
- P8-AC3: Balanced compression reduces a 12-page scan by at least 50% and stays legible at 150 dpi (proposed; reviewed with a checklist).
- P8-AC4: A 200-page merge stays under 300 MB of memory (proposed).
- P8-AC5: Every tool flow can be cancelled within 1 s and leaves no partial file (test). **Status 2026-12-09: met for the export flow under decision 4: the screen returns at once and no partial file is ever left (tests); the page being made finishes first, up to about 1.5 s on the phone. Not yet shown for the tools of P8-T5 and later. Status 2026-12-10 for the merge (P8-T4): the screen returns at once; after a cancel while assembling, the work in the background stopped after about 4 s and left no file and no record (measured on the phone); a cancel while writing was not measured in Doxora (the isolated spike measured 190 ms).**
- P8-AC6: Every produced PDF opens correctly in at least two independent viewers. **Status 2026-12-09: the synthetic sample (`p8t1_fifty.pdf`, 50 pages, rotations, Turkish and Arabic title) opened correctly in two independent PDF viewers on the TECNO CM5 (your test). Not yet met for a PDF exported by Doxora from real scans: pending until P8-T2 produces one.**
- P8-AC7: Page order, arrows and layout are correct in right-to-left (goldens).
- P8-AC8 *(amended 2026-12-08)*: A single-page scan to saved PDF takes exactly **five** interactions: Scan, shutter, Done (the scanner, which opens the editor), Done (the editor, which opens the completion screen), Save as PDF (automated test). **Status 2026-12-09: PASSED: an automated test goes Scan, shutter, Done, Done, Save as PDF in five interactions and finds the PDF.**
- P8-AC9: 20 consecutive scripted runs (scan three pages, edit, PDF, library, share) finish with 0 failures. **Status 2026-12-13: moved to the final full test (P8-T12 deferred); not run.**
- P8-AC10: No new manifest permission beyond `CAMERA`. **Status 2026-12-09: holds after P8-T2: the manifest and `pubspec.yaml` are unchanged. To be checked again at the end of the phase and after any dependency of P8-T3. Checked again on 2026-12-10 on the release APK of P8-T3: the only permission is `CAMERA` (plus the app's own non-exported receiver permission), there is no `INTERNET`, and the activities are `MainActivity` (the only intent filter is `MAIN`) and the non-exported `url_launcher` `WebViewActivity`. Checked again for P8-T4 on its release APK (2026-12-10): `CAMERA` only again, `zipalign -P 16` passes, the manifest and `pubspec.yaml` are not changed by P8-T4; one Kotlin method channel was added to `MainActivity.kt`.**
- P8-AC11: An internal testing build installs from Google Play on the reference device. **Status 2026-12-13: deferred with P8-T13 (after release 1.0).**
- P8-AC12: The PDF Tools onboarding scene exists in English, Turkish and Arabic and meets P3-AC13, P3-AC14 and P3-AC15.
- P8-AC13: Saving a 50-page scan as one PDF peaks under the calibrated PDF budget (proposed 300 MB); a page that was not edited carries its original JPEG bytes unchanged in the PDF; the PDF opens in two independent viewers (test and device run; scanner scope E9). **Status 2026-12-09: NOT passed: the memory of a 50-page save is not measured on the phone, and no PDF exported by Doxora is recorded as opened in two viewers.**
- P8-AC14: Exporting 3 chosen pages of a 10-page scan as images writes exactly those 3, in order, as full-resolution files, and nothing else (test; scanner scope E9). **Status 2026-12-09: PASSED: a test exports 3 chosen pages of a 10-page scan, in order, as JPEG files, and nothing else; your device test approved the behaviour.**
- P8-AC15 *(added 2026-12-08)*: **Nothing is exported by itself:** after the scanner's Done and the editor's Done, no PDF and no image file exists until Save as PDF, Share or Export as images is pressed (test). **Status 2026-12-09: PASSED: a test checks that no PDF and nothing in `exports/` exists until a button is pressed.**
- P8-AC16 *(added 2026-12-08)*: **An export changes nothing of the scan:** after Save as PDF, Share or Export as images, the SHA-256 of every original, every page's saved settings and their order, and the document's pages are the same (test). **Status 2026-12-09: PASSED: tests compare the SHA-256 of every original, every page's settings and their order before and after each kind of export, and after a cancel or a failure.**
- P8-AC17 *(added 2026-12-08)*: **Progress and errors:** an export shows determinate progress and a Cancel that stops it after the page being made and leaves no partial file; a failure (no space, a page that cannot be made) says what happened and offers Retry; the result offers Share and Return to Doxora, and Open file once the in-app viewer of P8-T3 exists (tests). **Status 2026-12-09: PASSED for the export (tests: progress, Cancel, each error with Retry, the result with Share and Return). "Open file" now opens the in-app viewer: verified on the TECNO CM5 on 2026-12-10 (P8-T3).**
- P8-AC18 *(added 2026-12-08)*: The completion screen and the result hold in English, Turkish and Arabic right to left, in light and dark, on a 320 dp screen and at double text size (tests). **Status 2026-12-09: PASSED (tests): English, Turkish and Arabic right to left, light and dark, 320 dp at double text, in every state; your device test approved the screens.**
- P8-AC19 *(added 2026-12-08)*: The name field refuses an empty name and the characters a file cannot have, keeps the name within a length that works on the phone, and the name chosen is the name of the document in Files and of the file (test). **Status 2026-12-09: PASSED (tests): the name field refuses an empty name and the characters a file cannot have, limits the length, and the name is that of the document and the files.**
- P8-AC20 *(added 2026-12-08)*: **High and Standard are compared on the reference device** for a scan of 50 pages: time, the process's memory before and at its peak, and the size of the PDF, with actual measurements, and the proposed budgets (400 MB for a render, 300 MB for a PDF, 350 MB for editing) are stated met or not met for each (device run). **Not yet done; no memory acceptance criterion is marked as passed.**

**Definition of Done.** Criteria met; the MVP demonstrated to you on the device; M3 tagged.

**Risks.** A library that cannot manipulate existing PDFs (mitigation: spike S3). Memory on large documents. Licence mistakes (mitigation: audited per package). Play account type (D-05) decides whether the 14-day closed test is required.

**Deliverables.** PDF engine, the six core tools, export and share, the MVP, a Play internal track.

---

### Phase 9: On-device OCR and multilingual search

| | |
|---|---|
| Status | **Built in part, measured, and tested on the phone (2026-12-14 and 2026-12-28).** The work on quality and layout (P9B) was built on 2026-12-18, corrected and measured on real pages on 2026-12-27, tested on the phone on 2026-12-28, and saved in commit `eb8923a`. No approval of the phase is recorded. Not built: searchable PDF, language packs, marks on uncertain words, the onboarding scene |
| Size | XL |
| Depends on | Phase 8 |

**Objective.** Read Arabic, Turkish and English documents on the device, show, copy and export the text, search inside documents, and create searchable PDFs, all offline.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P9-T1 | `OcrEngine` interface and the engine chosen in Phase 4, in a worker with progress and cancel | Done: `OcrEngine`, Tesseract through `OcrChannel.kt`, one worker thread, progress per page, cancel (see limits) |
| P9-T2 | Language packs: bundled, delivered on demand through Play, or downloaded by the user (D-14), plus management UI | Done in part: the three languages are bundled (record 0014); no install, remove or size screen |
| P9-T3 | OCR preprocessing built on the Phase 7 pipeline | Done in part: pages are drawn at about 200 dpi and made grey; uneven light is flattened (P9). **P9B (2026-12-18, measured on the computer):** the engine is now told the resolution (200 dpi) and its row-noise filter, which dropped whole lines of Arabic pages, is off; the foot of each page is read a second time. Explicit deskew, contrast and denoise of the picture were **not** added: no measured gain (record 0017) |
| P9-T4 | OCR workspace: text and page tabs, language chips, per-paragraph direction, low-confidence marks and correction | Done in part: text screen by page, language chips, direction of each paragraph. **P9B:** the page is shown **organised** (headings, paragraphs, lists, tables, header, footer and page number apart) or **original**, with a switch, and its text can be **corrected by hand** and restored; **no** low-confidence marks |
| P9-T4b | **Extract text from the Tools tab** (added 2026-12-14 with your approval; it completes the entry point of P9-T4 and the rule of P3-T5 that a built tool has its row) | **Done 2026-12-14 and tested on the TECNO CM5** (the record is under the Phase 9 verification records); waiting for your review |
| P9-T5 | Copy, share and export as a text file | Done: copy a page (as shown) or all; share the **organised** text as a `.txt` file (header, footer and page number left out) or the **original** text as a `.txt` file; a file of several pages starts each page with a `--- Page N ---` line, so the text keeps its link to its page |
| P9-T6 | Persist text, boxes, confidence and language per page | Done in part: text, language and mean confidence per page in `ocr_pages`. **P9B (database 4):** also the layout of the words (their boxes, from which the organised text is worked out) and the person's correction, each in its own nullable column; the text as read is never changed. Per-word confidence is in the layout |
| P9-T7 | Full-text index and search API with Arabic and Turkish normalisation | Done in part: folding of Arabic and Turkish, search of every word in the stored text (SQL `contains`, not FTS5) |
| P9-T8 | Find within recognised text, with marker highlights | Done: find in the text with marks, next and previous, across pages; the Files list finds words inside documents |
| P9-T9 | Searchable PDF: invisible text layer with correct right-to-left ordering (last, hardest) | Not built (outside the Phase 9 package you set) |
| P9-T10 | Batch OCR for whole documents and re-OCR after edits | Done in part: whole documents of many pages; "read again" is manual, not triggered by edits |
| P9-T11 | Automate the accuracy harness as regression tests on the frozen corpus | Done in part: `tool/ocr_check.dart` measures CER, time, memory, cancel and search on the phone; not an automated regression test |
| P9-T12 | **Onboarding scene: OCR (E8).** Text appears in Arabic, Turkish and English with the right direction, offline | Not built (outside the Phase 9 package you set) |

**Technical implementation details.** The interface returns words with boxes, confidence and direction, so a remote engine can be added later without touching screens. Each paragraph takes its direction from its own text; interface language never decides how text is read, and OCR language is chosen independently. Search normalisation: Unicode normalisation, removal of Arabic diacritics and tatweel, unification of alef and yeh variants, locale-aware Turkish `İ`/`ı` folding. Latin runs inside Arabic are isolated for display. Searchable PDF places text at the recognised positions; ordering is verified by copy-paste in independent viewers. No network is used: version 1.0 has no `INTERNET` permission.

**Expected folders and files.** `mobile/lib/core/ocr/`; `mobile/lib/features/ocr/{data,domain,presentation}/`; `mobile/lib/core/search/`; language-pack assets or an Android asset-pack module if D-14 chooses Play delivery; database migration for text and the index; `mobile/test/ocr/` and a frozen test corpus kept outside the repository.

**Dependencies.** Per decision S2 (Tesseract-based, ONNX-based or other). Candidate packages verified 2026-12-03 are listed in section 14. Approval required for each.

**Testing requirements.** Character-error-rate and word-error-rate regression tests on the frozen corpus; unit tables for Arabic and Turkish normalisation; a 3 x 3 matrix of interface language against OCR language; searchable PDF copy-paste checks in three viewers; release-manifest check; device timing and memory.

**Acceptance criteria**

- P9-AC1: Thresholds from the Phase 4 record are met on the frozen corpus. Proposed: clean printed Arabic at most 5% character error, noisy Arabic at most 12%, Turkish at most 3% with at least 99% accuracy on the characters İ ı ğ ş ç ö ü, English at most 2%.
- P9-AC2: Recognition takes at most 6 s per A4 page at 200 dpi on the reference device (proposed).
- P9-AC3: Peak memory during OCR stays under 300 MB (proposed).
- P9-AC4: All nine combinations of interface language and OCR language work and render with the right direction.
- P9-AC5: A searchable PDF copies Arabic text in the correct order in three independent viewers.
- P9-AC6: A 30-query set with diacritic and case variants reaches at least 95% recall across the three scripts.
- P9-AC7: The release manifest has no `INTERNET` permission (checked with the Android packaging tools).
- P9-AC8: Installing and removing a language pack works and shows its size.
- P9-AC9: OCR can be cancelled within 1 s and leaves no partial data.
- P9-AC10: Words below the confidence threshold are marked and can be corrected; corrections persist and are re-indexed.
- P9-AC11: The gate G-OCR decision is implemented as recorded.
- P9-AC12: The OCR onboarding scene exists in English, Turkish and Arabic and meets P3-AC13, P3-AC14 and P3-AC15.

**State of the criteria (2026-12-28).** From the records below; nothing was measured again for this list.

| Criterion | State |
|---|---|
| P9-AC1 | Generated pages, on the computer (P9B): met on clean pages (Arabic 4.3 %, Turkish 0.0 %, English 0.2 %); Arabic simulated photographs miss it (13.0 %). Real pages: not met as a whole. On the phone modern Arabic print had 1.8 to 2.8 %, older Arabic print 7 to 28 % |
| P9-AC2 | Met by the Turkish and English pages tested (2.8 to 5.8 s). Not met by dense Arabic pages (up to 15.8 s) |
| P9-AC3 | Not met: at most 542 MB |
| P9-AC4 | Not tested as a complete set |
| P9-AC5, P9-AC8, P9-AC12 | Not built |
| P9-AC6 | 35 of 36 queries (97 %) on 2026-12-14 |
| P9-AC7 | Met until 2026-12-14. No longer true: the Document Assistant needs the `INTERNET` permission |
| P9-AC9 | The screen returns at once and nothing partial is kept; the page being read finishes in the background (2026-12-14) |
| P9-AC10 | In part: corrections are kept and searched; uncertain words are not marked |
| P9-AC11 | Done: Arabic is a labelled beta on the phone (record 0014) |

**Definition of Done.** Criteria met; the accuracy table published in the task report; you reviewed Arabic output on real pages.

**Risks.** Arabic accuracy (the largest product risk). Engine and model size. Per-page time on a mid-range phone. Searchable PDF complexity with right-to-left text. Native library alignment and size.

**Deliverables.** The OCR engine, workspace, search, searchable PDF and the regression harness.

**Verification record, Phase 9 (2026-12-14, TECNO CM5, release build `com.doxora.app` 1.0.0, arm64).** Nothing is committed. `dart format` clean, `flutter analyze` no issues, 2,338 tests pass (35 new for OCR, the text store, the migration 1 to 3 and 2 to 3, the search and the screen). Added: `tesseract4android` 4.9.0 as a vendored AAR with its SHA-256 (record 0014); no Dart dependency; no new permission (`aapt2`: only `CAMERA`, **no `INTERNET`**). The release APK is 68.3 MB (31.6 MB before): models 21 MB, native libraries 7.5 MB for arm64 plus about 5 to 7 MB of other ABIs from the AAR.

*Device check with the production code* (`tool/ocr_check.dart`, results in `docs/measurements/p9-ocr/ocr_check_results.txt`; 12 generated pages, each clean and 11 as phone photos, the same corpus as the spike):

| Measure | Result |
|---|---|
| Arabic clean, CER (languages Arabic + English) | 5.5, 3.8, 8.4, 3.8 % (mean 5.4 %). Not at the proposed 5 % on every page |
| Arabic photo, CER | 66.8, 6.9, 12.4, 22.1 % (median 17 %). The 66.8 % page is the calligraphic Traditional Arabic one. Above the proposed 12 % |
| Turkish, CER | 0.0 to 0.4 % clean and 0.0 to 0.6 % photo (meets 3 %); the letters İ ı ğ ş ç ö ü are not counted separately in this check |
| English, CER | 0.0 % clean and photo (meets 2 %) |
| Mixed (Turkish with Arabic; Arabic with Latin and numbers) | 2.0 % and 9.4 % |
| Time per A4 page at about 200 dpi (read, without drawing) | Turkish and English 0.5 to 1.3 s; Arabic 3.0 to 6.3 s. Only the densest Arabic page is above the proposed 6 s |
| 12-page PDF drawn by PDFium and read | 27.2 s in all (2.3 s a page); drawing a page 104 to 136 ms |
| Memory | Peak RSS of the process 393 MB (about 155 MB of it is the app before any reading); PSS 305 MB sampled during the PDF read in the real app. Above the proposed 300 MB for the process |
| Cancel | The answer came 4.6 s after the request on a dense Arabic page: **not within the 1 s of P9-AC9**. In the real app, from "Cancel" on page 3 to the setup screen took about 8 s. Nothing was kept |
| Search | 35 of 36 queries (three spellings: as written, in capitals, folded) found the right document (97 %); 26 ms for the 36. The one miss was a word that Tesseract read wrongly |

*In the real app* (release build; the interface was also switched to Arabic and English and put back to Turkish): the "Extract text" action, the languages and the Arabic note, the reading with progress, Arabic, Turkish and English images, a photographed Arabic page, a 12-page PDF, mixed text with a URL, numbers, a code and a date, copy of all text (checked by pasting it), the text file share sheet (it opened; the file itself was not inspected), the find with marks (including a query without the hamza finding a word with it, and `KAYIT` finding `Kayıt`), the content search in the Files list with page and snippet, the tap on a result opening the text at that page, and the text still there after the app was stopped and opened again. The direction of each paragraph followed its own letters in all three interface languages (Arabic and Latin runs inside Arabic in the right order). No crash and no ANR for `com.doxora.app` in the logs of the whole run.

*Problems and limits found* (not fixed; nothing was changed after the review of the plan):
1. ~~**Cancel is slow**~~ (closed for the screen in the update below): Tesseract's `stop()` ends a page only when the page is done; the screen now returns at once and a new read waits behind that page. It never left partial data.
2. **Arabic accuracy**: Arabic is above the proposed thresholds on photos. Arabic with English (the first suggestion for an Arabic interface) sometimes turns Arabic words into Latin letters (`فيما` read as `Lad`, a line read as `LS ALIS`); with all three languages it was worse on page 1 of the PDF. Digits and Latin runs inside Arabic can change: `REQ-2026-00481` was read `456-2026-00481`, `7A4K-92QX` was read `7A4K-920X`. The labelled beta note is in the screen; the pages are generated, not your real ones.
3. Peak memory and the densest Arabic page time are above the proposed 300 MB and 6 s.
4. The APK carries `armeabi-v7a` and `x86_64` libraries of Tesseract that an arm64 phone does not use.
5. Not built: searchable PDF (P9-T9), language-pack screen (P9-AC8), low-confidence marks and correction (P9-AC10), the OCR onboarding scene (P9-T12/AC12), automatic re-read after edits, and a regression test of accuracy on the frozen corpus (the check is run by hand).
6. The test documents I imported (six: `ar1`, `ar4_photo`, `tr2`, `en1`, `mx2`, `corpus12`) are in your Files list; the files I pushed to the phone were removed.

**Record, P9B, OCR quality and document layout (2026-12-18).** Nothing is committed. No dependency added, no permission added, no cloud or AI service; everything stays offline. Decision record 0017. Measurements and examples: `docs/measurements/p9b-ocr-layout/` (README, `examples.md`, `errors.md`, raw outputs).

*Audit first (before any change).* The audit of the roadmap, the Tesseract integration (`OcrChannel.kt`, `TesseractEngine`), the multi-page read, the text screen, the stored text and the earlier measurements found: the engine was given no resolution (it assumed 70 dpi); the app kept only flat text (no word positions, so no structure and no correction); nothing told headings, lists, tables or columns apart; the earlier accuracy figures (P9) were of single generated pages, mostly clean, with no structure measured. The software tests of Phase 9 passed while the doctor still saw text that was found but not organised, which is why this phase measured accuracy instead of trusting the tests.

*What was measured* (on the computer, same Tesseract and the app's own language files, a generated 13-page corpus with exact truth and a phone-photo variant of each page; the limits of such a test are stated in the README of the measurements): mean character error, raw text of the engine before against organised text now: **all pages 14.5 % -> 2.7 %; Arabic (8 pages) 23.2 % -> 4.3 %; Turkish 0.5 % -> 0.0 %; English 0.8 % -> 0.2 %.** On the phone-photo variants: **13.7 % -> 8.4 %; Arabic 19.8 % -> 13.0 %; Turkish 8.2 % -> 1.5 %; English 1.1 % -> 0.9 %.** What caused the gain: the resolution given to the engine (14.5 -> 11.3 %), the engine's row-noise filter dropping whole Arabic lines (11.3 -> 6.9 %), the order of mixed Arabic and Latin lines, and the reading order and structure analysis (6.9 -> 2.7 %). Structure of the organised text on the clean pages: recall / precision: headings 97 % / 91 %, paragraphs 97 % / 80 %, lists 100 % / 100 %, tables 100 % / 100 % (97 of 100 cells right), headers 100 %, footers 88 %, page numbers 100 % (13 of 13, after the foot strip; 8 of 13 without it). Dropped after measuring: preserving inter-word spaces, page modes 4, 6, 11 and 12 for the whole page, Otsu and Sauvola thresholding of the engine, any filter of the picture (record 0017).

*What was built.* `core/ocr/hocr_parser.dart`, `ocr_layout.dart`, `layout_analyzer.dart`, `margin_pass.dart`, `script.dart` (pure Dart); `OcrChannel.kt` (`layout` mode: resolution, noise filter, hOCR, foot strip; the measurement mode is unchanged); `OcrPageResult.layout`; database **4** (two nullable columns, additive migration, `drift_schemas/drift_schema_v4.json`); `OcrPage.layout` and `.editedText`, `saveEditedText`; the controller (organised or original, correction, restore, organised and original text for copy and the text file); `OrganisedPageView` and `OcrEditScreen`; 17 strings in Arabic, Turkish and English.

*Tests.* Format clean, analyze no issues, **2,623 tests passed on the last complete run of the whole suite.** Two small edits came after it (a note on blank pages, and the `--- Page N ---` line in files of several pages); after them the OCR folder (114 tests) passes, and the whole-suite run that should follow was **stopped by the system for low memory and has not been repeated**. The Release APK `delivery/Doxora-1.0.0.apk` (SHA-256 `050df123…588f032186`, built with the Kotlin change) was made **before** those two edits and must be rebuilt before the device test. New or changed for this phase: 37 tests of the parser and the analyzer (13 of them new here: mixed Arabic and Latin order, phone-number groups, bullets read as signs, decimal numbers that are not list items, sub-headings, jumpy Arabic sizes, the foot strip), 18 on the stored layout, correction, controller and screen (including all three interface languages), the migration of version 3 files with text to version 4 (text kept, columns empty, correction works) and of versions 1 and 2 to 4, and the engine arguments (the measurement call is unchanged). A passing test is not accuracy evidence: the accuracy figures above come from the measurements, not from the tests.

*Limits (measured).* Arabic on tilted, shadowed photographs stays weak (13 % on the study set; one finance-table page 42 %), and the Arabic model still turns some words into Latin letters; page numbers on photos are found on 6 of 13 pages; paragraph precision is 80 % on clean pages and 50 % on photos (a paragraph is sometimes split, never a word lost); the 3-page school guide scores 76 to 81 % of block pairs in the right order (partly the measure); the corpus is generated and does not cover handwriting, stamps, crumpled paper or real mobile photographs; the time the second reading adds on the phone is **not measured yet**; searchable PDF (P9-T9), low-confidence marks and a language-pack screen are still not built. Reading a document again replaces its pages **including a correction**.

*Device test.* **Not done yet:** it needs the phone to be available (not asked for in this session). To do on the TECNO CM5 with Arabic, Turkish and English pages, a multi-page PDF, a table and columns: the organised view, the switch, a correction and its restore, the share of both text files, the time per page with the second reading, and the old documents that were read before database 4 (they must still show their text, with the note).

**Record, final stage, OCR on real pages and application check (2026-12-27).** Nothing is committed. No dependency, permission or database change. Report: `docs/measurements/p9b-ocr-layout/real/README.md`; decisions: record 0017, "Added later".

*OCR, measured on this computer on 22 real printed pages* (organised text, characters wrong, code of 2026-12-18 -> now, the same engine readings): **all 11.2 % -> 9.9 %; the 8 held-out pages 11.9 % -> 9.8 %; old Arabic print 23.4 % -> 20.9 %; Turkish 5.2 % and English 2.2 %, unchanged.** Simulated photos of the same pages: **14.8 % -> 11.4 %.** Headings found 4 -> 15 of 31, paragraphs 59 -> 82 of 141. The generated corpus, a separate and easier set: 2.1 % -> 1.8 % clean, 6.7 % -> 6.3 % photos.

*Faults found and corrected:* the two Arabic readings were matched by place and mixed neighbouring rows; very long PDF pages could not be read at all and small ones read badly; paragraphs, centred titles, side print and marks at the edge of a photograph were put in the wrong order or kind; a table could lose a piece of a line; running Arabic text was shown as headings; the search and the assistant used the uncorrected text; reading again replaced a correction without asking; **the assistant stopped answering after 15 questions** (the app sent more earlier turns than the service accepts; also long titles and answers); chips and the Organised/Original switch cut off large Arabic text; the message about a long document was wrong for one page and for 2 to 10 pages in Arabic.

*Checked without the phone:* ten screens drawn in English, Turkish and Arabic, light and dark, and at twice the text size on a 320 x 568 screen (no overflow); the app's own client against the real FastAPI service on this computer with a stand-in for Gemini (every answer and error state).

*Final checks:* format clean, analyze no issues, **2,675 tests passed** (whole suite), backend 37 tests passed (ruff is not installed, so not run). Release APK `delivery/Doxora-1.0.0.apk`, SHA-256 `5f9ee92d4807f1e65d6e5ec7c1d37f2174193b754eb9d3c3a338a47f36a3adbe`, arm64 phones, permissions CAMERA and INTERNET only, no key and no access code inside (the code is typed once on the phone), signed with the debug key.

*Limits:* old Arabic print, real tables (1 of 8 rebuilt) and typewritten pages stay weak; no real phone photograph was measured; time, memory and the native part on the phone were not tested at this stage (measured on 2026-12-28, next record).

**Record, device test of the final build on the TECNO CM5 (2026-12-28).** No code was changed. APK `5f9ee92d…36a3adbe`, the same hash on the phone. Report, with what was seen and what was only reported: `docs/measurements/final-device-2026-12-28/README.md`.

*Passed:* installation over the earlier build with all 83 documents kept; OCR, wrong characters on the phone: modern Arabic 1.8 to 2.8 %, Turkish 1.1 to 2.0 %, English 0.3 to 6.1 %, older Arabic print 7 to 28 %, 3 to 16 s a page, at most 542 MB; corrections kept in search, copy and after reopening; merge, split, rotate, reorder, extract, delete and compress, checked page by page; protected and damaged files explained; the assistant live through Render and Gemini: a summary and two questions answered correctly with the right pages. No crash.

*Not confirmed:* a scan saved with this build. It was reported as done, but `test_scan` is not in the library and Android's camera log shows no capture session by the app. The camera itself opens.

*Before the hand-in:* (1) that scan; (2) the source code is saved in a local commit since 2026-12-28 but is not on GitHub: the push needs approval; (3) keep `backend/.env` and the four older APKs out of the package. Two old local Git objects (copies of `backend/.env.example` that held the real Gemini key) were deleted on 2026-12-28. No secret is in any commit, on GitHub or in the final APK.

*Can wait:* numbers misread on clean pages ("10%" as "9610"; name it as a limit), the keyboard over the tab bar after Settings, the editor dropping changes on Cancel, pages longer than about three A4 sheets, the access code shown in plain text, English endings of new file names, the debug signing key.

*Not tested:* OCR on real camera photographs, most of the scanner's functions, sending a file to another app, use without a connection, TalkBack, another phone.

*Update (2026-12-28, later the same day):* the source code is on GitHub (next record). The saved scan is still not confirmed.

**Record, publication on GitHub and check of the source (2026-12-28).** No code was changed.

- *Publication:* commit `eb8923a518fa1c76738a8e78bdd1927b6c129db0` was pushed to `main` of the private repository. GitHub holds its 2,158 files. The push made Render deploy the unchanged server again; its health check answered afterwards.
- *Secrets:* all nine commits up to it, and the final APK, were searched for key patterns and for the real values of the server's settings: none found.
- *Rebuild:* an APK was built from a clean copy of the source. It holds the same 417 files as the final APK; five differ in content (the app code, one small library in three versions, the list of licences). The readable text in the app code differs only in the path of the build folder and numbers derived from it.
- *Tests from the clean copy:* app 2,674 of 2,675, server 37 of 37, `flutter analyze` and `dart format` clean. The failing test, "start while running does nothing" (`mobile/test/pdf_tools/tool_run_controller_test.dart`), sometimes looks before the tool has started. With a corrected check, in a temporary copy, the app ran the tool exactly once in six of six runs. The test is not corrected yet.

**Record, P9-T4b, Extract text in the Tools tab (2026-12-14).** Nothing is committed. No dependency, permission, database or OCR change; the existing `OcrEngine`, text screen, copy and share are reused.

*What was built:* a group "Recognize text" with the row "Extract text" (`Metin çıkar`) in the Tools tab (`tools_screen.dart`, wired in `app_shell.dart`); `pickAndOpenOcr` in `open_ocr.dart`, which lists the documents of the library that can be read (PDFs, pictures and scans; not a document in the trash, not Word, spreadsheet, presentation or text files), asks which one, and opens the text screen that exists; `showPdfPickerSheet` got an optional `emptyMessage` (its default is unchanged, so Merge, Split and the others behave as before); two new strings in three languages (the title of the list and the message "no documents to read yet"). The document and its file are only read; reading saves text in `ocr_pages` as before and never replaces the file.

*Tests:* format clean, analyze no issues, **2,394 tests pass** (the OCR folder 45), 14 of them new for this task (the row in three languages and its press; the list offers PDF, picture and scan and not Word, spreadsheet or trashed documents; the empty message and that nothing opens; closing the list opens nothing; a three-page PDF in Arabic, Turkish and English with the direction of each paragraph and page; a picture read and **all the text copied to the clipboard**; the file and the record unchanged after a read; a failure with Try again; a protected PDF explained; the cancel that returns at once and keeps nothing). One older test had to change: it said that "Extract text" is not in the Tools tab, which was true until now. Release APK 68,311,110 bytes, SHA-256 `99483ee2…179e101c5b`, merged manifest: `allowBackup=false`, only `CAMERA`, no `INTERNET`.

*Not done:* the test on the TECNO CM5 (a picture and a multi-page PDF through the Tools tab, the three languages, copy, share, cancel); nothing was installed. The text screen of a document opened from Tools has no "Open document" item (the Files screen adds it); that is a limit, not a defect of this task.
*Test on the TECNO CM5 (2026-12-14, release build `99483ee2…179e101c5b`, model TECNO CM5, Android 16, arm64; `adb install -r`, nothing uninstalled or cleared, first install date unchanged).* My own test files were imported (a Turkish picture, a 6-page PDF made of corpus pictures in the order Arabic, Turkish, English, Arabic, Turkish, English, and a `.txt` note); none of your documents was changed or deleted, and the only one of yours that the tool tried to read was a password-protected PDF, which it refused (see below).
- *The tool:* Tools tab, group "Metin tanıma", row "Metin çıkar", opens the list "Okunacak belgeyi seçin". The list had 73 documents (of 77): PDFs, pictures and the scan; **not** the `.txt` note, **not** the two documents in the trash.
- *Turkish picture:* read with Turkish + English in 3.3 s; İ ı ğ ş ç ö ü, the figures, "15.000" and the e-mail address are right; left to right. Copy all: "Metin kopyalandı"; pasted into the find field it gave the page text. Share as a text file: the system share sheet opened (not inspected, to keep your contacts off the log) and was closed.
- *English picture:* read again with English only in 2.9 s; "2,500.00" and the e-mail address right.
- *Arabic picture:* read with Arabic + English in 5.7 s; right-aligned, right to left, "2026", "15,000", "30,000", "24" right. The known errors of record 0014 are there (`فيما` read `Lad`, `LS ALIS`, `We`).
- *Six-page PDF, all three languages:* read in about 14 s (2.3 s a page); peak PSS sampled 306 MB. Page 1 (Arabic) right to left with the phone number "0212 555 01 23" in the right order and, as measured before with three languages at once, a few Latin words in place of Arabic ones (`arta`, `go`, `cole`, `YL`, `Boge`); page 2 (Turkish) left to right, clean, no Arabic or Latin mixing; page 3 English. The page buttons moved through "Sayfa 1 / 6" to "3 / 6".
- *Cancel:* in a re-read of the PDF, cancelled at page 3: the first screen dump after the tap, a second after it, already showed the earlier text (6 pages, not 3 new ones); a new read straight after finished all 6 pages in 14.5 s.
- *Unsupported and refused:* the `.txt` document is not offered. A password-protected PDF of yours (`j_protected_known`) was opened from the list: "Metni oku" said "Bu PDF parola ile korunuyor, bu yüzden metni okunamaz." (no crash, nothing saved, the file untouched).
- *Library and trash:* 77 documents (74 + my 3), 0 of your 74 original rows missing, the trash held the same two documents (the 1.5 GB one with 26 days, correct). My pushed folder in Downloads was removed; the three imported test documents and the re-read texts of `ar1` and `en1` stay in the library.
- *Logs:* crash buffer 0, no ANR, no Tesseract or OCR error line, no Dart error, no `dropbox` entry for `com.doxora.app`; PSS 267 MB at the end.
- *Limits:* a protected PDF can be read only by the tool's refusal (no password entry, by design); a damaged PDF could not be made on the phone because the importer refuses it; the share sheet content and the file it carries were not inspected. The Arabic accuracy is the limit of record 0014, not of this task.

**Update 2026-12-14 (evening): the cancel and the two language settings.** Two changes you approved, nothing else: (1) `OcrChannel.kt` answers a cancelled call at once and drops the late result, and `OcrController` ends its wait at once (`Future.any`); the page still being read is stopped by Tesseract on its own time, and a new read waits behind it in the same queue. (2) `tool/ocr_check.dart` got a mode that compares two language settings. Tests: `test/ocr` 31 pass (2 new: a slow engine that ignores the cancel, and a new read right after a cancel); format clean, analyze no issues, the related suites (368 tests) pass. New release APK, 68,311,094 bytes, SHA-256 `d28134be…c627192`, permissions unchanged (only `CAMERA`, no `INTERNET`).

*Cancel, on the TECNO CM5 (limit 1 above is closed for the screen, with one remaining cost):*
- Measurement tool, dense Arabic page, cancel after 0.3 s: the answer came **2 ms** after the request (it was 4,587 ms).
- Real app, 12-page PDF, cancel at page 4 and again at page 7: the first screen dump taken right after the tap (it takes about a second itself) already showed the earlier text screen, not the reading. The text saved before was still there with its 12 pages ("Page 1 / 12", same first lines); a cancel that left partial pages would have shown fewer.
- Real app, a document never read (157 MB, 200 pages): cancel at page 6 (about 3 % done) returned to the setup screen at once; leaving and opening the document again showed the setup screen again, so nothing was stored. Memory sampled during these pages: PSS up to 415 MB (a large file), 237 to 244 MB after the cancel.
- A new read after a cancel works: the 12-page PDF was read in full after two cancels (about 38 s including the polling), and the 200-page document was cancelled, restarted 0.4 s later, moved to page 2 and was cancelled again. The cost: a new read waits behind the page that was stopped, so it can start up to one page late (measurement tool: it began 5 ms after the answer and finished 7.9 s later, against about 3.4 s for the page alone; in the app the first progress showed 2.4 s after the restart).
- Crash and ANR: none for `com.doxora.app` in the whole run (crash buffer empty, no ANR lines, no dropbox entry).

*Arabic alone against Arabic + English* (`docs/measurements/p9-ocr/lang_compare_table.md`, all 23 pictures, same code and text). Mean over the Arabic pages:

| Arabic pages | CER, Arabic | CER, Arabic + English | Time, Arabic | Time, Arabic + English | Latin words not on the page (Arabic / + English) | Numbers, codes and Latin words read exactly (Arabic / + English) |
|---|---|---|---|---|---|---|
| Clean (4) | 7.2 % | **5.4 %** | **2.7 s** | 3.5 s | **0** / 21 | 17 of 26 / **25 of 26** |
| Photos (4) | 26.5 % | 27.1 % | **2.4 s** | 2.9 s | **0** / 31 | 12 of 26 / **21 of 26** |

Neither setting is better on every page: clean pages ar1 2.8 / 5.5 % and ar4 1.3 / 3.8 % are better with Arabic alone, ar2 9.6 / 3.8 % and ar3 15.2 / 8.4 % are better with English added; the photos 59.8 / 66.8, 10.2 / 6.9, 16.9 / 12.4 and 19.3 / 22.1 %. Arabic + English is about a third slower. On the mixed pages it is far better (mx2 9.4 % against 23.6 %; mx1, Turkish with Arabic, is outside both settings).

*What each setting does to the errors* (examples from the saved texts):
- **Arabic alone** never writes a Latin letter that is not on the page, but it loses what is not Arabic. `ar3`: `TR33`, `Bank`, `Mobile Banking` and the address `support@ornekbank.com.tr` were lost or became digits (`880/609 1105116`); `ar2`: both web and e-mail addresses were lost; `mx2`: `Windows`, `Support` and the URL were lost (the URL became `01.0 711105://001181.©800`); digit groups are moved (`555 01 23` read `2301555`, `555 01` read `01555`).
- **Arabic + English** reads the numbers, the addresses and the Latin words (25 of 26 against 17 on clean pages, 21 of 26 against 12 on photos), but it turns some Arabic words into Latin letters: `ar1` `فيما` read `Lad` (also `LS ALIS`, `We`, `ppl`), `ar4` `بالمؤجر،` read `cya pally` (10 such words on the page), `ar2` `الحي` read `zl`, `ar3` `فتح` read `cud`; it still misread `7A4K-92QX` as `7A4K-920X`, `REQ-2026-00481` as `456-2026-00481`, and lost `TR33`.
- Neither setting fixes the Arabic comma (`،` read `»` or `؛`) or a short title line that is dropped.

*What this means for the default (not changed, for your decision):* the figures do not show that one setting is more accurate; they show a trade. Arabic alone is cleaner for pages of pure Arabic text with no numbers, codes or addresses. Arabic + English is better when the page has any of them, which is common in contracts, bills and letters, at the price of some Arabic words becoming Latin letters and a third more time. The generated pages are not your real documents.

**Decision 2026-12-14 (yours): the language setting stays.** With an Arabic interface the first suggestion stays **Arabic + English**; **Arabic alone stays as a manual choice** for pure Arabic documents (the chip is not removed). Reasons: Arabic alone is better on some clean Arabic pages; Arabic + English is clearly better on mixed pages; real documents often have numbers, codes, links and Latin names. Turkish interface: Turkish + English; English interface: English; none of it changes. Recorded in [0014](decisions/0014-ocr-engine-tesseract.md) (decision 3). No code, setting or test was changed for it.


---

### Phase 10: Document manager completion and polish

| | |
|---|---|
| Status | **Built in part (state 2026-12-28).** P10-T4 is built and tested on the phone; parts of P10-T1, P10-T2, P10-T3, P10-T7 and P10-T10 came with earlier phases. The phase itself was not started as planned |
| Size | M |
| Depends on | Phase 9 |
| Milestone | **M4, beta** |

**Objective.** Finish the library: search by name and by content, filters, multi-select, trash, details, share formats, "Open with Doxora", storage control, and tablet layouts.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P10-T1 | Search UI for names and text, with snippets and a scope control | **Built in part:** one search over names and recognised text, with a snippet; no scope control |
| P10-T2 | Filters by type, date and source; sort | **Built in part:** by type, and six orders; not by date or source |
| P10-T3 | Multi-select actions: merge, share, delete | **Built** with P5-T6 and P8-T4 |
| P10-T4 | Trash, restore and the purge policy | **Done in its minimum form (2026-12-14), tested on the TECNO CM5; waiting for your review.** Trash screen (restore, delete for good with a confirmation, empty the trash), 30 days, safe deletion order. Record below |
| P10-T5 | Organising documents: folders or tags (D-19) | Not built (2026-12-28) |
| P10-T6 | Document details screen | Not built (2026-12-28) |
| P10-T7 | Share as PDF, images or text | **Built in part:** a scan as PDF or images (P8-T2), recognised text as a text file (P9-T5), other documents as their own file (P5-T7) |
| P10-T8 | "Open with Doxora" for PDFs and images, with safe handling of incoming content | Not built (2026-12-28) |
| P10-T9 | Storage usage and clean-up | Not built (2026-12-28) |
| P10-T10 | Android per-app language and tablet navigation rail, if not already done | **Built in part:** the navigation rail (P3-T2); not the per-app language |
| P10-T11 | **Onboarding scene: Document Library (E8).** Documents are found by name and by words inside them. With this scene all five feature scenes exist | Not built (2026-12-28) |

**Technical implementation details.** Search queries the Phase 9 index; filters compose in the repository layer. Incoming intents use content URIs only, read as streams and validated before use; malformed files must fail safely inside the worker, never crash the app. The trash purge runs at start-up and when storage is low.

**Expected folders and files.** Updates inside `features/documents/`, `core/search/`, Android manifest intent filters (needs approval), `mobile/test/documents/`.

**Dependencies.** None new expected.

**Testing requirements.** Repository tests for filter composition; intent tests with sample content URIs from several apps; a fuzz set of malformed PDFs and images; right-to-left goldens; accessibility semantics tests.

**Acceptance criteria**

- P10-AC1: First search results appear within 200 ms over 5,000 documents (proposed).
- P10-AC2: At least 12 filter and sort combinations are tested and correct.
- P10-AC3: Delete, restore from trash and purge behave as specified, including after an app restart.
- P10-AC4: "Open with Doxora" works for PDFs and images from three different source apps; a corpus of at least 20 malformed files causes 0 crashes.
- P10-AC5: The storage screen's total is within 1% of the real directory size.
- P10-AC6: Every list item has a localized semantic label; right-to-left goldens pass.
- P10-AC7: The beta checklist (all 1.0 features present, no open P0 defect) is signed off.
- P10-AC8: The Document Library onboarding scene exists in English, Turkish and Arabic and meets P3-AC13, P3-AC14 and P3-AC15. A test that counts the scene registry finds the identity scene and all five feature scenes.

**Definition of Done.** Criteria met; M4 tagged; the build offered to closed testers.

**Risks.** Scope creep in organising features. Security of incoming intents. Index size growth.

**Deliverables.** The finished library and a beta build.

**Verification record, P10-T4 (2026-12-14).** Your decisions: a trash of 30 days, restore, delete for good by hand, and a file is never deleted before the operation is known to be safe. Nothing is committed. No dependency, permission or database change.

*What was built:* `TrashService` (`features/documents/data/trash_service.dart`), `TrashController`, `TrashScreen`, a Trash button in the title of Files, `deleteForever` in the repository, `moveDirectory` and `trashEntries` in `AppStorage`, strings in three languages. **Order of a deletion for good:** (1) the folder `pages/<id>/` is moved to `trash/<id>.<n>/` in one rename, (2) the record is removed in one transaction (its pages and recognised text go with it by foreign key), and if that fails the folder is moved back, (3) only then is the moved folder deleted; a stop or a failure in between is finished at the next start (a folder whose record is still there goes back, one without a record is deleted). A record whose files are not in its own folder is refused before anything moves. At every start the app finishes such a job and deletes what has been in the trash for 30 days. `ScreenTitleBar` puts the buttons above the title when a narrow screen with very large text leaves no room for the longest word (found by an existing test, 320 dp at 200 %).

*Tests:* format clean, analyze no issues, 2,367 tests pass (35 new: 14 for the service, with a database that fails, a stop in the middle, 29 days 23 hours against 30 days; 11 for the screen; 2 for the title bar). Release APK 68,311,094 bytes, SHA-256 `8b5895c3…c62695`, permissions unchanged (only `CAMERA`, no `INTERNET`).

*On the TECNO CM5, release build, with my own test documents (your own two documents in the trash were not touched):*
- Delete from Files: message "1 belge silindi" with Undo; the count fell by one; the Trash lists it with "30 gün kaldı"; a content search for its words finds nothing while it is in the trash.
- Restore: it came back to Files (count back); its saved text was intact, and "read again" read the restored picture, so the file is intact.
- Delete for good: the dialog names the document and says it cannot be undone; **Cancel** left it in the trash; confirming removed it from the trash and from Files (count fell by one), and a search for words of its recognised text no longer finds it (its text went with it). Done twice (`tr2`, `mx2`).
- Stop and open again: a document deleted just before the app was stopped was still in the trash with 30 days, and the two older documents of yours kept their days (one showed "27 gün kaldı", correct for 3 days).
- "Empty the trash": the dialog says "3 belge kalıcı olarak silinecek"; Cancel left all three. I did **not** confirm it, because the trash held your own 1.5 GB document; the function is covered by the tests only.
- No crash and no ANR for `com.doxora.app`; PSS 192 MB at the end.

*Not tested, and why:* (1) that the files are really gone from the storage after a deletion for good: the release build has no `run-as` and `dumpsys diskstats` gave a cached figure (3,880 MB before and after); the tests check it on a real file system, and the restore check proves the files are intact when kept. (2) The deletion after 30 days and the recovery after a stop in the middle: they cannot be waited for or forced on the phone (changing the date of your phone was not done); they are tested with an injected clock. (3) Very large text on the phone (font scale 2.0): changing a system setting of your phone was not allowed in this session, so the title bar is checked by widget tests at 320 dp and 200 % only. (4) Arabic and English on the phone: only Turkish was used on the device; the three languages are in the widget tests.

*Noted, not changed:* the note on top of the trash uses the red alert banner (as the Arabic beta note does); an information style would suit better, a cosmetic change you can decide. Documents you had already deleted before this version are now visible in the trash with the 30 days counted from their real deletion date.

**Verification record, P5-T2, start-up clean-up of orphan files (2026-12-14).** Nothing is committed; no dependency, permission, text or database change. The same release APK also carries D-18 (`allowBackup="false"`, record 0015).

*What was built:* `OrphanSweeper` (`features/documents/data/orphan_sweeper.dart`), `AppStorage.documentFolders` and `AppStorage.deleteTempFiles`, and `DocumentStorage.maintain`, which the library runs when it opens, after the trash maintenance. It deletes the `*.tmp` files under `pages/` and the folders of `pages/` named like a document that have **no record** (in the trash or out of it). It never touches a folder that has a record or a file inside one, nor a name that is not a document id; it leaves a folder younger than 24 hours; and it deletes **nothing** if the storage has folders and no record at all (a lost database) or if most folders have no owner. An error is skipped, never thrown.

*Tests:* format clean, analyze no issues, 2,378 tests pass (8 new for the sweep, which check the folders on a real file system). While writing them I found that `AppStorage.exists` looks at files only, so the check "the document's folder is gone" in the P10-T4 service test was always true; it now checks a directory, and passes. Release APK 68,311,110 bytes, SHA-256 `f44bddc1…3bab1d02`; merged manifest read with `aapt2`: `allowBackup=false`, only `CAMERA`, no `INTERNET`.

*On the TECNO CM5 (model TECNO CM5, Android 16, API 36, arm64; `adb install -r`, nothing uninstalled or cleared; first install date of 2026-12-04 unchanged):*
- Before the update I recorded the Files list (74 documents; 73 rows could be read by scrolling) and the trash (`corpus12` 30 days, your 1.5 GB document 27 days). After the update **and after stopping and opening the app again** the list was identical: 74 documents, 0 rows missing, 0 new; the trash was the same two documents with the same days.
- Opening after the update: a PDF in the viewer (6 pages, the second page drawn), the 157 MB PDF (200 pages), and a scanned document in the editor (page shown, closed without a change).
- Trash on the new build: my test document `ar1` deleted (74 to 73), listed in the trash with 30 days, restored (back to 74), and its saved Arabic text was intact.
- D-18 on the phone: the package flags before the update showed `ALLOW_BACKUP`; after it, `HAS_CODE ALLOW_CLEAR_USER_DATA` only.
- No crash and no ANR for `com.doxora.app`; no Dart error in the log after the restart; PSS 169 MB.

*Not verified, and why:* (1) **whether the sweep removed any orphan on this phone.** The release build has no `run-as`, and the storage figure from `dumpsys diskstats` is cached (3,880 MB before and after), so I cannot list the folders; what is verified is that **nothing the library knows about was lost** (list, trash, files that open). (2) The deletion of an orphan itself, of a leftover `.tmp` and the safety limits: tested only by the automatic tests on a real file system, because an orphan older than a day cannot be made in the release build.

*Addendum (2026-12-14, after your three questions):* (a) **Orphans:** none was created on the phone, so the deletion of an orphan is verified by the automatic tests only (real file system: a folder without a record, older than a day, is deleted; a younger one, one with a record, one in the trash, one not named like a document, and a file inside a living folder are kept). (b) **User files:** verified on the phone (the list identical before and after, the PDFs and the scan open, the saved text intact after a restore) and in the tests (the bytes of a PDF, its recognised text, the trashed document's file and the records are the same after the sweep). (c) **Second run:** a test now sweeps four times and runs the library maintenance once more; the first sweep removes one folder and one `.tmp`, the next ones remove nothing, skip nothing, and change no file, record or text (9 sweeper tests pass). On the phone the app was started twice after the update (the launch after the install and after `force-stop`), with the library identical, but that does not show whether a sweep removed anything. A test on the phone with a real orphan needs a debuggable build (`run-as`) in place of the release one for a while; it was not done and needs your decision.

**Controlled test of the sweep on the TECNO CM5 (2026-12-14, your option B).** A debuggable build of the same code (`app-debug`, SHA-256 `eb7340a9…ca2867c`, `debuggable=true`, `allowBackup=false`) was installed over the release build with `adb install -r` (first install date 2026-12-04 unchanged, nothing cleared) so that `run-as` could list and create files inside the app folder (`app_flutter/pages/`). The database was never read or written by me; no document file was touched; every file and folder I made had a distinctive name, and the only thing I removed by hand was my own last folder, by its exact path.
- *Inventory before (names, counts, hashes only):* 76 folders in `pages/` (74 documents + 2 in the trash), 124 files, 0 `.tmp`, 5,152,948 KB, hash of the folder names `b4ce8902…`, hash of the file list with sizes `60add425…`, database 135,168 bytes.
- *Artifacts:* (A) `pages/0badc0de-0000-4000-8000-0000000007e5/` with `DOXORA_ORPHAN_TEST_OLD.txt`, a document-style id with no record, made 4 days old with `touch -t`; (B) `pages/0badc0de-0000-4000-8000-0000000007e6/` with `DOXORA_ORPHAN_TEST_YOUNG.txt`, no record, minutes old; (C) `pages/zz_doxora_orphan_test/` (not a document id) with `DOXORA_TEST_leftover.tmp` and `DOXORA_TEST_keep.txt`.
- *Sweep 1 (cold start):* A **deleted**; B **kept** (younger than a day); C kept, its `.tmp` **deleted**, `keep.txt` kept. The part of the storage that is not mine was **identical to the inventory before**: 76 folders, 124 files, both hashes equal.
- *Sweep 2 (another cold start):* nothing changed: the inventory with my artifacts was identical to the one after sweep 1.
- *Sweep 3:* B aged to 4 days; at the next start it was **deleted**; C's `keep.txt` still kept; the user's part still identical.
- *After removing my last folder by exact path:* the whole inventory (counts, hashes, total size, database size) was **identical to the one before the test**; 0 leftovers of mine.
- *App level on the debug build:* the Files list had 74 documents and 0 rows different from the first snapshot; the saved Arabic text of `ar1` was there; a PDF opened (6 pages).
- *Back to the release build:* the release APK (SHA-256 `f44bddc1…3bab1d02`) was installed over the debug build (`run-as` refused again, flags without `DEBUGGABLE`); the library was again identical to the first snapshot (74 documents, 0 different rows) and the trash held the same two documents with the same days; no crash and no ANR for `com.doxora.app` in the crash buffer, the log or `dropbox`; PSS 179 MB.
- *Limits:* the test ran on the debuggable build (the same Dart code as the release; the release build cannot be inspected), and the release build was put back and checked at app level only. The cases "database lost" and "most folders without an owner" were not made on the phone (they would need me to hide the records of your documents); they are covered by the automatic tests. P5-T2 is closed.

---

### Phase 11: Hardening, security, accessibility, store readiness and release

| | |
|---|---|
| Status | **Not started (state 2026-12-28).** Only the backup decision (D-18) was made early. The APK is signed with the debug key, and no store work was done |
| Size | L |
| Depends on | Phase 10 |
| Milestone | **M5, v1.0.0 on Google Play** |

**Objective.** Make the app fast, small, safe, accessible and publishable, and release version 1.0.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P11-T1 | Complete the test suite: coverage targets, device integration tests, a random-input stress test | Proposed |
| P11-T2 | Performance profiling and budget enforcement against section 12 | Proposed |
| P11-T3 | Size work: shrinking, resource trimming, per-ABI delivery through an app bundle, 16 KB alignment check | Proposed |
| P11-T4 | Security review: permissions, exported components, file-provider scope, backup rules, URI handling, dependency licence audit and software bill of materials | Proposed |
| P11-T5 | Privacy documentation: privacy policy, Data safety answers | Proposed |
| P11-T6 | Accessibility audit (TalkBack, font scale, switch access) and native-speaker review of Turkish and Arabic. **Includes the TalkBack test of the PDF viewer deferred from P8-T3 (D-43)** | Proposed |
| P11-T7 | Release engineering: upload keystore (never committed), Play App Signing, version scheme, remove debug signing from release | Proposed |
| P11-T8 | Store listing in English, Turkish and Arabic: texts, screenshots from the real app, 512 px icon, feature graphic, category, content rating, contact | Proposed |
| P11-T9 | Closed testing run and feedback loop | Proposed |
| P11-T10 | Pre-launch report triage and production access application | Proposed |
| P11-T11 | Staged rollout with monitoring and halt criteria | Proposed |
| P11-T12 | Release runbook and post-release plan | Proposed |
| P11-T13 | **Onboarding completeness gate (E8).** Identity scene and all five feature scenes present in three languages, native-speaker review of the copy (D-30), first-launch and replay checks on the release build | Proposed |

**Technical implementation details.** Release builds are signed with an upload key kept outside the repository; Play App Signing holds the app signing key. Version numbers follow semantic versioning with a monotonic build number. The release manifest is audited line by line. Crash and ANR monitoring uses the Play Console vitals, so no analytics or crash SDK is added. Native libraries are checked for 16 KB page alignment (see section 16). Rollout proceeds in stages with explicit halt criteria.

**Expected folders and files.** `docs/RELEASE_RUNBOOK.md`, `docs/PRIVACY_POLICY.md` (source of the hosted policy), `docs/SECURITY_REVIEW.md`, `docs/store/` (listing text in three languages), signing configuration that reads secrets from the environment, `mobile/android/app/build.gradle.kts` release configuration.

**Dependencies.** None new expected. The Play Console developer account and a place to host the privacy policy (D-24).

**Testing requirements.** The full suite on every release candidate; a manual regression script on the reference device and the second test device; TalkBack on every flow; the pre-launch report from Play; permission, signing and alignment checks as scripted commands.

**Acceptance criteria**

- P11-AC1: If a closed test is required (D-05), at least 12 testers have been opted in continuously for at least 14 days before the production access request.
- P11-AC2: In Play vitals during the closed test, crash-free users are at least 99.5% and the ANR rate is at most 0.2% (proposed; stricter than Play's own thresholds).
- P11-AC3: Cold start is at most 2.0 s at the 90th percentile on the reference device in release mode.
- P11-AC4: The app bundle's download size is within the calibrated budget (proposed 45 MB per device, set in Phase 4).
- P11-AC5: There are 0 open P0 or P1 defects.
- P11-AC6: Line coverage is at least 80% in the domain and data layers; the golden and integration suites are green.
- P11-AC7: The accessibility checklist passes completely.
- P11-AC8: Every native library passes the 16 KB alignment check.
- P11-AC9: The release manifest declares exactly the approved permissions and no `INTERNET` permission (if 1.0 is offline).
- P11-AC10: The release is signed with the upload key; debug signing is gone from the release configuration.
- P11-AC11: The privacy policy is online, the Data safety form is complete, and the store listing is complete in three languages.
- P11-AC12: The pre-launch report shows no critical issue.
- P11-AC13: Staged rollout (5%, 20%, 50%, 100%) completes without hitting the halt criterion (a crash rate above 1%).
- P11-AC14: On the release build, a fresh install shows the intro once with all six scenes in English, Turkish and Arabic. Skip and Get Started work, a second launch goes straight to Home, a replay from Settings works, and no language screen appears at launch.

**Definition of Done.** v1.0.0 is available to 100% of users; the runbook is written; the roadmap and change log record the release; M5 tagged.

**Risks.** Recruiting 12 testers for 14 days. Review rejection for permissions, content rating or listing issues. Policy changes (target API, 16 KB) between now and release. Single reference device. Localised store text errors. Only a few weeks of closed-test data.

**Deliverables.** Version 1.0.0 on Google Play, the runbook, the privacy policy, the security review.

---

### Phase 12: Optional backend and online OCR

| | |
|---|---|
| Status | **Online OCR is not started (state 2026-12-28).** A server was built for another purpose, the Document Assistant (record at the end of this phase). Where it covers a task below, the row says so |
| Size | XL |
| Depends on | Phase 11 (or earlier, if gate G-OCR requires it) |
| Release | **1.1** |

**Objective.** A stateless, privacy-preserving FastAPI service for optional higher-accuracy OCR, used only after explicit consent, with a client in the app. The app stays fully usable without it.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P12-T0 | Design the consent sheet and the online-processing setting in `design-preview/`, and approve them | Proposed |
| P12-B1 | Backend bootstrap: `requirements.txt` or `pyproject.toml`, `app/main.py`, configuration, `GET /health`, tests, lint | **Built for the assistant** (commit `2a73b04`): `requirements.txt`, `app/main.py`, configuration, `GET /v1/health`, 37 tests. `ruff` was not run |
| P12-B2 | OCR engine abstraction and the first server engine (candidate PaddleOCR) | Proposed |
| P12-B3 | `POST /v1/ocr` (images and languages in, text and layout out) and `GET /v1/capabilities` | Proposed |
| P12-B4 | Limits and validation: size, page count, type, time | **Built for the assistant:** limits on the size of the text and of the request, and time-outs (tests) |
| P12-B5 | Rate limiting and abuse protection without accounts (D-22) | **Built for the assistant:** an access code, a limit for each address and a daily limit (tests) |
| P12-B6 | Statelessness and logging guarantees, proven by tests | **In part for the assistant:** the service is written to store and log no document text; there is no test over 100 requests |
| P12-B7 | Deployment: host, HTTPS, configuration through environment variables, content-free monitoring | **Done for the assistant:** hosted on Render over HTTPS, secrets only in the settings of the host |
| P12-B8 | Load and latency testing | Proposed |
| P12-M1 | `RemoteOcrEngine` and a small network client | Proposed |
| P12-M2 | Consent flow and a setting that is **off by default** | **In part, for the assistant:** the app asks before it sends the text of a document; there is no setting |
| P12-M3 | `INTERNET` permission added, network error and timeout handling, cleartext traffic disabled | **Done for the assistant:** `INTERNET` in the manifest, HTTPS only, clear-text traffic off, errors explained |
| P12-M4 | Update the Data safety form and the privacy policy; ship 1.1 | Proposed |

**Technical implementation details.** The service receives data in memory, never writes document content to disk beyond a short-lived temporary file that is deleted in a `finally` block, never logs content, and returns the result. There are no accounts; abuse is limited by rate limits and, if chosen, app attestation (D-22). The client names exactly what will be sent and to which host before every upload, supports cancel, and rejects plain HTTP. Python 3.13 is the installed interpreter; the key packages publish 3.13 wheels, but the final version choice follows a measured test on the target host (D-22).

**Expected folders and files.** Backend: `backend/app/main.py`, `core/config.py`, `api/v1/endpoints/{health,ocr,capabilities}.py`, `schemas/`, `services/ocr_service.py`, `ocr/engines/{base,paddle}.py`, `ocr/languages/`, `backend/tests/`, `backend/requirements.txt` (or `pyproject.toml`), `docs/BACKEND.md`. Mobile: `mobile/lib/core/ocr/remote_ocr_engine.dart`, `mobile/lib/core/network/`, `mobile/lib/features/privacy/consent_sheet.dart`, network security configuration.

**Dependencies.** Backend candidates (verified on PyPI on 2026-12-03): `fastapi` 0.165.1, `uvicorn` 0.55.0, `pydantic` 2.14.4, `pydantic-settings` 2.16.4, `python-multipart` 0.0.34, tests with `pytest` 9.2.0 and `httpx` 0.29.0, lint with `ruff` 0.17.6; OCR through `paddleocr` 3.8.0 with `paddlepaddle` 3.3.1, or `onnxruntime` 1.32.0, or `rapidocr` 3.10.0; imaging with `pillow` 13.0.0, `numpy` 2.5.5, `opencv-python-headless` 5.1.0.95; PDFs with `pypdf` 7.2.0 (BSD) or `pikepdf` 10.18.3 (MPL-2.0). **`PyMuPDF` is excluded (AGPL).** Every package is approved before use. Mobile networking prefers the platform HTTP client; any package is decided first.

**Testing requirements.** Backend unit and API tests with the test client; limit and fuzz tests; a statelessness test (no leftover files, no content in logs); load test at the chosen instance size; mobile UI tests for consent; a network capture proving no traffic when the setting is off.

**Acceptance criteria**

- P12-AC1: Backend line coverage of the API layer is at least 90%.
- P12-AC2: An oversize upload returns 413, a wrong type 415 and a timeout 504; 50 malformed files cause 0 server crashes.
- P12-AC3: After 100 requests there are 0 leftover temporary files and 0 occurrences of document text in the logs (test).
- P12-AC4: The 95th-percentile latency is at most 8 s per A4 page at the chosen instance size (proposed).
- P12-AC5: The server engine meets the Arabic threshold that justified it (from Phase 4 and gate G-OCR).
- P12-AC6: The consent sheet appears before every upload in 100% of UI test runs, and a network capture shows 0 connections when the setting is off.
- P12-AC7: Cancelling aborts an upload within 1 s.
- P12-AC8: The app rejects plain HTTP; `INTERNET` appears in the manifest only from this release on; the Data safety form and privacy policy are updated.

**Definition of Done.** Criteria met; the privacy statement matches observed behaviour; 1.1 released to production through a staged rollout.

**Risks.** Hosting cost and operations for a solo project. Privacy and compliance obligations, including how Google Play's Data safety rules treat ephemeral server-side processing (verify the current rules before this phase). CPU load and model size. Abuse without accounts. Python 3.13 compatibility of the chosen engine.

**Deliverables.** The service, the client, the consent flow, updated store disclosures, version 1.1.

---

**Record, Document Assistant (2026-12-16 to 2026-12-28), built outside the planned order.** Built at your direction as a required part of the university delivery. It changes the plan in two ways: version 1.0.0 has the `INTERNET` permission, and summarisation (G4, P13-T4) exists before Phase 13.

- *What it does:* the person chooses a PDF, a picture or a scan of the library, agrees to send its text, and gets a summary and answers to questions, with page numbers. The text comes from the PDF itself or from the recognition on the phone, with the person's corrections.
- *How it works:* the app (`mobile/lib/features/assistant/`) talks over HTTPS to a FastAPI service (`backend/`) hosted on Render, which asks Google Gemini. The Gemini key is only on the server. The access code is typed on the phone and is not in the APK. The service stores nothing. No package was added to the app.
- *Automated tests:* 37 for the server, with a stand-in for Gemini, and the tests in `mobile/test/assistant/`.
- *On the phone, final build (2026-12-28):* a wrong access code was refused with a clear message; then a summary came within 8 s and two questions, one in English and one in Turkish, were answered correctly within 13 s, with the right pages.
- *Limits:* a recognition error reaches the answer ("10%" was read as "9610" and repeated). The free plans of Render and Gemini limit speed and the number of requests. The access code is shown in plain text in the app's settings.
- *Not tested on the phone:* long conversations, a sleeping server, time-outs, a lost connection. A question in Arabic was not observed. The quality of summaries was not rated by reviewers (P13-AC4).
- *Missing:* a decision record for this change, and the privacy policy that a store release would need.

---

### Phase 13: Advanced document intelligence

| | |
|---|---|
| Status | **Deferred.** Planning only until separately approved. **State 2026-12-28:** one item, summarisation, was built early and online, as the Document Assistant (record in Phase 12) |
| Size | XL |
| Depends on | Phase 12 decision |
| Release | **1.x** |

**Objective.** Structured understanding of documents: extract key data, classify documents and tables, and summarise, offline wherever possible and always behind consent when anything leaves the phone.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P13-T0 | Scope, evaluation datasets, ethics and the gating decision (D-26) | Proposed |
| P13-T1 | Locale-aware extraction of dates, amounts and currencies (for example `4.280,00` against `4,280.00`, Arabic and Western digits) | Proposed |
| P13-T2 | Classification (invoice, receipt, identity document, contract) | Proposed |
| P13-T3 | Table detection and extraction from lines and OCR boxes, with export | Proposed |
| P13-T4 | Summarisation (on-device, server, or not at all; an external service would send content to a third party and needs the strongest consent) | **Built early (2026-12-16), online with consent,** as the Document Assistant (record in Phase 12); not evaluated against P13-AC4 |
| P13-T5 | Smart file names and suggested organisation | Proposed |

**Technical implementation details.** Rule-based and layout-based methods first, on the device, using the OCR output. Learned models only if they meet size and licence limits. No feature in this phase may weaken the privacy position of 1.0.

**Expected folders and files.** `mobile/lib/features/intelligence/`, `mobile/lib/core/extraction/`; on the server side `backend/app/ocr/extractors/` and `backend/app/services/`.

**Dependencies.** To be decided in P13-T0. Nothing is assumed.

**Testing requirements.** Labelled evaluation sets per language, regression tests, human review of summaries.

**Acceptance criteria (proposed)**

- P13-AC1: Entity extraction reaches an F1 score of at least 0.90 on 100 labelled documents per language.
- P13-AC2: Classification accuracy is at least 90% across the four classes.
- P13-AC3: Table extraction reaches at least 85% cell accuracy on 50 tables.
- P13-AC4: At least 80% of 50 summaries are rated usable by human reviewers.
- P13-AC5: Every network-using feature sits behind consent; offline features make 0 network calls.

**Definition of Done.** Set per feature at P13-T0; none of this ships without a separate approval.

**Risks.** Access to labelled data without compromising privacy. Scope growth. Model size. Policy exposure if third-party services are involved.

**Deliverables.** To be defined at P13-T0.

---

## 12. Cross-cutting requirements

### 12.1 Testing strategy

| Layer | What | Tool | Target |
|---|---|---|---|
| Unit | Domain logic, state machines, normalisation, data layer | `flutter_test`, `mocktail` 1.0.5 (candidate) | At least 80% line coverage in domain and data |
| Widget | Screens in three languages, light and dark, left-to-right and right-to-left | `flutter_test` | Every screen |
| Golden | Components and key screens | Built-in `matchesGoldenFile` | Design-system components in four variants |
| Integration | Full flows on the device | `integration_test` (Flutter SDK) | Scan, edit, PDF, library, share; OCR flow |
| Performance | Start-up, frame timing, memory | Profile-mode traces | Budgets in 12.2 |
| Accuracy | Detection, OCR, search | Scripted harness on a frozen corpus | Thresholds in Phases 4, 7, 9 |
| Accessibility | Semantics, TalkBack, font scale | Semantics tests plus a manual script | Checklist 12.3 |
| Security | Permissions, manifest, intents, fuzz inputs | Scripts and fuzz corpus | Phase 11 |
| Backend | API, limits, statelessness | `pytest`, `httpx` | Section 11, Phase 12 |

A local check script runs formatting, analysis and tests for both projects; a hosted CI service is a decision for later (D-01).

### 12.2 Performance and size budgets (proposed, calibrated in Phase 4)

| Metric | Proposed budget |
|---|---|
| Cold start, release, reference device | p90 at most 2.0 s |
| Scanner preview with detection | At least 24 fps |
| Detection latency per frame | p95 at most 100 ms |
| Shutter to thumbnail | At most 1.0 s |
| Filter preview at 1,600 px | At most 150 ms |
| Final render of a 12 MP page | At most 2.5 s |
| Merge of 60 pages | At most 5 s |
| OCR per A4 page at 200 dpi | At most 6 s |
| Search over 5,000 documents | First results within 200 ms |
| Peak memory: scanning / editing / PDF / OCR | 400 / 350 / 300 / 300 MB |
| Download size per device (app bundle) | At most 45 MB |
| Frame budget for any animation | 16.6 ms at p95 in profile mode |

**Measured so far (2026-12-28), against the proposed budgets.** Cold start of the final build: 0.38 to 0.65 s (a few starts, not the 90th percentile of ten). OCR of an A4 page: 2.8 to 5.8 s in Turkish and English, up to 15.8 s in Arabic (**not met**). Memory: up to 542 MB for OCR and 678 MB with a 208 MB PDF (**not met**). APK: 69.1 MB; the download size through a store bundle is not measured. The rest is in the records of Phases 4, 7 and 8.

### 12.3 Accessibility checklist

Touch targets at least 48 dp. Text contrast at least 4.5:1 and control outlines at least 3:1, in both themes (enforced by the token tests). Every actionable element has a localized semantic label. All flows work at 200% font scale and at 320 dp width. TalkBack can complete every flow, including a non-drag way to reorder pages. Status never relies on colour alone. Reduced motion removes movement but keeps state, text and haptics. Camera auto-capture exists partly so people who cannot aim a shutter can scan.

### 12.4 Security and privacy requirements

1. App-private storage for all documents; no broad file access; no storage permissions.
2. Version 1.0 declares only `CAMERA` and no `INTERNET`. **Changed:** version 1.0.0 also declares `INTERNET`, for the Document Assistant only; clear-text traffic is off.
3. No accounts, advertising identifiers, analytics or third-party SDKs that phone home.
4. Backup of the document folder is off by default (D-18).
5. All incoming content (intents, pickers) is read as a stream, validated and processed in a worker so malformed files cannot crash the app.
6. File sharing uses a narrowly scoped file provider.
7. Logs never contain document content. Release builds do not log sensitive data.
8. Dependencies are pinned through the lock file, licence-audited and listed in a software bill of materials.
9. Secrets and signing material never enter the repository.
10. Backend (Phase 12): HTTPS only, size and time limits, content never logged or stored, rate limited, per-request consent.

### 12.5 Localization process

All text lives in the three ARB files with identical keys. Plurals use ICU forms (Arabic has six). Numerals are Western by default. Latin names, sizes and numbers inside Arabic text are isolated. Turkish casing is locale-aware. Fonts are bundled and verified for all three scripts. Turkish and Arabic copy is reviewed by a native speaker before each release (D-30). The store listing is localized into the same three languages.

### 12.6 Release engineering and versioning

Semantic versions (`1.0.0`) with a monotonic build number in `pubspec.yaml`. Tags per milestone. Release builds only from a tagged, clean `main`. Release notes written in three languages.

### 12.7 Code quality standards

Feature-first folders. Presentation holds no business logic. Screens depend on interfaces, never on a database or engine class. `dart format` and `flutter analyze` are clean at every commit. No hard-coded user-visible strings or design values (guard tests from Phase 2). Public interfaces carry short doc comments; comments explain why, not what.

---

## 13. Unresolved technical decisions

Every row is OPEN until a decision record exists in `docs/decisions/`. **In use without a record of their own (2026-12-28):** D-07 (`ChangeNotifier` and `ValueNotifier`), D-08 (the navigator of Flutter), D-12 (the `camera` plugin with page finding in Dart), D-16 (search in the stored text, without FTS5), D-17 (`file_picker`), and for the assistant's server D-22 (Render, Python 3.13).

| ID | Decision | Options | How it will be decided | Needed by |
|---|---|---|---|---|
| D-01 | Git author identity (**DECIDED 2026-12-03**, repository-local), off-machine backup (**DECIDED 2026-12-04**: private GitHub repository `Doxora`, remote `origin`), hosted CI (OPEN) | Hosted CI, or local scripts only (`tools/check.ps1`) | Your choice | Phase 0 |
| D-02 | Branch and commit workflow | As in section 9.4 | Your approval | Phase 0 |
| D-03 | Line endings | **DECIDED 2026-12-03.** Root `.gitattributes` with `* text=auto eol=lf`, CRLF for `.bat` and `.cmd`, explicit binary types; `core.autocrlf` untouched; existing files not normalized. Evidence: P0-T2 (seven files flagged in a CRLF checkout) and P0-T4 (clean with the policy). Decision record still to be written (`docs/decisions/` and its template exist since P0-T5). | Your approval (given) | Phase 0 |
| D-04 | Application ID | **DECIDED 2026-12-04:** `com.doxora.app` (also the Android namespace); launcher label `Doxora`; version `1.0.0+1` kept; Dart package `document_app` kept. Permanent after the first Google Play upload. Record: [0001](decisions/0001-application-id.md) | Your choice (given) | Phase 2 |
| D-05 | Developer account type | Personal (closed test of 12 testers for 14 days required) or organization | Your choice | Phase 8 |
| D-06 | Minimum Android version | 24 (Flutter default) or higher | Spike S5 | Phase 4 |
| D-07 | State management | `ChangeNotifier` and `ValueNotifier`, `provider`, `flutter_riverpod`, other | Evidence from real screens | Phase 3 |
| D-08 | Navigation | Built-in navigator or `go_router` | Phase 3 decision record | Phase 3 |
| D-09 | Where the token source lives long term, and how Dart is generated | **DECIDED 2026-12-04:** the token file stays in `design-preview/tokens/` for now; a Dart generator (`mobile/tool/gen_tokens.dart`, no dependency) writes `mobile/lib/core/design/tokens.g.dart`; parity tests prove 239 of 239 values. Revisit the location when `design-preview/` is retired. Record: [0002](decisions/0002-token-source-and-dart-generation.md) | Your approval of the plan | Phase 2 |
| D-10 | Font files | **DECIDED 2026-12-04:** the designer's four static files (400, 500, 600, 700), unchanged, in `mobile/assets/fonts/` with `OFL.txt`, declared as one family `Readex Pro`; no `google_fonts`, no download. The variable file stays an option. Record: [0003](decisions/0003-font-bundling.md) | Your approval of the plan | Phase 2 |
| D-11 | Icon delivery | **DECIDED 2026-12-05:** generated Dart paths, no icon font and no SVG package: `mobile/tool/gen_icons.dart` turns the 48 icons of `design-preview/assets/icons.js` (with the `.ic` rules of `doxora.css`) into `lib/core/design/icons/icons.g.dart`, drawn by `DoxoraIcon`. No dependency. Record: [0006](decisions/0006-icon-delivery.md) | Your decision | Phase 2 |
| D-12 | Camera and detection architecture | Plugin plus Dart isolate; custom native analyzer; ML Kit scanner UI | Spike S1 | Phase 4 |
| D-13 | OCR engine and thresholds; gate G-OCR | Tesseract-based, ML Kit (Latin), ONNX, server | Spike S2 | Phase 4. **DECIDED 2026-12-14 for review: Tesseract, Arabic as a labelled beta on the device ([0014](decisions/0014-ocr-engine-tesseract.md))** |
| D-14 | Language-pack delivery | Bundled, Play on-demand delivery, user download | Size data from S2 | Phase 4. **DECIDED 2026-12-14 for review: bundled in the APK ([0014](decisions/0014-ocr-engine-tesseract.md))** |
| D-15 | PDF libraries | `pdf` with `printing` or `pdfrx`, a native PDFBox port, others; licence-compatible only | Spike S3 | Phase 4 **DECIDED 2026-12-10: `pdfrx` 3.2.0 with `pdfrx_engine` 0.10.0 ([0010](decisions/0010-pdf-viewer-library-and-vendored-hook-patch.md)); the PDF of a scan has its own writer (D-38).** |
| D-16 | Search tokenisation and full-text design | SQLite FTS5 configurations | Spike S4 | Phase 4 |
| D-17 | Image and file import **In use since 2026-12-07 (record 0009 still to write): `file_picker` 13.5.0, system picker, no permission.** | `image_picker`, `file_picker`, system pickers | Phase 5 record | Phase 5 |
| D-18 | Backup policy for documents **DECIDED 2026-12-14 (yours): off, `allowBackup="false"`; no automatic restore after a reinstall or on a new phone; a manual backup is not built and may be studied later as a feature of its own ([0015](decisions/0015-backup-policy.md)).** | Off (recommended), on, user choice | Your choice | Phase 5 |
| D-19 | Organising and trash | Folders, tags or neither in 1.0; trash retention | Your choice | Phase 10 **Trash DECIDED 2026-12-14: 30 days, restore, delete for good by hand (P10-T4).** Folders and tags are OPEN. |
| D-20 | Password-protected PDFs | **DECIDED 2026-12-13 by you:** the policy of P8-T11 (viewer, merge, split and rotate ask for the password and never store it; merge and split need your agreement that the result is not protected; rotate keeps the protection; reorder, extract or delete and compress refuse a protected file at once) | Informed by S3 and the device tests | Phase 8 |
| D-21 | App lock with biometrics | In 1.0, later, never | Your choice | Phase 11 |
| D-22 | Backend host, Python version, server OCR engine, abuse protection | Python 3.13 or 3.12; Paddle, ONNX or Rapid; rate limits, app attestation | Measured test and your choice | Phase 12 |
| D-23 | Business model | Free, paid, ads, purchases (none assumed; none designed) | Your choice. Affects permissions, store disclosures and the privacy position | Before Phase 11 |
| D-24 | Privacy policy hosting and support contact | Any stable host | Your choice | Phase 11 |
| D-25 | Crash reporting | Play Console vitals only (default) | Your approval | Phase 11 |
| D-26 | Intelligence scope and any external service | On-device only, server, external | P13-T0 | Phase 13 |
| D-27 | Second test device or emulator | Low-RAM device, API 24 to 28 emulator, and a way to test 16 KB memory pages. Evidence from P0-T7: the reference device has about 7.5 GiB RAM and uses 4 KB pages. | Spike S5 | Phase 4 |
| D-28 | Design assets in the repository | Keep `design-preview/` as is; keep PNG exports out of routine commits; Git LFS later | Your approval | Phase 2 |
| D-29 | Arabic-Indic digits option | Western only in 1.0; optional setting later | Your choice | Phase 1 |
| D-30 | Native-speaker review of Turkish and Arabic copy | Who, and when | Your choice | Phase 1 |
| D-31 | First-launch onboarding: placement and scene timing | (a) Foundation and identity scene in Phase 3, each feature scene ships with its feature (Phases 6 to 10), completeness gate in Phase 11 (**proposed**, follows the rule that nothing is shown before it works); (b) everything in Phase 10; (c) everything in Phase 3, with illustrative scenes of features that do not exist yet | Your choice | Phase 3 |
| D-32 | Onboarding animation technique and design approval | Drawn in code with Flutter's animation system and no new dependency (**default**); a packaged format (Lottie, Rive) or video, each needing approval, a licence check and a size measurement. The storyboard (P3-T0) is approved before any implementation | Your choice | Phase 3 |
| D-33 | Does the intro reappear after a reinstall | The manifest sets no `allowBackup`, `fullBackupContent` or `dataExtractionRules` (verified), so Android's default Auto Backup may restore stored settings, including the completion flag and the language, after a reinstall on the same account. To be confirmed on a device. Options: accept; exclude the flag through backup rules (touches `mobile/android/`, needs approval). Related: D-18 | Device test, then your choice | Phase 3 **Answered 2026-12-14: with D-18 the backup is off, so nothing is restored after a reinstall; the intro and the language return to their defaults ([0015](decisions/0015-backup-policy.md)).** |
| D-34 | Brand name clearance for "Doxora" | A different app named Doxora is published on Google Play (ID `in.roypa.doxora`, developer ROY P A, category Productivity, PDF tools, checked 2026-12-04). Options: keep the name after your own trademark and store-policy check; keep it with a distinguishing store title and review Google's impersonation policy; rename before more identity work. You proceeded with P2-T1 under this name on 2026-12-04. Status **OPEN** | Your decision, with legal advice if you want it | Before P2-T2 (more brand work) and at the latest before the Play Console app is created (Phase 8) |
| D-35 | How a scanned document is represented in the Files system (requirement E9) | **DECIDED 2026-12-07, form (a), with your conditions:** a `documents` row (source `scan`, no PDF file until P8-T1) and `pages` rows. (1) **The original of every page is kept, never edited, replaced or deleted** when a page is edited, replaced, deleted or exported to a PDF. (2) A **separate processed picture** (its own folder `pages/<documentId>/processed/`) is made when a crop or a filter is applied. (3) The crop and the adjustments can be **changed again later from the original**. Built in P6-T0 | Your decision (given) | Phase 6 |
| D-36 | The enhancement filters of the editor (requirement E9) | **DECIDED 2026-12-07 with your conditions:** the filters are **Original, Color, Grayscale and Black and white**, and **Magic Color as an optional filter that is never on by itself**; a **preview is shown before an edit is applied**; **the original is always kept**. Open: the designer's approval of the board with this set and of the sharpness control; the algorithms are chosen against the Phase 4 corpus | Your decision (given) | Phase 7 |
| D-37 | Order of the work from page management to the first PDF, and the scope of P7-T5 (requirement E9) | **DECIDED 2026-12-08 by you:** P7-T5, then P7-T4, then P8-T1, then P8-T2, then P7-T6, P7-T7 and P7-T8, so that a scan can be saved and shared as a PDF before undo, before and after, and the review screen are built. P7-T5 includes the preview of the whole scan in its final order (from P7-T8), Files opening the editor, delete as a soft delete with Undo (the files stay until the trash policy D-19), replace by recapture only, and derived thumbnails in `thumb/` | Your decision (given) | Phase 7 and 8 |
| D-38 | How the PDF of a scan is written (P8-T1) | **DECIDED 2026-12-08 by you:** a **small own writer** for images to PDF (the JPEG of each page passed through without re-encoding, no dependency): in the Phase 4 spike it took 0.17 s for 30 pages with flat memory, against 1.4 s and 512 MB for the `pdf` package. **D-15 stays open** for merge, split, compress and viewing PDFs | Your decision (given) | Phase 8 |
| D-39 | How "Open file" opens the exported PDF (P8-T2) | **DECIDED 2026-12-08 by you: `open_filex` is NOT added.** Opening an exported PDF waits for the **in-app PDF viewer of P8-T3**. No dependency, no permission, no file provider and no Android manifest change is made for it. Until P8-T3, the result of an export offers Share and Return to Doxora | Your decision (given) | Phase 8 |
| D-40 | Where an export goes, and how it is named (P8-T2) | **DECIDED 2026-12-08 by you:** (1) **Save as PDF** writes the PDF into Doxora's own storage, where Files shows it, with an **optional copy to the phone through the system file picker** (no new dependency); (2) **Export as images** shares all the pages at once through the system share sheet (saving to the gallery would need a plugin and is left for later); (3) **one name:** the name field renames the document too, refuses forbidden characters and an empty name; (4) **a PDF is a snapshot:** after later edits Files keeps showing the old PDF until Save as PDF is pressed again, and a note "edited since export" is left for later | Your decision (given) | Phase 8 |
| D-41 | Output quality of an export (P7-T4, P8-T2) | **DECIDED 2026-12-08 by you:** **High (200 dpi, 2,339 px, JPEG 85) is the default; Standard (150 dpi, 1,754 px, JPEG 80) is an optional lower-memory and lower-size setting, added in the export task (P8-T2).** The quality is **never reduced automatically**, only by the person's choice; pages are still made one at a time. The 400 MB proposed for a render was not met on the phone (P7-T4 record); a comparison of High and Standard with real measurements is planned (P8-AC20) | Your decision (given) | Phase 7 and 8 |
| D-42 | PDF merge (P8-T4): protected files, duplicates, order, name and limits | **DECIDED 2026-12-10 by you:** (1) **Protected inputs:** the existing password sheet asks for the password only when a file needs it; the password is never stored or logged; the result is unprotected and the person is told clearly, **before the merge is completed**, that it will be. (2) **The same document cannot be added twice** to the merge list. (3) **The Home shortcut for Merge waits for P8-T10;** until then Merge is reached from Tools and from Files. (4) **Reordering:** drag and drop, with Move Up and Move Down buttons as a clear and precise alternative. (5) **Name of the result:** the first file's name followed by " - Merged", editable before the merge, with an automatic suffix when the name is taken. (6) **At most 20 files, never raised; no fixed limit on pages for now;** the space, the memory and the expected size are checked **before** the merge starts, and the merge stops safely, with no partial file, if the resources are not enough. **Memory:** `encodePdf` of `pdfrx` keeps the whole result in memory, so the spike of 2026-12-10 on the TECNO CM5 decided: **`saveTo`, never `encodePdf`** (ADR 0011, accepted); initial limits: free space 2 x S + 5 % + 50 MB and available memory 2 x S + 150 MB (S: the sum of the input sizes), read with Android `StatFs` (space) and `ActivityManager.MemoryInfo` (memory) through one small Kotlin channel; the password confirmation (the result is unprotected) is shown after all inputs are open and before the merge; the order of the selection in Files, reorderable by hand; no dependency, no manifest or permission change. **Measured on the phone on 2026-12-10 and recorded in ADR 0011 and in the P8-T4 verification record; the limits are unchanged** | Your decision (given) | Phase 8 |
| D-43 | Accessibility testing of the PDF viewer (P8-T3) | **DECIDED 2026-12-10 by you:** the TalkBack test of the viewer is **deferred to Phase 11 (P11-T6, the accessibility audit)** and recorded as Deferred, not Failed. Already noted for it: the pages are named "Page n" in English whatever the app language; the order of Arabic text exposed to a screen reader | Your decision (given) | Phase 11 |
| D-44 | PDF split (P8-T5): modes, ranges, names, protected files, all or nothing, undo, resources | **DECIDED 2026-12-11 by you (ADR 0012, accepted):** (1) two modes: split by ranges (one file per range) and Every page (one PDF per page); (2) ranges such as `1-3,5,8-12`, with Arabic-Indic and Western digits; overlapping, repeated, empty and out-of-range ranges are refused with the reason; (3) names: the original name with a sequential suffix such as `_part_001`, in Every page the original page number; a taken name gets an automatic suffix and nothing is replaced; (4) protected files through the existing password sheet, the password never stored or logged, and a clear notice before saving that the files are not protected; (5) the original is never changed or replaced; (6) all or nothing: a failed part or a cancel keeps no output, and only the temporary files of the run are cleaned; (7) Undo restores all the outputs of the run if the person deletes them, with the existing delete and restore; (8) a spike on the TECNO CM5 first (the 200-page file in Every page; PSS, time and space), then realistic limits; (9) `PdfToolRunner`, `ToolRunController`, `PdfPageAssembler` and PDFium reused; (10) no dependency and no Android permission. **The spike was run on the TECNO CM5 on 2026-12-11; the limits are APPROVED by you on 2026-12-11 (ADR 0012, accepted): memory S + 150 MB, space 1.1 x S + 50 MB with a guard while the outputs are made, a warning when the outputs would be more than 5 x S and more than 100 MB, at most 200 outputs, every output reopened; names `_part_001` and `_page_007`; Undo as a delete of all the outputs with one Undo for all** | Your decisions (given) | Phase 8 |
| D-45 | PDF rotate (P8-T6): scope, path, originals, undo, protected files and signatures | **DECIDED 2026-12-12 by you (first part):** (1) P8-T6 is rotation only; reordering is done in its own task (P8-T6b); (2) the rotation is written through the page's rotation metadata, with no rasterization and no recompression of images; (3) the original file is never changed, and every successful run makes a new document in Files; (4) Undo of the choices before saving, a cancel that leaves no partial file; (5) 12-page and 200-page files measured on the TECNO CM5 for memory and time; (6) quality, size, orientation, links, bookmarks and metadata checked; (7) protected files and digital signatures checked, nothing removed silently, and the way to save explained before it is approved; (8) three languages, right to left, both themes; (9) no dependency, permission or Manifest change without your approval. **Spike results (ADR 0013, PROPOSED): saving the opened document in place keeps bookmarks, page labels, forms, Info, XMP and links and every page's content and image data; createNew (Merge and Split) loses them; in place keeps the protection of RC4, AES-128 and AES-256 files; any full save breaks a digital signature, and only an incremental save keeps the signed bytes; memory about S + 60 MB, disk about 2 x S, 200 pages and 218.6 MB in 23.9 s (external storage). Your decisions on the save of signed files, the hand-over of the open document, the limits and the two known limits of Merge and Split are asked in the report.** | Your decisions (given 2026-12-12; see ADR 0013 for what was implemented on each) | Phase 8 |

## 14. Dependency register

Package facts below were read from pub.dev and PyPI on **2026-12-03**. A version is a fact about the registry that day, not an approval.

### 14.1 Present or approved

| Package | Version | Status |
|---|---|---|
| `material_ui` | `^1.1.0` (locked 1.12.0) | Present, preserved |
| `cupertino_icons` | `^1.0.8` | Present; usage to be reviewed in Phase 2 |
| `flutter_lints` | `^6.0.0` (dev) | Present |
| `flutter_localizations` | SDK | **Approved** for P1-T1 |
| `intl` | 0.20.3 | **Approved** for P1-T1 |
| `shared_preferences` | 2.5.6 | **Approved** for P1-T1 |
| `drift` | 2.35.4 | **Approved** by you on 2026-12-07 for Phase 5 (storage architecture) |
| `drift_flutter` | 0.3.1 | **Approved**, same |
| `path_provider` | 2.1.6 | **Approved**, same |
| `file_picker` | 13.5.0 | **Approved** for the import (D-17 record not yet written) |
| `share_plus` | 13.3.1 | **Approved** in the storage architecture, added with the Files tab |
| `image` | 4.13.1 | **Approved** by you on 2026-12-07 with Phase A; used only to write JPEG in `core/image` (pure Dart) |
| `drift_dev`, `build_runner` | 2.35.3, 2.17.1 (dev) | **Approved**, same |
| `camera` | 0.12.2 | In use since Phase 6 (scanner) |
| `pdfrx`, `pdfrx_engine` | 3.2.0, 0.10.0 | **Approved** 2026-12-09 and 2026-12-10 (record [0010](decisions/0010-pdf-viewer-library-and-vendored-hook-patch.md)) |
| `pdfium_dart` | 0.4.4, patched copy in `mobile/third_party/` | **Approved**, same record |
| Tesseract4Android (Android library, in `mobile/android/app/libs/`) | 4.9.0 | In use since Phase 9 (record [0014](decisions/0014-ocr-engine-tesseract.md)) |
| Server: `fastapi`, `uvicorn`, `httpx`, `pydantic`; tests with `pytest` | 0.168.1, 0.58.0, 0.29.0, 2.14.4; 9.2.0 | In use since 2026-12-16 (Document Assistant) |

### 14.2 Candidates (not approved)

*List of 2026-12-03. `camera`, `share_plus`, `image` and `pdfrx` were adopted later and are in 14.1.*

| Area | Package | Version, published | Note |
|---|---|---|---|
| Navigation | `go_router` | 18.1.5, 2026-11-30 | Phase 3 candidate |
| State | `flutter_riverpod` | 3.5.0, 2026-11-06 | **Explicitly not added in Task 1.** Revisit in Phase 3 |
| State | `provider` | 6.1.5+1, 2025-08-19 | Candidate |
| Camera | `camera` | 0.12.2, 2026-10-27 | Spike S1 |
| Camera | `camera_android_camerax` | 0.7.6+4, 2026-12-02 | Spike S1 |
| Files | `image_picker` | 1.2.4, 2026-10-06 | Candidate |
| Files | `share_plus` | 13.3.1, 2026-10-01 | Candidate |
| Files | `open_filex` | 5.0.0, 2026-10-15 | Candidate |
| Permissions | `permission_handler` | 13.0.2, 2026-09-04 | Candidate |
| Vision | `opencv_dart` | 2.3.3, 2026-11-24 | Spike S1 |
| Vision | `image` | 4.13.1, 2026-11-14 | Pure-Dart helper |
| PDF | `pdf` | 3.13.1, 2026-09-19 | Spike S3 |
| PDF | `printing` | 5.15.1, 2026-09-19 | Spike S3 |
| PDF | `pdfrx` | 3.2.0, 2026-11-26 | Spike S3; requires Dart 3.14 |
| OCR | `google_mlkit_text_recognition` | 1.0.3, 2026-11-13 | Spike S2; Arabic support to be re-verified |
| OCR | `google_mlkit_document_scanner` | 0.7.2, 2026-11-10 | Spike S1 fallback |
| OCR | `tesseract_ocr` | 0.6.0, 2026-11-14 | Spike S2; new, adoption to be assessed |
| Bridge | `pigeon` | 30.0.4, 2026-11-17 | If native code is needed |
| Bridge | `ffi`, `jni` | 2.2.0, 1.2.1 | If native code is needed |
| Testing | `mocktail` | 1.0.5, 2026-04-10 | Candidate |
| Testing | `patrol` | 4.12.0, 2026-11-24 | Optional end-to-end |

Native Android libraries (OpenCV, a Tesseract binding, a PDFBox port, ONNX Runtime) are checked during Phase 4. Lookups of their registries timed out during roadmap research, so nothing about them is stated here beyond their names.

### 14.3 Rejected or avoided, with reasons

| Package | Reason |
|---|---|
| `syncfusion_flutter_pdf` | Commercial licence terms; unsuitable without a licence decision |
| `PyMuPDF` (backend) | Dual-licensed (AGPL or commercial); the AGPL terms are unsuitable for a closed-source server without buying a commercial licence |
| `flutter_tesseract_ocr` | Discontinued; replaced by `tesseract_ocr` |
| `opencv_core` | Discontinued; replaced by `dartcv4` |
| `sqlite3_flutter_libs` | End of life; Drift now uses `sqlite3` directly |
| `golden_toolkit` | Discontinued; use built-in golden tests |
| `pdf_render` | Last published 2024; not maintained |
| `google_fonts` | Downloads fonts at runtime; breaks offline-first |
| `rapidocr-onnxruntime` | Requires Python below 3.13; superseded by `rapidocr` |
| `flutter_launcher_icons`, `flutter_native_splash` | Not needed: the adaptive icon and splash are hand-built from the approved SVGs |

## 15. Risk register

| ID | Risk | Likelihood | Impact | Mitigation | Phase |
|---|---|---|---|---|---|
| R1 | On-device Arabic OCR falls short of the threshold | Medium | High | Early spike; gate G-OCR; online fallback; labelled beta | 4, 9, 12 |
| R2 | Native plugins lag the new toolchain (AGP 9, Flutter 3.50, `material_ui`) | Medium | High | Compatibility check before every dependency; stop-and-report rule; minimal dependencies | Every phase |
| R3 | App size or memory too large with OpenCV and OCR models | Medium | Medium | Budgets; per-ABI delivery; on-demand packs; measure in Phase 4 | 4, 11 |
| R4 | Real-time detection too slow on a mid-range phone | Medium | High | Spike S1 with a thresholded pass; ML Kit fallback | 4, 6 |
| R5 | Single reference device hides compatibility problems | High | Medium | Second device or emulator (D-27); Play pre-launch report | 4, 11 |
| R6 | Closed test requirement (12 testers, 14 days) delays release | Medium | Medium | Start the closed track at the MVP; recruit early; choose account type knowingly (D-05) | 8, 11 |
| R7 | Play policy changes (target API level, 16 KB pages) before release | Medium | Medium | Re-verify at release; native libraries checked early | 4, 11 |
| R8 | A licence problem found late | Low | High | Licence check in every spike; dependency register; audit in Phase 11 | 4, 11 |
| R9 | Arabic or Turkish copy errors reach users | Medium | Medium | Native review (D-30); store text review | 1, 11 |
| R10 | Data loss from file and database inconsistency | Low | High | Write order, reconciliation at start-up, tests, no destructive edits | 5 |
| R11 | Scope creep (organising, intelligence, backend) | High | Medium | One task at a time; deferrals recorded; gates | Every phase |
| R12 | Loss of the only copy of the project | Medium | High | Done in P0-T6: commits on a private GitHub remote, verified by a fresh clone. Keep pushing after every approved task. | 0 |
| R13 | Design drift between previews and app | Medium | Medium | One token source; parity and guard tests | 2 |
| R14 | Business model decided late changes permissions or disclosures | Medium | Medium | Decide D-23 before Phase 11 | 11 |
| R15 | The onboarding promises features that do not exist yet | Medium | Medium | Scene registry rule: a feature scene ships with its feature (D-31); completeness gate in Phase 11 | 3, 6 to 11 |
| R16 | Onboarding animation janks on weaker phones | Medium | Medium | Code-drawn animation, 16.6 ms budget (P3-AC15), reduced-motion path, a lower-RAM test device (D-27) | 3 |
| R17 | A different app named Doxora (PDF tools, developer ROY P A) is already published on Google Play: confusion, trademark or store-policy problems, or a forced rename late | Not assessed | High | Decide D-34 before more brand work and before the Play Console app (Phase 8); the application ID is permanent, so revisit record 0001 if the name changes before the first upload | 2, 8 |
| R18 | A long scanning or editing session exhausts memory because full-size pictures are kept in memory, or quality is lost to repeated re-encoding | Medium | High | The five-module rule that pictures cross boundaries as files (8.3.1), the rules of 10.4, the three large-session criteria P6-AC13, P7-AC11, P8-AC13, and the two measurements added to spikes S1 and S3 | 4, 6, 7, 8 |

## 16. Release plan and Google Play requirements

**Tracks.** Internal and closed testing both open at the end of Phase 8, so the 14-day closed-test clock runs during development rather than after it; the tester build is refreshed at the beta (Phase 10). Production follows through a staged rollout (Phase 11).

**Facts verified on 2026-12-03 from Google's published pages. Re-verify at release time.**

| Topic | Requirement as published | Doxora position |
|---|---|---|
| Closed testing for new personal accounts | Personal developer accounts created after 13 November 2023 must run a closed test with at least **12 testers opted in continuously for at least 14 days** before applying for production access. Organization accounts are exempt. [Google Play Console Help](https://support.google.com/googleplay/android-developer/answer/14151465) | Decision D-05. The test track is created at the end of Phase 8 so the 14 days overlap development. |
| Target API level | New apps and updates must target **Android 16 (API level 36) or higher** (date stated: 31 August 2026; extension requests allowed until 1 November 2026). [Android Developers: target API level](https://developer.android.com/google/play/requirements/target-sdk) | The project already targets API 36 through Flutter 3.50. The level required will rise within a year of each Android release; recheck every release. |
| 16 KB memory pages | Apps with native code must support 16 KB page sizes. The current documentation states a deadline of 1 February 2027; an earlier 2025 announcement stated 1 November 2025, so the date differs between sources. [Android Developers: 16 KB page sizes](https://developer.android.com/guide/practices/page-sizes) | Matters for any native library (OpenCV, OCR, PDF). Checked in Phase 4 and again in Phase 11. A pure Dart and Kotlin app is unaffected. |

**Other store work (Phase 11).** A privacy policy at a public URL. The Data safety form (an offline 1.0 can honestly report that it collects no data; Phase 12 changes this, **and so does the Document Assistant of version 1.0.0**). Content rating questionnaire. Target audience. Category. Store listing in three languages with screenshots taken from the real app. Play App Signing with an upload key kept outside the repository.

**Rollout.** 5%, 20%, 50%, 100%, with a halt if the crash rate exceeds 1% or a data-loss defect appears. Post-release monitoring through Play vitals.

---

## Appendix A: Task report template

```
Task:                P<phase>-T<n>  <title>
Result:              done / stopped (reason)
Files created:       <paths>
Files modified:      <paths>
Files untouched on purpose: <paths>
Dependencies added:  <name, exact version> (none if none)
Commit:              <hash>
Checks:              pub get / format / analyze / test / debug build  -> <exact results>
Device checks:       <steps and outcome>
Acceptance criteria: <each ID, pass or fail, evidence>
Unresolved issues:   <list>
Roadmap changes:     <sections and change-log line>
```

## Appendix B: Decision record template

The maintained template is `docs/decisions/0000-template.md`. The block below is its minimal form.

```
# NNNN Title
Status: proposed | accepted | superseded by NNNN
Date:
Context:
Options considered: (with evidence or measurements)
Decision:
Consequences: (what becomes easier, what becomes harder, what to watch)
```

## Appendix C: Evidence and research log

| Date | What was verified | Method |
|---|---|---|
| 2026-12-03 | Project structure, Android configuration, dependencies, backend skeleton, Git state, toolchain, reference device connection | Direct inspection of files and commands in the repository |
| 2026-12-03 | Readex Pro licence: SIL OFL 1.1, copyright holder, reserved font name, variable axes | Read `METADATA.pb` and `OFL.txt` from the Google fonts repository |
| 2026-12-03 | `material_ui` exports `GlobalMaterialLocalizations` and supports English, Turkish, Arabic; `flutter_localizations` builds on the deprecated Material library; `package:flutter/material.dart` is deprecated in Flutter 3.50 | Read the package and SDK source |
| 2026-12-03 | Versions, dates, SDK constraints and discontinued status of the packages in section 14 | pub.dev package interface |
| 2026-12-03 | Backend package versions and Python 3.13 wheel availability | PyPI JSON interface |
| 2026-12-03 | Play closed-testing, target-API and 16 KB requirements | Web search of Google's published pages (links in section 16) |
| 2026-12-03 | Fresh clone of `7f489d0` restores, analyzes, tests and builds a debug APK with exit code 0 on every command | `flutter pub get`, `analyze`, `test`, `build apk --debug` in a temporary clone (Phase 0 record) |
| 2026-12-03 | Line-ending policy: `git add --renormalize .` changes no tracked file; a fresh LF checkout stays clean after `flutter pub get` | Temporary clones, `git add --renormalize`, `git check-attr` (Phase 0 record) |
| 2026-12-04 | Reference device identity and capabilities: model, Android 16 (API 36), `arm64-v8a`, RAM, memory page size | `flutter devices`, `adb devices -l`, `adb shell getprop`, `/proc/meminfo` (Phase 0 record) |
| 2026-12-04 | `tools/check.ps1` runs the standard verification and detects a failing step | Seven test scenarios in the project and in throwaway copies (Phase 0 record) |
| 2026-12-04 | Off-machine backup: remote head equals local head, repository is PRIVATE, a fresh clone has the same tree and blobs | `git ls-remote`, `gh repo view`, `gh api`, a fresh clone and `git fsck` (Phase 0 record) |
| 2026-12-04 | `AndroidManifest.xml` sets no `allowBackup`, `fullBackupContent` or `dataExtractionRules`; the debug-only `INTERNET` permission comes from the template's debug manifest, and `shared_preferences_android` adds no permission | Direct read of the manifests and of the manifest-merger report of the P1-T1 debug build |
| 2026-12-04 | P1-T1 on the TECNO CM5: after a process close and an install over the existing data, a new process opens on Home in the stored language; the only Gradle failure on record (2026-12-03, missing NDK) is resolved | `adb` (stored preference, process ids, install), screenshots, Gradle daemon logs, the NDK folder (Phase 1 record) |
| 2026-12-04 | `com.doxora.app` is unpublished on Google Play (control app returns 200); an app named Doxora (`in.roypa.doxora`, developer ROY P A, Productivity) is published; `doxora.com` registered 2015-09-16 (GoDaddy), `doxora.app` registered 2026-11-07 (Porkbun); owners not shown | Play store URLs (HTTP status and page data), RDAP, DNS (Phase 2 record, record 0001) |
| 2026-12-04 | P2-T1 on the TECNO CM5: fresh install opens on Home in the device language with no chooser, three languages and right to left correct, language persists across a real force-stop and relaunch, both apps shown in the drawer | `adb`, `uiautomator`, screenshots, `aapt2`, stored preferences (Phase 2 record) |
| 2026-12-04 | P2-T2 resources match the original SVGs (0 pixels differ for foreground, monochrome and notification icon; splash at most 5 of 255); the APK holds the adaptive icon, the splash styles and the legacy icons; the cold-start splash on the TECNO CM5 shows the Petrol background and the mark. The launcher icon on the device was **not** captured | Chrome renders and a PNG decoder, `aapt2`, raw `adb exec-out screencap`, `uiautomator` (Phase 2 record) |
| 2026-12-04 | P2-T3: every one of the 239 design values in the token file equals its Dart constant; the generator is deterministic and refuses input it does not know; three deliberate edits of the token file make the tests fail; the app installs over the existing data and answers a hot reload on the TECNO CM5 | `flutter test` (41 of 41), a test that reads the JSON independently, edited copies of the token file, `adb`, `uiautomator` (Phase 2 record) |
| 2026-12-04 | P2-T4: the four Readex Pro files match the designer's repository (Git blob hashes); each has the declared weight, the open licence, and the Arabic, Turkish and English glyphs and Arabic joining features; four deliberate faults make the tests fail; five screens of the font specimen on the TECNO CM5 show the font in the three languages; the comparison with the system font was captured after a second fix and differs visibly. The real app's screen after install was **not** seen | Hash comparison with GitHub, a font-file reader, throwaway project copies, `adb` screenshots (Phase 2 record) |
| 2026-12-04 | P2-T5: every Material colour role equals its token in light and dark; the 40 contrast pairs of `verify-tokens.js` pass in both; every text slot is Readex Pro in the three languages; the two controllers are independent; six deliberate faults make the tests fail. On the TECNO CM5: the real Home in Dark shows the token colours and Readex Pro, and the app's storage holds the chosen appearance and the language. Light mode, the new Settings screens and a restart that keeps Light were **not** seen | `flutter test` (123 of 123), a test that reads the JSON itself, throwaway project copies, `adb` storage read and one screenshot (Phase 2 record) |
| 2026-12-04 | P2-T6: every duration, curve and distance of the screen transition and the press feedback is read from the token file (a test reads the Dart sources); the transition slides from the end of the reading direction in English, Turkish and Arabic and plays back in reverse; nothing moves with reduced motion; eight deliberate faults make the tests fail. **Not seen on the phone:** the transitions, reduced motion on the device, the 400 ms theme switch | `flutter test` (165 of 165), source scans, positions and opacities of both screens at fixed moments, throwaway project copies (Phase 2 record) |
| 2026-12-06 | P2-T8d: the empty and error states, the banner, the skeleton and the scan frame lay out, centre, mirror (or, for the frame, do not), pulse three times and then stand still, and fail gracefully in light and dark and in English, Turkish and Arabic; fifteen deliberate faults make the tests fail. **Not seen on the screen by me** (installed and launched on the phone, which was in use) | `flutter test` (621 of 621) on real rendered pixels, throwaway project copy (Phase 2 record) |
| 2026-12-06 | P2-T8c: the snackbar (Undo, four seconds, one at a time), the dialog (cancel, tap outside and back all cancel; Cancel in focus), the bottom sheet and the progress bar lay out, mirror, time out and fail gracefully in light and dark and in English, Turkish and Arabic; fifteen deliberate faults make the tests fail. **Not seen on the screen by me** (installed and launched on the phone, which was locked) | `flutter test` (533 of 533) on real rendered pixels, throwaway project copy (Phase 2 record) |
| 2026-12-06 | P2-T8b: the thumbnail, document row, highlighted text, grouped list and section header lay out, mirror, dim and fail gracefully in light and dark and in English, Turkish and Arabic; twelve deliberate faults make the tests fail. **Not seen on the phone by me** (installed and running on it; you reviewed it and approved) | `flutter test` (399 of 399) on real rendered pixels, the sheet rendered by the test framework, throwaway project copies (Phase 2 record) |
| 2026-12-06 | P2-T8a: buttons, icon buttons, chips, segmented control, text and search fields, switch and slider match the sizes, colours and directions of the design, in light and dark, left to right and right to left; thirteen deliberate faults make the tests fail. **Not seen on the phone:** the components themselves | `flutter test` (302 of 302) on real rendered pixels, the sheet rendered by the test framework, throwaway project copies (Phase 2 record) |
| 2026-12-05 | P2-T7: the 48 generated icons match the original SVG: 102 shapes within 0.206% of their exact length and 0.065 grid units of their measured edges; against Chrome, 25 of 9,216 pixels differ noticeably in the worst icon (the dashed gear ring); right to left, sizes, colours, active fill and semantics tested on real pixels; ten deliberate faults make the tests fail. **Seen on the phone:** 43 of the 48 icons in dark mode. **Not seen:** the rest of the sheet (sizes, active, right to left, light mode) | Chrome (bounds, one rendering), an exact length calculation in Python, `flutter test` (215 of 215), throwaway project copies (Phase 2 record) |
| 2026-12-03 | Design tokens consistent with approved decisions; contrast in light and dark; reduced-motion support | `design-preview/tokens/verify-tokens.js`: 105 checks, 0 failures |
| 2026-12-27 | Text recognition on 22 real printed pages, clean and as simulated photographs | Corrected transcriptions, the app's own code on the computer (`docs/measurements/p9b-ocr-layout/real/README.md`) |
| 2026-12-28 | The final APK on the TECNO CM5 | `adb`, results read back page by page (`docs/measurements/final-device-2026-12-28/README.md`) |
| 2026-12-28 | Commit `eb8923a` on GitHub; no secret in any commit; the source builds and passes its tests from a clean copy, except one unreliable test | `git ls-remote`, `gh api`, a scan of every object, a release build, the whole test suite (record in Phase 9) |

Not verified during roadmap research (timed out or not applicable): Maven Central listings for OpenCV, a Tesseract Android binding and a PDFBox port; Arabic support in ML Kit text recognition; whether `pdfrx` can manipulate pages; Drift full-text search behaviour on Android; the default digit style of `intl` for Arabic. Each is assigned to a spike or task above.

## Appendix D: Glossary

- **ADR / decision record:** a short document recording a decision, its options and its consequences.
- **AGP:** Android Gradle Plugin.
- **CER:** character error rate, the standard accuracy measure for OCR.
- **FTS5:** SQLite's full-text search engine.
- **G-OCR:** the gate that decides whether online OCR becomes a release requirement.
- **MVP:** the internal alpha at which scan, edit, PDF, library and share work end to end.
- **Non-destructive editing:** originals are never changed; edits are parameters applied on export.
- **Spike:** a time-boxed experiment whose output is data and a decision, not product code.

## Appendix E: Where things are

| Need | Path |
|---|---|
| This roadmap | `docs/DOXORA_DEVELOPMENT_ROADMAP.md` |
| Off-machine backup | Private GitHub repository `Doxora`, remote `origin`, branch `main` |
| Tokens (source of truth) | `design-preview/tokens/doxora.tokens.json` |
| Brand board | `design-preview/brand.html` |
| Motion board | `design-preview/motion.html` |
| Screen previews | `design-preview/{home,scanner,editor,tools,library,ocr}.html` |
| Logo sources | `design-preview/brand/svg/` |
| Token verification | `design-preview/tokens/verification-report.txt` |
| Android configuration | `mobile/android/` |
| Server of the Document Assistant | `backend/`, `render.yaml` |
| Report of the last device test | `docs/measurements/final-device-2026-12-28/README.md` |
| Report on text recognition | `docs/measurements/p9b-ocr-layout/real/README.md` |
| Checksum of the final APK | `delivery/Doxora-1.0.0.apk.sha256` (APK files are not in Git) |

## Appendix F: Earlier status block

The rows "Current phase", "Current task" and "Next task" of the status block and the status of Phase 9 as they stood in document version 1.0.76, and the opening summary as it stood until then. They are history, not the current state.

**Current phase (until 1.0.76).** Phase 2, Brand identity and design system implementation: in progress. P2-T1 to P2-T4 are approved by you (2026-12-04); P2-T3 was accepted when you approved the start of P2-T4. P2-T5 is implemented and verified (2026-12-04), with limits stated in its record, and waits for your approval; P2-T6 was tested and approved by you (2026-12-05); P2-T7 was reviewed on the TECNO CM5 and approved by you (2026-12-06); P2-T8 was split into four (P2-T8a to P2-T8d) by your decision of 2026-12-06; P2-T8a was reviewed on the TECNO CM5 and approved by you (2026-12-06); P2-T8b (lists) was reviewed on the TECNO CM5 and approved by you (2026-12-06); P2-T8c (snackbar with Undo, dialog, bottom sheet, progress) is implemented and verified by tests, with limits stated in its record, is installed and launched on the TECNO CM5, and waits for your testing and approval; P2-T8d (empty and error states, banner, skeleton, static scan frame) is implemented and verified by tests, with limits stated in its record, is installed and launched on the TECNO CM5, and waits for your testing and approval; P2-T9 onward are not started. Phase 1 exit gate met; P1-T2 to P1-T5 are your decision. **Work done beyond Phase 2, at your direction, and waiting for your review:** the Home screen and the app shell (Phase 3: P3-T2, P3-T3 and a first Files and Tools shell), and the local data foundation, the import of 18 formats and the Files tab (Phase 5), built before the Phase 4 spikes. None of it is approved yet.

**Current task (until 1.0.76).** **P8-T3, the in-app PDF viewer: done and approved by you on 2026-12-10, after the verification on the TECNO CM5 and the SHA-256 check.** **P8-T4, merge: done and approved by you on 2026-12-11, after the tests on the TECNO CM5 (2026-12-10); the results, the measured memory limits and what was not tested are in its verification record and in ADR 0011. P8-T5, split: done and approved by you on 2026-12-12, after your tests on the TECNO CM5 (ADR 0012, D-44). P8-T6, rotate pages: done on 2026-12-12 (D-45, ADR 0013): 2,113 tests pass, analyze clean, tested on the TECNO CM5 (12, 200 and 262 pages, cancel, Undo, protected, signed, damaged, SHA-256 of the originals; record in `docs/measurements/p8-t6/device/README.md`), and the result opened correctly in an independent PDF viewer in your own test; the bookmarks, links and comments of the result were not read on the phone, and you accepted that as not blocking. P8-T6b, reorder pages: completed on 2026-12-13 after your tests on the TECNO CM5 (its limits are in the P8-T6b row and in `docs/measurements/p8-t6b/device/README.md`). P8-T7, extract and delete pages: completed on 2026-12-13 after your tests on the TECNO CM5 (limits, memory included, in its row and in `docs/measurements/p8-t7/device/README.md`). P8-T8, compress: completed on 2026-12-13 after your approval of the spike and the tests on the TECNO CM5 (limits, memory included, in its row and in `docs/measurements/p8-t8/device/README.md`). Phase 8 is closed for the 1.0 scope (2026-12-13): P8-T10 and P8-T11 completed and accepted; P8-T9, T13 and T14 deferred to after 1.0 and P8-T12 to the final test. Next in the roadmap: Phase 9, text recognition, waiting for your approval; nothing of it is started.** The dependency gate of 2026-12-09 failed on one point (the tests could not run on this PC) and was resolved by your approval of Option A (ADR 0010: `pdfrx` 3.2.0 with a vendored `pdfium_dart` whose build hook skips every target but Android). The verification record is below, with what was not tested. **Accessibility testing with TalkBack is DEFERRED to Phase 11 (P11-T6, the accessibility audit), by your decision of 2026-12-10 (D-43; it is not recorded as failed).** P8-AC6 for a PDF exported by Doxora stays PENDING. Sequence: **P8-T4, then P7-T6 to P7-T8** unless you order otherwise. Also waiting for your review: Phase A, Phase B, P6-T0, the Files tab (P5), the Home screen and the app shell. P2-T8c, P2-T8d and P2-T5 still wait for your approval.

**Next task (until 1.0.76).** **University hand-in (2026-12-28): confirm one saved scan with the final build, push the local commit of 2026-12-28 to GitHub after your approval, and keep secrets out of the package; see the device test record of 2026-12-28 in Phase 9.** Older entry: **Your test and approval of P8-T6 (rotate pages)**; P7-T6, P7-T7 and P7-T8 stay where they are unless you order otherwise. Planned later, with real measurements: High and Standard compared on the TECNO CM5 (P8-AC20). Still open: **D-18** (the backup policy), the record for D-17, the start-up clean-up of orphan files (P5-T2; it should also remove a leftover `*.pdf.tmp`), Home recents from the library, the PDF library for merge, split and viewing (**D-15: decided, `pdfrx` 3.2.0 with `pdfrx_engine` 0.10.0 and a vendored `pdfium_dart`, see ADR 0010**), the gallery import that replace-from-gallery needs (P6-T7), the trash policy for deleted pages (D-19), the OCR measure of the filters (P7-T9), and real photos to settle the accuracy of the finder.

**Status of Phase 9 (until 1.0.76).** **Built in part and tested on the device on 2026-12-14; waiting for your review.** The quality and layout work (P9B, 2026-12-18) is built and tested on the computer; **its test on the phone is still to do** (nothing committed). Corrected and measured on real pages on 2026-12-27 (record below)

**Where the project stands (written 2026-12-03).** The Flutter starter app, an empty FastAPI skeleton and the approved design assets (brand, motion, tokens, six screen previews) exist. **No product feature is implemented yet.** The identity (Petrol and Amber, Readex Pro, the scan-lock animation) is approved and verified for contrast in light and dark.

## Change log

| Date | Version | Change |
|---|---|---|
| 2026-12-03 | 1.0.0 | Roadmap created from the verified state of the project. Phase 0 in progress (commit blocked on Git identity). Task P1-T1 scope recorded as approved, with `flutter_riverpod` excluded. |
| 2026-12-03 | 1.0.1 | Phase structure approved. Executive summary added. Roadmap folded into the initial commit (P0-T3 merged into P0-T1). Repository-local Git identity set; the global configuration is unchanged. |
| 2026-12-03 | 1.0.2 | Initial commit `7f489d0` recorded. P0-T2 fresh-clone verification done: pub get, analyze, test and debug build all exit 0 (about 15 minutes for the first clean build). Line-ending evidence added to D-03. |
| 2026-12-03 | 1.0.3 | P0-T4 done: root `.gitattributes` added (LF policy, `.bat` and `.cmd` CRLF, binary types). D-03 decided. Verified: renormalize changes no tracked file; a fresh checkout stays clean after `flutter pub get`. Existing working files not normalized. |
| 2026-12-04 | 1.0.4 | P0-T4 committed as `d5da8fe`; version, status block and Phase 0 progress made consistent. Remaining Phase 0 tasks: P0-T5 to P0-T8. |
| 2026-12-04 | 1.0.5 | P0-T5 done: `docs/decisions/0000-template.md` added, `docs/ARCHITECTURE.md` replaced by a pointer to the roadmap and the decision records. Sections 6.1, 8.6, D-03 and Appendix B made consistent. Remaining Phase 0 tasks: P0-T6 to P0-T8. |
| 2026-12-04 | 1.0.6 | P0-T7 done: reference device verified from the device itself (TECNO CM5, Android 16 / API 36, arm64-v8a, about 7.5 GiB RAM, 4 KB pages). Finding added to D-27: a way to test 16 KB pages is needed. Remaining Phase 0 tasks: P0-T6 and P0-T8. |
| 2026-12-04 | 1.0.7 | P0-T8 done: `tools/check.ps1` added and tested (real runs plus failure and stub scenarios). Section 9.3 and the repository layout updated. Only P0-T6 remains in Phase 0. |
| 2026-12-04 | 1.0.8 | P0-T6 done: private GitHub repository `Doxora` created and six commits pushed (`7f489d0` to `5762808`); backup verified by a fresh clone. Commit hashes recorded for P0-T5, P0-T7 and P0-T8. P0-AC4 and P0-AC5 evidenced. D-01 backup decided, R12 mitigated, section 9.4 updated. All Phase 0 criteria are met; Phase 0 awaits your approval to close. |
| 2026-12-04 | 1.0.9 | Roadmap v1.0.8 committed as `5998681` and pushed; local and remote HEAD and tree match. **Phase 0 formally completed** (M0 reached): completion record added with the result of every acceptance criterion. Carried forward: D-02, hosted CI (D-01) and D-27. Temporary verification directories deleted. Next: P1-T1, awaiting your approval. |
| 2026-12-04 | 1.0.10 | Approved requirement registered: **first-launch animated onboarding** (feature E8). Placement proposed: design gate and foundation in Phase 3 (P3-T0, P3-T7, P3-T8, P3-AC10 to AC17), feature scenes with Phases 6 to 10, completeness gate in Phase 11. D-31 to D-33 and R15, R16 added; note on the temporary language chooser added to Phase 1. P1-T1 marked implemented and verified, awaiting review. No onboarding code written. |
| 2026-12-04 | 1.0.11 | **P1-T1 revised** as you directed: the app opens on a placeholder Home with no language screen at launch, and the language is changed in Settings (Home, Settings, Language); the Phase 1 note, behaviour, files and criteria updated to match. **Permanent live-session rule** added as section 9.7. Onboarding still not implemented (Phase 3). |
| 2026-12-04 | 1.0.12 | **P1-T1 closed.** Final verification passed (analyze 0 issues, 30 of 30 tests, debug APK built, installed and launched on the TECNO CM5). Verification record, acceptance criteria and device checks added. No Gradle failure found today; the earlier NDK failure is resolved. Section 9.7 notes that closing the app ends the live session. Phase 2 not started. |
| 2026-12-04 | 1.0.13 | Your approval of P1-T1 recorded; Phase 1 status clarified (exit gate met, P1-T2 to P1-T5 your decision). **Phase 2 preparation:** P2-T1 proposed (not started), D-04 evidence added. Section 9.7 gains the rule to build, install and test on the phone at the end of every task. No code changed. |
| 2026-12-04 | 1.0.14 | **P2-T1 implemented and verified:** application ID and namespace `com.doxora.app`, launcher label `Doxora`, MainActivity moved to the new package, version `1.0.0+1` kept. D-04 decided (record 0001). Verification record added. **New: D-34 (name clearance) and R17**, because a different app named Doxora is published on Google Play. Waiting for your testing and approval. |
| 2026-12-04 | 1.0.15 | **P2-T2 closed:** launcher icon (adaptive and themed layers), notification icon, Android 12 splash and legacy icons, built from the approved SVG files with Petrol as the background and Amber as the accent. Verification record added, stating what I verified on the TECNO CM5 and what I did not (launcher icon, themed icon, mask shapes, notification icon, Android 7 to 11); your acceptance after your own test is recorded. P2-T1 marked approved. No Dart, dependency, manifest or version change. P2-T3 proposed, not started. |
| 2026-12-04 | 1.0.16 | **P2-T3 implemented and verified:** the Dart generator `mobile/tool/gen_tokens.dart`, the generated `mobile/lib/core/design/tokens.g.dart` and the token parity tests (239 of 239 values equal; 41 of 41 tests). **D-09 decided** (token file stays in `design-preview/tokens/`; record 0002). Section 9.3 gains the regeneration command. **Correction:** the APK size in the P2-T2 record was the arm64-only file of the live session; `flutter build apk --debug` is 192.7 MiB. No Android, screen or dependency change. Waiting for your testing and approval; P2-T4 not started. |
| 2026-12-04 | 1.0.17 | **P2-T4 implemented and verified, with limits:** Readex Pro static weights (400, 500, 600, 700) and `OFL.txt` bundled and declared in `pubspec.yaml` (the project had no font files; they come from the designer's repository, hashes verified); `typography.dart` with the Arabic adjustments; a font specimen tool; 20 new tests (61 of 61). **D-10 decided** (record 0003). P2-T3 marked accepted. Not seen: the corrected system-font comparison, the real app's screen after install, airplane mode. Corrections: the font size is 0.27 MiB (not 0.84), and the APK file size on disk is not a reliable measure (section 9.3). No Android, `ThemeData`, screen or dependency change. Waiting for your testing and approval; P2-T5 not started. |
| 2026-12-04 | 1.0.18 | **P2-T4 closed:** approved by you after your test on the TECNO CM5. The record is updated with what I saw afterwards: the comparison with the system font was captured (my first fix did not reach the screen; naming the `sans-serif` family did), and your acceptance is recorded without itemising what you looked at. Still not checked by me: the real app's screen after the install, airplane mode, light mode. **P2-T5 plan prepared, not started.** No code or dependency change except the specimen tool. |
| 2026-12-04 | 1.0.19 | **P2-T5 implemented and verified, with limits:** light and dark `ThemeData` from the tokens (Petrol and Amber unchanged), Readex Pro in all fifteen text slots with the Arabic scale, six theme extensions, an independent `ThemeModeController` with a scope and one "Theme" row in the temporary Settings screen (English, Turkish, Arabic), 62 new tests (123 of 123). P2-AC2 (contrast) and P2-AC5 (reduced motion) evidenced. Record 0004 added. Not seen on the phone: Light mode, the new Settings screens, a restart that keeps Light. My automated phone run was invalid and disturbed your use of the phone; it changed nothing. Waiting for your testing and approval; P2-T6 not started. |
| 2026-12-04 | 1.0.20 | **P2-T6 implemented and verified, with limits:** the direction-aware shared-axis screen transition (registered in `ThemeData` for every platform), the reusable `DoxoraPressFeedback`, the motion API with the distance tokens, and the theme change on the token `slow`; reduced motion honoured; 42 new tests (165 of 165). **One conflict with the token file** (the board's 35% split of the transition) raised and settled by your decision: derived from `fast` and `moderate`. Record 0005 added. Not seen on the phone: the transitions, reduced motion on the device, the theme switch. Waiting for your testing and approval; P2-T7 not started. |
| 2026-12-05 | 1.0.21 | **P2-T7 implemented and verified, with limits:** the 48 icons of the approved set as generated Dart paths (`gen_icons.dart`, `icons.g.dart`, `DoxoraIcon`), with the stroke and the active fill read from `doxora.css`; no dependency; 50 new tests (215 of 215); a one-time comparison with Chrome. **D-11 decided** (record 0006). **P2-T6 marked approved** by you; P2-T5 still waits. Seen on the phone: 43 of the 48 icons (one screenshot, dark mode); not seen: the rest of the sheet. The live session runs the icon sheet. Waiting for your testing and approval; P2-T8 not started. |
| 2026-12-06 | 1.0.22 | **P2-T7 complete:** you reviewed the icons on the TECNO CM5 and approved; status, header and record updated. The P2-T8 plan is presented and waits for your approval; P2-T5 still waits for your approval. Nothing else changed. |
| 2026-12-06 | 1.0.23 | **P2-T8 split into P2-T8a to P2-T8d; P2-T8a implemented and verified, with limits:** nine components and the Material component themes, 27 sizes added to the token file, one decision record (0007), 87 new tests (302 of 302); thirteen deliberate faults caught. Not seen on the phone: the components. The live session runs the component sheet. Waiting for your testing and approval; P2-T8b not started. |
| 2026-12-06 | 1.0.24 | **P2-T8a complete:** you reviewed the components on the TECNO CM5 and approved; status, header and record updated. The P2-T8b plan is presented and waits for your approval; P2-T5 still waits for your approval. Nothing else changed. |
| 2026-12-06 | 1.0.25 | **P2-T8b implemented and verified by tests, with limits:** five list components, 13 tokens added, 80 new tests (382 of 382), twelve deliberate faults caught; APK built; **not seen on the phone by me**. The phone was reconnected: APK installed (`Success`), live session running on the component sheet. Waiting for your testing and approval; P2-T8c not started. |
| 2026-12-06 | 1.0.26 | **P2-T8b: temporary preview built and installed:** the component sheet has Light/Dark and English/Turkish/Arabic switches and every case of the five components; a defect it showed (a very long link in the section header overflowed) fixed with a test; 385 of 385 tests; `tools/check.ps1` OK; preview APK installed on the TECNO CM5. Waiting for your testing and approval; P2-T8c not started. |
| 2026-12-06 | 1.0.27 | **P2-T8b: drawn document pictures in the preview:** four pages (English letter, invoice, Arabic contract, wide receipt) shown in the thumbnails and rows, drawn in the app with its typeface and encoded as PNG (no assets entry: `pubspec.yaml` stays untouched); 399 of 399 tests; `tools/check.ps1` OK; preview APK installed on the TECNO CM5. Waiting for your testing and approval; P2-T8c not started. |
| 2026-12-06 | 1.0.28 | **P2-T8b complete:** you reviewed the components on the TECNO CM5 and approved; status, header and record updated. The P2-T8c proposal is presented and waits for your approval; P2-T5 still waits for your approval. Nothing else changed. |
| 2026-12-06 | 1.0.29 | **P2-T8c implemented and verified, with limits:** four components (snackbar with Undo, dialog for a permanent delete, bottom sheet, determinate progress), four Material themes, 7 sizes added to the token file, a `danger` kind and `autofocus` on `DoxoraButton`, the preview section; 134 new tests (533 of 533), fifteen deliberate faults caught; `tools/check.ps1` OK; normal and preview APKs installed and launched on the TECNO CM5 (screen locked, so **not seen by me**). Waiting for your testing and approval; P2-T8d not started. |
| 2026-12-06 | 1.0.30 | **P2-T8d implemented and verified, with limits:** empty and error states, banner, skeleton (three slow pulses, no shimmer), static scan frame and corner brackets; 19 tokens added; 88 new tests (621 of 621), fifteen deliberate faults caught; `tools/check.ps1` OK; normal and preview APKs installed and launched on the TECNO CM5 (**not seen on the screen by me**). P2-T8c and P2-T8d wait for your testing and approval; P2-T9 not started. |
| 2026-12-07 | 1.0.31 | **Phase 5 work recorded, waiting for your review:** the Files tab (list and grid, search by name, category filter, six orders, selection, rename, share, delete with undo, import, loading, empty and error states) on the Drift storage and the import of 18 formats; `share_plus` and `file_picker` added; 1,005 of 1,005 tests; debug APK installed on the TECNO CM5. Task statuses P5-T1 to P5-T7, the dependency register, D-17 and D-18 and the header updated. The Home screen and the app shell built earlier are noted in the header and are not approved. Nothing is committed. |
| 2026-12-07 | 1.0.32 | **The complete scanner scope (requirement E9) is written into the plan, with no code:** a module map (8.3.1) of five separate modules, the capability map and the memory and quality rules (10.4), feature rows A13 to A19 and E9, a new task P6-T0 (the page store, schema version 2), amendments to P6-T5, P7-T2, P7-T3, P7-T5, P7-T8 and P8-T2, two measurements added to the spikes S1 and S3, acceptance criteria P6-AC13, P7-AC11, P7-AC12, P8-AC13 and P8-AC14, decisions D-35 and D-36, and risk R18. Phases and task numbers are unchanged; every amendment is marked and **Proposed**. It waits for your approval. |
| 2026-12-07 | 1.0.33 | **P6-T0 implemented and verified, waiting for your review; D-35 and D-36 decided by you with conditions:** schema version 2 with the `pages` table (the first real migration, verified on the phone's own database after a backup), the page repository and the page records that keep every original and a separate processed picture; the filter set of D-36 (Original, Color, Grayscale, Black and white, Magic Color optional) written into A8, A13, P7-T3, P7-AC6 and section 10.4; 1,063 of 1,063 tests; no dependency and no Android change. P6-T1 onward wait for the Phase 4 spikes. |
| 2026-12-07 | 1.0.34 | **Spikes S1 and the PDF part of S3 measured on the TECNO CM5, results recorded, choice waiting for you:** camera, PDF creation, and a controlled comparison of a pure-Dart page finder with OpenCV on the same 12 pictures (accuracy, corner error, time, memory, APK size, rejected non-documents, failure causes). Proposal recorded, not decided. Nothing was added to `mobile/`. |
| 2026-12-07 | 1.0.35 | **Scanner Phase A, the pure-Dart image engine `core/image` (P6-T3a), implemented and verified, waiting for your review:** page finding with two confidence measures, perspective with an estimate of the real proportions, the filters, EXIF orientation applied once, a JPEG writer, work off the UI thread; 165 new tests (1,228 of 1,228); measured on the TECNO CM5 (finding the page 16 to 89 ms by size, a saved page 0.9 to 1.2 s, a 50-page session 397 MB and flat); one dependency (`image`), no Android change, no OpenCV. Real-photo accuracy is still unknown. |
| 2026-12-08 | 1.0.36 | **Scanner Phase B recorded and Phase C, detection stability, implemented (P6-T1, P6-T2, P6-T3, readiness half of P6-T4), waiting for your review:** the cause of the jitter found in a real 25.9 s recording on the TECNO CM5 (jumps between different outlines and flicker of confidence, not corner noise); a `PageTracker` with a 1 euro filter, agreement before a page appears, refusal of jumps, a 0.9 s hold and a `steady` signal; on the same real answers jumps over 25 px went from 9 to 0 and the distance behind a moving page from 4.65 to 3.15 px median, with the still jitter 0.2 px higher; 1,356 of 1,356 tests; no dependency added; on-phone numbers after the change still need one recording. |
| 2026-12-08 | 1.0.37 | **P6-T4 second half, auto-capture, implemented and verified, waiting for your test on the phone:** the steady signal of Phase C starts a 700 ms ring on the shutter and the picture is taken when it is full; an Auto-capture toggle and the hint "Hold still" in English, Turkish and Arabic; the same page is not taken twice; the manual shutter is unchanged; 14 new tests (1,370 of 1,370); no dependency and no Android change; Phase C recorded as approved. |
| 2026-12-08 | 1.0.38 | **P6-T5, capture and page stack, implemented and verified, waiting for your test on the phone; P6-T4 approved by you:** every capture is saved as an original and recorded as the next page of a scanned document before the shutter returns (atomic write, nothing left behind on failure); a stack with a count beside the shutter; Done; Close and Back keep the pages; append mode in the session (tested; no screen offers it yet); a message that says how many pages were saved; 27 new tests (1,397 of 1,397); no dependency, no Android change, no database change. Known limit: the Files list shows the scan as an empty PDF until P8-T1. |
| 2026-12-08 | 1.0.39 | **P6-T5b, the read-only scan viewer (new task requested after the phone test), implemented and verified, waiting for your test on the phone; P6-T5 approved by you:** open a saved scan from Files, a grid of its pages, one page full screen with swipe and zoom, "Page 3 of 7", a View action on the message after a scan; Share hidden for a scan with no PDF (rename and delete kept, they work); the row says "N pages"; originals only read (a test checks them byte for byte); 15 new tests (1,412 of 1,412); no dependency, no Android change, no database change. Not launched on the phone because you were in another application. |
| 2026-12-08 | 1.0.40 | **Phase 7 started: P7-T1 recorded as already met by Phase A; P7-T2, the crop editor, implemented and verified, waiting for your test on the phone; P6-T5b approved by you:** Done in the scanner opens the document editor at once; each page shown straightened (preview in memory), Crop and Rotate, a page strip; the crop has four corners, four edge handles, a loupe, a thirds grid, Auto-detect, Full page, Reset crop (the automatic crop), a small result, Apply and Cancel, and the frame can never fold or leave the photo; the automatic crop is saved when a scan is opened; every edit is saved at once as parameters; the SHA-256 of every original is unchanged after 100 edit operations (P7-AC4); 85 new tests (1,497 of 1,497); no dependency, no Android change, no database change. Not launched on the phone because you were in another application. |
| 2026-12-08 | 1.0.41 | **P7-T2, the crop editor, done and approved by you after your test on the TECNO CM5; the plan for P7-T3 (filters and adjustments) is waiting for your review, no code written.** |
| 2026-12-08 | 1.0.42 | **P7-T3, filters and adjustments, implemented, verified on the PC and measured on the TECNO CM5, waiting for your test on the phone (plan and six decisions approved by you):** Filter and Adjust in the editor; Original, Auto, Grayscale, Black and white and the optional Magic Color (never on by itself); a Remove shadows switch; Brightness, Contrast and Sharpness; Reset adjustments back to the capture look without touching crop or turn; tried live as drafts and kept on Apply; small preview while a slider moves, full one when it lifts; two-step preview in the engine; on the phone every look measured is within 150 ms at 1,200 px except everything on at once (172 ms), small preview at most 82 ms, not measured at 1,600 px; the SHA-256 of every original is unchanged after 100 operations; 70 new or changed tests (1,567 of 1,567); no dependency, no Android change, no database change. |
| 2026-12-08 | 1.0.43 | **P7-T3 done and approved by you after your test on the TECNO CM5; sequence changed (decision D-37): P7-T5, then P7-T4, then P8-T1, then P8-T2, then P7-T6, P7-T7 and P7-T8; P7-T5, page management, started with your seven decisions.** |
| 2026-12-08 | 1.0.44 | **P7-T5, page management, implemented, verified on the PC and measured on the TECNO CM5, waiting for your test on the phone (seven decisions approved by you; sequence P7-T5, P7-T4, P8-T1, P8-T2, then P7-T6 to P7-T8):** Files opens the editor with its edits (original photos in the menu); a Pages screen with drag to reorder and the same moves without dragging (also for screen readers), add pages, retake, delete with Undo (the last page takes the scan to the trash, with Undo) and a preview in final order; small thumbnails kept in `thumb/`; every page keeps its edits through every operation; the SHA-256 of every original is unchanged after 100 page operations; on a 50-page scan of 12-megapixel photos on the phone: 0 of 961 frames over 16.6 ms while scrolling (release build), first page at 473 ms the first time and 236 ms after, peak memory 335 MB including the benchmark's own work; 62 new or changed tests (1,629 of 1,629); no dependency, no Android change, no database change. |
| 2026-12-08 | 1.0.45 | **P7-T5 done and approved by you after your test on the TECNO CM5. The export flow is fixed and written into the plan:** Scan, shutter, Done, the editor, Done (new), the completion screen; nothing is exported automatically; the editor is never skipped. P7-T4 (the final render with its cache), P8-T1 (the PDF engine) and P8-T2 (the completion and export experience, which now holds the review screen of P7-T8) amended; P7-T8 reduced to choosing the pages to include; new criteria P7-AC13 and P8-AC15 to P8-AC19 and P8-AC8 amended to five interactions; decisions **D-38** (own PDF writer, decided), **D-39** (Open file, open) and **D-40** (where an export goes and how it is named, decided). P7-T4 started. |
| 2026-12-08 | 1.0.46 | **P7-T4, the final render of a scan with its cache, implemented and verified on the PC; the memory run of a 50-page render on the phone is not complete (reported, not claimed):** one function for the recipe of the preview and the final page; a page with the whole photo and the Original look reuses its original JPEG with a rotation; pages cached under a 16-digit fingerprint (nothing is made twice, only changed pages are made again); atomic writes, one page at a time, progress, cancel that keeps finished pages; the viewer of original photos reads originals; in-place filters (same pixels, tested); the 468 MB of Phase A reproduced and found to be mostly the process's own baseline of 270 to 430 MB, the render adding 30 to 210 MB, the worst case lowered by about 40 MB, the decoder shown not to work on a worker isolate; the manifest report on `open_filex` written (nothing installed or changed); 28 new tests (1,657 of 1,657). |
| 2026-12-08 | 1.0.47 | **P7-T4 recorded as implemented and complete, with its memory target explicitly unresolved (the proposed 400 MB was not met; no memory criterion marked as passed; P8-AC20 added for a later High and Standard comparison on the phone). D-39 decided: `open_filex` is not added, Open file waits for the in-app viewer of P8-T3. D-41 decided: High (200 dpi) default, Standard (150 dpi) optional in the export task, never lowered automatically. The plan for P8-T1 is waiting for your review; no code written.** |
| 2026-12-08 | 1.0.48 | **P8-T1, the PDF engine, implemented and verified on the PC (1,693 of 1,693 tests); installed on the TECNO CM5 but not launched (phone in use); P8-AC6 pending your test of an exported PDF in two viewers, which P8-T2 will make possible.** Own writer (D-38): each JPEG carried byte for byte; Fit to page by default with no margin, A4 and Letter with 10 mm as options; rotations as `/Rotate`; Title in UTF-16 (Turkish, Arabic kept), Producer Doxora, no author or date; only baseline or progressive 8-bit JPEGs of 1 or 3 components that end properly are embedded (the renderer's passthrough applies the same rule); written to a temporary file, checked, then renamed, so cancel or failure never harms an existing PDF; cancel every 128 KB; independent reader and Python check; 50 large pages (171 MB) in about 2.3 s with 1 to 4 MB of growth on the PC. No dependency and no Android change. |
| 2026-12-08 | 1.0.49 | **P8-T1 approved by you.** The sample 50-page PDF is with you for the two-viewer test (P8-AC6 pending). The plan for P8-T2 (completion and export) is written and waits for your approval; no code. |
| 2026-12-09 | 1.0.50 | **The synthetic sample PDF passed your two-viewer test on the TECNO CM5; P8-AC6 recorded as passed for the sample and kept PENDING for a real export from Doxora scans. P8-T2 started** under the approved plan and its six decisions (Share does not save into Files; select mode for image export; Standard re-renders large untouched originals so P8-AC13 applies to High; cancel returns the screen within 1 s while the current page finishes; no remembered choices; the name is applied to the document after any successful export). |
| 2026-12-09 | 1.0.51 | **P8-T2, the completion and export experience, implemented and verified on the PC (1,741 tests); the build is installed on the TECNO CM5 (2026-12-09) but NOT launched, because the phone's screen was off and locked state could not be checked, so open Doxora yourself. Done in the editor opens the completion screen (nothing exported); name, High or Standard, Fit/A4/Letter, page choice for images; Save as PDF (into Files), Share PDF (not added to Files), Export as images; progress, Cancel that returns at once and a next export that waits, errors with Retry; Open file waits for P8-T3. No dependency or Android change.** |
| 2026-12-09 | 1.0.52 | **P8-T2 recorded as done and approved by you after your hands-on test on the TECNO CM5.** Verified acceptance criteria marked passed: P8-AC8, P8-AC14, P8-AC15, P8-AC16, P8-AC17 (export part), P8-AC18, P8-AC19; P8-AC5 and P8-AC10 met so far with their limits; P8-AC13 not passed. **P8-AC6 for a PDF exported by Doxora stays pending** (not stated as tested in two viewers). The plan for P8-T3, the in-app PDF viewer, was written; no code and no dependency. |
| 2026-12-09 | 1.0.53 | **P8-T3 plan approved with seven decisions; the dependency gate was run and FAILED on one point, so P8-T3 is stopped for your decision.** Passed: package and PDFium hashes verified, the Android release build, the merged manifest (one added non-exported activity, permissions unchanged), 16 KB alignment. Failed: with `pdfrx` in the project `flutter test` and `dart run` cannot run on this Windows PC (the PDFium hook needs the C++ build tools). The project was restored to its state before the gate; the phone has the P8-T2 build; the PDF opening on the phone was not done (phone in use). Three options are recorded. |
| 2026-12-10 | 1.0.54 | **P8-T3, the in-app PDF viewer, recorded as implemented and verified on the TECNO CM5 (release APK of 2026-12-10), waiting for your approval.** Gate resolved by Option A (ADR 0010). Passed: opening of 12, 50 and 200 pages (first page with content by 0.4 s, 1.3 s and 1.4 s, upper bounds), memory flat while scrolling (about 590 MB PSS for 200 pages), go to page including Arabic-Indic digits, links and selection off, protected files (wrong and right password, not kept, not in the app's log), damaged file, the three entry points, Turkish and Arabic pages, right-to-left mirroring, originals unchanged (SHA-256 in Download before and after; byte comparison with the library before and after viewing). `flutter analyze` clean, 1,814 tests pass. **TalkBack deferred to the Hardening phase by your decision.** Not tested: frame rate, share content, a 16 KB device, the APK signature. P8-AC10 re-checked and holds; P8-AC17 "Open file" now works. The plan for P8-T4 was written; no code. |
| 2026-12-10 | 1.0.55 | **P8-T3 approved by you** after the device verification and the SHA-256 check; **TalkBack deferred to Phase 11, P11-T6 (D-43).** **P8-T4 (merge): plan approved with six decisions (D-42):** protected inputs through the existing password sheet with a notice before the merge, no duplicate documents, the Home shortcut waits for P8-T10, drag and drop with Move Up and Move Down, the name "<first file> - Merged", at most 20 files with a check of space, memory and size before the merge. A memory spike of the save path (`encodePdf` keeps the result in memory) comes before the final plan; no code and no dependency. |
| 2026-12-10 | 1.0.56 | **P8-T4 memory spike done on the TECNO CM5 (isolated app, nothing in the project changed, no dependency added) and recorded as ADR 0011 (proposed).** `encodePdf` of `pdfrx` keeps the result in memory: a merge of 12 + 50 pages (203 MB) peaked at 993 MB PSS. `saveTo` (in the approved package, PDFium and the hook unchanged) peaked at 465 MB for the same merge and 877 MB for 12 + 50 + 200 pages (421 MB, 262 pages, 29.8 s), needs about twice the result in free disk (802 MB at the peak), cancels in under 0.2 s and leaves no file. A protected input merges into an unprotected result. Proposed pre-merge checks: free disk 2 x S + 5 % + 50 MB and available memory 2 x S + 150 MB, where S is the sum of the input sizes. The final plan waits for your approval; no code. |
| 2026-12-10 | 1.0.57 | **P8-T4 final plan approved by you; ADR 0011 accepted.** `saveTo`, not `encodePdf`; initial limits for space and memory (2 x S + 5 % + 50 MB, 2 x S + 150 MB), read with `StatFs` and `ActivityManager.MemoryInfo` through one Kotlin channel (no manifest change); password confirmation after the inputs are open and before the merge; the order of the selection in Files; 20 files never raised; no Home shortcut; no dependency. Implementation started, in stages. |
| 2026-12-10 | 1.0.58 | **P8-T4, PDF merge, recorded as implemented and tested on the TECNO CM5, waiting for your approval.** Merge from Files (order of the selection) and Tools, drag and drop and Move up and down, protected inputs with the question about an unprotected result, damaged input, cancel, resource refusals (needs 3.1 GB, 2.7 GB available; needs 2.5 GB, 2.4 GB available), limit of 20, originals unchanged; 1,894 tests pass. **Measured: the 421 MB merge took about 19 s and peaked at 1,010 MB PSS (+783 MB), went back to 230 MB at once, and once in three big runs the system killed four cached background processes; this is stated as a risk, the limits are unchanged and ADR 0011 carries the numbers.** Not measured in Doxora: a cancel while writing (the 190 ms is from the isolated spike). Not tested: a 20-file merge carried out, a full disk, text-only PDFs. The 1.5 GiB test document is in the app's trash, which cannot be emptied yet. Measurement files kept in `docs/measurements/p8-t4/`. |
| 2026-12-11 | 1.0.59 | **P8-T4 approved by you** after the device tests of 2026-12-10 (the verification record, the measured limits and the risk it states stay as written). P8-T5, split, is next: the plan is written for your review; no code and no dependency. |
| 2026-12-11 | 1.0.60 | **P8-T5 (split): your ten decisions recorded as PROPOSED (D-44, ADR 0012).** Two modes (ranges, Every page), ranges with Arabic and Western digits and refusal of overlapping, repeated, empty and out-of-range ranges, names with `_part_001` or the original page number, protected files through the existing sheet with the notice, the original never changed, all or nothing, Undo that restores all the outputs, reuse of the P8-T4 parts, no dependency and no permission. The spike on the TECNO CM5 (200 pages, Every page; PSS, time, space) comes before any limit; no code. |
| 2026-12-11 | 1.0.61 | **P8-T5 spike run on the TECNO CM5 (isolated app, nothing in the project changed, no dependency added) and the limits proposed in ADR 0012 (still proposed).** Every page on the 200-page file: 200 outputs in 13.0 s, PSS flat at about 285 MB (the open source), outputs +0.04 % against the source, every output reopened correctly, a cancel between outputs stopped in 47 ms with nothing left. Other files: scans +0.01 % to +0.02 %, a small text file with fonts x 2.8, **a worst case (200 pages sharing one 3 MB picture) x 196 in 65.8 s**; 20 ranges of 10 pages 13.6 s. Proposed: memory S + 150 MB, space 1.1 x S + 50 MB with a guard while the outputs are made, a growth warning (for your decision), at most 200 outputs, every output reopened. Not measured: more than 200 outputs, a protected source, a disk that fills. Measurements in `docs/measurements/p8-t5/`. No code. |
| 2026-12-11 | 1.0.62 | **P8-T5 (split): plan, limits and growth warning approved by you; ADR 0012 accepted, D-44 decided.** Names `<name>_part_001` and `<name>_page_007`, the result screen deletes all the outputs with one Undo, the limits of the spike. Implementation started, in stages. |
| 2026-12-11 | 1.0.63 | **P8-T5 (split) implemented; not yet tested on the phone.** Ranges and Every page, names `_part_001` and `_page_007`, limits of ADR 0012 (memory S + 150 MB, space 1.1 x S + 50 MB, the guard while the outputs are made, the growth question, at most 200 outputs, every output reopened), all or nothing, a result screen that deletes all the outputs with one Undo; `savePages` added beside `save` in the assembler (Merge unchanged, its tests pass unmodified). 2,005 tests pass, analyze clean, Release APK built (arm64, 31 MB). No dependency, no permission. The device tests are pending a connected phone. |
| 2026-12-12 | 1.0.64 | **P8-T5 (split) approved by you** after your tests on the TECNO CM5 (status Done). P8-T6, rotate pages, is next: the investigation and the plan are written for your review; no code, no dependency. |
| 2026-12-12 | 1.0.65 | **P8-T6 (rotate pages): your nine decisions recorded (D-45), P8-T6b (reorder) split from it, and the spike run on the TECNO CM5 (isolated app, nothing in the project changed, no dependency added); ADR 0013 proposed.** Rotating through the page's `/Rotate` and saving the opened document in place keeps bookmarks, page labels, forms, title and author, links, and the exact content and image data; the createNew path of Merge and Split does not. Protection is kept in place (RC4, AES-128, AES-256 tested); a digital signature is broken by a full save and kept for its signed revision by an incremental save. 200 pages and 218.6 MB: 23.9 s, PSS 278 MB, disk about 2 x S; cancel in 68 ms. Measurements in `docs/measurements/p8-t6/`. No code.
| 2026-12-12 | 1.0.66 | **P8-T6 (rotate pages) implemented, tested on the PC, not yet on the phone.** Pages are turned in the opened document itself and saved with `saveTo` (a signed file incrementally), so bookmarks, page labels, forms, title, links and protection are kept; a page grid with the turn drawn on each page, select, turn left/right, a button on each page, Undo, Redo and Reset before saving; a new document each time (`<name> - Rotated`), the original never opened for writing; a signed file is detected by reading `/ByteRange` and the person must agree, in words that do not claim the signature stays valid; the open document is handed to the tool (memory about S, password asked once); memory S + 150 MB and disk 2 x S + 5 % + 50 MB (4 x S + 10 % + 50 MB when signed); the result is opened again and every page's rotation, the bookmarks and the protection are compared; delete the new file with one Undo. The Tools row is now "Rotate pages". 2,113 of 2,113 tests pass, analyze clean, Release APK built (arm64, 31 MB) and installed. No dependency, no permission, no Manifest change.
| 2026-12-12 | 1.0.67 | **P8-T6 (rotate pages) done.** Tested on the TECNO CM5 on 2026-12-12 (record `docs/measurements/p8-t6/device/README.md`): 12 pages, 200 pages (208 MB, about 17 s) and 262 pages (401 MB, about 13 s) turned correctly; cancel leaves nothing; Undo, Redo, Reset; delete the new file and Undo; a protected file stays protected; a signed file warns before saving and the new file is never presented as signed; a damaged file is refused; the five originals are byte for byte unchanged; no crash. Your own test opened the result correctly in an independent PDF viewer (recorded as passed on your word). Not tested and not claimed: the bookmarks, links and comments of the result read on the phone (accepted by you as not blocking), files above 401 MB, the low-space and low-memory refusals, AES and signed-and-protected files. P8-T6b (reorder) is next; the plan is for your review and nothing is built. |
| 2026-12-13 | 1.0.68 | **P8-T6b (reorder pages) completed.** The first build could not move pages (the engine saves "no change" for pages moved inside one document); the approved fix imports the pages into a new document in the chosen order, refuses a protected file before anything is made, and checks each place of the result by text, size and rotation. On the TECNO CM5 the order of the result was read with an independent reader and matches the chosen order; the original is unchanged; cancel leaves nothing; 200 pages (208 MB) took about 21 s with a peak of 603 MB. Known limits recorded: the new file does not keep bookmarks, page labels, forms, title and author, language, tag structure or the destination of internal links (web links and notes are kept), the on-screen note names only bookmarks, page labels and form fields, a text file can grow, nothing above 208 MB was tried. 2,160 tests pass. P8-T7 is next; the plan is for your review and nothing is built. |
| 2026-12-13 | 1.0.69 | **P8-T7 (extract and delete pages) completed.** One screen with Extract and Delete, a new document made from the pages to keep with `savePages` (the engine cannot remove pages inside one document), a protected file refused before anything is made, a signed file asked about first, and a note before saving of what the new file does not keep. On the TECNO CM5 the pages of each result were read with an independent reader and are the right ones; the original is unchanged; cancel leaves nothing; 200 pages (208 MB) took about 10 s and 401 MB about 22 s. Limits recorded: what the new file does not keep (as in Reorder), a text file can grow, and the memory at the run is about 2.5 times the file (peak PSS 610 MB for 208 MB, about 1,012 MB for 401 MB) while the guard counts the file plus 150 MB only. 2,221 tests pass. P8-T8 is next; the plan is for your review and nothing is built. |
| 2026-12-13 | 1.0.70 | **P8-T8 (compress PDF) completed.** The spike (`docs/measurements/p8-t8`) showed the images of a PDF can be written again with the current engine and no new dependency, keeping everything else when the document is saved in place; the tool does that for the three agreed levels (Light 220 dpi / 85, Balanced 150 / 70, Strong 110 / 50), makes a new document, shows the size before and after and the saving, refuses a file that does not get at least 5% smaller, a protected file and a file above 250 MB, asks before a signed file, and keeps the memory to one open document with a limit on the size and the phone's space and memory. On the TECNO CM5: the text scan saved 54% (Balanced) and 75% (Strong), the Arabic page is legible, a file with bookmarks, links, labels, form and metadata kept them all, the 200-page 208 MB noisy scan saved 24% in 98 s with a peak of 553 MB, cancel leaves nothing, the originals are unchanged. Limits recorded: Light does nothing on a scan already at 220 dpi and was not tried on 300 dpi or more, memory is about 2.7 times the file against a guard of twice the file plus 150 MB, nothing above 208 MB was compressed, there is no estimate of the size before the work. Two codes were added to `ToolErrorCode` (the file is too large; nothing gets smaller) and `saveDocument` to the page assembler. 2,299 tests pass. P8-T9 is next; the plan is for your review and nothing is built. |
| 2026-12-13 | 1.0.71 | **Phase 8 scope closed by your decisions of 2026-12-13.** P8-T9 (PDF to images), P8-T13 (Play Console) and P8-T14 (onboarding scene) are deferred to after release 1.0 (B7 becomes "post 1.0"; a note records that Play needs the closed test before production access if the account is personal, D-05 still open); P8-T12 is deferred to the final test (its P8-AC9 runs test the scan, export and share loop, which no PDF tool depends on); P8-T11 is merged into P8-T10. **P8-T10 implemented:** the Tools tab lists the six tools that exist and nothing else, the Home shortcuts Merge, Split and Compress open the real tools, "All tools" goes to the Tools tab, the "Images to PDF" shortcut was removed (no such tool; it was not working from Tools either). 2,308 tests pass, analyze and format clean, Release APK built (299563e6…); **the device test is pending and nothing is claimed for it**; not approved yet. |
| 2026-12-13 | 1.0.72 | **P8-T10 and P8-T11 completed, tested on the TECNO CM5 and accepted by you** (APK `299563e6…1fa`, hash equal on the phone; Home, three shortcuts, All tools, six Tools rows, Back, other tabs, Settings all passed; logcat 0 FATAL, 0 ANR; record `docs/measurements/p8-t10/device/README.md`). Images to PDF is not in Tools because it never worked there (no tool; row removed). D-20 and B10 recorded as decided (policy of P8-T11, reviewed in the code). **Phase 8 closed for the 1.0 scope:** T9, T13, T14 deferred to after 1.0, T12 to the final test; M3 is not tagged: it needs the P8-AC9 runs and the internal test track, both deferred. Nothing is committed. |
| 2026-12-18 | 1.0.73 | **P9B (OCR quality and document layout) built and tested on the computer; device test pending.** Audit, measurements on a generated corpus (14.5 % -> 2.7 % mean character error on clean pages, 13.7 % -> 8.4 % on the photo variants; Arabic photos stay weak), settings kept or dropped, layout analysis, database 4 (layout and correction stored apart from the text as read), organised and original views, correction, text file of the organised text. Record 0017 and `docs/measurements/p9b-ocr-layout/`. P9-T3 to P9-T6 rows updated. Nothing committed. |
| 2026-12-27 | 1.0.74 | **Final technical stage, on the computer; device test pending.** OCR corrected and measured on 22 real pages (11.2 % -> 9.9 % mean character error, simulated photos 14.8 % -> 11.4 %, kept apart from the generated corpus), assistant limit after 15 questions corrected, large Arabic text no longer cut off, 2,675 tests pass, Release APK `5f9ee92d…36a3adbe`. Record in Phase 9; report `docs/measurements/p9b-ocr-layout/real/README.md`. Nothing committed. |
| 2026-12-28 | 1.0.75 | **Device test of the final build on the TECNO CM5.** Installation, OCR in three languages, PDF tools and the live assistant passed; a scan saved with this build is not confirmed; three points to settle before the university hand-in (that scan, the uncommitted source code, secrets kept out of the package). Record in Phase 9; report `docs/measurements/final-device-2026-12-28/README.md`. No code changed, nothing committed. |
| 2026-12-28 | 1.0.76 | **Source code saved in a local commit, not pushed.** Before it: two old local Git objects with the real Gemini key deleted (they were in no commit of the project and never pushed; history not rewritten), and `.gitignore` extended for environment files, access codes and APK files. No app or backend source changed. |
| 2026-12-28 | 1.0.77 | **Roadmap brought up to date with version 1.0.0; documentation only, no code changed.** New opening summary, status block and section 6.0 (what exists, what was tested, what was not). Feature list and the status of phases and tasks updated from the code, the tests and the existing records; BUILT, BUILT IN PART and NOT BUILT added to the status words. Records added for the motion system, the Document Assistant and the publication of commit `eb8923a` on GitHub. The earlier status block is kept in Appendix F; no earlier record was changed. The root `README.md` is new and `mobile/README.md` replaces the Flutter template. |

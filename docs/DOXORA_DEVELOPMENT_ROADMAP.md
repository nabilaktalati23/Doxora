# Doxora Development Roadmap

> The single source of truth for the Doxora project, from the current state to the first production release on Google Play and beyond. Every task, decision and status change is recorded here.

| Field | Value |
|---|---|
| Document version | 1.0.8 (phase structure approved 2026-12-03; budgets and thresholds marked **proposed** remain proposed) |
| Last updated | 2026-12-04 |
| Current phase | Phase 0, Project safety and baseline: all tasks (P0-T1 to P0-T8) and acceptance criteria met; awaiting your approval to close |
| Current task | P0-T6, Off-machine backup: **done**, verified by a fresh clone from GitHub (record under Phase 0; commit hash recorded in the next update). Waiting for your approval to close Phase 0. |
| Next task | Not yet chosen. Phase 0 is ready to close. Then P1-T1, Language foundation (scope approved on 2026-12-03, see Phase 1), when you approve. |
| Reference device | TECNO CM5 (retail name CAMON 40), Android 16 (API 36), arm64-v8a, about 7.5 GiB RAM, 4 KB memory pages. Verified over `adb` and `flutter devices` on 2026-12-04. |
| Released versions | None |

## Executive summary

**Vision.** Doxora is a smart document and PDF assistant for Android. It scans paper, straightens and cleans it, turns it into PDFs and searchable text in **Arabic, Turkish and English**, and keeps everything organised. All of it runs on the phone, with no account, and nothing leaves the device without an explicit yes.

**Where the project stands.** The Flutter starter app, an empty FastAPI skeleton and the approved design assets (brand, motion, tokens, six screen previews) exist. **No product feature is implemented yet.** The identity (Petrol and Amber, Readex Pro, the scan-lock animation) is approved and verified for contrast in light and dark.

**Release scope**

| Release | Contents | Phase |
|---|---|---|
| MVP, internal alpha | Scan with live edge detection, multi-page sessions, crop and enhance, images to PDF, merge, split, compress, rotate, reorder, extract, import and preview PDFs, library, share; three interface languages with correct right-to-left; light, dark and reduced-motion support | 8 |
| **1.0, Google Play** | Everything above, plus on-device OCR for Arabic, Turkish and English, search inside document text, searchable PDF, filters, trash, multi-select, "Open with Doxora", storage management, tablet layouts. No `INTERNET` permission. | 11 |
| 1.1, optional | Stateless FastAPI service for higher-accuracy online OCR, used only with consent for each request and **off by default** | 12 |
| 1.x, deferred | Extraction of dates and amounts, classification, tables, summarisation; separate approval required | 13 |

Not planned: accounts, advertising, analytics SDKs, automatic uploads. Open product decisions (folders or tags, password-protected PDFs, app lock, business model) are listed in section 13.

**Phases**

| # | Phase | Outcome |
|---|---|---|
| 0 | Project safety and baseline | Git history, verified fresh-clone build |
| 1 | Flutter foundation and localization | English, Turkish, Arabic with correct RTL; language chooser |
| 2 | Brand identity and design system | Tokens, fonts, themes and core components in Flutter |
| 3 | App shell, settings and Home | Branded, accessible navigation and Home |
| 4 | Technical spikes | Measured decisions for camera and detection, OCR, PDF and search |
| 5 | Local data foundation | Documents persist on the device; Files list |
| 6 | Smart scanner | Capture, live detection, multi-page, signature animation |
| 7 | Image processing | Perspective, crop, filters; non-destructive edits |
| 8 | PDF engine and tools | **MVP**: scan to PDF to library to share |
| 9 | On-device OCR and search | Three-language OCR, search inside documents, searchable PDF |
| 10 | Document manager completion | Feature-complete library; beta |
| 11 | Hardening and release | Security, accessibility, store listing, **v1.0 on Google Play** |
| 12 | Optional backend and online OCR | Consented online OCR (1.1) |
| 13 | Advanced intelligence | Deferred past 1.0 |

**How we work.** One small task at a time: I propose it, list the files that will change and why, you approve, I implement only that, test and report, and we update this roadmap. No phase starts without approval. Detail is in sections 9 to 11; the open decisions are in section 13.

## 1. How to read and maintain this document

**Status vocabulary.** The words below are used consistently. A feature is never described with a stronger word than it has earned.

| Status | Meaning |
|---|---|
| IMPLEMENTED | Exists in product code (`mobile/` or `backend/`), its phase acceptance criteria are met, and the work has been reviewed and approved. |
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

1. **Offline-first.** Every v1.0 feature works with no network. Version 1.0 is intended to ship without the `INTERNET` permission, which makes the privacy claim verifiable by anyone who inspects the app.
2. **Privacy-first.** No accounts, no analytics, no advertising identifiers, no third-party SDKs that phone home. Documents live in app-private storage. Nothing is uploaded automatically. Any online processing (Phase 12) needs explicit, per-request consent and states what is sent and where.
3. **Three languages, equally.** English, Turkish and Arabic are designed together. Interface language and OCR language are independent. The brand name is **Doxora** in every language.
4. **Few taps.** A single-page scan to saved PDF takes four taps. Defaults carry the work.
5. **Non-destructive.** Original photos are never modified. Crop, filter and rotation are parameters applied on export.
6. **Honest feedback.** Determinate progress where work is measurable, clear errors with a recovery action, undo instead of confirmation where possible.
7. **Calm and precise.** One dominant action per screen. Motion confirms what happened or what was found, and nothing else.
8. **Small and boring dependencies.** Few packages, each justified, licence-checked and pinned. No dependency is added without approval.
9. **Reduced motion and accessibility are requirements,** not later improvements.

## 5. Feature inventory

Status at the time of writing: **no product feature is implemented.** The "Design" column shows what has been designed in `design-preview/`. The "Release" column is the planned first release containing the feature.

Releases: **MVP** = internal alpha (end of Phase 8); **1.0** = first production release (Phase 11); **1.1** = optional online processing (Phase 12); **1.x** = later (Phase 13).

### A. Smart scanner and image processing

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| A1 | Camera capture with a custom interface | MVP | DESIGNED | PLANNED |
| A2 | Live document edge and four-corner detection | MVP | DESIGNED | PLANNED |
| A3 | Auto-capture when the page is stable | MVP | DESIGNED | PLANNED |
| A4 | Multi-page scanning session | MVP | DESIGNED | PLANNED |
| A5 | Import photos from the gallery | MVP | Not designed | PLANNED |
| A6 | Perspective correction | MVP | DESIGNED | PLANNED |
| A7 | Crop editor with draggable corners and loupe | MVP | DESIGNED | PLANNED |
| A8 | Enhancement filters (Auto, Document, Grayscale, Black and white) | MVP | DESIGNED | PLANNED |
| A9 | Shadow removal, brightness, contrast | MVP | DESIGNED | PLANNED |
| A10 | Rotate pages | MVP | DESIGNED | PLANNED |
| A11 | Reorder, delete and add pages | MVP | DESIGNED | PLANNED |
| A12 | Signature scan-frame animation and haptics | MVP | DESIGNED (motion board) | PLANNED |

### B. PDF tools

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| B1 | Images to PDF, save and share | MVP | DESIGNED | PLANNED |
| B2 | Merge PDFs | MVP | DESIGNED | PLANNED |
| B3 | Split PDF | MVP | Not designed | PLANNED |
| B4 | Compress PDF | MVP | DESIGNED | PLANNED |
| B5 | Rotate and reorder pages | MVP | Not designed | PLANNED |
| B6 | Extract or delete pages | MVP | Not designed | PLANNED |
| B7 | PDF to images | 1.0 | Not designed | PLANNED |
| B8 | Import and preview PDFs | MVP | Not designed | PLANNED |
| B9 | Searchable PDF (invisible text layer from OCR) | 1.0 | DESIGNED (entry point) | PLANNED |
| B10 | Password-protected PDFs | OPEN (decision D-20) | Not designed | PLANNED |

### C. OCR

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| C1 | On-device text recognition for Arabic, Turkish and English | 1.0 | DESIGNED | PLANNED |
| C2 | View recognised text with per-paragraph direction | 1.0 | DESIGNED | PLANNED |
| C3 | Copy and export as text file | 1.0 | DESIGNED | PLANNED |
| C4 | Find within recognised text | 1.0 | DESIGNED | PLANNED |
| C5 | OCR language chosen independently of interface language | 1.0 | DESIGNED | PLANNED |
| C6 | Low-confidence word marking and correction | 1.0 | DESIGNED | PLANNED |
| C7 | Language pack management | 1.0 | Not designed | PLANNED |

### D. Document manager

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| D1 | Browse recent and all documents (list and grid) | MVP | DESIGNED | PLANNED |
| D2 | Search by name | 1.0 | DESIGNED | PLANNED |
| D3 | Search inside document text | 1.0 | DESIGNED | PLANNED |
| D4 | Filter by type, date and source; sort | 1.0 | DESIGNED | PLANNED |
| D5 | Rename and delete with undo; trash | MVP (basic), 1.0 (trash) | DESIGNED | PLANNED |
| D6 | Organise (folders or tags) | OPEN (decision D-19) | Not designed | PLANNED |
| D7 | Document details | 1.0 | Not designed | PLANNED |
| D8 | Share as PDF, images or text | MVP | DESIGNED | PLANNED |
| D9 | "Open with Doxora" for PDFs and images from other apps | 1.0 | Not designed | PLANNED |
| D10 | Storage usage and cleanup | 1.0 | Not designed | PLANNED |
| D11 | Multi-select actions (merge, share, delete) | 1.0 | DESIGNED | PLANNED |

### E. Platform and experience

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| E1 | Interface languages English, Türkçe, العربية: first-launch choice, settings, instant switch, persistence | MVP | Specified | PLANNED (Task P1-T1) |
| E2 | Correct right-to-left layout and mixed-script text | MVP | DESIGNED | PLANNED |
| E3 | Light, dark and system themes from the approved tokens | MVP | DESIGNED | PLANNED |
| E4 | Reduced-motion support | MVP | DESIGNED | PLANNED |
| E5 | Android per-app language setting | 1.0 | Not designed | PLANNED |
| E6 | Settings, privacy statement, open-source licences | MVP | Not designed | PLANNED |
| E7 | Tablet and foldable layouts (navigation rail) | 1.0 | Specified | PLANNED |

### F. Optional backend

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| F1 | FastAPI service, stateless, no document storage | 1.1 | Not designed | PLANNED (skeleton directories only) |
| F2 | Online OCR with per-request consent | 1.1 (earlier if gate G-OCR fails) | Consent UX not designed | PLANNED |
| F3 | Capabilities endpoint and client negotiation | 1.1 | n/a | PLANNED |

### G. Advanced document intelligence

| ID | Feature | Release | Design | Implementation |
|---|---|---|---|---|
| G1 | Dates, amounts and names extraction | 1.x | Not designed | DEFERRED |
| G2 | Document classification | 1.x | Not designed | DEFERRED |
| G3 | Table extraction | 1.x | Not designed | DEFERRED |
| G4 | Summarisation | 1.x | Not designed | DEFERRED |

## 6. Current project state

Verified from the repository, the toolchain and the connected environment on **2026-12-03**. Nothing in this section is assumed.

### 6.1 What exists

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

### 6.3 What does not exist yet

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

## 10. Phase overview

### 10.1 Phases in order

| Phase | Name | Size | Release | Depends on | Exit gate |
|---|---|---|---|---|---|
| 0 | Project safety and baseline | S | n/a | none | First commit exists; a fresh clone builds |
| 1 | Flutter foundation and localization | M | n/a | 0 | Three-language chooser works, persists, RTL correct |
| 2 | Brand identity and design system implementation | L | n/a | 1 | Tokens, fonts, themes, components verified by tests |
| 3 | App shell: navigation, settings, Home | M | n/a | 2 | Branded, accessible shell on the device |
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
| M0 Baseline | End of Phase 0 | Project is under version control and reproducible |
| M1 Foundation | End of Phase 3 | A branded, localized, accessible shell exists |
| M2 Decisions | End of Phase 4 | Technical unknowns replaced by measured decisions |
| M3 MVP alpha | End of Phase 8 | Scan, edit, PDF, library and share work end to end; internal testing track |
| M4 Beta | End of Phase 10 | Feature-complete for 1.0; closed testing |
| M5 v1.0 | End of Phase 11 | Production release on Google Play |
| M6 v1.1 | End of Phase 12 | Optional consented online OCR |

---

## 11. Phases

Every phase lists the same nine items. Acceptance criteria are numbered (for example P1-AC3) so reports can cite them. Thresholds marked **proposed** are calibrated in Phase 4 and fixed by a decision record.

### Phase 0: Project safety and baseline

| | |
|---|---|
| Status | **All tasks and acceptance criteria met; awaiting your approval to close.** Initial commit `7f489d0` (baseline plus roadmap, repository-local identity); fresh-clone build verified (P0-T2); line-ending policy `d5da8fe` (P0-T4); decision-record template and architecture pointer `ad9bb54` (P0-T5); off-machine backup on a private GitHub remote (P0-T6); reference device verified `84dbd8f` (P0-T7); local check script `5762808` (P0-T8). |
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

---

### Phase 1: Flutter foundation and localization

| | |
|---|---|
| Status | Planned. Scope of P1-T1 approved on 2026-12-03, to start after Phase 0. |
| Size | M |
| Depends on | Phase 0 |

**Objective.** Replace the counter starter with a minimal Doxora app that supports **English, Turkish and Arabic only**, switches language instantly without a restart, persists the choice, handles right-to-left correctly and keeps the brand name unchanged. No design system, fonts, themes or navigation yet.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P1-T1 | **Language foundation** (approved scope, below) | Approved scope, waiting for Phase 0 |
| P1-T2 | Plural, number and date rules: ICU plurals in the ARB files (Arabic has six plural forms), Western numerals by default, tests for all three languages | Proposed |
| P1-T3 | Mixed-script helper: isolate Latin runs (names, sizes, numbers) inside Arabic text; brand-name rule; tests | Proposed |
| P1-T4 | Android per-app language (locale configuration so Android 13+ lists English, Turkish, Arabic). Touches `mobile/android/`, so it needs its own approval | Proposed (feature E5) |
| P1-T5 | Native-speaker review process for Turkish and Arabic strings, recorded per release | Proposed (D-30) |

**P1-T1 specification (approved with adjustments)**

- **Dependencies approved:** `flutter_localizations` (SDK), `intl`, `shared_preferences`. **`flutter_riverpod` is not added.** The language controller is a lightweight `ChangeNotifier` or `ValueNotifier`. State management is revisited in Phase 3 (D-07).
- The existing `material_ui` dependency is preserved. Verified facts: `material_ui` exports its own `GlobalMaterialLocalizations`; its `delegates` list contains the Cupertino, Material and Widgets delegates; it ships Material strings for English, Turkish and Arabic. `flutter_localizations` still builds its Material delegate on the **deprecated** `package:flutter/material.dart`.
- **Explicit delegates:** `[AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates]`, with `GlobalMaterialLocalizations` from `material_ui`. The generated `AppLocalizations.localizationsDelegates` list is **not** used, because it would pair the app with the deprecated SDK delegate and leave built-in widget text in English.
- **Locales:** English, Turkish, Arabic only. On the **first launch only**, the device language is used if it is one of the three, otherwise English. After that the stored choice always wins; changing the device language never overrides it.
- **Behaviour:** a language screen with rows "English", "Türkçe", "العربية" in their own scripts, never translated. Choosing one switches the whole app at once, with no restart, and the layout flips for Arabic. Continue stores the choice and shows a placeholder.
- **Brand name:** `kBrandName = 'Doxora'` in `lib/core/brand/brand.dart`, drawn left to right in every language, absent from every ARB file.
- **Persistence:** `shared_preferences`, loaded before `runApp`.
- **Android configuration is preserved:** no change under `mobile/android/`.

**Technical implementation details.** `l10n.yaml` points `gen_l10n` at `lib/l10n/` (this SDK writes generated files there). The controller is created in `main`, handed to the app widget and listened to by `MaterialApp.locale`. A test reads the three ARB files and asserts identical keys and no brand name. Copy for the four strings (title, hint, continue, placeholder) is in the P1-T1 proposal and needs native review before release.

**Expected folders and files.**

| Created | Modified |
|---|---|
| `mobile/l10n.yaml`; `mobile/lib/l10n/app_en.arb`, `app_tr.arb`, `app_ar.arb` and the generated `app_localizations*.dart`; `mobile/lib/app/app.dart`; `mobile/lib/core/brand/brand.dart`; `mobile/lib/core/locale/locale_controller.dart`; `mobile/lib/features/onboarding/language_selection_screen.dart`; `mobile/test/l10n_parity_test.dart` | `mobile/pubspec.yaml` (three packages, `flutter: generate: true`), `mobile/lib/main.dart`, `mobile/test/widget_test.dart` (becomes the language-switch test) |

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

---

### Phase 2: Brand identity and design system implementation

| | |
|---|---|
| Status | Planned |
| Size | L |
| Depends on | Phase 1 |

**Objective.** Turn the approved identity into code that every later screen inherits: tokens, bundled fonts, light and dark themes, motion primitives, icons and core components, verified by tests, plus the app's real name and icon.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P2-T1 | Identity housekeeping: choose and set the application ID (D-04; permanent after publication), set the launcher label to "Doxora", set the version scheme | Proposed. Touches `mobile/android/`, needs approval |
| P2-T2 | Launcher icon (adaptive: background, foreground, monochrome), notification icon, Android 12 splash, from `design-preview/brand/svg/` | Proposed. Touches `mobile/android/` |
| P2-T3 | Token pipeline: generate Dart constants from the token file; tests prove parity (D-09) | Proposed |
| P2-T4 | Bundle Readex Pro static weights (400, 500, 600, 700) with the OFL text; verify Arabic joining and Turkish glyphs on the device (D-10) | Proposed |
| P2-T5 | Light and dark `ThemeData` plus theme extensions for colours, spacing, radius, elevation and motion | Proposed |
| P2-T6 | Motion primitives: durations and curves from tokens, press feedback, direction-aware page transition, reduced-motion switch | Proposed |
| P2-T7 | Icon set delivery (D-11) | Proposed |
| P2-T8 | Core components: buttons, icon buttons, chips, fields and search, segmented control, list row with document thumbnail, switch, slider, snackbar, bottom sheet, dialog, progress, empty and error states, skeleton, static scan-frame painter | Proposed (several tasks) |
| P2-T9 | Debug-only token and component gallery; golden tests in light, dark, left-to-right and right-to-left | Proposed |
| P2-T10 | Design guard tests: no hard-coded colours, radii, durations or user-visible strings outside their homes | Proposed |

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

---

### Phase 3: App shell: navigation, settings and Home

| | |
|---|---|
| Status | Planned |
| Size | M |
| Depends on | Phase 2 |

**Objective.** A branded, accessible, bilingual app shell with the approved navigation (Home, Tools, Files, plus a Scan action) and a Home dashboard, using no mock features.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P3-T1 | Decision records for navigation and state management (D-07, D-08), evaluated against real needs | Proposed |
| P3-T2 | Shell: three-tab navigation bar below 600 dp, navigation rail from 600 dp, tab state preserved, predictive back | Proposed |
| P3-T3 | Home: welcome line, privacy line, hero scan card with the corner frame, tool shortcuts, recents (empty state until Phase 5) | Proposed |
| P3-T4 | Settings: language (reusing Phase 1), theme (system, light, dark), about, open-source licences, privacy statement | Proposed |
| P3-T5 | Tools and Files tabs: honest empty states. A **tool registry** lists only implemented tools; nothing is shown as available before it works | Proposed |
| P3-T6 | Accessibility and responsive pass: semantics labels, 200% text, 320 dp width, TalkBack script | Proposed |

**Technical implementation details.** Navigation follows the approved structure: scanning is an action (hero on Home, floating action on Files), never a tab. Edge-to-edge rendering with correct insets. All directional layout uses start/end, never left/right. If a router package is chosen it is approved first; the built-in navigator remains an option.

**Expected folders and files.** `mobile/lib/app/{app.dart,router.dart,shell/}`, `mobile/lib/features/home/`, `mobile/lib/features/settings/`, `mobile/lib/features/documents/presentation/` (empty states only), tests under `mobile/test/`.

**Dependencies.** Candidates (verified 2026-12-03): `go_router` 18.1.5 (published 2026-11-30). Anything added needs approval and a decision record. No state-management package is assumed.

**Testing requirements.** Widget tests in English, Turkish and Arabic; navigation tests; semantics tests; goldens for the shell in light, dark and right-to-left; manual TalkBack script (12 steps); start-up timing on the reference device in release mode.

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

**Definition of Done.** Criteria met; the shell approved on the device in light and dark, English and Arabic; D-07 and D-08 recorded.

**Risks.** Locking in a router or state approach too early (mitigation: decision records with evidence). The temptation to show placeholder features (mitigation: the empty-registry rule).

**Deliverables.** The shell, Home, Settings, empty states, accessibility evidence, M1.

---

### Phase 4: Technical spikes and architecture decisions

| | |
|---|---|
| Status | Planned |
| Size | M to L |
| Depends on | Phase 3 |

**Objective.** Replace assumptions with measurements for the four decisions the rest of the project depends on. The output is **decision records and data**, not product code.

**Features and tasks**

| ID | Spike | Question it answers |
|---|---|---|
| P4-T0 | Setup: `spikes/` folder with a README, an isolated Flutter project per spike, a synthetic and redacted test corpus policy (no personal data in the repository) | n/a |
| P4-S1 | **Camera and detection.** Compare: (A) the `camera` plugin (CameraX backend) with frame analysis in a Dart isolate using `opencv_dart`; (B) a custom Kotlin CameraX analyzer with OpenCV, bridged with Pigeon; (C) the ML Kit document scanner UI as a fallback. | Which path gives live four-corner detection at acceptable speed, size and control? Also settles how OpenCV is integrated and the minimum SDK. |
| P4-S2 | **OCR.** Compare Tesseract (the `tesseract_ocr` package or a native Tesseract binding), ML Kit text recognition (whose Arabic support must be re-verified), PaddleOCR through ONNX Runtime on the device, and PaddleOCR on a server. | Which engine meets the thresholds for Arabic, Turkish and English? Is gate G-OCR triggered? |
| P4-S3 | **PDF.** Test `pdf` and `printing` or `pdfrx` for creation and rendering; test manipulation of existing PDFs (merge, split, rotate, reorder, extract, compress) with candidates including a Kotlin PDFBox port; confirm whether `pdfrx` can manipulate pages. Reject licences that are incompatible with a closed-source store app (Syncfusion is commercial; PyMuPDF is AGPL). | Which library, under which licence, does each PDF operation? |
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
| Status | Planned |
| Size | M |
| Depends on | Phase 4 |

**Objective.** Durable local storage and a basic Files list, so the scanner has somewhere to save and the MVP loop can close.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P5-T1 | Database schema (documents, pages, settings) and migration framework | Proposed |
| P5-T2 | App-private file store following section 8.4, with safe writes and orphan clean-up | Proposed |
| P5-T3 | `DocumentRepository` with create, read, rename, delete with undo, list and sort | Proposed |
| P5-T4 | Thumbnail generation off the UI thread | Proposed |
| P5-T5 | Import images and PDFs with the system picker (no broad storage permission) (D-17) | Proposed |
| P5-T6 | Files tab: list and grid, empty state, rename and delete with undo; Home recents | Proposed |
| P5-T7 | Share through the system share sheet with correct file permissions | Proposed |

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

---

### Phase 6: Smart scanner: capture and detection

| | |
|---|---|
| Status | Planned |
| Size | L |
| Depends on | Phase 5 |

**Objective.** A fast, reliable camera scanner: live page detection, auto-capture, multi-page sessions and the signature scan-frame animation, saving every captured page safely.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P6-T1 | Camera permission flow: in-context rationale, denied and permanently-denied states, link to system settings | Proposed |
| P6-T2 | Camera screen: preview, flash, auto toggle, single and multi-page mode, the approved dark camera chrome | Proposed |
| P6-T3 | Detection pipeline per the Phase 4 decision, with corner smoothing and a dead zone | Proposed |
| P6-T4 | Stability detection and auto-capture (700 ms) with the shutter ring | Proposed |
| P6-T5 | Capture, write the original page immediately, page stack with count badge, Done | Proposed |
| P6-T6 | The signature animation (glide, hold, lock, flash, flatten, flight, badge bump), haptics, reduced-motion path | Proposed |
| P6-T7 | Import from the gallery into the session | Proposed |
| P6-T8 | Lifecycle, orientation, low-light and torch hints, memory limits, crash-safe session recovery | Proposed |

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

**Definition of Done.** Criteria met on the reference device; a captured session survives an app kill; you approved the feel of the signature animation on the device.

**Risks.** Device and camera fragmentation; autofocus and exposure differences; thermal throttling on a mid-range phone; native library size and 16 KB alignment; the single reference device.

**Deliverables.** The scanner, the signature animation, session recovery, device measurements.

---

### Phase 7: Image processing: crop, perspective, enhance

| | |
|---|---|
| Status | Planned |
| Size | L |
| Depends on | Phase 6 |

**Objective.** A non-destructive edit pipeline that turns a captured photo into a clean, straight, readable page: perspective correction, crop, filters and page management, within the speed and memory budgets.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P7-T1 | Perspective transform at full resolution with output-size estimation, tested against synthetic pages with a known homography | Proposed |
| P7-T2 | Crop editor: draggable corners, edge handles, loupe, thirds grid, auto-detect and full-page buttons | Proposed |
| P7-T3 | Filters (Original, Auto, Document, Grayscale, Black and white), brightness, contrast, shadow removal | Proposed |
| P7-T4 | Two-resolution pipeline: interactive preview at about 1,600 px, final render at full resolution on save | Proposed |
| P7-T5 | Page management: rotate 90 degrees, reorder (drag, plus a non-drag alternative), delete, add | Proposed |
| P7-T6 | Before and after comparison | Proposed |
| P7-T7 | Undo and redo (20 steps) | Proposed |
| P7-T8 | Review screen: page pager and grid, save bar, automatic file name | Proposed |
| P7-T9 | Quality harness: measure OCR accuracy before and after each filter on the Phase 4 corpus | Proposed |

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
- P7-AC6: With the Auto or Document filter, character error rate is not worse than the original on any language of the Phase 4 corpus, and improves by at least 20% relative on its shadowed subset (proposed).
- P7-AC7: Editing a 20-page document stays under the calibrated memory budget (proposed 350 MB).
- P7-AC8: Reordering works without dragging (semantic actions) and the grid runs right to left in Arabic with page 1 at the right (test).
- P7-AC9: Reduced motion removes the before and after slide and the drag lift animation but keeps their state changes.

**Definition of Done.** Criteria met on the reference device; a before and after gallery of the corpus reviewed by you.

**Risks.** Memory pressure on large photos. Algorithm quality on difficult scans. OpenCV size in the final bundle. Time spent tuning appearance instead of OCR accuracy (mitigation: the OCR-based measure).

**Deliverables.** The edit pipeline, the editor UI, the quality harness and its results.

---

### Phase 8: PDF engine and tools (MVP)

| | |
|---|---|
| Status | Planned |
| Size | L |
| Depends on | Phase 7 |
| Milestone | **M3, MVP internal alpha** |

**Objective.** Export and manage PDFs, closing the loop **scan, edit, PDF, library, share** for the first time, and make the PDF tools real.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P8-T1 | `PdfEngine` interface and images to PDF (fit-to-image, A4, Letter; margins; JPEG quality; document title) | Proposed |
| P8-T2 | Export and share flow: PDF or images, file name, size estimate, save, share | Proposed |
| P8-T3 | Import and preview PDFs | Proposed |
| P8-T4 | Merge, with drag-to-order and entry from both Files and Tools | Proposed |
| P8-T5 | Split (ranges, every page) | Proposed |
| P8-T6 | Rotate and reorder pages | Proposed |
| P8-T7 | Extract and delete pages | Proposed |
| P8-T8 | Compress (Light, Balanced, Strong) with an honest size estimate and "keep original" | Proposed |
| P8-T9 | PDF to images | Proposed |
| P8-T10 | Tools tab: the registry now lists the implemented tools; progress, cancel and error recovery for all | Proposed |
| P8-T11 | Behaviour for password-protected PDFs (D-20) | Proposed |
| P8-T12 | End-to-end MVP script and test run | Proposed |
| P8-T13 | Create the Play Console app with internal and closed testing tracks; recruit testers and open the closed test as soon as a build is installable, which starts the 14-day clock if D-05 requires it (see section 16) | Proposed |

**Technical implementation details.** Each operation takes input files, writes to a temporary file in app-private cache, validates by re-opening, then renames into place, so a cancelled or failed operation never leaves a partial result. Operations stream pages rather than loading whole documents. Work runs off the UI thread with a progress stream and a cancellation token; progress is determinate wherever pages can be counted. Compression re-encodes the page images to the target resolution and quality; scanned PDFs are dominated by images, so this is where the size is. Libraries and licences follow decision S3; incompatible licences (commercial, AGPL) are excluded. Any native PDF library needs shrinker rules and 16 KB-aligned binaries.

**Expected folders and files.** `mobile/lib/core/pdf/` (interface and implementation); `mobile/lib/features/pdf_tools/{data,domain,presentation}/`; updates in `features/documents/`; `mobile/test/pdf/` with fixture PDFs; Android native code only if decision S3 requires it.

**Dependencies.** Per decision S3. Candidates (verified 2026-12-03): `pdf` 3.13.1, `printing` 5.15.1, `pdfrx` 3.2.0 (requires Dart 3.14, which the project has). Approval required.

**Testing requirements.** A unit test per operation on the fixture corpus with page-count and content parity checks; a second, independent validator for output files; memory and time tests on the reference device; flow tests with cancellation at several points; an automated tap-count test; the 20-run MVP script.

**Acceptance criteria**

- P8-AC1: Merging three PDFs totalling 60 pages takes at most 5 s on the reference device (proposed).
- P8-AC2: Split, extract, rotate and reorder produce correct page counts and visually identical page content on the 12-file corpus.
- P8-AC3: Balanced compression reduces a 12-page scan by at least 50% and stays legible at 150 dpi (proposed; reviewed with a checklist).
- P8-AC4: A 200-page merge stays under 300 MB of memory (proposed).
- P8-AC5: Every tool flow can be cancelled within 1 s and leaves no partial file (test).
- P8-AC6: Every produced PDF opens correctly in at least two independent viewers.
- P8-AC7: Page order, arrows and layout are correct in right-to-left (goldens).
- P8-AC8: A single-page scan to saved PDF takes exactly four interactions: Scan, shutter, Done, Save (automated test).
- P8-AC9: 20 consecutive scripted runs (scan three pages, edit, PDF, library, share) finish with 0 failures.
- P8-AC10: No new manifest permission beyond `CAMERA`.
- P8-AC11: An internal testing build installs from Google Play on the reference device.

**Definition of Done.** Criteria met; the MVP demonstrated to you on the device; M3 tagged.

**Risks.** A library that cannot manipulate existing PDFs (mitigation: spike S3). Memory on large documents. Licence mistakes (mitigation: audited per package). Play account type (D-05) decides whether the 14-day closed test is required.

**Deliverables.** PDF engine, the six core tools, export and share, the MVP, a Play internal track.

---

### Phase 9: On-device OCR and multilingual search

| | |
|---|---|
| Status | Planned |
| Size | XL |
| Depends on | Phase 8 |

**Objective.** Read Arabic, Turkish and English documents on the device, show, copy and export the text, search inside documents, and create searchable PDFs, all offline.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P9-T1 | `OcrEngine` interface and the engine chosen in Phase 4, in a worker with progress and cancel | Proposed |
| P9-T2 | Language packs: bundled, delivered on demand through Play, or downloaded by the user (D-14), plus management UI | Proposed |
| P9-T3 | OCR preprocessing built on the Phase 7 pipeline | Proposed |
| P9-T4 | OCR workspace: text and page tabs, language chips, per-paragraph direction, low-confidence marks and correction | Proposed |
| P9-T5 | Copy, share and export as a text file | Proposed |
| P9-T6 | Persist text, boxes, confidence and language per page | Proposed |
| P9-T7 | Full-text index and search API with Arabic and Turkish normalisation | Proposed |
| P9-T8 | Find within recognised text, with marker highlights | Proposed |
| P9-T9 | Searchable PDF: invisible text layer with correct right-to-left ordering (last, hardest) | Proposed |
| P9-T10 | Batch OCR for whole documents and re-OCR after edits | Proposed |
| P9-T11 | Automate the accuracy harness as regression tests on the frozen corpus | Proposed |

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

**Definition of Done.** Criteria met; the accuracy table published in the task report; you reviewed Arabic output on real pages.

**Risks.** Arabic accuracy (the largest product risk). Engine and model size. Per-page time on a mid-range phone. Searchable PDF complexity with right-to-left text. Native library alignment and size.

**Deliverables.** The OCR engine, workspace, search, searchable PDF and the regression harness.

---

### Phase 10: Document manager completion and polish

| | |
|---|---|
| Status | Planned |
| Size | M |
| Depends on | Phase 9 |
| Milestone | **M4, beta** |

**Objective.** Finish the library: search by name and by content, filters, multi-select, trash, details, share formats, "Open with Doxora", storage control, and tablet layouts.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P10-T1 | Search UI for names and text, with snippets and a scope control | Proposed |
| P10-T2 | Filters by type, date and source; sort | Proposed |
| P10-T3 | Multi-select actions: merge, share, delete | Proposed |
| P10-T4 | Trash, restore and the purge policy | Proposed |
| P10-T5 | Organising documents: folders or tags (D-19) | Proposed |
| P10-T6 | Document details screen | Proposed |
| P10-T7 | Share as PDF, images or text | Proposed |
| P10-T8 | "Open with Doxora" for PDFs and images, with safe handling of incoming content | Proposed |
| P10-T9 | Storage usage and clean-up | Proposed |
| P10-T10 | Android per-app language and tablet navigation rail, if not already done | Proposed |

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

**Definition of Done.** Criteria met; M4 tagged; the build offered to closed testers.

**Risks.** Scope creep in organising features. Security of incoming intents. Index size growth.

**Deliverables.** The finished library and a beta build.

---

### Phase 11: Hardening, security, accessibility, store readiness and release

| | |
|---|---|
| Status | Planned |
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
| P11-T6 | Accessibility audit (TalkBack, font scale, switch access) and native-speaker review of Turkish and Arabic | Proposed |
| P11-T7 | Release engineering: upload keystore (never committed), Play App Signing, version scheme, remove debug signing from release | Proposed |
| P11-T8 | Store listing in English, Turkish and Arabic: texts, screenshots from the real app, 512 px icon, feature graphic, category, content rating, contact | Proposed |
| P11-T9 | Closed testing run and feedback loop | Proposed |
| P11-T10 | Pre-launch report triage and production access application | Proposed |
| P11-T11 | Staged rollout with monitoring and halt criteria | Proposed |
| P11-T12 | Release runbook and post-release plan | Proposed |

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

**Definition of Done.** v1.0.0 is available to 100% of users; the runbook is written; the roadmap and change log record the release; M5 tagged.

**Risks.** Recruiting 12 testers for 14 days. Review rejection for permissions, content rating or listing issues. Policy changes (target API, 16 KB) between now and release. Single reference device. Localised store text errors. Only a few weeks of closed-test data.

**Deliverables.** Version 1.0.0 on Google Play, the runbook, the privacy policy, the security review.

---

### Phase 12: Optional backend and online OCR

| | |
|---|---|
| Status | Planned |
| Size | XL |
| Depends on | Phase 11 (or earlier, if gate G-OCR requires it) |
| Release | **1.1** |

**Objective.** A stateless, privacy-preserving FastAPI service for optional higher-accuracy OCR, used only after explicit consent, with a client in the app. The app stays fully usable without it.

**Features and tasks**

| ID | Task | Status |
|---|---|---|
| P12-T0 | Design the consent sheet and the online-processing setting in `design-preview/`, and approve them | Proposed |
| P12-B1 | Backend bootstrap: `requirements.txt` or `pyproject.toml`, `app/main.py`, configuration, `GET /health`, tests, lint | Proposed |
| P12-B2 | OCR engine abstraction and the first server engine (candidate PaddleOCR) | Proposed |
| P12-B3 | `POST /v1/ocr` (images and languages in, text and layout out) and `GET /v1/capabilities` | Proposed |
| P12-B4 | Limits and validation: size, page count, type, time | Proposed |
| P12-B5 | Rate limiting and abuse protection without accounts (D-22) | Proposed |
| P12-B6 | Statelessness and logging guarantees, proven by tests | Proposed |
| P12-B7 | Deployment: host, HTTPS, configuration through environment variables, content-free monitoring | Proposed |
| P12-B8 | Load and latency testing | Proposed |
| P12-M1 | `RemoteOcrEngine` and a small network client | Proposed |
| P12-M2 | Consent flow and a setting that is **off by default** | Proposed |
| P12-M3 | `INTERNET` permission added, network error and timeout handling, cleartext traffic disabled | Proposed |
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

### Phase 13: Advanced document intelligence

| | |
|---|---|
| Status | **Deferred.** Planning only until separately approved. |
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
| P13-T4 | Summarisation (on-device, server, or not at all; an external service would send content to a third party and needs the strongest consent) | Proposed |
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

### 12.3 Accessibility checklist

Touch targets at least 48 dp. Text contrast at least 4.5:1 and control outlines at least 3:1, in both themes (enforced by the token tests). Every actionable element has a localized semantic label. All flows work at 200% font scale and at 320 dp width. TalkBack can complete every flow, including a non-drag way to reorder pages. Status never relies on colour alone. Reduced motion removes movement but keeps state, text and haptics. Camera auto-capture exists partly so people who cannot aim a shutter can scan.

### 12.4 Security and privacy requirements

1. App-private storage for all documents; no broad file access; no storage permissions.
2. Version 1.0 declares only `CAMERA` and no `INTERNET`.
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

Every row is OPEN until a decision record exists in `docs/decisions/`.

| ID | Decision | Options | How it will be decided | Needed by |
|---|---|---|---|---|
| D-01 | Git author identity (**DECIDED 2026-12-03**, repository-local), off-machine backup (**DECIDED 2026-12-04**: private GitHub repository `Doxora`, remote `origin`), hosted CI (OPEN) | Hosted CI, or local scripts only (`tools/check.ps1`) | Your choice | Phase 0 |
| D-02 | Branch and commit workflow | As in section 9.4 | Your approval | Phase 0 |
| D-03 | Line endings | **DECIDED 2026-12-03.** Root `.gitattributes` with `* text=auto eol=lf`, CRLF for `.bat` and `.cmd`, explicit binary types; `core.autocrlf` untouched; existing files not normalized. Evidence: P0-T2 (seven files flagged in a CRLF checkout) and P0-T4 (clean with the policy). Decision record still to be written (`docs/decisions/` and its template exist since P0-T5). | Your approval (given) | Phase 0 |
| D-04 | Application ID | For example a reverse-domain name you control; permanent after publication | Your input | Phase 2 |
| D-05 | Developer account type | Personal (closed test of 12 testers for 14 days required) or organization | Your choice | Phase 8 |
| D-06 | Minimum Android version | 24 (Flutter default) or higher | Spike S5 | Phase 4 |
| D-07 | State management | `ChangeNotifier` and `ValueNotifier`, `provider`, `flutter_riverpod`, other | Evidence from real screens | Phase 3 |
| D-08 | Navigation | Built-in navigator or `go_router` | Phase 3 decision record | Phase 3 |
| D-09 | Where the token source lives long term, and how Dart is generated | Keep in `design-preview/tokens/` or move to a top-level design folder; Dart generator | Phase 2 decision record | Phase 2 |
| D-10 | Font files | Static weights or the variable file | Device test | Phase 2 |
| D-11 | Icon delivery | Generated icon font, SVG package, generated paths | Phase 2 decision record | Phase 2 |
| D-12 | Camera and detection architecture | Plugin plus Dart isolate; custom native analyzer; ML Kit scanner UI | Spike S1 | Phase 4 |
| D-13 | OCR engine and thresholds; gate G-OCR | Tesseract-based, ML Kit (Latin), ONNX, server | Spike S2 | Phase 4 |
| D-14 | Language-pack delivery | Bundled, Play on-demand delivery, user download | Size data from S2 | Phase 4 |
| D-15 | PDF libraries | `pdf` with `printing` or `pdfrx`, a native PDFBox port, others; licence-compatible only | Spike S3 | Phase 4 |
| D-16 | Search tokenisation and full-text design | SQLite FTS5 configurations | Spike S4 | Phase 4 |
| D-17 | Image and file import | `image_picker`, `file_picker`, system pickers | Phase 5 record | Phase 5 |
| D-18 | Backup policy for documents | Off (recommended), on, user choice | Your choice | Phase 5 |
| D-19 | Organising and trash | Folders, tags or neither in 1.0; trash retention | Your choice | Phase 10 |
| D-20 | Password-protected PDFs | Not supported with a clear message, or supported | Your choice, informed by S3 | Phase 8 |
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

### 14.2 Candidates (not approved)

| Area | Package | Version, published | Note |
|---|---|---|---|
| Navigation | `go_router` | 18.1.5, 2026-11-30 | Phase 3 candidate |
| State | `flutter_riverpod` | 3.5.0, 2026-11-06 | **Explicitly not added in Task 1.** Revisit in Phase 3 |
| State | `provider` | 6.1.5+1, 2025-08-19 | Candidate |
| Storage | `drift` | 2.35.4, 2026-11-08 | Phase 5 candidate |
| Storage | `drift_flutter` | 0.3.1, 2026-07-11 | Current Drift setup |
| Storage | `sqlite3` | 3.9.2, 2026-11-22 | Used by Drift |
| Storage | `path_provider` | 2.1.6, 2026-06-15 | Candidate |
| Camera | `camera` | 0.12.2, 2026-10-27 | Spike S1 |
| Camera | `camera_android_camerax` | 0.7.6+4, 2026-12-02 | Spike S1 |
| Files | `image_picker` | 1.2.4, 2026-10-06 | Candidate |
| Files | `file_picker` | 13.4.1, 2026-11-21 | Candidate |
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

## 16. Release plan and Google Play requirements

**Tracks.** Internal and closed testing both open at the end of Phase 8, so the 14-day closed-test clock runs during development rather than after it; the tester build is refreshed at the beta (Phase 10). Production follows through a staged rollout (Phase 11).

**Facts verified on 2026-12-03 from Google's published pages. Re-verify at release time.**

| Topic | Requirement as published | Doxora position |
|---|---|---|
| Closed testing for new personal accounts | Personal developer accounts created after 13 November 2023 must run a closed test with at least **12 testers opted in continuously for at least 14 days** before applying for production access. Organization accounts are exempt. [Google Play Console Help](https://support.google.com/googleplay/android-developer/answer/14151465) | Decision D-05. The test track is created at the end of Phase 8 so the 14 days overlap development. |
| Target API level | New apps and updates must target **Android 16 (API level 36) or higher** (date stated: 31 August 2026; extension requests allowed until 1 November 2026). [Android Developers: target API level](https://developer.android.com/google/play/requirements/target-sdk) | The project already targets API 36 through Flutter 3.50. The level required will rise within a year of each Android release; recheck every release. |
| 16 KB memory pages | Apps with native code must support 16 KB page sizes. The current documentation states a deadline of 1 February 2027; an earlier 2025 announcement stated 1 November 2025, so the date differs between sources. [Android Developers: 16 KB page sizes](https://developer.android.com/guide/practices/page-sizes) | Matters for any native library (OpenCV, OCR, PDF). Checked in Phase 4 and again in Phase 11. A pure Dart and Kotlin app is unaffected. |

**Other store work (Phase 11).** A privacy policy at a public URL. The Data safety form (an offline 1.0 can honestly report that it collects no data; Phase 12 changes this). Content rating questionnaire. Target audience. Category. Store listing in three languages with screenshots taken from the real app. Play App Signing with an upload key kept outside the repository.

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
| 2026-12-03 | Design tokens consistent with approved decisions; contrast in light and dark; reduced-motion support | `design-preview/tokens/verify-tokens.js`: 105 checks, 0 failures |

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
| Backend skeleton | `backend/app/` |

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

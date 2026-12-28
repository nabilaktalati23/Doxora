# Doxora

Doxora is an Android app that scans paper documents, works with PDF files, and reads printed text in **Arabic, Turkish and English**. It does this work on the phone, without an account. One optional function uses the internet: the **Document Assistant**, which summarises a document and answers questions about it, only after the person agrees to send its text.

| | |
|---|---|
| Version | 1.0.0 (final APK built on 27 December 2026, tested on 28 December 2026) |
| Platform | Android 7.0 (API 24) or newer, 64-bit ARM |
| Status | University project. Tested on one phone. Not published in an app store |

## Project Overview

People who handle paper in Arabic, Turkish and English usually need several tools: one to scan, one to edit PDF files, one to read text out of a picture, and one to find a document again. Some of them ask for an account or upload every document. Doxora puts the four together in one app and keeps the documents on the phone.

The project has two parts:

- **The app** (`mobile/`), written in Flutter, with its own image processing and page-layout analysis in Dart.
- **A small server** (`backend/`), written in Python, used only by the Document Assistant. It passes the text of one document to Google Gemini and stores nothing.

**State of version 1.0.0.** The PDF tools, the text recognition and the assistant were checked on the phone with the final build. One point is open: **a scan that was made and saved with the final build has not been confirmed.** See [Testing Summary](#testing-summary).

## Key Features

| Area | What it does |
|---|---|
| Scanner | Finds the edges of the page, takes the picture by itself or by hand, several pages in one scan, crop, rotate, filters, brightness, contrast and sharpness; reorder, delete, add or retake pages; export as PDF or as images |
| PDF tools | View, merge, split, rotate, reorder, extract or delete pages, compress. Each tool writes a new file and leaves the original as it is |
| Text recognition (OCR) | Arabic, Turkish and English on the phone; rebuilds paragraphs, columns, headings and simple tables; correction by hand; copy, and share as a text file |
| Library | Imports 17 file formats (PDF, pictures, Office documents, text); search in names and in recognised text; sort, filter by type, rename, share, trash with restore for 30 days. PDF files and scans open in the app; Office and text files are stored and shared, not displayed |
| Document Assistant | A summary, and answers based on the document with page numbers |
| Interface | English, Turkish and Arabic with right-to-left layout; light and dark theme; reduced motion |

**Not in version 1.0.0:** searchable PDF, PDF to images, pictures from the gallery into a scan or a PDF, folders or tags, an introduction at the first start, and an iOS version.

## Architecture

```
Android phone
  Screens and controllers (Flutter)
      |
  Features: scanner, editor, documents, PDF, OCR, export, assistant
      |
  Core: image processing, PDF engine, OCR layout, search, storage
      |                          |
  SQLite database and        Kotlin bridge to Tesseract
  private app files          (text recognition on the phone)

  Document Assistant
      |  HTTPS, after consent; the text of one document
      v
Server on Render (FastAPI, stores no document)  -->  Google Gemini
```

- Each feature is split into `domain` (rules), `data` (files, database, engines) and `presentation` (screens and controllers).
- The engines for pages, PDF files and text recognition sit behind interfaces, so one can be replaced without changing the screens.
- Heavy work, such as image processing and PDF tools, runs outside the interface thread.
- Original pictures and files are not changed. Crop, filter and rotation are stored as settings and applied at export.
- State is held with Flutter's own `ChangeNotifier` and `ValueNotifier`; no state-management package is used.

The reasons for the main choices are in the decision records in [`docs/decisions/`](docs/decisions/). [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) shows where to find the rest.

## Technology Stack

| Part | Technology | Version |
|---|---|---|
| App | Flutter, Dart | 3.50.1, 3.14.0 |
| Database | Drift with SQLite | 2.35.4 |
| Camera | `camera` | 0.12.2 |
| Image processing | Own code in Dart, with the `image` package | 4.13.1 |
| PDF | PDFium through `pdfrx` and `pdfrx_engine` | 3.2.0, 0.10.0 |
| Text recognition | Tesseract 5.5 through Tesseract4Android | 4.9.0 |
| Import and share | `file_picker`, `share_plus` | 13.5.0, 13.3.1 |
| Server | Python, FastAPI, Uvicorn, Pydantic, HTTPX | 3.13, 0.168.1, 0.58.0, 2.14.4, 0.29.0 |
| Language model | Google Gemini, `gemini-3.5-flash-lite` first, four others in reserve | |
| Hosting | Render, with a Docker image | |
| Android build | Gradle, Android Gradle plugin, Kotlin, NDK | 9.5.0, 9.3.1, 2.4.20, 28.2.13676358 |

## Supported Languages

| | Arabic | Turkish | English |
|---|---|---|---|
| Interface | Yes, right to left | Yes | Yes |
| Text recognition | Yes, labelled as beta | Yes | Yes |
| Document Assistant | Yes | Yes | Yes |

The language of the interface and the language of the document are chosen separately, and up to three document languages can be combined. How well each language is read is shown under [Testing Summary](#testing-summary). In the test session of the final build the interface was used in Turkish and Arabic, and questions to the assistant were seen in English and Turkish.

## Offline and Online Capabilities

| Function | Needs a connection? |
|---|---|
| Scan, crop, filters, export | No |
| PDF viewer and tools | No |
| Text recognition; the language files are inside the app | No |
| Library and search | No |
| Document Assistant | **Yes** |

This table describes how the app is built: only the Document Assistant contains network code. **Using the app with the connection switched off was not tested as part of the final check.**

Before anything is sent, the assistant names what it sends and to which server, and waits for the person to agree. It sends the text of the chosen document, not the file. The free server sleeps when it is not used, so the first request can take about a minute.

## Installation and APK

The APK is not stored in Git. It is delivered in the hand-in package, or can be built from this source (next section). The checksum of the final APK is in `delivery/Doxora-1.0.0.apk.sha256`.

| | |
|---|---|
| File | `Doxora-1.0.0.apk`, 69,097,558 bytes |
| SHA-256 | `5f9ee92d4807f1e65d6e5ec7c1d37f2174193b754eb9d3c3a338a47f36a3adbe` |
| Package name | `com.doxora.app` |
| Phone | Android 7.0 or newer with a 64-bit ARM processor (arm64-v8a). An emulator on an ordinary PC will not run it |
| Permissions | Camera and internet |
| Signature | Debug key |

1. Copy the APK to the phone and open it. Android asks for permission to install from this source. With a cable: `adb install Doxora-1.0.0.apk`.
2. Open Doxora. The language is changed in **Settings**.
3. Scan a page, or import a file with **Files > Import**. The PDF tools and **Extract text** are in the **Tools** tab.

**Document Assistant.** Open **Tools > Document Assistant**, then the menu (three dots) **> Server address**. The address is already filled in. Type the access code and save. The access code is not in this documentation, in the source or in the APK; the project owner gives it separately. Without it, the rest of the app still works.

## Development Setup

The project was developed and built on Windows 11. macOS and Linux were not tried.

Install:

- Flutter 3.50.1 (stable)
- Android Studio 2026.2.2, whose own Java is used
- Android SDK platform 36 and NDK 28.2.13676358
- Python 3.13, only for the server

In PowerShell, from the root of the repository:

```powershell
$env:FLUTTER_WINDOWS = 'false'       # this window only; not needed if Windows Developer Mode is on
cd mobile
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run                          # with a phone connected
```

To build the release APK, open a new PowerShell window in the same starting folder:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force      # this window only
$env:FLUTTER_WINDOWS = 'false'
.\tools\build_release.ps1 -AssistantUrl https://doxora-assistant.onrender.com
```

The result is `delivery/Doxora-1.0.0.apk`.

- The first build downloads Gradle, the Android libraries and PDFium, so it needs a connection.
- Start the build script as shown. It stops with an error when it is started with `powershell -File`.
- Keep the path of the folder short (for example `C:\Doxora`), because Windows limits the length of paths.
- An APK that you build is signed with the debug key of your own computer. Android will not install it over the supplied one, and removing the app first also **deletes the documents stored in it**.

[`mobile/README.md`](mobile/README.md) has more about the app: its structure, generated files and tests.

## Backend Configuration

The server is needed only for the Document Assistant. An instance runs on Render, and the final APK already has its address. To run your own on a computer:

```powershell
cd backend
python -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.venv\Scripts\python.exe -m pytest -q       # needs no key and no connection
copy .env.example .env                       # then write your own values into .env
.\run.ps1                                    # listens on port 8000
```

| Variable | Purpose | Default |
|---|---|---|
| `GEMINI_API_KEY` | **Secret.** Your own Google Gemini key | Empty |
| `ASSISTANT_ACCESS_TOKEN` | **Secret.** The access code that the app must send | Empty |
| `REQUIRE_ACCESS_TOKEN` | Refuse every request while no access code is set. `true` on a public host | `false` |
| `GEMINI_MODEL` | The model that is asked first | `gemini-3.5-flash-lite` |
| `GEMINI_FALLBACK_MODELS` | Models tried when the first one is busy or over its quota | Four models, see `.env.example` |
| `GEMINI_THINKING_LEVEL` | How long the model thinks: `low`, `medium` or `high` | `low` |
| `GEMINI_TIMEOUT_SECONDS` | Longest wait for an answer | `90` |
| `MAX_DOCUMENT_CHARS` | Longest document that is accepted | `300000` |
| `RATE_LIMIT_PER_MINUTE` | Requests a minute from one address | `20` |
| `DAILY_REQUEST_CAP` | Requests a day in total | `500` |

| Route | Purpose |
|---|---|
| `GET /v1/health` | State of the service |
| `POST /v1/assistant/summary` | Summary of a document |
| `POST /v1/assistant/ask` | Answer to a question about a document |

For hosting, `render.yaml` and `backend/Dockerfile` are ready. The two secrets are typed into the settings of the host, never into a file of the project. The app accepts only an HTTPS address; plain HTTP is accepted only for the phone itself (`localhost`).

## Testing Summary

**Automated tests**

| Part | Result |
|---|---|
| App | 2,675 tests. All passed on 27 December 2026. On 28 December, from a clean copy of the source, 2,674 passed and 1 failed |
| Server | 37 of 37 passed |
| Static analysis and code format of the app | No issues |

The failed test, "start while running does nothing", is unreliable: it sometimes looks before the PDF tool has started. In six repeats with a corrected check, the app behaved correctly each time. The test is left as it is.

**On the phone, with the final build** (TECNO CM5, Android 16, 28 December 2026)

| Area | Result |
|---|---|
| Installation over an earlier version | Passed: all 83 documents kept; cold start 0.38 to 0.65 s |
| PDF tools | Passed; the pages of each result were checked |
| Text recognition, wrong characters | Modern Arabic print 1.8 to 2.8 %, Turkish 1.1 to 2.0 %, English 0.3 to 6.1 %, **older Arabic print 7 to 28 %**; 3 to 16 s a page |
| Document Assistant | Passed: summary within 8 s; two questions answered correctly within 13 s, with the right pages |
| Scanner | The camera opens. **Capturing, saving and reopening a scan is not confirmed**: a saved scan was reported, but it was not found in the library |

**On the computer, 22 real printed pages:** 9.9 % wrong characters on clean pages (Arabic, old print 20.9 %; Turkish 5.2 %; English 2.2 %; pages kept aside during tuning 9.8 %) and 11.4 % on simulated photographs. 15 of 31 headings and 1 of 8 tables were rebuilt.

**Not tested:** recognition on real photographs from the phone's camera, use without a connection, most scanner functions with the final build, sending a file into another app, screen readers, and any other phone.

Full reports, in this repository: `docs/measurements/final-device-2026-12-28/README.md` (phone) and `docs/measurements/p9b-ocr-layout/real/README.md` (real pages).

## Known Limitations

- **Recognised text must be checked by a person**, above all numbers: "10%" was once read as "9610", and the assistant repeated the error.
- Older Arabic print and tables in pictures are read weakly.
- A page longer than about three A4 sheets gives unusable text, without a warning.
- Reading text used up to 542 MB of memory, and a 208 MB PDF up to 678 MB. Phones with little memory were not tested.
- Leaving the text editor with Cancel drops unsaved changes without asking.
- Files made by the PDF tools get English endings, such as "Merged", in every language.
- The assistant depends on free plans of Render and Gemini, which limit its speed and the number of requests.
- The APK is signed with a debug key, which must change before a store release.

## Security Notes

- **No secrets in the project.** Every commit up to `eb8923a` and the final APK were searched for API keys and access codes, and none was found. Real values belong only in `backend/.env`, which Git ignores, or in the settings of the host.
- **The Gemini key exists only on the server.** The app never receives it.
- **The access code** is typed on the phone and is not part of the APK. It is stored in the app's private settings, and the settings screen shows it in plain text.
- **Consent.** The text of a document is sent only after the person agrees, and only over HTTPS.
- **The server** is written to store and log no document text. It limits the number and the size of requests.
- **On the phone,** documents are in the private storage of the app, Android backup is switched off, and only the camera and internet permissions are requested. The documents are not encrypted by the app itself.

## Repository Structure

| Path | Content |
|---|---|
| `mobile/` | The Flutter app |
| `mobile/lib/features/` | One folder for each part of the app |
| `mobile/lib/core/` | Shared parts: design, storage, image processing, PDF, OCR layout, search |
| `mobile/test/` | Automated tests of the app |
| `backend/` | The server of the Document Assistant, with its tests |
| `docs/DOXORA_DEVELOPMENT_ROADMAP.md` | Plan, state and working log of the project |
| `docs/decisions/` | Why each important technical choice was made |
| `design-preview/` | Colours, sizes and icons from which the app's design files are generated |
| `tools/` | Build and check scripts |
| `render.yaml` | Hosting settings of the server, without secrets |
| `docs/measurements/` | Test reports and raw measurements. Not in the hand-in package |
| `spikes/` | Research prototypes, not part of the app. Not in the hand-in package |
| `delivery/` | Checksum of the final APK and screenshots. Not in the hand-in package |

The project has no licence file of its own. The licences of the parts made by others are in `mobile/third_party/` (PDFium) and `mobile/assets/fonts/OFL.txt` (the typeface Readex Pro).

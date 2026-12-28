# Doxora: the Flutter app

This folder holds the Android app of Doxora: scanner, PDF tools, text recognition in Arabic, Turkish and English, document library, and the Document Assistant. The [main README](../README.md) describes the whole project, its test results and its limits. This file is for building and changing the app.

The package is called `document_app` in Dart code. On the phone the app is **Doxora**, with the package name `com.doxora.app`.

## Requirements

| Tool | Version used |
|---|---|
| Flutter | 3.50.1 stable (Dart 3.14.0); the project needs Dart 3.14 or newer |
| Android Studio | 2026.2.2, with its own Java (OpenJDK 25) |
| Android SDK | Platform 36, build tools 37.0.0 |
| Android NDK | 28.2.13676358 |
| Phone | Android 7.0 (API 24) or newer |

The app was built on Windows 11 and tested on Android only. The folders `ios/`, `linux/`, `macos/`, `web/` and `windows/` come from the Flutter template; the app was not adapted to those platforms.

## Setup

In PowerShell, from this folder:

```powershell
$env:FLUTTER_WINDOWS = 'false'     # this window only
flutter pub get --enforce-lockfile
```

The first line is needed on a Windows computer without Developer Mode. Otherwise `flutter pub get` ends with an error about symbolic links.

Nothing else has to be generated or downloaded by hand. The Tesseract library is in `android/app/libs/` and its language files are in `android/app/src/main/assets/tessdata/`. PDFium is downloaded by the first build or test run, so that run needs a connection.

## Run

Connect a phone with USB debugging switched on, then:

```powershell
flutter devices
flutter run
```

To give the app the address of the assistant server at the start:

```powershell
flutter run --dart-define=ASSISTANT_URL=https://your-server.example.com
```

The address can also be typed in the app, under **Document Assistant > menu > Server address**. The access code of the server is typed there too. Do not write it into the source, and do not commit it. The app accepts HTTPS addresses only; plain HTTP is accepted only for the phone itself (`localhost`).

## Build

**Release APK.** Use the script in the `tools/` folder of the repository. From the root of the repository, in PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force     # this window only
$env:FLUTTER_WINDOWS = 'false'
.\tools\build_release.ps1 -AssistantUrl https://doxora-assistant.onrender.com
```

It builds for 64-bit ARM, checks that the app contains no private network address, and writes `delivery/Doxora-1.0.0.apk` with its SHA-256. If `backend/.env` exists, it also checks that neither the Gemini key nor the access code got into the app. Do not start it with `powershell -File`; it then stops with an error.

**Without the script:**

```powershell
flutter build apk --release --target-platform android-arm64 --dart-define=ASSISTANT_URL=https://your-server.example.com
```

The result is `build/app/outputs/flutter-apk/app-release.apk`.

The release build is signed with the debug key of the computer it is built on. Android does not install it over an app signed with another key, and removing the app deletes the documents stored in it. A store release needs its own signing key.

## Checks and tests

```powershell
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
```

The suite has 2,675 tests. One of them, "start while running does nothing" in `test/pdf_tools/tool_run_controller_test.dart`, fails from time to time because it can look before the tool has started. Run that file again before you search for a fault in the app.

The tests run on the computer. The camera and the recognition engine need a phone.

## Structure

| Path | Content |
|---|---|
| `lib/main.dart`, `lib/app/` | Start of the app, languages, navigation bar and rail |
| `lib/features/` | One folder for each part: `scanner`, `editor`, `export`, `documents`, `pdf_viewer`, `pdf_tools`, `pdf_editor`, `ocr`, `assistant`, `home`, `settings` |
| `lib/core/` | Shared parts: `design`, `storage`, `image`, `pdf`, `ocr`, `search`, `locale` and others |
| `lib/shared/` | Widgets used by several features |
| `lib/l10n/` | Texts in English, Turkish and Arabic (`app_en.arb`, `app_tr.arb`, `app_ar.arb`) |
| `android/` | The Android project, with the Kotlin bridge to Tesseract (`OcrChannel.kt`) |
| `drift_schemas/` | The stored schema of each database version, used by the migration tests |
| `third_party/` | A patched copy of `pdfium_dart`, with the reason in its README |
| `test/` | Automated tests |
| `tool/` | Code generators, measurements and checks for development |

Most features are split into `domain`, `data` and `presentation`.

## Generated files

Do not edit these files by hand.

| File | Made from | Command |
|---|---|---|
| `lib/core/design/tokens.g.dart` | `../design-preview/tokens/` | `dart run tool/gen_tokens.dart` |
| `lib/core/design/icons/icons.g.dart` | `../design-preview/assets/` | `dart run tool/gen_icons.dart` |
| `lib/core/storage/app_database.g.dart` | The Drift tables in `lib/core/storage/` | `dart run build_runner build` |
| `lib/l10n/app_localizations*.dart` | The `.arb` files | `flutter gen-l10n` |

With `--check`, the first two commands only report whether the file is up to date.

## Permissions

The app asks for `CAMERA` (scanning) and `INTERNET` (Document Assistant only). Permissions for the microphone, shared storage and the network state, which some packages add, are removed in `android/app/src/main/AndroidManifest.xml`. Clear-text traffic and Android backup are switched off.

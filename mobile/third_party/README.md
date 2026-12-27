# third_party

Copies of other people's packages that the app builds from the repository instead of from pub.dev, each with the reason, the exact change and how to rebuild it.

## pdfium_dart 0.4.4 (patched)

| | |
|---|---|
| Upstream | `pdfium_dart` 0.4.4 on pub.dev (repository: espresso3389/pdfrx) |
| Archive | `https://pub.dev/api/archives/pdfium_dart-0.4.4.tar.gz`, SHA-256 `b8cfc581c0267075f7052d803a46bbc05c7b3ced8537f432060366edd61679aa` (the hash `pubspec.lock` and pub.dev both give for this version) |
| Licence | MIT, kept unchanged in `pdfium_dart/LICENSE` |
| Used by | `pdfrx` 3.2.0 and `pdfium_flutter` 0.4.4 (the PDF viewer, roadmap P8-T3 and the tools after it) |
| Wired in | `dependency_overrides: pdfium_dart: path: third_party/pdfium_dart` in `pubspec.yaml` |

### Why

`pdfium_dart` has a build hook (`hook/build.dart`) that, on every target, compiles a small C library (`pdfrx_pdfium_gate`). When `flutter test` or `dart run` runs on this Windows PC, the target is the Windows host, which has no C++ toolchain (Visual Studio "Desktop development with C++"), so every test failed before it ran. The hook also downloads PDFium; only Android needs it.

### The change

One condition, in `hook/build.dart`, right after the existing `buildCodeAssets` check (the whole patch is `pdfium_dart.patch`):

```dart
// DOXORA PATCH ...
if (input.config.code.targetOS != OS.android) return;
```

For Android nothing changes: the gate library is compiled, `libpdfium.so` of release `chromium/8125` is downloaded from GitHub, and **the pinned SHA-256 of the archive is checked by `lib/src/pdfium_archive_integrity.dart`, which throws (and so fails the build) on a mismatch. That file is untouched.** On any other target the hook builds and downloads nothing, so the unit tests, which use fakes, run without a C toolchain; real PDFium is exercised on the phone.

### Rebuild it, or check that the copy is what it says it is

```
powershell -NoProfile -File tools/vendor-pdfium-dart.ps1          # verify: exit code 0 if the copy is upstream plus the patch
powershell -NoProfile -File tools/vendor-pdfium-dart.ps1 -Write   # replace the copy
```

The script downloads the archive, stops unless its SHA-256 is the one above, extracts it, applies `pdfium_dart.patch` with `git apply` and compares the result with `pdfium_dart/` file by file. It never touches the global Pub cache.

### Checks

`third_party/**` is excluded from `flutter analyze` (`analysis_options.yaml`) and from the format check (`tools/check.ps1` formats `lib test tool` only), and its own tests are not run: it is upstream's code, kept as it is.

### Upgrading

Change the version and hash in the script, download the new archive, redo the one-line change, regenerate `pdfium_dart.patch`, run the script with `-Write`, then run the complete gate (`flutter build apk --release --target-platform android-arm64`, the manifest and 16 KB checks) again. Remove this copy as soon as the upstream hook skips hosts without a toolchain, or when the C++ build tools are installed on every machine that runs the tests.

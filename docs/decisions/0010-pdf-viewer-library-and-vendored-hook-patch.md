# 0010 PDF library for viewing and the PDF tools, and a vendored patch of its build hook

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-09 |
| Register ID | D-15 (PDF libraries), also D-20 for passwords |
| Phase | 8 (P8-T3 on) |
| Approval | Your messages of 2026-12-09: "I approve all seven P8-T3 decisions" (library, build-time download with a verified hash, passwords, links off, text selection out, "View PDF" in the scan menu, scope) and "Approve Option A, pdfrx with a vendored, reproducible patch to pdfium_dart" |

## Context

- The viewer (P8-T3) and the PDF tools (merge, split, reorder, extract, PDF to images, compress) need to open, draw and assemble PDFs. The own writer of P8-T1 only makes PDFs from pictures.
- `pdfrx` 3.2.0 (MIT) with `pdfrx_engine` 0.10.0 (MIT) is built on PDFium and can draw pages, open protected files with a password and assemble pages from several documents. It brings `pdfium_flutter` 0.4.4 and `pdfium_dart` 0.4.4 (MIT), `http`, `rxdart`, `synchronized` and `url_launcher` (11 packages in all, every lock hash equal to the one pub.dev publishes).
- `pdfium_dart` has a native-assets build hook that compiles a small C library for every target, including the Windows host that `flutter test` uses. This PC has no C++ toolchain, so **every test failed** with the dependency in place (checked 2026-12-09). Turning native assets off is not possible because `sqlite3` (drift) needs them.
- On Android the hook downloads `pdfium-android-arm64.tgz` of release `chromium/8125` from GitHub and **fails the build unless its SHA-256 equals the digest pinned inside the package** (`0495e571...97b4`; the same file was downloaded and compared by hand).

## Options considered

| Option | Evidence | Verdict |
|---|---|---|
| A. `pdfrx` with a vendored copy of `pdfium_dart` whose hook skips every target but Android | In a scratch project outside the repository: `flutter test` passed without a C++ toolchain; the Android release build succeeded (254 s) with a `libpdfium.so` byte-identical to the unpatched build's | **Chosen** |
| B. `pdfrx` and the Visual Studio C++ build tools | Works as upstream; several GB on the PC, postponed by you | Later, optional; the patch is then removed |
| C. Android `PdfRenderer` through Kotlin | No download or size; viewer only; no page assembly, so a second engine would be needed for the tools | Rejected |
| D. `pdf` with `printing`; MuPDF | `pdf` cannot import pages; MuPDF is AGPL | Rejected |

## Decision

Use `pdfrx` **3.2.0** and `pdfrx_engine` **0.10.0**, pinned to exact versions, with `pdfium_dart` **0.4.4** taken from `mobile/third_party/pdfium_dart` through `dependency_overrides`. The copy is upstream plus one condition in `hook/build.dart` (`if (input.config.code.targetOS != OS.android) return;`). `tools/vendor-pdfium-dart.ps1` downloads the upstream archive, stops unless its SHA-256 is `b8cfc581...79aa`, applies `mobile/third_party/pdfium_dart.patch` and checks the copy file by file (exit code 0 only if it is exactly upstream plus the patch). The global Pub cache is never modified. The Android PDFium integrity check (`pdfium_archive_integrity.dart`) is untouched.

## Consequences

- Tests and `dart run` work on this PC; they use fakes for PDF work, and real PDFium is exercised on the phone only.
- A third-party package is carried in the repository (MIT, licence kept). Each upgrade of `pdfrx` or `pdfium_dart` needs the script, the patch and the complete gate (Android build, merged manifest, 16 KB alignment) redone. Remove the copy when upstream skips hosts without a toolchain or when the C++ build tools are installed everywhere the tests run.
- The Android build downloads PDFium from GitHub (a network is needed on the build machine; the hash is verified).
- Passwords (D-20): asked for, never stored or logged, and a tool's output is an unprotected copy with a notice; the original is kept. Links in PDFs and text selection are off in the viewer.
- The app gains about 6.6 MB (stored, about 3.4 MB compressed) for `libpdfium.so`, one non-exported activity from `url_launcher` and no permission; PDFium's own licence text must be added to the licence page.

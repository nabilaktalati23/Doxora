# ocr_compare

Spike of the OCR engine choice (P4-S2, decisions D-13, D-14 and gate G-OCR): Tesseract against PaddleOCR (ONNX) on the TECNO CM5. **Read `RESULTS.md`.** Never imported by `mobile/`.

- `corpus_src/`: the pages and their ground truth (`pages.py`), the renderer (`gen.py`), the dictionary extractor.
- `tool/`: `degrade.dart` (clean and photo pictures), `eval.dart` (scoring), `make_plans.py` and `run_plan.sh` (runs on the phone), `error_examples.py`.
- `app_tess/`, `app_paddle/`: the two spike apps (Flutter shells, the engine in Kotlin, started by `adb`).
- `results/`: scores per image (`eval/`), raw output (`raw/`), `error_examples.md`.
- `_work/` (pictures, models, builds) and `_real/` (real pages, personal data) are ignored by Git.

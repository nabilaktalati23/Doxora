#!/bin/sh
# Reads every picture of a folder with Tesseract (inside the measuring container,
# see layout_run.ps1) and writes <name>.txt and <name>.hocr for each.
#
#   layout_run.sh <picture dir> <out dir> [extra tesseract arguments...]
#
# The languages come from the name of the picture, as a person would choose them:
#   s_ar*, s_doc*  -> ara+eng      s_tr* -> tur+eng      s_en* -> eng
#   s_mx*          -> ara+tur+eng  anything else -> ara+tur+eng
# The language data is the one the app bundles (mounted at /tessdata).
in="$1"; out="$2"; shift 2
mkdir -p "$out"
for f in "$in"/*.png "$in"/*.jpg; do
  [ -f "$f" ] || continue
  base=$(basename "$f"); name="${base%.*}"
  case "$name" in
    s_ar*|s_doc*|r_ar*) langs="ara+eng" ;;
    s_tr*|r_tr*) langs="tur+eng" ;;
    s_en*|r_en*) langs="eng" ;;
    *) langs="ara+tur+eng" ;;
  esac
  [ -n "$FORCE_LANGS" ] && langs="$FORCE_LANGS"
  # The two outputs are asked for by variable: the folder of configs (hocr, txt) is not
  # in the language data the app bundles.
  tesseract "$f" "$out/$name" -l "$langs" --tessdata-dir /tessdata "$@" \
    -c tessedit_create_txt=1 -c tessedit_create_hocr=1 >/dev/null 2>&1
done

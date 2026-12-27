#!/bin/sh
# Reads a set of _work/real2/sets with tool/run_set.py inside the measuring image.
#   tool/run_set.sh <set> <result name> [arguments of run_set.py]
# <set> has a folder of pages, <set>.dpi (pages drawn from a PDF) and <set>.flat.
here=$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)
work="$here/_work/real2"
set="$1"; name="$2"; shift 2
mkdir -p "$work/res/$name"
MSYS_NO_PATHCONV=1 docker run --rm \
  -v "$work/sets:/sets:ro" -v "$work/res/$name:/out" -v "$here/tool:/tool:ro" \
  -v "$here/../../mobile/android/app/src/main/assets/tessdata:/tessdata:ro" \
  doxora-tess-bench-pdf python3 /tool/run_set.py "/sets/$set" /out \
  --dpi-file "/sets/$set.dpi" --flat "/sets/$set.flat" "$@"

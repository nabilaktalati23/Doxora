#!/bin/sh
# The figures of a result of tool/run_set.sh. Run from mobile/.
#   sh ../spikes/ocr_compare/tool/eval_set.sh <result name> [arguments of ocr_layout_eval.dart]
w=../spikes/ocr_compare/_work/real2
r="$w/res/$1"; shift
dart run tool/ocr_layout_eval.dart --truth $w/truth --ocr "$r/ocr" --strips "$r/strips" --blacklist "$r/bl" --write-organised "$r/organised" "$@"

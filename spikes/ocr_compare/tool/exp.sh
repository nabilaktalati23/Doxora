#!/bin/sh
# One experiment of the layout study: reads the pictures of a corpus with some Tesseract
# settings, then scores the result by language group (raw text of the engine, and the
# organised text of the layout analysis).
#
#   sh exp.sh <name> <corpus> [suffix] -- <tesseract arguments...>
#   e.g.  sh exp.sh norej structured "" -- --dpi 200 -c textord_noise_rejrows=0
#
# <corpus> is a folder of _work (png/ truth/ inside it); results go to _work/<corpus>/ocr_<name>.
name="$1"; corpus="$2"; suffix="$3"; shift 4
here=$(cd "$(dirname "$0")" && pwd)
work="$here/../_work/$corpus"
pics="png"; [ -n "$suffix" ] && pics="jpg"
wwork=$(cygpath -w "$work"); where=$(cygpath -w "$here")
rm -rf "$work/ocr_$name"
powershell -NoProfile -Command "cd '${where}'; .\\layout_run.ps1 -Pictures '${wwork}\\${pics}' -Out '${wwork}\\ocr_${name}' $*" >/dev/null 2>&1
cd "$here/../../../mobile" || exit 1
echo "== $name  [$*]"
dart run tool/ocr_layout_eval.dart --truth "$work/truth" --ocr "$work/ocr_$name" --suffix "$suffix" --no-structure 2>&1 | awk -F'|' '
  /^s_(ar|doc|mx)|^ar|^mx/ { split($2,a," "); split($3,b," "); ar+=a[1]; arb+=b[1]; arm+=a[3]; arme+=a[4]; na++ }
  /^s_tr|^tr/ { split($2,a," "); split($3,b," "); tr+=a[1]; trb+=b[1]; nt++ }
  /^s_en|^en/ { split($2,a," "); split($3,b," "); en+=a[1]; enb+=b[1]; ne++ }
  /^mean/ { print "   mean raw:" $2 " | organised:" $3 }
  END {
    if (na) printf "   Arabic-set (n=%d): raw CER %.1f miss %.1f extra %.1f | organised CER %.1f\n", na, ar/na, arm/na, arme/na, arb/na
    if (nt) printf "   Turkish    (n=%d): raw CER %.1f | organised CER %.1f\n", nt, tr/nt, trb/nt
    if (ne) printf "   English    (n=%d): raw CER %.1f | organised CER %.1f\n", ne, en/ne, enb/ne
  }'

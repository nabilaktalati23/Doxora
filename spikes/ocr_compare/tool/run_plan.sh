#!/usr/bin/env bash
# Runs one plan on the phone and pulls its results.
#   run_plan.sh <tess|paddle> <plan id>
# Refuses to start unless the launcher or one of the spike apps is in the foreground: if
# anything else is, the phone is in use and nothing is touched. Stops at once if the app dies.
set -u
export MSYS_NO_PATHCONV=1
ADB=/c/Users/nabil/AppData/Local/Android/Sdk/platform-tools/adb.exe
S=1542225595001770
HERE="$(cd "$(dirname "$0")/.." && pwd)"
ENGINE=$1
ID=$2
MAXWAIT=${3:-900}
PKG=com.doxora.spike.spike_ocr_$ENGINE
DIR=/sdcard/Android/data/$PKG/files

focus=$($ADB -s $S shell "dumpsys window | grep mCurrentFocus" | tr -d '\r')
case "$focus" in
  *launcher*|*com.doxora.spike*) ;;
  *) echo "PHONE IN USE: $focus"; exit 3 ;;
esac

cd "$HERE/_work"
$ADB -s $S shell "am force-stop $PKG"
# The app makes its own results folder (one made by adb belongs to the shell user and the
# app cannot write in it).
$ADB -s $S shell "rm -f $DIR/results/$ID.*"
$ADB -s $S push "plans/plan_$ID.json" "$DIR/plan_$ID.json" >/dev/null
$ADB -s $S shell "am start -n $PKG/.MainActivity --es plan plan_$ID.json" | tail -1
start=$(date +%s)
status=timeout
sleep 6
while [ $(( $(date +%s) - start )) -lt $MAXWAIT ]; do
  if $ADB -s $S shell "test -f $DIR/results/$ID.done && echo yes" | grep -q yes; then status=done; break; fi
  if [ -z "$($ADB -s $S shell pidof $PKG | tr -d '\r')" ]; then status=APP_DIED; break; fi
  sleep 4
done
echo "run $ID: $status after $(( $(date +%s) - start )) s"
mkdir -p "results/$ENGINE"
$ADB -s $S pull "$DIR/results/$ID.jsonl" "results/$ENGINE/$ID.jsonl" 2>&1 | tail -1

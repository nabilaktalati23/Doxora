#!/bin/bash
# usage: spike_run.sh scenario [timeout_s]
export MSYS_NO_PATHCONV=1
ADB=/c/Users/nabil/AppData/Local/Android/Sdk/platform-tools/adb.exe; S=1542225595001770
PKG=com.doxora.spike.merge_spike; P=/sdcard/Android/data/$PKG/files/data
sc=$1; to=${2:-240}
f=$($ADB -s $S shell "dumpsys window | grep mCurrentFocus")
echo "$f" | grep -qE "launcher3|$PKG" || { echo "PHONE BUSY: $f" | cut -c1-120; exit 2; }
$ADB -s $S logcat -c
$ADB -s $S shell "am force-stop $PKG; rm -f $P/done_$sc.txt $P/out_$sc.pdf; echo $sc > $P/scenario.txt; chmod 666 $P/scenario.txt; am start -n $PKG/.MainActivity >/dev/null"
for i in $(seq 1 $((to/2))); do
  sleep 2
  if $ADB -s $S shell "[ -f $P/done_$sc.txt ]" 2>/dev/null; then echo "[$sc] finished in ~$((i*2))s"; break; fi
  pid=$($ADB -s $S shell pidof $PKG | tr -d '\r')
  if [ -z "$pid" ] && [ $i -gt 3 ]; then echo "[$sc] PROCESS GONE without done file (killed or crashed) after ~$((i*2))s"; break; fi
done
$ADB -s $S logcat -d | grep -a " flutter : SPIKE " | sed 's/.* flutter : SPIKE //' | tr -d '\r' | python -X utf8 -c "
import sys,json
for l in sys.stdin:
    try: d=json.loads(l)
    except Exception: continue
    keys=['stage','t_s','rss_mb','pss_mb','hwm_mb','stagePeakRss_mb','stagePeakPss_mb','stagePeakTmp_mb','stagePeakOut_mb']
    ex={k:v for k,v in d.items() if k not in keys+['scenario']}
    print(' | '.join(f'{k}={d[k]}' for k in keys if k in d), ('| '+json.dumps(ex)) if ex else '')
"
$ADB -s $S logcat -d | grep -aE "lowmemorykiller|Killing|am_kill.*merge_spike|am_proc_died.*merge_spike" | tail -3 | cut -c1-200
$ADB -s $S shell "am force-stop $PKG"

#!/bin/bash
# usage: run_r.sh scenario [timeout_s] : runs one rotation scenario of the spike, prints its log lines, pulls the output
export MSYS_NO_PATHCONV=1
ADB=/c/Users/nabil/AppData/Local/Android/Sdk/platform-tools/adb.exe; S=1542225595001770
PKG=com.doxora.spike.merge_spike; P=/sdcard/Android/data/$PKG/files/data
O=/c/Users/nabil/AppData/Local/Temp/claude/C--Projects-Doxora/9f6370bc-73fe-4800-a750-e75b14295d59/scratchpad/t6
sc=$1; to=${2:-240}
f=$($ADB -s $S shell "dumpsys window | grep mCurrentFocus")
echo "$f" | grep -qE "launcher3|$PKG|=null" || { echo "PHONE BUSY: $f" | cut -c1-120; exit 2; }
$ADB -s $S logcat -c
$ADB -s $S shell "am force-stop $PKG; rm -f $P/done_$sc.txt $P/out_$sc.pdf $P/results.txt; echo $sc > $P/scenario.txt; chmod 666 $P/scenario.txt; am start -n $PKG/.MainActivity >/dev/null"
for i in $(seq 1 $((to/2))); do
  sleep 2
  if $ADB -s $S shell "[ -f $P/done_$sc.txt ]" 2>/dev/null; then echo "[$sc] finished in ~$((i*2))s"; break; fi
  pid=$($ADB -s $S shell pidof $PKG | tr -d '\r')
  if [ -z "$pid" ] && [ $i -gt 3 ]; then echo "[$sc] PROCESS GONE without done file after ~$((i*2))s"; break; fi
done
$ADB -s $S logcat -d | grep -a " flutter : SPIKE " | sed 's/.* flutter : SPIKE //' | tr -d '\r' > $O/log_$sc.txt
cd $O; python -X utf8 - "log_$sc.txt" <<'PY'
import sys,json
for l in open(sys.argv[1],encoding='utf8'):
    try: d=json.loads(l)
    except Exception: continue
    base=['stage','t_s','pss_mb','hwm_mb','stagePeakPss_mb','stagePeakTmp_mb','stagePeakOut_mb']
    ex={k:v for k,v in d.items() if k not in base+['scenario','rss_mb','stagePeakRss_mb']}
    print(' | '.join(f'{k}={d[k]}' for k in base if k in d), ('| '+json.dumps(ex,ensure_ascii=False)) if ex else '')
PY
mkdir -p $O/out; cd $O/out
$ADB -s $S pull $P/out_$sc.pdf out_$sc.pdf >/dev/null 2>&1 && echo "pulled out_$sc.pdf ($(stat -c %s out_$sc.pdf) bytes)"
for r in $($ADB -s $S shell "ls $P | grep render_$sc" | tr -d '\r'); do $ADB -s $S pull $P/$r $r >/dev/null 2>&1; done
$ADB -s $S logcat -d | grep -aE "lowmemorykiller|am_kill.*merge_spike|am_proc_died.*merge_spike" | tail -2 | cut -c1-160
$ADB -s $S shell "am force-stop $PKG"

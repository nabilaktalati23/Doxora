#!/bin/bash
# Reads the 200-page PDF with the OCR screen of the app and samples the memory of the process.
export MSYS_NO_PATHCONV=1 PYTHONIOENCODING=utf-8
SP=/c/Users/nabil/AppData/Local/Temp/claude/C--Projects-Doxora/d80cfad9-1181-42c0-9f9f-74a311492f53/scratchpad
ADB=/c/Users/nabil/AppData/Local/Android/Sdk/platform-tools/adb.exe
S=1542225595001770
OUT=$SP/final/big; mkdir -p $OUT; : > $OUT/series.txt
cd $SP
"$ADB" -s $S logcat -c
START=$(date +%s)
python readdoc.py "d_pages200 - Compressed_B" ar,tr,en - 2 > $OUT/start.txt 2>&1
peak=0
for i in $(seq 1 200); do
  sleep 6
  mi=$("$ADB" -s $S shell dumpsys meminfo com.doxora.app | tr -d '\r')
  pss=$(echo "$mi" | grep "TOTAL PSS" | sed 's/[^0-9 ]//g' | awk '{print $1}')
  rss=$(echo "$mi" | grep "TOTAL PSS" | sed 's/.*TOTAL RSS: *//' | awk '{print $1}')
  now=$(( $(date +%s) - START ))
  echo "t=${now}s pss_kb=$pss rss_kb=$rss" >> $OUT/series.txt
  if [ -n "$pss" ] && [ "$pss" -gt "$peak" ]; then peak=$pss; echo "$mi" > $OUT/meminfo_peak.txt; fi
  if [ $((i % 5)) -eq 0 ]; then
    state=$(python - <<'EOF'
import ui, re
try:
    ns = list(ui.nodes())
    if any(re.search('Önceki sayfa|Sonraki sayfa', d) for _, d, *_ in ns): print('DONE')
    else:
        m = [d for _, d, *_ in ns if re.search(r'\d+ / \d+|%|sayfa', d)]
        print('RUN ' + ' | '.join(m[:3]))
except SystemExit:
    print('FOREGROUND-LOST')
EOF
)
    echo "t=${now}s state: $state" >> $OUT/series.txt
    case "$state" in DONE*|FOREGROUND-LOST*) break;; esac
  fi
done
echo "elapsed $(( $(date +%s) - START )) s; peak PSS sampled $((peak/1024)) MB; last state: $state" > $OUT/summary.txt
"$ADB" -s $S logcat -d -b crash > $OUT/crash.txt
"$ADB" -s $S logcat -d | grep -E "FATAL EXCEPTION|ANR in|Fatal signal|am_anr|am_crash|lowmemorykiller|Out of memory|OOM" > $OUT/anr_oom.txt

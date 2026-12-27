#!/bin/bash
# usage: monitor.sh outfile seconds  -- every second: PSS/RSS of Doxora (KB), used KB of /data
export MSYS_NO_PATHCONV=1
ADB=/c/Users/nabil/AppData/Local/Android/Sdk/platform-tools/adb.exe; S=1542225595001770
out=$1; n=$2; : > $out
for i in $(seq 1 $n); do
  t=$(date +%s.%N | cut -c1-14)
  line=$($ADB -s $S shell "dumpsys meminfo com.doxora.app | grep -E 'TOTAL PSS|TOTAL RSS' | head -1; df -k /data | tail -1" | tr -d '\r' | tr '\n' ' ' | tr -s ' ')
  echo "$t $line" >> $out
  sleep 0.4
done

#!/bin/sh

TOTAL_BYTES=$(sysctl -n hw.memsize 2>/dev/null || echo 0)

MEM_INFO=$(vm_stat 2>/dev/null | awk -v total="$TOTAL_BYTES" '
  /page size of/ {
    for (i = 1; i <= NF; i++) {
      if ($i ~ /^[0-9]+$/) { ps = $i; break }
    }
  }
  /Pages active:/                 { gsub(/\./, "", $3); active = $3 }
  /Pages wired down:/             { gsub(/\./, "", $4); wired = $4 }
  /Pages occupied by compressor:/ { gsub(/\./, "", $5); comp = $5 }
  /Pages purgeable:/              { gsub(/\./, "", $3); purge = $3 }
  END {
    if (ps == 0 || total == 0) {
      print "-- 0"
      exit
    }
    used = (active + wired + comp - purge) * ps
    if (used < 0) used = 0
    gib = 1073741824
    used_g = used / gib
    total_g = total / gib
    pct = (used * 100) / total
    printf "%.1fG/%.0fG %.0f\n", used_g, total_g, pct
  }
')

MEM_STR=$(printf '%s' "$MEM_INFO" | awk '{print $1}')
MEM_PCT=$(printf '%s' "$MEM_INFO" | awk '{print $2}')

COLOR="0xffcdd6f4"
if [ "$MEM_PCT" -ge 90 ] 2>/dev/null; then
  COLOR="0xfff38ba8"
elif [ "$MEM_PCT" -ge 80 ] 2>/dev/null; then
  COLOR="0xfff9e2af"
fi

sketchybar --set "$NAME" label="Mem: $MEM_STR" label.color="$COLOR"

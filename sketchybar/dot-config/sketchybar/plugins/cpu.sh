#!/bin/sh

CPU_PCT=$(top -l 2 -n 0 -s 1 2>/dev/null | awk '
  /CPU usage:/ {
    gsub(/%/, "", $3)
    gsub(/%/, "", $5)
    pct = $3 + $5
  }
  END {
    if (pct == "") print "--"
    else printf "%2.0f", pct
  }
')

COLOR="0xffcdd6f4"
if [ "$CPU_PCT" != "--" ]; then
  if [ "$CPU_PCT" -ge 85 ] 2>/dev/null; then
    COLOR="0xfff38ba8"
  elif [ "$CPU_PCT" -ge 60 ] 2>/dev/null; then
    COLOR="0xfff9e2af"
  fi
fi

sketchybar --set "$NAME" label="CPU: ${CPU_PCT}%" label.color="$COLOR"

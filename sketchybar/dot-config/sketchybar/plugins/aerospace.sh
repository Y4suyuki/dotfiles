#!/bin/sh

export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin:/run/current-system/sw/bin"

FOCUSED_INFO=$(aerospace list-workspaces --focused --format '%{workspace} %{monitor-id}' 2>/dev/null)
if [ -z "$FOCUSED_INFO" ]; then
  sketchybar --set "$NAME" label="Aero: off" label.color="0xff6c7086"
  exit 0
fi

FOCUSED_WS=$(printf '%s' "$FOCUSED_INFO" | awk '{print $1}')
MONITOR_ID=$(printf '%s' "$FOCUSED_INFO" | awk '{print $2}')

if [ -n "$FOCUSED_WORKSPACE" ]; then
  FOCUSED_WS="$FOCUSED_WORKSPACE"
fi

NON_EMPTY=$(aerospace list-workspaces --monitor focused --empty no 2>/dev/null)

LABEL=$(printf '%s\n' "$NON_EMPTY" | awk -v f="$FOCUSED_WS" -v m="$MONITOR_ID" '
  NF {
    if ($1 == f) { seen = 1; items[++n] = "[" $1 "]" }
    else { items[++n] = $1 }
  }
  END {
    if (!seen && f != "") items[++n] = "[" f "]"
    out = "D" m ":"
    for (i = 1; i <= n; i++) out = out " " items[i]
    print out
  }
')

sketchybar --set "$NAME" label="$LABEL" label.color="0xffcba6f7"

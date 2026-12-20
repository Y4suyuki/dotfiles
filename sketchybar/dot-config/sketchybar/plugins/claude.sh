#!/bin/sh

OUT=$(/usr/bin/python3 - <<'PY'
import glob
import json
import os
import unicodedata

SESSIONS_DIR = os.path.expanduser("~/.claude/sessions")
IDX_FILE = "/tmp/sketchybar_claude_idx"
MAX_COLS = 16

def pid_alive(pid):
    try:
        os.kill(int(pid), 0)
        return True
    except PermissionError:
        return True
    except Exception:
        return False

def truncate(text, max_cols):
    cols = 0
    buf = []
    for ch in text:
        w = 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1
        if cols + w > max_cols - 1:
            return "".join(buf) + "…"
        buf.append(ch)
        cols += w
    return text

sessions = []
for path in glob.glob(os.path.join(SESSIONS_DIR, "*.json")):
    try:
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        continue
    pid = data.get("pid")
    if not pid or not pid_alive(pid):
        continue
    status = str(data.get("status") or "idle").lower()
    name = (data.get("name") or "").strip()
    if not name:
        cwd = data.get("cwd") or ""
        name = os.path.basename(cwd.rstrip("/")) or str(pid)
    updated = data.get("updatedAt") or data.get("startedAt") or 0
    sessions.append({
        "name": name,
        "status": status,
        "active": status not in ("idle", "stopped", "done"),
        "updated": updated,
    })

# Active sessions first, then most recently updated
sessions.sort(key=lambda s: (not s["active"], -s["updated"]))

count = len(sessions)
active_count = sum(1 for s in sessions if s["active"])

if count == 0:
    print("0xff6c7086\tClaude(0)")
else:
    idx = 0
    try:
        with open(IDX_FILE, "r", encoding="utf-8") as f:
            idx = int(f.read().strip())
    except Exception:
        pass
    idx %= count
    cur = sessions[idx]
    try:
        with open(IDX_FILE, "w", encoding="utf-8") as f:
            f.write(str((idx + 1) % count))
    except Exception:
        pass

    name = truncate(cur["name"], MAX_COLS)
    if active_count > 0:
        label = f"Claude({count}·{active_count}▶): {name}"
        color = "0xfffab387"
    else:
        label = f"Claude({count}): {name}"
        color = "0xffcdd6f4"
    print(f"{color}\t{label}")
PY
)

COLOR=$(printf '%s' "$OUT" | cut -f1)
LABEL=$(printf '%s' "$OUT" | cut -f2-)

sketchybar --set "$NAME" label="$LABEL" label.color="$COLOR"

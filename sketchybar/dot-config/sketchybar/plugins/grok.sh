#!/bin/sh

OUT=$(/usr/bin/python3 - <<'PY'
import json
import os
import time
import unicodedata

DAEMON_DIR = os.path.expanduser("~/.grok/agent-host-daemon")
DAEMON_JSON = os.path.join(DAEMON_DIR, "daemon.json")
STORES_DIR = os.path.join(DAEMON_DIR, "cursor_agent_stores")
SESSIONS_DIR = os.path.join(DAEMON_DIR, "sessions")
IDX_FILE = "/tmp/sketchybar_grok_idx"
MAX_COLS = 16
ACTIVE_WINDOW_SEC = 30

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

daemon_running = False
try:
    with open(DAEMON_JSON, "r", encoding="utf-8") as f:
        info = json.load(f)
    daemon_running = pid_alive(info.get("pid"))
except Exception:
    pass

if not daemon_running:
    print("0xff6c7086\tGrok: off")
    raise SystemExit(0)

now = time.time()
sessions = []
seen = set()

if os.path.isdir(STORES_DIR):
    for entry in os.listdir(STORES_DIR):
        meta_path = os.path.join(SESSIONS_DIR, entry, "meta.json")
        if not os.path.isfile(meta_path):
            continue
        try:
            with open(meta_path, "r", encoding="utf-8") as f:
                meta = json.load(f)
        except Exception:
            continue
        if meta.get("isArchived"):
            continue
        seen.add(entry)
        wal_path = os.path.join(SESSIONS_DIR, entry, "session.sqlite-wal")
        mtime = os.path.getmtime(wal_path) if os.path.exists(wal_path) else os.path.getmtime(meta_path)
        title = (meta.get("title") or entry[:8]).strip()
        sessions.append({
            "title": title,
            "active": (now - mtime) <= ACTIVE_WINDOW_SEC,
            "mtime": mtime,
        })

sessions.sort(key=lambda s: (not s["active"], -s["mtime"]))

count = len(sessions)
active_count = sum(1 for s in sessions if s["active"])

if count == 0:
    print("0xffa6adc8\tGrok(0)")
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

    title = truncate(cur["title"], MAX_COLS)
    if active_count > 0:
        label = f"Grok({count}·{active_count}▶): {title}"
        color = "0xff89b4fa"
    else:
        label = f"Grok({count}): {title}"
        color = "0xffcdd6f4"
    print(f"{color}\t{label}")
PY
)

COLOR=$(printf '%s' "$OUT" | cut -f1)
LABEL=$(printf '%s' "$OUT" | cut -f2-)

sketchybar --set "$NAME" label="$LABEL" label.color="$COLOR"

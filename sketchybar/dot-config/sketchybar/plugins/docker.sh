#!/bin/sh

export PATH="$PATH:/usr/local/bin:/opt/homebrew/bin:/run/current-system/sw/bin"

OUT=$(/usr/bin/python3 - <<'PY'
import json
import os
import subprocess
import time

STATE_FILE = "/tmp/sketchybar_docker_state.json"
POLL_INTERVAL = 10
MAX_LEN = 18

now = time.time()
state = {"last_poll": 0, "status": "off", "names": [], "idx": 0}
try:
    with open(STATE_FILE, "r", encoding="utf-8") as f:
        state.update(json.load(f))
except Exception:
    pass

if now - state.get("last_poll", 0) >= POLL_INTERVAL:
    try:
        res = subprocess.run(
            ["docker", "ps", "--format", "{{.Names}}"],
            capture_output=True,
            text=True,
            timeout=2,
        )
        if res.returncode == 0:
            names = sorted(line.strip() for line in res.stdout.splitlines() if line.strip())
            state["status"] = "on"
            state["names"] = names
        else:
            state["status"] = "off"
            state["names"] = []
    except Exception:
        state["status"] = "off"
        state["names"] = []
    state["last_poll"] = now

names = state["names"]
count = len(names)

if state["status"] == "off":
    label = "docker: off"
    color = "0xff6c7086"
elif count == 0:
    label = "docker(0)"
    color = "0xffa6adc8"
else:
    idx = state.get("idx", 0) % count
    name = names[idx]
    if len(name) > MAX_LEN:
        head = MAX_LEN * 2 // 5
        tail = MAX_LEN - 1 - head
        name = f"{name[:head]}…{name[-tail:]}"
    label = f"docker({count}): {name}"
    color = "0xff89dceb"
    state["idx"] = (idx + 1) % count

try:
    with open(STATE_FILE, "w", encoding="utf-8") as f:
        json.dump(state, f)
except Exception:
    pass

print(f"{color}\t{label}")
PY
)

COLOR=$(printf '%s' "$OUT" | cut -f1)
LABEL=$(printf '%s' "$OUT" | cut -f2-)

sketchybar --set "$NAME" label="$LABEL" label.color="$COLOR"

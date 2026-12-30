#!/bin/sh

OUT=$(/usr/bin/python3 - <<'PY'
import os
import plistlib
import subprocess

data = {}
try:
    raw = subprocess.check_output(
        ["/usr/bin/defaults", "export", "com.apple.HIToolbox", "-"],
        stderr=subprocess.DEVNULL,
    )
    data = plistlib.loads(raw)
except Exception:
    try:
        with open(os.path.expanduser("~/Library/Preferences/com.apple.HIToolbox.plist"), "rb") as f:
            data = plistlib.load(f)
    except Exception:
        print("0xff6c7086\t--")
        raise SystemExit(0)

sources = data.get("AppleSelectedInputSources") or []
active = None
for src in sources:
    kind = src.get("InputSourceKind", "")
    if kind == "Non Keyboard Input Method":
        continue
    active = src
    if kind == "Input Mode":
        break

if not active:
    print("0xff6c7086\t--")
    raise SystemExit(0)

mode = str(active.get("Input Mode") or "")
bundle = str(active.get("Bundle ID") or "")
layout = str(active.get("KeyboardLayout Name") or "")

if "Katakana" in mode:
    label, color = "ア", "0xfff9e2af"
elif "HalfWidthKana" in mode:
    label, color = "ｱ", "0xfff9e2af"
elif "Roman" in mode or layout in ("ABC", "U.S.", "US", "Roman"):
    label, color = "EN", "0xffcdd6f4"
elif "Japanese" in mode or "azooKey" in bundle or "Kotoeri" in bundle:
    label, color = "あ", "0xfff38ba8"
else:
    label = layout or (mode.rsplit(".", 1)[-1] if mode else bundle.rsplit(".", 1)[-1]) or "--"
    color = "0xffcdd6f4"

print(f"{color}\t{label}")
PY
)

COLOR=$(printf '%s' "$OUT" | cut -f1)
LABEL=$(printf '%s' "$OUT" | cut -f2-)

sketchybar --set "$NAME" label="$LABEL" label.color="$COLOR"

#!/usr/bin/env bash
# 使い方: render.sh <作業フォルダ>
# durations.txt に並んだシーン id ごとに、Chrome で scenes.html#<id> を開いて frames/<id>.png を撮る。
# Chrome の場所は CHROME で変えられる。
set -euo pipefail
dir="$(cd "${1:-.}" && pwd)"
chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
mkdir -p "$dir/frames"

while read -r id _; do
  [[ -z "$id" || "$id" == \#* ]] && continue
  rm -f "$dir/frames/$id.png"
  # 画面のない状態で動かすと CVDisplayLink などの警告が大量に出るが、撮影には影響しないので捨てる
  "$chrome" --headless --hide-scrollbars --window-size=1920,1080 \
    --screenshot="$dir/frames/$id.png" "file://$dir/scenes.html#$id" </dev/null >/dev/null 2>&1 || true
  if [[ ! -s "$dir/frames/$id.png" ]]; then
    echo "失敗: $id.png を撮れなかった" >&2
    exit 1
  fi
  echo "撮影: frames/$id.png"
done < "$dir/durations.txt"

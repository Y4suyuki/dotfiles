#!/usr/bin/env bash
# 使い方: build.sh <作業フォルダ>
# <作業フォルダ>/durations.txt（1 行に「シーン id 秒数」）の順に、frames/<id>.png を秒数ぶん表示する mp4 を作る。
# SKIP_RENDER=1 で PNG の書き出しを飛ばす。
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
dir="$(cd "${1:-.}" && pwd)"

[[ "${SKIP_RENDER:-}" == 1 ]] || "$here/render.sh" "$dir"

# 静止画を concat demuxer で直接つなぐと尺がずれるため、シーンごとに動画にしてからつなぐ
list="$dir/frames/list.txt"
: > "$list"
while read -r id sec; do
  [[ -z "$id" || "$id" == \#* ]] && continue
  ffmpeg -nostdin -v error -y -loop 1 -framerate 30 -t "$sec" -i "$dir/frames/$id.png" \
    -c:v libx264 -pix_fmt yuv420p -r 30 "$dir/frames/$id.mp4"
  echo "file '$id.mp4'" >> "$list"
done < "$dir/durations.txt"

out="$dir/$(basename "$dir").mp4"
ffmpeg -v error -y -f concat -safe 0 -i "$list" -c copy "$out"
echo "done: $out ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out") 秒)"

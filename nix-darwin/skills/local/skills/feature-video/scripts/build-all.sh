#!/usr/bin/env bash
# 使い方: build-all.sh <動画フォルダの親>  例: build-all.sh feature-videos
# 親の直下で scenes.html と durations.txt がそろっているフォルダを、すべて build.sh で書き出す。
# 1 本失敗しても残りは続け、最後に成功・失敗の一覧を出す。
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "${1:-.}" && pwd)"

ok=(); ng=()
for dir in "$root"/*/; do
  dir="${dir%/}"
  [[ -f "$dir/scenes.html" && -f "$dir/durations.txt" ]] || continue
  name="$(basename "$dir")"
  echo "=== $name"
  if "$here/build.sh" "$dir"; then ok+=("$name"); else ng+=("$name"); fi
done

echo
echo "成功 ${#ok[@]} 本: ${ok[*]:-なし}"
echo "失敗 ${#ng[@]} 本: ${ng[*]:-なし}"
[[ ${#ng[@]} -eq 0 ]]

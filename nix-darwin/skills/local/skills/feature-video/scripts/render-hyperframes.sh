#!/usr/bin/env bash
# 使い方: render-hyperframes.sh <作業フォルダ> [<作業フォルダ> ...]
# hyperframes.py でプロジェクトを作り直してから、HyperFrames で <フォルダ>/<フォルダ>-hyperframes.mp4 に書き出す。
# 先に narrate.py で音声と durations-narrated.txt を作っておく。Chrome を使うので sandbox の外で実行する。
# 1 本失敗しても残りは続け、最後に成功・失敗の一覧を出す。
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
hf="hyperframes@0.9.56"

if [[ $# -eq 0 ]]; then
  echo "使い方: render-hyperframes.sh <作業フォルダ> [<作業フォルダ> ...]" >&2
  exit 2
fi

ok=(); ng=()
for arg in "$@"; do
  dir="$(cd "$arg" && pwd)"
  s="$(basename "$dir")"
  echo "=== $s"
  # NODE_USE_SYSTEM_CA が付いていると Node が起動しない環境があるため外す
  if python3 "$here/hyperframes.py" "$dir" \
    && env -u NODE_USE_SYSTEM_CA npx -y "$hf" render "$dir/hyperframes" -o "$dir/$s-hyperframes.mp4"; then
    ok+=("$s")
  else
    ng+=("$s")
  fi
done

echo
echo "成功 ${#ok[@]} 本: ${ok[*]:-なし}"
echo "失敗 ${#ng[@]} 本: ${ng[*]:-なし}"
[[ ${#ng[@]} -eq 0 ]]

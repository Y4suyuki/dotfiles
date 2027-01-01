#!/usr/bin/env python3
"""機能説明動画のフォルダに、AivisSpeech でナレーションを付ける。

使い方（AivisSpeech を起動したまま）:
    narrate.py <作業フォルダ> [<作業フォルダ> ...]

各フォルダの narration.txt（1 行に「シーン id <TAB> 読み上げ文」）を読み上げて frames/<id>.<キー>.wav を作り、
frames/<id>.png に音声を重ねた <フォルダ>/<フォルダ>-narrated.mp4 と、durations-narrated.txt を書く。
音声が durations.txt の秒数より長いシーンは、音声に合わせて延ばす。PNG が無ければ render.sh で撮る。

環境変数:
    AIVIS_URL      エンジンの URL（既定 http://127.0.0.1:10101）
    AIVIS_SPEAKER  声のスタイル ID。未指定なら /speakers の先頭の声を使う
    AIVIS_SPEED    読み上げの速さ（speedScale、既定 1.0）
    NARRATE_DRY=1  エンジンを呼ばず、文字数から長さを見積もった無音で組み立てる（動作確認用）
"""
import hashlib
import json
import os
import subprocess
import sys
import urllib.parse
import urllib.request
import wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
RENDER = HERE / "render.sh"
LEAD = 0.4  # シーンが切り替わってから話し始めるまで
TAIL = 0.8  # 話し終えてから次のシーンまで

BASE = os.environ.get("AIVIS_URL", "http://127.0.0.1:10101").rstrip("/")
SPEED = float(os.environ.get("AIVIS_SPEED", "1.0"))
DRY = os.environ.get("NARRATE_DRY") == "1"
# 手元のエンジンに直接つなぐため、プロキシの環境変数は使わない
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))


def http(method, path, params=None, body=None):
    url = f"{BASE}{path}" + (f"?{urllib.parse.urlencode(params)}" if params else "")
    data = json.dumps(body).encode() if body is not None else (b"" if method == "POST" else None)
    req = urllib.request.Request(url, data=data, method=method)
    if body is not None:
        req.add_header("Content-Type", "application/json")
    with opener.open(req, timeout=120) as res:
        return res.read()


def pick_speaker():
    if DRY:
        return "dry"
    if os.environ.get("AIVIS_SPEAKER"):
        return os.environ["AIVIS_SPEAKER"]
    try:
        speakers = json.loads(http("GET", "/speakers"))
    except OSError as e:
        sys.exit(f"AivisSpeech に接続できない（{BASE}）。アプリを起動してから実行する: {e}")
    sp = speakers[0]
    style = sp["styles"][0]
    print(f"声: {sp['name']}（{style['name']}） id={style['id']}  ※ AIVIS_SPEAKER で変えられる")
    return str(style["id"])


def synthesize(text, speaker, out):
    if DRY:
        sec = max(1.0, len(text) / 7.5)
        run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "lavfi", "-i",
             "anullsrc=r=44100:cl=mono", "-t", f"{sec:.2f}", str(out)])
        return
    query = json.loads(http("POST", "/audio_query", {"text": text, "speaker": speaker}))
    query["speedScale"] = SPEED
    out.write_bytes(http("POST", "/synthesis", {"speaker": speaker}, query))


def wav_seconds(path):
    with wave.open(str(path)) as w:
        return w.getnframes() / w.getframerate()


def run(cmd):
    subprocess.run(cmd, check=True)


def build(d, speaker):
    slug = d.name
    frames = d / "frames"
    scenes = [l.split() for l in (d / "durations.txt").read_text().splitlines() if l.strip() and not l.startswith("#")]
    lines = dict(l.split("\t", 1) for l in (d / "narration.txt").read_text().splitlines() if "\t" in l)

    if any(not (frames / f"{sid}.png").exists() for sid, _ in scenes):
        run([str(RENDER), str(d)])

    parts, timeline = [], []
    for sid, sec in scenes:
        text = lines.get(sid, "").strip()
        dur = float(sec)
        wav = None
        if not text:
            # 台本から消したシーンの古い音声が、hyperframes.py に拾われないように消す
            for old in frames.glob(f"{sid}.*.wav"):
                old.unlink()
        if text:
            # 文・声・速さが変わったときだけ作り直す
            key = hashlib.sha1(f"{speaker}|{SPEED}|{text}".encode()).hexdigest()[:10]
            wav = frames / f"{sid}.{key}.wav"
            if not wav.exists():
                for old in frames.glob(f"{sid}.*.wav"):
                    old.unlink()
                synthesize(text, speaker, wav)
            dur = max(dur, LEAD + wav_seconds(wav) + TAIL)
        mp4 = frames / f"{sid}.narrated.mp4"
        cmd = ["ffmpeg", "-nostdin", "-v", "error", "-y",
               "-loop", "1", "-framerate", "30", "-t", f"{dur:.3f}", "-i", str(frames / f"{sid}.png")]
        if wav:
            cmd += ["-i", str(wav), "-filter_complex", f"[1:a]adelay={int(LEAD * 1000)}:all=1,apad[a]", "-map", "0:v", "-map", "[a]"]
        else:
            cmd += ["-f", "lavfi", "-i", "anullsrc=r=48000:cl=mono", "-map", "0:v", "-map", "1:a"]
        cmd += ["-t", f"{dur:.3f}", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-r", "30",
                "-c:a", "aac", "-ar", "48000", "-ac", "1", str(mp4)]
        run(cmd)
        parts.append(mp4)
        timeline.append(f"{sid} {dur:.1f}")

    lst = frames / "narrated-list.txt"
    lst.write_text("".join(f"file '{p.name}'\n" for p in parts))
    out = d / f"{slug}-narrated.mp4"
    run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(lst), "-c", "copy", str(out)])
    (d / "durations-narrated.txt").write_text("\n".join(timeline) + "\n")
    total = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(out)],
                           capture_output=True, text=True).stdout.strip()
    print(f"done: {out}（{float(total):.1f} 秒）")


def main():
    if len(sys.argv) < 2:
        sys.exit("使い方: narrate.py <作業フォルダ> [<作業フォルダ> ...]")
    dirs = [Path(a).resolve() for a in sys.argv[1:]]
    speaker = pick_speaker()
    ok, ng = [], []
    for d in dirs:
        slug = d.name
        print(f"=== {slug}")
        try:
            build(d, speaker)
            ok.append(slug)
        except (subprocess.CalledProcessError, OSError, KeyError, ValueError) as e:
            print(f"失敗: {slug}: {e}", file=sys.stderr)
            ng.append(slug)
    print(f"\n成功 {len(ok)} 本: {' '.join(ok) or 'なし'}")
    print(f"失敗 {len(ng)} 本: {' '.join(ng) or 'なし'}")
    sys.exit(1 if ng else 0)


if __name__ == "__main__":
    main()

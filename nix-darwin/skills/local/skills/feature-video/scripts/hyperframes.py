#!/usr/bin/env python3
"""作業フォルダ（scenes.html・narrate.py で作った wav）から、HyperFrames のプロジェクトを作る。

使い方:
    hyperframes.py <作業フォルダ> [<作業フォルダ> ...]
    → <作業フォルダ>/hyperframes/ に index.html・compositions/・assets/ ができる

シーンの長さは durations-narrated.txt（無ければ durations.txt）、ナレーションは frames/<id>.*.wav を使う。
各シーンには、字幕 → 画面 → 強調枠の順に出てくるアニメーションを付ける。
"""
import re
import shutil
import sys
import wave
from pathlib import Path

LEAD = 0.4  # シーン頭から話し始めるまで（narrate.py と同じ）
GSAP = "https://cdn.jsdelivr.net/npm/gsap@3.12.5/dist/gsap.min.js"


def wav_seconds(p):
    with wave.open(str(p)) as w:
        return w.getnframes() / w.getframerate()


def scene_css(css, sid):
    # 1 枚ずつ撮るための :target まわりと、固定サイズの .scene を、シーンの root に合わせて置き換える
    css = re.sub(r"/\*[^*]*#sN[^*]*\*/", "", css)
    css = re.sub(r"body:has\([^{]*\{[^}]*\}", "", css)
    css = re.sub(r"\.scene:target\s*\{[^}]*\}", "", css)
    css = re.sub(r"\s*body\s*\{[^}]*\}", "", css)
    css = re.sub(r"\.scene\s*\{[^}]*\}", "", css, count=1)
    css = css.replace('"Hiragino Sans", "Noto Sans JP", sans-serif', '"Noto Sans JP", sans-serif')
    css = css.replace("Menlo, monospace", '"JetBrains Mono", monospace')
    head = (
        f"#root {{ position: absolute; inset: 0; }}\n"
        f"#{sid}-scene {{ position: absolute; inset: 0; background: var(--bg); overflow: hidden; display: flex; flex-direction: column;"
        f" font-family: \"Noto Sans JP\", sans-serif; color: var(--gray-900); }}\n"
    )
    return head + css


def scene_script(sid):
    s = f"#{sid}-scene"
    return f"""
  <script>
    (function () {{
      const tl = gsap.timeline({{ paused: true }});
      const q = (sel) => Array.from(document.querySelectorAll("{s} " + sel));
      const caps = q(".cap > *");
      if (caps.length) {{
        tl.fromTo(caps, {{ opacity: 0, y: 28 }}, {{ opacity: 1, y: 0, duration: 0.5, ease: "power3.out", stagger: 0.12 }}, 0.1);
      }} else {{
        tl.fromTo(Array.from(document.querySelector("{s}").children), {{ opacity: 0, y: 36 }},
          {{ opacity: 1, y: 0, duration: 0.6, ease: "power3.out", stagger: 0.18 }}, 0.1);
      }}
      const stage = q(".stage");
      if (stage.length) {{
        tl.fromTo(stage, {{ opacity: 0, y: 40 }}, {{ opacity: 1, y: 0, duration: 0.6, ease: "power3.out" }}, 0.45);
      }}
      const rows = q(".lrow:not(.th), .hc .f, .card li");
      if (rows.length) {{
        tl.fromTo(rows, {{ opacity: 0, x: -16 }}, {{ opacity: 1, x: 0, duration: 0.35, ease: "power2.out", stagger: 0.05 }}, 0.8);
      }}
      const pops = q(".menu, .note, .hc");
      if (pops.length) {{
        tl.fromTo(pops, {{ opacity: 0, scale: 0.94 }}, {{ opacity: 1, scale: 1, duration: 0.4, ease: "back.out(1.6)", stagger: 0.15 }}, 1.3);
      }}
      const hls = q(".hl");
      if (hls.length) {{
        tl.fromTo(hls, {{ outlineColor: "rgba(245,158,11,0)" }}, {{ outlineColor: "rgba(245,158,11,1)", duration: 0.3, stagger: 0.2 }}, 1.6);
        tl.fromTo(hls, {{ scale: 1 }}, {{ scale: 1.03, duration: 0.25, yoyo: true, repeat: 1, ease: "sine.inOut", stagger: 0.2 }}, 1.6);
      }}
      window.__timelines = window.__timelines || {{}};
      window.__timelines["{sid}"] = tl;
    }})();
  </script>"""


def main(src):
    slug = src.name
    out = src / "hyperframes"
    html = (src / "scenes.html").read_text()
    css = re.search(r"<style>(.*?)</style>", html, re.S).group(1)
    sections = re.findall(r'<section class="scene" id="(s\d+)"([^>]*)>(.*?)</section>', html, re.S)
    durfile = src / "durations-narrated.txt"
    if not durfile.exists():
        durfile = src / "durations.txt"
    durs = {a: float(b) for a, b in (l.split()[:2] for l in durfile.read_text().splitlines() if l.strip() and not l.startswith("#"))}

    if out.exists():
        shutil.rmtree(out)
    (out / "compositions").mkdir(parents=True)
    (out / "assets" / "voice").mkdir(parents=True)

    hosts, audios, t = [], [], 0.0
    for sid, attrs, body in sections:
        dur = durs[sid]
        style = re.search(r'style="([^"]*)"', attrs)
        style_attr = f' style="{style.group(1)}"' if style else ""
        (out / "compositions" / f"{sid}.html").write_text(
            f"""<template>
  <style>
{scene_css(css, sid)}
  </style>
  <div id="root" data-composition-id="{sid}" data-width="1920" data-height="1080">
    <div id="{sid}-scene"{style_attr}>{body}</div>
  </div>{scene_script(sid)}
</template>
"""
        )
        hosts.append(
            f'      <div id="{sid}" data-composition-id="{sid}" data-composition-src="compositions/{sid}.html"'
            f' data-start="{t:.2f}" data-duration="{dur:.2f}" data-track-index="1" data-track-kind="graphics"'
            f' data-width="1920" data-height="1080"></div>'
        )
        wavs = sorted((src / "frames").glob(f"{sid}.*.wav"))
        if wavs:
            dst = out / "assets" / "voice" / f"{sid}.wav"
            shutil.copy(wavs[-1], dst)
            audios.append(
                f'      <audio id="vo-{sid}" class="clip" data-start="{t + LEAD:.2f}" data-duration="{wav_seconds(dst):.2f}"'
                f' data-track-index="2" data-volume="1" src="assets/voice/{sid}.wav"></audio>'
            )
        t += dur

    (out / "index.html").write_text(
        f"""<!doctype html>
<html lang="ja">
  <head>
    <meta charset="utf-8" />
    <title>{slug}</title>
    <script src="{GSAP}"></script>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{t:.2f}" data-width="1920" data-height="1080">
{chr(10).join(hosts)}
{chr(10).join(audios)}
    </div>
    <script>
      window.__timelines = window.__timelines || {{}};
      window.__timelines["main"] = gsap.timeline({{ paused: true }});
    </script>
  </body>
</html>
"""
    )
    print(f"done: {out}（{len(sections)} シーン、{t:.1f} 秒、ナレーション {len(audios)} 本）")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("使い方: hyperframes.py <作業フォルダ> [<作業フォルダ> ...]")
    for a in sys.argv[1:]:
        main(Path(a).resolve())

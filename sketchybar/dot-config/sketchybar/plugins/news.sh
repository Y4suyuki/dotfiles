#!/bin/sh

/usr/bin/python3 - <<'PY'
import json
import subprocess
import time
import unicodedata
import xml.etree.ElementTree as ET

CACHE_FILE = "/tmp/sketchybar_news_cache.json"
URL_FILE = "/tmp/sketchybar_news_url"
POLL_INTERVAL = 600
MAX_COLS = 36
PER_FEED = 6

EN_FEEDS = [
    "https://search.cnbc.com/rs/search/combinedcms/view.xml?partnerId=wrss01&id=10000664",
]
JP_FEEDS = [
    "https://www.nhk.or.jp/rss/news/cat5.xml",
    "https://news.yahoo.co.jp/rss/topics/business.xml",
]

def fetch_rss(urls, lang):
    for url in urls:
        try:
            raw = subprocess.check_output(
                ["/usr/bin/curl", "-fsSL", "-m", "5", "-A", "Mozilla/5.0", url],
                stderr=subprocess.DEVNULL,
            )
            root = ET.fromstring(raw)
            out = []
            for item in root.findall(".//item"):
                title = (item.findtext("title") or "").strip()
                link = (item.findtext("link") or "").strip()
                if title:
                    out.append({"lang": lang, "title": " ".join(title.split()), "link": link})
                if len(out) >= PER_FEED:
                    break
            if out:
                return out
        except Exception:
            continue
    return []

def truncate_cols(text, max_cols):
    cols = 0
    buf = []
    for ch in text:
        w = 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1
        if cols + w > max_cols - 1:
            return "".join(buf) + "…"
        buf.append(ch)
        cols += w
    return text

now = time.time()
state = {"last_poll": 0, "idx": 0, "items": []}
try:
    with open(CACHE_FILE, "r", encoding="utf-8") as f:
        loaded = json.load(f)
        if isinstance(loaded, dict):
            state.update(loaded)
except Exception:
    pass

if now - state.get("last_poll", 0) >= POLL_INTERVAL or not state.get("items"):
    en_items = fetch_rss(EN_FEEDS, "EN")
    jp_items = fetch_rss(JP_FEEDS, "JP")
    merged = []
    for i in range(max(len(en_items), len(jp_items))):
        if i < len(en_items):
            merged.append(en_items[i])
        if i < len(jp_items):
            merged.append(jp_items[i])
    if merged:
        state["items"] = merged
    state["last_poll"] = now

items = state.get("items") or []
if not items:
    subprocess.run(
        ["sketchybar", "--set", "news", "label=No news", "label.color=0xff6c7086"],
        check=False,
    )
    raise SystemExit(0)

idx = state.get("idx", 0) % len(items)
cur = items[idx]
state["idx"] = (idx + 1) % len(items)

try:
    with open(CACHE_FILE, "w", encoding="utf-8") as f:
        json.dump(state, f, ensure_ascii=False)
except Exception:
    pass

try:
    with open(URL_FILE, "w", encoding="utf-8") as f:
        f.write(cur.get("link") or "")
except Exception:
    pass

lang = cur.get("lang", "")
title = truncate_cols(cur.get("title", ""), MAX_COLS)
label = f"[{lang}] {title}" if lang else title
color = "0xffcdd6f4" if lang == "EN" else "0xfff5e0dc"

subprocess.run(
    ["sketchybar", "--set", "news", f"label={label}", f"label.color={color}"],
    check=False,
)
PY

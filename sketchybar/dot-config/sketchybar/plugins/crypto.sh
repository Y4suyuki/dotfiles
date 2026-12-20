#!/bin/sh

/usr/bin/python3 - <<'PY'
import json
import subprocess
import urllib.request

CACHE_FILE = "/tmp/sketchybar_crypto_cache.json"
COINS = [
    ("btc", "bitcoin", "BTC-USD"),
    ("eth", "ethereum", "ETH-USD"),
]

def fetch_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "sketchybar-crypto/1.0"})
    with urllib.request.urlopen(req, timeout=5) as resp:
        return json.loads(resp.read().decode("utf-8"))

results = {}
stale = False

# Primary: single CoinGecko call for both BTC and ETH
try:
    data = fetch_json(
        "https://api.coingecko.com/api/v3/simple/price"
        "?ids=bitcoin,ethereum&vs_currencies=usd&include_24hr_change=true"
    )
    for item, cg_id, _ in COINS:
        info = data.get(cg_id) or {}
        if "usd" in info:
            chg = info.get("usd_24h_change")
            results[item] = {
                "price": float(info["usd"]),
                "change": float(chg) if chg is not None else None,
            }
except Exception:
    pass

# Fallback: Coinbase spot price for any missing coin
for item, _, cb_pair in COINS:
    if item not in results:
        try:
            data = fetch_json(f"https://api.coinbase.com/v2/prices/{cb_pair}/spot")
            amt = (data.get("data") or {}).get("amount")
            if amt is not None:
                results[item] = {"price": float(amt), "change": None}
        except Exception:
            pass

if results:
    try:
        with open(CACHE_FILE, "w", encoding="utf-8") as f:
            json.dump(results, f)
    except Exception:
        pass
else:
    stale = True
    try:
        with open(CACHE_FILE, "r", encoding="utf-8") as f:
            results = json.load(f)
    except Exception:
        results = {}

cmd = ["sketchybar"]
for item, _, _ in COINS:
    info = results.get(item)
    if not info or info.get("price") is None:
        label = f"{item.upper()}: --"
        color = "0xff6c7086"
    else:
        price = info["price"]
        change = info.get("change")
        price_str = f"${price:,.0f}"
        if change is not None:
            sign = "+" if change >= 0 else ""
            label = f"{price_str} {sign}{change:.1f}%"
            color = "0xff6c7086" if stale else ("0xffa6e3a1" if change >= 0 else "0xfff38ba8")
        else:
            label = price_str
            color = "0xff6c7086" if stale else "0xfff9e2af"
    cmd.extend(["--set", item, f"label={label}", f"label.color={color}"])

subprocess.run(cmd, check=False)
PY

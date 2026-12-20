#!/bin/sh

/usr/bin/python3 - <<'PY'
import json
import subprocess
import urllib.parse

CACHE_FILE = "/tmp/sketchybar_crypto_cache.json"
COINS = [
    ("btc", "bitcoin", "BTC-USD"),
    ("eth", "ethereum", "ETH-USD"),
]
FUTURES = [
    ("sp500", "ES=F"),
    ("topix", "TPY=F"),
]

def fetch_json(url):
    raw = subprocess.check_output(
        ["/usr/bin/curl", "-fsS", "-m", "5", "-A", "Mozilla/5.0", url],
        stderr=subprocess.DEVNULL,
    )
    return json.loads(raw.decode("utf-8"))

cached = {}
try:
    with open(CACHE_FILE, "r", encoding="utf-8") as f:
        cached = json.load(f)
except Exception:
    pass

results = {}
crypto_stale = False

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

if not any(item in results for item, _, _ in COINS):
    crypto_stale = True
    for item, _, _ in COINS:
        if item in cached:
            results[item] = cached[item]

# USD/JPY: Coinbase exchange rates with open.er-api.com fallback
usdjpy = None
fx_stale = False
try:
    data = fetch_json("https://api.coinbase.com/v2/exchange-rates?currency=USD")
    jpy = ((data.get("data") or {}).get("rates") or {}).get("JPY")
    if jpy is not None:
        usdjpy = float(jpy)
except Exception:
    pass

if usdjpy is None:
    try:
        data = fetch_json("https://open.er-api.com/v6/latest/USD")
        jpy = (data.get("rates") or {}).get("JPY")
        if jpy is not None:
            usdjpy = float(jpy)
    except Exception:
        pass

if usdjpy is not None:
    results["usdjpy"] = usdjpy
elif "usdjpy" in cached:
    usdjpy = cached["usdjpy"]
    fx_stale = True

# Futures (S&P 500 ES=F, TOPIX TPY=F): Yahoo Finance chart API
futures_stale = {}
for item, sym in FUTURES:
    try:
        q = urllib.parse.quote(sym, safe="")
        data = fetch_json(
            f"https://query1.finance.yahoo.com/v8/finance/chart/{q}?range=1d&interval=5m"
        )
        meta = data["chart"]["result"][0]["meta"]
        price = meta.get("regularMarketPrice")
        prev = meta.get("chartPreviousClose") or meta.get("previousClose")
        if price is not None:
            price = float(price)
            change = ((price - float(prev)) / float(prev) * 100.0) if prev else None
            results[item] = {"price": price, "change": change}
            futures_stale[item] = False
            continue
    except Exception:
        pass
    if item in cached:
        results[item] = cached[item]
        futures_stale[item] = True

if results:
    merged = dict(cached)
    merged.update(results)
    try:
        with open(CACHE_FILE, "w", encoding="utf-8") as f:
            json.dump(merged, f)
    except Exception:
        pass

cmd = ["sketchybar"]

for item, _, _ in COINS:
    info = results.get(item)
    if not info or info.get("price") is None:
        label, color = f"{item.upper()}: --", "0xff6c7086"
    else:
        price = info["price"]
        change = info.get("change")
        price_str = f"${price:,.0f}"
        if change is not None:
            sign = "+" if change >= 0 else ""
            label = f"{price_str} {sign}{change:.1f}%"
            color = "0xff6c7086" if crypto_stale else ("0xffa6e3a1" if change >= 0 else "0xfff38ba8")
        else:
            label = price_str
            color = "0xff6c7086" if crypto_stale else "0xfff9e2af"
    cmd.extend(["--set", item, f"label={label}", f"label.color={color}"])

if usdjpy is None:
    fx_label, fx_color = "¥--", "0xff6c7086"
else:
    fx_label = f"¥{usdjpy:.1f}"
    fx_color = "0xff6c7086" if fx_stale else "0xffcdd6f4"
cmd.extend(["--set", "usdjpy", f"label={fx_label}", f"label.color={fx_color}"])

for item, _ in FUTURES:
    info = results.get(item)
    if not info or info.get("price") is None:
        label, color = "--", "0xff6c7086"
    else:
        price = info["price"]
        change = info.get("change")
        price_str = f"{price:,.1f}"
        if change is not None:
            sign = "+" if change >= 0 else ""
            label = f"{price_str} {sign}{change:.1f}%"
            color = "0xff6c7086" if futures_stale.get(item) else ("0xffa6e3a1" if change >= 0 else "0xfff38ba8")
        else:
            label = price_str
            color = "0xff6c7086" if futures_stale.get(item) else "0xffcdd6f4"
    cmd.extend(["--set", item, f"label={label}", f"label.color={color}"])

subprocess.run(cmd, check=False)
PY

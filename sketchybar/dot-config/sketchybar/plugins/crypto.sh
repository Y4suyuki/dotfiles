#!/bin/sh

/usr/bin/python3 - <<'PY'
import json
import subprocess
import time
import urllib.parse

CACHE_FILE = "/tmp/sketchybar_crypto_cache.json"
POLL_INTERVAL = 300

COINS = [
    ("btc", "bitcoin", "BTC-USD"),
    ("eth", "ethereum", "ETH-USD"),
]
FUTURES = [
    ("sp500", "ES=F"),
    ("topix", "TPY=F"),
]
ROTATION = [
    ("btc", "󰠓", "0xfff9e2af", "crypto"),
    ("eth", "󰡪", "0xffb4befe", "crypto"),
    ("sp500", "ES", "0xff89b4fa", "future"),
    ("topix", "TPX", "0xfff38ba8", "future"),
]

def fetch_json(url):
    raw = subprocess.check_output(
        ["/usr/bin/curl", "-fsS", "-m", "5", "-A", "Mozilla/5.0", url],
        stderr=subprocess.DEVNULL,
    )
    return json.loads(raw.decode("utf-8"))

now = time.time()
state = {"last_poll": 0, "idx": 0, "data": {}, "stale": {}}
try:
    with open(CACHE_FILE, "r", encoding="utf-8") as f:
        loaded = json.load(f)
        if isinstance(loaded, dict) and "data" in loaded:
            state.update(loaded)
except Exception:
    pass

data_map = state.get("data") or {}
stale_map = state.get("stale") or {}

if now - state.get("last_poll", 0) >= POLL_INTERVAL:
    # Primary: single CoinGecko call for both BTC and ETH
    fetched_coins = {}
    try:
        res = fetch_json(
            "https://api.coingecko.com/api/v3/simple/price"
            "?ids=bitcoin,ethereum&vs_currencies=usd&include_24hr_change=true"
        )
        for item, cg_id, _ in COINS:
            info = res.get(cg_id) or {}
            if "usd" in info:
                chg = info.get("usd_24h_change")
                fetched_coins[item] = {
                    "price": float(info["usd"]),
                    "change": float(chg) if chg is not None else None,
                }
    except Exception:
        pass

    # Fallback: Coinbase spot price for any missing coin
    for item, _, cb_pair in COINS:
        if item not in fetched_coins:
            try:
                res = fetch_json(f"https://api.coinbase.com/v2/prices/{cb_pair}/spot")
                amt = (res.get("data") or {}).get("amount")
                if amt is not None:
                    fetched_coins[item] = {"price": float(amt), "change": None}
            except Exception:
                pass

    for item, _, _ in COINS:
        if item in fetched_coins:
            data_map[item] = fetched_coins[item]
            stale_map[item] = False
        else:
            stale_map[item] = True

    # USD/JPY: Coinbase exchange rates with open.er-api.com fallback
    usdjpy = None
    try:
        res = fetch_json("https://api.coinbase.com/v2/exchange-rates?currency=USD")
        jpy = ((res.get("data") or {}).get("rates") or {}).get("JPY")
        if jpy is not None:
            usdjpy = float(jpy)
    except Exception:
        pass
    if usdjpy is None:
        try:
            res = fetch_json("https://open.er-api.com/v6/latest/USD")
            jpy = (res.get("rates") or {}).get("JPY")
            if jpy is not None:
                usdjpy = float(jpy)
        except Exception:
            pass
    if usdjpy is not None:
        data_map["usdjpy"] = usdjpy
        stale_map["usdjpy"] = False
    else:
        stale_map["usdjpy"] = True

    # Futures (S&P 500 ES=F, TOPIX TPY=F): Yahoo Finance chart API
    for item, sym in FUTURES:
        ok = False
        try:
            q = urllib.parse.quote(sym, safe="")
            res = fetch_json(
                f"https://query1.finance.yahoo.com/v8/finance/chart/{q}?range=1d&interval=5m"
            )
            meta = res["chart"]["result"][0]["meta"]
            price = meta.get("regularMarketPrice")
            prev = meta.get("chartPreviousClose") or meta.get("previousClose")
            if price is not None:
                price = float(price)
                change = ((price - float(prev)) / float(prev) * 100.0) if prev else None
                data_map[item] = {"price": price, "change": change}
                stale_map[item] = False
                ok = True
        except Exception:
            pass
        if not ok:
            stale_map[item] = True

    state["last_poll"] = now

idx = state.get("idx", 0) % len(ROTATION)
key, icon, icon_color, kind = ROTATION[idx]
state["idx"] = (idx + 1) % len(ROTATION)
state["data"] = data_map
state["stale"] = stale_map

try:
    with open(CACHE_FILE, "w", encoding="utf-8") as f:
        json.dump(state, f)
except Exception:
    pass

info = data_map.get(key)
is_stale = stale_map.get(key, False)
if not info or info.get("price") is None:
    m_label, m_color = "--", "0xff6c7086"
else:
    price = info["price"]
    change = info.get("change")
    price_str = f"${price:,.0f}" if kind == "crypto" else f"{price:,.1f}"
    if change is not None:
        sign = "+" if change >= 0 else ""
        m_label = f"{price_str} {sign}{change:.1f}%"
        m_color = "0xff6c7086" if is_stale else ("0xffa6e3a1" if change >= 0 else "0xfff38ba8")
    else:
        m_label = price_str
        m_color = "0xff6c7086" if is_stale else "0xffcdd6f4"

usdjpy = data_map.get("usdjpy")
if usdjpy is None:
    fx_label, fx_color = "¥--", "0xff6c7086"
else:
    fx_label = f"¥{usdjpy:.1f}"
    fx_color = "0xff6c7086" if stale_map.get("usdjpy", False) else "0xffcdd6f4"

subprocess.run(
    [
        "sketchybar",
        "--set", "market",
        f"icon={icon}",
        f"icon.color={icon_color}",
        f"label={m_label}",
        f"label.color={m_color}",
        "--set", "usdjpy",
        f"label={fx_label}",
        f"label.color={fx_color}",
    ],
    check=False,
)
PY

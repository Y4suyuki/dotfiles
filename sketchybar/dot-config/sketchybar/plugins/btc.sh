#!/bin/sh

OUT=$(/usr/bin/python3 - <<'PY'
import json
import urllib.request

CACHE_FILE = "/tmp/sketchybar_btc_cache.json"

def fetch_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "sketchybar-btc/1.0"})
    with urllib.request.urlopen(req, timeout=5) as resp:
        return json.loads(resp.read().decode("utf-8"))

price = None
change = None
stale = False

# Primary: CoinGecko (includes 24h change)
try:
    data = fetch_json(
        "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd&include_24hr_change=true"
    )
    btc = data.get("bitcoin") or {}
    if "usd" in btc:
        price = float(btc["usd"])
        if btc.get("usd_24h_change") is not None:
            change = float(btc["usd_24h_change"])
except Exception:
    pass

# Fallback: Coinbase spot price
if price is None:
    try:
        data = fetch_json("https://api.coinbase.com/v2/prices/BTC-USD/spot")
        amt = (data.get("data") or {}).get("amount")
        if amt is not None:
            price = float(amt)
    except Exception:
        pass

if price is not None:
    try:
        with open(CACHE_FILE, "w", encoding="utf-8") as f:
            json.dump({"price": price, "change": change}, f)
    except Exception:
        pass
else:
    stale = True
    try:
        with open(CACHE_FILE, "r", encoding="utf-8") as f:
            cached = json.load(f)
            price = cached.get("price")
            change = cached.get("change")
    except Exception:
        pass

if price is None:
    print("0xff6c7086\tBTC: --")
    raise SystemExit(0)

price_str = f"${price:,.0f}"
if change is not None:
    sign = "+" if change >= 0 else ""
    label = f"{price_str} {sign}{change:.1f}%"
    color = "0xff6c7086" if stale else ("0xffa6e3a1" if change >= 0 else "0xfff38ba8")
else:
    label = price_str
    color = "0xff6c7086" if stale else "0xfff9e2af"

print(f"{color}\t{label}")
PY
)

COLOR=$(printf '%s' "$OUT" | cut -f1)
LABEL=$(printf '%s' "$OUT" | cut -f2-)

sketchybar --set "$NAME" label="$LABEL" label.color="$COLOR"

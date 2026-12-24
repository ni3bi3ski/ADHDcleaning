#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])
RANGES = [(0x1F000,0x1FAFF),(0x2600,0x27BF),(0x2B00,0x2BFF)]

def is_emoji(ch):
    o = ord(ch)
    if ch in "\ufe0f\u200d\u20e3": return False
    return any(a <= o <= b for a,b in RANGES)

hits = 0
for p in sorted(app.glob("*.swift")):
    if p.name == "PixelGlyphIcons.swift":
        continue
    for i, line in enumerate(p.read_text().splitlines(), 1):
        found = [c for c in line if is_emoji(c)]
        if found:
            hits += 1
            print(f"{p.name}:{i}: {''.join(found)}")

print(f"\nRazem linii z emoji: {hits}")
PY

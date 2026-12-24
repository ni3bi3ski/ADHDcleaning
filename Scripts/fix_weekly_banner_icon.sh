#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "WeeklyResetBannerView.swift"
s = p.read_text()

old = 'Text("\U0001f504")\n                .font(.title2)'
new = 'PixelGlyphIconView(emoji: "sparkle", size: 26)'

if old in s:
    s = s.replace(old, new)
    p.write_text(s)
    print("OK: WeeklyResetBannerView.swift")
else:
    print("UWAGA: brak emoji resetu")
PY

echo "Zbuduj (Cmd + B) i sprawdz baner nowego tygodnia."

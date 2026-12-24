#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
FILE="aplikacjadonauki/aplikacjadonauki/ContentView.swift"

python3 - "$FILE" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

pairs = [
    ('Text("\u26a1 \(n)")',
     'HStack(spacing: 2) {\n                Image(systemName: "bolt.fill")\n                    .font(.caption2)\n                Text("\(n)")\n            }'),
    ('"Uwaga, HP na wykończeniu! Zrób coś małego \U0001F48A"',
     '"Uwaga, HP na wykończeniu! Zrób coś małego"'),
    ('"Wszystko zrobione. Jesteś legendą! \U0001F3C6"',
     '"Wszystko zrobione. Jesteś legendą!"'),
    ('"Hej! Koło nagród czeka na Ciebie \U0001F3A1"',
     '"Hej! Koło nagród czeka na Ciebie"'),
    ('"Seria \(vm.streak)! Nie psuj jej \U0001F525"',
     '"Seria \(vm.streak)! Nie psuj jej"'),
    ('"Jedno małe zadanie. Dasz radę! \U0001F4AA"',
     '"Jedno małe zadanie. Dasz radę!"'),
    ('Text("\U0001F381").font(.title2)',
     'PixelGlyphIconView(emoji: "\U0001F381", size: 24)'),
    ('"\u2694\ufe0f Boss tygodnia pokonany"',
     '"Boss tygodnia pokonany"'),
    ('"\u2694\ufe0f \(BossCatalog.name(boss.kind)) \u00b7 \(pct)% HP"',
     '"\(BossCatalog.name(boss.kind)) \u00b7 \(pct)% HP"'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new, 1)
        print(f"OK: {old[:50]}")
    else:
        print(f"UWAGA: brak {old[:50]}")

p.write_text(s)
print("Zapisano ContentView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz pasek boostow, nagrody i teksty maskotki."

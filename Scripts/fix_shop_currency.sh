#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "ShopView.swift"
s = p.read_text()

pairs = [
    ('Text("\U0001fa99").font(.system(size: 22))',
     'PixelGlyphIconView(emoji: "coin", size: 24)'),
    ('Button("Kup za \\(item.cost) \U0001fa99")',
     'Button("Kup za \\(item.cost)")'),
    ('Text("brakuje \\(goal.cost - vm.gold) \U0001fa99")',
     'HStack(spacing: 4) { Text("brakuje \\(goal.cost - vm.gold)"); PixelGlyphIconView(emoji: "coin", size: 12) }'),
    ('Text("\U0001fa99 \\(item.cost)")',
     'HStack(spacing: 4) { PixelGlyphIconView(emoji: "coin", size: 14); Text("\\(item.cost)") }'),
    ('Stepper("Koszt: \\(cost) \U0001fa99"',
     'Stepper("Koszt: \\(cost)"'),
    ('"Sklep \U0001f6cd\ufe0f"', '"Sklep"'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:40]}")

p.write_text(s)
print("OK: ShopView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz Sklep."

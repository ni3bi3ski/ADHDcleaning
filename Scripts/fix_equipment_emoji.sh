#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
FILE="aplikacjadonauki/aplikacjadonauki/Equipment.swift"

python3 - "$FILE" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

pairs = [
    ('"\U0001F392 Znalezisko: \(item.icon) \(item.name) (\(item.rarity.title))"',
     '"Znalezisko: \(item.icon) \(item.name) (\(item.rarity.title))"'),
    ('Text("\U0001F392").font(.largeTitle)',
     'Image(systemName: "bag").font(.largeTitle)'),
    ('Label("Ulepsz za \(cost) \U0001FA99", systemImage: "arrow.up.circle")',
     'Label("Ulepsz za \(cost) złota", systemImage: "arrow.up.circle")'),
    ('Label("Sprzedaj za \(item.rarity.sellValue) \U0001FA99", systemImage: "banknote")',
     'Label("Sprzedaj za \(item.rarity.sellValue) złota", systemImage: "banknote")'),
    ('"\u267B\ufe0f Złomowano \(r.count) duplikatów: +\(r.gold) \U0001FA99"',
     '"Złomowano \(r.count) duplikatów: +\(r.gold) złota"'),
    ('Label("Złomuj duplikaty (\(scrap.count)) \u00b7 +\(scrap.gold) \U0001FA99", systemImage: "arrow.3.trianglepath")',
     'Label("Złomuj duplikaty (\(scrap.count)) \u00b7 +\(scrap.gold) złota", systemImage: "arrow.3.trianglepath")'),
]

for old, new in pairs:
    if old in s and new not in s:
        s = s.replace(old, new, 1)
        print(f"OK: {old[:55]}")
    elif new in s:
        print(f"JUZ: {old[:55]}")
    else:
        print(f"UWAGA: brak {old[:55]}")

p.write_text(s)
print("Zapisano Equipment.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz Ekwipunek."

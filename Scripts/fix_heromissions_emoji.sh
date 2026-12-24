#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
FILE="aplikacjadonauki/aplikacjadonauki/HeroMissions.swift"

python3 - "$FILE" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

pairs = [
    ('"\U0001F6E1\ufe0f Misja bohatera: \(s.missions[i].title)"',
     '"Misja bohatera: \(s.missions[i].title)"'),
    ('"\U0001F6E1\ufe0f Misja ukończona! Znalezisko: \(item.icon) \(item.name)"',
     '"Misja ukończona! Znalezisko: \(item.icon) \(item.name)"'),
    ('"\U0001F381 Misje bohatera ukończone! Drewniana skrzynia"',
     '"Misje bohatera ukończone! Drewniana skrzynia"'),
    ('"Nagroda: \(m.rewardGold) \U0001FA99 \u00b7 \(m.rewardXP) XP"',
     '"Nagroda: \(m.rewardGold) złota \u00b7 \(m.rewardXP) XP"'),
]

for old, new in pairs:
    if old in s and new not in s:
        s = s.replace(old, new, 1)
        print(f"OK: {old[:50]}")
    elif new in s:
        print(f"JUZ: {old[:50]}")
    else:
        print(f"UWAGA: brak {old[:50]}")

p.write_text(s)
print("Zapisano HeroMissions.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz misje bohatera."

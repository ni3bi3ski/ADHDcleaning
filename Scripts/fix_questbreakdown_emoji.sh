#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
FILE="aplikacjadonauki/aplikacjadonauki/QuestBreakdown.swift"

python3 - "$FILE" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

pairs = [
    ('"\U0001F374 Kuchnia"', '"Kuchnia"'),
    ('"\U0001F6BF Łazienka"', '"Łazienka"'),
    ('"\U0001F6CB Salon"', '"Salon"'),
    ('"\U0001F6CF Sypialnia"', '"Sypialnia"'),
    ('"\U0001F3E0 Ogólne"', '"Ogólne"'),
    ('"\u2764\ufe0f Zdrowie"', '"Zdrowie"'),
    ('"\U0001F3C3 Fitness"', '"Fitness"'),
    ('"\U0001F9E0 Fokus"', '"Fokus"'),
    ('"\U0001F4B0 Finanse"', '"Finanse"'),
    ('"\U0001F4AC Społeczne"', '"Społeczne"'),
    ('"\U0001F9D6 Dbanie o siebie"', '"Dbanie o siebie"'),
    ('"\U0001F4DA Praca/Nauka"', '"Praca/Nauka"'),
    ('"\u2795 Własne"', '"Własne"'),
    ('Text("\U0001F60A Łatwe").tag(TaskDifficulty.easy)',
     'Label("Łatwe", systemImage: "face.smiling").tag(TaskDifficulty.easy)'),
    ('Text("\U0001F624 Średnie").tag(TaskDifficulty.medium)',
     'Label("Średnie", systemImage: "flame.fill").tag(TaskDifficulty.medium)'),
    ('Text("\U0001F480 Trudne").tag(TaskDifficulty.hard)',
     'Label("Trudne", systemImage: "skull.fill").tag(TaskDifficulty.hard)'),
    ('"\U0001FA84 Dodano \(created.count) małych questów"',
     '"Dodano \(created.count) małych questów"'),
]

for old, new in pairs:
    if old in s and new not in s:
        s = s.replace(old, new, 1)
        print(f"OK: {old[:45]}")
    elif new in s:
        print(f"JUZ: {old[:45]}")
    else:
        print(f"UWAGA: brak {old[:45]}")

p.write_text(s)
print("Zapisano QuestBreakdown.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz formularz questa."

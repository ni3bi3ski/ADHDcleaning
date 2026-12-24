#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
FILE="aplikacjadonauki/aplikacjadonauki/TasksTabView.swift"

python3 - "$FILE" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

pairs = [
    ('+25 \U0001FA99, +25 XP i szansa na przedmiot',
     '+25 złota, +25 XP i szansa na przedmiot'),
    ('"Ponad połowa, jedziesz! \U0001F525"',
     '"Ponad połowa, jedziesz!"'),
    ('Text("\u2764\ufe0f Zdrowie").tag(TaskCategory.health)',
     'Label("Zdrowie", systemImage: "heart.fill").tag(TaskCategory.health)'),
    ('"+\(task.exp) XP \u00b7 +\(task.gold) \U0001FA99"',
     '"+\(task.exp) XP \u00b7 +\(task.gold) złota"'),
    ('"\(event.emoji) \(event.name): +25 \U0001FA99 +25 XP"',
     '"\(event.emoji) \(event.name): +25 złota +25 XP"'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new, 1)
        print(f"OK: {old[:50]}")
    else:
        print(f"UWAGA: brak {old[:50]}")

p.write_text(s)
print("Zapisano TasksTabView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz liste zadan oraz podsumowanie tygodnia."

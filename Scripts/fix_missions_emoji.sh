#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
FILE="aplikacjadonauki/aplikacjadonauki/MissionsAndBoss.swift"

python3 - "$FILE" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

pairs = [
    ('"\U0001F3AF Tryb skupienia: każde 5 minut rani bossa!"',
     '"Tryb skupienia: każde 5 minut rani bossa!"'),
    ('"\U0001F3AF Misje dnia czekają. Jeden mały quest na rozgrzewkę!"',
     '"Misje dnia czekają. Jeden mały quest na rozgrzewkę!"'),
    ('"\u2694\ufe0f \(BossCatalog.name(boss.kind)) czeka!',
     '"\(BossCatalog.name(boss.kind)) czeka!'),
    ('title: "\U0001F381 Nagroda dnia"',
     'title: "Nagroda dnia"'),
    ('title: "\U0001F525 Seria \(streak) tyg."',
     'title: "Seria \(streak) tyg."'),
    ('"\U0001F381 Misje dnia ukończone! Srebrna skrzynia"',
     '"Misje dnia ukończone! Srebrna skrzynia"'),
    ('"\U0001F3C6 \(name) pokonany! Złota skrzynia i 100 \U0001FA99"',
     '"\(name) pokonany! Złota skrzynia i 100 złota"'),
    ('"\u2694\ufe0f \(name): -\(total)',
     '"\(name): -\(total)'),
    ('"Nagroda odebrana: złota skrzynia \U0001F381"',
     '"Nagroda odebrana: złota skrzynia"'),
    ('"Każdy ukończony quest zadaje obrażenia \u2694\ufe0f"',
     '"Każdy ukończony quest zadaje obrażenia"'),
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
print("Zapisano MissionsAndBoss.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz misje oraz walke z bossem."

#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "TasksTabView.swift"
s = p.read_text()

pairs = [
    ('Text(event.emoji).font(.title2)', 'PixelGlyphIconView(emoji: event.emoji, size: 24)'),
    ('Text("\U0001f6cc").font(.title2)', 'PixelGlyphIconView(emoji: "heart", size: 24)'),
    ('Wszystko zrobione! \U0001f389', 'Wszystko zrobione!'),
    ('Ponad po\u0142owa, jedziesz! \U0001f525', 'Ponad po\u0142owa, jedziesz!'),
    ('+25 \U0001fa99, +25 XP', '+25 Gold, +25 XP'),
    ('Nagroda z ko\u0142a! \U0001f389', 'Nagroda z ko\u0142a!'),
    ('\U0001f3b2 Losuj quest', 'Losuj quest'),
    ('+\\(task.gold) \U0001fa99', '+\\(task.gold) Gold'),
    ('Zrobione \u2705', 'Zrobione'),
    ('\U0001f374 Kuchnia', 'Kuchnia'),
    ('\U0001f6bf \u0141azienka', '\u0141azienka'),
    ('\U0001f6cb Salon', 'Salon'),
    ('\U0001f6cf Sypialnia', 'Sypialnia'),
    ('\U0001f3e0 Og\u00f3lne', 'Og\u00f3lne'),
    ('\u2764\ufe0f Zdrowie', 'Zdrowie'),
    ('\U0001f3c3 Fitness', 'Fitness'),
    ('\U0001f9e0 Fokus', 'Fokus'),
    ('\U0001f4b0 Finanse', 'Finanse'),
    ('\U0001f4ac Spo\u0142eczne', 'Spo\u0142eczne'),
    ('\U0001f9d6 Dbanie o siebie', 'Dbanie o siebie'),
    ('\U0001f4da Praca/Nauka', 'Praca/Nauka'),
    ('\u2795 W\u0142asne', 'W\u0142asne'),
    ('\U0001f60a \u0141atwe', '\u0141atwe'),
    ('\U0001f624 \u015arednie', '\u015arednie'),
    ('\U0001f480 Trudne', 'Trudne'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:32]}")

p.write_text(s)
print("OK: TasksTabView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz Liste zadan."

#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])
files = {
    "GameLayer.swift": [
        ('"\U0001F381 Z\u0142ota skrzynia za awans!"', '"Z\u0142ota skrzynia za awans!"'),
        ('"\U0001F381 Drewniana skrzynia za awans!"', '"Drewniana skrzynia za awans!"'),
        ('"\U0001F381 Znalaz\u0142e\u015b drewnian\u0105 skrzyni\u0119!"', '"Znalaz\u0142e\u015b drewnian\u0105 skrzyni\u0119!"'),
        ('"\U0001F3C6 Z\u0142ota skrzynia za wielkie osi\u0105gni\u0119cie!"', '"Z\u0142ota skrzynia za wielkie osi\u0105gni\u0119cie!"'),
        ('"\U0001F3C6 Srebrna skrzynia za osi\u0105gni\u0119cie!"', '"Srebrna skrzynia za osi\u0105gni\u0119cie!"'),
        ('"\U0001F381 Prezent powitalny: drewniana skrzynia!"', '"Prezent powitalny: drewniana skrzynia!"'),
    ],
    "Rewards.swift": [
        ('"\U0001F381 Odebrano: \\(reward.label)"', '"Odebrano: \\(reward.label)"'),
        ('Text("\U0001FA99").font(.title2)', 'Image(systemName: "dollarsign.circle.fill").font(.title2).foregroundStyle(.yellow)'),
        ('Text("\U0001F4B0").font(.title2)', 'Image(systemName: "banknote.fill").font(.title2).foregroundStyle(.green)'),
        ('"Obr\u00f3\u0107 ko\u0142o \U0001F3A1"', '"Obr\u00f3\u0107 ko\u0142o"'),
    ],
}

for name, pairs in files.items():
    p = app / name
    s = p.read_text()
    for old, new in pairs:
        if old in s:
            s = s.replace(old, new)
        else:
            print(f"UWAGA {name}: brak {old[:45]}")
    p.write_text(s)
    print(f"OK: {name}")
PY

echo "Zbuduj (Cmd + B) i sprawdz skrzynie oraz nagrody."

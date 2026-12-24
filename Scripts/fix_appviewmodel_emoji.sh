#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "AppViewModel.swift"
s = p.read_text()

pairs = [
    ('"+\\(goldReward) \U0001FA99 z\u0142ota"', '"+\\(goldReward) z\u0142ota"'),
    ('"+\\(expReward) \u26A1 XP"', '"+\\(expReward) XP"'),
    ('"2h 2x XP boost! \u26A1"', '"2h 2x XP boost!"'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:40]}")

p.write_text(s)
print("OK: AppViewModel.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz nagrody."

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
    ('Text("\U0001f389 Nagroda z ko\u0142a!")', 'Text("Nagroda z ko\u0142a!")'),
    ('var text = "\\(event.emoji) \\(event.name): +25 \U0001fa99 +25 XP"',
     'var text = "\\(event.name): +25 Gold +25 XP"'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:40]}")

p.write_text(s)
print("OK: dwie linie bez emoji")
PY

echo "Zbuduj (Cmd + B)."

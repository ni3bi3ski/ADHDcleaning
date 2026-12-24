#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "AppViewModel.swift"
lines = p.read_text().splitlines(keepends=True)

for idx in (992, 1018):
    if idx < len(lines):
        lines[idx] = lines[idx].replace(' ="', ' = "')

p.write_text("".join(lines))
print("OK: przywrocono spacje przy = w liniach 993 i 1019")
PY

echo "Zbuduj (Cmd + B) ponownie."

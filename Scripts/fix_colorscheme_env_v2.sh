#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])
broken = "    (.colorScheme) private var colorScheme"
fixed = "    @Environment(\\.colorScheme) private var colorScheme"

for name in ["KenneyTheme.swift", "ProfileTabView.swift", "AchievementsView.swift"]:
    path = app / name
    text = path.read_text()
    if broken in text:
        path.write_text(text.replace(broken, fixed))
        print(f"Naprawiono: {name}")
    else:
        print(f"Bez zmian: {name}")
PY

echo
echo "Kontrola:"
grep -RIn 'colorScheme private var colorScheme' "$APP" --include='*.swift' || true

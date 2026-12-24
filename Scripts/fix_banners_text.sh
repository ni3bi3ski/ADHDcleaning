#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import re
import sys
from pathlib import Path

app = Path(sys.argv[1])

p = app / "AppViewModel.swift"
lines = p.read_text().splitlines(keepends=True)

for i, line in enumerate(lines):
    line = line.replace("z wyprawy \U0001F5FA\uFE0F", "z wyprawy")
    line = line.replace("\\(item.name)! \U0001F381", "\\(item.name)!")
    lines[i] = line

emoji = re.compile("[\U0001F300-\U0001FAFF\u2600-\u27BF\uFE0F]")
for idx in (992, 1018):
    if idx < len(lines):
        cleaned = emoji.sub("", lines[idx])
        cleaned = re.sub(r"  +", " ", cleaned).replace(' "', '"')
        lines[idx] = cleaned

p.write_text("".join(lines))
print("OK: AppViewModel.swift")

p = app / "AchievementBannerView.swift"
s = p.read_text()
old = 'Text("\u26A1")\n                .font(.title2)'
new = 'Image(systemName: "bolt.fill")\n                .font(.title2)\n                .foregroundStyle(.yellow)'
if old in s:
    s = s.replace(old, new)
else:
    print("UWAGA AchievementBannerView: brak Text(\u26A1)")
p.write_text(s)
print("OK: AchievementBannerView.swift")

p = app / "AchievementsView.swift"
s = p.read_text()
for old, new in [("pocz\u0105tek! \U0001F4AA", "pocz\u0105tek!"), ("legend\u0105! \U0001F3C6", "legend\u0105!")]:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA AchievementsView: brak {old[:35]}")
p.write_text(s)
print("OK: AchievementsView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz banery oraz osiagniecia."

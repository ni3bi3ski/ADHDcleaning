#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])
files = {
    "BannerViews.swift": [
        ('Text("LEVEL UP! \U0001F389")', 'Text("LEVEL UP!")'),
    ],
    "AchievementBannerView.swift": [
        ('Text("Nowe osi\u0105gni\u0119cie! \U0001F389")', 'Text("Nowe osi\u0105gni\u0119cie!")'),
        ('Text("\u26A1").font(.title2)', 'Image(systemName: "bolt.fill").font(.title2).foregroundStyle(.yellow)'),
    ],
    "LevelUpView.swift": [
        ('Text(isMaster ? "\U0001F3C6 Odbieram tytu\u0142!" : "Super!")',
         'Text(isMaster ? "Odbieram tytu\u0142!" : "Super!")'),
        ('Text("\U0001F3C6").font(.system(size: 76))',
         'Image(systemName: "trophy.fill").font(.system(size: 64)).foregroundStyle(.yellow)'),
    ],
    "PenaltyBannerView.swift": [
        ('Text("Nowy dzie\u0144, nowy start \U0001F331")', 'Text("Nowy dzie\u0144, nowy start")'),
    ],
    "WeeklyChallengeCardView.swift": [
        ('Text("\U0001F389 Cel osi\u0105gni\u0119ty!")', 'Text("Cel osi\u0105gni\u0119ty!")'),
    ],
}

for name, pairs in files.items():
    p = app / name
    s = p.read_text()
    for old, new in pairs:
        if old in s:
            s = s.replace(old, new)
        else:
            print(f"UWAGA {name}: brak {old[:40]}")
    p.write_text(s)
    print(f"OK: {name}")
PY

echo "Zbuduj (Cmd + B) i sprawdz bannery."

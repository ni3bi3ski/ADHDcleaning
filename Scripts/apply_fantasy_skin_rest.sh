#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])

def patch(name, pairs):
    p = app / name
    text = p.read_text()
    for old, new in pairs:
        if old not in text:
            print(f"UWAGA {name}: nie znaleziono fragmentu")
            continue
        text = text.replace(old, new)
    p.write_text(text)
    print(f"OK: {name}")

patch("AchievementsView.swift", [
    ('Image("kenneyPanel")\n                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)\n                .opacity(isUnlocked ? 0.14 : 0.07)',
     'Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(isUnlocked ? 0.55 : 0.30)'),
    ('.strokeBorder(achievement.isUnlocked ? tint.opacity(0.35) : Color.gray.opacity(0.12), lineWidth: 1)',
     '.strokeBorder(achievement.isUnlocked ? tint.opacity(0.35) : KenneyTheme.gold.opacity(0.22), lineWidth: 1)'),
])

patch("ProfileTabView.swift", [
    ('Image("kenneyPanel")\n                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)\n                .opacity(0.12)',
     'Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(0.45)'),
    ('.strokeBorder(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04), lineWidth: 1)',
     '.strokeBorder(KenneyTheme.gold.opacity(0.24), lineWidth: 1)'),
])

patch("ContentView.swift", [
    ('.overlay(shape.strokeBorder(accentColor.opacity(0.3), lineWidth: 1))',
     '.overlay(shape.strokeBorder(KenneyTheme.gold.opacity(0.28), lineWidth: 1))\n        .overlay {\n            Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(0.40)\n                .clipShape(shape)\n                .allowsHitTesting(false)\n        }'),
])
PY

echo
echo "Sprawdz diff:"
echo "  git status --short"

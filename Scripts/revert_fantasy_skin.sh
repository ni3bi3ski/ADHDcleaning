#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

git checkout 94a921b -- "$APP/KenneyTheme.swift"
echo "OK: KenneyTheme.swift (wersja sprzed ramek)"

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
    ('Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(isUnlocked ? 0.55 : 0.30)',
     'Image("kenneyPanel")\n                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)\n                .opacity(isUnlocked ? 0.14 : 0.07)'),
    ('.strokeBorder(achievement.isUnlocked ? tint.opacity(0.35) : KenneyTheme.gold.opacity(0.22), lineWidth: 1)',
     '.strokeBorder(achievement.isUnlocked ? tint.opacity(0.35) : Color.gray.opacity(0.12), lineWidth: 1)'),
])

patch("ProfileTabView.swift", [
    ('Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(0.45)',
     'Image("kenneyPanel")\n                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)\n                .opacity(0.12)'),
    ('.strokeBorder(KenneyTheme.gold.opacity(0.24), lineWidth: 1)',
     '.strokeBorder(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04), lineWidth: 1)'),
])

patch("ShopView.swift", [
    ('Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(0.45)',
     'Image("kenneyPanel")\n                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)\n                .opacity(0.12)'),
])

patch("HeaderCardView.swift", [
    ('        .clipShape(RoundedRectangle(cornerRadius: 22))\n        .overlay {\n            Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(0.35)\n                .clipShape(RoundedRectangle(cornerRadius: 22))\n                .allowsHitTesting(false)\n        }\n        .shadow(color: cardColors[0].opacity(0.45), radius: 20, x: 0, y: 8)',
     '        .clipShape(RoundedRectangle(cornerRadius: 22))\n        .shadow(color: cardColors[0].opacity(0.45), radius: 20, x: 0, y: 8)'),
])

patch("Tutorial.swift", [
    ('                .background(\n                    ZStack {\n                        RoundedRectangle(cornerRadius: 24, style: .continuous)\n                            .fill(Color(.systemBackground))\n                        Image("fantasyPanel")\n                            .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                            .opacity(0.45)\n                    }\n                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))\n                )\n                .overlay(\n                    RoundedRectangle(cornerRadius: 24, style: .continuous)\n                        .strokeBorder(KenneyTheme.gold.opacity(0.28), lineWidth: 1)\n                )',
     '                .background(\n                    RoundedRectangle(cornerRadius: 24, style: .continuous)\n                        .fill(Color(.systemBackground))\n                )'),
])

patch("ContentView.swift", [
    ('.overlay(shape.strokeBorder(KenneyTheme.gold.opacity(0.28), lineWidth: 1))\n        .overlay {\n            Image("fantasyPanel")\n                .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)\n                .opacity(0.40)\n                .clipShape(shape)\n                .allowsHitTesting(false)\n        }',
     '.overlay(shape.strokeBorder(accentColor.opacity(0.3), lineWidth: 1))'),
])
PY

echo
echo "Sprawdz diff:"
echo "  git status --short"

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

python3 - <<'PY'
from pathlib import Path

p = Path("aplikacjadonauki/aplikacjadonauki/ShopView.swift")
s = p.read_text()

old = '''    var requiresFullVersion: Bool {
        guard category.isPremium else { return false }
        if category == .item { return cost >= 150 }
        return true
    }'''
new = '''    var requiresFullVersion: Bool {
        cost >= 150
    }'''
if old in s:
    s = s.replace(old, new)
elif new not in s:
    raise SystemExit("Nie znalazlem requiresFullVersion")

old = 'Text("Pety, umiejetnosci, ubrania i drozsze przedmioty maja plakietke PREMIUM.")'
new = 'Text("Przedmioty do 149 zlota kupisz od razu. Drozsze maja plakietke PREMIUM.")'
if old in s:
    s = s.replace(old, new)
p.write_text(s)

p = Path("aplikacjadonauki/aplikacjadonauki/PaywallView.swift")
s = p.read_text()
old = 'detail: "Pety, umiejetnosci, ubrania i drozsze przedmioty bez blokady PREMIUM"'
new = 'detail: "Wszystko powyzej 149 zlota bez blokady PREMIUM"'
if old in s:
    s = s.replace(old, new)
p.write_text(s)

print("Prog 150 zlota OK")
PY

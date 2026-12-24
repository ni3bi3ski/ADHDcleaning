#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "ProfileTabView.swift"
s = p.read_text()

pairs = [
    ('return "\U0001F5FA\uFE0F Wyprawa wr\u00f3ci\u0142a, odbierz nagrod\u0119"',
     'return "Wyprawa wr\u00f3ci\u0142a, odbierz nagrod\u0119"'),
    ('GameStore.shared.showToast("\U0001F43E \\(pet.name): \\(reward)")',
     'GameStore.shared.showToast("\\(pet.name): \\(reward)")'),
    ('Text("\U0001F5FA\uFE0F \\(end, style: .timer)")',
     'Text("\\(end, style: .timer)")'),
    ('Button("Nakarm \u00b7 5 \U0001FA99")', 'Button("Nakarm \u00b7 5 Gold")'),
    ('Text((vm.profile.race.map { $0.icon + " " + $0.rawValue + " \u00b7 " } ?? "") + vm.profile.playerClass.icon + " " + vm.profile.playerClass.rawValue)',
     'Text((vm.profile.race.map { $0.rawValue + " \u00b7 " } ?? "") + vm.profile.playerClass.rawValue)'),
    ('subtitle: (vm.profile.race.map { $0.rawValue + " \u00b7 " } ?? "") + vm.profile.playerClass.icon + " " + vm.profile.playerClass.rawValue',
     'subtitle: (vm.profile.race.map { $0.rawValue + " \u00b7 " } ?? "") + vm.profile.playerClass.rawValue'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:50]}")

p.write_text(s)
print("OK: ProfileTabView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz profil oraz Pety."

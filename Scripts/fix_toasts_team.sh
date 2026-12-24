#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])
files = {
    "TeamBoss.swift": [
        ('"\U0001F3C6 Dru\u017cyna pokona\u0142a \\(name)!"', '"Dru\u017cyna pokona\u0142a \\(name)!"'),
        ('"\U0001F3C6 Dru\u017cyna pokona\u0142a \\(name)! Z\u0142ota skrzynia i 100 \U0001FA99"',
         '"Dru\u017cyna pokona\u0142a \\(name)! Z\u0142ota skrzynia i 100 z\u0142ota"'),
        ('\\(boss) pokonany \U0001F3C6', '\\(boss) pokonany'),
        ('"\u2694\uFE0F " + body', 'body'),
    ],
    "TeamChat.swift": [
        ('"\U0001F4AC " + body', 'body'),
        ('"\U0001F4AA Do roboty!"', '"Do roboty!"'),
        ('"\U0001F389 Brawo!"', '"Brawo!"'),
        ('"\u23F3 Do\u0142\u0105czam do skupienia"', '"Do\u0142\u0105czam do skupienia"'),
        ('"\U0001FAF6 Trzymaj si\u0119!"', '"Trzymaj si\u0119!"'),
    ],
    "SmartNotifications.swift": [
        ('"Ostatnie wezwanie \u2694\uFE0F"', '"Ostatnie wezwanie"'),
        ('Do\u0142\u0105czysz? \U0001F345"', 'Do\u0142\u0105czysz?"'),
        ('"\U0001F465 " + body', 'body'),
    ],
    "Pomodoro.swift": [
        ('"\U0001F345 Seria 4 sesji! Srebrna skrzynia"', '"Seria 4 sesji! Srebrna skrzynia"'),
        ('"\U0001F345 Koniec sesji skupienia!"', '"Koniec sesji skupienia!"'),
        ('"\u23F0 Koniec przerwy"', '"Koniec przerwy"'),
    ],
}

for name, pairs in files.items():
    p = app / name
    s = p.read_text()
    for old, new in pairs:
        if old in s:
            s = s.replace(old, new)
        else:
            print(f"UWAGA {name}: brak {old[:45]}")
    p.write_text(s)
    print(f"OK: {name}")
PY

echo "Zbuduj (Cmd + B) i sprawdz powiadomienia oraz czat."

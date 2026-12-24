#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import re, sys
from pathlib import Path

app = Path(sys.argv[1])
RANGES = [(0x1F000,0x1FAFF),(0x2600,0x27BF),(0x2B00,0x2BFF),(0x2190,0x21FF),(0x2300,0x23FF)]
SKIP = {"PixelGlyphIcons.swift"}

def is_emoji(ch):
    o = ord(ch)
    if ch in "\ufe0f\u200d\u20e3": return True
    return any(a <= o <= b for a,b in RANGES)

names = {
    "\U0001fa99":"coin","\U0001f4b0":"coin","\U0001f4b5":"coin",
    "\u26a1\ufe0f":"bolt","\u26a1":"bolt","\u2764\ufe0f":"heart","\u2764":"heart",
    "\U0001f381":"gift","\U0001f4e6":"chest","\U0001f525":"flame","\u2b50":"sparkle","\u2728":"sparkle",
    "\U0001f3c6":"sparkle","\U0001f3c5":"amulet","\U0001f9f9":"broom","\U0001f9fd":"broom",
    "\U0001f9f4":"broom","\U0001fa63":"broom","\U0001f9fa":"broom","\U0001f6c1":"broom",
    "\U0001f6e1\ufe0f":"shield","\U0001f6e1":"shield","\U0001f5e1\ufe0f":"sword","\U0001f5e1":"sword",
    "\u2694\ufe0f":"sword","\u2694":"sword","\U0001f528":"sword","\U0001f3f9":"sword",
    "\U0001f4ff":"amulet","\U0001f9ff":"amulet","\U0001f48d":"amulet",
    "\U0001f392":"bag","\U0001f345":"tomato","\U0001f3af":"target","\U0001f642":"smile",
    "\U0001f9e0":"brain","\u270b":"hand","\U0001f441\ufe0f":"eye","\U0001f441":"eye",
}

def strip_all(s):
    out = "".join(ch for ch in s if not is_emoji(ch))
    return re.sub(r"\s{2,}", " ", out)

lit_re = re.compile(r'"([^"\\\\\n]*)"')

for p in sorted(app.glob("*.swift")):
    if p.name in SKIP: continue
    s = p.read_text()

    def repl(m):
        lit = m.group(1)
        if not any(is_emoji(c) for c in lit):
            return m.group(0)
        clean = strip_all(lit).strip()
        if clean == "":
            if lit in names: return '"' + names[lit] + '"'
            return '"sparkle"'
        return m.group(0)

    n = lit_re.sub(repl, s)
    n = strip_all(n)
    if n != s:
        p.write_text(n)
        print(f"OK: {p.name}")
PY

echo
echo "Wszystkie emoji usuniete. Zbuduj (Cmd + B)."

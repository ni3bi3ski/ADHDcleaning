#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import re, sys
from pathlib import Path

app = Path(sys.argv[1])
EMOJI_RANGES = [(0x1F000,0x1FAFF),(0x2600,0x27BF),(0x2B00,0x2BFF)]
SKIP = {"PixelGlyphIcons.swift"}

def is_emoji(ch):
    o = ord(ch)
    if ch in "\ufe0f\u200d\u20e3": return True
    return any(a <= o <= b for a,b in EMOJI_RANGES)

def strip_emoji(text):
    out = "".join(ch for ch in text if not is_emoji(ch))
    return re.sub(r"\s{2,}", " ", out).strip()

lit_re = re.compile(r'"([^"\\\\\n]*)"')

for p in sorted(app.glob("*.swift")):
    if p.name in SKIP: continue
    s = p.read_text()
    def repl(m):
        lit = m.group(1)
        if "\\" in lit or "\(" in lit:
            return m.group(0)
        if not any(is_emoji(c) for c in lit):
            return m.group(0)
        clean = strip_emoji(lit)
        if clean == "":
            return m.group(0)
        return '"' + clean + '"'
    n = lit_re.sub(repl, s)
    if n != s:
        p.write_text(n)
        print(f"OK: {p.name}")
PY

echo
echo "Emoji usuniete tylko z tekstow. Ikony bez zmian."
echo "Zbuduj (Cmd + B)."

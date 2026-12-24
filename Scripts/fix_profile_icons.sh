#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])

pix = app / "PixelGlyphIcons.swift"
s = pix.read_text()
if "struct PixelOrEmojiView" not in s:
    s += '''

// MARK: - Ikona: pixel-art z fallbackiem na emoji
struct PixelOrEmojiView: View {
    let emoji: String
    var size: CGFloat = 32

    var body: some View {
        if PixelGlyphMap.glyph(for: emoji) != nil {
            PixelGlyphIconView(emoji: emoji, size: size)
        } else {
            Text(emoji)
                .font(.system(size: size * 0.8))
        }
    }
}
'''
    pix.write_text(s)
    print("OK: PixelOrEmojiView")

p = app / "ProfileView.swift"
s = p.read_text()
pairs = [
    ('Text(emoji)\n                                .font(.system(size: 40))',
     'PixelOrEmojiView(emoji: emoji, size: 40)'),
    ('Text(playerClass.icon)\n                                .font(.title2)',
     'PixelOrEmojiView(emoji: playerClass.icon, size: 26)'),
]
for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:32]}")
p.write_text(s)
print("OK: ProfileView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz profil."

#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import json, math, struct, sys, zlib
from pathlib import Path

app = Path(sys.argv[1])
assets = app / "Assets.xcassets"

def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)

info = {"author": "xcode", "version": 1}

color = {
    "colors": [{
        "color": {"color-space": "srgb",
                  "components": {"alpha": "1.000", "blue": "0.047", "green": "0.039", "red": "0.039"}},
        "idiom": "universal",
    }],
    "info": info,
}
write(assets / "LaunchBackground.colorset" / "Contents.json", json.dumps(color, indent=2))
print("OK: kolor tła LaunchBackground")

images = {
    "images": [{"filename": "LaunchEmblem@3x.png", "idiom": "universal", "scale": "3x"}],
    "info": info,
}
write(assets / "LaunchEmblem.imageset" / "Contents.json", json.dumps(images, indent=2))

N = 720
GOLD = (212, 175, 55)
LIGHT = (244, 214, 122)
DARK = (150, 112, 32)

def sd_rrect(x, y, h, r):
    q0 = abs(x) - (h - r)
    q1 = abs(y) - (h - r)
    return math.hypot(max(q0, 0), max(q1, 0)) + min(max(q0, q1), 0) - r

def cov(d):
    return min(1.0, max(0.0, 0.5 - d))

def star_pts(cx, cy, big, small):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rad = big if i % 2 == 0 else small
        pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a)))
    return pts

STAR = star_pts(360, 372, 125, 54)

def sd_poly(px, py, pts):
    d = 1e9
    inside = False
    n = len(pts)
    for i in range(n):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        ex, ey = x2 - x1, y2 - y1
        wx, wy = px - x1, py - y1
        t = max(0, min(1, (wx * ex + wy * ey) / (ex * ex + ey * ey)))
        d = min(d, math.hypot(wx - ex * t, wy - ey * t))
        if (y1 > py) != (y2 > py) and px < (x2 - x1) * (py - y1) / (y2 - y1) + x1:
            inside = not inside
    return -d if inside else d

def mix(c1, c2, k):
    return tuple(c1[i] * (1 - k) + c2[i] * k for i in range(3))

DIAMONDS = [(360, 30), (690, 360), (360, 690), (30, 360)]

def pixel(i, j):
    x, y = i + 0.5, j + 0.5
    acc = [0.0, 0.0, 0.0, 0.0]
    def over(c, a):
        if a <= 0:
            return
        na = a + acc[3] * (1 - a)
        for k in range(3):
            acc[k] = (c[k] * a + acc[k] * acc[3] * (1 - a)) / na
        acc[3] = na
    dx, dy = x - 360, y - 360
    a = cov(abs(sd_rrect(dx, dy, 330, 120) + 7) - 7)
    if a > 0:
        over(mix(LIGHT, GOLD, min(1, max(0, (y - 30) / 660))), a)
    a = cov(abs(sd_rrect(dx, dy, 296, 92)) - 2.5)
    if a > 0:
        over(DARK, a * 0.9)
    for cx, cy in DIAMONDS:
        a = cov((abs(x - cx) + abs(y - cy) - 27) / 1.4142)
        if a > 0:
            over(LIGHT, a)
    if 230 < x < 490 and 230 < y < 500:
        a = cov(sd_poly(x, y, STAR))
        if a > 0:
            over(mix(LIGHT, GOLD, min(1, max(0, (y - 247) / 200))), a)
    return bytes((int(acc[0] + .5), int(acc[1] + .5), int(acc[2] + .5), int(acc[3] * 255 + .5)))

rows = []
for j in range(N):
    rows.append(b'\x00' + b''.join(pixel(i, j) for i in range(N)))
raw = b''.join(rows)

def chunk(tag, data):
    body = struct.pack('>I', len(data)) + tag + data
    return body + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)

png = (b'\x89PNG\r\n\x1a\n'
       + chunk(b'IHDR', struct.pack('>IIBBBBB', N, N, 8, 6, 0, 0, 0))
       + chunk(b'IDAT', zlib.compress(raw, 9))
       + chunk(b'IEND', b''))
(assets / "LaunchEmblem.imageset" / "LaunchEmblem@3x.png").write_bytes(png)
print("OK: emblemat LaunchEmblem@3x.png")

plist = app / "Info.plist"
text = plist.read_text()
block = (
    "<dict>\n"
    "    <key>UILaunchScreen</key>\n"
    "    <dict>\n"
    "        <key>UIColorName</key>\n"
    "        <string>LaunchBackground</string>\n"
    "        <key>UIImageName</key>\n"
    "        <string>LaunchEmblem</string>\n"
    "        <key>UIImageRespectsSafeAreaInsets</key>\n"
    "        <false/>\n"
    "    </dict>\n"
    "</dict>"
)
if "UILaunchScreen" in text:
    print("Już jest: UILaunchScreen w Info.plist")
elif "<dict/>" in text:
    plist.write_text(text.replace("<dict/>", block, 1))
    print("OK: Info.plist")
else:
    print("NIE ZNALEZIONO: <dict/> w Info.plist")
PY

echo
echo "Sprawdź diff:"
echo "  git status --short"

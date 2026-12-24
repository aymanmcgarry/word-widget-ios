"""Draws every glow the way the app does and measures white text on it, where the text sits.
Small text needs 4.5 to 1, large words need 3 to 1. Usage: python3 scripts/check_glows.py [sheet.png]"""
import re, sys
from pathlib import Path
import numpy as np

SRC = (Path(__file__).parent.parent / 'Sources/Core/Glow.swift').read_text()
GLOWS = {k: [int(c, 16) for c in cs.split(', ')] for k, cs in re.findall(r'"([A-Z])": Glow\((.*?)\)', SRC)}
GLOWS['night'] = [int(c, 16) for c in re.search(r'night = Glow\((.*?)\)', SRC)[1].split(', ')]
SHADE = 0.30       # the soft shade behind the top bar, Sources/Shared/GlowView.swift
CARD = 0.14        # the white of the glass card

rgb = lambda c: np.array([c >> 16 & 255, c >> 8 & 255, c & 255], float)

def draw(colors, w, h, shade):
    y, x = np.mgrid[0:h, 0:w]
    x, y = (x + .5) / w, (y + .5) / h
    img = np.broadcast_to(rgb(colors[3]), (h, w, 3)).copy()
    for c, (cx, cy, rx, ry) in ((colors[2], (.20, .78, .858, .396)), (colors[1], (.95, .34, .704, .384)), (colors[0], (.15, .08, .744, .434))):
        a = np.clip(1 - np.hypot((x - cx) / rx, (y - cy) / ry), 0, 1)[..., None]
        img = img * (1 - a) + rgb(c) * a
    if shade:
        d = SHADE * np.clip(1 - y * h / 180, 0, 1)[..., None]
        img = img * (1 - d)
    return img

def contrast(img):
    v = img / 255
    v = np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4)
    return 1.05 / (v @ [.2126, .7152, .0722] + .05)

bad = 0
sheet = []
for name, colors in GLOWS.items():
    phone = draw(colors, 390, 844, True)
    medium, small = draw(colors, 338, 158, False), draw(colors, 158, 158, False)
    card = phone * (1 - CARD) + 255 * CARD
    found = {
        'date': (contrast(phone[70:100, 28:220]).min(), 4.5),
        'word': (contrast(phone[310:400, 28:370]).min(), 3),
        'say': (contrast(phone[405:450, 28:290]).min(), 4.5),
        'card': (contrast(card[540:780, 36:354]).min(), 4.5),
        'medium word': (contrast(medium[60:112, 18:300]).min(), 3),
        'medium text': (contrast(medium[112:146, 18:324]).min(), 4.5),
        'small word': (contrast(small[50:86, 16:144]).min(), 3),
        'small text': (contrast(small[86:146, 16:144]).min(), 4.5),
    }
    if name == 'night':
        rows = draw(colors, 390, 844, True) * (1 - CARD) + 255 * CARD
        found['rows'] = (contrast(rows[110:, 20:370]).min(), 4.5) # Settings
    low = {k: round(float(v), 2) for k, (v, need) in found.items() if v < need}
    bad += len(low)
    print(name, 'ok' if not low else low)
    sheet.append(phone[::3, ::3])
if len(sys.argv) > 1:
    from PIL import Image
    rows = [np.hstack(sheet[i:i + 9] + [np.zeros_like(sheet[0])] * (9 - len(sheet[i:i + 9]))) for i in range(0, len(sheet), 9)]
    Image.fromarray(np.vstack(rows).astype('uint8')).save(sys.argv[1])
sys.exit(1 if bad else 0)

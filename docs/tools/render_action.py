"""Lays out four real draughts.io screenshots as docs/images/action.png for the README and website.

    python docs/tools/render_action.py
"""
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GAME = os.path.join(ROOT, "docs", "images", "game")
OUT = os.path.join(ROOT, "docs", "images", "action.png")
FILES = [
    "01-dark-multicapture.jpg",
    "05-chat-arena-hint.jpg",
    "06-chat-arena-capture.jpg",
    "07-warm-opponent-turn.jpg",
]
BG = (14, 14, 17)
W = 248
GAP = 28
PAD = 40
RADIUS = 26

phones = []
for name in FILES:
    img = Image.open(os.path.join(GAME, name)).convert("RGB")
    h = round(img.height * W / img.width)
    img = img.resize((W, h), Image.LANCZOS)
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, h - 1], radius=RADIUS, fill=255)
    card = Image.new("RGBA", img.size, (0, 0, 0, 0))
    card.paste(img, (0, 0), mask)
    phones.append(card)

height = max(p.height for p in phones) + PAD * 2
width = PAD * 2 + len(phones) * W + (len(phones) - 1) * GAP
canvas = Image.new("RGBA", (width, height), BG + (255,))

shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
sd = ImageDraw.Draw(shadow)
x = PAD
for p in phones:
    sd.rounded_rectangle([x, PAD + 8, x + p.width, PAD + 8 + p.height], radius=RADIUS, fill=(0, 0, 0, 170))
    x += W + GAP
canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(14)))

x = PAD
for p in phones:
    canvas.alpha_composite(p, (x, PAD))
    ImageDraw.Draw(canvas).rounded_rectangle(
        [x, PAD, x + p.width - 1, PAD + p.height - 1], radius=RADIUS, outline=(60, 60, 68), width=2
    )
    x += W + GAP

canvas.convert("RGB").save(OUT, optimize=True)
print(f"wrote docs/images/action.png: {width}x{height}, {len(phones)} screens")

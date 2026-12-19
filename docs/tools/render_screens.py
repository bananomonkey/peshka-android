"""Combines the screenshots of one language into a README / website strip.

    python docs/tools/render_screens.py [en|ru|zh]

Reads up to four PNGs from docs/images/screens/<locale>/ and writes
docs/images/screens.png (en), screens-ru.png (ru) or screens-zh.png (zh).
"""
import glob
import os
import sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
IMAGES = os.path.join(ROOT, "docs", "images")
BG = (14, 14, 17)
PHONE_W = 300
GAP = 36
PAD = 48
RADIUS = 28


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, img.width - 1, img.height - 1], radius=radius, fill=255
    )
    out = Image.new("RGBA", img.size)
    out.paste(img, (0, 0), mask)
    return out


for locale in sys.argv[1:] or ["en", "ru", "zh"]:
    shots = os.path.join(IMAGES, "screens", locale)
    files = sorted(glob.glob(os.path.join(shots, "*.png")))[:4]
    if not files:
        print("no screenshots in", shots)
        continue
    out = os.path.join(IMAGES, "screens.png" if locale == "en" else f"screens-{locale}.png")
    phones = []
    for f in files:
        img = Image.open(f).convert("RGB")
        h = round(img.height * PHONE_W / img.width)
        phones.append(rounded(img.resize((PHONE_W, h), Image.LANCZOS), RADIUS))

    height = max(p.height for p in phones) + PAD * 2
    width = PAD * 2 + len(phones) * PHONE_W + (len(phones) - 1) * GAP
    canvas = Image.new("RGBA", (width, height), BG + (255,))

    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    x = PAD
    for p in phones:
        sd.rounded_rectangle([x, PAD + 10, x + p.width, PAD + 10 + p.height], radius=RADIUS, fill=(0, 0, 0, 170))
        x += PHONE_W + GAP
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(16)))

    x = PAD
    for p in phones:
        canvas.alpha_composite(p, (x, PAD))
        ImageDraw.Draw(canvas).rounded_rectangle(
            [x, PAD, x + p.width - 1, PAD + p.height - 1], radius=RADIUS, outline=(60, 60, 68), width=2
        )
        x += PHONE_W + GAP

    canvas.convert("RGB").save(out, optimize=True)
    print(f"wrote docs/images/{os.path.basename(out)}: {width}x{height}, {len(phones)} screens")

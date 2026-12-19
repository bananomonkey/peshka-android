"""Renders docs/images/banner.png (English) and docs/images/banner-ru.png (Russian), 1280x640.

The banners are used at the top of README.md / README.ru.md, on the website and as GitHub link previews.

    python docs/tools/render_banner.py

Drawn at 2x and downscaled for smooth edges. Fonts: DejaVu Sans (set BANNER_FONTS to another folder if needed).
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
IMAGES = os.path.join(ROOT, "docs", "images")
ICON = os.path.join(ROOT, "assets", "icon", "app_icon_512.png")
FONTS = os.environ.get("BANNER_FONTS", "/usr/share/fonts/truetype/dejavu")

S = 2
W, H = 1280 * S, 640 * S
BG = (14, 14, 17)
TEXT = (242, 242, 244)
MUTED = (170, 170, 180)
DIM = (110, 110, 120)
AMBER = (255, 179, 0)
BORDER = (58, 58, 66)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size * S)


def fit_font(name, size, text, max_width):
    """Largest font <= size whose text fits into max_width (logical px)."""
    while size > 12:
        f = font(name, size)
        if f.getlength(text) <= max_width * S:
            return f
        size -= 1
    return font(name, size)


TEXTS = {
    "banner.png": {
        "kicker": "RUSSIAN DRAUGHTS 8×8",
        "title": ["Your draughts coach", "over draughts.io."],
        "sub": [
            "The board, pieces and turn are recognised on the phone.",
            "The built-in engine finds the best move and shows it in a",
            "floating panel and an arrow. No internet permission.",
        ],
        "fact": "8 UI languages  ·  auto-play  ·  offline game  ·  GPL-3.0",
        "note": "Free and open source for Android 8.0+",
        "front": "screens/en/2-game.png",
        "back": "screens/en/4-panel-buttons.png",
    },
    "banner-ru.png": {
        "kicker": "РУССКИЕ ШАШКИ 8×8",
        "title": ["Тренер по русским шашкам", "прямо поверх draughts.io."],
        "sub": [
            "Доска, фигуры и очередь хода распознаются на телефоне.",
            "Встроенный движок находит лучший ход и показывает его",
            "в плавающей панели и стрелкой. Без доступа в интернет.",
        ],
        "fact": "8 языков  ·  автоигра  ·  офлайн-игра  ·  GPL-3.0",
        "note": "Бесплатно и с открытым кодом, Android 8.0+",
        "front": "screens/ru/2-game.png",
        "back": "screens/ru/4-panel-buttons.png",
    },
}


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return mask


def phone(screenshot, w, h, radius=30):
    """A rounded phone screenshot card with a subtle border, in 2x pixels."""
    img = Image.open(os.path.join(IMAGES, screenshot)).convert("RGB")
    img = img.resize((int(w * S), int(h * S)), Image.LANCZOS)
    mask = rounded_mask(img.size, int(radius * S))
    card = Image.new("RGBA", img.size, (0, 0, 0, 0))
    card.paste(img, (0, 0), mask)
    d = ImageDraw.Draw(card)
    d.rounded_rectangle(
        [1, 1, card.width - 2, card.height - 2],
        radius=int(radius * S),
        outline=BORDER + (255,),
        width=S,
    )
    return card


def with_shadow(card, blur=22, dy=16, spread=0):
    pad = int((blur * 2 + abs(dy) + spread + 8) * S)
    tile = Image.new("RGBA", (card.width + pad * 2, card.height + pad * 2), (0, 0, 0, 0))
    shadow = Image.new("RGBA", tile.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle(
        [pad - spread * S, pad + dy * S - spread * S,
         pad + card.width + spread * S, pad + card.height + dy * S + spread * S],
        radius=32 * S,
        fill=(0, 0, 0, 190),
    )
    tile = Image.alpha_composite(tile, shadow.filter(ImageFilter.GaussianBlur(blur * S)))
    tile.alpha_composite(card, (pad, pad))
    return tile


def rotate_rgba(img, angle):
    return img.rotate(angle, resample=Image.BICUBIC, expand=True)


def render(file, t):
    img = Image.new("RGB", (W, H), BG)

    # Soft amber glow behind the phones.
    glow = Image.new("RGB", (W, H), BG)
    g = ImageDraw.Draw(glow)
    g.ellipse([790 * S, 20 * S, 1310 * S, 640 * S], fill=(92, 62, 12))
    glow = glow.filter(ImageFilter.GaussianBlur(130 * S))
    img = Image.blend(img, glow, 0.62)

    # Faint checkerboard strip along the bottom-right corner, the board motif.
    board = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(board)
    sq = 40 * S
    for row in range(2):
        for col in range(9):
            if (row + col) % 2 == 0:
                x = W - (9 - col) * sq
                y = H - (2 - row) * sq - 40 * S
                bd.rectangle([x, y, x + sq - 1, y + sq - 1], fill=(255, 179, 0, 14))
    img = Image.alpha_composite(img.convert("RGBA"), board).convert("RGB")

    d = ImageDraw.Draw(img)

    # ---- left: icon, name, kicker, tagline, fact ----
    icon = Image.open(ICON).convert("RGBA").resize((92 * S, 92 * S), Image.LANCZOS)
    img.paste(icon, (72 * S, 74 * S), icon)
    d.text((184 * S, 72 * S), "Peshka", font=font("DejaVuSans-Bold.ttf", 62), fill=TEXT)
    d.text((187 * S, 150 * S), t["kicker"], font=font("DejaVuSans-Bold.ttf", 14), fill=AMBER)

    max_w = 640
    title_font = font("DejaVuSans-Bold.ttf", 42)
    for line in t["title"]:
        title_font = fit_font("DejaVuSans-Bold.ttf", 42, line, max_w)
    y = 232
    for line in t["title"]:
        f = fit_font("DejaVuSans-Bold.ttf", 42, line, max_w)
        d.text((72 * S, y * S), line, font=f, fill=TEXT)
        y += 58

    y = 376
    for line in t["sub"]:
        d.text((74 * S, y * S), line, font=font("DejaVuSans.ttf", 20), fill=MUTED)
        y += 32

    d.text((74 * S, 512 * S), t["fact"], font=font("DejaVuSans-Bold.ttf", 19), fill=AMBER)
    d.text((74 * S, 558 * S), t["note"], font=font("DejaVuSans.ttf", 16), fill=DIM)

    # ---- right: two overlapping phone mockups ----
    back_tile = rotate_rgba(with_shadow(phone(t["back"], 244, 515), blur=20, dy=14), 7)
    front_tile = with_shadow(phone(t["front"], 272, 574), blur=24, dy=18)
    img_rgba = img.convert("RGBA")
    img_rgba.alpha_composite(back_tile, (742 * S, 70 * S))
    img_rgba.alpha_composite(front_tile, (900 * S, 18 * S))
    img_rgba.convert("RGB").resize((1280, 640), Image.LANCZOS).save(
        os.path.join(IMAGES, file), optimize=True
    )
    print("wrote", os.path.join("docs/images", file))


for name, texts in TEXTS.items():
    render(name, texts)

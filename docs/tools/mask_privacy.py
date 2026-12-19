"""Masks opponent nicknames/avatars and header text in the real-game screenshots.

    python docs/tools/mask_privacy.py

The source screenshots are captured from a phone on draughts.io. The top bar
contains the opponent's nickname and avatar and the game header; they are
covered with a Gaussian blur blended with a coarse mosaic so no third-party
name or photo stays readable. The rounded corners match the phone card used
by render_action.py.
"""
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GAME = os.path.join(ROOT, "docs", "images", "game")

BLUR_RADIUS = 32
MOSAIC_CELL = 24
MOSAIC_MIX = 0.5
CORNER_RADIUS = 26

# (x0, y0, x1, y1) rectangles in the 1080x2460 screenshots.
MASKS = {
    "04-chat-arena-warm.jpg": [(45, 42, 1038, 90), (48, 160, 1022, 236)],
    "05-chat-arena-hint.jpg": [(45, 42, 1038, 90), (48, 160, 1022, 236)],
    "06-chat-arena-capture.jpg": [(45, 42, 1038, 90), (48, 160, 1022, 236)],
    "07-warm-opponent-turn.jpg": [
        (45, 42, 1038, 90),
        (168, 105, 1043, 156),
        (48, 160, 1044, 236),
    ],
}


def mask_region(img, box):
    x0, y0, x1, y1 = box
    region = img.crop(box)
    blurred = region.filter(ImageFilter.GaussianBlur(BLUR_RADIUS))
    small = region.resize(
        (max(1, region.width // MOSAIC_CELL), max(1, region.height // MOSAIC_CELL)),
        Image.BOX,
    )
    mosaic = small.resize(region.size, Image.NEAREST)
    cover = Image.blend(blurred, mosaic, MOSAIC_MIX)

    mask = Image.new("L", region.size, 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle([0, 0, region.width - 1, region.height - 1], radius=CORNER_RADIUS, fill=255)
    img.paste(cover, (x0, y0), mask)


def main():
    for name, boxes in MASKS.items():
        path = os.path.join(GAME, name)
        img = Image.open(path).convert("RGB")
        for box in boxes:
            mask_region(img, box)
        img.save(path, quality=88, optimize=True)
        print(f"masked {name}: {len(boxes)} regions")


if __name__ == "__main__":
    main()

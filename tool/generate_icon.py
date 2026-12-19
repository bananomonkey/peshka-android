#!/usr/bin/env python3
"""Procedurally draws the Peshka app icon and exports Android assets.

Emblem: a round ivory-white draughts man in the foreground with a round
charcoal-black man behind it, on a deep navy rounded-square background with a
soft warm glow. Drawn at high resolution with LANCZOS downsampling; no
third-party artwork is used.

Usage: python3 tool/generate_icon.py
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
ASSETS = os.path.join(ROOT, "assets", "icon")
SS = 3  # supersampling factor for clean edges


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def gradient_background(size: int) -> Image.Image:
    """Deep navy radial gradient with a subtle warm glow behind the pieces."""
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    cx, cy = size * 0.50, size * 0.50
    d = np.hypot(xs - cx, ys - cy) / (size * 0.70)
    t = np.clip(d, 0.0, 1.0)
    t = t * t * (3.0 - 2.0 * t)
    inner = np.array([24.0, 34.0, 52.0], dtype=np.float32)
    outer = np.array([8.0, 12.0, 20.0], dtype=np.float32)
    rgb = inner[None, None, :] * (1.0 - t)[:, :, None] + outer[None, None, :] * t[:, :, None]

    # Warm glow under the foreground piece cluster.
    glow_d = np.hypot((xs - size * 0.47) / (size * 0.42), (ys - size * 0.54) / (size * 0.42))
    glow = np.clip(1.0 - glow_d, 0.0, 1.0) ** 2.2
    rgb[:, :, 0] += glow * 42.0
    rgb[:, :, 1] += glow * 27.0
    rgb[:, :, 2] += glow * 6.0

    # Gentle vignette on the outer edges.
    edge = np.clip((d - 0.72) / 0.45, 0.0, 1.0) ** 1.6
    rgb *= (1.0 - edge * 0.32)[:, :, None]

    rgba = np.empty((size, size, 4), dtype=np.uint8)
    rgba[:, :, :3] = np.clip(np.rint(rgb), 0, 255).astype(np.uint8)
    rgba[:, :, 3] = 255
    return Image.fromarray(rgba, "RGBA")


def _disc_tile(radius_px: float, palette: dict) -> Image.Image:
    """Renders a single shaded round draughts piece as RGBA with padding."""
    r = radius_px
    pad = int(math.ceil(r * 0.35))
    side = int(math.ceil(2 * r)) + pad * 2
    rgb = np.zeros((side, side, 4), dtype=np.float32)
    ys, xs = np.mgrid[0:side, 0:side].astype(np.float32)
    cx = cy = side / 2.0
    dx = xs - cx
    dy = ys - cy
    dist = np.hypot(dx, dy)
    inside = dist <= r

    # Radial gradient: bright centre-left/top, darker edge.
    lx, ly = -0.34 * r, -0.38 * r
    ld = np.hypot(dx - lx, dy - ly) / (1.55 * r)
    t = np.clip(ld, 0.0, 1.0)
    t = t * t * (3.0 - 2.0 * t)
    light = np.array(palette["light"], dtype=np.float32)
    mid = np.array(palette["mid"], dtype=np.float32)
    dark = np.array(palette["dark"], dtype=np.float32)
    tt = t[:, :, None]
    col = np.where(tt < 0.55, light[None, None, :] * (1.0 - tt / 0.55) + mid[None, None, :] * (tt / 0.55),
                   mid[None, None, :] * (1.0 - (tt - 0.55) / 0.45) + dark[None, None, :] * ((tt - 0.55) / 0.45))

    # Rim darkening near the outer edge.
    edge_t = np.clip((dist / r - 0.80) / 0.20, 0.0, 1.0) ** 1.4
    rim = np.array(palette["rim"], dtype=np.float32)
    col = col * (1.0 - edge_t[:, :, None] * 0.35) + rim[None, None, :] * (edge_t[:, :, None] * 0.35)

    # Soft specular highlight in the upper-left.
    hx, hy = -0.36 * r, -0.42 * r
    hd = np.hypot(dx - hx, (dy - hy) * 1.25) / (0.46 * r)
    hl = np.clip(1.0 - hd, 0.0, 1.0) ** 2.0
    hl_col = np.array(palette["highlight"], dtype=np.float32)
    col = col + hl[:, :, None] * hl_col[None, None, :]

    rgb[:, :, :3] = col
    rgb[:, :, 3] = np.where(inside, 255.0, 0.0)
    return Image.fromarray(np.clip(np.rint(rgb), 0, 255).astype(np.uint8), "RGBA")


def draw_piece(canvas: Image.Image, center: tuple[float, float], radius: float, palette: dict,
               scale: float, unit: float) -> None:
    cx = (center[0] - 512.0) * scale + 512.0
    cy = (center[1] - 512.0) * scale + 512.0
    r = radius * scale * unit
    cx *= unit
    cy *= unit
    W, H = canvas.size

    # Soft drop shadow on a separate blurred layer.
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow, "RGBA")
    sd.ellipse(
        [cx - r * 1.04, cy - r * 0.86 + r * 0.18, cx + r * 1.04, cy + r * 1.16 + r * 0.18],
        fill=(0, 0, 0, 125),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=max(1.0, r * 0.085)))
    canvas.alpha_composite(shadow)

    # 3D side/thickness rim slightly below the top face.
    side_tile = _disc_tile(r, palette)
    side_dark = Image.new("RGBA", side_tile.size, (0, 0, 0, 0))
    # darken tile for the side wall
    arr = np.array(side_tile)
    arr[:, :, :3] = (arr[:, :, :3].astype(np.float32) * 0.52).astype(np.uint8)
    side_dark = Image.fromarray(arr, "RGBA")
    thickness = r * 0.105
    sx = int(round(cx - side_tile.size[0] / 2))
    sy = int(round(cy - side_tile.size[1] / 2 + thickness))
    canvas.alpha_composite(side_dark, (sx, sy))

    # Top face.
    canvas.alpha_composite(side_tile, (sx, int(round(cy - side_tile.size[1] / 2))))

    # Concentric engraved ring on the top face.
    d = ImageDraw.Draw(canvas, "RGBA")
    ring_r = r * 0.70
    ring_w = max(1, int(round(r * 0.036)))
    d.ellipse(
        [cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r],
        outline=palette["ring"],
        width=ring_w,
    )
    inner_r = r * 0.30
    d.ellipse(
        [cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r],
        outline=palette["ring_inner"],
        width=max(1, int(round(r * 0.020))),
    )


WHITE_PALETTE = {
    "light": (255, 252, 242),
    "mid": (240, 229, 204),
    "dark": (188, 166, 128),
    "rim": (126, 105, 76),
    "highlight": (18, 18, 16),
    "ring": (176, 155, 120, 210),
    "ring_inner": (198, 178, 143, 130),
}

BLACK_PALETTE = {
    "light": (74, 82, 98),
    "mid": (38, 43, 55),
    "dark": (14, 17, 24),
    "rim": (8, 10, 15),
    "highlight": (26, 28, 34),
    "ring": (96, 108, 128, 130),
    "ring_inner": (88, 99, 118, 80),
}


def draw_emblem(canvas: Image.Image, scale: float = 1.0) -> None:
    unit = canvas.size[0] / 1024.0
    # One large ivory-white draughts man, centered, filling the emblem.
    draw_piece(canvas, (512.0, 512.0), 232.0, WHITE_PALETTE, scale, unit)


def rounded_mask(size: int, radius_ratio: float) -> Image.Image:
    mask = Image.new("L", (size * SS, size * SS), 0)
    md = ImageDraw.Draw(mask)
    r = int(size * SS * radius_ratio)
    md.rounded_rectangle([0, 0, size * SS - 1, size * SS - 1], radius=r, fill=255)
    return mask.resize((size, size), Image.LANCZOS)


def render_foreground(size: int, emblem_scale: float = 0.68) -> Image.Image:
    """Adaptive foreground layer (transparent background)."""
    big = size * SS
    canvas = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw_emblem(canvas, scale=emblem_scale)
    return canvas.resize((size, size), Image.LANCZOS)


def render_legacy(size: int) -> Image.Image:
    """Legacy launcher icon: gradient rounded square + emblem."""
    big = size * SS
    bg = gradient_background(big)
    icon = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw_emblem(icon, scale=0.88)
    composed = Image.alpha_composite(bg, icon)
    d = ImageDraw.Draw(composed, "RGBA")
    w = max(1, int(round(big * 0.008)))
    d.rounded_rectangle(
        [w, w, big - w - 1, big - w - 1],
        radius=int(big * 0.225),
        outline=(255, 255, 255, 26),
        width=w,
    )
    mask = rounded_mask(size, 0.225)
    composed = composed.resize((size, size), Image.LANCZOS)
    composed.putalpha(mask)
    return composed


def render_background(size: int) -> Image.Image:
    return gradient_background(size * SS).resize((size, size), Image.LANCZOS)


def save(img: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print("wrote", os.path.relpath(path, ROOT), img.size)


def main() -> None:
    densities = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    adaptive_sizes = {
        "mdpi": 108,
        "hdpi": 162,
        "xhdpi": 216,
        "xxhdpi": 324,
        "xxxhdpi": 432,
    }

    for dpi, px in densities.items():
        save(render_legacy(px), os.path.join(RES, f"mipmap-{dpi}", "ic_launcher.png"))

    for dpi, px in adaptive_sizes.items():
        folder = os.path.join(RES, f"mipmap-{dpi}")
        save(render_background(px), os.path.join(folder, "ic_launcher_background.png"))
        save(render_foreground(px), os.path.join(folder, "ic_launcher_foreground.png"))

    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    adaptive_xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        path = os.path.join(anydpi, name)
        with open(path, "w", encoding="utf-8") as f:
            f.write(adaptive_xml)
        print("wrote", os.path.relpath(path, ROOT))

    os.makedirs(ASSETS, exist_ok=True)
    save(render_legacy(1024), os.path.join(ASSETS, "app_icon.png"))
    save(render_legacy(512), os.path.join(ASSETS, "app_icon_512.png"))
    # 192px preview from the adaptive foreground over a neutral circle.
    preview = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    bg = render_background(512)
    pmask = Image.new("L", (512 * SS, 512 * SS), 0)
    ImageDraw.Draw(pmask).ellipse([0, 0, 512 * SS - 1, 512 * SS - 1], fill=255)
    pmask = pmask.resize((512, 512), Image.LANCZOS)
    preview.paste(bg, (0, 0), pmask)
    fg = render_foreground(512)
    preview.alpha_composite(fg)
    preview.save("/tmp/opencode/peshka_icon_preview.png")
    save(render_foreground(512), os.path.join(ASSETS, "icon_foreground.png"))


if __name__ == "__main__":
    main()

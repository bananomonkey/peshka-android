"""Writes the website icons (site/favicon.ico, icon-192.png, icon-512.png, apple-touch-icon.png)
from the app icon in assets/icon/app_icon_512.png.

    python docs/tools/render_icon.py
"""
import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SITE = os.path.join(ROOT, "site")
ICON = os.path.join(ROOT, "assets", "icon", "app_icon_512.png")
NAVY = (12, 18, 29, 255)

os.makedirs(SITE, exist_ok=True)
icon = Image.open(ICON).convert("RGBA").resize((512, 512), Image.LANCZOS)
icon.save(os.path.join(SITE, "icon-512.png"), optimize=True)
icon.resize((192, 192), Image.LANCZOS).save(os.path.join(SITE, "icon-192.png"), optimize=True)

# iOS masks the corners itself: fill the transparent rounded corners with the icon's navy.
apple = Image.new("RGBA", (180, 180), NAVY)
apple.alpha_composite(icon.resize((180, 180), Image.LANCZOS))
apple.convert("RGB").save(os.path.join(SITE, "apple-touch-icon.png"), optimize=True)

icon.resize((256, 256), Image.LANCZOS).save(
    os.path.join(SITE, "favicon.ico"), sizes=[(16, 16), (32, 32), (48, 48)]
)
print("icons written to", os.path.relpath(SITE, ROOT))

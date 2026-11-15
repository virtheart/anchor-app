#!/usr/bin/env python3
"""Generate Android / iOS launcher icons from assets/images/AnchorLogo.png.

Usage:
    python3 tooling/generate_launcher_icons.py

Requires Pillow (pip install Pillow).

Notes:
    - Source artwork is a 1024x1024 transparent PNG, so it is composited onto
      a solid white background (iOS App Store rejects icons with alpha).
    - Artwork is inset so system rounded / circular masks do not clip it.
    - Android 8+ adaptive icons use a separate transparent foreground layer
      sized to the 66dp safe zone of a 108dp canvas.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/images/AnchorLogo.png"

WHITE = (255, 255, 255, 255)
TRANSPARENT = (0, 0, 0, 0)
LANCZOS = Image.Resampling.LANCZOS

LEGACY_FILL = 0.88  # iOS + legacy Android: 6% margin on each side
ADAPTIVE_FILL = 0.60  # 66dp safe zone / 108dp canvas ~= 0.611

IOS_APPICON_DIR = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
ANDROID_RES = ROOT / "android/app/src/main/res"

# Filenames in AppIcon.appiconset/Contents.json -> pixel size
IOS_ICONS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

# density folder -> launcher icon size (48dp)
ANDROID_LEGACY = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

# density folder -> adaptive foreground size (108dp)
ANDROID_FOREGROUND = {
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}

ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""

COLORS_XML = """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#FFFFFFFF</color>
</resources>
"""

logo = Image.open(SRC).convert("RGBA")


def compose(size: int, fill: float, background: tuple) -> Image.Image:
    """Render the logo centered on an opaque or transparent square canvas."""
    canvas = Image.new("RGBA", (size, size), background)
    side = round(size * fill)
    art = logo.resize((side, side), LANCZOS)
    offset = ((size - side) // 2, (size - side) // 2)
    canvas.paste(art, offset, art)
    return canvas


def save_opaque(path: Path, size: int, fill: float) -> None:
    compose(size, fill, WHITE).convert("RGB").save(path, "PNG", optimize=True)


def main() -> None:
    for name, size in IOS_ICONS.items():
        save_opaque(IOS_APPICON_DIR / name, size, LEGACY_FILL)
    print(f"iOS:      {len(IOS_ICONS)} icons written to {IOS_APPICON_DIR}")

    for folder, size in ANDROID_LEGACY.items():
        save_opaque(ANDROID_RES / folder / "ic_launcher.png", size, LEGACY_FILL)
    print(f"Android:  {len(ANDROID_LEGACY)} legacy ic_launcher.png written")

    for folder, size in ANDROID_FOREGROUND.items():
        target = ANDROID_RES / folder / "ic_launcher_foreground.png"
        compose(size, ADAPTIVE_FILL, TRANSPARENT).save(target, "PNG", optimize=True)
    print(f"Android:  {len(ANDROID_FOREGROUND)} adaptive foregrounds written")

    anydpi = ANDROID_RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(ADAPTIVE_XML, encoding="utf-8")

    colors = ANDROID_RES / "values/colors.xml"
    if colors.exists():
        print(f"NOTE:     {colors} already exists, left untouched - make sure it "
              f"defines ic_launcher_background")
    else:
        colors.write_text(COLORS_XML, encoding="utf-8")
    print(f"Android:  {anydpi / 'ic_launcher.xml'} + {colors}")


if __name__ == "__main__":
    main()

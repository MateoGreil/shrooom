#!/usr/bin/env python3
"""Regenerate every Shrooom launcher icon from the SVG source.

Usage:
    python3 regen_icons.py [--svg PATH] [--out APP_DIR]

Requires (imported only when present):
    pip install cairosvg pillow

Pipeline:
    1. Rasterize the SVG to a 1024 PNG -> assets/branding/app-icon.png (RGB)
    2. Cut out the silhouette (color delta > 40 vs the pixel at (4, 4)),
       crop to its bbox, center it on a 1024 RGBA canvas occupying 60%
       -> assets/branding/app-icon-adaptive.png
    3. Resize the source to the Android launcher densities (48/72/96/144/192)
       and the adaptive cutout to the foreground densities (108/162/216/324/432)
       -> android/app/src/main/res/mipmap-{mdpi..xxxhdpi}/
    4. Resize the source to every AppIcon.appiconset entry (size x scale)
       -> ios/Runner/Assets.xcassets/AppIcon.appiconset/
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops

try:
    import cairosvg
except ImportError:
    cairosvg = None

CANVAS = 1024
BACKGROUND_SAMPLE = (4, 4)
SILHOUETTE_DELTA = 40
ADAPTIVE_FIT = 0.60
ANDROID_DENSITIES = [
    ("mdpi", 48, 108),
    ("hdpi", 72, 162),
    ("xhdpi", 96, 216),
    ("xxhdpi", 144, 324),
    ("xxxhdpi", 192, 432),
]
LANCZOS = Image.Resampling.LANCZOS


def rasterize_source(svg_path, png_path):
    if cairosvg is None:
        sys.exit("cairosvg is required: pip install cairosvg pillow")
    cairosvg.svg2png(
        url=str(svg_path),
        write_to=str(png_path),
        output_width=CANVAS,
        output_height=CANVAS,
    )
    icon = Image.open(png_path).convert("RGB")
    icon.save(png_path)
    return icon


def silhouette_mask(icon):
    background = Image.new("RGB", icon.size, icon.getpixel(BACKGROUND_SAMPLE))
    thresholded = [
        channel.point(lambda v: 255 if v > SILHOUETTE_DELTA else 0)
        for channel in ImageChops.difference(icon, background).split()
    ]
    mask = thresholded[0]
    for channel in thresholded[1:]:
        mask = ImageChops.lighter(mask, channel)
    return mask


def build_adaptive(icon, png_path):
    mask = silhouette_mask(icon)
    bbox = mask.getbbox()
    crop = icon.crop(bbox)
    alpha = mask.crop(bbox)
    target = round(CANVAS * ADAPTIVE_FIT)
    scale = target / max(crop.size)
    size = (round(crop.width * scale), round(crop.height * scale))
    foreground = crop.resize(size, LANCZOS)
    foreground.putalpha(alpha.resize(size, LANCZOS))
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.paste(foreground, ((CANVAS - size[0]) // 2, (CANVAS - size[1]) // 2), foreground)
    canvas.save(png_path)
    return canvas


def write_android_icons(icon, adaptive, res_dir, written):
    for density, launcher_px, foreground_px in ANDROID_DENSITIES:
        launcher_path = res_dir / f"mipmap-{density}" / "ic_launcher.png"
        icon.resize((launcher_px, launcher_px), LANCZOS).save(launcher_path)
        written.append(launcher_path)
        foreground_path = res_dir / f"mipmap-{density}" / "ic_launcher_foreground.png"
        adaptive.resize((foreground_px, foreground_px), LANCZOS).save(foreground_path)
        written.append(foreground_path)


def write_ios_icons(icon, asset_dir, written):
    entries = json.loads((asset_dir / "Contents.json").read_text())["images"]
    seen = set()
    for entry in entries:
        if entry["filename"] in seen:
            continue
        seen.add(entry["filename"])
        width, _ = entry["size"].split("x")
        px = round(float(width) * int(entry["scale"].rstrip("x")))
        icon_path = asset_dir / entry["filename"]
        icon.resize((px, px), LANCZOS).save(icon_path)
        written.append(icon_path)


def main():
    default_out = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description="Regenerate Shrooom launcher icons from the SVG source.")
    parser.add_argument("--svg", type=Path, default=None, help="source SVG (default: <out>/assets/branding/app-icon.svg)")
    parser.add_argument("--out", type=Path, default=default_out, help="Flutter app directory (default: repo app/)")
    args = parser.parse_args()
    svg_path = args.svg or args.out / "assets/branding/app-icon.svg"

    written = []
    icon_path = args.out / "assets/branding/app-icon.png"
    icon = rasterize_source(svg_path, icon_path)
    written.append(icon_path)

    adaptive_path = args.out / "assets/branding/app-icon-adaptive.png"
    adaptive = build_adaptive(icon, adaptive_path)
    written.append(adaptive_path)

    write_android_icons(icon, adaptive, args.out / "android/app/src/main/res", written)
    write_ios_icons(icon, args.out / "ios/Runner/Assets.xcassets/AppIcon.appiconset", written)

    print(f"Source: {svg_path}")
    for path in written:
        print(f"  wrote {path.relative_to(args.out)}")
    print(f"{len(written)} icon files regenerated.")


if __name__ == "__main__":
    main()

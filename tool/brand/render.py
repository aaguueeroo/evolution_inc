#!/usr/bin/env python3
"""Renders every icon and launch image from the masters in docs/design/brand/.

    python3 tool/brand/render.py

Needs Chrome or Chromium (set CHROME to its path if it isn't found) and
Pillow. What goes where: docs/features/shell/app-icon-and-splash.md.
Never edit the PNGs: change the master and run this again. The same version of
Chrome gives the same pixels.
"""

import io
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, PngImagePlugin

ROOT = Path(__file__).resolve().parents[2]
BRAND = ROOT / 'docs/design/brand'
XCASSETS = ROOT / 'ios/Runner/Assets.xcassets'
RES = ROOT / 'android/app/src/main/res'
ASSETS = ROOT / 'assets/brand'

# Android's pixels per dp.
DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}

# Points and scales of the iOS app icon.
IOS_ICONS = {'20x20': (1, 2, 3), '29x29': (1, 2, 3), '40x40': (1, 2, 3), '60x60': (2, 3), '76x76': (1, 2),
             '83.5x83.5': (2,), '1024x1024': (1,)}

LAUNCH_MARK = 128  # pt and dp
SPLASH_ICON = 288  # dp: what Android 12 gives a splash icon with no background

# Larger than any image: Chrome's own smallest window would cut the small ones.
WINDOW = 1200


def chrome():
    names = ('google-chrome', 'chromium', 'chromium-browser', 'chrome',
             '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
    found = os.environ.get('CHROME') or next((p for p in map(shutil.which, names) if p), None)
    if not found:
        raise SystemExit('Chrome not found: set CHROME to its path')
    return found


def render(master, size, *, art=None, radius=0.0):
    """`master` as an RGBA image of `size` pixels: the art, `art` pixels wide,
    in the middle, with corners of `radius` (a share of the side)."""
    art = art or size
    margin = (size - art) / 2
    html = f'''<!doctype html><body style="margin:0"><img src="{(BRAND / master).as_uri()}" style="display:block;
        margin:{margin}px;width:{art}px;height:{art}px;border-radius:{art * radius}px">'''
    with tempfile.TemporaryDirectory() as tmp:
        page, shot = Path(tmp, 'page.html'), Path(tmp, 'shot.png')
        page.write_text(html)
        subprocess.run([chrome(), '--headless', '--no-sandbox', '--disable-gpu', '--hide-scrollbars',
                        '--disable-background-networking', '--disable-component-update',
                        '--allow-file-access-from-files', '--force-device-scale-factor=1', '--force-color-profile=srgb',
                        '--default-background-color=00000000', f'--user-data-dir={tmp}/profile',
                        f'--window-size={WINDOW},{WINDOW}', f'--screenshot={shot}', page.as_uri()],
                       check=True, capture_output=True, timeout=60)
        return Image.open(io.BytesIO(shot.read_bytes())).convert('RGBA').crop((0, 0, size, size))


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    srgb = PngImagePlugin.PngInfo()
    srgb.add(b'sRGB', b'\0')
    image.save(path, optimize=True, pnginfo=srgb)
    print(f'{path.relative_to(ROOT)}  {image.width}  {image.mode}')


def main():
    for points, scales in IOS_ICONS.items():
        for scale in scales:
            size = round(float(points.split('x')[0]) * scale)
            # Without alpha: App Store Connect refuses an icon that has it.
            save(render('icon.svg', size).convert('RGB'), XCASSETS / f'AppIcon.appiconset/Icon-App-{points}@{scale}x.png')

    for scale in (1, 2, 3):
        mark = render('launch-mark.svg', LAUNCH_MARK * scale)
        save(mark, XCASSETS / f'LaunchImage.imageset/LaunchImage{"" if scale == 1 else f"@{scale}x"}.png')
        # Flutter draws the same mark over the first Title.
        save(mark, ASSETS / ('' if scale == 1 else f'{scale}.0x') / 'launch_mark.png')

    for density, scale in DENSITIES.items():
        mipmap, drawable = RES / f'mipmap-{density}', RES / f'drawable-{density}'
        layer, mark = round(108 * scale), round(LAUNCH_MARK * scale)
        save(render('icon-foreground.svg', layer), mipmap / 'ic_launcher_foreground.png')
        save(render('icon-monochrome.svg', layer), mipmap / 'ic_launcher_monochrome.png')
        save(render('icon.svg', round(48 * scale), radius=0.22), mipmap / 'ic_launcher.png')
        save(render('launch-mark.svg', mark), drawable / 'launch_mark.png')
        save(render('launch-mark.svg', round(SPLASH_ICON * scale), art=mark), drawable / 'splash_icon.png')


if __name__ == '__main__':
    main()

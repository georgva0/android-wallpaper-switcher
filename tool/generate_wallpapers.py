#!/usr/bin/env python3
"""Generates the placeholder wallpapers that ship in assets/wallpapers/.

Run `python3 tool/generate_wallpapers.py` to (re)generate them. Replace the
output files with real artwork whenever you like - the app discovers whatever
images live in assets/wallpapers/ at build time.
"""

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

WIDTH, HEIGHT = 1080, 2340
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "wallpapers")


def vertical_gradient(top, bottom):
    img = Image.new("RGB", (1, HEIGHT))
    px = img.load()
    for y in range(HEIGHT):
        t = y / (HEIGHT - 1)
        px[0, y] = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
    return img.resize((WIDTH, HEIGHT), Image.BILINEAR)


def glow(img, center, radius, color, strength=120):
    layer = Image.new("RGB", img.size, (0, 0, 0))
    draw = ImageDraw.Draw(layer)
    x, y = center
    for i in range(14, 0, -1):
        r = radius * i / 14
        alpha = int(strength * (1 - i / 15) ** 1.6)
        draw.ellipse(
            [x - r, y - r * 0.9, x + r, y + r * 0.9],
            fill=tuple(int(c * alpha / 255) for c in color),
        )
    layer = layer.filter(ImageFilter.GaussianBlur(radius / 5))
    return Image.blend(img, Image.blend(img, layer, 1.0), 0.55)


def shift_hue(img, degrees, saturation=1.0):
    """Rotates hues; enough to make each variant of a scene feel distinct."""
    if degrees == 0 and saturation == 1.0:
        return img
    hue, sat, value = img.convert("HSV").split()
    delta = int(round(degrees / 360.0 * 256)) % 256
    hue = hue.point(lambda p: (p + delta) % 256)
    if saturation != 1.0:
        sat = sat.point(lambda p: min(255, int(p * saturation)))
    return Image.merge("HSV", (hue, sat, value)).convert("RGB")


def sunset():
    img = vertical_gradient((28, 24, 68), (247, 132, 82))
    img = glow(img, (WIDTH * 0.62, HEIGHT * 0.30), 520, (255, 214, 150), 150)
    draw = ImageDraw.Draw(img, "RGBA")
    # layered mountain ridges
    ridges = [
        (0.62, (44, 30, 62, 255)),
        (0.70, (30, 20, 46, 255)),
        (0.78, (18, 12, 30, 255)),
    ]
    for base, color in ridges:
        pts = [(0, HEIGHT)]
        y0 = HEIGHT * base
        for x in range(0, WIDTH + 40, 40):
            y = y0 - 90 * math.sin(x / 260.0 + base * 9) - 45 * math.sin(x / 90.0)
            pts.append((x, y))
        pts.append((WIDTH, HEIGHT))
        draw.polygon(pts, fill=color)
    return img


def night_sky():
    img = vertical_gradient((6, 10, 32), (22, 46, 74))
    img = glow(img, (WIDTH * 0.5, HEIGHT * 0.18), 380, (150, 190, 255), 90)
    draw = ImageDraw.Draw(img, "RGBA")
    rnd = random.Random(7)
    for _ in range(520):
        x, y = rnd.uniform(0, WIDTH), rnd.uniform(0, HEIGHT * 0.75)
        r = rnd.choice([1, 1, 1, 2, 2, 3])
        a = rnd.randint(90, 235)
        draw.ellipse([x, y, x + r, y + r], fill=(255, 255, 255, a))
    # crescent moon
    draw.ellipse([WIDTH * 0.68, HEIGHT * 0.12, WIDTH * 0.86, HEIGHT * 0.12 + WIDTH * 0.18],
                 fill=(250, 246, 225, 255))
    draw.ellipse([WIDTH * 0.72, HEIGHT * 0.105, WIDTH * 0.90, HEIGHT * 0.105 + WIDTH * 0.18],
                 fill=(8, 12, 34, 255))
    return img


def forest():
    img = vertical_gradient((14, 34, 32), (96, 150, 120))
    img = glow(img, (WIDTH * 0.3, HEIGHT * 0.22), 460, (170, 235, 170), 80)
    draw = ImageDraw.Draw(img, "RGBA")
    rnd = random.Random(11)
    for layer, alpha in ((0.55, 120), (0.68, 190), (0.84, 255)):
        for i in range(26):
            x = rnd.uniform(-60, WIDTH + 60)
            h = HEIGHT * rnd.uniform(0.18, 0.34)
            w = h * rnd.uniform(0.20, 0.30)
            base = HEIGHT * layer + rnd.uniform(-40, 40)
            draw.polygon(
                [(x, base), (x - w, base), (x - w * 0.5, base - h * 0.55),
                 (x, base - h), (x + w * 0.5, base - h * 0.55), (x + w, base)],
                fill=(8, 22, 18, alpha),
            )
    return img


def ocean():
    img = vertical_gradient((10, 26, 48), (58, 132, 168))
    img = glow(img, (WIDTH * 0.5, HEIGHT * 0.08), 420, (200, 235, 255), 110)
    draw = ImageDraw.Draw(img, "RGBA")
    for i in range(30):
        t = i / 29
        y = HEIGHT * (0.42 + 0.58 * t ** 1.7)
        amp = 10 + 42 * t
        pts = [(x, y + amp * math.sin(x / (150 - 90 * t) + i * 0.7))
               for x in range(0, WIDTH + 20, 20)]
        draw.line(pts, fill=(230, 245, 255, int(40 + 120 * t)), width=max(1, int(6 * t)))
    return img


def aurora():
    img = vertical_gradient((4, 8, 18), (16, 30, 44))
    draw = ImageDraw.Draw(img, "RGBA")
    for k, color in enumerate([(80, 255, 190), (110, 150, 255), (200, 120, 255)]):
        band = Image.new("RGB", img.size, (0, 0, 0))
        bd = ImageDraw.Draw(band)
        pts_top, pts_bottom = [], []
        for x in range(0, WIDTH + 20, 20):
            y = HEIGHT * (0.16 + 0.06 * k) + 120 * math.sin(x / 300.0 + k)
            pts_top.append((x, y))
            pts_bottom.append((x, y + 320 + 90 * math.sin(x / 210.0 + k * 2)))
        bd.polygon(pts_top + pts_bottom[::-1], fill=tuple(c // 3 for c in color))
        band = band.filter(ImageFilter.GaussianBlur(70))
        img = Image.blend(img, Image.blend(img, band, 0.9), 0.7)
    draw = ImageDraw.Draw(img, "RGBA")
    rnd = random.Random(3)
    for _ in range(300):
        x, y = rnd.uniform(0, WIDTH), rnd.uniform(0, HEIGHT)
        r = rnd.choice([1, 1, 2])
        draw.ellipse([x, y, x + r, y + r], fill=(255, 255, 255, rnd.randint(60, 180)))
    return img


def minimal_dunes():
    img = vertical_gradient((250, 214, 180), (232, 158, 130))
    draw = ImageDraw.Draw(img, "RGBA")
    for i, (base, color) in enumerate([(0.62, (196, 118, 96, 255)),
                                       (0.74, (150, 78, 72, 255)),
                                       (0.88, (96, 46, 56, 255))]):
        pts = [(0, HEIGHT)]
        for x in range(0, WIDTH + 30, 30):
            y = HEIGHT * base + 120 * math.sin(x / 340.0 + i * 1.9)
            pts.append((x, y))
        pts.append((WIDTH, HEIGHT))
        draw.polygon(pts, fill=color)
    img = glow(img, (WIDTH * 0.24, HEIGHT * 0.20), 300, (255, 250, 235), 130)
    return img


SCENES = [
    ("sunset", sunset),
    ("night-sky", night_sky),
    ("forest", forest),
    ("ocean", ocean),
    ("aurora", aurora),
    ("dunes", minimal_dunes),
]

# Seven looks per scene, so the app gets 35 wallpapers in total. Variants are
# named by number rather than by colour, since the same hue rotation lands on a
# different palette for each scene.
VARIANTS = [
    (0, 1.0),
    (32, 1.06),
    (-32, 1.06),
    (78, 1.10),
    (140, 1.10),
    (210, 1.08),
    (255, 1.12),
]

# The gallery shows six at a time; keep in sync with lib/src/home_page.dart.
PER_PAGE = 6


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in os.listdir(OUT_DIR):
        if name.lower().endswith((".jpg", ".jpeg", ".png")):
            os.remove(os.path.join(OUT_DIR, name))

    index = 1
    for scene_name, scene in SCENES:
        base = scene()
        for number, (hue, saturation) in enumerate(VARIANTS, start=1):
            img = shift_hue(base, hue, saturation).filter(
                ImageFilter.GaussianBlur(0.4)
            )
            stem = scene_name if number == 1 else f"{scene_name}-{number}"
            path = os.path.abspath(os.path.join(OUT_DIR, f"{index:02d}-{stem}.jpg"))
            img.save(path, "JPEG", quality=86, optimize=True)
            print(f"wrote {os.path.basename(path)} ({os.path.getsize(path) // 1024} KB)")
            index += 1

    print(f"\n{index - 1} wallpapers, {PER_PAGE} per page in the app")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""make-wallpaper.py OUT.png [WIDTH HEIGHT]
A plain starter wallpaper: a deep navy sky with a warm glow on the horizon.
install.sh makes it when no wallpapers were given, so the island has colours to take from."""
import math, sys
from PIL import Image, ImageFilter

out = sys.argv[1]
W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (2560, 1600)
w, h = 320, 200                                   # drawn small, then scaled up smooth
top, mid, glow = (12, 18, 30), (24, 38, 56), (240, 173, 127)
img = Image.new("RGB", (w, h)); px = img.load()
for y in range(h):
    t = y / (h - 1)
    for x in range(w):
        sky = tuple(a + (b - a) * t ** 1.4 for a, b in zip(top, mid))
        dx, dy = (x - w * .5) / w, (y - h * .68) / h
        g = math.exp(-(dx * dx * 6 + dy * dy * 60)) * .85     # flat, wide glow on the horizon
        below = 1 if y > h * .68 else 0                       # the ground is darker than the sky
        c = [s + (gl - s) * g for s, gl in zip(sky, glow)]
        if below: c = [v * (.55 + .45 * math.exp(-(y - h * .68) / (h * .05))) for v in c]
        px[x, y] = tuple(int(v) for v in c)
img = img.filter(ImageFilter.GaussianBlur(1.2)).resize((W, H), Image.BICUBIC)
noise = Image.effect_noise((W, H), 6).convert("RGB")
img = Image.blend(img, noise, .02)
img.save(out, optimize=True)
print(out)

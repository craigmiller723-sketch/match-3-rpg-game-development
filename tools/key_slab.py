#!/usr/bin/env python3
"""Key the green-screen stone slab into a transparent button texture.

Border flood-fill from the green (same approach as the gem sheets):
everything reachable from the image edge that is 'green enough' becomes
transparent; a slight alpha feather softens the cut. Output is cropped
to the slab and resized to 636x222 (~6x the 106x37 spell button, same
aspect, so the stylebox can stretch it whole without 9-slice fuss).
"""
import sys
from collections import deque

from PIL import Image, ImageFilter

SRC = sys.argv[1]
DST = sys.argv[2]


def is_green(px):
    r, g, b = px[0], px[1], px[2]
    return g > 120 and g > r + 40 and g > b + 40


def main():
    img = Image.open(SRC).convert("RGB")
    w, h = img.size
    px = img.load()
    keyed = bytearray(w * h)  # 1 = reached from border AND green
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0))
        q.append((x, h - 1))
    for y in range(h):
        q.append((0, y))
        q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        if not is_green(px[x, y]):
            continue
        keyed[i] = 1
        if x > 0:
            q.append((x - 1, y))
        if x < w - 1:
            q.append((x + 1, y))
        if y > 0:
            q.append((x, y - 1))
        if y < h - 1:
            q.append((x, y + 1))
    alpha = Image.new("L", (w, h), 255)
    ap = alpha.load()
    for y in range(h):
        base = y * w
        for x in range(w):
            if keyed[base + x]:
                ap[x, y] = 0
    alpha = alpha.filter(ImageFilter.GaussianBlur(1.2))
    out = img.convert("RGBA")
    out.putalpha(alpha)
    out = out.crop(alpha.getbbox())
    out = out.resize((636, 222), Image.LANCZOS)
    out.save(DST)
    print("saved", DST, out.size)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Split the gems sheet into 7 gems, key out the white background
(border flood-fill, edge feather), and build a game-size preview:
a labelled large row + an 8x8 board mock at the real 58px cell size.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from collections import deque
import os, random

SRC = os.path.expanduser("~/workspace/everwood-singing-stones-game/art-src/media-generation-relics-sheet-v1-0-5137a8a9-646e-4b34-ae14-d9339725b1ce.webp")
OUT_DIR = os.path.expanduser("~/workspace/everwood-singing-stones-game/art-src/relics_keyed")
NAMES = ["ember", "leaf", "rune", "dawn", "shadow", "shatter"]
os.makedirs(OUT_DIR, exist_ok=True)

img = Image.open(SRC).convert("RGB")
a = np.asarray(img).astype(np.int16)
dark = (a.sum(axis=2) < 745)  # not near-white (strict, so faint glows don't bridge gems)

# Column clusters -> gem bounding boxes (middle band only: the sheet's soft
# drop shadows would otherwise bridge neighbouring gems)
band = dark[int(dark.shape[0] * 0.30):int(dark.shape[0] * 0.68), :]
cols = band.any(axis=0)
clusters = []
start = None
gap = 0
for x, v in enumerate(cols):
    if v:
        if start is None:
            start = x
        gap = 0
    elif start is not None:
        gap += 1
        if gap > 12:
            if x - gap - start > 40:
                clusters.append((start, x - gap))
            start = None
            gap = 0
if start is not None:
    clusters.append((start, len(cols)))
# Two gems touch in the sheet (crescent tip meets the cracked orb): split any
# over-wide cluster at its sparsest central column.
col_density = dark.sum(axis=0)
fixed = []
for (x0, x1) in clusters:
    parts = [(x0, x1)]
    while any(b - a > 640 for a, b in parts):
        for i, (a, b) in enumerate(parts):
            if b - a > 640:
                lo = a + int((b - a) * 0.3)
                hi = a + int((b - a) * 0.7)
                sx = lo + int(np.argmin(col_density[lo:hi]))
                parts[i:i + 1] = [(a, sx), (sx, b)]
                break
    fixed.extend(parts)
clusters = fixed
print("clusters:", len(clusters))
assert len(clusters) == 6, clusters

def key_crop(box_img):
    """Border flood-fill near-white -> alpha 0, with 1px feather via distance."""
    rgb = np.asarray(box_img).astype(np.int16)
    h, w, _ = rgb.shape
    near_white = rgb.sum(axis=2) > 720
    seen = np.zeros((h, w), dtype=bool)
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near_white[y, x] and not seen[y, x]:
                seen[y, x] = True
                dq.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near_white[y, x] and not seen[y, x]:
                seen[y, x] = True
                dq.append((y, x))
    while dq:
        y, x = dq.popleft()
        for ny, nx in ((y-1, x), (y+1, x), (y, x-1), (y, x+1)):
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and near_white[ny, nx]:
                seen[ny, nx] = True
                dq.append((ny, nx))
    alpha = np.where(seen, 0, 255).astype(np.uint8)
    # Feather: pixels adjacent to transparency get partial alpha by brightness
    edge = np.zeros((h, w), dtype=bool)
    edge[1:, :] |= seen[:-1, :]
    edge[:-1, :] |= seen[1:, :]
    edge[:, 1:] |= seen[:, :-1]
    edge[:, :-1] |= seen[:, 1:]
    rim = edge & ~seen
    bright = rgb.sum(axis=2)[rim] / 765.0
    alpha[rim] = (255 * (1.0 - np.clip((bright - 0.72) / 0.28, 0, 1) * 0.85)).astype(np.uint8)
    out = np.dstack([np.asarray(box_img), alpha])
    return Image.fromarray(out, "RGBA")

gems = []
for (x0, x1), name in zip(clusters, NAMES):
    sub = dark[:, x0:x1]
    rows = sub.any(axis=1)
    ys = np.where(rows)[0]
    y0, y1 = ys.min(), ys.max()
    pad = 6
    crop = img.crop((max(0, x0 - pad), max(0, y0 - pad), min(img.width, x1 + pad), min(img.height, y1 + pad)))
    keyed = key_crop(crop)
    # Trim fully transparent margins, then pad to square
    bbox = keyed.getbbox()
    keyed = keyed.crop(bbox)
    side = max(keyed.size) + 16
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(keyed, ((side - keyed.width) // 2, (side - keyed.height) // 2), keyed)
    path = os.path.join(OUT_DIR, f"relic_{name}.png")
    sq.save(path)
    gems.append(sq)
    print("saved", name, sq.size)


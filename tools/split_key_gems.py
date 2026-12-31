#!/usr/bin/env python3
"""Split the gems sheet into 7 gems, key out the white background
(border flood-fill, edge feather), and build a game-size preview:
a labelled large row + an 8x8 board mock at the real 58px cell size.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from collections import deque
import os, random

SRC = os.path.expanduser("~/workspace/everwood-singing-stones-game/art-src/media-generation-gems-sheet-v1-0-f6138f8b-079f-495d-97e0-316443d2f9d8.webp")
OUT_DIR = os.path.expanduser("~/workspace/everwood-singing-stones-game/art-src/gems_keyed")
NAMES = ["ember", "leaf", "rune", "dawn", "shadow", "shatter", "singing"]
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
    while any(b - a > 520 for a, b in parts):
        for i, (a, b) in enumerate(parts):
            if b - a > 520:
                lo = a + int((b - a) * 0.3)
                hi = a + int((b - a) * 0.7)
                sx = lo + int(np.argmin(col_density[lo:hi]))
                parts[i:i + 1] = [(a, sx), (sx, b)]
                break
    fixed.extend(parts)
clusters = fixed
print("clusters:", len(clusters))
assert len(clusters) == 7, clusters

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
    path = os.path.join(OUT_DIR, f"gem_{name}.png")
    sq.save(path)
    gems.append(sq)
    print("saved", name, sq.size)

# ---------- Preview sheet ----------
CELL = 58
BOARD_BG = (23, 18, 29, 255)
CELL_BG = [(90, 31, 26), (31, 64, 35), (29, 51, 85), (87, 74, 23), (58, 33, 77), (43, 43, 48), (85, 85, 95)]
random.seed(42)
weights = [17, 17, 17, 17, 16, 13, 3]

def pick():
    r = random.randint(0, 99)
    acc = 0
    for i, wgt in enumerate(weights):
        acc += wgt
        if r < acc:
            return i
    return 0

board_px = CELL * 8 + 9 * 4
top_h = 200
W = max(board_px, 7 * 132)
H = top_h + board_px + 70
sheet = Image.new("RGBA", (W, H), (16, 12, 20, 255))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
    small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
except Exception:
    font = ImageFont.load_default()
    small = font
labels = ["EMBER\nSerra", "LEAF\nThal", "RUNE\nEdwin", "DAWN\nPell", "SHADOW\nBram", "SHATTER\ndamage", "SINGING\nwild"]
for i, g in enumerate(gems):
    gx = 10 + i * 132
    big = g.resize((116, 116), Image.LANCZOS)
    sheet.paste(big, (gx, 8), big)
    for j, line in enumerate(labels[i].split("\n")):
        d.text((gx + 58, 130 + j * 22), line, fill=(235, 228, 245, 255), font=font if j == 0 else small, anchor="ma")
# Board mock at true game size
ox = (W - board_px) // 2
oy = top_h
d.rectangle([ox - 6, oy - 6, ox + board_px + 6, oy + board_px + 6], fill=(10, 8, 13, 255))
for y in range(8):
    for x in range(8):
        t = pick()
        cx = ox + 4 + x * (CELL + 4)
        cy = oy + 4 + y * (CELL + 4)
        d.rounded_rectangle([cx, cy, cx + CELL, cy + CELL], radius=8, fill=CELL_BG[t] + (255,))
        g = gems[t].resize((CELL - 6, CELL - 6), Image.LANCZOS)
        sheet.paste(g, (cx + 3, cy + 3), g)
d.text((W // 2, H - 44), "Board mock at true game size (58 px cells) — how the set reads in play", fill=(200, 190, 215, 255), font=small, anchor="ma")
out_path = os.path.expanduser("~/workspace/everwood-singing-stones-game/art-src/gem_preview_v1.png")
sheet.save(out_path)
print("preview:", out_path, sheet.size)

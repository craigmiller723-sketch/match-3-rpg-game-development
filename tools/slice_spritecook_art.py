#!/usr/bin/env python3
"""Slice the SpriteCook-generated sheets (Dec 2026 art rebuild) into the
files main.gd loads.

Every sheet was generated on a flat magenta (#FF00FF) ground, so the cut is
purely colour-based:
  * gem / relic sheets: connected non-magenta blobs -> keyed, despilled,
    centred on a 256x256 transparent canvas.
  * panel sheets (portraits, 2x2 scene grids): runs of mostly-non-magenta
    columns/rows -> rectangles, inset a few px to drop any pink fringe.

Usage: python3 tools/slice_spritecook_art.py <art-src dir> <project dir>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

SRC = sys.argv[1]
PROJ = sys.argv[2]
ART = os.path.join(PROJ, "art")


def magenta_mask(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90)


def runs(flags, min_len):
    out, start = [], None
    for i, v in enumerate(list(flags) + [False]):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start >= min_len:
                out.append((start, i))
            start = None
    return out


def panels(path, cols, rows):
    img = Image.open(path).convert("RGB")
    a = np.asarray(img)
    content = ~magenta_mask(a)
    xs = runs(content.mean(axis=0) > 0.35, 80)
    ys = runs(content.mean(axis=1) > 0.35, 80)
    if len(xs) != cols or len(ys) != rows:
        # 2x2 grids: split each half on its own (gutters can wander).
        xs = runs(content[: a.shape[0] // 2].mean(axis=0) > 0.35, 80) if len(xs) != cols else xs
    assert len(xs) == cols and len(ys) == rows, (path, xs, ys)
    out = []
    for (y0, y1) in ys:
        for (x0, x1) in xs:
            inset = 6
            out.append(img.crop((x0 + inset, y0 + inset, x1 - inset, y1 - inset)))
    return out


def cover(img, w, h):
    """Centre-crop to w:h then resize (KEEP_ASPECT_COVERED, baked)."""
    sw, sh = img.size
    target = w / h
    if sw / sh > target:
        nw = int(sh * target)
        img = img.crop(((sw - nw) // 2, 0, (sw - nw) // 2 + nw, sh))
    else:
        nh = int(sw / target)
        img = img.crop((0, 0, sw, nh))  # keep the top (heads)
    return img.resize((w, h), Image.LANCZOS)


def blobs(path, expect):
    img = Image.open(path).convert("RGB")
    a = np.asarray(img)
    mask = magenta_mask(a)
    content = ~mask
    xs = runs(content.any(axis=0), 30)
    assert len(xs) == expect, (path, xs)
    # Soft alpha: distance from pure magenta, then a 1px feather.
    r, g, b = [a[..., i].astype(float) for i in range(3)]
    dist = np.sqrt((r - 255) ** 2 + (g - 0) ** 2 * 1.6 + (b - 255) ** 2)
    alpha = np.clip((dist - 60) / 90.0, 0, 1)
    # Despill: pull magenta tint out of edge pixels.
    spill = np.clip(np.minimum(r, b) - g, 0, None) * (1 - alpha)
    rr, bb = np.clip(r - spill, 0, 255), np.clip(b - spill, 0, 255)
    rgba = np.dstack([rr, g, bb, alpha * 255]).astype(np.uint8)
    keyed = Image.fromarray(rgba, "RGBA")
    al = keyed.getchannel("A").filter(ImageFilter.GaussianBlur(0.8))
    keyed.putalpha(al)
    out = []
    for (x0, x1) in xs:
        col = content[:, x0:x1].any(axis=1)
        (y0, y1), = [max(runs(col, 30), key=lambda t: t[1] - t[0])]
        piece = keyed.crop((x0, y0, x1, y1))
        side = int(max(piece.size) * 1.08)
        canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        canvas.paste(piece, ((side - piece.size[0]) // 2, (side - piece.size[1]) // 2))
        out.append(canvas.resize((256, 256), Image.LANCZOS))
    return out


def stone_tablet(path):
    """Purple-grey mottled stone slab, 636x222 (the v1.5 tablet's size)."""
    w, h = 636, 222
    rng = np.random.default_rng(7)
    base = np.zeros((h, w, 3))
    for scale, amp in [(4, 28), (12, 16), (40, 8)]:
        n = rng.random((h // scale + 2, w // scale + 2))
        n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
        base += (n[..., None] - 0.5) * amp
    face = np.array([118, 110, 122]) + base
    speck = rng.random((h, w)) > 0.985
    face[speck] -= 40
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]).astype(float)
    face *= (0.62 + 0.38 * np.clip(edge / 14.0, 0, 1))[..., None]
    alpha = np.where(edge >= 0, 255, 0)
    # Rounded corners.
    r = 26
    for cx, cy in [(r, r), (w - 1 - r, r), (r, h - 1 - r), (w - 1 - r, h - 1 - r)]:
        corner = ((xx < r) if cx == r else (xx > w - 1 - r)) & ((yy < r) if cy == r else (yy > h - 1 - r))
        alpha = np.where(corner & (np.hypot(xx - cx, yy - cy) > r), 0, alpha)
    rgba = np.dstack([np.clip(face, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(path)


def main():
    for d in ["gems", "portraits", "ui", "audio"]:
        os.makedirs(os.path.join(ART, d), exist_ok=True)
    gems = blobs(os.path.join(SRC, "gems_sheet.png"), 7)
    for name, im in zip(["ember", "leaf", "rune", "dawn", "shadow", "shatter", "singing"], gems):
        im.save(os.path.join(ART, "gems", f"gem_{name}.png"))
    relics = blobs(os.path.join(SRC, "relics_sheet.png"), 6)
    for name, im in zip(["ember", "leaf", "rune", "dawn", "shadow", "shatter"], relics):
        im.save(os.path.join(ART, "gems", f"relic_{name}.png"))
    tall = panels(os.path.join(SRC, "heroes_a.png"), 3, 1) + panels(os.path.join(SRC, "heroes_b.png"), 3, 1)
    for name, im in zip(["serra", "thal", "edwin", "pell", "bram", "armour"], tall):
        cover(im, 462, 866).save(os.path.join(ART, "portraits", f"portrait_{name}.png"))
    wide = (panels(os.path.join(SRC, "scenes_a.png"), 2, 2) + panels(os.path.join(SRC, "scenes_b.png"), 2, 2)
            + panels(os.path.join(SRC, "scenes_c.png"), 2, 2) + panels(os.path.join(SRC, "scenes_d.png"), 2, 2))
    names = ["wolves", "rats", "bats", "armour", "porter", "warden", "hounds", "custodian",
             "door", "ward", "choir", "terminus",
             "wisps", "outrider", "wayfarer", "hold"]  # scenes_d: Chapter 4 (v4.3)
    for name, im in zip(names, wide):
        cover(im, 990, 660).save(os.path.join(ART, "portraits", f"portrait_{name}_wide.png"))
    Image.open(os.path.join(SRC, "backdrop_src.png")).convert("RGB").resize((1920, 1080), Image.LANCZOS).save(
        os.path.join(ART, "backdrop.jpg"), quality=90)
    stone_tablet(os.path.join(ART, "ui", "stone_tablet.png"))
    print("sliced:", len(gems), "gems,", len(relics), "relics,", len(tall), "tall,", len(wide), "wide")


if __name__ == "__main__":
    main()

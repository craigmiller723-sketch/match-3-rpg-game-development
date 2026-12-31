#!/usr/bin/env python3
"""Cut the v4.7 fantasy UI sheets (SpriteCook, gpt-image-2) into the 9-slice
textures and backdrops main.gd loads.

  python3 tools/slice_ui_art.py <art-src/spritecook dir> <project dir>

ui_frames.png (flat magenta ground) holds four pieces: a walnut-and-gold
card frame, a rune-stone board frame, a bronze button plate and a carved
title banner. Each is rebuilt as a compact 9-slice texture: its four real
corners plus a short clean run of edge (so mid-edge ornaments never get
smeared by stretching), keyed to alpha and scaled to on-screen size. The
9-slice margins are printed and must match NINE in main.gd.

backgrounds.png holds four chapter backdrops (2x2) -> art/ui/bg_ch1..4.jpg.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance

SRC = sys.argv[1]
PROJ = sys.argv[2]
UI = os.path.join(PROJ, "art", "ui")

# Piece boxes in ui_frames.png (measured: bounding boxes of non-magenta).
BOXES = {"card": (170, 35, 805, 878), "board": (943, 44, 1791, 839),
         "button": (92, 925, 851, 1102), "banner": (898, 899, 1958, 1112)}
# Per piece: corner w/h (source px), clean edge sample x-range and y-range
# (source px within the piece), and the on-screen scale.
SPEC = {
    "card":   {"cx": 176, "cy": 176, "sx": (190, 238), "sy": (200, 248), "scale": 0.22},
    "board":  {"cx": 150, "cy": 150, "sx": (300, 420), "sy": (300, 420), "scale": 0.26},
    "button": {"cx": 104, "cy": 64, "sx": (300, 340), "sy": (80, 96), "scale": 0.23},
    "banner": {"cx": 180, "cy": 84, "sx": (390, 440), "sy": (100, 112), "scale": 0.21},
}


def key_magenta(im):
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # Soft key: distance from pure magenta -> alpha, then despill the fringe.
    mag = np.clip((np.minimum(r, b) - g - 60) / 80.0, 0, 1) * (np.abs(r - b) < 90)
    a[..., 3] = 255 * (1 - mag)
    spill = mag[..., None] > 0
    a[..., 0] = np.where(mag > 0, np.minimum(r, g + 40), r)
    a[..., 2] = np.where(mag > 0, np.minimum(b, g + 40), b)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def nine(piece, cx, cy, sx, sy):
    """Corners + one clean sample of each edge + centre -> compact 9-slice."""
    w, h = piece.size
    ex, ey = sx[1] - sx[0], sy[1] - sy[0]
    out = Image.new("RGBA", (2 * cx + ex, 2 * cy + ey), (0, 0, 0, 0))
    cols = [(0, cx), sx, (w - cx, w)]
    rows = [(0, cy), sy, (h - cy, h)]
    ox = 0
    for (x0, x1) in cols:
        oy = 0
        for (y0, y1) in rows:
            out.paste(piece.crop((x0, y0, x1, y1)), (ox, oy))
            oy += y1 - y0
        ox += x1 - x0
    return out


def main():
    os.makedirs(UI, exist_ok=True)
    sheet = key_magenta(Image.open(os.path.join(SRC, "ui_frames.png")))
    for name, box in BOXES.items():
        sp = SPEC[name]
        n = nine(sheet.crop(box), sp["cx"], sp["cy"], sp["sx"], sp["sy"])
        s = sp["scale"]
        n = n.resize((max(1, round(n.width * s)), max(1, round(n.height * s))), Image.LANCZOS)
        n.save(os.path.join(UI, f"frame_{name}.png"))
        print(f"frame_{name}.png {n.size} margins x={round(sp['cx'] * s)} y={round(sp['cy'] * s)}")
        if name == "button":
            # Gilded (powered / hover) and dull (disabled) variants.
            rgb, al = n.convert("RGB"), n.getchannel("A")
            lit = ImageEnhance.Brightness(ImageEnhance.Color(rgb).enhance(1.25)).enhance(1.35).convert("RGBA")
            lit.putalpha(al)
            lit.save(os.path.join(UI, "frame_button_lit.png"))
            dull = ImageEnhance.Brightness(ImageEnhance.Color(rgb).enhance(0.15)).enhance(0.75).convert("RGBA")
            dull.putalpha(al)
            dull.save(os.path.join(UI, "frame_button_dull.png"))
    bg = Image.open(os.path.join(SRC, "backgrounds.png")).convert("RGB")
    a = np.asarray(bg).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    notmag = ~((r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90))
    H, W = notmag.shape
    k = 0
    for (y0, y1) in [(0, H // 2), (H // 2, H)]:
        for (x0, x1) in [(0, W // 2), (W // 2, W)]:
            sub = notmag[y0:y1, x0:x1]
            ys = np.where(sub.mean(1) > 0.5)[0]
            xs = np.where(sub.mean(0) > 0.5)[0]
            crop = bg.crop((x0 + xs.min() + 6, y0 + ys.min() + 6, x0 + xs.max() - 6, y0 + ys.max() - 6))
            k += 1
            crop.resize((1280, 720), Image.LANCZOS).save(os.path.join(UI, f"bg_ch{k}.jpg"), quality=88)
    print("backgrounds:", k)


if __name__ == "__main__":
    main()

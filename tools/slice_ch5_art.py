#!/usr/bin/env python3
"""v4.22 Chapter 5 art (SpriteCook, gpt-image-2 low): cut the new sheets.

  python3 tools/slice_ch5_art.py art-src/spritecook .

scenes_e.png      2x2 wide paintings -> portrait_{moths,sentinel,fargate,farside}_wide.png
backgrounds_b.png 2x2 backdrops      -> bg_ch5.jpg (the bridge, panel 2)
map_ch5.png       16:9 map           -> map_ch5.jpg
charms_b.png      two icons          -> art/ui/charms/{bell,letter}.png (128x128)
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import slice_spritecook_art as S  # noqa: E402  (reads SRC/PROJ from argv)

SRC, PROJ = sys.argv[1], sys.argv[2]
ART = os.path.join(PROJ, "art")

wide = S.panels(os.path.join(SRC, "scenes_e.png"), 2, 2)
for name, im in zip(["moths", "sentinel", "fargate", "farside"], wide):
    S.cover(im, 990, 660).save(os.path.join(ART, "portraits", f"portrait_{name}_wide.png"))
bgs = S.panels(os.path.join(SRC, "backgrounds_b.png"), 2, 2)
S.cover(bgs[1], 1280, 720).save(os.path.join(ART, "ui", "bg_ch5.jpg"), quality=88)
Image.open(os.path.join(SRC, "map_ch5.png")).convert("RGB").resize((1280, 720), Image.LANCZOS).save(
    os.path.join(ART, "ui", "map_ch5.jpg"), quality=90)
icons = S.blobs(os.path.join(SRC, "charms_b.png"), 2)
for name, im in zip(["bell", "letter"], icons):
    im.resize((128, 128), Image.LANCZOS).save(os.path.join(ART, "ui", "charms", f"{name}.png"))
print("ch5 art: 4 wide, bg_ch5, map_ch5, 2 charms")

# The Chapter 5 paintings came out darker than the rest (mean luma ~25-30
# vs 36-52). Lift them with a gamma that reaches a target mean, so running
# this again is harmless. The animation strips (tools/pack_enemy_anims.py)
# get the same lift when present.
import numpy as np  # noqa: E402


def lift(path, target=40.0, jpg=False):
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(float) / 255.0
    lo, hi = 0.4, 1.0
    for _ in range(30):
        g = (lo + hi) / 2
        m = (np.power(a, g).mean(axis=2) * 255).mean()
        lo, hi = (lo, g) if m < target else (g, hi)
    if g > 0.98:
        return
    out = Image.fromarray((np.power(a, g) * 255).clip(0, 255).astype(np.uint8))
    out.save(path, quality=88) if jpg else out.save(path)
    print("lifted", os.path.basename(path), "gamma %.2f" % g)


for n in ["moths", "sentinel", "fargate"]:
    lift(os.path.join(ART, "portraits", f"portrait_{n}_wide.png"))
    for clip in ["idle", "attack"]:
        p = os.path.join(ART, "anim", f"enemy_{n}_{clip}.jpg")
        if os.path.exists(p):
            lift(p, jpg=True)

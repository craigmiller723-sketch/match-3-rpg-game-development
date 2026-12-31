#!/usr/bin/env python3
"""Pack a SpriteCook animation spritesheet (one row of N frames) into the
strip main.gd plays: frames centre-cropped to 3:2, scaled to 495x330
(1.5x the 330x220 enemy frame), saved as one JPEG row.

Usage: python3 tools/pack_enemy_anims.py <sheet.png> <out.jpg> [frames=12]
"""
import sys
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 12
FW, FH = 495, 330
sheet = Image.open(src).convert("RGB")
fw, fh = sheet.width // n, sheet.height
out = Image.new("RGB", (FW * n, FH))
for k in range(n):
    f = sheet.crop((k * fw, 0, (k + 1) * fw, fh))
    w = min(fw, int(fh * 1.5))
    h = int(w / 1.5)
    f = f.crop(((fw - w) // 2, (fh - h) // 2, (fw - w) // 2 + w, (fh - h) // 2 + h))
    out.paste(f.resize((FW, FH), Image.LANCZOS), (k * FW, 0))
out.save(dst, quality=88)
print(dst, out.size)

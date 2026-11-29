"""Takes the lettering off the owner's planet painting (owner, Nov 29: "fix and clean up" the planet map).

The board art has each continent's name in a dark box with an icon badge above it. Moved round the globe they read
as stickers - cut off at the edges, soft when scaled up, doubled by the map's markers. This paints them out
(OpenCV inpainting from the land round them) so the globe shows only painted land; the game's markers name every
continent. The boxes are listed by lat / lon (read off the painting with a 10-degree grid).

    python3 tools/planet/clean_art.py [art.jpgb] [out.png]   (default generated/veyra.jpgb -> generated/veyra_clean.png)
"""
import io
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))

# name boxes: (lat top, lat bottom, lon left, lon right) ; badges: (lat, lon, radius deg)
BOXES = [
    (54.4, 49.2, 6.0, 25.8),      # FROST SPIRE
    (37.4, 32.2, -39.2, -15.8),   # SHATTERED REEFS
    (33.8, 29.2, 35.9, 61.5),     # STORM ISLANDS
    (15.8, 11.2, -49.7, -26.4),   # CRYSTAL BADLANDS
    (11.1, 6.5, -10.4, 2.3),      # NEXUS CITY
    (4.6, 0.4, 18.2, 31.0),       # NEON CITY
    (8.1, 3.6, 45.2, 77.0),       # VERDANT FOREST
    (-5.3, -9.3, -50.3, -28.7),   # SCORCHED PLAINS
    (-16.7, -21.0, -8.6, 5.3),    # WASTELANDS
    (-25.2, -30.4, 41.7, 62.1),   # THALASSIA
    (-36.2, -41.5, -57.3, -32.8),  # EMBER PEAKS
    (-47.5, -53.2, 7.8, 39.2),    # SHROUDED SWAMPS
]
BADGES = [
    (59.5, 19.5, 5.6), (40.0, -29.5, 3.6), (36.2, 52.5, 4.4), (18.5, -41.0, 3.6), (13.8, -4.9, 3.2),
    (10.3, 59.0, 3.6), (-2.6, -38.9, 3.6), (-14.3, -2.0, 3.2), (-22.5, 49.0, 4.2), (-33.0, -41.2, 3.6),
    (-43.0, 19.7, 4.2),
]


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "generated/veyra.jpgb")
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "generated/veyra_clean.png")
    img = np.asarray(Image.open(io.BytesIO(open(src, "rb").read())).convert("RGB"))
    h, w, _ = img.shape
    mask = np.zeros((h, w), np.uint8)

    def px(lat, lon):
        return int((lon + 180.0) / 360.0 * w), int((90.0 - lat) / 180.0 * h)

    for top, bot, left, right in BOXES:
        x0, y0 = px(top, left)
        x1, y1 = px(bot, right)
        cv2.rectangle(mask, (x0, y0), (x1, y1), 255, -1)
    for lat, lon, r in BADGES:
        cx, cy = px(lat, lon)
        rr = int(r / 360.0 * w)
        cv2.circle(mask, (cx, cy), rr, 255, -1)
    # the whole box goes (the letters' soft glow reaches past them), filled from the land round it
    mask = cv2.dilate(mask, np.ones((7, 7), np.uint8))
    bgr = cv2.cvtColor(img, cv2.COLOR_RGB2BGR)
    fixed = cv2.inpaint(bgr, mask, 9, cv2.INPAINT_TELEA).astype(np.float32)
    # inpainting is smooth: each filled spot gets the painting's grain back, the fine detail of the land just above or
    # below it (never beside it, where the rest of the name would ghost in)
    detail = bgr.astype(np.float32) - cv2.GaussianBlur(bgr.astype(np.float32), (0, 0), 1.8)
    n, lab = cv2.connectedComponents(mask)
    for k in range(1, n):
        ys, xs = np.where(lab == k)
        y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
        bh = y1 - y0 + 1
        for dy in (-int(bh * 1.2), int(bh * 1.2), -int(bh * 2.2), int(bh * 2.2)):
            sy0, sy1 = y0 + dy, y1 + dy
            if sy0 < 0 or sy1 >= h or mask[sy0:sy1 + 1, x0:x1 + 1].any():
                continue
            m = cv2.GaussianBlur((lab[y0:y1 + 1, x0:x1 + 1] == k).astype(np.float32), (0, 0), 1.5)[..., None]
            fixed[y0:y1 + 1, x0:x1 + 1] += detail[sy0:sy1 + 1, x0:x1 + 1] * m
            break
    fixed = np.clip(fixed, 0, 255).astype(np.uint8)
    Image.fromarray(cv2.cvtColor(fixed, cv2.COLOR_BGR2RGB)).save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()

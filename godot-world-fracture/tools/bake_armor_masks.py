#!/usr/bin/env python3
"""Bakes the packed mask map the owner's Operator armour shader reads (shaders/operator_armor_compat.gdshader, his
Dec 25 guide: "R = armor vs. cloth mask, G = edge-wear / curvature, B = emissive foundry trim, A = grime / cavity AO"),
one per Meshy operator body, from the body's own textures — the bodies come as one surface, so the slots his guide
splits (skin, cloth, hard armour, metal, visor) are told apart in the texture instead:

  R armour   the glTF metallic-roughness map: metal, or a hard smooth surface (roughness under ~0.55), smoothed into
             plates; skin-coloured texels are never armour (skin keeps the cloth / skin roughness)
  G wear     curvature from the normal map (how fast the normal turns): raised bevels and plate edges, on armour only
  B trim     small bright saturated accents in the albedo (cyan / amber / white light strips), thinned to strips
  A AO       cavities: where the albedo is darker than its blurred neighbourhood (seams, under straps), 1 = open

Writes models/operators/bodies/<stem>_masks.png (1024 px, RGBA) beside each <stem>_texture_0.jpg, and
textures/cloth_weave_normal.png (a tiling micro-weave normal, his "cloth_normal_map").
Run: python3 tools/bake_armor_masks.py
"""
import glob, os
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, ".."))
BODIES = os.path.join(ROOT, "models", "operators", "bodies")
SIZE = 1024

def load(p, flags=cv2.IMREAD_COLOR):
    im = cv2.imread(p, flags)
    if im is None:
        return None
    return cv2.resize(im, (SIZE, SIZE), interpolation=cv2.INTER_AREA)

def bake(tex):
    stem = tex[: -len("_texture_0.jpg")]
    alb = load(tex)
    mr = load(stem + "_texture_0_metallic_roughness.jpg")
    nm = load(stem + "_normal.jpg")
    a = alb.astype(np.float32) / 255.0                      # BGR
    b, g, r = a[..., 0], a[..., 1], a[..., 2]
    mx = a.max(axis=2); mn = a.min(axis=2)
    sat = (mx - mn) / (mx + 1e-4)
    lum = 0.11 * b + 0.59 * g + 0.3 * r
    # skin: warm, mid saturation (the same test the rig's skin shader uses)
    skin = ((r - b) > 0.05) & (sat > 0.15) & (sat < 0.8) & (lum > 0.04) & (b <= g + 0.04)
    # armour from metal / smoothness
    if mr is not None:
        rough = mr[..., 1].astype(np.float32) / 255.0      # glTF: G roughness, B metallic
        metal = mr[..., 0].astype(np.float32) / 255.0
        hard = np.clip((metal - 0.25) * 3.0, 0, 1) + np.clip((0.55 - rough) * 4.0, 0, 1)
    else:
        hard = np.zeros_like(lum)
    # Meshy's roughness is high nearly everywhere: the painted plates (white, grey, colour) are told from the dark
    # undersuit by their value — bright paint is plate, near-black is fabric
    hard = hard + np.clip((lum - 0.16) * 5.0, 0, 1) * (sat < 0.85)
    hard = np.clip(hard, 0, 1) * (~skin)
    armour = cv2.GaussianBlur(hard, (0, 0), 1.2)              # the atlas is small islands: little blur across them
    armour = np.clip((armour - 0.3) * 2.0, 0, 1)
    # curvature from the normal map: the turn of the normal between neighbours
    if nm is not None:
        n = nm.astype(np.float32) / 255.0 * 2.0 - 1.0
        nx, ny = n[..., 2], n[..., 1]
        curv = np.abs(cv2.Sobel(nx, cv2.CV_32F, 1, 0, ksize=3)) + np.abs(cv2.Sobel(ny, cv2.CV_32F, 0, 1, ksize=3))
    else:
        curv = np.abs(cv2.Laplacian(lum, cv2.CV_32F, ksize=3)) * 4.0
    curv = cv2.GaussianBlur(curv, (0, 0), 0.8)
    wear = np.clip((curv - 0.12) * 3.0, 0, 1) * armour
    # trim: small, bright, saturated (light strips, visor glow), not skin
    glow = (sat > 0.45) & (mx > 0.85) & (lum > 0.5) & (~skin)     # light, not blue paint
    glow = cv2.morphologyEx(glow.astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)).astype(np.float32)
    big = cv2.GaussianBlur(glow, (0, 0), 12.0)
    trim = glow * (big < 0.35)                               # not whole bright panels: those are paint, not light
    # cavity AO
    blur = cv2.GaussianBlur(lum, (0, 0), 3.0)
    cav = np.clip((blur - lum) * 3.5, 0, 1)
    ao = 1.0 - cav * 0.75
    # OpenCV keeps BGRA in memory: B trim, G wear, R armour, A ao
    out = np.dstack([trim, wear, armour, ao])
    cv2.imwrite(stem + "_masks.png", np.clip(out * 255.0 + 0.5, 0, 255).astype(np.uint8))
    return os.path.basename(stem)

def weave():
    s = 256
    y, x = np.mgrid[0:s, 0:s].astype(np.float32)
    k = 2 * np.pi / 16.0                                     # 16 threads across a tile
    warp = np.sin(x * k) * (np.sign(np.sin(y * k * 0.5)) )
    weft = np.sin(y * k) * (-np.sign(np.sin(x * k * 0.5)))
    h = (warp + weft) * 0.5
    h = cv2.GaussianBlur(h, (0, 0), 0.7)
    dx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3) * 0.35
    dy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3) * 0.35
    n = np.dstack([-dx, -dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    img = ((n * 0.5 + 0.5) * 255.0).astype(np.uint8)
    cv2.imwrite(os.path.join(ROOT, "textures", "cloth_weave_normal.png"), img[..., ::-1])

if __name__ == "__main__":
    done = [bake(t) for t in sorted(glob.glob(os.path.join(BODIES, "*_texture_0.jpg")))]
    weave()
    print("baked", len(done), "mask maps and the cloth weave")

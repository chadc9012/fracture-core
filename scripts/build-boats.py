"""
Marina boats for the Killbox's Azure Isles (owner, Jan 1 2027: "Add what needs to be added", after the map shipped with
only harbour launches in its slips; his rule: "Use blender to create vehicles"). Built with the fleet kit
(scripts/fleet_kit.py): lofted V hulls, decks, superstructure, rails and rigging. Decor only: they sit in the slips.

  cd godot-world-fracture/models/marine && blender -b -P ../../../scripts/build-boats.py   (writes into the current folder)

Frame as the kit: metres, Z up, bow toward -Y, the keel's lowest point at z = 0; the waterline is at WATERLINE (0.7 m).
Writes motor-yacht.glb (15 m, flybridge) and sailboat.glb (11 m sloop, sail furled on the boom under a cover).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fleet_kit as K  # noqa: E402

WATERLINE = 0.7


def mats():
    return {
        "hull": K.mat("Paint", "#f4f4f1", rough=0.18, coat=1.0),
        "boot": K.mat("Boot", "#15233a", rough=0.25, coat=0.6),
        "anti": K.mat("Antifoul", "#5a1f1c", rough=0.7),
        "teak": K.mat("Teak", "#9a6a3f", rough=0.6),
        "white": K.mat("Super", "#f1f1ee", rough=0.3, coat=0.5),
        "glass": K.mat("Glass", "#0c1418", metal=0.2, rough=0.05),
        "steel": K.mat("Steel", "#d7dadd", metal=1.0, rough=0.18),
        "dark": K.mat("Trim", "#1b1d20", rough=0.4),
        "canvas": K.mat("Canvas", "#1f4f7a", rough=0.85),
        "rope": K.mat("Rope", "#d9cfb4", rough=0.9),
    }


def hull(M, L, W, D, name="Hull"):
    """a planing V hull: fine entry, full beam aft, the sheer rising to the bow; antifoul below the waterline, a boot
    stripe on it, white topsides"""
    parts = []
    hw = [(0, W * 0.08), (0.12, W * 0.62), (0.35, W * 0.96), (1, W * 0.92)]
    zc = [(0, D * 0.62), (0.2, D * 0.55), (1, D * 0.5)]
    hh = [(0, D * 0.5), (0.2, D * 0.55), (1, D * 0.5)]
    vee = [(0, 0.95), (0.3, 0.85), (1, 0.55)]
    sq = [(0, 2.6), (0.3, 3.2), (1, 3.6)]
    h = K.loft_shell(name, L, M["hull"], hw=hw, zc=zc, hh=hh, vee=vee, sq=sq, n=48, ring=36)
    # paint below the waterline and the boot stripe: assign faces by their centre height
    h.data.materials.append(M["anti"])
    h.data.materials.append(M["boot"])
    for p in h.data.polygons:
        z = p.center.z
        if z < WATERLINE - 0.05:
            p.material_index = 1
        elif z < WATERLINE + 0.18:
            p.material_index = 2
    parts.append(h)
    # the deck: teak, following the hull's own plan just inside the sheer line (a box overhung the fine bow)
    deck_hw = [(u, w * 0.93) for (u, w) in hw]
    parts.append(K.loft_shell("Deck", L * 0.985, M["teak"], hw=deck_hw, zc=[(0, D * 1.02 + 0.1), (0.2, D * 1.0), (1, D * 1.0)],
                              hh=[(0, 0.03), (1, 0.03)], sq=[(0, 6), (1, 6)], n=40, ring=24))
    return parts


def rail(M, pts, h, name="Rail"):
    """stanchions and a top rail along a polyline at deck height"""
    parts = [K.tube([(x, y, z + h) for (x, y, z) in pts], 0.018, M["steel"], name=name)]
    for (x, y, z) in pts[::2]:
        parts.append(K.cyl(0.015, h, (x, y, z + h / 2), M["steel"], verts=8, name=name + "Post"))
    return parts


def motor_yacht():
    K.reset()
    M = mats()
    L, W, D = 15.0, 2.2, 1.6
    P = hull(M, L, W, D)
    deck = D * 1.05
    # the saloon: white, a wraparound band of dark glass, a raked front
    P.append(K.box((3.4, 5.6, 1.5), (0, 1.0, deck + 0.75), M["white"], bevel=0.12, name="Saloon"))
    P.append(K.box((3.46, 5.0, 0.62), (0, 1.1, deck + 0.95), M["glass"], bevel=0.05, name="SaloonGlass"))
    # a raked windscreen at the saloon's front
    P.append(K.box((3.3, 0.9, 1.2), (0, -1.9, deck + 0.55), M["glass"], bevel=0.08, rot=(math.radians(-35), 0, 0), name="Windscreen"))
    # the flybridge: a second deck with its own glass, a hardtop on posts, a radar arch
    P.append(K.box((3.2, 4.2, 0.55), (0, 1.6, deck + 1.78), M["white"], bevel=0.08, name="Flybridge"))
    for x in (-1.45, 1.45):
        for y in (0.2, 3.0):
            P.append(K.cyl(0.05, 1.1, (x, y, deck + 2.6), M["steel"], verts=10, name="HardtopPost"))
    P.append(K.box((3.3, 3.4, 0.12), (0, 1.6, deck + 3.18), M["white"], bevel=0.05, name="Hardtop"))
    P.append(K.box((0.3, 0.5, 0.1), (0, 1.6, deck + 3.36), M["dark"], bevel=0.03, name="Radar"))
    P.append(K.cyl(0.04, 1.2, (0, 1.2, deck + 3.8), M["steel"], verts=8, name="Mast"))
    # swim platform astern, a teak step, hull windows
    P.append(K.box((W * 1.7, 1.0, 0.12), (0, L / 2 + 0.35, WATERLINE + 0.35), M["teak"], bevel=0.02, name="SwimPlatform"))
    for side in (-1, 1):
        for k in range(3):
            P.append(K.box((0.04, 0.9, 0.22), (side * W * 0.93, -1.0 + k * 1.4, D * 0.78), M["glass"], bevel=0.02, name="HullWindow"))
    # bow rails either side
    for side in (-1, 1):
        pts = [(side * W * 0.55 * (1 - t * 0.9), -L / 2 + 0.8 + t * 0 + (1 - t) * 4.5, deck) for t in [i / 8 for i in range(9)]]
        P += rail(M, pts, 0.7, name="BowRail")
    K.join(P, "MotorYacht")


def sailboat():
    K.reset()
    M = mats()
    L, W, D = 11.0, 1.8, 1.2
    P = hull(M, L, W, D)
    deck = D * 1.05
    # the cabin trunk with its long windows, the cockpit aft, a wheel
    P.append(K.box((2.2, 3.6, 0.55), (0, -0.3, deck + 0.28), M["white"], bevel=0.15, name="Trunk"))
    for side in (-1, 1):
        P.append(K.box((0.04, 2.4, 0.16), (side * 1.11, -0.3, deck + 0.34), M["glass"], bevel=0.02, name="TrunkWindow"))
    P.append(K.box((2.4, 2.4, 0.35), (0, 3.2, deck - 0.1), M["teak"], bevel=0.05, name="Cockpit"))
    P.append(K.cyl(0.45, 0.04, (0, 4.0, deck + 0.55), M["steel"], rot=(math.radians(90), 0, 0), verts=24, name="Wheel"))
    P.append(K.cyl(0.38, 0.05, (0, 4.0, deck + 0.55), M["teak"], rot=(math.radians(90), 0, 0), verts=24, name="WheelHub", r2=0.38))
    # the rig: a 14 m mast, the boom with its sail furled under a blue cover, shrouds and stays
    mast_h = 14.0
    P.append(K.cyl(0.08, mast_h, (0, -1.4, deck + mast_h / 2), M["steel"], verts=12, name="Mast"))
    P.append(K.cyl(0.06, 4.2, (0, 0.7, deck + 1.3), M["steel"], rot=(math.radians(90), 0, 0), verts=10, name="Boom"))
    P.append(K.cyl(0.2, 3.9, (0, 0.75, deck + 1.52), M["canvas"], rot=(math.radians(90), 0, 0), verts=14, name="SailCover", r2=0.12))
    P.append(K.tube([(0, -L / 2 + 0.2, deck + 0.2), (0, -1.4, deck + mast_h)], 0.01, M["rope"], name="Forestay"))
    P.append(K.tube([(0, L / 2 - 0.3, deck + 0.2), (0, -1.4, deck + mast_h)], 0.01, M["rope"], name="Backstay"))
    for side in (-1, 1):
        P.append(K.tube([(side * W * 0.9, -1.2, deck), (side * 0.9, -1.4, deck + 7.0), (0, -1.4, deck + mast_h - 0.2)], 0.008, M["steel"], name="Shroud"))
        P.append(K.cyl(0.03, 0.9, (side * 0.45, -1.4, deck + 7.0), M["steel"], rot=(0, math.radians(90), 0), verts=6, name="Spreader"))
        pts = [(side * W * 0.88 * min(1, 0.3 + t * 1.2), -L / 2 + 1.0 + t * (L - 2.0), deck) for t in [i / 10 for i in range(11)]]
        P += rail(M, pts, 0.6, name="Lifeline")
    K.join(P, "Sailboat")


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
    os.makedirs(out, exist_ok=True)
    motor_yacht()
    K.export(os.path.join(out, "motor-yacht.glb"))
    sailboat()
    K.export(os.path.join(out, "sailboat.glb"))
    print("boats written to", out)

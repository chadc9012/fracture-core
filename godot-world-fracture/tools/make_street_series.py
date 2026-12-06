"""The World Street Championship's six tracks (owner, Dec 5: "use this link to design races in game";
docs/racing-championship-design.md). Each route is laid out from the design's route list, in order: control points
(x, y, z in metres, -z north, y the road's height above the city), the named checkpoints on it, and the stretches that
get built as something (a tunnel, a bridge, a covered garage, the pit lane...). The layout is then scaled so the road
the game drives (a Catmull-Rom through the points, as track.gd builds it) is the design's length, and checked: no
corner tighter than a car can take, and the road never crosses itself.
Sprints are open roads from a start to a finish line somewhere else; circuits close.
Writes data/street_series.json; track_pack.gd reads it beside Track Pack 01 and the board's tracks.
    python3 tools/make_street_series.py
"""
import json, math, os

# id, name, km, open (sprint), points [[x, y, z]], checkpoints [(point index, name)], features [(kind, from idx, to idx)]
TRACKS = [
    {
        # Neon Rush: Neon Plaza, west down the financial boulevard, north through the underground tunnel to the
        # waterfront, the shopping-district hairpin, east through the skyscraper chicane, the elevated expressway
        # south and back into the plaza. 4.8 km, three laps.
        "id": "WSC_Neon_Rush", "name": "Neon Rush", "km": 4.8, "open": False,
        "pts": [[0, 0, 0], [-400, 0, 0], [-800, 0, 10], [-950, 0, -60], [-1000, 0, -200], [-1000, 0, -430],
                [-1000, 0, -650], [-930, 0, -800], [-780, 0, -880], [-660, 0, -960], [-650, 0, -1180],
                [-640, 0, -1255], [-605, 0, -1285], [-570, 0, -1255], [-560, 0, -1180], [-560, 0, -1060],
                [-480, 0, -1000], [-350, 0, -1035], [-250, 0, -975], [-130, 0, -1015], [0, 2, -980],
                [150, 10, -950], [350, 14, -850], [450, 14, -650], [480, 12, -400], [420, 6, -180],
                [300, 0, -40], [150, 0, 0]],
        "cps": [(1, "Financial Boulevard"), (4, "Underground Tunnel"), (6, "Waterfront Exit"),
                (12, "Shopping District Hairpin"), (18, "Skyscraper Chicane"), (23, "Elevated Expressway")],
        "features": [("plaza", 27, 1), ("tunnel", 4, 6), ("waterfront", 6, 9), ("towers", 16, 20)],
    },
    {
        # Skyline Showdown: the downtown interchange, up onto the expressway, the three-level interchange, the
        # financial-district bridge, the construction corridor, the high-rise elevated stretch, down the airport
        # approach to the waterfront. 7.2 km point to point.
        "id": "WSC_Skyline_Showdown", "name": "Skyline Showdown", "km": 7.2, "open": True,
        "pts": [[0, 0, 200], [0, 0, 0], [0, 0, -300], [0, 6, -600], [40, 14, -900], [200, 18, -1100],
                [420, 22, -1180], [520, 24, -1330], [700, 22, -1440], [950, 18, -1410], [1200, 18, -1380],
                [1450, 18, -1420], [1650, 16, -1550], [1800, 16, -1750], [1860, 16, -2000], [1960, 18, -2200],
                [2150, 20, -2350], [2400, 18, -2400], [2700, 12, -2380], [3000, 5, -2300], [3300, 0, -2200],
                [3550, 0, -2050], [3700, 0, -1980]],
        "cps": [(3, "Downtown Expressway"), (6, "Three-Level Interchange"), (10, "Financial District Bridge"),
                (13, "Construction Corridor"), (16, "High-Rise Elevated"), (19, "Airport Approach")],
        "features": [("towers", 1, 4), ("interchange", 5, 8), ("bridge", 9, 11), ("construction", 12, 14),
                     ("towers", 15, 17), ("airport", 18, 20), ("waterfront", 20, 22)],
        "start": 1, "finish": 21,
    },
    {
        # Nexus Grand Prix: the pit straight, the Civic Plaza hairpin, the commercial boulevard, the hotel district's
        # esses, the long waterfront straight, the marina hairpin, the stadium curve and back onto the pit straight.
        # 5.6 km, five laps, closed roads.
        "id": "WSC_Nexus_Grand_Prix", "name": "Nexus Grand Prix", "km": 5.6, "open": False,
        "pts": [[0, 0, 400], [0, 0, 0], [0, 0, -380], [-20, 0, -470], [-75, 0, -505], [-130, 0, -480],
                [-150, 0, -400], [-150, 0, -200], [-180, 0, 90], [-260, 0, 190], [-200, 0, 290], [-300, 0, 380],
                [-260, 0, 470], [-420, 0, 560], [-800, 0, 560], [-1200, 0, 560], [-1300, 0, 590],
                [-1330, 0, 670], [-1260, 0, 725], [-900, 0, 770], [-500, 0, 800], [-180, 0, 770],
                [-40, 0, 660], [0, 0, 540]],
        "cps": [(4, "Civic Plaza Hairpin"), (7, "Commercial Boulevard"), (10, "Hotel District"),
                (14, "Waterfront Straight"), (17, "Marina Hairpin"), (20, "Stadium Curve")],
        "features": [("pit", 0, 2), ("stands", 0, 2), ("stands", 3, 5), ("towers", 6, 12),
                     ("waterfront", 13, 18), ("stands", 19, 21)],
    },
    {
        # Midnight Run: the industrial meetup, into the warehouses, up and down the parking garage, the service
        # tunnel, the freight yard, the narrow warehouse streets, over the flood channel, the hidden exit road to a
        # finish nobody advertises. 6.1 km point to point, night only.
        "id": "WSC_Midnight_Run", "name": "Midnight Run", "km": 6.1, "open": True,
        "pts": [[-150, 0, 0], [0, 0, 0], [250, 0, 0], [400, 0, 30], [500, 0, 120], [540, 4, 260], [540, 8, 400],
                [480, 4, 500], [380, 0, 540], [200, 0, 600], [60, 0, 700], [40, 0, 900], [120, 0, 1040],
                [300, 0, 1080], [500, 0, 1060], [640, 0, 1140], [660, 0, 1300], [780, 0, 1360], [800, 0, 1500],
                [920, 0, 1560], [940, 0, 1720], [1100, 0, 1800], [1300, 2, 1820], [1500, 0, 1800],
                [1700, 0, 1880], [1800, 0, 2050], [1950, 0, 2150]],
        "cps": [(2, "Warehouse Entrance"), (6, "Parking Garage"), (10, "Service Tunnel"), (13, "Freight Yard"),
                (18, "Warehouse Streets"), (22, "Flood Channel"), (24, "Hidden Exit Road")],
        "features": [("warehouses", 0, 4), ("garage", 4, 8), ("tunnel", 9, 11), ("yard", 12, 15),
                     ("warehouses", 15, 21), ("channel", 22, 22), ("warehouses", 23, 26)],
        "start": 1, "finish": 25,
    },
    {
        # Coastal Pursuit: the beach boulevard, the coastal highway, the cliffside curve, the ocean bridge, the
        # lighthouse hairpin, the cliff tunnel, the marina interchange, the Nexus waterfront. 10.4 km point to point.
        "id": "WSC_Coastal_Pursuit", "name": "Coastal Pursuit", "km": 10.4, "open": True,
        "pts": [[0, 0, 300], [0, 0, 0], [-40, 0, -500], [-60, 1, -1000], [-20, 3, -1500], [-120, 10, -1900],
                [-260, 16, -2200], [-300, 18, -2500], [-250, 14, -2800], [-260, 14, -3100], [-300, 14, -3400],
                [-390, 12, -3540], [-310, 12, -3660], [-200, 12, -3570], [-160, 10, -3800], [-150, 8, -4200],
                [-200, 4, -4600], [-160, 0, -4900], [-60, 0, -5100], [80, 0, -5250], [100, 0, -5450]],
        "cps": [(2, "Coastal Highway"), (6, "Cliffside Curve"), (9, "Ocean Bridge"), (12, "Lighthouse Hairpin"),
                (15, "Cliff Tunnel"), (18, "Marina Interchange")],
        "features": [("beach", 0, 3), ("cliff", 5, 8), ("bridge", 8, 10), ("lighthouse", 12, 12),
                     ("tunnel", 14, 16), ("waterfront", 17, 20)],
        "start": 1, "finish": 20,
    },
    {
        # Mountain King: the mountain village, the forest approach, the first hairpins, the upper pass, the cliffside
        # tunnel, the narrow bridge, the high switchbacks, the last downhill to the summit overlook. 12.5 km point to
        # point; it climbs about 600 m.
        "id": "WSC_Mountain_King", "name": "Mountain King", "km": 12.5, "open": True,
        "pts": [[0, 0, 300], [0, 0, 0], [60, 8, -300], [170, 30, -560], [250, 50, -720],
                # the first hairpin sequence: legs ~90 m apart, climbing
                [520, 70, -760], [600, 80, -730], [610, 86, -680], [540, 94, -650], [400, 120, -630],
                [340, 128, -605], [335, 134, -555], [410, 142, -525], [560, 170, -480], [700, 190, -420],
                # the upper pass
                [900, 230, -300], [1150, 270, -260], [1400, 300, -350], [1600, 330, -500],
                # the cliffside tunnel and the narrow bridge
                [1700, 350, -700], [1750, 360, -950], [1900, 372, -1150], [2100, 380, -1250],
                # the high switchbacks
                [2300, 400, -1250], [2380, 410, -1300], [2370, 418, -1360], [2280, 426, -1380],
                [2000, 450, -1420], [1920, 458, -1460], [1930, 466, -1520], [2020, 474, -1540],
                [2400, 510, -1580], [2600, 540, -1700],
                # the last stretch: down off a crest and up to the overlook
                [2700, 520, -1950], [2650, 500, -2200], [2750, 510, -2450], [2950, 540, -2600], [3100, 560, -2650]],
        "cps": [(2, "Forest Approach"), (6, "First Hairpin"), (16, "Upper Pass"), (19, "Cliffside Tunnel"),
                (21, "Narrow Bridge"), (25, "High Switchbacks"), (33, "Final Downhill")],
        "features": [("village", 0, 2), ("forest", 2, 4), ("tunnel", 19, 20), ("bridge", 21, 22),
                     ("overlook", 36, 37)],
        "start": 1, "finish": 36,
        # the mountain's ground, baked: flat beside the road for `flat` metres, then rising `slope` a metre out to `cap`
        # metres above it, on a `cell` metre grid as far as `band` metres from the road (track.gd's 10 m road)
        "terrain": {"cell": 20.0, "flat": 26.0, "slope": 0.55, "cap": 260.0, "band": 760.0},
    },
]

def catmull(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return [0.5 * ((2 * p1[i]) + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2 +
                   (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3) for i in range(3)]

def sample(pts, closed, spacing=3.0):
    """the road as track.gd samples it; returns the samples and, per control point, its sample index"""
    n = len(pts)
    out, at = [], []
    segs = n if closed else n - 1
    for i in range(segs):
        g = lambda k: pts[k % n] if closed else pts[max(0, min(n - 1, k))]
        p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
        at.append(len(out))
        steps = max(2, int(math.dist(p1, p2) / spacing))
        for s in range(steps):
            out.append(catmull(p0, p1, p2, p3, s / steps))
    if not closed:
        at.append(len(out))
        out.append(list(pts[-1]))
    return out, at

def flat(a, b):
    return math.hypot(a[0] - b[0], a[2] - b[2])

def length(s, closed):
    return sum(math.dist(s[i], s[(i + 1) % len(s)]) for i in range(len(s) if closed else len(s) - 1))

def tightest(s, closed, span=6):
    best = 1e9
    rng = range(len(s)) if closed else range(span, len(s) - span)
    for i in rng:
        a, b, c = s[(i - span) % len(s)], s[i], s[(i + span) % len(s)]
        A, B, C = flat(a, b), flat(b, c), flat(a, c)
        h = (A + B + C) / 2
        ar = max(h * (h - A) * (h - B) * (h - C), 1e-9) ** 0.5
        best = min(best, A * B * C / (4 * ar))
    return best

def nearest_other(s, closed, gap_m=150.0, step=4):
    """the closest the road comes to itself away from where it is (2D): it must never cross or rub"""
    cum = [0.0]
    for i in range(1, len(s)):
        cum.append(cum[-1] + math.dist(s[i - 1], s[i]))
    total = cum[-1]
    best = 1e9
    for i in range(0, len(s), step):
        for j in range(i + step, len(s), step):
            along = cum[j] - cum[i]
            if closed:
                along = min(along, total - along)
            if along < gap_m:
                continue
            best = min(best, flat(s[i], s[j]))
    return best

def terrain(s, o, gorges=()):
    """the ground round a mountain road: each grid point takes the height of the road nearest it, less 0.6 m, and
    rises with the distance past the flat shoulder (rock and pine slopes; a road on a switchback has the slope's cliff
    between its legs). Points further than `band` from the road are left out (-32768). Stored as gzip'd little-endian
    int16 decimetres, row by row (z), base64."""
    import numpy as np, base64, gzip
    from scipy.spatial import cKDTree
    pts = np.array([[p[0], p[2]] for p in s])
    hy = np.array([p[1] for p in s])
    cell, band = o["cell"], o["band"]
    x0, z0 = pts[:, 0].min() - band, pts[:, 1].min() - band
    nx = int((pts[:, 0].max() + band - x0) / cell) + 2
    nz = int((pts[:, 1].max() + band - z0) / cell) + 2
    gx, gz = np.meshgrid(x0 + np.arange(nx) * cell, z0 + np.arange(nz) * cell)
    q = np.stack([gx.ravel(), gz.ravel()], 1)
    # the samples are 3 m apart: refine to the segment for the true distance near the road
    dist, idx = cKDTree(pts).query(q)
    rise = np.clip(dist - o["flat"], 0, None) * o["slope"]
    # weathered rock: two crossed swells, only on the slopes
    w = np.clip((dist - o["flat"]) / 40.0, 0, 1)
    noise = (np.sin(q[:, 0] * 0.013 + 1.3) * np.cos(q[:, 1] * 0.011) * 9.0 + np.sin(q[:, 0] * 0.041 - q[:, 1] * 0.037) * 3.0) * w
    h = hy[idx] - 0.6 + np.minimum(rise, o["cap"]) + noise
    # under a bridge the ground falls away into a gorge (the narrow bridge crosses one)
    for a, b in gorges:
        g = (idx >= a) & (idx <= b)
        h[g] -= 48.0 * np.clip(1.0 - dist[g] / 140.0, 0.25, 1.0)
    out = np.round(h * 10).astype(np.int32)
    out[dist > band] = -32768
    out = np.clip(out, -32768, 32767).astype("<i2")
    blob = base64.b64encode(gzip.compress(out.tobytes(), 9)).decode()
    print(f"  terrain {nx}x{nz} at {cell:.0f} m, {int((dist <= band).sum())} points, {len(blob) // 1024} KB")
    return {"x0": round(float(x0), 2), "z0": round(float(z0), 2), "cell": cell, "nx": nx, "nz": nz, "data": blob}

out = []
for t in TRACKS:
    pts = t["pts"]
    s, _ = sample(pts, not t["open"])
    sc = t["km"] * 1000.0 / length([[p[0], 0, p[2]] for p in s], not t["open"])
    # heights stay as designed (an expressway is 14 m up however long it is); the plan is scaled
    pts = [[round(p[0] * sc, 1), p[1], round(p[2] * sc, 1)] for p in pts]
    s, at = sample(pts, not t["open"])
    L = length(s, not t["open"])
    r = tightest(s, not t["open"])
    near = nearest_other(s, not t["open"])
    print(f"{t['name']}: {L / 1000:.2f} km (scale {sc:.2f}), tightest corner {r:.0f} m, closest pass {near:.0f} m")
    assert abs(L / 1000 - t["km"]) < 0.08, "length"
    assert r >= 18.0, "a corner too tight to drive"
    assert near >= 40.0, "the road passes too close to itself"
    rec = {"id": t["id"], "name": t["name"], "target_km": t["km"], "open": t["open"], "centerline_xyz": pts,
           "checkpoints": [pts[i] for i, _ in t["cps"]], "checkpoint_names": [n for _, n in t["cps"]],
           "features": [[k, a, b] for k, a, b in t["features"]]}
    if "terrain" in t:
        g = [(at[a], at[b]) for k, a, b in t["features"] if k == "bridge"]
        rec["terrain"] = terrain(s, t["terrain"], g)
    if t["open"]:
        rec["start_point"] = t["start"]
        rec["finish_point"] = t["finish"]
    out.append(rec)

here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "..", "data", "street_series.json"), "w") as f:
    json.dump({"source": "tools/make_street_series.py (docs/racing-championship-design.md, the owner's Dec 5 design)",
               "tracks": out}, f, separators=(",", ":"))

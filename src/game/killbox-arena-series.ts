/**
 * The PvP Arena Series (owner, Dec 5: the six-map sheet "PvP Arena Series" — Neon Skyline, Solara Canyon, Verdant Ruins,
 * Frost Spire, Azure Isles, Shattered Expanse — "start and create these maps as well"). Large three-lane ground maps for
 * 6v6 / 12v12 in the Call of Duty / Crucible mould, each laid out like its top view on the sheet: blue (your side, +z)
 * against red (-z), A / B / C zones with B in the middle, the key features each card lists.
 *
 * Same data as every Killbox arena (killbox-arenas.ts types; exported to the Godot game by scripts/export-godot-killbox.ts):
 * the whole map is one floor at 20 m (`yard`), buildings are raised floors walled by ledges with door gaps (`ledgeRing`),
 * stairs / escalators / skybridges are walks, and everything is point-symmetric through the centre so neither side has
 * better ground. Interiors are open to the sky (a floor can't lie under another floor in this format).
 */
import type { ArenaCover, ArenaRoof, ArenaShifter, ArenaWalk, ArenaWall, KillboxArena } from "./killbox-arenas";

const BASE = 320; // ARENA_ALTITUDE (killbox-arenas.ts); a literal so this module needs nothing at runtime from it
// large maps play like Celestial Span: the lobby modes, not the round modes (3v3 rounds on a 6v6 map are empty)
const MODES = ["clash", "dominion", "freefall", "extraction", "ranked"] as const;

/** a list and its copy turned half way round the centre */
const flip = <T extends { id: string }>(half: readonly T[], turn: (k: T) => T): T[] => [...half, ...half.map((k) => ({ ...turn(k), id: `${k.id}-b` }))];
const roofs = (half: readonly ArenaRoof[]) => flip(half, (r) => ({ ...r, x0: -r.x1, x1: -r.x0, z0: -r.z1, z1: -r.z0 }));
// a walk turned round: its low-coordinate end is now the other end, so its two heights swap
const walks = (half: readonly ArenaWalk[]) => flip(half, (w) => ({ ...w, x: -w.x, z: -w.z, top: w.topB, topB: w.top }));
const cover = (half: readonly ArenaCover[]) => flip(half, (c) => ({ ...c, x: -c.x, z: -c.z }));
const shifters = (half: readonly ArenaShifter[]) => flip(half, (c) => ({ ...c, x: -c.x, z: -c.z }));
const walls = (half: readonly ArenaWall[]) => [...half, ...half.map((l) => ({ ...l, ax: -l.ax, az: -l.az, bx: -l.bx, bz: -l.bz }))];

/** the walls round a block x0..x1 by z0..z1, from base to top, open in the gaps ("n" is the z0 side, "s" z1, "w" x0, "e" x1) */
export function ring(x0: number, x1: number, z0: number, z1: number, base: number, top: number, gaps: readonly { side: "n" | "s" | "w" | "e"; from: number; to: number }[] = []): ArenaWall[] {
  const out: ArenaWall[] = [];
  const run = (side: "n" | "s" | "w" | "e", a: number, b: number) => {
    let at = a;
    const seg = (u: number, v: number) => { if (v - u > 0.01) out.push(side === "n" ? { ax: u, az: z0, bx: v, bz: z0, base, top } : side === "s" ? { ax: u, az: z1, bx: v, bz: z1, base, top } : side === "w" ? { ax: x0, az: u, bx: x0, bz: v, base, top } : { ax: x1, az: u, bx: x1, bz: v, base, top }); };
    for (const g of gaps.filter((g) => g.side === side).sort((p, q) => p.from - q.from)) { seg(at, g.from); at = g.to; }
    seg(at, b);
  };
  run("n", x0, x1); run("s", x0, x1); run("w", z0, z1); run("e", z0, z1);
  return out;
}

/* ---------------- Neon Skyline ---------------- */
// A platform of Neon City streets hung in the skyline at night, 112 x 92 m. Three lanes run spawn to spawn:
//  west   the Galleria: a walled two-storey mall (open atrium), its mezzanine up an escalator, doors on every side
//  mid    your billboard deck over the mid lane by your spawn, a stair down into the Central Plaza (zone B) and the
//         vehicle street that crosses the map at z 0 with cars parked along it
//  east   the tower: its roof 6 m up is the Rooftop Path over the east lane, a stair from your spawn and a walled
//         skybridge across to the billboard deck
// Their side is the same turned round the centre: their mall in the east, their tower in the west.
const NS_ROOFS_HALF: ArenaRoof[] = [
  { id: "mezzanine", name: "Galleria Mezzanine", x0: -52, x1: -45, z0: 8, z1: 32, top: 24.5 },
  { id: "tower", name: "Rooftop Path", x0: 30, x1: 50, z0: 12, z1: 32, top: 26 },
  { id: "deck", name: "Billboard Deck", x0: -12, x1: 12, z0: 24, z1: 32, top: 26 },
  // the Skybridge is a walled connector, not an open span: in this format the floor under an open bridge would be the
  // bridge's top (an invisible wall at street level), so it stands on a block you can see and walk round
  { id: "skybridge", name: "Skybridge", x0: 12, x1: 30, z0: 26.25, z1: 29.75, top: 26 },
];
const NS_WALKS_HALF: ArenaWalk[] = [
  // the escalator from the atrium floor up to the mezzanine (4.5 m over 10 m)
  { id: "escalator", x: -40, z: 20, along: "x", length: 10, width: 4, top: 24.5, topB: 20, rails: true },
  // the tower stair from your spawn (6 m over 12 m), arriving through a gap in the tower's north face
  { id: "tower-stair", x: 47, z: 38, along: "z", length: 12, width: 4, top: 26, topB: 20, rails: true },
  // the deck stair down to the plaza
  { id: "deck-stair", x: 0, z: 17.5, along: "z", length: 13, width: 4, top: 20, topB: 26, rails: true },
];
const NS_LEDGES_HALF: ArenaWall[] = [
  // the Galleria: its walls 6 m tall, doors to the plaza side, the spawn, the mid lane and the outer lane
  ...ring(-52, -26, 8, 32, 19.5, 26, [
    { side: "n", from: -42, to: -38 }, { side: "n", from: -33, to: -29 },
    { side: "s", from: -37, to: -33 },
    { side: "e", from: 13, to: 17 }, { side: "e", from: 23, to: 27 },
  ]),
  // the mezzanine's face over the atrium, open where the escalator arrives
  { ax: -45, az: 8, bx: -45, bz: 18, base: 19.5, top: 24.5 }, { ax: -45, az: 22, bx: -45, bz: 32, base: 19.5, top: 24.5 },
  // the tower: walled from the street, open where the stair and the skybridge arrive
  ...ring(30, 50, 12, 32, 19.5, 26, [{ side: "s", from: 45, to: 49 }, { side: "w", from: 26.25, to: 29.75 }]),
  // the deck: walled from below, open at its stair (south) and the skybridge (east)
  ...ring(-12, 12, 24, 32, 19.5, 26, [{ side: "n", from: -2, to: 2 }, { side: "e", from: 26.25, to: 29.75 }]),
  // the skybridge's flanks
  { ax: 12, az: 26.25, bx: 30, bz: 26.25, base: 19.5, top: 26 }, { ax: 12, az: 29.75, bx: 30, bz: 29.75, base: 19.5, top: 26 },
];
const NS_COVER_HALF: ArenaCover[] = [
  // the spawn screens: leave through the gaps
  { id: "spawn-wall-w", kind: "wall", x: -20, z: 37, w: 8, d: 0.8, h: 3 },
  { id: "spawn-wall-e", kind: "wall", x: 24, z: 38, w: 7, d: 0.8, h: 3 },
  // the Galleria: kiosks, planters, a console, crates on the mezzanine
  { id: "kiosk", kind: "console", x: -31, z: 13, w: 2.2, d: 1.2, h: 1.2 },
  { id: "planter-mall", kind: "planter", x: -30, z: 28, w: 2, d: 2, h: 1 },
  { id: "mall-crates", kind: "crate", x: -38, z: 27, w: 1.8, d: 1.8, h: 1.2 },
  { id: "mall-sign", kind: "sign", x: -39, z: 12, w: 4, d: 0.8, h: 2 },
  { id: "mezz-crate", kind: "crate", x: -48.5, z: 28, w: 1.4, d: 1.4, h: 1.1 },
  { id: "mezz-crate2", kind: "crate", x: -48.5, z: 12, w: 1.4, d: 1.4, h: 1.1 },
  // the Rooftop Path: plant on the tower roof
  { id: "tower-hvac", kind: "hvac", x: 40, z: 20, w: 3, d: 2, h: 1.4 },
  { id: "tower-tank", kind: "tank", x: 35, z: 16, w: 3, d: 3, h: 3 },
  { id: "tower-vent", kind: "vent", x: 45, z: 26, w: 2, d: 2, h: 1.3 },
  // the billboard on the deck
  { id: "deck-sign", kind: "sign", x: -6, z: 30, w: 6, d: 1, h: 2.4 },
  { id: "deck-barrier", kind: "barrier", x: 7, z: 27, w: 3, d: 1.2, h: 1.2 },
  // the Central Plaza: planters round the open middle, the holo statue on the north side
  { id: "plaza-planter-e", kind: "planter", x: 9, z: 7, w: 2.4, d: 2.4, h: 1 },
  { id: "plaza-planter-w", kind: "planter", x: -9, z: 7, w: 2.4, d: 2.4, h: 1 },
  { id: "holo", kind: "monolith", x: 0, z: 6, w: 2, d: 2, h: 3.4 },
  // cars parked on the vehicle street (z 0), and on the outer lanes
  { id: "car-mid", kind: "car", x: -21, z: 2, w: 4.6, d: 2.0, h: 1.4 },
  { id: "car-east", kind: "car", x: 40, z: 3, w: 4.6, d: 2.0, h: 1.4 },
  { id: "van-east", kind: "car", x: 52, z: 6, w: 2.4, d: 5.4, h: 2.4 },
  { id: "lane-crates", kind: "crate", x: 20, z: 12, w: 2, d: 2, h: 1.3 },
  // street furniture on the sidewalks (real CC0 models in the Godot dressing; solid like any cover)
  { id: "bin-mall", kind: "bin", x: -41, z: 7.4, w: 0.6, d: 0.6, h: 1 },
  { id: "box-mall", kind: "utility", x: -37.6, z: 7.5, w: 0.9, d: 0.5, h: 1.3 },
  { id: "phone-mall", kind: "phone", x: -30.5, z: 7.4, w: 0.8, d: 0.6, h: 2.2 },
  { id: "hydrant-mall", kind: "hydrant", x: -27.5, z: 5.8, w: 0.4, d: 0.4, h: 0.8 },
  { id: "bin-tower", kind: "bin", x: 33.5, z: 7.2, w: 0.6, d: 0.6, h: 1 },
  { id: "hydrant-tower", kind: "hydrant", x: 46.5, z: 5.8, w: 0.4, d: 0.4, h: 0.8 },
];
const NS_SHIFTERS_HALF: ArenaShifter[] = [
  // holo barriers standing across the plaza mouths that drop in the Grid Surge…
  { id: "holo-w", x: -15, z: 4, w: 1, d: 5, h: 2.2, phase: "up" },
  // …and the security shutters that rise across the street
  { id: "shutter-mid", x: 13, z: -1, w: 4, d: 1, h: 2.4, phase: "down" },
];

export const NEON_SKYLINE: KillboxArena = {
  id: "neon-skyline", name: "Neon Skyline", region: "Neon City · Urban Vertical Combat", size: "large",
  blurb: "A platform of Neon City streets in the night skyline. Three lanes: the Galleria mall and its mezzanine in the west, the Central Plaza and the vehicle street in the middle, the tower's Rooftop Path in the east, joined to the billboard deck by a skybridge. In a Grid Surge the neon cuts out, the holo barriers drop and the street shutters rise.",
  site: { x: 3200, z: 1180 }, base: BASE, look: "neon-skyline",
  roofs: [{ id: "yard", name: "Neon Skyline Streets", x0: -56, x1: 56, z0: -46, z1: 46, top: 20 }, ...roofs(NS_ROOFS_HALF)],
  walks: walks(NS_WALKS_HALF), cover: cover(NS_COVER_HALF), ledges: walls(NS_LEDGES_HALF), shifters: shifters(NS_SHIFTERS_HALF),
  spawns: {
    us: [[-36, 42], [-18, 42], [0, 40], [14, 42], [32, 42], [-50, 40]],
    them: [[36, -42], [18, -42], [0, -40], [-14, -42], [-32, -42], [50, -40]],
  },
  zones: [{ id: "A", dx: -34, dz: 20 }, { id: "B", dx: 0, dz: 0 }, { id: "C", dx: 34, dz: -20 }], objective: [0, 0],
  killPlane: 10,
  fracture: { name: "Grid Surge", brief: "The grid surges and the neon cuts out: sight drops, the plaza's holo barriers fall and security shutters rise across the street.", first: 90, every: 150, length: 25, warn: 10, visibility: 0.55 },
  modes: MODES,
};

export const SERIES = [NEON_SKYLINE] as const;

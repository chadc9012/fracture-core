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

/* ---------------- Solara Canyon ---------------- */
// A desert industrial outpost on two mesas split by a canyon, 112 x 92 m, in full sun. The canyon runs across the map at
// z 0 (8 m wide, a 20 m drop: a fall is a death); the sides meet three ways:
//  mid    the Canyon Bridge (zone B), a steel truss deck in the open, the longest sightlines on the map down the canyon
//  west   the Underground: a service cut ramps 4 m down from your mesa into a culvert floor in the canyon and up the far
//         side (and its twin in the east), out of the snipers' sight
//  sides  your Refinery (walled, tanks, a catwalk up a stair, zone A) in the west of your mesa, the Command Deck (6 m up,
//         walled, a stair from your spawn, an open parapet over the canyon) in the east
// Their mesa is the same turned round the centre.
const SC_GROUND: ArenaRoof[] = [
  { id: "mesa-n", name: "North Mesa", x0: -56, x1: 56, z0: 16, z1: 46, top: 20 },
  { id: "rim-nw", name: "North Rim", x0: -56, x1: -44, z0: 4, z1: 16, top: 20 },
  { id: "rim-n", name: "North Rim", x0: -38, x1: 38, z0: 4, z1: 16, top: 20 },
  { id: "rim-ne", name: "North Rim", x0: 44, x1: 56, z0: 4, z1: 16, top: 20 },
  { id: "mesa-s", name: "South Mesa", x0: -56, x1: 56, z0: -46, z1: -16, top: 20 },
  { id: "rim-sw", name: "South Rim", x0: -56, x1: -44, z0: -16, z1: -4, top: 20 },
  { id: "rim-s", name: "South Rim", x0: -38, x1: 38, z0: -16, z1: -4, top: 20 },
  { id: "rim-se", name: "South Rim", x0: 44, x1: 56, z0: -16, z1: -4, top: 20 },
  { id: "bridge", name: "Canyon Bridge", x0: -4, x1: 4, z0: -4, z1: 4, top: 20 },
];
const SC_ROOFS_HALF: ArenaRoof[] = [
  { id: "catwalk", name: "Refinery Catwalk", x0: -34, x1: -29, z0: 18, z1: 34, top: 23.5 },
  { id: "command", name: "Command Deck", x0: 16, x1: 34, z0: 16, z1: 28, top: 26 },
  { id: "culvert", name: "Underground", x0: -44, x1: -38, z0: -4, z1: 4, top: 16 },
];
const SC_WALKS_HALF: ArenaWalk[] = [
  // the catwalk stair inside the refinery
  { id: "catwalk-stair", x: -25, z: 30, along: "x", length: 8, width: 3, top: 23.5, topB: 20, rails: true },
  // the Command Deck stair from your spawn
  { id: "command-stair", x: 31, z: 34, along: "z", length: 12, width: 4, top: 26, topB: 20, rails: true },
  // the Underground: down from your rim into the culvert, up the far side
  { id: "cut-n", x: -41, z: 10, along: "z", length: 12, width: 6, top: 16, topB: 20, rails: false },
  { id: "cut-s", x: -41, z: -10, along: "z", length: 12, width: 6, top: 20, topB: 16, rails: false },
];
const SC_LEDGES_HALF: ArenaWall[] = [
  // the Refinery: 6 m walls, doors to the canyon, your spawn and the mid lane
  ...ring(-34, -14, 18, 34, 19.5, 26, [{ side: "n", from: -28, to: -24 }, { side: "n", from: -19, to: -16 }, { side: "s", from: -26, to: -22 }, { side: "e", from: 25, to: 29 }]),
  // the catwalk's face over the refinery floor, open where its stair arrives
  { ax: -29, az: 18, bx: -29, bz: 28.5, base: 19.5, top: 23.5 }, { ax: -29, az: 31.5, bx: -29, bz: 34, base: 19.5, top: 23.5 },
  // the Command Deck: walled from below on three sides (its stair through the south face), a waist-high parapet over the canyon
  { ax: 16, az: 16, bx: 16, bz: 28, base: 19.5, top: 26 }, { ax: 34, az: 16, bx: 34, bz: 28, base: 19.5, top: 26 },
  { ax: 16, az: 28, bx: 29, bz: 28, base: 19.5, top: 26 }, { ax: 33, az: 28, bx: 34, bz: 28, base: 19.5, top: 26 },
  { ax: 16, az: 16, bx: 22, bz: 16, base: 19.5, top: 27.1 }, { ax: 27, az: 16, bx: 34, bz: 16, base: 19.5, top: 27.1 },
  // the Underground's retaining walls, a rail's height over the rim
  { ax: -44, az: 4, bx: -44, bz: 16, base: 15.5, top: 21.1 }, { ax: -38, az: 4, bx: -38, bz: 16, base: 15.5, top: 21.1 },
  { ax: -44, az: -16, bx: -44, bz: -4, base: 15.5, top: 21.1 }, { ax: -38, az: -16, bx: -38, bz: -4, base: 15.5, top: 21.1 },
];
const SC_COVER_HALF: ArenaCover[] = [
  // the spawn screens
  { id: "spawn-wall-w", kind: "wall", x: -20, z: 37.5, w: 8, d: 0.8, h: 3 },
  { id: "spawn-wall-e", kind: "wall", x: 18, z: 37.5, w: 7, d: 0.8, h: 3 },
  // the Refinery: two process tanks, crates by the canyon door, a control console, crates up on the catwalk
  { id: "ref-tank-n", kind: "tank", x: -17, z: 31, w: 3, d: 3, h: 3.6 },
  { id: "ref-tank-s", kind: "tank", x: -17, z: 21.5, w: 3, d: 3, h: 3.6 },
  { id: "ref-crates", kind: "crate", x: -26, z: 21.5, w: 1.6, d: 1.6, h: 1.2 },
  { id: "ref-console", kind: "console", x: -21, z: 26, w: 2.2, d: 1.2, h: 1.2 },
  { id: "cat-crate", kind: "crate", x: -31.5, z: 23, w: 1.4, d: 1.4, h: 1.1 },
  // the Command Deck: plant on the roof
  { id: "cmd-hvac", kind: "hvac", x: 25, z: 23, w: 3, d: 2, h: 1.4 },
  { id: "cmd-console", kind: "console", x: 19.5, z: 24.5, w: 2, d: 1.1, h: 1.2 },
  // the rim: barriers, a container and crates short of the canyon
  { id: "rim-barrier", kind: "barrier", x: -10, z: 8, w: 3, d: 1.2, h: 1.2 },
  { id: "rim-container", kind: "container", x: 14, z: 10, w: 6, d: 2.4, h: 2.6 },
  { id: "rim-crates", kind: "crate", x: -27, z: 10, w: 2, d: 2, h: 1.3 },
  { id: "rim-tank", kind: "tank", x: 28, z: 8, w: 3, d: 3, h: 3.2 },
  // the mid lane between the refinery and the deck
  { id: "mid-barrier", kind: "barrier", x: 0, z: 22, w: 4, d: 1.2, h: 1.2 },
  { id: "mid-crates", kind: "crate", x: 6, z: 30, w: 2, d: 2, h: 1.3 },
  { id: "mid-vent", kind: "vent", x: -7, z: 13, w: 2.2, d: 2.2, h: 1.4 },
  // the outer lanes: rock stacks in the west, a container and crates in the east
  { id: "west-rock", kind: "pillar", x: -48, z: 26, w: 3, d: 3, h: 4 },
  { id: "west-crate", kind: "crate", x: -51, z: 12, w: 2, d: 2, h: 1.3 },
  { id: "east-container", kind: "container", x: 48, z: 24, w: 2.4, d: 6, h: 2.6 },
  { id: "east-crates", kind: "crate", x: 44, z: 34, w: 2, d: 2, h: 1.3 },
  // a barrier on the bridge
  { id: "bridge-barrier", kind: "barrier", x: -2.2, z: 2.5, w: 2, d: 0.8, h: 1.2 },
];
const SC_SHIFTERS_HALF: ArenaShifter[] = [
  // the bridge's blast shields rise in the sandstorm, leaving a zig-zag through
  { id: "bridge-shield", x: 2.2, z: 1, w: 2, d: 0.8, h: 2.4, phase: "down" },
];

export const SOLARA_CANYON: KillboxArena = {
  id: "solara-canyon", name: "Solara Canyon", region: "Solara · Desert Industrial Outpost", size: "large",
  blurb: "A desert refinery outpost on two mesas split by a deep canyon. Cross on the open Canyon Bridge in the middle, or drop into the Underground culverts on the flanks; hold the Refinery and its catwalk, or the Command Deck over the canyon. In a sandstorm sight drops and the bridge's blast shields rise.",
  site: { x: 3500, z: 1180 }, base: BASE, look: "solara-canyon",
  roofs: [...SC_GROUND, ...roofs(SC_ROOFS_HALF)],
  walks: walks(SC_WALKS_HALF), cover: cover(SC_COVER_HALF), ledges: walls(SC_LEDGES_HALF), shifters: shifters(SC_SHIFTERS_HALF),
  spawns: {
    us: [[-36, 42], [-18, 42], [0, 41], [14, 42], [38, 42], [-50, 40]],
    them: [[36, -42], [18, -42], [0, -41], [-14, -42], [-38, -42], [50, -40]],
  },
  zones: [{ id: "A", dx: -23, dz: 24 }, { id: "B", dx: 0, dz: 0 }, { id: "C", dx: 23, dz: -24 }], objective: [0, 0],
  killPlane: 10,
  fracture: { name: "Sandstorm", brief: "A wall of sand rolls down the canyon: sight drops to a few metres and the bridge's blast shields rise.", first: 90, every: 150, length: 25, warn: 10, visibility: 0.5 },
  modes: MODES,
};

/* ---------------- Verdant Ruins ---------------- */
// Eldergrove: an overgrown temple complex on a forest plateau, 104 x 88 m, morning sun slanting through the canopy (the
// owner's world reference 06: moss and vines on cut stone, a great stone arch, glyph monoliths glowing cyan, waterfalls
// pouring into a chasm). A shallow stream (half a metre down, wade it anywhere) crosses the map at z 0 and pours off the
// west edge into the chasm; three lanes:
//  west   the Forest Trail: old trees, boulders and a fallen log, and the Waterfall Path, a rock shelf 3.5 m up over the
//         chasm beside the falls, climbed by steps from your spawn
//  mid    the Ruined Courtyard round the old stone footbridge (zone B): the great arch over its approach, broken columns,
//         glyph monoliths, low ruin walls
//  east   your Temple: roofless walls 6 m high, an altar dais, a rampart along its east wall up a stair (zone A inside)
// Their side is the same turned round the centre.
const VR_GROUND: ArenaRoof[] = [
  { id: "glade-n", name: "North Glade", x0: -52, x1: 52, z0: 3, z1: 44, top: 20 },
  { id: "glade-s", name: "South Glade", x0: -52, x1: 52, z0: -44, z1: -3, top: 20 },
  { id: "stream", name: "The Stream", x0: -52, x1: 52, z0: -3, z1: 3, top: 19.5 },
  { id: "footbridge", name: "Old Footbridge", x0: -3, x1: 3, z0: -3, z1: 3, top: 20 },
];
const VR_ROOFS_HALF: ArenaRoof[] = [
  { id: "shelf", name: "Waterfall Path", x0: -52, x1: -43, z0: 10, z1: 28, top: 23.5 },
  { id: "rampart", name: "Temple Rampart", x0: 28, x1: 32, z0: 14, z1: 32, top: 24 },
  { id: "altar", name: "Altar Dais", x0: 18, x1: 24, z0: 17, z1: 22, top: 20.5 },
];
const VR_WALKS_HALF: ArenaWalk[] = [
  // the rock steps up to the Waterfall Path from your spawn
  { id: "shelf-steps", x: -47.5, z: 33, along: "z", length: 10, width: 4, top: 23.5, topB: 20, rails: false },
  // the stair inside the temple up to the rampart
  { id: "rampart-stair", x: 24, z: 26.5, along: "x", length: 8, width: 3, top: 20, topB: 24, rails: false },
];
const VR_LEDGES_HALF: ArenaWall[] = [
  // the Temple: roofless walls, doors to the stream, your spawn and the courtyard
  ...ring(12, 32, 14, 32, 19.5, 26, [{ side: "n", from: 19, to: 23 }, { side: "s", from: 15, to: 18 }, { side: "w", from: 22, to: 26 }]),
  // the rampart's face over the temple floor, open where its stair arrives
  { ax: 28, az: 14, bx: 28, bz: 25, base: 19.5, top: 24 }, { ax: 28, az: 28, bx: 28, bz: 32, base: 19.5, top: 24 },
  // the Waterfall Path's stone face over the trail
  { ax: -43, az: 10, bx: -43, bz: 28, base: 19.5, top: 23.5 },
  // broken ruin walls: waist and chest high
  { ax: -10, az: 8, bx: -4, bz: 8, base: 19.5, top: 21.3 },
  { ax: 4, az: 16, bx: 4, bz: 22, base: 19.5, top: 22.2 },
  { ax: -18, az: 26, bx: -12, bz: 26, base: 19.5, top: 21.5 },
];
const VR_COVER_HALF: ArenaCover[] = [
  // the spawn screen: an old wall
  { id: "spawn-wall", kind: "wall", x: -20, z: 36.5, w: 8, d: 0.8, h: 3 },
  // the Forest Trail: old trees, boulders, a fallen log
  { id: "tree-1", kind: "tree", x: -36, z: 16, w: 1.2, d: 1.2, h: 9 },
  { id: "tree-2", kind: "tree", x: -30, z: 24, w: 1.4, d: 1.4, h: 10 },
  { id: "tree-3", kind: "tree", x: -22, z: 13, w: 1.1, d: 1.1, h: 8 },
  { id: "tree-4", kind: "tree", x: -16, z: 20, w: 1.3, d: 1.3, h: 9 },
  { id: "tree-5", kind: "tree", x: -38, z: 34, w: 1.2, d: 1.2, h: 9 },
  { id: "tree-6", kind: "tree", x: -8, z: 31, w: 1.1, d: 1.1, h: 8 },
  { id: "tree-7", kind: "tree", x: 42, z: 9, w: 1.3, d: 1.3, h: 9 },
  { id: "tree-8", kind: "tree", x: 44, z: 37, w: 1.2, d: 1.2, h: 9 },
  { id: "tree-9", kind: "tree", x: 6, z: 38, w: 1.1, d: 1.1, h: 8 },
  { id: "boulder-1", kind: "rock", x: -21, z: 6, w: 2.6, d: 2, h: 1.4 },
  { id: "boulder-2", kind: "rock", x: 36, z: 6, w: 2.4, d: 2.2, h: 1.3 },
  { id: "boulder-3", kind: "rock", x: -40, z: 5.5, w: 2.2, d: 1.8, h: 1.2 },
  { id: "log", kind: "log", x: -29, z: 8.5, w: 6, d: 1, h: 0.9 },
  // the Ruined Courtyard: the great arch's two piers over the approach, broken columns, the glyph monoliths
  { id: "arch-w", kind: "arch", x: -6.5, z: 9, w: 2, d: 2, h: 7 },
  { id: "arch-e", kind: "arch", x: 6.5, z: 9, w: 2, d: 2, h: 7 },
  { id: "column-w", kind: "pillar", x: -5, z: 4.5, w: 1, d: 1, h: 4 },
  { id: "column-e", kind: "pillar", x: 5.5, z: 5, w: 1, d: 1, h: 2.4 },
  { id: "column-n", kind: "pillar", x: -2, z: 15, w: 1, d: 1, h: 3.2 },
  { id: "glyph-w", kind: "monolith", x: -13, z: 5.5, w: 1.4, d: 1.4, h: 5 },
  { id: "glyph-e", kind: "monolith", x: 12, z: 12, w: 1.4, d: 1.4, h: 5.5 },
  // the Temple: rubble by the altar, a fallen block on the rampart
  { id: "temple-rubble", kind: "rock", x: 15, z: 18, w: 2, d: 1.6, h: 1.1 },
  { id: "rampart-block", kind: "rock", x: 30, z: 19, w: 1.6, d: 1.4, h: 1 },
];
const VR_SHIFTERS_HALF: ArenaShifter[] = [
  // roots burst up across the ford in the spore storm
  { id: "roots", x: 7, z: 0, w: 1, d: 5, h: 2.2, phase: "down" },
];

export const VERDANT_RUINS: KillboxArena = {
  id: "verdant-ruins", name: "Verdant Ruins", region: "Eldergrove · Ancient Forest Ruins", size: "large",
  blurb: "An overgrown temple complex on a forest plateau, split by a shallow stream that pours off the edge into a chasm. Fight through the Forest Trail and up the Waterfall Path, across the Ruined Courtyard under the great arch and the glyph monoliths, or hold your Temple and its rampart. In a spore storm sight drops and roots burst up across the ford.",
  site: { x: 3800, z: 1180 }, base: BASE, look: "verdant-ruins",
  roofs: [...VR_GROUND, ...roofs(VR_ROOFS_HALF)],
  walks: walks(VR_WALKS_HALF), cover: cover(VR_COVER_HALF), ledges: walls(VR_LEDGES_HALF), shifters: shifters(VR_SHIFTERS_HALF),
  spawns: {
    us: [[-34, 40], [-16, 41], [0, 41], [14, 40], [36, 40], [-46, 41]],
    them: [[34, -40], [16, -41], [0, -41], [-14, -40], [-36, -40], [46, -41]],
  },
  zones: [{ id: "A", dx: 17, dz: 27 }, { id: "B", dx: 0, dz: 0 }, { id: "C", dx: -17, dz: -27 }], objective: [0, 0],
  killPlane: 10,
  fracture: { name: "Spore Storm", brief: "The grove exhales: a storm of spores drops sight to a few metres and roots burst up across the ford.", first: 90, every: 150, length: 25, warn: 10, visibility: 0.55 },
  modes: MODES,
};

/* ---------------- Frost Spire ---------------- */
// Frostveil: an arctic research complex on a snowfield under mountains, 112 x 92 m, a low winter sun. Indoor and outdoor
// fights on three lanes (the map's card on docs/reference/pvp-arena-series.png):
//  west   your Research Lab (zone A): a roofed building (its roof is looks only, out of reach), two labs split by a wall,
//         benches to fight over, doors to the snowfield, your spawn and the flank
//  mid    the frozen lake (zone B): open ice round a comms mast, drifts, supply crates and barriers
//  east   the Dish Deck, 4.5 m up with the big satellite dish, a stair from your spawn and steps down to the mid; below it
//         the Ice Tunnel, a covered corridor along the east edge to the centre line
// Their side is the same turned round the centre. In a blizzard sight drops to metres and the lab's blast door seals.
const FS_HALF_ROOFS: ArenaRoof[] = [
  { id: "dish-deck", name: "Dish Deck", x0: 18, x1: 36, z0: 16, z1: 30, top: 24.5 },
];
const FS_WALKS_HALF: ArenaWalk[] = [
  { id: "deck-stair", x: 32, z: 35, along: "z", length: 10, width: 4, top: 24.5, topB: 20, rails: true },
  { id: "deck-steps", x: 14, z: 20, along: "x", length: 8, width: 3, top: 20, topB: 24.5, rails: true },
];
const FS_LEDGES_HALF: ArenaWall[] = [
  // the Research Lab: 6 m walls, doors to the mid, your spawn, the flank and the deck side; a wall between its two labs
  ...ring(-42, -18, 12, 30, 19.5, 26, [{ side: "n", from: -26, to: -22 }, { side: "s", from: -34, to: -30 }, { side: "w", from: 22, to: 25 }, { side: "e", from: 18, to: 22 }]),
  { ax: -30, az: 12, bx: -30, bz: 19, base: 19.5, top: 26 }, { ax: -30, az: 23, bx: -30, bz: 30, base: 19.5, top: 26 },
  // the Dish Deck: walled from below, open where its stair and steps arrive, a rail round its top
  ...ring(18, 36, 16, 30, 19.5, 24.5, [{ side: "s", from: 30, to: 34 }, { side: "w", from: 18.5, to: 21.5 }]),
  { ax: 18, az: 16, bx: 36, bz: 16, base: 24.4, top: 25.6 },
  // the Ice Tunnel along the east edge
  { ax: 44, az: 2, bx: 44, bz: 30, base: 19.5, top: 24 }, { ax: 50, az: 2, bx: 50, bz: 30, base: 19.5, top: 24 },
];
const FS_COVER_HALF: ArenaCover[] = [
  // your spawn
  { id: "spawn-container", kind: "container", x: -6, z: 37, w: 6, d: 2.4, h: 2.6 },
  { id: "spawn-barrier", kind: "barrier", x: 20, z: 40.5, w: 4, d: 1, h: 1.2 },
  // the Research Lab: benches in both labs, crates outside its north door
  { id: "bench-w1", kind: "console", x: -37, z: 16, w: 3, d: 1, h: 1.1 },
  { id: "bench-w2", kind: "console", x: -37, z: 26, w: 3, d: 1, h: 1.1 },
  { id: "bench-e1", kind: "console", x: -24.5, z: 27, w: 3, d: 1, h: 1.1 },
  { id: "bench-e2", kind: "console", x: -21.5, z: 15.5, w: 1, d: 3, h: 1.1 },
  { id: "lab-crates", kind: "crate", x: -28, z: 8, w: 1.6, d: 1.6, h: 1.2 },
  // the frozen lake: the comms mast, drifts, supply crates, barriers, a fuel tank
  { id: "mast", kind: "pillar", x: 0, z: 16, w: 1.2, d: 1.2, h: 7 },
  { id: "lake-crates", kind: "crate", x: -8, z: 8, w: 1.6, d: 1.6, h: 1.2 },
  { id: "mid-crates", kind: "crate", x: 9, z: 12, w: 2, d: 2, h: 1.3 },
  { id: "drift-w", kind: "rock", x: -15, z: 4, w: 3, d: 2, h: 1.3 },
  { id: "lake-barrier", kind: "barrier", x: 3, z: 5, w: 3, d: 1, h: 1.2 },
  { id: "fuel-tank", kind: "tank", x: 15, z: 6, w: 3, d: 3, h: 3 },
  // the Dish Deck: the dish on its pedestal, a console
  { id: "dish", kind: "dish", x: 31, z: 25, w: 3, d: 3, h: 3 },
  { id: "deck-console", kind: "console", x: 22, z: 19, w: 2, d: 1, h: 1.1 },
  // the Ice Tunnel: crates down its length
  { id: "tunnel-crate-s", kind: "crate", x: 47, z: 11, w: 1.4, d: 1.4, h: 1.2 },
  { id: "tunnel-crate-n", kind: "crate", x: 47, z: 23, w: 1.4, d: 1.4, h: 1.2 },
  // the flanks
  { id: "east-container", kind: "container", x: 46, z: 36, w: 2.4, d: 6, h: 2.6 },
  { id: "west-drift", kind: "rock", x: -50, z: 12, w: 2.6, d: 2.2, h: 1.4 },
  { id: "west-crates", kind: "crate", x: -48, z: 36, w: 2, d: 2, h: 1.3 },
];
const FS_SHIFTERS_HALF: ArenaShifter[] = [
  // the lab's blast door seals in a blizzard
  { id: "lab-blast-door", x: -18, z: 20, w: 0.6, d: 4, h: 3, phase: "down" },
];

export const FROST_SPIRE: KillboxArena = {
  id: "frost-spire", name: "Frost Spire", region: "Frostveil · Arctic Research Complex", size: "large",
  blurb: "An arctic research complex on a snowfield under the mountains. Fight room to room through the Research Lab, across the open frozen lake round the comms mast, up on the Dish Deck under the great satellite dish, or down the covered Ice Tunnel on the flank. In a blizzard sight drops to metres and the lab's blast door seals.",
  site: { x: 4100, z: 1180 }, base: BASE, look: "frost-spire",
  roofs: [{ id: "snowfield", name: "Snowfield", x0: -56, x1: 56, z0: -46, z1: 46, top: 20 }, ...roofs(FS_HALF_ROOFS)],
  walks: walks(FS_WALKS_HALF), cover: cover(FS_COVER_HALF), ledges: walls(FS_LEDGES_HALF), shifters: shifters(FS_SHIFTERS_HALF),
  spawns: {
    us: [[-36, 42], [-18, 42], [0, 42], [14, 43], [38, 42], [-50, 41]],
    them: [[36, -42], [18, -42], [0, -42], [-14, -43], [-38, -42], [50, -41]],
  },
  zones: [{ id: "A", dx: -24, dz: 21 }, { id: "B", dx: 0, dz: 0 }, { id: "C", dx: 24, dz: -21 }], objective: [0, 0],
  killPlane: 10,
  fracture: { name: "Blizzard", brief: "A blizzard comes down off the peaks: sight drops to a few metres and the lab's blast door seals.", first: 90, every: 150, length: 25, warn: 10, visibility: 0.4 },
  modes: MODES,
};

/* ---------------- Azure Isles ---------------- */
// An island resort round a yacht marina, 112 x 92 m, midday sun (the owner's world references 15 tropical cove, 11 marina,
// 16/17 shore water: white sand, turquoise shallows over sand with dark boulders, leaning palms; wooden piers on pilings,
// moored boats, a promenade with café umbrellas). The marina basin (deep water: a fall is a drowning) fills the middle;
// three lanes:
//  west   your Beachfront: sand, a beach bar, loungers and palms, the shallows to wade along the sea edge
//  mid    the marina: the main pier across the basin (zone B) and finger piers among the moored boats
//  east   your Resort (zone A): the lobby (a roofed room), and beside it the pool terrace 4 m up with a wading pool,
//         stairs from your spawn and from the marina
// Their side is the same turned round the centre. In a storm surge sight drops and the pier's storm gates close.
const AI_GROUND: ArenaRoof[] = [
  { id: "shore-n", name: "North Shore", x0: -48, x1: 56, z0: 10, z1: 46, top: 20 },
  { id: "shallows-n", name: "Shallows", x0: -56, x1: -48, z0: 10, z1: 46, top: 19.5 },
  { id: "shore-s", name: "South Shore", x0: -56, x1: 48, z0: -46, z1: -10, top: 20 },
  { id: "shallows-s", name: "Shallows", x0: 48, x1: 56, z0: -46, z1: -10, top: 19.5 },
  { id: "quay-w", name: "West Quay", x0: -48, x1: -20, z0: -10, z1: 10, top: 20 },
  { id: "shallows-w", name: "Shallows", x0: -56, x1: -48, z0: -10, z1: 10, top: 19.5 },
  { id: "quay-e", name: "East Quay", x0: 20, x1: 48, z0: -10, z1: 10, top: 20 },
  { id: "shallows-e", name: "Shallows", x0: 48, x1: 56, z0: -10, z1: 10, top: 19.5 },
  { id: "pier", name: "Main Pier", x0: -3, x1: 3, z0: -10, z1: 10, top: 20 },
];
const AI_ROOFS_HALF: ArenaRoof[] = [
  { id: "finger-a", name: "Finger Pier", x0: -14, x1: -12.5, z0: 1, z1: 10, top: 20 },
  { id: "finger-b", name: "Finger Pier", x0: 8, x1: 9.5, z0: 2, z1: 10, top: 20 },
  // the pool terrace round its wading pool
  { id: "terrace-s", name: "Pool Terrace", x0: 28, x1: 42, z0: 14, z1: 20, top: 24 },
  { id: "terrace-n", name: "Pool Terrace", x0: 28, x1: 42, z0: 28, z1: 32, top: 24 },
  { id: "terrace-w", name: "Pool Terrace", x0: 28, x1: 32, z0: 20, z1: 28, top: 24 },
  { id: "terrace-e", name: "Pool Terrace", x0: 40, x1: 42, z0: 20, z1: 28, top: 24 },
  { id: "pool", name: "Infinity Pool", x0: 32, x1: 40, z0: 20, z1: 28, top: 23.5 },
];
const AI_WALKS_HALF: ArenaWalk[] = [
  { id: "terrace-stair", x: 38, z: 36, along: "z", length: 8, width: 3, top: 24, topB: 20, rails: true },
  { id: "marina-stair", x: 34, z: 10, along: "z", length: 8, width: 3, top: 20, topB: 24, rails: true },
];
const AI_LEDGES_HALF: ArenaWall[] = [
  // the Resort lobby: 6 m walls, doors to the marina, the promenade and your spawn
  ...ring(14, 28, 18, 32, 19.5, 26, [{ side: "w", from: 22, to: 26 }, { side: "s", from: 18, to: 22 }, { side: "n", from: 20, to: 24 }]),
  // the terrace: solid under, glass balustrade round its top, open where its stairs arrive
  ...ring(28, 42, 14, 32, 19.5, 24, []),
  { ax: 28, az: 14, bx: 32.5, bz: 14, base: 23.9, top: 25.1 }, { ax: 35.5, az: 14, bx: 42, bz: 14, base: 23.9, top: 25.1 },
  { ax: 42, az: 14, bx: 42, bz: 32, base: 23.9, top: 25.1 },
  { ax: 28, az: 32, bx: 36.5, bz: 32, base: 23.9, top: 25.1 }, { ax: 39.5, az: 32, bx: 42, bz: 32, base: 23.9, top: 25.1 },
];
const AI_COVER_HALF: ArenaCover[] = [
  // your spawn: a hedge and a planter
  { id: "spawn-hedge", kind: "wall", x: 18, z: 38.5, w: 6, d: 1, h: 2.2 },
  { id: "spawn-planter", kind: "planter", x: -8, z: 38, w: 3, d: 1.2, h: 1 },
  // the promenade: planters, crates at the quay edge
  { id: "prom-planter-a", kind: "planter", x: 6, z: 16, w: 2.4, d: 1.2, h: 1 },
  { id: "prom-planter-b", kind: "planter", x: -10, z: 21, w: 2.4, d: 1.2, h: 1 },
  { id: "quay-crates-a", kind: "crate", x: 10, z: 12.5, w: 1.6, d: 1.6, h: 1.2 },
  { id: "quay-crates-b", kind: "crate", x: -6, z: 12.5, w: 1.4, d: 1.4, h: 1.1 },
  { id: "quay-bollard", kind: "crate", x: 26, z: 4, w: 1.6, d: 1.6, h: 1.2 },
  // the pier: dock crates
  { id: "pier-crate", kind: "crate", x: -1, z: 4, w: 1.2, d: 1.2, h: 1.1 },
  // the lobby: the reception desk, a sofa
  { id: "reception", kind: "console", x: 21, z: 22, w: 4, d: 1, h: 1.1 },
  { id: "sofa", kind: "lounger", x: 17, z: 29, w: 2.2, d: 0.9, h: 0.8 },
  // the terrace: loungers by the pool, the pool bar
  { id: "terrace-lounger-a", kind: "lounger", x: 30, z: 17, w: 0.8, d: 2, h: 0.5 },
  { id: "terrace-lounger-b", kind: "lounger", x: 36, z: 30, w: 2, d: 0.8, h: 0.5 },
  { id: "pool-bar", kind: "bar", x: 40.5, z: 16.5, w: 2.4, d: 1.4, h: 1.2 },
  // the Beachfront: the beach bar, loungers, palms, boulders in the shallows
  { id: "beach-bar", kind: "bar", x: -38, z: 24, w: 4, d: 2, h: 1.2 },
  { id: "palm-a", kind: "palm", x: -44, z: 14, w: 0.7, d: 0.7, h: 7 },
  { id: "palm-b", kind: "palm", x: -30, z: 36, w: 0.7, d: 0.7, h: 7 },
  { id: "palm-c", kind: "palm", x: -46, z: 32, w: 0.7, d: 0.7, h: 7 },
  { id: "palm-d", kind: "palm", x: -24, z: 13, w: 0.7, d: 0.7, h: 7 },
  { id: "palm-e", kind: "palm", x: 12, z: 35, w: 0.7, d: 0.7, h: 7 },
  { id: "lounger-a", kind: "lounger", x: -34, z: 15, w: 0.8, d: 2, h: 0.5 },
  { id: "lounger-b", kind: "lounger", x: -31, z: 15, w: 0.8, d: 2, h: 0.5 },
  { id: "lounger-c", kind: "lounger", x: -40, z: 38, w: 0.8, d: 2, h: 0.5 },
  { id: "rock-a", kind: "rock", x: -52, z: 22, w: 2.4, d: 2, h: 1.2 },
  { id: "rock-b", kind: "rock", x: -53, z: 36, w: 2, d: 1.8, h: 1.1 },
  { id: "rock-c", kind: "rock", x: -51, z: 4, w: 2.2, d: 2, h: 1.2 },
];
const AI_SHIFTERS_HALF: ArenaShifter[] = [
  // the pier's storm gate closes in a surge
  { id: "pier-gate", x: 0, z: 9.4, w: 6, d: 0.6, h: 2.5, phase: "down" },
];

export const AZURE_ISLES: KillboxArena = {
  id: "azure-isles", name: "Azure Isles", region: "Azure Isles · Coastal Resort Complex", size: "large",
  blurb: "An island resort round a yacht marina. Fight along the Beachfront and its shallows, across the main pier and the finger piers among the moored boats, or hold your Resort lobby and its pool terrace. In a storm surge sight drops and the pier's storm gates close.",
  site: { x: 4400, z: 1180 }, base: BASE, look: "azure-isles",
  roofs: [...AI_GROUND, ...roofs(AI_ROOFS_HALF)],
  walks: walks(AI_WALKS_HALF), cover: cover(AI_COVER_HALF), ledges: walls(AI_LEDGES_HALF), shifters: shifters(AI_SHIFTERS_HALF),
  spawns: {
    us: [[-40, 42], [-20, 42], [0, 42], [16, 43], [30, 43], [48, 40]],
    them: [[40, -42], [20, -42], [0, -42], [-16, -43], [-30, -43], [-48, -40]],
  },
  zones: [{ id: "A", dx: 21, dz: 26 }, { id: "B", dx: 0, dz: 0 }, { id: "C", dx: -21, dz: -26 }], objective: [0, 0],
  killPlane: 10,
  fracture: { name: "Storm Surge", brief: "A squall comes in off the sea: sight drops and the pier's storm gates slam shut.", first: 90, every: 150, length: 25, warn: 10, visibility: 0.6 },
  modes: MODES,
};

/* ---------------- Shattered Expanse ---------------- */
// The Fracture: an unstable reality zone, 112 x 92 m of floating rock platforms over the void (a fall is a death), under a
// violet storm (the map's card on docs/reference/pvp-arena-series.png; the rock and the glowing fissures from the owner's
// world reference 18, lava badlands, in the Fracture's violet). A ring of platforms round the core:
//  core   the Fracture Core (zone B): a broad platform under the standing ring, four spokes out to the platforms
//  west   your Floating Platform (zone A) with a raised basalt shelf up a ramp, a shard walkway along the west edge to
//         their side
//  east   the Gravity Shift Zone: a platform with a raised crescent of rock, and the long Shard Walkway straight from your
//         spawn to the core between them
// Their side is the same turned round the centre. When reality shifts sight drops and shard walls rise across the
// walkways.
const SE_HALF_ROOFS: ArenaRoof[] = [
  { id: "spawn-plat", name: "Spawn Platform", x0: -22, x1: 22, z0: 34, z1: 46, top: 20 },
  { id: "floating-plat", name: "Floating Platform", x0: -46, x1: -24, z0: 6, z1: 32, top: 20 },
  { id: "gravity-plat", name: "Gravity Shift Zone", x0: 24, x1: 46, z0: 6, z1: 30, top: 20 },
  { id: "walk-spawn-w", name: "Shard Walkway", x0: -28, x1: -22, z0: 30, z1: 38, top: 20 },
  { id: "walk-spawn-e", name: "Shard Walkway", x0: 22, x1: 28, z0: 28, z1: 38, top: 20 },
  { id: "walk-spawn-core", name: "Shard Walkway", x0: -2.5, x1: 2.5, z0: 12, z1: 34, top: 20 },
  { id: "spoke-w", name: "Core Spoke", x0: -24, x1: -12, z0: 6, z1: 11, top: 20 },
  { id: "spoke-e", name: "Core Spoke", x0: 12, x1: 24, z0: 6, z1: 11, top: 20 },
  { id: "walk-edge", name: "Edge Walkway", x0: -38, x1: -32, z0: -6, z1: 6, top: 20 },
  { id: "basalt-shelf", name: "Basalt Shelf", x0: -43, x1: -35, z0: 20, z1: 30, top: 23.5 },
  { id: "crescent", name: "Crescent", x0: 37, x1: 45, z0: 8, z1: 17, top: 23 },
  // the card's height: a ruined tower of rock on each side platform, 6 m up a long ramp, looking over the core
  { id: "float-tower", name: "Shattered Tower", x0: -34, x1: -28, z0: 26, z1: 32, top: 26 },
  { id: "grav-tower", name: "Gravity Spire", x0: 38, x1: 45, z0: 21, z1: 29, top: 26 },
];
const SE_WALKS_HALF: ArenaWalk[] = [
  { id: "shelf-ramp", x: -39, z: 16, along: "z", length: 8, width: 4, top: 20, topB: 23.5, rails: false },
  { id: "crescent-ramp", x: 33, z: 12.5, along: "x", length: 8, width: 4, top: 20, topB: 23, rails: false },
  { id: "float-tower-ramp", x: -31, z: 19.5, along: "z", length: 13, width: 4, top: 20, topB: 26, rails: false },
  { id: "grav-tower-ramp", x: 32, z: 25, along: "x", length: 12, width: 4, top: 20, topB: 26, rails: false },
];
const SE_COVER_HALF: ArenaCover[] = [
  // the Fracture Core: the ring's two piers, shards and boulders round it
  { id: "ring-pier", kind: "arch", x: -9, z: 0, w: 2, d: 2.6, h: 3 },
  { id: "core-shards", kind: "shard", x: -4, z: 7, w: 1.6, d: 1.6, h: 2.2 },
  { id: "core-rock", kind: "rock", x: 5, z: 6, w: 2.6, d: 2, h: 1.4 },
  // your spawn platform
  { id: "spawn-rock-w", kind: "rock", x: -12, z: 38, w: 3, d: 1.6, h: 1.6 },
  { id: "spawn-pillar", kind: "pillar", x: 12, z: 38.5, w: 1.6, d: 1.6, h: 3.5 },
  // the Floating Platform: boulders, a monolith, shards; crates of rock on the shelf
  { id: "float-monolith", kind: "monolith", x: -26, z: 24, w: 1.6, d: 1.6, h: 5.5 },
  { id: "float-rock-a", kind: "rock", x: -36, z: 9, w: 2.8, d: 2.2, h: 1.4 },
  { id: "float-shards", kind: "shard", x: -26, z: 12, w: 1.8, d: 1.8, h: 2.4 },
  { id: "tower-rock-w", kind: "rock", x: -32.5, z: 30.5, w: 2, d: 1.4, h: 1.1 },
  { id: "shelf-rock", kind: "rock", x: -38, z: 27, w: 2, d: 1.6, h: 1.1 },
  // the Gravity Shift Zone: shards, a pillar, boulders; a rock on the crescent
  { id: "grav-shards", kind: "shard", x: 30, z: 18.5, w: 2, d: 2, h: 2.6 },
  { id: "grav-pillar", kind: "pillar", x: 34, z: 20, w: 1.6, d: 1.6, h: 3.2 },
  { id: "tower-rock-e", kind: "rock", x: 43.5, z: 27.5, w: 2, d: 1.4, h: 1.1 },
  { id: "grav-rock", kind: "rock", x: 28, z: 9, w: 2.4, d: 2, h: 1.3 },
  { id: "crescent-rock", kind: "rock", x: 41, z: 14, w: 1.8, d: 1.4, h: 1 },
  // a shard on the long walkway, and one on the edge walkway
  { id: "walk-shard", kind: "shard", x: 0.8, z: 22, w: 1.2, d: 1.2, h: 1.6 },
  { id: "edge-shard", kind: "shard", x: -34.5, z: 2, w: 1.2, d: 1.2, h: 1.6 },
];
const SE_SHIFTERS_HALF: ArenaShifter[] = [
  // shard walls rise across the walkways when reality shifts
  { id: "shift-walk", x: 0, z: 17, w: 5, d: 0.8, h: 2.6, phase: "down" },
  { id: "shift-spoke", x: 18, z: 8.5, w: 0.8, d: 5, h: 2.6, phase: "down" },
];

export const SHATTERED_EXPANSE: KillboxArena = {
  id: "shattered-expanse", name: "Shattered Expanse", region: "The Fracture · Unstable Reality Zone", size: "large",
  blurb: "Floating platforms of shattered rock over the void, round the Fracture Core and its standing ring. Fight across the long Shard Walkway, hold your Floating Platform, its basalt shelf and the Shattered Tower, or the raised crescent and the Gravity Spire in the Gravity Shift Zone; the edge walkways lead round to their side. When reality shifts sight drops and shard walls rise across the walkways.",
  site: { x: 4700, z: 1180 }, base: BASE, look: "shattered-expanse",
  roofs: [{ id: "core", name: "Fracture Core", x0: -12, x1: 12, z0: -12, z1: 12, top: 20 }, ...roofs(SE_HALF_ROOFS)],
  walks: walks(SE_WALKS_HALF), cover: cover(SE_COVER_HALF), ledges: [], shifters: shifters(SE_SHIFTERS_HALF),
  spawns: {
    us: [[-16, 42], [-6, 42], [6, 42], [16, 42], [-19, 44], [19, 44]],
    them: [[16, -42], [6, -42], [-6, -42], [-16, -42], [19, -44], [-19, -44]],
  },
  zones: [{ id: "A", dx: -34, dz: 18 }, { id: "B", dx: 0, dz: 0 }, { id: "C", dx: 34, dz: -18 }], objective: [0, 0],
  killPlane: 10,
  fracture: { name: "Reality Shift", brief: "The Fracture convulses: sight drops and shard walls tear up across the walkways.", first: 90, every: 150, length: 25, warn: 10, visibility: 0.6 },
  modes: MODES,
};

export const SERIES = [NEON_SKYLINE, SOLARA_CANYON, VERDANT_RUINS, FROST_SPIRE, AZURE_ISLES, SHATTERED_EXPANSE] as const;

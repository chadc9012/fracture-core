import { HOLLOW_STAR_SITE } from "./hollow-star-site";
import { ASHEN_CHOIR_SITE } from "./ashen-choir-site";
import { CRASH_SITE, trailMask } from "./verdant";
import { districtDeckAt } from "./district-decks";
import { forestRelief, openWoods, IMPACT_PIT } from "./forest-relief";
import { AUTHORED_CENTRES, legacyShifts, REGIONS, WORLD_RADIUS, BASE_WORLD_REGIONS, BASE_WORLD_RADIUS, WORLD_SCALE, HEIGHT_K, NEON_SITE, NEON_FLAT, NEON_FADE, NEXUS_SUBURB, RIVERDALE } from "./world";
import { LANES, ROAD_SAMPLES, laneSamples, distanceToRoad } from "./lanes";
import { coastShape } from "./coastline";
import { STRAIT_DEPTH, straitCeiling } from "./continent-borders";
import { wetnessAt, wetTint } from "./wetness";
import { warpedDistance, jitteredSlope, pitSoilWeight, pitRimWeight, PIT_SOIL, PIT_RIM, bankFringe, hueDrift } from "./ground-blend";
import { buildWaterNetwork, carveTarget, carveWeight, RIVER_SCALE, type RiverPoint, type WaterNetwork } from "./rivers";

/* ------------------------------------------------------------------
 * Heightmap: seeded value noise (fbm) + per-region biome profiles.
 * heightAt() is the single source of truth — the mesh, prop scatter,
 * the player, vehicles and AI all sample the same function.
 * ------------------------------------------------------------------ */

export const WATER_LEVEL = -2.5;

function hash2(x: number, y: number) {
  let h = Math.imul(x | 0, 374761393) ^ Math.imul(y | 0, 668265263);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}

function smooth(t: number) {
  return t * t * (3 - 2 * t);
}

function vnoise(x: number, y: number) {
  const xi = Math.floor(x);
  const yi = Math.floor(y);
  const tx = smooth(x - xi);
  const ty = smooth(y - yi);
  const a = hash2(xi, yi);
  const b = hash2(xi + 1, yi);
  const c = hash2(xi, yi + 1);
  const d = hash2(xi + 1, yi + 1);
  return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty;
}

export function fbm(x: number, y: number, octaves = 4) {
  let sum = 0;
  let amp = 1;
  let norm = 0;
  let f = 1;
  for (let i = 0; i < octaves; i++) {
    sum += vnoise(x * f, y * f) * amp;
    norm += amp;
    amp *= 0.5;
    f *= 2.05;
  }
  return sum / norm;
}

function ridged(x: number, y: number) {
  return 1 - Math.abs(fbm(x, y, 3) * 2 - 1);
}

export function smoothstep(edge0: number, edge1: number, x: number) {
  const t = Math.min(1, Math.max(0, (x - edge0) / (edge1 - edge0)));
  return t * t * (3 - 2 * t);
}

/** biome weight 1 at the region centre, 0 at the rim */
function weight(d: number, radius: number) {
  return 1 - smoothstep(0.15, 1.05, d / radius);
}

/** the original-size landform, evaluated in BASE coordinates (world position / WORLD_SCALE) */
function baseNaturalHeightAt(nx: number, nz: number): number {
  // evaluated where this ground was authored (world.ts legacyShifts): regions moved to the map boards keep their land,
  // and the ground between them cross-fades the neighbouring landforms
  let h = 0;
  for (const s of legacyShifts(nx, nz)) h += s.w * authoredLandform(nx - s.dx, nz - s.dz);
  // coastline: sink the terrain into the ocean at the world rim (in the new layout's coordinates); bays and sounds cut in
  // wherever no region needs the land, so the continent has a fractured, board-like shore instead of a perfect disc
  const d = Math.hypot(nx, nz) + coastBite(nx, nz);
  const coast = 1 - smoothstep(BASE_WORLD_RADIUS * 0.78, BASE_WORLD_RADIUS * 1.02, d);
  return h * coast - (1 - coast) * 16;
}

/** how far (base units) the sea reaches in past the plain rim at (x, z): large, slow bays between regions, none within reach of a
 * region's land (its radius plus a 30% shore), and nothing near the centre of the world. Pure. */
export function coastBite(x: number, z: number): number {
  let keep = 0;
  for (const r of BASE_WORLD_REGIONS) {
    const e = (Math.hypot(x - r.x, z - r.z) - r.radius * 1.3) / (r.radius * 0.5);
    keep = Math.max(keep, 1 - smoothstep(0, 1, e));
  }
  if (keep >= 1) return 0;
  const rim = smoothstep(BASE_WORLD_RADIUS * 0.45, BASE_WORLD_RADIUS * 0.7, Math.hypot(x, z));
  const bay = smoothstep(0.42, 0.62, fbm(x * 0.018 + 211, z * 0.018 - 97, 3));
  const inlet = smoothstep(0.55, 0.7, fbm(x * 0.05 - 33, z * 0.05 + 141, 2)) * 0.35;
  return (bay + inlet) * BASE_WORLD_RADIUS * 0.32 * rim * (1 - keep);
}

/** the landform as authored (base coordinates of the original layout) */
function authoredLandform(x: number, z: number): number {
  // rolling base terrain
  let h = fbm(x * 0.011, z * 0.011, 4) * 16 - 2;
  h += (fbm(x * 0.05 + 40, z * 0.05 - 20, 2) - 0.5) * 3;

  for (const r0 of BASE_WORLD_REGIONS) {
    const r = { ...r0, ...(AUTHORED_CENTRES[r0.id] ?? {}) };
    const d = Math.hypot(x - r.x, z - r.z);
    if (d > r.radius * 1.1) continue;
    const w = weight(d, r.radius);
    if (w <= 0) continue;

    switch (r.id) {
      case "frostspire": {
        // tall ridged mountain range
        const m = ridged(x * 0.02, z * 0.02);
        h = h * (1 - w) + w * (18 + m * 58);
        break;
      }
      case "ember": {
        // volcano cone with a crater
        const cone = Math.max(0, 1 - d / (r.radius * 0.85));
        const crater = smoothstep(0, 7, d);
        h = h * (1 - w) + w * (4 + cone * cone * 46 * crater + (1 - crater) * 20);
        break;
      }
      case "solara": {
        // dunes
        const dune = Math.sin(x * 0.06 + z * 0.02) * 3 + Math.sin(z * 0.09) * 2;
        h = h * (1 - w) + w * (5 + dune);
        break;
      }
      case "swamps": {
        // wet lowland, at/below water in places
        const wet = fbm(x * 0.07 - 12, z * 0.07 + 8, 3);
        h = h * (1 - w) + w * (-1.6 + wet * 4);
        break;
      }
      case "veridan": {
        h = h * (1 - w) + w * (3 + fbm(x * 0.03, z * 0.03, 3) * 8);
        break;
      }
      case "wastelands": {
        // eroded earth with flat-topped buttes: steep strata sides, wind-planed caps
        const butte = smoothstep(0.6, 0.66, fbm(x * 0.028 + 31, z * 0.028 - 7, 2));
        h = h * (1 - w) + w * (2.5 + (fbm(x * 0.04 + 9, z * 0.04, 3) - 0.5) * 6 + butte * 6);
        break;
      }
      case "nexus": {
        // flat city plateau
        const pad = 1 - smoothstep(r.radius * 0.55, r.radius, d);
        h = h * (1 - w) + w * (7 * pad + h * (1 - pad) * 0.4 + 2);
        break;
      }
    }
  }

  return h;
}

/** Heights stretch less than widths so a 4x map keeps big mountains without becoming a wall: K = 1 at scale 1. */
export { HEIGHT_K };
const DETAIL_AMP = WORLD_SCALE === 1 ? 0 : Math.min(4, 1.2 * Math.sqrt(WORLD_SCALE));
/** stretched terrain is gentler per metre; compensate so cliffs still read as cliffs in the ground colour */
const SLOPE_BOOST = Math.sqrt(WORLD_SCALE / HEIGHT_K);
const NEXUS_REGION = REGIONS.find((r) => r.id === "nexus")!;

/** Stretching the landform by WORLD_SCALE also stretches away its small features, so a world-space layer of
 * ~25 m rolls (wavelength >= 12 m for the terrain mesh) puts the walkable-scale undulation back. Kept flat on the
 * city plateau and on the authored forest ground (trail, clearings, crash pad). Zero at WORLD_SCALE 1. */
function detailHeight(x: number, z: number): number {
  if (DETAIL_AMP === 0) return 0;
  const city = smoothstep(NEXUS_REGION.radius * 1.3, NEXUS_REGION.radius * 4, Math.hypot(x - NEXUS_REGION.x, z - NEXUS_REGION.z));
  if (city <= 0) return 0;
  const open = openWoods(x, z);
  if (open <= 0) return 0;
  const suburb = smoothstep(NEXUS_SUBURB.r, NEXUS_SUBURB.r + NEXUS_SUBURB.fade, Math.hypot(x - NEXUS_SUBURB.x, z - NEXUS_SUBURB.z));
  if (suburb <= 0) return 0;
  const town = 1 - riverdaleWeight(x, z);
  if (town <= 0) return 0;
  const arena = (1 - hollowStarWeight(x, z)) * (1 - ashenChoirWeight(x, z)); // the raid arenas are graded level
  if (arena <= 0) return 0;
  return (fbm(x * 0.04 + 11, z * 0.04 - 5, 2) - 0.5) * 2 * DETAIL_AMP * city * open * suburb * arena * town;
}

/** the landform water is traced on: stretched base terrain + forest relief, WITHOUT the small world-space rolls (those would trap streams in pits) */
/** 1 on Neon City's plateau, easing to 0 over NEON_FADE */
export function neonPlateauWeight(x: number, z: number): number {
  const d = Math.hypot(x - NEON_SITE.x, z - NEON_SITE.z);
  return d >= NEON_FLAT + NEON_FADE ? 0 : 1 - smoothstep(NEON_FLAT, NEON_FLAT + NEON_FADE, d);
}
let neonLevel: number | null = null;
/** the level Neon City stands at: the natural ground at its centre, kept clear of the water */
export function neonPlateauLevel(): number {
  if (neonLevel === null) neonLevel = Math.max(WATER_LEVEL + 3, landformAt(NEON_SITE.x, NEON_SITE.z));
  return neonLevel;
}

/** 1 on Nexus City's residential street (world.ts NEXUS_SUBURB), easing to 0 over its fade */
export function suburbWeight(x: number, z: number): number {
  if (WORLD_SCALE === 1) return 0;
  const d = Math.hypot(x - NEXUS_SUBURB.x, z - NEXUS_SUBURB.z);
  return d >= NEXUS_SUBURB.r + NEXUS_SUBURB.fade ? 0 : 1 - smoothstep(NEXUS_SUBURB.r, NEXUS_SUBURB.r + NEXUS_SUBURB.fade, d);
}
/** 1 on the Hollow Star arena (hollow-star-site.ts), easing to 0 over its fade, so the platform and the fight stand on level ground */
export function hollowStarWeight(x: number, z: number): number {
  if (WORLD_SCALE === 1) return 0;
  const d = Math.hypot(x - HOLLOW_STAR_SITE.x, z - HOLLOW_STAR_SITE.z);
  return d >= HOLLOW_STAR_SITE.r + HOLLOW_STAR_SITE.fade ? 0 : 1 - smoothstep(HOLLOW_STAR_SITE.r, HOLLOW_STAR_SITE.r + HOLLOW_STAR_SITE.fade, d);
}
let hollowStarLevel: number | null = null;
export function hollowStarGroundLevel(): number {
  if (hollowStarLevel === null) hollowStarLevel = Math.max(WATER_LEVEL + 2, landformAt(HOLLOW_STAR_SITE.x, HOLLOW_STAR_SITE.z));
  return hollowStarLevel;
}
/** 1 on the Ashen Choir arena (ashen-choir-site.ts), easing to 0 over its fade, so the cathedral floor and the fight stand on level ground */
export function ashenChoirWeight(x: number, z: number): number {
  if (WORLD_SCALE === 1) return 0;
  const d = Math.hypot(x - ASHEN_CHOIR_SITE.x, z - ASHEN_CHOIR_SITE.z);
  return d >= ASHEN_CHOIR_SITE.r + ASHEN_CHOIR_SITE.fade ? 0 : 1 - smoothstep(ASHEN_CHOIR_SITE.r, ASHEN_CHOIR_SITE.r + ASHEN_CHOIR_SITE.fade, d);
}
let ashenChoirLevel: number | null = null;
export function ashenChoirGroundLevel(): number {
  if (ashenChoirLevel === null) ashenChoirLevel = Math.max(WATER_LEVEL + 2, landformAt(ASHEN_CHOIR_SITE.x, ASHEN_CHOIR_SITE.z));
  return ashenChoirLevel;
}
/** 1 on Riverdale's graded ground (world.ts RIVERDALE), easing to 0 over its fade */
export function riverdaleWeight(x: number, z: number): number {
  if (WORLD_SCALE === 1) return 0;
  const d = Math.hypot(x - RIVERDALE.x, z - RIVERDALE.z);
  return d >= RIVERDALE.r + RIVERDALE.fade ? 0 : 1 - smoothstep(RIVERDALE.r, RIVERDALE.r + RIVERDALE.fade, d);
}
let riverdaleLevel: number | null = null;
/** the level Riverdale is graded to: the natural ground at its centre, kept clear of the water */
export function riverdaleGroundLevel(): number {
  if (riverdaleLevel === null) riverdaleLevel = Math.max(WATER_LEVEL + 2, landformAt(RIVERDALE.x, RIVERDALE.z));
  return riverdaleLevel;
}
let suburbLevel: number | null = null;
/** the level the street is graded to: the natural ground at its centre */
export function suburbGroundLevel(): number {
  if (suburbLevel === null) suburbLevel = Math.max(WATER_LEVEL + 2, landformAt(NEXUS_SUBURB.x, NEXUS_SUBURB.z));
  return suburbLevel;
}

/** the landform with Neon City's plateau (and the Nexus residential street) levelled in, so rivers are traced around them */
function smoothHeightAt(x: number, z: number): number {
  return bankHeight(preBankHeight(x, z), x, z);
}
/** the smooth ground before the strait banks */
function preBankHeight(x: number, z: number): number {
  let h = landformAt(x, z);
  const w = neonPlateauWeight(x, z);
  if (w > 0) h += (neonPlateauLevel() - h) * w;
  const s = suburbWeight(x, z);
  if (s > 0) h += (suburbGroundLevel() - h) * s;
  const a = hollowStarWeight(x, z);
  if (a > 0) h += (hollowStarGroundLevel() - h) * a;
  const ac = ashenChoirWeight(x, z);
  if (ac > 0) h += (ashenChoirGroundLevel() - h) * ac;
  const t = riverdaleWeight(x, z);
  if (t > 0) h += (riverdaleGroundLevel() - h) * t;
  return h;
}
/* Stage 151: the continents are separate landmasses, a strait of open sea along every border (continent-borders.ts).
 * The ground is held under a bank rising from the strait's bed; a soft minimum keeps the shoreline smooth. */
const BANK_SOFT = 6;
/** the strait bank applied to a ground height: under the bank's ceiling it is untouched, past it held to the bank */
function bankHeight(h: number, x: number, z: number): number {
  const cap = straitCeiling(x, z);
  if (cap === Infinity) return h;
  const top = WATER_LEVEL - STRAIT_DEPTH + cap, k = BANK_SOFT;
  return h <= top - k ? h : h < top + k ? top - (top + k - h) ** 2 / (4 * k) : top;
}
/** 0 where the ground is its own, rising to 1 where a strait's bank has taken it over (the small rolls fade out there,
 * so the bank is one clean slope instead of a slope with bumps stacked on it) */
function bankTakeover(x: number, z: number, h: number): number {
  const cap = straitCeiling(x, z);
  if (cap === Infinity) return 0;
  const top = WATER_LEVEL - STRAIT_DEPTH + cap;
  return smoothstep(top - BANK_SOFT * 2, top + BANK_SOFT, h);
}

function landformAt(x: number, z: number): number {
  let h = baseNaturalHeightAt(x / WORLD_SCALE, z / WORLD_SCALE);
  if (HEIGHT_K !== 1) h = WATER_LEVEL + (h - WATER_LEVEL) * HEIGHT_K;
  // Verdant Forest relief + the Fracture impact pit (forest-relief.ts); zero outside the forest
  h += forestRelief(x, z);
  // painted-map coastline: beaches and sea cliffs (coastline.ts); the identity at WORLD_SCALE 1 and with ?coast=disc
  return coastShape(h, x, z, WATER_LEVEL);
}

/** the full natural ground: the traced landform plus the walkable-scale rolls */
export function naturalHeightAt(x: number, z: number): number {
  return smoothHeightAt(x, z) + detailHeight(x, z);
}

/* ---------------- river beds + lake basins (rivers.ts) ---------------- */

const CARVE_CELL = 6;
const CARVE_RANGE = Math.ceil(WORLD_RADIUS * 1.2 / CARVE_CELL);
type CarveSeg = { a: RiverPoint; b: RiverPoint; dry: boolean };
let network: WaterNetwork | null = null;
let carveCells: Map<number, CarveSeg[]> | null = null;

/** the traced rivers, waterfalls and lakes (built once on the uncarved heightmap) */
export function waterNetwork(): WaterNetwork {
  if (network) return network;
  // traced on the ground before the strait banks (a river must not re-route itself down a bank), then ended where it meets
  // a strait: past that point its course would run over open sea, so the river flows out there instead (Stage 151)
  {
    const raw = buildWaterNetwork(preBankHeight, WATER_LEVEL);
    const drowned = (x: number, z: number, level: number) => { const c = straitCeiling(x, z); return c !== Infinity && WATER_LEVEL - STRAIT_DEPTH + c < level + 1; };
    const rivers = raw.rivers.map((r) => { const i = r.points.findIndex((p) => drowned(p.x, p.z, p.s)); return i < 0 ? r : { ...r, points: r.points.slice(0, Math.max(2, i + 1)) }; });
    network = { rivers, lakes: raw.lakes.filter((l) => !drowned(l.x, l.z, l.level)) };
  }
  const cells = new Map<number, CarveSeg[]>();
  const reach = (6 + 7) * RIVER_SCALE;
  for (const r of network.rivers) for (let i = 0; i < r.points.length - 1; i++) {
    const seg = { a: r.points[i]!, b: r.points[i + 1]!, dry: !!r.dry };
    const minX = Math.min(seg.a.x, seg.b.x) - reach, maxX = Math.max(seg.a.x, seg.b.x) + reach;
    const minZ = Math.min(seg.a.z, seg.b.z) - reach, maxZ = Math.max(seg.a.z, seg.b.z) + reach;
    for (let cx = Math.floor(minX / CARVE_CELL); cx <= Math.floor(maxX / CARVE_CELL); cx++)
      for (let cz = Math.floor(minZ / CARVE_CELL); cz <= Math.floor(maxZ / CARVE_CELL); cz++) {
        const key = (cx + CARVE_RANGE) * 4096 + (cz + CARVE_RANGE);
        let list = cells.get(key); if (!list) cells.set(key, (list = []));
        list.push(seg);
      }
  }
  carveCells = cells;
  return network;
}

/** nearest river centre-line info at (x,z), or null if no river is within carving reach */
export function riverAt(x: number, z: number): { dist: number; s: number; w: number; d: number; /** a dry wash, not running water */ dry: boolean } | null {
  if (!carveCells) waterNetwork();
  const list = carveCells!.get((Math.floor(x / CARVE_CELL) + CARVE_RANGE) * 4096 + (Math.floor(z / CARVE_CELL) + CARVE_RANGE));
  if (!list) return null;
  let best: { dist: number; s: number; w: number; d: number; dry: boolean } | null = null;
  for (const { a, b, dry } of list) {
    const ex = b.x - a.x, ez = b.z - a.z;
    const len2 = ex * ex + ez * ez || 1;
    const t = Math.min(1, Math.max(0, ((x - a.x) * ex + (z - a.z) * ez) / len2));
    const dist = Math.hypot(a.x + ex * t - x, a.z + ez * t - z);
    if (!best || dist < best.dist) best = { dist, s: a.s + (b.s - a.s) * t, w: a.w + (b.w - a.w) * t, d: a.d, dry };
  }
  return best;
}

/** Solara's green river valley (owner: "add a river valley and grass to part of it and the rest of it desert"): 1 on the banks of
 * the Solara river and around the pool it feeds, fading to 0 by ~60 m out, with a ragged noisy edge, so a lush green strip
 * winds through the dunes. 0 everywhere else. Drives the ground colour, ground surface, grass and bank trees. */
let valleySegs: { ax: number; az: number; bx: number; bz: number }[] | null = null, valleyLakes: { x: number; z: number; r: number }[] = [];
export function solaraValley(x: number, z: number): number {
  if (!valleySegs) {
    const net = waterNetwork(), r = net.rivers.find((v) => v.regionId === "solara" && !v.dry);
    valleySegs = [];
    if (r) {
      for (let i = 0; i < r.points.length - 1; i++) valleySegs.push({ ax: r.points[i]!.x, az: r.points[i]!.z, bx: r.points[i + 1]!.x, bz: r.points[i + 1]!.z });
      const end = r.points[r.points.length - 1]!;
      valleyLakes = net.lakes.filter((l) => Math.hypot(l.x - end.x, l.z - end.z) < l.r + 30).map((l) => ({ x: l.x, z: l.z, r: l.r }));
    }
  }
  if (!valleySegs.length) return 0;
  let d = Infinity;
  for (const g of valleySegs) {
    const ex = g.bx - g.ax, ez = g.bz - g.az, l2 = ex * ex + ez * ez || 1, t = Math.min(1, Math.max(0, ((x - g.ax) * ex + (z - g.az) * ez) / l2));
    d = Math.min(d, Math.hypot(g.ax + ex * t - x, g.az + ez * t - z));
  }
  for (const l of valleyLakes) d = Math.min(d, Math.max(0, Math.hypot(x - l.x, z - l.z) - l.r));
  if (d > 95) return 0;
  const edge = 34 + 52 * fbm(x * 0.02 + 5, z * 0.02 - 9, 2); // the green spills further out in places
  return 1 - smoothstep(edge * 0.45, edge, d);
}

/** every river segment within carving reach of (x,z) (riverAt keeps only the nearest) */
function riverSegmentsAt(x: number, z: number): { dist: number; s: number; w: number; d: number }[] {
  if (!carveCells) waterNetwork();
  const list = carveCells!.get((Math.floor(x / CARVE_CELL) + CARVE_RANGE) * 4096 + (Math.floor(z / CARVE_CELL) + CARVE_RANGE));
  if (!list) return [];
  return list.map(({ a, b }) => {
    const ex = b.x - a.x, ez = b.z - a.z;
    const len2 = ex * ex + ez * ez || 1;
    const t = Math.min(1, Math.max(0, ((x - a.x) * ex + (z - a.z) * ez) / len2));
    return { dist: Math.hypot(a.x + ex * t - x, a.z + ez * t - z), s: a.s + (b.s - a.s) * t, w: a.w + (b.w - a.w) * t, d: a.d };
  });
}

function rawHeightAt(x: number, z: number): number {
  const net = network ?? waterNetwork();
  const rv = riverAt(x, z);
  const segs = rv ? riverSegmentsAt(x, z) : [];
  const sm = smoothHeightAt(x, z);
  // the small rolls fade out over river channels and lake basins, so water always sits in a carved bed with banks
  let detail = detailHeight(x, z) * (1 - neonPlateauWeight(x, z));
  if (detail !== 0) { const t = bankTakeover(x, z, preBankHeight(x, z)); if (t > 0) detail *= 1 - t; }
  if (detail !== 0) {
    if (rv) { let cw = 0; for (const q of segs) cw = Math.max(cw, carveWeight(q.w, q.dist)); detail *= 1 - cw; }
    for (const l of net.lakes) { const d = Math.hypot(x - l.x, z - l.z); if (d < l.r * 2) detail *= smoothstep(l.r * 0.8, l.r * 2, d); }
  }
  let h = sm + detail;
  // every nearby segment carves and the deepest wins (min of continuous profiles), so the bed never steps where the
  // nearest segment switches (a bend, a fork, or two rivers' banks overlapping)
  if (rv) { const h0 = h; for (const q of segs) h = Math.min(h, carveTarget(h0, q.s, q.w, q.d, q.dist)); }
  for (const l of net.lakes) {
    const d = Math.hypot(x - l.x, z - l.z);
    // the basin floor, with a sloped shore out past the rim so the ground never steps down into the lake
    const shore = 8 * RIVER_SCALE;
    if (d < l.r + shore) {
      const bed = l.level - 0.4 - (1 - Math.min(d, l.r) / l.r) ** 2 * 1.2;
      const k = smoothstep(l.r * 0.92, l.r + shore, d);
      h = Math.min(h, bed * (1 - k) + h * k);
    }
  }
  return h;
}

/* ---------------- road grading ---------------- */

type GradePoint = { x: number; z: number; h: number };
const GRADE_CELL = 8;
const GRADE_RANGE = Math.ceil(WORLD_RADIUS * 1.2 / GRADE_CELL);
const GRADE_CORE = 5;
const GRADE_FADE = 14;
/** moving-average half window (samples ~2.5 m apart); past the 4x map the small rolls are taller, so roads average over more of them */
const GRADE_WINDOW = Math.round(5 * Math.max(1, WORLD_SCALE / 4));
let gradePoints: GradePoint[] | null = null;
let gradeSegments: { a: GradePoint; b: GradePoint }[] | null = null;
let gradeNear: Uint8Array | null = null;

/** Smooth each supply route's centre-line height (moving average along the lane) so convoys and
 * players travel a graded road instead of every hillock; heightAt blends the verge toward it. */
function buildGrade() {
  const pts: GradePoint[] = [];
  const segs: { a: GradePoint; b: GradePoint }[] = [];
  for (const lane of LANES) {
    const start = pts.length;
    // over a river channel the road is graded at bridge-deck height, not down into the carved bed, so the approach ramps
    // meet the deck (riverCrossings) instead of dipping into the gully either side of it
    const deckLevel = (x: number, z: number) => { const rv = riverAt(x, z); return rv && rv.dist < rv.w + 4 ? rv.s + 1.1 : -Infinity; };
    const raw = laneSamples(lane, ROAD_SAMPLES).map((p) => ({ ...p, h: Math.max(rawHeightAt(p.x, p.z), deckLevel(p.x, p.z)) }));
    raw.forEach((p, i) => {
      let sum = 0, n = 0;
      for (let k = -GRADE_WINDOW; k <= GRADE_WINDOW; k++) { const q = raw[i + k]; if (q) { sum += q.h; n++; } }
      pts.push({ x: p.x, z: p.z, h: sum / n });
    });
    for (let i = start; i < pts.length - 1; i++) segs.push({ a: pts[i]!, b: pts[i + 1]! });
  }
  const size = GRADE_RANGE * 2;
  const near = new Uint8Array(size * size);
  const reach = GRADE_FADE + GRADE_CELL;
  const span = Math.ceil(reach / GRADE_CELL) + 1;
  for (const p of pts) {
    const pcx = Math.floor(p.x / GRADE_CELL) + GRADE_RANGE, pcz = Math.floor(p.z / GRADE_CELL) + GRADE_RANGE;
    for (let cx = pcx - span; cx <= pcx + span; cx++) for (let cz = pcz - span; cz <= pcz + span; cz++) {
      if (cx < 0 || cz < 0 || cx >= size || cz >= size) continue;
      const x = (cx - GRADE_RANGE + 0.5) * GRADE_CELL, z = (cz - GRADE_RANGE + 0.5) * GRADE_CELL;
      if (Math.hypot(p.x - x, p.z - z) < reach) near[cx * size + cz] = 1;
    }
  }
  gradePoints = pts; gradeSegments = segs; gradeNear = near;
}

/** terrain height: the natural heightmap with supply-road corridors graded smooth */
export function heightAt(x: number, z: number): number {
  const raw = rawHeightAt(x, z);
  if (raw <= WATER_LEVEL) return raw;
  if (!gradePoints) buildGrade();
  const size = GRADE_RANGE * 2;
  const cx = Math.floor(x / GRADE_CELL) + GRADE_RANGE, cz = Math.floor(z / GRADE_CELL) + GRADE_RANGE;
  if (cx < 0 || cz < 0 || cx >= size || cz >= size || !gradeNear![cx * size + cz]) return raw;
  // nearest point on the graded centre-line polyline, height interpolated along the segment
  let best = Infinity, bh = raw;
  for (const sgm of gradeSegments!) {
    const ex = sgm.b.x - sgm.a.x, ez = sgm.b.z - sgm.a.z;
    const len2 = ex * ex + ez * ez || 1;
    const t = Math.min(1, Math.max(0, ((x - sgm.a.x) * ex + (z - sgm.a.z) * ez) / len2));
    const d = Math.hypot(sgm.a.x + ex * t - x, sgm.a.z + ez * t - z);
    if (d < best) { best = d; bh = sgm.a.h + (sgm.b.h - sgm.a.h) * t; }
  }
  const w = 1 - smoothstep(GRADE_CORE, GRADE_FADE, best);
  if (w <= 0) return raw;
  // a road never fills a river channel: inside the channel the carved bed wins (a bridge spans it)
  const rv = riverAt(x, z);
  const keep = rv ? 1 - smoothstep(rv.w + 0.5, rv.w + 3, rv.dist) : 0;
  const graded = raw + (Math.max(bh, WATER_LEVEL + 0.4) - raw) * w;
  return graded + (Math.min(raw, graded) - graded) * keep;
}

/* ---------------- road-over-river crossings ---------------- */

export type Crossing = { x: number; z: number; deck: number; road: number; dirX: number; dirZ: number; length: number; width: number; dry: boolean; resolved: boolean };
let crossings: Crossing[] | null = null;

/** every place a supply road meets a river or dry wash; resolved crossings get a bridge deck */
export function riverCrossings(): Crossing[] {
  if (crossings) return crossings;
  if (!gradePoints) buildGrade();
  const out: Crossing[] = [];
  for (const r of waterNetwork().rivers) {
    let hit: { p: RiverPoint; g: GradePoint; d: number; gi: number } | null = null;
    const flush = () => {
      if (!hit) return;
      const a = gradePoints![Math.max(0, hit.gi - 1)]!, b = gradePoints![Math.min(gradePoints!.length - 1, hit.gi + 1)]!;
      const dx = b.x - a.x, dz = b.z - a.z, len = Math.hypot(dx, dz) || 1;
      const deck = Math.max(hit.g.h, hit.p.s + 1.1);
      out.push({ x: hit.p.x, z: hit.p.z, deck, road: hit.g.h, dirX: dx / len, dirZ: dz / len, length: (hit.p.w + 4) * 2, width: 8, dry: r.dry, resolved: deck - hit.g.h < 2.5 });
      hit = null;
    };
    for (const p of r.points) {
      let best: { g: GradePoint; d: number; gi: number } | null = null;
      gradePoints!.forEach((g, gi) => { const d = Math.hypot(g.x - p.x, g.z - p.z); if (!best || d < best.d) best = { g, d, gi }; });
      const b = best as { g: GradePoint; d: number; gi: number } | null;
      if (b && b.d < GRADE_CORE + p.w) { if (!hit || b.d < hit.d) hit = { p, ...b }; }
      else flush();
    }
    flush();
  }
  crossings = out;
  return out;
}

/** bridge deck height at (x,z), or -Infinity off every deck */
export function deckAt(x: number, z: number): number {
  for (const c of riverCrossings()) {
    if (!c.resolved) continue;
    const dx = x - c.x, dz = z - c.z;
    const along = dx * c.dirX + dz * c.dirZ, across = -dx * c.dirZ + dz * c.dirX;
    if (Math.abs(along) < c.length / 2 && Math.abs(across) < c.width / 2) return c.deck;
  }
  return -Infinity;
}

/** ground height a walker stands on (water surface if submerged, bridge deck if on one) */
export function walkHeight(x: number, z: number) {
  return Math.max(WATER_LEVEL - 0.6, heightAt(x, z), deckAt(x, z), districtDeckAt(x, z));
}

/** terrain steepness 0..1 — used for traction and traversal cost */
export function slopeAt(x: number, z: number) {
  const e = 2.5;
  const dx = heightAt(x + e, z) - heightAt(x - e, z);
  const dz = heightAt(x, z + e) - heightAt(x, z - e);
  return Math.min(1, Math.hypot(dx, dz) / (e * 2.2));
}

/* ---------------- vertex colouring ---------------- */

const PALETTE = {
  deep: [0.03, 0.16, 0.28],
  shallow: [0.09, 0.35, 0.45],
  sand: [0.76, 0.66, 0.42],
  wetSand: [0.5, 0.43, 0.29],
  grass: [0.2, 0.44, 0.22],
  dirt: [0.36, 0.28, 0.17],
  rock: [0.36, 0.35, 0.34],
  snow: [0.93, 0.95, 1.0],
  ash: [0.14, 0.1, 0.09],
  lava: [0.85, 0.24, 0.05],
  swamp: [0.12, 0.22, 0.15],
} as const;

function mix(a: readonly number[], b: readonly number[], t: number): [number, number, number] {
  return [
    a[0]! + (b[0]! - a[0]!) * t,
    a[1]! + (b[1]! - a[1]!) * t,
    a[2]! + (b[2]! - a[2]!) * t,
  ];
}

/**
 * Slope masking (auto-material): flats keep their biome colour, mid slopes break into exposed
 * dirt, steep faces become cliff rock — no hand painting, and any deformed terrain re-masks itself.
 * `slope` is slopeAt()'s 0..1 steepness. Returns blend weights (each 0..1, rock wins over dirt).
 * Thresholds are tuned to this heightmap (slopeAt saturates near 42 degrees), not raw 30/45 degrees.
 */
export function slopeMask(slope: number): { dirt: number; rock: number } {
  return { dirt: smoothstep(0.22, 0.5, slope), rock: smoothstep(0.5, 0.85, slope) };
}

/** 0..1 ground wetness at (x,z) from the traced water network (river channel + banks, lake rims, waterfall spray). Sampled when terrain colour is baked, never per frame. */
export function groundWetnessAt(x: number, z: number): number {
  const net = network ?? waterNetwork();
  const rv = riverAt(x, z);
  let lake: { dist: number; r: number } | null = null;
  for (const l of net.lakes) { const d = Math.hypot(x - l.x, z - l.z); if (d < l.r + 8 * RIVER_SCALE && (!lake || d - l.r < lake.dist - lake.r)) lake = { dist: d, r: l.r }; }
  let fall: number | null = null;
  for (const r of net.rivers) for (const f of r.falls) { const d = Math.hypot(x - f.x, z - f.z); if (d < 20 * RIVER_SCALE && (fall === null || d < fall)) fall = d; }
  return wetnessAt({ river: rv, lake, fall });
}

/** colour by elevation, then tinted by the dominant biome, then cliff-masked by slope */
/** `slope` (0..1, as slopeAt) may be passed when the caller already has it from a height grid, saving four extra height samples */
/** region tints at an authored base point */
function biomeTint(c0: [number, number, number], bx: number, bz: number, h: number, edgeNoise: number): [number, number, number] {
  let c = c0;
  for (const r0 of BASE_WORLD_REGIONS) {
    const r = { ...r0, ...(AUTHORED_CENTRES[r0.id] ?? {}) };
    const d = warpedDistance(Math.hypot(bx - r.x, bz - r.z), edgeNoise);
    if (d > r.radius * 1.1) continue;
    const w = weight(d, r.radius) * 0.85;
    if (w <= 0) continue;
    if (r.id === "solara") c = mix(c, PALETTE.sand, w);
    else if (r.id === "veridan") c = mix(c, PALETTE.grass, w * 0.9);
    else if (r.id === "swamps") c = mix(c, PALETTE.swamp, w);
    else if (r.id === "ember") {
      c = mix(c, PALETTE.ash, w);
      if (h > 34) c = mix(c, PALETTE.lava, smoothstep(34, 48, h) * 0.8);
    } else if (r.id === "frostspire") c = mix(c, PALETTE.snow, w * smoothstep(24, 48, h));
    else if (r.id === "wastelands") c = mix(c, [0.62, 0.39, 0.22], w * 0.88); // rust-orange desert (reference "sunset - The Wastelands"), not khaki
    else if (r.id === "nexus") c = mix(c, [0.2, 0.24, 0.3], w);
  }
  return c;
}

const FROST_REGION = REGIONS.find((r) => r.id === "frostspire");
export function colorAt(x: number, z: number, worldH: number, slope?: number): [number, number, number] {
  // palette bands were tuned for the original-height world: undo the HEIGHT_K stretch about the waterline
  const h = HEIGHT_K === 1 ? worldH : WATER_LEVEL + (worldH - WATER_LEVEL) / HEIGHT_K;
  let c: [number, number, number];
  if (h < -6) c = [...PALETTE.deep];
  else if (h < WATER_LEVEL) c = mix(PALETTE.deep, PALETTE.shallow, (h + 6) / 6);
  // dry shore: dark wet sand at the waterline drying to sand. (This used to blend from h = 0, not the waterline, so dry ground
  // between the water and 0 m took the shallow-water colour, pushed past it to a saturated cobalt by the negative blend factor;
  // the HEIGHT_K stretch widened that band to several metres of land along every gentle shore.)
  else if (h < 1.6) c = mix(PALETTE.wetSand, PALETTE.sand, smoothstep(WATER_LEVEL, 1.6, h));
  else if (h < 12) c = mix(PALETTE.sand, PALETTE.grass, smoothstep(2.2, 5.5, h));
  else if (h < 26) c = mix(PALETTE.grass, PALETTE.dirt, (h - 12) / 14);
  else if (h < 44) c = mix(PALETTE.dirt, PALETTE.rock, (h - 26) / 18);
  else c = mix(PALETTE.rock, PALETTE.snow, Math.min(1, (h - 44) / 18));

  // biome tints follow the landform, which lives in authored base space: one tint per rigid move, cross-faded like the heights
  const edgeNoise = fbm(x * 0.011 + 17, z * 0.011 - 53, 2); // low-frequency: region edges follow the landform, not a circle
  const base = c; let acc: [number, number, number] = [0, 0, 0];
  for (const s of legacyShifts(x / WORLD_SCALE, z / WORLD_SCALE)) {
    const t = biomeTint(base, x / WORLD_SCALE - s.dx, z / WORLD_SCALE - s.dz, h, edgeNoise);
    acc = [acc[0] + t[0] * s.w, acc[1] + t[1] * s.w, acc[2] + t[2] * s.w];
  }
  c = acc;

  // slope mask: steep ground sheds its grass/snow for dirt then bare rock; underwater and the
  // shoreline keep their colour so beaches and sea floors do not turn to cliff
  // (faded in just above the shore band rather than switched on at it: a sloped bank, like a strait's, crossed that line
  // with a hard colour edge)
  if (h > 1.0) {
    const shoreFade = smoothstep(1.0, 2.4, h);
    const sm = slopeMask(Math.min(1, jitteredSlope((slope ?? slopeAt(x, z)) * SLOPE_BOOST, fbm(x * 0.07 - 31, z * 0.07 + 11, 2))));
    const dirt = sm.dirt * shoreFade, rock = sm.rock * shoreFade;
    const cliff = (fbm(x * 0.12, z * 0.12, 2) - 0.5) * 0.1; // strata variation
    c = mix(c, [PALETTE.dirt[0] + cliff, PALETTE.dirt[1] + cliff, PALETTE.dirt[2] + cliff], dirt * 0.75);
    c = mix(c, [PALETTE.rock[0] + cliff, PALETTE.rock[1] + cliff, PALETTE.rock[2] + cliff], rock * 0.9);
    // Solara's river valley: lush grass on the banks, ragged into the sand (steep banks keep their dirt/rock)
    const sv = solaraValley(x, z);
    if (sv > 0) c = mix(c, [0.25 + (fbm(x * 0.09, z * 0.09, 2) - 0.5) * 0.06, 0.47, 0.2], sv * 0.85 * (1 - rock * 0.8) * shoreFade);
    // Frostspire's snowpack (reference "night - Frostspire"): above the valley floors the mountains stay white on all but sheer
    // cliffs; the slope mask above would otherwise strip the snow off nearly every mountain face (only ~3% of the region was white)
    const fr = FROST_REGION;
    if (fr) {
      const fd = warpedDistance(Math.hypot(x - fr.x, z - fr.z), edgeNoise);
      const fw = fd < fr.radius * 1.15 ? 1 - smoothstep(fr.radius * 0.8, fr.radius * 1.15, fd) : 0;
      if (fw > 0) {
        // steep faces keep snow in streaks (gullies and ledges) rather than going bare: real snow peaks are white with dark rock ribs
        const steep = smoothstep(0.75, 1.0, slope ?? slopeAt(x, z)), streak = fbm(x * 0.09 + 41, z * 0.035 - 17, 3);
        const pack = fw * smoothstep(8, 20, h) * (1 - steep * smoothstep(0.38, 0.62, streak) * 0.8);
        const drift = (fbm(x * 0.05 + 3, z * 0.05 - 8, 2) - 0.5) * 0.06; // wind-packed drifts: faintly blue-grey hollows
        c = mix(c, [PALETTE.snow[0] - 0.04 + drift, PALETTE.snow[1] - 0.02 + drift, PALETTE.snow[2] + drift * 0.5], pack);
      }
    }
  }

  // Verdant trail: worn dirt along the path, scorched ground at the crash site
  const tm = trailMask(x, z);
  if (tm > 0) c = mix(c, [0.34, 0.27, 0.18], tm * 0.85);
  const crash = Math.hypot(x - CRASH_SITE.x, z - CRASH_SITE.z);
  if (crash < CRASH_SITE.radius) c = mix(c, [0.1, 0.1, 0.12], (1 - smoothstep(2, CRASH_SITE.radius, crash)) * 0.8);
  // freshly turned earth in and around the impact pit
  const pit = Math.hypot(x - IMPACT_PIT.x, z - IMPACT_PIT.z);
  if (pit < IMPACT_PIT.radius * 2.15) {
    // soft, patchy skirt (ground-blend.ts) that never paints over the worn trail; a lighter rubble ring on the displaced berm
    const keep = 1 - tm;
    c = mix(c, PIT_SOIL, pitSoilWeight(pit, IMPACT_PIT.radius, fbm(x * 0.3 + 7, z * 0.3 - 5, 2)) * keep);
    c = mix(c, PIT_RIM, pitRimWeight(pit, IMPACT_PIT.radius) * 0.35 * keep);
  }

  // supply roads read as worn packed earth, and river banks as wet sand/mud, so water and routes are drawn on the ground itself
  if (h > WATER_LEVEL) {
    const road = distanceToRoad(x, z);
    if (road < 5) c = mix(c, [0.36 + (fbm(x * 0.5, z * 0.5, 2) - 0.5) * 0.06, 0.31, 0.24], (1 - smoothstep(2.4, 5, road)) * 0.8);
  }
  // damp ground beside water (wetness.ts): river channel + banks, lake rims and waterfall spray zones darken toward mud; rock only darkens
  {
    const wet = groundWetnessAt(x, z);
    if (wet > 0) { c = wetTint(c, wet, h > 1.6 ? slopeMask(Math.min(1, (slope ?? slopeAt(x, z)) * SLOPE_BOOST)).rock : 0); if (h > 1.6) c = bankFringe(c, wet); }
  }

  // large-scale tonal drift: lush and dry patches, bare ground and darker damp hollows, so a meadow is never one green
  if (h > 1.2 && h < 30) {
    const patch = fbm(x * 0.045 + 90, z * 0.045 - 40, 3) - 0.5;      // ~25 m patches
    const fleck = fbm(x * 1.1, z * 1.1, 2) - 0.5;                     // ~1 m speckle
    const t = patch * 0.22 + fleck * 0.07;
    c = [c[0] + t * 0.9 + Math.max(0, patch) * 0.06, c[1] + t * 0.8, c[2] + t * 0.45 - Math.max(0, patch) * 0.04];
    c = hueDrift(c, fbm(x * 0.03 - 120, z * 0.03 + 66, 2));
  }

  // a little noise so large surfaces never read as flat colour
  const n = (fbm(x * 0.35, z * 0.35, 2) - 0.5) * 0.08;
  return [
    Math.min(1, Math.max(0, c[0] + n)),
    Math.min(1, Math.max(0, c[1] + n)),
    Math.min(1, Math.max(0, c[2] + n)),
  ];
}

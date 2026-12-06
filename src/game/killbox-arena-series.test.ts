import { describe, expect, it } from "bun:test";
import { SERIES } from "./killbox-arena-series";
import type { KillboxArena } from "./killbox-arenas";

/** the walkable height at a point: the highest roof or walkway there (as the Godot game's arena.gd surface_at) */
function surface(a: KillboxArena, x: number, z: number): number {
  let best = -Infinity;
  for (const r of a.roofs) if (x >= r.x0 && x <= r.x1 && z >= r.z0 && z <= r.z1) best = Math.max(best, r.top);
  for (const w of a.walks) {
    const hx = w.along === "x" ? w.length / 2 : w.width / 2, hz = w.along === "z" ? w.length / 2 : w.width / 2;
    if (x < w.x - hx || x > w.x + hx || z < w.z - hz || z > w.z + hz) continue;
    const t = w.along === "x" ? (x - (w.x - hx)) / (2 * hx) : (z - (w.z - hz)) / (2 * hz);
    best = Math.max(best, w.top + (w.topB - w.top) * t);
  }
  return best;
}

/** whether a body standing at height h is stopped going from (x0,z0) to (x1,z1): a wall it would cross, a prop it would enter */
function blocked(a: KillboxArena, h: number, x0: number, z0: number, x1: number, z1: number): boolean {
  for (const c of a.cover) {
    const top = surface(a, c.x, c.z);
    if (x1 > c.x - c.w / 2 && x1 < c.x + c.w / 2 && z1 > c.z - c.d / 2 && z1 < c.z + c.d / 2 && top + c.h > h + 0.6) return true;
  }
  for (const l of a.ledges) {
    if (l.top <= h + 0.6 || l.base > h + 1.6) continue;
    // a wall along x (az == bz) crossed by a move in z, or along z crossed by a move in x
    if (l.az === l.bz && (z0 - l.az) * (z1 - l.az) <= 0 && z0 !== z1 && x1 >= Math.min(l.ax, l.bx) && x1 <= Math.max(l.ax, l.bx)) return true;
    if (l.ax === l.bx && (x0 - l.ax) * (x1 - l.ax) <= 0 && x0 !== x1 && z1 >= Math.min(l.az, l.bz) && z1 <= Math.max(l.az, l.bz)) return true;
  }
  return false;
}

/** every spot reachable on foot from a start: 0.5 m steps, climbing at most 0.6 m, dropping any height */
function reach(a: KillboxArena, sx: number, sz: number): Set<string> {
  const S = 0.5, key = (i: number, j: number) => `${i},${j}`;
  const seen = new Set<string>(), q: [number, number][] = [[Math.round(sx / S), Math.round(sz / S)]];
  seen.add(key(q[0]![0], q[0]![1]));
  while (q.length) {
    const [i, j] = q.pop()!;
    const x = i * S, z = j * S, h = surface(a, x, z);
    for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]] as const) {
      const ni = i + di, nj = j + dj, k = key(ni, nj);
      if (seen.has(k)) continue;
      const nx = ni * S, nz = nj * S, nh = surface(a, nx, nz);
      if (!Number.isFinite(nh) || nh - h > 0.6 || blocked(a, h, x, z, nx, nz)) continue;
      seen.add(k);
      q.push([ni, nj]);
    }
  }
  return seen;
}

for (const A of SERIES) describe(`PvP Arena Series: ${A.name}`, () => {
  it("is a large map for the lobby modes", () => {
    expect(A.size).toBe("large");
    expect(A.modes).not.toContain("lockdown");
    expect(A.modes).not.toContain("ascendancy");
  });

  it("no flat walkway floats over open floor (it would be an invisible wall at street level)", () => {
    for (const w of A.walks) {
      if (w.top !== w.topB) continue;
      // the floor under the middle of a flat span, without the span itself
      const under = Math.max(...A.roofs.filter((r) => w.x >= r.x0 && w.x <= r.x1 && w.z >= r.z0 && w.z <= r.z1).map((r) => r.top));
      expect(w.top - under).toBeLessThan(1.2);
    }
  });

  it("every zone, the objective and every spawn can be reached on foot from both sides' spawns", () => {
    const S = 0.5, at = (x: number, z: number) => `${Math.round(x / S)},${Math.round(z / S)}`;
    const targets: [number, number][] = [...A.zones.map((z) => [z.dx, z.dz] as [number, number]), [A.objective[0], A.objective[1]], ...A.spawns.us.map((s) => [s[0], s[1]] as [number, number]), ...A.spawns.them.map((s) => [s[0], s[1]] as [number, number])];
    for (const side of ["us", "them"] as const) {
      const from = A.spawns[side][0]!;
      const got = reach(A, from[0], from[1]);
      for (const [x, z] of targets) expect([side, x, z, got.has(at(x, z))]).toEqual([side, x, z, true]);
    }
  });

  it("every raised floor can be climbed to from the ground", () => {
    const S = 0.5, from = A.spawns.us[0]!, got = reach(A, from[0], from[1]);
    const ground = Math.min(...A.roofs.map((r) => r.top));
    for (const r of A.roofs) {
      if (r.top <= ground) continue;
      let any = false;
      for (let x = r.x0 + 0.5; x < r.x1 && !any; x += S) for (let z = r.z0 + 0.5; z < r.z1 && !any; z += S) if (surface(A, x, z) === r.top && got.has(`${Math.round(x / S)},${Math.round(z / S)}`)) any = true;
      expect([r.id, any]).toEqual([r.id, true]);
    }
  });
});

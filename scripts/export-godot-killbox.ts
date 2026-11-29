/**
 * Exports the Killbox arenas and modes for the Godot project (godot-world-fracture/scripts/killbox/): every arena's roofs,
 * walkways, cover, ledges, shifters, spawns, zones, fracture event and kill plane (src/game/killbox-arenas.ts, the owner's
 * PvP maps board) and the modes (src/game/pvp.ts). The web game stays the source of truth; the JSON is small, so it is
 * committed (godot-world-fracture/data/killbox.json) and re-run whenever an arena changes.
 *
 * Godot-only modes ride along here (GODOT_MODES): Shard Harvest (the PvP doc's kill-confirmed mode, Nov 28) plays in the
 * Godot game (scripts/killbox/killbox_match.gd kind "harvest"); the web build does not field it, so it stays out of
 * pvp.ts and its activity list. Each is offered on every arena, after Clash.
 *
 *   bun scripts/export-godot-killbox.ts
 */
import { writeFileSync } from "node:fs";
import { ARENAS } from "../src/game/killbox-arenas";
import { PVP_MODES } from "../src/game/pvp";

const GODOT_MODES = [
  { id: "harvest", name: "Shard Harvest", kind: "harvest", tagline: "6v6 kill confirmed", brief: "Every elimination drops a shard where the fighter fell. Take your rivals' shards to score; take your own team's to deny them. First to 60.", teamSize: 6, players: 12, onField: 3, target: 60, timeLimit: 600, activity: "killbox-harvest" },
];
const withGodotModes = (modes: readonly string[]) => { const m = [...modes]; for (const g of GODOT_MODES) if (!m.includes(g.id)) m.splice(Math.max(0, m.indexOf("clash")) + 1, 0, g.id); return m; };

const out = {
  arenas: Object.values(ARENAS).map((a) => ({
    id: a.id, name: a.name, region: a.region, size: a.size, blurb: a.blurb, look: a.look, base: a.base, killPlane: a.killPlane,
    roofs: a.roofs, walks: a.walks, cover: a.cover, ledges: a.ledges, shifters: a.shifters, spawns: a.spawns, zones: a.zones, objective: a.objective, fracture: a.fracture, modes: withGodotModes(a.modes),
  })),
  modes: [...Object.values(PVP_MODES), ...GODOT_MODES],
};
writeFileSync("godot-world-fracture/data/killbox.json", JSON.stringify(out));
console.log(`killbox.json: ${out.arenas.length} arenas, ${out.modes.length} modes`);

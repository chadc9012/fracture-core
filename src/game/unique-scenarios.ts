/**
 * Unique Scenarios (Shangri-La Frontier-inspired): named one-off encounters with a real
 * mechanical gimmick instead of just reskinned stats — "this can't be brute-forced" the way the
 * show's own trash-game boss fights work. v1's gimmick rides directly on boss-poise.ts: a
 * scenario boss shrugs off almost all damage outside its weak-point/stagger window, so clearing
 * it means actually working the poise mechanic rather than just out-DPSing a flat health bar.
 *
 * Solara currently has no catalog boss in encounters.ts (its entry has no `boss` field) — sim.ts's
 * summonBoss() falls back to the matching scenario here when a region has none, so this slots in
 * without any new trigger plumbing: the existing "B" debug summon and Emergency Quest spawner
 * both already call summonBoss() for whatever region they're given.
 */

import type { Gimmick } from "./scenario-gimmicks";
import { THALASSIA_CENTER } from "./thalassia-site";
import { VYRAK } from "./sky-sovereign";
import { NEON_CENTER } from "./living-world";
import { HOLLOW_STAR_SITE } from "./hollow-star-site";
import { ASHEN_CHOIR_SITE } from "./ashen-choir-site";

export type UniqueScenario = {
  id: string;
  /** what the fight asks of the player besides damage (rules in scenario-gimmicks.ts) */
  gimmick: Gimmick;
  /** a line the boss speaks the moment it is summoned */
  taunt?: string;
  name: string;
  regionId: string;
  bossName: string;
  drop: string;
  /** shown once, the moment it's summoned — why normal tactics won't work */
  briefing: string;
  tell: string;
  /** damage multiplier applied to hits landing OUTSIDE a weak-point/stagger window — the gimmick */
  outsideWindowMult: number;
  rewardCredits: number;
  /** authored GLB shown instead of the procedural boss body (ScenarioBosses.tsx); the procedural body stays as the fallback while it loads or if it fails */
  model?: { url: string; /** displayed height in metres */ height: number; /** emissive lift from the colour map so glowing parts read in shadow */ glow: number; /** clip-less skinned quadruped: walk/run legs procedurally (skeleton-gait.ts) */ gait?: "quadruped" };
  /** a lair that summons this scenario when the player walks in (offsets are fractions of the region radius from its centre) */
  lair?: { dx: number; dz: number };
  /** a lair at an absolute world position, for scenarios whose site is not a region (Thalassia) */
  lairAt?: { x: number; z: number };
  /** the region the map files a lairAt marker under (default: the nearest-region fallback "swamps"); for sites just outside a city */
  mapRegion?: string;
  /** a raid boss: its arena is an instance launched from the Raid tab (raid-instances.ts), so it has no walk-in lair and no map marker */
  raid?: boolean;
};

export const UNIQUE_SCENARIOS: readonly UniqueScenario[] = [
  {
    id: "unbroken-glass",
    gimmick: "poise",
    name: "Anomaly: The Unbroken Glass",
    regionId: "solara",
    bossName: "The Unbroken Glass",
    drop: "anomalyCarbon",
    briefing: "A standing-wave anomaly in the Glass Flats, hardened against direct damage — NOVA can't find a brute-force angle. It only yields the instant its own resonance destabilizes.",
    tell: "Light fractures across its shell in a slow pulse right before it destabilizes.",
    outsideWindowMult: 0.08,
    rewardCredits: 600,
  },
  {
    id: "system-core",
    gimmick: "poise",
    name: "The System Core",
    regionId: "thalassia",
    bossName: "The System Core",
    drop: "fractureCore",
    briefing: "Thalassia has no catalog boss of its own — this is the Deepmind's real core, and it's not a health bar you can just grind down. It only opens up the instant its own containment locks force a stagger.",
    tell: "Its shell splits along three seams right before the stagger window opens.",
    outsideWindowMult: 0.06,
    rewardCredits: 1200,
  },
  {
    id: "rime-alpha",
    gimmick: "poise",
    name: "Hunt: The Rime Alpha",
    regionId: "frostspire",
    bossName: "Rime Alpha",
    drop: "glacierFang",
    briefing: "A crystal-coated alpha that has fed on the Frostspire's cryo seams — its ice plating turns almost every shot aside. It only lowers its guard when it lunges and its coat cracks open.",
    tell: "Its spine-crystals flare teal and the glow sinks into its ribs right before it lunges.",
    outsideWindowMult: 0.07,
    rewardCredits: 900,
    model: { url: "/models/bosses/frost-wolf.glb", height: 2.4, glow: 0.45, gait: "quadruped" },
    lair: { dx: -0.5, dz: 0.45 },
  },
  {
    id: "dark-knight",
    gimmick: "adaptive",
    taunt: "\"Show me what your world calls strength.\"",
    name: "Duel: The Dark Knight",
    regionId: "wastelands",
    bossName: "The Dark Knight",
    drop: "nullPlate",
    briefing: "A lone armored sentinel with a null-field lattice reactor in its chest. He studies your fighting style: repeat one damage type and he counters it; mix elements and he is forced open. His plating still only yields while the reactor vents.",
    tell: "The chest reactor and arm-guards flash red as the knight raises its staff, then the reactor vents.",
    outsideWindowMult: 0.05,
    rewardCredits: 1000,
    model: { url: "/models/bosses/dark-knight.glb", height: 2.7, glow: 0.3 },
    lair: { dx: -0.5, dz: 0.45 },
  },
  {
    id: "hollow-saint",
    gimmick: "attune",
    taunt: "\"Every power you carry was borrowed. I only collect the debt.\"",
    name: "Apparition: The Hollow Saint",
    regionId: "swamps",
    bossName: "The Hollow Saint",
    drop: "hollowHalo",
    briefing: "A celestial echo that rewrites itself to one damage type at a time. Hits of its attuned element land cleanly; everything else barely scratches it. Watch its halo — it changes colour every nine seconds, so swap your element to match.",
    tell: "Its halo shifts colour and the ground ring rings once when the attunement changes.",
    outsideWindowMult: 0.5,
    rewardCredits: 1100,
    lair: { dx: 0.45, dz: -0.4 },
  },
  {
    id: "drowned-monarch",
    gimmick: "poise",
    taunt: "\"The court is drowned. Kneel, or be counted among it.\"",
    name: "Court: The Drowned Monarch",
    regionId: "thalassia",
    bossName: "The Drowned Monarch",
    drop: "tideCrown",
    briefing: "A king of the sunken ark, still holding court on the seabed beside Thalassia. His armor turns almost every shot; he only opens after an attack misses and he must recover. Read the tide, dodge the surge, and punish the opening.",
    tell: "The water draws back and the crown-spires glow white right before each attack lands.",
    outsideWindowMult: 0.06,
    rewardCredits: 1300,
    lairAt: { x: THALASSIA_CENTER.x + 30, z: THALASSIA_CENTER.z - 26 },
  },
  {
    id: "vaelith",
    gimmick: "poise",
    taunt: "\"Show me whether your courage is your own.\"",
    name: "The Dragon Who Remembers",
    regionId: "ember",
    bossName: "Vaelith",
    drop: "magmaCore",
    briefing: "An ancient dragon that remembers the world before the Fracture. This first trial is not a kill: survive its fire, gusts, dives and shockwaves and it will stop and talk. It cannot be slain here.",
    tell: "Its throat glows before a fire sweep, its wings lift before a gust, and the ground glows before a shockwave.",
    outsideWindowMult: 1,
    rewardCredits: 0,
    lair: { dx: 0.5, dz: 0.45 },
  },
  {
    id: "red-ronin",
    gimmick: "closing",
    taunt: "\"Distance is a coward's weapon. Come within my reach.\"",
    name: "Duel: The Red Ronin",
    regionId: "ember",
    bossName: "The Red Ronin",
    drop: "roninEdge",
    briefing: "A masterless blade that sidesteps anything fired from afar. Shots from long range are cut out of the air; only a close-quarters duel connects, so close the gap and fight at blade range.",
    tell: "It sinks into a low stance and its edge glows red a heartbeat before it dashes through you.",
    outsideWindowMult: 0.5,
    rewardCredits: 1000,
    lair: { dx: -0.45, dz: -0.4 },
  },
  {
    id: "vyrak",
    gimmick: "poise",
    taunt: VYRAK.intro[0]!.text,
    name: "Unique: The Sky Sovereign",
    regionId: "solara",
    bossName: VYRAK.name,
    drop: "dragonite",
    briefing: VYRAK.briefing,
    tell: VYRAK.tell,
    outsideWindowMult: 0.07,
    rewardCredits: 1500,
    // no walk-in: Scene summons him only when sky-sovereign.ts's secret conditions hold here (the Ribcage crater)
    lair: { dx: 0.45, dz: 0.5 },
  },
  {
    id: "hollow-colossus",
    gimmick: "poise",
    taunt: "\"...\" (the chamber floor groans as something enormous turns over)",
    name: "Slumber: The Hollow Colossus",
    regionId: "wastelands",
    bossName: "The Hollow Colossus",
    drop: "ruinStone",
    briefing: "A gigantic sleeper beneath the ruins. Its stone hide shrugs off almost everything; only the stagger window after a slam exposes its core. Every blow struck outside that window wakes a harsher defense.",
    tell: "The ceiling dust falls and the floor cracks in a ring a moment before each slam.",
    outsideWindowMult: 0.05,
    rewardCredits: 1500,
    lair: { dx: -0.4, dz: 0.5 },
  },
  {
    id: "exiled-architect",
    gimmick: "adaptive",
    taunt: "\"Do not solve it the way I taught you. Solve it the way I never imagined.\"",
    name: "Trial: The Exiled Architect",
    regionId: "solara",
    bossName: "The Exiled Architect",
    drop: "relicFragment",
    briefing: "A former engineer who learned to rewrite reality. He punishes repetition: the same damage type over and over lands for less and less, so the fight asks you to chain different elements and abilities.",
    tell: "Blueprint lines draw themselves across the floor right before each construct drops in.",
    outsideWindowMult: 0.5,
    rewardCredits: 1400,
    lair: { dx: -0.5, dz: -0.35 },
  },
  {
    id: "verdant-sovereign",
    gimmick: "attune",
    taunt: "\"The forest hears everything you do in it.\"",
    name: "Grove: The Verdant Sovereign",
    regionId: "veridan",
    bossName: "The Verdant Sovereign",
    drop: "sporeFiber",
    briefing: "A hidden power that governs the forest. It leans toward one element at a time; hits of its attuned element land cleanly while the rest are turned aside by living bark.",
    tell: "Its crown of leaves changes colour and the roots ring once when the attunement shifts.",
    outsideWindowMult: 0.5,
    rewardCredits: 1200,
    lair: { dx: 0.4, dz: -0.45 },
  },
  {
    id: "black-market-phantom",
    gimmick: "closing",
    taunt: "\"Catch me, or keep running the route everyone else runs.\"",
    name: "Rival: The Black Market Phantom",
    regionId: "nexus",
    bossName: "The Black Market Phantom",
    drop: "dataChip",
    briefing: "A masked rival from the underground network. It dodges anything fired from range, so close the distance and strike while it is cornered.",
    tell: "A neon after-image flickers one step ahead of it right before it vanishes down a shortcut.",
    outsideWindowMult: 0.5,
    rewardCredits: 1300,
    lairAt: { x: NEON_CENTER.x - 14, z: NEON_CENTER.z + 20 },
  },
  // owner's "16 Unique Encounters" sheet: the ones whose place exists in the world today (Floating Ruins, the Fracture
  // Dimension, the Dimensional Arena and the Origin are not built, so the Fallen Seraph, Void Devourer, Twin Sovereigns and
  // First Fractured wait for them). Gimmick-only fights like the Unbroken Glass; no authored attack scripts yet.
  {
    id: "king-beneath",
    gimmick: "adaptive",
    taunt: "\"Every pattern you repeat, I have already compiled.\"",
    name: "Undercity: The King Beneath the City",
    regionId: "nexus",
    bossName: "The King Beneath the City",
    drop: "dataChip",
    briefing: "A machine intelligence wired into Neon City's Undercity. It learns your damage: the same element over and over lands for less and less, so rotate elements and abilities to break it.",
    tell: "The red core flares and every screen in the den shows your last attack a moment before it adapts.",
    outsideWindowMult: 0.5,
    rewardCredits: 1400,
    lairAt: { x: NEON_CENTER.x - 22, z: NEON_CENTER.z - 7 },
  },
  {
    id: "clockwork-saint",
    gimmick: "attune",
    taunt: "\"You are early. You are also late. Both are true here.\"",
    name: "Temporal: The Clockwork Saint",
    regionId: "frostspire",
    bossName: "The Clockwork Saint",
    drop: "cryoCrystal",
    briefing: "A guardian of a frozen temporal facility. Its halo turns to one element at a time; only that element lands cleanly while the rest are slowed to nothing.",
    tell: "The halo's hands stop and chime once when its attunement shifts.",
    outsideWindowMult: 0.5,
    rewardCredits: 1400,
    lair: { dx: -0.3, dz: 0.05 },
  },
  {
    id: "abyssal-leviathan",
    gimmick: "poise",
    taunt: "\"...\" (the water itself pulls toward the trench)",
    name: "Deep: The Abyssal Leviathan",
    regionId: "thalassia",
    bossName: "The Abyssal Leviathan",
    drop: "abyssCore",
    briefing: "A titan of the deep ocean ruins beneath Thalassia. Its scales turn almost every hit; only the stagger window after its charge exposes the glowing gill line.",
    tell: "Bioluminescent rings ripple down its body just before it charges.",
    outsideWindowMult: 0.06,
    rewardCredits: 1600,
    lairAt: { x: THALASSIA_CENTER.x - 34, z: THALASSIA_CENTER.z + 28 },
  },
  {
    id: "eternal-huntress",
    gimmick: "closing",
    taunt: "\"Run, and I will only enjoy it longer.\"",
    name: "Mistwood: The Eternal Huntress",
    regionId: "swamps",
    bossName: "The Eternal Huntress",
    drop: "bioCatalyst",
    briefing: "A phantom archer of the Mistwood. At range she fades into the fog and your shots pass through her; close the distance and she has to stand and fight.",
    tell: "Her bowstring hums and the fog parts in a line a heartbeat before she looses.",
    outsideWindowMult: 0.5,
    rewardCredits: 1300,
    lair: { dx: -0.45, dz: 0.4 },
  },
  {
    id: "iron-behemoth",
    gimmick: "poise",
    taunt: "\"TARGET ACQUIRED. ALL BATTERIES.\"",
    name: "Warzone: The Iron Behemoth",
    regionId: "wastelands",
    bossName: "The Iron Behemoth",
    drop: "reinforcedAlloy",
    briefing: "A siege machine left running in an abandoned military complex. Its armor shrugs off nearly everything until its cannons overheat and the vents open.",
    tell: "The vents on its back glow white and steam before each volley ends.",
    outsideWindowMult: 0.06,
    rewardCredits: 1500,
    lair: { dx: 0.5, dz: -0.45 },
  },
  {
    id: "astravore",
    gimmick: "poise",
    taunt: "\"Reality is just another layer.\"",
    name: "Raid Boss: Astravore, the Hollow Star",
    regionId: "nexus",
    bossName: "Astravore, the Hollow Star",
    drop: "anomalyCarbon",
    briefing: "A colossal armored intelligence with a miniature star in its chest, the thing that woke under Nexus City. Its armor barely registers damage until the star destabilizes and the core is exposed. Read each tell, survive, and strike the core in the opening.",
    tell: "The star in its chest flares violet-white and the arena lights lean toward it before every strike.",
    outsideWindowMult: 0.1,
    rewardCredits: 6000,
    lairAt: { x: HOLLOW_STAR_SITE.x, z: HOLLOW_STAR_SITE.z },
    mapRegion: "nexus",
    raid: true,
  },
  {
    id: "cantor",
    gimmick: "poise",
    taunt: "\"Sing it with me. Every voice that stops is a voice I keep.\"",
    name: "Raid Boss: The Cantor of Ash",
    regionId: "nexus",
    bossName: "The Cantor of Ash",
    drop: "anomalyCarbon",
    briefing: "A burned server cathedral's last voice, still singing the old protocol over the dead. Its resonance shield turns almost everything until a verse ends and the voice is exposed. Read each tell, stay out of the sound, and strike in the opening.",
    tell: "The Cantor draws breath and the ash hangs still, then every bell in the cathedral leans toward it before the verse lands.",
    outsideWindowMult: 0.1,
    rewardCredits: 6000,
    lairAt: { x: ASHEN_CHOIR_SITE.x, z: ASHEN_CHOIR_SITE.z },
    mapRegion: "nexus",
    raid: true,
  },
];

/** Scenarios that have their own lair marker (the rest are summoned by a region, the debug key or a mission). */
export const LAIR_SCENARIOS = UNIQUE_SCENARIOS.filter((s) => (s.lair || s.lairAt) && !s.raid);

export function scenarioFor(regionId: string): UniqueScenario | undefined {
  // lair scenarios are summoned from their lair, not as a region's fallback boss
  return UNIQUE_SCENARIOS.find((s) => s.regionId === regionId && !s.lair && !s.lairAt && !s.raid);
}

export function scenarioById(id: string): UniqueScenario | undefined {
  return UNIQUE_SCENARIOS.find((s) => s.id === id);
}

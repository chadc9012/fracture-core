import { COLLECTIONS } from "./armor-collections";
import { SET_SLOTS, setById, type SetSlot } from "./armor-sets";
import type { BodyType } from "./operators";
import type { ClassId } from "./loadout";
import type { PlayerProgression } from "./progression";

/**
 * How worn armor looks and fits. Each regional set has a visual identity (a signature motif per slot, in
 * the set's color) and every slot fits each body type (female / male / robot) with its own proportions, so
 * the same piece reads right on all three Operators instead of being a scaled copy. Pure data; Operator.tsx
 * renders it.
 */
export type Motif =
  | "crest" | "horns" | "slit"          // helmet
  | "spine" | "plates" | "core"          // chest
  | "spikes" | "bands"                   // gauntlets
  | "greaves" | "fins"                   // legs
  | "sash" | "banner" | "mantle";        // class item

export type SlotLook = { motif: Motif; color: string };
export type ArmorLook = Partial<Record<SetSlot, SlotLook>>;

/** Per-set signature motifs (colors come from the set itself). */
const FAMILY_MOTIFS: Record<string, Record<SetSlot, Motif>> = {
  military: { helmet: "slit", gauntlets: "bands", chest: "plates", legs: "greaves", classItem: "sash" },
  ninja: { helmet: "slit", gauntlets: "bands", chest: "spine", legs: "fins", classItem: "sash" },
  sentinel: { helmet: "crest", gauntlets: "spikes", chest: "core", legs: "greaves", classItem: "banner" },
  street: { helmet: "slit", gauntlets: "bands", chest: "plates", legs: "fins", classItem: "mantle" },
  exotic: { helmet: "horns", gauntlets: "spikes", chest: "core", legs: "greaves", classItem: "mantle" },
  premium: { helmet: "crest", gauntlets: "bands", chest: "plates", legs: "greaves", classItem: "mantle" },
  legend: { helmet: "horns", gauntlets: "spikes", chest: "core", legs: "fins", classItem: "banner" },
  encounter: { helmet: "horns", gauntlets: "spikes", chest: "core", legs: "greaves", classItem: "mantle" },
  chapter: { helmet: "crest", gauntlets: "bands", chest: "plates", legs: "greaves", classItem: "sash" },
};
export const SET_MOTIFS: Readonly<Record<string, Record<SetSlot, Motif>>> = {
  ...Object.fromEntries(COLLECTIONS.map((c) => [c.id, FAMILY_MOTIFS[c.family]!])),
  "verdant-warden": { helmet: "horns", gauntlets: "bands", chest: "spine", legs: "greaves", classItem: "mantle" },
  "mire-stalker": { helmet: "slit", gauntlets: "bands", chest: "plates", legs: "fins", classItem: "sash" },
  "cinder-vanguard": { helmet: "crest", gauntlets: "spikes", chest: "core", legs: "greaves", classItem: "banner" },
  "frostwrought-aegis": { helmet: "crest", gauntlets: "spikes", chest: "plates", legs: "greaves", classItem: "banner" },
  "scrapborn-raider": { helmet: "slit", gauntlets: "bands", chest: "spine", legs: "fins", classItem: "sash" },
  "dune-seeker": { helmet: "horns", gauntlets: "bands", chest: "core", legs: "fins", classItem: "mantle" },
  "ashen-choir": { helmet: "horns", gauntlets: "bands", chest: "plates", legs: "greaves", classItem: "banner" },
  "hollow-star": { helmet: "crest", gauntlets: "spikes", chest: "core", legs: "greaves", classItem: "mantle" },
};

/** Scenario-exclusive pieces without a set borrow an existing motif in their own colour (no dedicated 3D model exists for them). */
export const SPECIAL_LOOKS: Readonly<Record<string, SlotLook>> = {
  "mantle-null-sovereign": { motif: "mantle", color: "#19e6ff" },
};

/** Common-tier rookie identity. Visual-only: no set bonuses, power or save migration.
 * Only the three original field pieces receive these motifs, so loot replaces them naturally. */
export const ROOKIE_ARMOR: Readonly<Record<ClassId, { name: string; color: string; motifs: Partial<Record<SetSlot, Motif>> }>> = {
  TITAN: { name: "Rookie Bulwark", color: "#79818a", motifs: { helmet: "slit", chest: "plates", legs: "greaves" } },
  HUNTER: { name: "Rookie Shadow", color: "#a84950", motifs: { helmet: "slit", chest: "spine", legs: "fins" } },
  WARLOCK: { name: "Rookie Arcanist", color: "#4a9cc5", motifs: { helmet: "crest", chest: "core", legs: "greaves" } },
};
const STARTER_ARMOR_IDS: Partial<Record<SetSlot, string>> = {
  helmet: "field-helmet", chest: "field-chest", legs: "field-legs",
};

export function armorLook(progress: Pick<PlayerProgression, "inventory" | "equippedGear"> & { transmog?: Partial<Record<SetSlot, string>> | undefined }, classId?: ClassId): ArmorLook {
  const look: ArmorLook = {};
  for (const slot of SET_SLOTS) {
    // transmog.ts: a slot may show another owned piece's look while the equipped piece keeps its stats
    const shown = progress.transmog?.[slot];
    const item = progress.inventory.find((entry) => entry.id === (shown ?? progress.equippedGear[slot]) && (!shown || entry.slot === slot))
      ?? progress.inventory.find((entry) => entry.id === progress.equippedGear[slot]);
    const set = item?.setId ? setById(item.setId) : undefined;
    const motif = set ? SET_MOTIFS[set.id]?.[slot] : undefined;
    if (set && motif) look[slot] = { motif, color: set.color };
    else if (item && SPECIAL_LOOKS[item.id] && item.slot === slot) look[slot] = SPECIAL_LOOKS[item.id]!;
    else if (classId && item?.id === STARTER_ARMOR_IDS[slot] && ROOKIE_ARMOR[classId].motifs[slot]) {
      look[slot] = { motif: ROOKIE_ARMOR[classId].motifs[slot]!, color: ROOKIE_ARMOR[classId].color };
    }
  }
  return look;
}

/** Width / height / depth multipliers on a slot's base plate for each body. */
export type Fit = { w: number; h: number; d: number };
export const BODY_FIT: Readonly<Record<BodyType, Record<SetSlot, Fit>>> = {
  male: {
    helmet: { w: 1, h: 1, d: 1 }, chest: { w: 1.06, h: 1, d: 1.04 }, gauntlets: { w: 1.05, h: 1, d: 1.05 }, legs: { w: 1.04, h: 1, d: 1.03 }, classItem: { w: 1, h: 1, d: 1 },
  },
  female: {
    helmet: { w: 0.94, h: 0.98, d: 0.95 }, chest: { w: 0.88, h: 0.96, d: 0.92 }, gauntlets: { w: 0.9, h: 0.98, d: 0.9 }, legs: { w: 0.9, h: 1.04, d: 0.9 }, classItem: { w: 0.95, h: 1, d: 0.95 },
  },
  robot: {
    helmet: { w: 1.02, h: 1.02, d: 1.05 }, chest: { w: 1.0, h: 1.04, d: 1.14 }, gauntlets: { w: 1.1, h: 1.02, d: 1.12 }, legs: { w: 1.06, h: 1, d: 1.1 }, classItem: { w: 1, h: 1, d: 1.05 },
  },
};

export const fitFor = (bodyType: BodyType, slot: SetSlot): Fit => BODY_FIT[bodyType]?.[slot] ?? BODY_FIT.male[slot];

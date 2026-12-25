/**
 * Clothing and lifestyle wear (owner's boards, Nov 1: Streetwear, Cyberpunk, Formal, Athletic, Beachwear, Tactical, Explorer,
 * Racer, Gym, Casual, plus the seasonal outfits). An outfit is a full look for the operator: the plate, undersuit, glow and
 * trim colours the body takes (character.appearance, the same channels the Appearance tab edits) with a name and a style.
 * Owned outfits are `outfit:<id>` in earnedRewards; wearing one writes its colours onto the confirmed character and remembers
 * the id on progression.outfit, so armour stats never change (that is the transmog idea: the look is clothing, the numbers
 * are the gear). Until the Godot build has modelled clothing, this is what an outfit changes on the body. Pure rules.
 */
import { nexBalance, spendNex, type NexLedger } from "./nex.ts";
import type { PlayerCharacter } from "./deployment/deployCharacter.ts";

export type Outfit = { id: string; name: string; blurb: string; style: string; price: number | null; source: string; armor: string; cloth: string; visor: string; trim: string; event?: string };
const o = (id: string, name: string, blurb: string, style: string, price: number | null, source: string, armor: string, cloth: string, visor: string, trim: string, event?: string): Outfit => ({ id, name, blurb, style, price, source, armor, cloth, visor, trim, ...(event ? { event } : {}) });

export const OUTFITS: readonly Outfit[] = [
  o("streetwear", "Streetwear", "Bomber, joggers and high-tops.", "Streetwear", 1200, "Scrapyard Bazaar", "#2a2e36", "#c8d0dc", "#ff2fd0", "#e0502a"),
  o("cyberpunk", "Cyberpunk", "Neon piping on black synth-leather.", "Cyberpunk", 1800, "Neon City: Pulse Array", "#15171c", "#3a1a5a", "#41e6ff", "#ff2fd0"),
  o("formal", "Formal", "A sharp dark suit.", "Formal", 2200, "Spire District tailor", "#1a1d24", "#f2f2f2", "#92e9f5", "#8a7a5a"),
  o("athletic", "Athletic", "Team jersey and shorts.", "Athletic", 900, "Scrapyard Bazaar", "#e0502a", "#f2f2f2", "#ffd25a", "#1a1d24"),
  o("beachwear", "Beachwear", "Sun-faded shorts and a sarong.", "Beachwear", 700, "Southern Docks", "#f5d8a0", "#2aa8c8", "#ffd25a", "#ff5a8a"),
  o("tactical", "Tactical", "Plate carrier over fatigues.", "Tactical", 1500, "Apex Gear", "#3c4650", "#6d7b5a", "#ffb000", "#20262e"),
  o("explorer", "Explorer", "Field jacket, cargo trousers, boots.", "Explorer", 1300, "Vanguard Outpost Alpha", "#6b5a3a", "#a07a4a", "#ffd25a", "#3a3024"),
  o("racer", "Racer", "A sponsor-patched racing jacket.", "Racer", 1600, "Cylinder & Co Heavy Motorworks", "#c82a2a", "#f2f2f2", "#41e6ff", "#1a1d24"),
  o("gym", "Gym", "Tank top and training shorts.", "Gym", 600, "Scrapyard Bazaar", "#f2f2f2", "#2a2e36", "#59ff7a", "#4a5058"),
  o("casual", "Casual", "A tee and worn denim.", "Casual", 500, "Scrapyard Bazaar", "#8aa0b8", "#2a3a5c", "#92e9f5", "#6a6e74"),
  // the story's clothing (owner, Dec 25: "clothing outfits … make everything fit with the main storyline"): one look for
  // each chapter of the Fracture Descent, given when the chapter's done (godot story_rewards.gd), never sold
  o("apartment-1204", "Apartment 12-04", "The hoodie and jeans you ran out of the building in.", "Story", null, "Chapter 1: The Awakening", "#3a3f48", "#5a6a82", "#92e9f5", "#c8d0dc"),
  o("haven-fatigues", "Haven-01 Fatigues", "Sergeant Rook's issue: grey fatigues and a Haven patch.", "Story", null, "Chapter 2: The War Beyond the Seal", "#4a5560", "#6d7b5a", "#ffb000", "#20262e"),
  o("mourning-coat", "Mourning Coat", "A long charcoal coat for the names of the fallen.", "Story", null, "Chapter 3: Echoes of the Fallen", "#1a1d24", "#3a3f48", "#c8d0dc", "#8a8fa0"),
  o("signal-corps", "Signal Corps", "Headset, cable harness and a NOVA-blue jacket.", "Story", null, "Chapter 4: The Origin of the Signal", "#20262e", "#2a5a7a", "#41e6ff", "#c8d0dc"),
  o("thalassian-diver", "Thalassian Diver", "A sleek pressure suit from the city beneath the sea.", "Story", null, "Chapter 5: The World That Answers", "#0f3a4a", "#1f8fa8", "#7af0ff", "#d8faff"),
  o("assembly-formal", "Assembly Formal", "The cream and gold the Assembly wore to the vote that never happened.", "Story", null, "Chapter 6: The World Responds", "#e8e0c8", "#2a2e36", "#ffd25a", "#c9a24a"),
  o("unwritten-wanderer", "Unwritten Wanderer", "Travel-worn layers in violet and dust.", "Story", null, "Chapter 7: The Unwritten Beginning", "#3a3024", "#5a3a8a", "#9a6aff", "#a07a4a"),
  o("archive-robes", "Archive Robes", "White witness robes from the Archive of First Contact.", "Story", null, "Chapter 8: The Voices Beyond", "#f2f2f2", "#c8d0dc", "#92e9f5", "#c9a24a"),
  o("keepers-mantle", "Keeper's Mantle", "The First Keeper's gold-edged mantle over black.", "Story", null, "Chapter 9: The First Keeper", "#15161c", "#3a3024", "#ffd27a", "#c9a24a"),
  o("null-expanse", "Null Expanse", "Black on black with one thin white seam, from beyond the Dominion's edge.", "Story", null, "Chapter 10: The Dominion of the Unnamed", "#0a0b0e", "#15161c", "#f2f2f2", "#5a5e66"),
  // seasonal (seasonal.ts): sold only while the event runs
  o("halloween-witch", "Haunted Coven", "Black and violet, cobweb lace.", "Halloween", 2500, "Halloween Collection", "#15161c", "#3b1a66", "#7a3aff", "#c85a14", "halloween"),
  o("winter-festive", "Festive Red", "Red and white, fur trim.", "Winter", 2500, "Winter Collection", "#8a1f1f", "#f2f2f2", "#9fd8ff", "#c9a24a", "winter"),
  o("spring-pastel", "Spring Pastel", "Soft pink and mint.", "Spring", 2000, "Spring Collection", "#f5b8d0", "#b8e8a0", "#ff8ac0", "#f2f2f2", "spring"),
  o("summer-tropical", "Tropical", "Bright flowers on white.", "Summer", 2000, "Summer Festival", "#ff5a8a", "#f2f2f2", "#ffd25a", "#2aa8c8", "summer"),
  o("anniversary-gold", "Anniversary Gold", "Gold on black, the first-year look.", "Anniversary", null, "Anniversary: log in during the event", "#ffe08a", "#15161c", "#ffd25a", "#c9a24a", "anniversary"),
];

export const outfitById = (id: string): Outfit | undefined => OUTFITS.find((x) => x.id === id);
export const ownsOutfit = (p: { earnedRewards: readonly string[] }, id: string): boolean => p.earnedRewards.includes(`outfit:${id}`);

export type OutfitStore = { earnedRewards: string[]; nexLedger: NexLedger; character: PlayerCharacter | null; outfit: string | null };

export function grantOutfit<P extends { earnedRewards: string[] }>(p: P, id: string): P {
  if (!outfitById(id) || p.earnedRewards.includes(`outfit:${id}`)) return p;
  return { ...p, earnedRewards: [...p.earnedRewards, `outfit:${id}`] };
}
/** puts an owned outfit on: its colours go on the confirmed character, the id is remembered */
export function wearOutfit<P extends OutfitStore>(p: P, id: string): P {
  const x = outfitById(id);
  if (!x || !ownsOutfit(p, id) || !p.character) return p;
  return { ...p, outfit: id, character: { ...p.character, appearance: { ...p.character.appearance, armor: x.armor, cloth: x.cloth, visor: x.visor, trim: x.trim } } };
}
/** buys (ledger key `outfit:<id>`) and wears; event outfits only while the event runs */
export function buyOutfit<P extends OutfitStore>(p: P, id: string, activeEvents: readonly string[] = []): { progression: P; message: string } | { error: string } {
  const x = outfitById(id);
  if (!x) return { error: "No such outfit" };
  if (!p.character) return { error: "Confirm your operator in the Identity Forge first" };
  if (ownsOutfit(p, id)) return { progression: wearOutfit(p, id), message: `Wearing ${x.name}` };
  if (x.price === null) return { error: `${x.name} isn't for sale: ${x.source}` };
  if (x.event && !activeEvents.includes(x.event)) return { error: `${x.name} is only sold during its event (${x.source})` };
  const ledger = spendNex(p.nexLedger, `outfit:${id}`, x.price);
  if (!ledger) return { error: `Needs ${x.price} Nex (you have ${nexBalance(p.nexLedger)})` };
  return { progression: wearOutfit(grantOutfit({ ...p, nexLedger: ledger }, id), id), message: `Bought ${x.name} · -${x.price} Nex` };
}

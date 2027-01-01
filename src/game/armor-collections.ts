import type { ArmorEffects, ArmorSet } from "./armor-sets";

/**
 * The five armor families (30 collections). They are ordinary ArmorSets with no region, so pieces mix
 * freely with any other gear and 2/4-piece synergies stay optional. Each collection names where it drops
 * (identifiable sources) and whether vendors may ever sell it (raid/dungeon/exotic gear never).
 */
export type ArmorFamily = "military" | "ninja" | "sentinel" | "street" | "exotic" | "premium" | "legend" | "encounter" | "chapter";
/** The board's armor variants & styles (owner, Nov 1): a silhouette and fit, shown on the card; the numbers stay in the bonuses. */
export type ArmorStyle = "light" | "medium" | "heavy" | "stealth" | "cyber" | "tech" | "ranger" | "tribal" | "royal" | "elemental" | "reality";
export const STYLE_LABEL: Record<ArmorStyle, string> = { light: "Light (speed)", medium: "Medium (balanced)", heavy: "Heavy (defense)", stealth: "Stealth (infiltration)", cyber: "Cyber", tech: "Tech", ranger: "Ranger", tribal: "Tribal", royal: "Royal", elemental: "Elemental", reality: "Reality (Fracture energy)" };
export type LootActivity = "public-event" | "patrol" | "story" | "elite" | "dungeon" | "raid" | "secret" | "race" | "parkour" | "black-market" | "unique-encounter" | "chapter";
export type VendorTier = 1 | 2 | 3 | 4 | 5;
export type Collection = ArmorSet & { family: ArmorFamily; sources: LootActivity[]; vendorTier: VendorTier | null; style: ArmorStyle };

export const FAMILY_LABEL: Record<ArmorFamily, string> = {
  military: "Military & Tactical", ninja: "Ninja & Assassin", sentinel: "Resonance Guard", street: "Urban Street & Racing", exotic: "Exotic & Reality-Corrupted",
  premium: "Premium Class Sets", legend: "Legend Sets", encounter: "Unique Encounter Relics", chapter: "Fracture Descent Chapter Sets",
};
/** the default style of a family's collections; a spec may name its own */
const FAMILY_STYLE: Record<ArmorFamily, ArmorStyle> = { military: "medium", ninja: "stealth", sentinel: "tech", street: "light", exotic: "reality", premium: "heavy", legend: "elemental", encounter: "royal", chapter: "medium" };

type Spec = [id: string, name: string, color: string, tagline: string, element: ArmorSet["element"], two: [string, Partial<ArmorEffects>], four: [string, Partial<ArmorEffects>], sources: LootActivity[], tier: VendorTier | null, style?: ArmorStyle];

const describe = (e: Partial<ArmorEffects>) => Object.entries(e).map(([k, v]) => {
  const n = v ?? 0;
  const pct = `${Math.round(n * 100)}%`;
  return k === "resist" ? `Incoming damage −${pct}` : k === "weaponDamage" ? `Weapon damage +${pct}` : k === "moveSpeed" ? `Move ${pct} faster` : k === "slideBoost" ? `Slides ${pct} further` : k === "abilityRecharge" ? `Abilities recharge ${pct} faster` : `Regenerate ${n} hull/s`;
}).join(", ") + ".";

const FAMILIES: Record<ArmorFamily, { slots: [string, string, string, string, string]; specs: Spec[] }> = {
  military: { slots: ["Helmet", "Gauntlets", "Plate Carrier", "Fatigues", "Rig"], specs: [
    ["ironwatch", "Ironwatch", "#8a9aa6", "Ceramic plates and utility pouches.", "KINETIC", ["Steady Hands", { weaponDamage: 0.05, resist: 0.03 }], ["Hold the Line", { resist: 0.08 }], ["patrol", "public-event"], 1],
    ["ghost-recon", "Ghost Recon", "#3c4650", "Lightweight black suppressed-tech kit.", "KINETIC", ["Quiet Step", { moveSpeed: 0.06 }], ["Phantom Push", { moveSpeed: 0.05, slideBoost: 0.1 }], ["patrol", "elite"], 2],
    ["vanguard-siege", "Vanguard Siege", "#6d7b5a", "Heavy plated military armor.", "KINETIC", ["Siege Plating", { resist: 0.08 }], ["Unbroken", { resist: 0.1 }], ["elite", "public-event"], 3],
    ["wasteland-ranger", "Wasteland Ranger", "#a07a4a", "Scavenged armor and ammo belts.", "KINETIC", ["Make Do", { regen: 0.8 }], ["Long Haul", { regen: 1, moveSpeed: 0.04 }], ["patrol", "story"], 1],
    ["nightfall-operator", "Nightfall Operator", "#20262e", "Matte black with low-profile lighting.", "ARC", ["Dead Eye", { weaponDamage: 0.07 }], ["Lights Out", { weaponDamage: 0.08, moveSpeed: 0.03 }], ["elite", "secret"], 3],
    ["aegis-battalion", "Aegis Battalion", "#b0b8c0", "Advanced military exoskeleton.", "ARC", ["Battalion Shield", { resist: 0.06 }], ["Heavy Support", { resist: 0.06, weaponDamage: 0.08 }], ["public-event", "elite"], 4],
  ] },
  ninja: { slots: ["Mask", "Wraps", "Garb", "Leggings", "Sash"], specs: [
    ["shadow-veil", "Shadow Veil", "#1a1c24", "Layered black fabric, hidden plates.", "ARC", ["Unseen", { moveSpeed: 0.05 }], ["Veil Walk", { moveSpeed: 0.05, slideBoost: 0.12 }], ["secret", "patrol"], 2],
    ["crimson-ronin", "Crimson Ronin", "#b0222e", "Futuristic samurai plates and coat.", "THERMAL", ["Blade Discipline", { weaponDamage: 0.07 }], ["Ronin's Oath", { weaponDamage: 0.1, resist: 0.04 }], ["dungeon", "story"], null],
    ["phantom-circuit", "Phantom Circuit", "#29e0ff", "Flexible armor with energy channels.", "ARC", ["Energy Flow", { abilityRecharge: 0.08 }], ["Circuit Trail", { abilityRecharge: 0.08, moveSpeed: 0.05 }], ["elite", "parkour"], 3],
    ["void-serpent", "Void Serpent", "#5a2a8a", "Segmented armor, serpent motifs.", "ARC", ["Coil", { slideBoost: 0.12 }], ["Strike Back", { weaponDamage: 0.08, moveSpeed: 0.04 }], ["dungeon"], null],
    ["silent-lotus", "Silent Lotus", "#d8c8d0", "Light hood, armored wraps.", "BIO", ["Soft Step", { moveSpeed: 0.06 }], ["Bloom", { regen: 1, moveSpeed: 0.03 }], ["secret", "patrol"], 2],
    ["eclipse-stalker", "Eclipse Stalker", "#30303a", "Dark reflective angular armor.", "ARC", ["Precision", { weaponDamage: 0.08 }], ["Totality", { weaponDamage: 0.1 }], ["raid"], null],
  ] },
  sentinel: { slots: ["Visor Helm", "Gauntlets", "Core Plate", "Greaves", "Emblem"], specs: [
    ["solar-sentinel", "Solar Sentinel", "#ff4a2a", "Red and gold energy armor.", "THERMAL", ["Solar Charge", { weaponDamage: 0.08 }], ["Flare Burst", { weaponDamage: 0.1, abilityRecharge: 0.04 }], ["public-event", "story"], 4],
    ["frost-sentinel", "Frost Sentinel", "#4aa8ff", "Blue and silver control armor.", "CRYO", ["Chill Guard", { resist: 0.07 }], ["Permafrost", { resist: 0.06, abilityRecharge: 0.06 }], ["public-event", "elite"], 4],
    ["verdant-sentinel", "Verdant Sentinel", "#3ccf5a", "Green armor, organic details.", "BIO", ["Photosynthesis", { regen: 1 }], ["Overgrowth", { regen: 1.4 }], ["public-event", "patrol"], 4],
    ["eclipse-sentinel", "Eclipse Sentinel", "#7a3aff", "Black and violet void armor.", "ARC", ["Umbra", { weaponDamage: 0.06 }], ["Event Horizon", { weaponDamage: 0.06, resist: 0.06 }], ["elite", "dungeon"], null],
    ["nova-sentinel", "Nova Sentinel", "#d8faff", "White and cyan amplifier armor.", "ARC", ["Amplify", { abilityRecharge: 0.1 }], ["Supernova", { abilityRecharge: 0.12 }], ["story", "elite"], 4],
    ["prismatic-vanguard", "Prismatic Vanguard", "#ff7ad8", "Multicolor reactive plating.", "ARC", ["Spectrum", { abilityRecharge: 0.05, weaponDamage: 0.04 }], ["Full Spectrum", { abilityRecharge: 0.06, resist: 0.05, moveSpeed: 0.03 }], ["raid"], null],
  ] },
  street: { slots: ["Cap", "Gloves", "Jacket", "Joggers", "Bag"], specs: [
    ["neon-phantom", "Neon Phantom", "#ff2fd0", "Technical streetwear, luminous piping.", "ARC", ["Night Sprint", { moveSpeed: 0.07 }], ["Rooftop Flow", { moveSpeed: 0.06, slideBoost: 0.15 }], ["parkour", "patrol"], 2],
    ["blackmarket-runner", "Blackmarket Runner", "#4a4048", "Hoodies and concealed armor.", "KINETIC", ["Smuggler", { moveSpeed: 0.05 }], ["Clean Getaway", { moveSpeed: 0.05, resist: 0.05 }], ["black-market"], 5],
    ["overdrive", "Overdrive", "#ffb000", "Racing jacket and protective helmet.", "KINETIC", ["Pit Crew", { resist: 0.05 }], ["Redline", { moveSpeed: 0.07, resist: 0.04 }], ["race"], null],
    ["chrome-rebel", "Chrome Rebel", "#c8d0dc", "Metallic streetwear, custom plates.", "KINETIC", ["Quick Draw", { weaponDamage: 0.05, moveSpeed: 0.03 }], ["Rebel Yell", { weaponDamage: 0.07, moveSpeed: 0.04 }], ["patrol", "race"], 2],
    ["ghostline", "Ghostline", "#9aa4b0", "Minimalist urban tactical clothing.", "ARC", ["Blend In", { slideBoost: 0.1 }], ["Gone", { moveSpeed: 0.06, slideBoost: 0.1 }], ["parkour", "secret"], 3],
    ["aftershock", "Aftershock", "#e0502a", "Heavy streetwear, impact protection.", "KINETIC", ["Brace", { resist: 0.07 }], ["Shockwave", { resist: 0.06, weaponDamage: 0.06 }], ["public-event", "black-market"], 5],
  ] },
  exotic: { slots: ["Crown", "Grasps", "Core", "Striders", "Relic"], specs: [
    ["null-sovereign", "Null Sovereign", "#00e0ff", "Black armor, cyan reactor.", "ARC", ["Null Field", { abilityRecharge: 0.08 }], ["Sovereign Stun", { abilityRecharge: 0.08, resist: 0.06 }], ["raid"], null],
    ["rime-alpha", "Rime Alpha", "#a8eaff", "Frost-covered crystalline plating.", "CRYO", ["Crystal Skin", { resist: 0.09 }], ["Absolute Zero", { resist: 0.08, abilityRecharge: 0.06 }], ["dungeon"], null],
    ["fractureborn", "Fractureborn", "#ff3aa0", "Armor splitting between realities.", "ARC", ["Phase Shift", { moveSpeed: 0.06 }], ["Reality Tear", { weaponDamage: 0.1, abilityRecharge: 0.05 }], ["secret", "raid"], null],
    ["starfall-monarch", "Starfall Monarch", "#ffe08a", "Cosmic metal and floating fragments.", "ARC", ["Starlight", { abilityRecharge: 0.1 }], ["Monarch's Fall", { abilityRecharge: 0.12, weaponDamage: 0.05 }], ["raid"], null],
    ["abyssal-warden", "Abyssal Warden", "#1a5a7a", "Pressure-resistant deep-sea armor.", "CRYO", ["Pressure Seal", { resist: 0.08 }], ["Abyss Hunter", { resist: 0.06, regen: 1 }], ["dungeon", "secret"], null],
    ["chrono-revenant", "Chrono Revenant", "#b0ff6a", "Time-distorted armor with trails.", "ARC", ["Borrowed Time", { abilityRecharge: 0.1 }], ["Rewind", { abilityRecharge: 0.1, regen: 1 }], ["raid", "secret"], null],
  ] },
  // the owner's "Expanded Equipment" board (Nov 1): the class sets with full visuals, and the named sets beside them. Ashen
  // Covenant and Warden are not repeated here: the Ashen Choir raid set and the Verdant Warden regional set already are them.
  premium: { slots: ["Helm", "Gauntlets", "Cuirass", "Greaves", "Mantle"], specs: [
    ["titan-bulwark", "Titan Bulwark", "#c9a24a", "Gold-edged steel plate: heavy, defensive, immovable.", "KINETIC", ["Bulwark Plating", { resist: 0.09 }], ["Immovable", { resist: 0.1, regen: 0.8 }], ["elite", "dungeon"], 4, "heavy"],
    ["hunter-vanguard", "Hunter Vanguard", "#3a4a5c", "Dark hooded kit built for mobility and precision.", "ARC", ["Quickstep", { moveSpeed: 0.07 }], ["Marksman's Edge", { weaponDamage: 0.09, slideBoost: 0.1 }], ["elite", "parkour"], 4, "light"],
    ["warlock-arcanist", "Warlock Arcanist", "#7a3aff", "Violet-lit robes and plates for magic and control.", "ARC", ["Attunement", { abilityRecharge: 0.1 }], ["Dominion", { abilityRecharge: 0.1, weaponDamage: 0.05 }], ["elite", "story"], 4, "tech"],
    ["goliath-wrathguard", "Goliath Wrathguard", "#b0222e", "Red and black war plate: power, hybrid, relentless.", "THERMAL", ["Wrath", { weaponDamage: 0.08 }], ["Juggernaut", { weaponDamage: 0.08, resist: 0.07 }], ["elite", "public-event"], 4, "heavy"],
    ["frostveil-knight", "Frostveil Knight", "#9fd8ff", "Ice-crystal plate from the Winter collection.", "CRYO", ["Rime Ward", { resist: 0.08 }], ["Winter's Reign", { resist: 0.07, abilityRecharge: 0.06 }], ["public-event"], null, "royal"],
  ] },
  legend: { slots: ["Crown", "Grasps", "Carapace", "Striders", "Sigil"], specs: [
    ["dragonite", "Dragonite", "#d13a2a", "Scale plate forged from Dragonite. Nobody will say where it came from.", "THERMAL", ["Dragon Scale", { resist: 0.08 }], ["Dragonfire", { weaponDamage: 0.12 }], ["secret", "elite"], null, "tribal"],
    ["voidwalker", "Voidwalker", "#3b1a66", "Armor that phases a step out of the world.", "ARC", ["Phase", { moveSpeed: 0.06 }], ["Void Step", { abilityRecharge: 0.08, moveSpeed: 0.04 }], ["dungeon", "secret"], null, "stealth"],
    ["sungazer", "Sungazer", "#ffd25a", "Gold plate that drinks the Solara sun.", "THERMAL", ["Solar Grace", { weaponDamage: 0.07 }], ["Zenith", { weaponDamage: 0.08, abilityRecharge: 0.05 }], ["public-event", "story"], 4, "royal"],
    ["oceanic", "Oceanic", "#2aa8c8", "Thalassian pressure plate, teal and bright.", "CRYO", ["Tidal Ward", { resist: 0.07 }], ["Deep Current", { regen: 1.2, resist: 0.05 }], ["dungeon"], null, "medium"],
    ["reaver", "Reaver", "#6b6f78", "Wasteland hunter's kit, stitched from kills.", "KINETIC", ["Scavenger", { regen: 0.8 }], ["Reaver's Due", { weaponDamage: 0.07, regen: 0.6 }], ["patrol", "black-market"], 3, "ranger"],
    ["celestial", "Celestial", "#e8e6ff", "White-gold plate lit from within.", "ARC", ["Starlit", { abilityRecharge: 0.08 }], ["Ascendant", { abilityRecharge: 0.1, resist: 0.05 }], ["raid"], null, "royal"],
    ["shadowborne", "Shadowborne", "#15161c", "Night-black plate with a violet seam.", "ARC", ["Shadowstep", { moveSpeed: 0.06, slideBoost: 0.08 }], ["Nightborn", { weaponDamage: 0.08, moveSpeed: 0.04 }], ["secret", "dungeon"], null, "stealth"],
    ["neon-tactical", "Neon Tactical", "#2fd3ff", "Neon City grid-synced tactical plate.", "ARC", ["Grid Sync", { abilityRecharge: 0.06, moveSpeed: 0.03 }], ["Overclock", { weaponDamage: 0.06, abilityRecharge: 0.06 }], ["elite", "race", "black-market"], 3, "cyber"],
  ] },
  // the unique encounters' own armour (owner, Dec 25: "work on armor and rewards for all unique encounters"): one set
  // for each of the 18 encounters that had none, worn by nobody who didn't beat it — the whole set is the first clear's
  // reward (godot encounters.gd ENCOUNTER_SET; Rime Alpha, the Dark Knight's Null Sovereign, the Red Ronin's Crimson
  // Ronin, Vyrak's Dragonite and the Leviathan's Abyssal Warden already had theirs). Never sold, never in another drop.
  encounter: { slots: ["Visage", "Grips", "Plate", "Greaves", "Seal"], specs: [
    ["unbroken-glass", "Unbroken Glass", "#bfe9ff", "Prismatic plate grown from the anomaly that would not shatter.", "ARC", ["Refraction", { resist: 0.07, abilityRecharge: 0.04 }], ["Unbroken", { resist: 0.1, regen: 0.8 }], ["unique-encounter"], null, "reality"],
    ["core-lattice", "Core Lattice", "#36d6ff", "Lattice armour cut from the System Core's shell, still humming.", "ARC", ["Overclocked", { abilityRecharge: 0.1 }], ["System Override", { abilityRecharge: 0.1, weaponDamage: 0.06 }], ["unique-encounter"], null, "tech"],
    ["hollow-saint", "Hollow Saint", "#e8e2c8", "A pale veil and a cracked halo that still glows in the swamp's dark.", "BIO", ["Benediction", { regen: 1.2 }], ["Last Rite", { regen: 1.2, resist: 0.07 }], ["unique-encounter"], null, "royal"],
    ["drowned-court", "Drowned Court", "#1f8fa8", "Barnacled royal plate of the Monarch's court, cold from the deep.", "CRYO", ["Tidebound", { resist: 0.08 }], ["The Drowning", { resist: 0.06, weaponDamage: 0.08 }], ["unique-encounter"], null, "royal"],
    ["vaelith-memory", "Vaelith's Memory", "#ff6a2a", "Scales the dragon who remembers gave freely. They are warm to the touch.", "THERMAL", ["Remembered Fire", { weaponDamage: 0.08 }], ["Old Flame", { weaponDamage: 0.1, regen: 0.8 }], ["unique-encounter"], null, "elemental"],
    ["colossus-ruin", "Colossus Ruin", "#8c8478", "Ruin-stone plate quarried from the sleeping Colossus. Nothing moves it.", "KINETIC", ["Bedrock", { resist: 0.1 }], ["Slumber's End", { resist: 0.1, weaponDamage: 0.05 }], ["unique-encounter"], null, "heavy"],
    ["exiled-architect", "Exiled Architect", "#ffd27a", "The Architect's drafting armour: brass, glass and folded light.", "ARC", ["Blueprint", { abilityRecharge: 0.08, slideBoost: 0.08 }], ["Grand Design", { abilityRecharge: 0.12, resist: 0.04 }], ["unique-encounter"], null, "tech"],
    ["sovereign-grove", "Sovereign Grove", "#4ccf5a", "Living bark and spore-silk from the Verdant Sovereign's grove.", "BIO", ["Root and Crown", { regen: 1.2 }], ["Overgrowth", { regen: 1.4, moveSpeed: 0.04 }], ["unique-encounter"], null, "tribal"],
    ["phantom-broker", "Phantom Broker", "#ff2fd0", "The Black Market Phantom's coat: a ledger of debts sewn into the lining.", "ARC", ["Off the Books", { moveSpeed: 0.07 }], ["Vanishing Act", { moveSpeed: 0.06, weaponDamage: 0.07 }], ["unique-encounter"], null, "stealth"],
    ["undercity-king", "Undercity King", "#6a5a3a", "A crown of rebar and a coat of tunnel plate from the King Beneath.", "KINETIC", ["Down Below", { resist: 0.08 }], ["The King's Due", { weaponDamage: 0.08, resist: 0.06 }], ["unique-encounter"], null, "heavy"],
    ["clockwork-saint", "Clockwork Saint", "#b8f0ff", "Frost-rimed gears that tick a breath behind the world.", "CRYO", ["Stopped Clock", { abilityRecharge: 0.1 }], ["Borrowed Hour", { abilityRecharge: 0.1, regen: 1 }], ["unique-encounter"], null, "reality"],
    ["eternal-huntress", "Eternal Huntress", "#3a6a4a", "The Mistwood huntress's cloak and bone-light armour. It never rustles.", "BIO", ["Mistwalk", { moveSpeed: 0.07 }], ["The Long Hunt", { weaponDamage: 0.1, moveSpeed: 0.04 }], ["unique-encounter"], null, "ranger"],
    ["iron-behemoth", "Iron Behemoth", "#5a6068", "War-machine plate torn off the Behemoth, still scorched.", "KINETIC", ["Armour Plating", { resist: 0.1 }], ["Warzone", { resist: 0.08, weaponDamage: 0.08 }], ["unique-encounter"], null, "heavy"],
    ["gale-regent", "Gale Regent", "#9fd6ff", "Cloud-silk and storm-iron from the Regent's crown. The hem never stops moving.", "ARC", ["Tailwind", { moveSpeed: 0.07 }], ["Eye of the Storm", { moveSpeed: 0.05, abilityRecharge: 0.08 }], ["unique-encounter"], null, "reality"],
    ["lightweaver", "Lightweaver", "#7dffb8", "Woven aurora, fine as thread and warm as breath. It shifts colour when you turn.", "CRYO", ["Warp and Weft", { abilityRecharge: 0.08 }], ["Finished Colour", { abilityRecharge: 0.08, weaponDamage: 0.07 }], ["unique-encounter"], null, "reality"],
    ["vault-warden", "Vault Warden", "#6f8a8e", "Reef-stone plate from the Warden's post. Weathered, patient, and very hard to move.", "KINETIC", ["Sentry", { resist: 0.1 }], ["Promise Kept", { resist: 0.08, regen: 0.8 }], ["unique-encounter"], null, "heavy"],
    ["last-dispatcher", "Last Dispatcher", "#ffb347", "Amber lane-light plating from the hub's old dispatch mind. It always points the way out.", "ARC", ["Green Wave", { moveSpeed: 0.07 }], ["Rerouted", { moveSpeed: 0.05, abilityRecharge: 0.08 }], ["unique-encounter"], null, "tech"],
    ["the-hush", "The Hush", "#dfe9f0", "Silence-lined rime plate. Nothing you wear in it makes a sound.", "CRYO", ["Muffled", { resist: 0.07 }], ["Heard", { resist: 0.07, weaponDamage: 0.07 }], ["unique-encounter"], null, "stealth"],
  ] },
  // the story's own armour (owner, Dec 25: "make everything fit with the main storyline"): one set for each chapter of the
  // Fracture Descent, handed over whole when the chapter's last mission is done (godot story_rewards.gd). Never sold.
  chapter: { slots: ["Helm", "Gloves", "Vest", "Trousers", "Insignia"], specs: [
    ["haven-vanguard", "Haven Vanguard", "#6f8796", "Haven-01 issue plate, handed out the night the first seal broke.", "KINETIC", ["First Night", { resist: 0.06 }], ["The First War", { resist: 0.06, weaponDamage: 0.06 }], ["chapter"], null, "medium"],
    ["sealbreaker", "Sealbreaker", "#c0502a", "Scorched field kit from the war beyond the seal.", "THERMAL", ["Burning Sky", { weaponDamage: 0.07 }], ["Second Boundary", { weaponDamage: 0.08, resist: 0.05 }], ["chapter"], null, "heavy"],
    ["fallen-echo", "Fallen Echo", "#8a8fa0", "Grey mourning plate stitched with the names of the fallen.", "ARC", ["Borrowed Voices", { abilityRecharge: 0.07 }], ["The Keeper's Debt", { abilityRecharge: 0.08, regen: 0.8 }], ["chapter"], null, "stealth"],
    ["fifth-signal", "Fifth Signal", "#41e6ff", "Signal-corps armour that hums on the Fifth Signal's frequency.", "ARC", ["Listening", { abilityRecharge: 0.08 }], ["The Sixth Authority", { abilityRecharge: 0.1, weaponDamage: 0.05 }], ["chapter"], null, "tech"],
    ["deep-listener", "Deep Listener", "#1f8fa8", "Thalassian pressure armour from the voice beneath the sea.", "CRYO", ["The Silent Deep", { resist: 0.07 }], ["The Right to Choose", { resist: 0.06, regen: 1 }], ["chapter"], null, "medium"],
    ["accord-warden", "Accord Warden", "#d8c070", "The armour of those who would not let the Authority be owned.", "KINETIC", ["The Original Accord", { resist: 0.07, weaponDamage: 0.04 }], ["The Five Must Answer", { weaponDamage: 0.08, resist: 0.06 }], ["chapter"], null, "royal"],
    ["sixth-channel", "Sixth Channel", "#9a6aff", "Unwritten plate that carries the Sixth Channel's light.", "ARC", ["Unwritten", { moveSpeed: 0.06 }], ["What Remains Connected", { abilityRecharge: 0.08, moveSpeed: 0.05 }], ["chapter"], null, "reality"],
    ["meridian-witness", "Meridian Witness", "#e8e6ff", "White witness armour from the archive of first contact.", "ARC", ["The Witness Gallery", { abilityRecharge: 0.08, resist: 0.04 }], ["The Chamber of the Unnamed", { abilityRecharge: 0.1, resist: 0.06 }], ["chapter"], null, "royal"],
    ["keepers-succession", "Keeper's Succession", "#ffd27a", "The First Keeper's mantle, passed on in the Vault of Succession.", "ARC", ["Continuance", { regen: 1.2 }], ["The First Keeper", { regen: 1.2, abilityRecharge: 0.08 }], ["chapter"], null, "royal"],
    ["last-witness", "Last Witness", "#15161c", "Null-black plate from the Dominion's edge. It remembers every name.", "ARC", ["The Null Expanse", { weaponDamage: 0.08, moveSpeed: 0.04 }], ["The Last Unnamed", { weaponDamage: 0.12, resist: 0.06 }], ["chapter"], null, "reality"],
  ] },
};

export const COLLECTIONS: readonly Collection[] = (Object.entries(FAMILIES) as [ArmorFamily, (typeof FAMILIES)[ArmorFamily]][]).flatMap(([family, { slots, specs }]) =>
  specs.map(([id, name, color, tagline, element, two, four, sources, tier, style]) => ({
    id, name, regionId: "", element, color, tagline, family, sources, vendorTier: tier, style: style ?? FAMILY_STYLE[family],
    pieces: { helmet: `${name} ${slots[0]}`, gauntlets: `${name} ${slots[1]}`, chest: `${name} ${slots[2]}`, legs: `${name} ${slots[3]}`, classItem: `${name} ${slots[4]}` },
    two: { name: two[0], description: describe(two[1]), effects: two[1] },
    four: { name: four[0], description: describe(four[1]), effects: four[1] },
  })),
);

/** Raid, dungeon and exotic gear keep their prestige: no vendor may stock them. */
export const vendorSellable = (c: Collection, tier: VendorTier) => c.vendorTier !== null && c.vendorTier <= tier && c.family !== "exotic";
export const collectionsFrom = (activity: LootActivity) => COLLECTIONS.filter((c) => c.sources.includes(activity));

/** Bad-luck protection: every PITY_RUNS completions of the same activity guarantees a collection piece. */
export const PITY_RUNS = 3;
const hash = (s: string) => s.split("").reduce((a, c) => (a * 31 + c.charCodeAt(0)) >>> 0, 17);
/** Deterministic piece for the nth run of an activity source; null when this run isn't a reward run. */
export function collectionReward(activity: LootActivity, key: string, run: number, firstClear: boolean) {
  if (!firstClear && run % PITY_RUNS !== 0) return null;
  const pool = collectionsFrom(activity);
  if (!pool.length) return null;
  const h = hash(`${key}:${run}`);
  const slots = ["helmet", "gauntlets", "chest", "legs", "classItem"] as const;
  return { setId: pool[h % pool.length]!.id, slot: slots[(h >>> 8) % slots.length]! };
}

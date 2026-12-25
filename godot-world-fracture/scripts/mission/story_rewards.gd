extends RefCounted
## The story's rewards (owner, Dec 25: "make everything fit with the main storyline … rewards"): finishing a chapter of the
## Fracture Descent hands over that chapter's armour set (whole, legendary, at the operator's power +20 — the "chapter"
## family in src/game/armor-collections.ts) and its clothing outfit (src/game/clothing-sets.ts, style "Story"), once.
## The mission that closes each chapter is trophies.gd CHAPTERS'. `backfill` pays every chapter already finished and not
## yet paid (profile `chapter_rewards`), so an old save catches up; aftershock.gd calls it as each mission is done.

const Gear := preload("res://scripts/gear/gear_store.gd")
const Trophies := preload("res://scripts/progress/trophies.gd")

## chapter -> [armour set, outfit]
const REWARDS := {
	1: ["haven-vanguard", "apartment-1204"], 2: ["sealbreaker", "haven-fatigues"], 3: ["fallen-echo", "mourning-coat"],
	4: ["fifth-signal", "signal-corps"], 5: ["deep-listener", "thalassian-diver"], 6: ["accord-warden", "assembly-formal"],
	7: ["sixth-channel", "unwritten-wanderer"], 8: ["meridian-witness", "archive-robes"], 9: ["keepers-succession", "keepers-mantle"],
	10: ["last-witness", "null-expanse"],
}

## pays what's due into `inv` (the caller saves it) and marks it in `p`; returns the lines to toast
static func backfill(p: Dictionary, inv: Dictionary) -> Array:
	var paid: Array = p.get("chapter_rewards", []) if p.get("chapter_rewards") is Array else []
	var done: Array = p.get("aftershock_done", [])
	var lines: Array = []
	for c in Trophies.CHAPTERS:
		var n: int = c[0]
		if paid.has(n) or not done.has(String(c[2])):
			continue
		var r: Array = REWARDS[n]
		var power := Gear.operator_power(inv, int(p.get("level", 1))) + 20.0
		var got := Gear.grant_set(inv, String(r[0]), power, "Chapter %d: %s" % [n, String(c[1])])
		for it in got:
			it.rarity = "legendary"
		if not (inv.get("outfits") is Array):
			inv.outfits = []
		if not (inv.outfits as Array).has(String(r[1])):
			(inv.outfits as Array).append(String(r[1]))
		paid.append(n)
		var st := Gear.armor_set(String(r[0]))
		var o := Gear.outfit(String(r[1]))
		lines.append("CHAPTER %d · the %s armour set and the %s outfit" % [n, String(st.get("name", r[0])), String(o.get("name", r[1]))])
	p["chapter_rewards"] = paid
	return lines

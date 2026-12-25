extends SceneTree
## Story rewards (story_rewards.gd): each chapter of the Fracture Descent has its own armour set and outfit, both in the
## catalogue and never for sale; finishing a chapter's last mission hands over all five pieces and the outfit, once, and an
## old save that finished chapters earlier catches up.

const Rewards := preload("res://scripts/mission/story_rewards.gd")
const Trophies := preload("res://scripts/progress/trophies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	ok(Rewards.REWARDS.size() == 10 and Trophies.CHAPTERS.size() == 10, "ten chapters, ten rewards")
	var seen := {}
	for n in Rewards.REWARDS:
		var r: Array = Rewards.REWARDS[n]
		var st := Gear.armor_set(String(r[0]))
		var o := Gear.outfit(String(r[1]))
		ok(not st.is_empty(), "chapter %d armour %s is in the catalogue" % [n, r[0]])
		ok(not o.is_empty() and o.price == null and String(o.source).begins_with("Chapter %d:" % n), "chapter %d outfit %s is story-only" % [n, r[1]])
		ok(not seen.has(r[0]) and not seen.has(r[1]), "chapter %d rewards are its own" % n)
		seen[r[0]] = true
		seen[r[1]] = true
	# nothing before the first chapter's last mission
	var inv := Gear.fresh()
	var p := { "level": 20, "aftershock_done": ["02", "03", "09"] }
	ok(Rewards.backfill(p, inv).is_empty(), "nothing until the chapter's done")
	# chapter 1 done
	p.aftershock_done.append("10")
	var before := (inv.items as Array).size()
	var lines := Rewards.backfill(p, inv)
	ok(lines.size() == 1 and String(lines[0]).begins_with("CHAPTER 1"), "chapter 1 pays %s" % str(lines))
	ok((inv.items as Array).size() == before + 5, "all five pieces")
	var legendary := true
	for it in (inv.items as Array).slice(before):
		legendary = legendary and it.rarity == "legendary" and it.set == "haven-vanguard"
	ok(legendary, "pieces are the Haven Vanguard set, legendary")
	ok((inv.outfits as Array).has("apartment-1204"), "the outfit's owned")
	ok(Gear.buy_outfit(inv, {"nex": 0}, "apartment-1204").begins_with("Wearing"), "and wearable")
	ok(Rewards.backfill(p, inv).is_empty() and (inv.items as Array).size() == before + 5, "pays once")
	# an old save that finished the whole story catches up in one go
	var inv2 := Gear.fresh()
	var all := []
	for c in Trophies.CHAPTERS:
		all.append(String(c[2]))
	var p2 := { "level": 50, "aftershock_done": all }
	var l2 := Rewards.backfill(p2, inv2)
	ok(l2.size() == 10 and (p2.chapter_rewards as Array).size() == 10, "an old save gets all ten")
	ok((inv2.outfits as Array).has("null-expanse") and (inv2.items as Array).size() >= 50, "last chapter's outfit and fifty pieces")
	ok(Gear.buy_outfit(Gear.fresh(), {"nex": 999999}, "null-expanse").contains("isn't for sale"), "story outfits can't be bought")
	print("story_rewards_test: %d checks, %d fails" % [checks, fails])
	print("PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)

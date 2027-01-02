extends SceneTree
## Emblems, transmat effects and consumables (collections.gd, owner Jan 2 "Lets add everything"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/progress/collections_test.gd
## Owning, buying, wearing (Nex, a level, an Honors emblem), the boosts on a payment, the ammo synths into the guns,
## and each transmat shape playing and clearing itself away.
const Collections := preload("res://scripts/progress/collections.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const TransmatFx := preload("res://scripts/vfx/transmat_fx.gd")
const Triumphs := preload("res://scripts/progress/triumphs.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var p := { "xp": 0, "nex": 5000, "level": 1 }
	# emblems
	ok(Collections.worn_id(p, "emblem") == "fracture-line" and Collections.owns(p, "emblem", "fracture-line"), "everyone starts with the Fracture Line emblem")
	ok(Collections.EMBLEMS.size() >= 12 and Collections.TRANSMATS.size() >= 6 and Collections.CONSUMABLES.size() >= 4, "%d emblems, %d transmats, %d consumables" % [Collections.EMBLEMS.size(), Collections.TRANSMATS.size(), Collections.CONSUMABLES.size()])
	ok(not Collections.owns(p, "emblem", "ember-crown") and Collections.how_to_get(p, "emblem", "ember-crown") == "600 NEX", "a shop emblem shows its price")
	ok(Collections.wear(p, "emblem", "ember-crown") != "", "not owned: can't be worn")
	ok(Collections.buy(p, "emblem", "ember-crown") == "" and int(p.nex) == 4400 and Collections.owns(p, "emblem", "ember-crown"), "bought for 600 Nex")
	ok(Collections.buy(p, "emblem", "ember-crown") == "" and int(p.nex) == 4400, "buying it again costs nothing")
	ok(Collections.wear(p, "emblem", "ember-crown") == "" and Collections.emblem(p).name == "Ember Crown", "worn")
	ok(Collections.buy(p, "emblem", "veteran-star") != "" and Collections.how_to_get(p, "emblem", "veteran-star") == "LEVEL 20", "a level emblem isn't for sale")
	p.xp = Progression.total_for_level(20)
	ok(Collections.owns(p, "emblem", "veteran-star"), "past level 20 it's yours")
	ok(Collections.how_to_get(p, "emblem", "spearhead-seal").ends_with("honors") and not Collections.owns(p, "emblem", "spearhead-seal"), "a seal emblem comes with its Honors emblem")
	var poor := { "xp": 0, "nex": 100 }
	ok(Collections.buy(poor, "emblem", "sunbreak") != "" and int(poor.nex) == 100, "not enough Nex: nothing bought")
	# transmats
	ok(Collections.transmat(p).name == "Standard Transmat", "the standard transmat by default")
	ok(Collections.buy(p, "transmat", "void-spiral") == "" and Collections.wear(p, "transmat", "void-spiral") == "" and Collections.transmat(p).style == "spiral", "a bought Void Spiral is worn")
	var styles := {}
	for id in Collections.TRANSMATS:
		styles[String(Collections.TRANSMATS[id].style)] = true
	ok(styles.size() == 4, "four transmat shapes: %s" % [styles.keys()])
	for name in Collections.EMBLEMS:
		var how := String(Collections.EMBLEMS[name].how)
		if how.begins_with("seal:"):
			ok(not Triumphs.seal(how.trim_prefix("seal:")).is_empty(), "%s's Honors emblem exists" % name)
	# consumables
	ok(Collections.count(p, "field-ration") == 0 and Collections.use(p, "field-ration").begins_with("!"), "none carried: nothing to use")
	var nex0 := int(p.nex)
	ok(Collections.buy_consumable(p, "field-ration") == "" and Collections.count(p, "field-ration") == 1 and int(p.nex) == nex0 - 300, "a Field Ration for 300 Nex")
	var now := 1_800_000_000
	var g0 := Progression.grant(p.duplicate(true), "killbox", 100, 100, "", now)
	ok(int(g0.xp) == 100, "no boost: 100 XP is 100")
	Collections.use(p, "field-ration", now)
	ok(Collections.count(p, "field-ration") == 0 and Collections.boost_left(p, "xp", now) == 1800, "used: 30 minutes of it")
	var g1 := Progression.grant(p.duplicate(true), "killbox", 100, 100, "", now + 60)
	ok(int(g1.xp) == 150 and int(g1.nex) == 100, "a payment under it: 150 XP, the Nex as it was")
	ok(Collections.mult(p, "xp", now + 1801) == 1.0, "after 30 minutes it's over")
	Collections.buy_consumable(p, "field-ration", 2)
	Collections.use(p, "field-ration", now)
	Collections.use(p, "field-ration", now)
	ok(Collections.boost_left(p, "xp", now) == 5400, "more of them add their time (%d s)" % Collections.boost_left(p, "xp", now))
	Collections.buy_consumable(p, "salvage-kit")
	Collections.use(p, "salvage-kit", now)
	ok(int(Progression.grant(p.duplicate(true), "killbox", 100, 0, "", now + 5).nex) == 125, "a Salvage Kit: +25% Nex")
	ok(Collections.buy_consumable(p, "special-synth", 25) != "", "you carry at most 20")
	Collections.pending.clear()
	Collections.buy_consumable(p, "heavy-synth")
	var said := Collections.use(p, "heavy-synth")
	ok(not said.begins_with("!") and Collections.pending == ["heavy"], "a Heavy synth waits for the guns: %s" % said)
	Collections.pending.clear()
	# transmat shapes
	var world := Node3D.new()
	root.add_child(world)
	for st in ["column", "rings", "spiral", "sparks"]:
		var n := TransmatFx.play_style(world, Vector3(1, 0, 2), Color(0.5, 0.8, 1.0), st)
		ok(n.get_child_count() >= 2 and n.global_position == Vector3(1, 0, 2), "the %s transmat plays (%d parts)" % [st, n.get_child_count()])
	var p2 := { "transmat": "void-spiral", "transmats": ["void-spiral"] }
	var worn := TransmatFx.play(world, Vector3.ZERO, p2)
	ok(String(worn.get_meta("style")) == "spiral", "a summoned ride comes in by the worn one")
	for i in 80:
		await process_frame
		if world.get_child_count() == 0:
			break
	await create_timer(1.2).timeout
	ok(world.get_child_count() == 0, "and they clear themselves away")
	print("collections test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

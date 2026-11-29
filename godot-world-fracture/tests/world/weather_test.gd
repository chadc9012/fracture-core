extends SceneTree
## The weather rules (scripts/world/weather.gd, owner Nov 28 "Add wind a breeze and all weather types"): every type is
## reachable somewhere, each region keeps to its climate, the same moment gives the same weather, spells last, a change
## blends in, winter turns rain to snow, and the wind follows the type.
##   godot --headless --path godot-world-fracture --script res://tests/world/weather_test.gd
const W := preload("res://scripts/world/weather.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	# every type in the table, every type reachable from some climate
	var reach := {}
	for c in W.CLIMATES:
		for k in W.CLIMATES[c]:
			if float(W.CLIMATES[c][k]) > 0.0:
				reach[k] = true
	var missing := []
	for k in W.ORDER:
		if not W.TYPES.has(k) or not reach.has(k):
			missing.append(k)
	ok(missing.is_empty() and W.ORDER.size() == W.TYPES.size(), "all %d weather types exist and some climate brings each (%s)" % [W.ORDER.size(), missing])
	# a region draws only from its climate, over a long run
	var seen := {}
	for slot in 3000:
		seen[W.pick("wastelands", slot)] = true
	var desert: Dictionary = W.CLIMATES.desert
	var stray := seen.keys().filter(func(k): return not desert.has(k) or float(desert[k]) <= 0.0)
	ok(stray.is_empty() and seen.has("sandstorm") and seen.has("clear"), "the Wastelands get desert weather only (%s)" % [seen.keys()])
	var cold := {}
	for slot in 3000:
		cold[W.pick("frostspire", slot)] = true
	ok(cold.has("blizzard") and cold.has("snow") and not cold.has("rain") and not cold.has("sandstorm"), "Frostspire snows and blizzards, never rains (%s)" % [cold.keys()])
	var storm := 0
	for slot in 1000:
		if W.pick("storm", slot) == "thunderstorm":
			storm += 1
	ok(storm > 350, "the Storm Islands are mostly thunderstorms (%d / 1000)" % storm)
	# deterministic, and spells last
	ok(W.pick("nexus", 12345) == W.pick("nexus", 12345), "the same region and slot give the same weather")
	var same := 0
	for slot in range(1, 2001):
		if W.pick("nexus", slot) == W.pick("nexus", slot - 1):
			same += 1
	ok(same > 700, "a spell often runs on into the next slot (%d / 2000 kept)" % same)
	# a change blends in over BLEND seconds
	var t0 := -1.0
	for slot in range(100, 400):
		if W.pick("nexus", slot) != W.pick("nexus", slot - 1):
			t0 = slot * W.SLOT
			break
	ok(t0 > 0.0, "the weather changes at some slot")
	var a := W.state("nexus", t0 + 1.0)
	var b := W.state("nexus", t0 + W.BLEND * 0.5)
	var c := W.state("nexus", t0 + W.BLEND + 5.0)
	ok(float(a.mix) < 0.05 and absf(float(b.mix) - 0.5) < 0.05 and is_equal_approx(float(c.mix), 1.0), "a new weather blends in (%.2f, %.2f, %.2f)" % [a.mix, b.mix, c.mix])
	# forced, and every type's state carries its own numbers
	var all_ok := true
	for k in W.ORDER:
		W.forced = k
		var st := W.state("nexus", 1.0e9)
		var def: Dictionary = W.TYPES[k]
		if st.type != k or absf(float(st.rain) - float(def.get("rain", 0.0))) > 1e-4 or float(st.wind) < float(def.wind[0]) - 0.01 or float(st.wind) > float(def.wind[1]) + 0.01:
			all_ok = false
			print("     off: ", k, " ", st)
	W.forced = ""
	ok(all_ok, "a forced type is drawn at its full strength, the wind inside its band")
	W.forced = "breezy"
	var breezy := W.state("veridan", 1.0e9)
	W.forced = "clear"
	var calm := W.state("veridan", 1.0e9)
	W.forced = "blizzard"
	var gale := W.state("veridan", 1.0e9)
	W.forced = ""
	ok(float(calm.strength) < float(breezy.strength) and float(breezy.strength) < float(gale.strength), "a breeze blows harder than a calm and a blizzard harder still (%.2f < %.2f < %.2f)" % [calm.strength, breezy.strength, gale.strength])
	var v := W.shader_wind(gale, 3.0)
	ok(absf(Vector2(v.x, v.y).length() - 1.0) < 1e-3 and v.z > 0.5 and v.w >= 0.0 and v.w <= 1.0, "the shader wind is a unit direction, the strength and a gust (%s)" % v)
	# winter: the rains fall as snow
	W.forced = "rain"
	var wr := W.state("veridan", 1.0e9, true)
	W.forced = "thunderstorm"
	var wt := W.state("veridan", 1.0e9, true)
	W.forced = ""
	ok(wr.type == "snow" and wt.type == "blizzard" and float(wr.rain) == 0.0 and float(wr.snow) > 0.0, "in winter rain is snow and a thunderstorm a blizzard")
	print("weather: %d failed" % fails)
	quit(0 if fails == 0 else 1)

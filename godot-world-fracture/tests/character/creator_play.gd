extends Node
## The operator creator, GTA Online x Destiny (character_creator.gd, heritage.gd): six steps in order, the old tab names
## land on the right step, NEXT / BACK walk them, two parents blend by RESEMBLANCE (sculpt between them, the head of the
## one you take after) and SKIN TONE (along the skin ramp), the portraits are there, the placard carries the name, and
## CONFIRM on IDENTITY saves the name. Run with its own XDG_DATA_HOME:
##   godot --headless --path . res://tests/character/creator_play.tscn
const Creator := preload("res://scripts/character/character_creator.gd")
const Heritage := preload("res://scripts/character/heritage.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")

var fails := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _ready() -> void:
	# the blend on its own
	var faces := Catalog.faces("male")
	var a: Dictionary = {}
	var b: Dictionary = {}
	for f: Dictionary in faces:
		if a.is_empty() and Heritage.RAMP.has(String(f.skin)) and not (f.get("morphs", {}) as Dictionary).is_empty():
			a = f
	for f: Dictionary in faces:
		if f != a and Heritage.RAMP.has(String(f.skin)) and String(f.skin) != String(a.skin) and String(f.head) != String(a.head):
			b = f
			break
	ok(not a.is_empty() and not b.is_empty(), "two parents to blend (%s, %s)" % [a.get("id", "?"), b.get("id", "?")])
	var base := Store.clean({ "frame": "cipher", "body": "male" })
	var h := { "a": String(a.id), "b": String(b.id), "mix": 0.0, "skin": 0.0 }
	var l0 := Heritage.apply(base, h, true)
	ok(String(l0.head) == String(a.head) and String(l0.face) == String(a.id) and String(l0.skin) == String(a.skin), "all parent one: their head, face and skin")
	h.mix = 0.5
	h.skin = 0.5
	var l5 := Heritage.apply(l0, h)
	var k: String = (a.morphs as Dictionary).keys()[0]
	ok(is_equal_approx(float(l5.morphs.get(k, 0.0)), (float(a.morphs[k]) + float((b.get("morphs", {}) as Dictionary).get(k, 0.0))) * 0.5), "halfway: the sculpt halfway between them (%s)" % k)
	ok(String(l5.face) == "", "halfway: no named face")
	var ia := Heritage.RAMP.find(String(a.skin))
	var ib := Heritage.RAMP.find(String(b.skin))
	var is5 := Heritage.RAMP.find(String(l5.skin))
	ok(is5 >= mini(ia, ib) and is5 <= maxi(ia, ib), "halfway: the skin between theirs (%s · %s · %s)" % [a.skin, l5.skin, b.skin])
	h.mix = 0.8
	ok(String(Heritage.apply(l5, h).head) == String(b.head), "taking after parent two: their head")
	ok((Heritage.apply(l5, h).heritage as Dictionary).mix == 0.8, "the heritage kept on the look")
	ok(Heritage.of(Store.clean(Heritage.apply(l5, h))).a == String(a.id), "and through a save's clean")
	# the screen
	var c: Control = Creator.new()
	c.onboarding = true
	var look := Store.default_look()
	look.name = "Kestrel"
	c.look = look
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	for i in 4:
		await get_tree().process_frame
	ok(Creator.TABS == ["BODY", "HERITAGE", "FEATURES", "APPEARANCE", "APPAREL", "IDENTITY"], "six steps in GTA's order")
	ok(c._steps.get_child_count() == 6, "across the top")
	c.show_tab("sculpt")
	ok(c.tab == "FEATURES", "the old SCULPT tab is FEATURES")
	c.show_tab("Beard & Marks")
	ok(c.tab == "APPEARANCE", "BEARD & MARKS is APPEARANCE")
	c.show_tab("FACE")
	ok(c.tab == "HERITAGE", "FACE is HERITAGE")
	ok(c._content.find_children("Face_*", "Button", true, false).size() == faces.size() * 2, "two strips of portraits, one per named face each")
	ok(c._content.find_children("Face_*", "Button", true, false).all(func(n: Node) -> bool: return n.get_child_count() > 0), "each with its picture")
	ok(c._content.find_children("Slider_Resemblance", "HSlider", true, false).size() == 1 and c._content.find_children("Slider_Skin_tone", "HSlider", true, false).size() == 1, "RESEMBLANCE and SKIN TONE")
	c.show_tab("BODY")
	c._go_next()
	ok(c.tab == "HERITAGE", "NEXT: the next step")
	c._go_back()
	ok(c.tab == "BODY", "BACK: the one before")
	var exited := [false]
	c.closed.connect(func() -> void: exited[0] = true)
	c._go_back()
	ok(exited[0], "BACK on BODY leaves the creator")
	c.show_tab("FEATURES")
	ok(c._content.find_children("Slider_*", "HSlider", true, false).size() == Catalog.list("morphs").size(), "FEATURES: a slider per sculpt")
	c.show_tab("BODY")
	var sex: Control = c._content.find_child("Row_Sex", true, false)
	(sex.find_child("Next", true, false) as Button).pressed.emit()
	for i in 3:
		await get_tree().process_frame
	ok(String(c.look.body) == "female", "the Sex row's › steps MALE to FEMALE")
	c.show_tab("IDENTITY")
	ok(c._name.get_parent() != null and c._name.is_inside_tree(), "IDENTITY holds the name")
	c._name.text = "Nova"
	c._name.text_changed.emit("Nova")
	ok(c._placard_name.text == "NOVA", "the placard carries it")
	ok(c._next.text == "CONFIRM", "and NEXT reads CONFIRM")
	var got := [{}]
	c.confirmed.connect(func(l: Dictionary) -> void: got[0] = l)
	c._go_next()
	ok(String(got[0].get("name", "")) == "Nova" and String(Store.load_look().name) == "Nova", "CONFIRM saves the name")
	print("creator play test: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)

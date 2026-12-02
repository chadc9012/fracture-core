extends RefCounted
## LIFE in the street (owner, Nov 29: "Start" — the world presence after the LIFE panel): what you own stands on the avenue.
##   your businesses  a lit storefront on the walk of their own city (Nexus City or Neon City), YOURS on a gold plate, one
##                    of your staff behind the counter; ENTER collects the till
##   your crew        on Neon City's avenue once it holds turf: your tag in the crew's colour on a wall and your members
##                    hanging round it, each with a coloured armband glow; ENTER walks the turf (a patrol) and collects
##   your family      on Nexus City's avenue your spouse waits by the Apartment 12-04 door; ENTER sits you down to the
##                    family dinner
## Built once by street_slice.gd after the hub's doors (each spot joins its door list, so the walk's props keep clear
## and the ENTER prompt finds it); `enter` runs the action and saves. The panel (life_view.gd) stays the full manager.

const Life := preload("res://scripts/progress/life.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const People := preload("res://scripts/npc/people.gd")
const NpcStreet := preload("res://scripts/npc/npc_street.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const CharacterRig := preload("res://scripts/character/character_rig.gd")

## where each business stands: [side, z] on the avenue, clear of the hub's doors on both streets
const SLOTS := {
	"food-truck": [1.0, -56.0], "cafe": [-1.0, -149.0], "car-wash": [1.0, 44.0], "garage": [-1.0, 80.0],
	"arcade": [1.0, -142.0], "nightclub": [-1.0, -62.0], "security": [1.0, 146.0], "arms": [-1.0, 140.0],
}
const CREW_AT := [1.0, 112.0]
const FAMILY_AT := [-1.0, 44.0]
const CITY := { "nexus": "Nexus City", "neon": "Neon City" }
## which of life.gd's CHILD_NAMES are girls (the rest are boys)
const GIRLS := ["Maya", "Zuri", "Iris", "Juno"]

## the businesses this street shows: owned, and of this city
static func here(p: Dictionary, style: String) -> Array:
	var out: Array = []
	var city := String(CITY.get(style, "-"))
	var l := Life.state(p)
	for b in Life.BUSINESSES:
		if l.biz.has(String(b.id)) and String(b.place).begins_with(city):
			out.append(b)
	return out

static func build(s: Node) -> void:
	var p := Gear.profile_load()
	Life.state(p)
	var half: float = s.ROAD_W * 0.5
	var walk_x: float = half + s.WALK_W - 2.2
	for b in here(p, String(s.style)):
		var at: Array = SLOTS[String(b.id)]
		var pos := Vector3(float(at[0]) * walk_x, 0.18, float(at[1]))
		_storefront(s, b, pos, float(at[0]), p)
		s._door_spots.append({ "id": "life:biz:" + String(b.id), "label": "%s · COLLECT %d" % [String(b.name).to_upper(), Life.till(p, String(b.id))], "pos": pos })
	var c: Dictionary = Life.state(p).crew
	if String(s.style) == "neon" and not c.is_empty() and not (c.get("turf", []) as Array).is_empty():
		var pos := Vector3(float(CREW_AT[0]) * walk_x, 0.18, float(CREW_AT[1]))
		_crew(s, c, pos, float(CREW_AT[0]))
		s._door_spots.append({ "id": "life:crew", "label": "%s · PATROL & COLLECT" % String(c.name).to_upper(), "pos": pos })
	var f: Dictionary = Life.state(p).family
	if String(s.style) == "nexus" and String(f.get("spouse", "")) != "":
		var pos := Vector3(float(FAMILY_AT[0]) * walk_x, 0.18, float(FAMILY_AT[1]))
		_family(s, f, pos, float(FAMILY_AT[0]))
		var who: Dictionary = People.by_id(String(f.spouse))
		s._door_spots.append({ "id": "life:family", "label": "%s · FAMILY DINNER" % String(who.get("name", "")).to_upper(), "pos": pos })

## ENTER at one of LIFE's spots; returns what was toasted
static func enter(s: Node, id: String) -> String:
	var p := Gear.profile_load()
	var r: Dictionary
	if id.begins_with("life:biz:"):
		r = Life.collect(p, id.substr(9))
	elif id == "life:crew":
		var pat := Life.patrol(p)
		r = Life.collect_turf(p)
		if not bool(r.get("ok", false)):
			r = pat
		else:
			r.msg = String(r.msg) + " · turf held two more days"
	elif id == "life:family":
		r = Life.dinner(p)
	else:
		return ""
	Gear.profile_save(p)
	var msg := String(r.get("msg", ""))
	s.controls.toast(msg)
	# the prompt shows the till: refresh this spot's label
	if id.begins_with("life:biz:"):
		for d in s._door_spots:
			if String(d.id) == id:
				var b := Life.business(id.substr(9))
				d.label = "%s · COLLECT %d" % [String(b.name).to_upper(), Life.till(p, id.substr(9))]
	return msg

# ------------------------------------------------------------------------------------------------ the pieces

static func _holder(s: Node, pos: Vector3, side: float) -> Node3D:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = PI * 0.5 if side < 0 else -PI * 0.5      # facing the road, as the hub's doors do
	s.world.add_child(h)
	return h

static func _label(h: Node3D, text: String, y: float, col: Color, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.008
	l.modulate = col
	l.outline_size = 12
	l.position = Vector3(0, y, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.shaded = false
	h.add_child(l)
	return l

## a person standing at `at` in the holder, facing the road
static func _person(h: Node3D, look: Dictionary, at: Vector3, yaw := 0.0) -> Node3D:
	var r := CharacterRig.new()
	h.add_child(r)
	r.position = at
	r.rotation.y = yaw
	r.build(look)
	for g in r.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r

static func _storefront(s: Node, b: Dictionary, pos: Vector3, side: float, p: Dictionary) -> void:
	var h := _holder(s, pos, side)
	var lvl := int(Life.state(p).biz[String(b.id)].lvl)
	var accent: Color = [Color(0.35, 0.9, 1.0), Color(1.0, 0.45, 0.85), Color(1.0, 0.8, 0.35)][lvl]
	var dark: StandardMaterial3D = s.flat(Color(0.08, 0.08, 0.1), 0.5, 0.3)
	# a counter under an awning, the sign on the awning's face, a gold YOURS plate on the counter
	s._box(Vector3(3.4, 1.05, 0.9), Vector3(0, 0.52, -0.9), dark, h)
	s._box(Vector3(3.4, 0.06, 1.0), Vector3(0, 1.08, -0.9), s.flat(Color(0.75, 0.75, 0.78), 0.3, 0.6), h)
	s._box(Vector3(0.1, 3.0, 0.1), Vector3(-1.65, 1.5, -1.4), dark, h)
	s._box(Vector3(0.1, 3.0, 0.1), Vector3(1.65, 1.5, -1.4), dark, h)
	s._box(Vector3(3.8, 0.12, 1.8), Vector3(0, 3.0, -1.0), s.flat(accent * 0.5, 0.6), h)
	s._box(Vector3(3.4, 0.5, 0.06), Vector3(0, 2.68, -0.1), s._neon_mat(accent, 2.6), h)
	s._box(Vector3(1.6, 0.3, 0.04), Vector3(0, 0.75, -0.43), s.flat(Color(0.05, 0.04, 0.02), 0.4, 0.6), h)
	s._box(Vector3(1.66, 0.03, 0.05), Vector3(0, 0.91, -0.43), s._neon_mat(Color(1.0, 0.78, 0.3), 3.0), h)
	_label(h, String(b.name).to_upper(), 3.6, accent * 1.6, 80)
	var plate := _label(h, "YOURS · LEVEL %d" % (lvl + 1), 0.75, Color(1.0, 0.8, 0.35), 36)
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.position.z = -0.4
	# the counter lit from the awning, so the staff and the plate read at night
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.7, -0.9)
	h.add_child(lamp)
	# one of your staff behind the counter (the city's everyday people)
	var body := "female" if absi(hash(String(b.id))) % 2 == 0 else "male"
	var look := { "frame": "cipher", "body": body, "model": Catalog.person_model(body, "", "staff-" + String(b.id)) }
	_person(h, look, Vector3(0, 0, -1.7))

static func _crew(s: Node, c: Dictionary, pos: Vector3, side: float) -> void:
	var h := _holder(s, pos, side)
	var col := Color(String(Life.COLOURS.get(String(c.colour), "#ffffff")))
	# the wall with the tag: a breeze-block slab behind them, the crew's name sprayed in its colour
	s._box(Vector3(6.0, 3.2, 0.4), Vector3(0, 1.6, -2.6), s.flat(Color(0.28, 0.27, 0.26), 0.95), h)
	var tag := _label(h, String(c.name).to_upper(), 1.9, col * 1.8, 96)
	tag.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	tag.position.z = -2.38
	var turf := ", ".join(PackedStringArray(c.turf as Array))
	_label(h, "TURF: " + turf, 3.6, col * 1.4, 40)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.6
	light.omni_range = 7.0
	light.position = Vector3(0, 2.6, -1.2)
	h.add_child(light)
	var n := mini(int(c.members), 5)
	for i in n:
		var body := "male" if i % 3 != 1 else "female"
		var look := { "frame": "cipher", "body": body, "model": Catalog.person_model(body, "", "crew-%d" % i) }
		var x := (float(i) - float(n - 1) * 0.5) * 1.15
		var who := _person(h, look, Vector3(x, 0, -1.2 + 0.35 * float(i % 2)), (float(i) - 2.0) * 0.18)
		# the crew's colour on each: an armband glow at the upper arm
		var band := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = 0.1
		band.mesh = cyl
		band.material_override = s._neon_mat(col, 3.0)
		band.position = Vector3(0.24, 1.38, 0)
		who.add_child(band)

static func _family(s: Node, f: Dictionary, pos: Vector3, side: float) -> void:
	var h := _holder(s, pos, side)
	var who: Dictionary = People.by_id(String(f.spouse))
	if who.is_empty():
		return
	_person(h, NpcStreet.look_for(who), Vector3(0, 0, -0.6))
	var kids: Array = f.get("kids", [])
	var line := String(who.name)
	var shown := 0
	for k in kids:
		# the children beside them (the Meshy boy and girl, by the child's name), when the models are in
		var model := "child-girl" if String(k.name) in GIRLS else "child-boy"
		if ResourceLoader.exists(Catalog.model_path(model)):
			shown += 1
			var side_x := 0.75 * (1.0 if shown % 2 == 1 else -1.0) * float((shown + 1) / 2)
			var kid := _person(h, { "frame": "nyx", "body": "female" if model == "child-girl" else "male", "model": model }, Vector3(side_x, 0, -0.4))
			# the Meshy rig stood them at 1.7 m like the grown-ups: a child of eight or nine is nearer 1.3
			kid.scale = Vector3.ONE * 0.76
	if not kids.is_empty():
		line += " · " + ", ".join(PackedStringArray(kids.map(func(k): return String(k.name))))
	_label(h, "♥ " + line, 2.35, Color(1.0, 0.72, 0.8), 40)

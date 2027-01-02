extends RefCounted
## Gear colour sets (owner, Jan 1 "Start your suggested order", from Destiny's inventory: its shaders — "colour sets for
## guns and armour"). A set is a main colour, a second colour and how metal it reads; one set for your guns (every gun you
## carry, in the hand, on the back, at the thigh — combat/gunplay.gd) and one for your armour (the plate and undersuit —
## gear/outfit_look.gd, over the outfit's own colours). The model's textures stay: the set tints them, as the outfits do.
## They open with your level (the Factory finish is everyone's); INVENTORY → FLAIR → GUN COLOURS / ARMOUR COLOURS moves to
## the next one. Saved as profile `colours` = { weapons, armour }. Our own names.
const Progression := preload("res://scripts/progress/progression.gd")

const SETS := [
	{ "id": "factory", "name": "Factory Finish", "level": 1, "main": "", "second": "", "metal": 0.0 },
	{ "id": "midnight-chrome", "name": "Midnight Chrome", "level": 2, "main": "#1b2230", "second": "#9aa7b8", "metal": 0.85 },
	{ "id": "desert-drift", "name": "Desert Drift", "level": 4, "main": "#b89a6a", "second": "#5a4a36", "metal": 0.2 },
	{ "id": "ember-lacquer", "name": "Ember Lacquer", "level": 6, "main": "#b3321c", "second": "#1a1412", "metal": 0.45 },
	{ "id": "arctic-ops", "name": "Arctic Ops", "level": 8, "main": "#e6ebf0", "second": "#6a7784", "metal": 0.3 },
	{ "id": "rift-teal", "name": "Rift Teal", "level": 10, "main": "#138e8f", "second": "#0c1c22", "metal": 0.55 },
	{ "id": "royal-violet", "name": "Royal Violet", "level": 13, "main": "#5a2a9a", "second": "#d8c06a", "metal": 0.6 },
	{ "id": "gold-standard", "name": "Gold Standard", "level": 16, "main": "#c9a13c", "second": "#2a241a", "metal": 0.95 },
	{ "id": "jungle-stripe", "name": "Jungle Stripe", "level": 19, "main": "#3f5a2e", "second": "#22261a", "metal": 0.1 },
	{ "id": "neon-pulse", "name": "Neon Pulse", "level": 22, "main": "#ff2fd0", "second": "#101018", "metal": 0.5 },
]
const KINDS := ["weapons", "armour"]

static func def(id: String) -> Dictionary:
	for s in SETS:
		if String(s.id) == id:
			return s
	return SETS[0]

static func owned(profile: Dictionary) -> Array:
	var lv := int(profile.get("level", Progression.level_for(int(profile.get("xp", 0)))))
	return SETS.filter(func(s): return lv >= int(s.level)).map(func(s): return String(s.id))

static func chosen(profile: Dictionary, kind: String) -> Dictionary:
	var c: Variant = profile.get("colours", {})
	var id := String((c as Dictionary).get(kind, "factory")) if c is Dictionary else "factory"
	return def(id if owned(profile).has(id) else "factory")

static func choose(profile: Dictionary, kind: String, id: String) -> String:
	var s := def(id)
	if String(s.id) != id:
		return "No such colour set"
	if not owned(profile).has(id):
		return "%s opens at level %d" % [String(s.name), int(s.level)]
	if not (profile.get("colours", null) is Dictionary):
		profile["colours"] = {}
	profile.colours[kind] = id
	return "%s in %s" % ["Your guns" if kind == "weapons" else "Your armour", String(s.name)]

## the next set you have after the one on `kind` (a tap on the FLAIR row)
static func next_id(profile: Dictionary, kind: String) -> String:
	var own := owned(profile)
	return String(own[(own.find(String(chosen(profile, kind).id)) + 1) % own.size()])

## tint every surface of `root` with the set (its textures kept); the factory finish takes the tint off. Idempotent: the
## originals are remembered on each mesh, so a second set replaces the first rather than stacking on it
static func tint(root: Node, s: Dictionary) -> void:
	var on := String(s.get("main", "")) != ""
	var main := Color(String(s.main)) if on else Color.WHITE
	var second := Color(String(s.second)) if on else Color.WHITE
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.has_meta("no_tint"):
			continue
		for i in mi.mesh.get_surface_count():
			var base: Material = mi.mesh.surface_get_material(i)
			if not (base is StandardMaterial3D):
				continue
			if not on:
				mi.set_surface_override_material(i, null)
				continue
			var m := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
			# the darker surfaces take the second colour, the rest the main (a gun's grip and body, a suit's trim)
			var lum: float = (base as StandardMaterial3D).albedo_color.get_luminance() if (base as StandardMaterial3D).albedo_texture == null else 0.6
			var col := second if lum < 0.3 else main
			m.albedo_color = Color(1, 1, 1).lerp(col * 1.5, 0.78)
			m.metallic = lerpf(m.metallic, float(s.metal), 0.7)
			m.roughness = lerpf(m.roughness, 0.55 - float(s.metal) * 0.35, 0.5)
			# an ornament's glow (gear_store.gd ornaments) on the main surfaces
			if String(s.get("glow", "")) != "" and lum >= 0.3:
				m.emission_enabled = true
				m.emission = Color(String(s.glow))
				m.emission_energy_multiplier = 0.55
			mi.set_surface_override_material(i, m)
	root.set_meta("colour_set", String(s.get("id", "factory")))

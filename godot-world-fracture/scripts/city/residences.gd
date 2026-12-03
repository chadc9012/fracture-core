extends RefCounted
## Homes you can buy and walk through (owner, Dec 2: "a spa and more condos and penthouses in the casino and also more
## condos in game in nexus and Neon city"). One builder for every unit, in three looks:
##   nexus   warm and modern: oak floors, warm-white walls, linen sofas, brass pendants, a dusk sky over the towers
##   neon    after dark: polished concrete, charcoal walls, cyan and magenta light lines, violet velvet
##   casino  the Grand Casino's own: marble, black lacquer, gold trim, crimson velvet
## and three sizes:
##   studio     12 x 9 m open plan: the bed behind a slatted screen, a kitchenette, a sofa and the TV, a desk at the window
##   condo      18 x 12 m: living and dining, a kitchen island, two bedrooms behind walls, a balcony outside the glass
##   penthouse  26 x 16 m: a double-height living room under glass, a mezzanine bedroom up a floating stair, a bar,
##              and a terrace with a lit hot tub and loungers
## Each wall of glass looks out over a lit skyline (skyline()). `unit` returns its views: [name, eye, look-at].
## Used by condo_view.gd (Skyline Residences in Nexus City, Neon Heights in Neon City) and casino_interior.gd (the
## casino's residence floors). Everything is boxes, cylinders and the project's PBR sets (Materials), no Meshy.

const Materials := preload("res://scripts/city/materials.gd")
const PhProps := preload("res://scripts/city/ph_props.gd")

const STYLES := {
	"nexus": { "floor": "wood_floor", "floor_tint": Color(0.95, 0.85, 0.72), "wall": Color(0.9, 0.87, 0.82), "trim": Color(0.62, 0.48, 0.3),
		"accent": Color(1.0, 0.82, 0.58), "sofa": Color(0.55, 0.6, 0.66), "wood": Color(0.55, 0.38, 0.22), "metal": Color(0.75, 0.6, 0.35),
		"bed": Color(0.92, 0.9, 0.86), "throw": Color(0.3, 0.42, 0.5), "rug": Color(0.72, 0.66, 0.58) },
	"neon": { "floor": "concrete_floor", "floor_tint": Color(0.35, 0.36, 0.4), "wall": Color(0.12, 0.12, 0.15), "trim": Color(0.05, 0.05, 0.06),
		"accent": Color(0.2, 0.85, 1.0), "accent2": Color(1.0, 0.2, 0.75), "sofa": Color(0.32, 0.18, 0.5), "wood": Color(0.16, 0.12, 0.12), "metal": Color(0.55, 0.58, 0.62),
		"bed": Color(0.2, 0.2, 0.25), "throw": Color(0.9, 0.2, 0.6), "rug": Color(0.15, 0.13, 0.2) },
	"casino": { "floor": "marble_01", "floor_tint": Color(0.92, 0.9, 0.88), "wall": Color(0.07, 0.06, 0.07), "trim": Color(0.95, 0.72, 0.32),
		"accent": Color(1.0, 0.78, 0.45), "accent2": Color(0.62, 0.22, 1.0), "sofa": Color(0.5, 0.05, 0.09), "wood": Color(0.1, 0.07, 0.06), "metal": Color(0.95, 0.72, 0.32),
		"bed": Color(0.94, 0.9, 0.84), "throw": Color(0.55, 0.06, 0.1), "rug": Color(0.3, 0.24, 0.18) },
}
const SIZE := { "studio": Vector2(12, 9), "condo": Vector2(18, 12), "penthouse": Vector2(26, 16) }

var root: Node3D
var s: Dictionary
var style := "nexus"
var _mats := {}

func _init(parent: Node3D, look: String) -> void:
	root = parent
	style = look if STYLES.has(look) else "nexus"
	s = STYLES[style]

# --------------------------------------------------------------------------------------------- building blocks
func flat(c: Color, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var k := "%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, emit]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mats[k] = m
	return m

func glass() -> StandardMaterial3D:
	if _mats.has("glass"):
		return _mats.glass
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.6, 0.72, 0.82, 0.1)
	m.roughness = 0.05
	m.metallic = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats.glass = m
	return m

func water() -> ShaderMaterial:
	if _mats.has("water"):
		return _mats.water
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep : source_color = vec3(0.02, 0.35, 0.5);
uniform vec3 lit : source_color = vec3(0.3, 0.85, 1.0);
void fragment() {
	vec2 p = UV * 6.0 + vec2(TIME * 0.12, TIME * 0.09);
	float r = sin(p.x * 3.0 + sin(p.y * 2.3 + TIME)) * sin(p.y * 2.7 - TIME * 0.7);
	ALBEDO = mix(deep, lit, 0.45 + 0.25 * r);
	EMISSION = lit * (0.55 + 0.35 * r);
	ROUGHNESS = 0.03;
	METALLIC = 0.1;
	ALPHA = 0.88;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_mats.water = m
	return m

func floor_mat(tile := 3.0) -> Material:
	if Materials.has(String(s.floor)):
		return Materials.pbr(String(s.floor), s.floor_tint, tile, 0.4 if style != "nexus" else 0.7)
	return flat(s.floor_tint, 0.5)

func box(size: Vector3, pos: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	root.add_child(mi)
	return mi

func cyl(r: float, h: float, pos: Vector3, mat: Material, r_top := -1.0, sides := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi

func ball(r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	return mi

func light(pos: Vector3, c: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	root.add_child(l)
	return l

func label(text: String, pos: Vector3, yaw: float, c: Color, size := 64, px := 0.007) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = c
	l.shaded = false
	l.position = pos
	l.rotation.y = yaw
	l.outline_size = 0
	root.add_child(l)
	return l

# --------------------------------------------------------------------------------------------- furniture
## a Poly Haven model (ph_props.gd, CC0, real scale) at `at`, turned `yaw` (their fronts face +z; ours face -z, so a
## half turn), scaled per axis; null when the model isn't in the build
func ph(name: String, at: Vector3, yaw: float, scale := Vector3.ONE, variant := "") -> Node3D:
	var n := PhProps.make(name, variant, 0.0, true)
	if n == null:
		return null
	n.position = at
	n.rotation.y = yaw + PI
	n.scale = scale
	root.add_child(n)
	return n

## a sofa `w` wide: the Poly Haven chesterfield (owner, Dec 3: interiors "need to look real"), one or two side by side
## for the long ones, with its throw pillows; the box-built one when the model isn't in the build
func sofa(at: Vector3, w: float, yaw: float) -> void:
	if PhProps.has("sofa_02"):
		var k := maxi(1, int(ceil(w / 2.3)))
		var each := w / k
		var b := Basis(Vector3.UP, yaw)
		for i in k:
			var off := -w * 0.5 + each * (i + 0.5)
			ph("sofa_02", at + b * Vector3(off, 0, 0.05), yaw, Vector3(clampf(each / 1.81, 0.85, 1.35), 1.0, 1.0))
			if i % 2 == 0:
				ph("throw_pillows_01", at + b * Vector3(off + each * 0.18, 0.42, -0.02), yaw, Vector3.ONE * 0.75)
		return
	_sofa_box(at, w, yaw)

func _sofa_box(at: Vector3, w: float, yaw: float) -> void:
	var fab: Material = Materials.surface("velour_velvet", s.sofa, 0.6) if style != "nexus" else Materials.surface("fabric_pattern_07", s.sofa, 0.5)
	var b := Basis(Vector3.UP, yaw)
	box(Vector3(w, 0.42, 1.0), at + b * Vector3(0, 0.21, 0), fab, yaw)
	box(Vector3(w, 0.55, 0.25), at + b * Vector3(0, 0.62, 0.38), fab, yaw)
	for sx: float in [-w * 0.5 + 0.12, w * 0.5 - 0.12]:
		box(Vector3(0.24, 0.62, 1.0), at + b * Vector3(sx, 0.31, 0), fab, yaw)
	for k in int(w / 0.9):
		box(Vector3(0.5, 0.38, 0.14), at + b * Vector3(-w * 0.5 + 0.6 + k * 0.9, 0.6, 0.24), flat(s.throw if k % 2 == 0 else s.accent.darkened(0.2), 0.9), yaw)

func table(at: Vector3, size: Vector3, top: Material, legs: Material) -> void:
	# a low one is a coffee table: the Poly Haven ones, with a vase on it
	if size.y < 0.5 and PhProps.has("modern_coffee_table_02"):
		var square := absf(size.x - size.z) < 0.4
		var name := "modern_coffee_table_02" if square else "modern_coffee_table_01"
		var nat := Vector2(1.2, 1.2) if square else Vector2(0.6, 1.2)
		# the long one's length runs along its z: turn it a quarter when ours runs along x
		var turn := 0.0 if square or size.z > size.x else PI * 0.5
		var sc := Vector3(maxf(size.x, size.z) / nat.y, 1.0, minf(size.x, size.z) / nat.x) if not square else Vector3(size.x / nat.x, 1.0, size.z / nat.y)
		if not square:
			sc = Vector3(minf(size.x, size.z) / nat.x, 1.0, maxf(size.x, size.z) / nat.y)
		ph(name, at, turn, sc)
		ph("ceramic_vase_01", at + Vector3(0.15, 0.37, 0.05), 0.4)
		return
	box(Vector3(size.x, 0.05, size.z), at + Vector3(0, size.y, 0), top)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			box(Vector3(0.05, size.y, 0.05), at + Vector3(sx * (size.x * 0.5 - 0.1), size.y * 0.5, sz * (size.z * 0.5 - 0.1)), legs)

func chair(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var seat := flat(s.sofa.lightened(0.15), 0.8)
	box(Vector3(0.48, 0.06, 0.48), at + Vector3(0, 0.46, 0), seat, yaw)
	box(Vector3(0.48, 0.5, 0.05), at + b * Vector3(0, 0.72, 0.22), seat, yaw)
	for sx: float in [-0.2, 0.2]:
		for sz: float in [-0.2, 0.2]:
			box(Vector3(0.03, 0.46, 0.03), at + b * Vector3(sx, 0.23, sz), flat(s.metal, 0.3, 0.8), yaw)

func bed(at: Vector3, yaw: float, w := 1.8) -> void:
	var b := Basis(Vector3.UP, yaw)
	box(Vector3(w + 0.1, 0.32, 2.15), at + b * Vector3(0, 0.16, 0), flat(s.wood, 0.6), yaw)
	box(Vector3(w, 0.24, 2.0), at + b * Vector3(0, 0.44, -0.02), flat(s.bed, 0.95), yaw)
	box(Vector3(w + 0.02, 0.06, 0.9), at + b * Vector3(0, 0.58, -0.55), flat(s.throw, 0.9), yaw)
	for px: float in [-w * 0.25, w * 0.25]:
		box(Vector3(w * 0.4, 0.14, 0.38), at + b * Vector3(px, 0.62, 0.78), flat(s.bed.lightened(0.05), 0.95), yaw)
	box(Vector3(w + 0.3, 1.1, 0.12), at + b * Vector3(0, 0.75, 1.1), Materials.surface("velour_velvet", s.sofa.darkened(0.2), 0.6) if style != "nexus" else flat(s.wood, 0.55), yaw)
	for side: float in [-1.0, 1.0]:
		var ns := at + b * Vector3(side * (w * 0.5 + 0.45), 0, 0.85)
		if ph("side_table_01", ns, yaw) == null:
			box(Vector3(0.5, 0.5, 0.42), ns + Vector3(0, 0.25, 0), flat(s.wood, 0.5), yaw)
		ball(0.12, ns + Vector3(0, 0.75, 0), flat(s.accent, 0.4, 0.0, 2.5))

func plant(at: Vector3, h := 1.4) -> void:
	# the Poly Haven potted plants, at about the height asked
	if PhProps.has("potted_plant_01"):
		var tall := h >= 1.2
		var n := ph("potted_plant_01" if tall else "potted_plant_02", at, float(int(at.x * 7.0 + at.z * 3.0) % 6), Vector3.ONE)
		if n:
			n.scale = Vector3.ONE * clampf((h + 0.5) / (1.35 if tall else 0.84), 0.7, 1.6)
			return
	cyl(0.24, 0.5, at + Vector3(0, 0.25, 0), flat(s.trim if style == "casino" else Color(0.85, 0.83, 0.8), 0.4))
	for k in 6:
		var a := TAU * k / 6.0
		ball(0.28, at + Vector3(cos(a) * 0.18, 0.6 + h * 0.5 + (k % 2) * 0.25, sin(a) * 0.18), flat(Color(0.16, 0.36, 0.14), 0.85))
	ball(0.3, at + Vector3(0, h + 0.4, 0), flat(Color(0.2, 0.42, 0.16), 0.85))

func tv_wall(at: Vector3, yaw: float, w := 3.2) -> void:
	var b := Basis(Vector3.UP, yaw)
	box(Vector3(w + 0.8, 0.45, 0.45), at + b * Vector3(0, 0.22, 0), flat(s.wood, 0.5), yaw)
	box(Vector3(w, w * 0.56, 0.06), at + b * Vector3(0, 1.55, 0.05), flat(Color(0.02, 0.02, 0.03), 0.1, 0.3), yaw)
	box(Vector3(w - 0.1, w * 0.56 - 0.1, 0.01), at + b * Vector3(0, 1.55, 0.015), flat(Color(0.15, 0.3, 0.55), 0.3, 0.0, 1.2), yaw)

func kitchen_run(at: Vector3, length: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var front := flat(s.wood if style != "nexus" else Color(0.92, 0.91, 0.88), 0.45)
	var top: Material = Materials.pbr("marble_01", Color(1.1, 1.08, 1.05), 1.0, 0.3) if Materials.has("marble_01") else flat(Color(0.9, 0.9, 0.9), 0.2)
	box(Vector3(length, 0.9, 0.62), at + b * Vector3(0, 0.45, 0), front, yaw)
	box(Vector3(length + 0.04, 0.04, 0.66), at + b * Vector3(0, 0.92, 0), top, yaw)
	box(Vector3(length, 0.8, 0.36), at + b * Vector3(0, 2.0, 0.13), front, yaw)
	box(Vector3(length, 0.03, 0.02), at + b * Vector3(0, 1.58, -0.04), flat(s.accent, 0.4, 0.0, 3.0), yaw)   # under-cabinet light
	box(Vector3(0.6, 0.02, 0.45), at + b * Vector3(length * 0.25, 0.95, 0), flat(Color(0.05, 0.05, 0.05), 0.1, 0.6), yaw)   # hob
	box(Vector3(0.7, 1.9, 0.64), at + b * Vector3(-length * 0.5 + 0.35, 0.95, 0), flat(s.metal.darkened(0.1), 0.3, 0.8), yaw)   # fridge

func island(at: Vector3, w: float, stools: int) -> void:
	var top: Material = Materials.pbr("marble_01", Color(1.12, 1.1, 1.06), 1.0, 0.3) if Materials.has("marble_01") else flat(Color(0.9, 0.9, 0.9), 0.2)
	box(Vector3(w, 0.92, 1.0), at + Vector3(0, 0.46, 0), flat(s.wood, 0.5))
	box(Vector3(w + 0.2, 0.05, 1.1), at + Vector3(0, 0.95, 0), top)
	for k in stools:
		var sx := -w * 0.5 + 0.5 + k * ((w - 1.0) / maxf(1.0, stools - 1.0))
		if ph("bar_chair_round_01", at + Vector3(sx, 0, 0.85), PI) == null:
			cyl(0.2, 0.06, at + Vector3(sx, 0.72, 0.85), flat(s.sofa, 0.8))
			cyl(0.025, 0.7, at + Vector3(sx, 0.36, 0.85), flat(s.metal, 0.3, 0.9))
	for k in 3:
		var px := -w * 0.35 + k * w * 0.35
		if ph("modern_ceiling_lamp_01", at + Vector3(px, 2.12, 0), 0.0) != null:
			ball(0.06, at + Vector3(px, 2.08, 0), flat(s.accent, 0.3, 0.0, 6.0))   # the bulb's glow under the shade
			continue
		cyl(0.008, 1.0, at + Vector3(px, 2.6, 0), flat(Color(0.1, 0.1, 0.1), 0.5))
		cyl(0.16, 0.22, at + Vector3(px, 2.0, 0), flat(s.metal, 0.3, 0.8), 0.04)
		ball(0.07, at + Vector3(px, 1.88, 0), flat(s.accent, 0.3, 0.0, 6.0))

func rug(at: Vector3, size: Vector2) -> void:
	box(Vector3(size.x, 0.015, size.y), at + Vector3(0, 0.008, 0), Materials.surface("quatrefoil_jacquard_fabric", s.rug, 0.8) if Materials.has("quatrefoil_jacquard_fabric") else flat(s.rug, 0.95))

func art(at: Vector3, yaw: float, w: float, h: float, c: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	box(Vector3(w + 0.1, h + 0.1, 0.04), at, flat(s.trim, 0.4, 0.5), yaw)
	box(Vector3(w, h, 0.02), at + b * Vector3(0, 0, 0.025), flat(c, 0.7, 0.0, 0.3), yaw)

## light lines (neon in the Neon look, warm coves otherwise) along a run
func strip(a: Vector3, b: Vector3, c: Color, e := 3.0) -> void:
	var d := b - a
	var mi := box(Vector3(maxf(absf(d.x), 0.04), 0.04, maxf(absf(d.z), 0.04)), (a + b) * 0.5, flat(c, 0.4, 0.0, e))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --------------------------------------------------------------------------------------------- the shell
## floor, ceiling, solid walls on +x / +z, glass on -z (and -x when `corner`), mullions, cove lights
func shell(o: Vector3, size: Vector2, h: float, corner: bool) -> void:
	var w := size.x
	var d := size.y
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	fl.mesh = pm
	fl.material_override = floor_mat(w / 4.0)
	fl.position = o
	root.add_child(fl)
	box(Vector3(w + 0.6, 0.6, d + 0.6), o + Vector3(0, -0.31, 0), flat(Color(0.2, 0.2, 0.21), 0.9))
	box(Vector3(w, 0.3, d), o + Vector3(0, h + 0.15, 0), flat(s.wall.lightened(0.08) if style == "nexus" else s.wall, 0.8))
	var wall := flat(s.wall, 0.85)
	box(Vector3(0.25, h, d), o + Vector3(w * 0.5, h * 0.5, 0), wall)
	box(Vector3(w, h, 0.25), o + Vector3(0, h * 0.5, d * 0.5), wall)
	if corner:
		box(Vector3(0.06, h, d), o + Vector3(-w * 0.5, h * 0.5, 0), glass())
	else:
		box(Vector3(0.25, h, d), o + Vector3(-w * 0.5, h * 0.5, 0), wall)
	box(Vector3(w, h, 0.06), o + Vector3(0, h * 0.5, -d * 0.5), glass())
	var mull := flat(s.trim if style != "nexus" else Color(0.15, 0.15, 0.16), 0.3, 0.8)
	var n := int(w / 2.6)
	for k in n + 1:
		box(Vector3(0.08, h, 0.12), o + Vector3(-w * 0.5 + k * w / n, h * 0.5, -d * 0.5), mull)
	if corner:
		var m := int(d / 2.6)
		for k in m + 1:
			box(Vector3(0.12, h, 0.08), o + Vector3(-w * 0.5, h * 0.5, -d * 0.5 + k * d / m), mull)
	# skirting and cove light round the solid walls
	box(Vector3(w, 0.1, 0.03), o + Vector3(0, 0.05, d * 0.5 - 0.14), flat(s.trim, 0.4, 0.5))
	if style == "neon":
		strip(o + Vector3(-w * 0.5, h - 0.05, d * 0.5 - 0.15), o + Vector3(w * 0.5, h - 0.05, d * 0.5 - 0.15), s.accent, 5.0)
		strip(o + Vector3(w * 0.5 - 0.15, 0.03, -d * 0.5), o + Vector3(w * 0.5 - 0.15, 0.03, d * 0.5), s.accent2, 5.0)
	else:
		strip(o + Vector3(-w * 0.5 + 0.3, h - 0.02, -d * 0.5 + 0.5), o + Vector3(w * 0.5 - 0.3, h - 0.02, -d * 0.5 + 0.5), s.accent, 2.5)
		strip(o + Vector3(-w * 0.5 + 0.3, h - 0.02, d * 0.5 - 0.4), o + Vector3(w * 0.5 - 0.3, h - 0.02, d * 0.5 - 0.4), s.accent, 2.5)
	if style == "casino":
		for k in int(w / 3.0):
			box(Vector3(0.05, h, 0.05), o + Vector3(-w * 0.5 + 1.5 + k * 3.0, h * 0.5, d * 0.5 - 0.13), flat(s.trim, 0.25, 1.0, 0.6))

# --------------------------------------------------------------------------------------------- the units
## builds a unit with its floor at `o` (the glass faces -z); returns [[name, eye, look], …]
func unit(o: Vector3, kind: String, title: String) -> Array:
	match kind:
		"studio":
			return _studio(o, title)
		"condo":
			return _condo(o, title)
	return _penthouse(o, title)

func _studio(o: Vector3, title: String) -> Array:
	var sz: Vector2 = SIZE.studio
	var h := 3.0
	shell(o, sz, h, false)
	# the sleeping corner behind a slatted screen (+x, toward the window)
	bed(o + Vector3(3.6, 0, -1.6), PI)
	for k in 9:
		box(Vector3(0.06, 2.6, 0.12), o + Vector3(1.6, 1.3, -4.2 + k * 0.42), flat(s.wood, 0.5))
	# kitchenette along the back wall, a small table
	kitchen_run(o + Vector3(-2.8, 0, 4.1), 4.2, PI)
	table(o + Vector3(-2.6, 0, 1.6), Vector3(1.2, 0.75, 0.8), flat(s.wood, 0.4), flat(s.metal, 0.3, 0.8))
	chair(o + Vector3(-3.2, 0, 1.6), PI * 0.5)
	chair(o + Vector3(-2.0, 0, 1.6), -PI * 0.5)
	# the sofa facing the TV on the west wall, a rug, a desk at the glass
	rug(o + Vector3(-2.6, 0, -1.8), Vector2(3.2, 2.4))
	sofa(o + Vector3(-1.4, 0, -1.8), 2.4, PI * 0.5)
	tv_wall(o + Vector3(-5.6, 0, -1.8), PI * 0.5, 2.0)
	table(o + Vector3(-1.0, 0, -3.8), Vector3(1.6, 0.75, 0.6), flat(s.wood, 0.4), flat(s.metal, 0.3, 0.8))
	chair(o + Vector3(-1.0, 0, -3.2), 0.0)
	box(Vector3(0.6, 0.38, 0.03), o + Vector3(-1.0, 1.0, -3.95), flat(Color(0.2, 0.5, 0.9), 0.3, 0.0, 1.6))
	# the bathroom pod in the back corner
	box(Vector3(2.6, h, 0.12), o + Vector3(4.7, h * 0.5, 2.0), flat(s.wall.lightened(0.1), 0.6))
	box(Vector3(0.12, h, 2.4), o + Vector3(3.4, h * 0.5, 3.3), flat(s.wall.lightened(0.1), 0.6))
	box(Vector3(0.9, 2.1, 0.06), o + Vector3(3.95, 1.05, 2.0), flat(s.wood, 0.5))
	art(o + Vector3(-0.8, 1.7, 4.3), PI, 1.6, 1.0, s.throw)
	plant(o + Vector3(-5.4, 0, -3.8), 1.2)
	plant(o + Vector3(1.0, 0, 4.0), 1.0)
	light(o + Vector3(-2.0, h - 0.4, -1.0), s.accent, 1.4, 8.0, true)
	light(o + Vector3(3.5, h - 0.4, -1.0), s.accent, 0.9, 6.0)
	label(title, o + Vector3(0, 2.4, 4.3), PI, s.trim if style == "casino" else s.accent, 46, 0.006)
	return [["STUDIO · LIVING", o + Vector3(3.6, 1.6, 3.6), o + Vector3(-4.0, 1.0, -3.0)],
		["STUDIO · BED & VIEW", o + Vector3(-4.6, 1.6, 2.6), o + Vector3(3.8, 0.6, -2.6)]]

func _condo(o: Vector3, title: String) -> Array:
	var sz: Vector2 = SIZE.condo
	var h := 3.2
	shell(o, sz, h, true)
	# living: an L sofa round a rug facing the TV on the back wall's west end
	rug(o + Vector3(-5.0, 0, -1.0), Vector2(4.6, 3.6))
	sofa(o + Vector3(-5.0, 0, -2.6), 3.6, PI)
	sofa(o + Vector3(-7.4, 0, -0.4), 2.2, PI * 0.5)
	table(o + Vector3(-5.0, 0, -0.8), Vector3(1.4, 0.38, 0.8), flat(s.wood, 0.3), flat(s.metal, 0.3, 0.8))
	tv_wall(o + Vector3(-5.0, 0, 5.6), PI, 3.0)
	# dining by the corner glass
	table(o + Vector3(-6.2, 0, -4.4), Vector3(2.2, 0.75, 1.0), flat(s.wood, 0.4), flat(s.metal, 0.3, 0.8))
	for k in 3:
		chair(o + Vector3(-7.0 + k * 0.8, 0, -5.1), 0.0)
		chair(o + Vector3(-7.0 + k * 0.8, 0, -3.7), PI)
	ball(0.35, o + Vector3(-6.2, 2.3, -4.4), flat(s.accent, 0.3, 0.0, 3.0))
	# the kitchen: a run on the back wall and an island
	kitchen_run(o + Vector3(0.4, 0, 5.6), 5.0, PI)
	island(o + Vector3(0.4, 0, 2.6), 3.2, 3)
	# two bedrooms behind walls on the east (+x) side, doorways onto the living space
	var part := flat(s.wall.lightened(0.06), 0.8)
	box(Vector3(0.15, h, 12.0), o + Vector3(3.4, h * 0.5, 0), part)
	box(Vector3(5.6, h, 0.15), o + Vector3(6.2, h * 0.5, 0.4), part)
	for dz: float in [-2.6, 3.0]:
		box(Vector3(0.17, 2.2, 1.0), o + Vector3(3.4, 1.1, dz), flat(s.floor_tint.darkened(0.6), 0.9))   # doorway shadow
	bed(o + Vector3(6.4, 0, -3.4), PI * 0.5)
	bed(o + Vector3(6.4, 0, 3.4), PI * 0.5, 1.4)
	art(o + Vector3(8.85, 1.7, -3.4), -PI * 0.5, 1.4, 0.9, s.throw)
	# the balcony outside the glass: a slab, a glass rail, two chairs and a planter
	box(Vector3(10.0, 0.2, 2.2), o + Vector3(-3.0, -0.1, -7.1), flat(Color(0.55, 0.55, 0.57), 0.8))
	box(Vector3(10.0, 1.05, 0.04), o + Vector3(-3.0, 0.52, -8.2), glass())
	box(Vector3(10.0, 0.05, 0.08), o + Vector3(-3.0, 1.06, -8.2), flat(s.metal, 0.3, 0.9))
	chair(o + Vector3(-4.0, 0, -7.2), PI * 0.8)
	chair(o + Vector3(-2.6, 0, -7.2), -PI * 0.8)
	plant(o + Vector3(1.4, 0, -7.4), 0.8)
	plant(o + Vector3(-8.4, 0, 5.4), 1.4)
	art(o + Vector3(-1.4, 1.8, 5.85), PI, 2.0, 1.2, s.accent.darkened(0.3))
	light(o + Vector3(-5.0, h - 0.4, -1.0), s.accent, 1.6, 10.0, true)
	light(o + Vector3(0.5, h - 0.4, 2.6), s.accent, 1.2, 8.0)
	light(o + Vector3(6.2, h - 0.4, -3.4), s.accent, 0.8, 6.0)
	label(title, o + Vector3(-1.4, 2.75, 5.85), PI, s.trim if style == "casino" else s.accent, 46, 0.006)
	return [["CONDO · LIVING", o + Vector3(1.8, 1.65, 4.2), o + Vector3(-7.5, 0.9, -4.5)],
		["CONDO · KITCHEN & DINING", o + Vector3(-8.0, 1.6, 3.8), o + Vector3(1.0, 0.9, 2.0)],
		["CONDO · BEDROOM", o + Vector3(4.0, 1.6, 0.0), o + Vector3(7.0, 0.6, -3.8)],
		["CONDO · BALCONY", o + Vector3(0.6, 1.7, -4.6), o + Vector3(-6.0, 0.7, -8.4)]]

func _penthouse(o: Vector3, title: String) -> Array:
	var sz: Vector2 = SIZE.penthouse
	var h := 6.6
	shell(o, sz, h, true)
	# the mezzanine along the back (+z): a slab at 3.4 m, glass balustrade, a floating stair up from the east
	var mz := 3.4
	box(Vector3(26.0, 0.3, 6.0), o + Vector3(0, mz - 0.15, 5.0), flat(s.wall.lightened(0.05), 0.7))
	var up := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(26.0, 6.0)
	up.mesh = pm
	up.material_override = floor_mat(6.0)
	up.position = o + Vector3(0, mz + 0.01, 5.0)
	root.add_child(up)
	box(Vector3(20.0, 1.05, 0.04), o + Vector3(-3.0, mz + 0.52, 2.0), glass())
	box(Vector3(20.0, 0.05, 0.08), o + Vector3(-3.0, mz + 1.05, 2.0), flat(s.metal, 0.3, 0.9))
	for k in 12:
		box(Vector3(1.2, 0.08, 0.32), o + Vector3(9.6, 0.28 * (k + 1), -1.6 + 0.32 * k), flat(s.wood, 0.45))   # treads rising to the mezzanine edge
	box(Vector3(0.06, 4.0, 0.06), o + Vector3(10.25, 2.0, 0.2), flat(s.metal, 0.3, 0.9))
	# upstairs: the master bed facing the glass, a lounge chair
	bed(o + Vector3(-6.0, mz, 5.2), PI, 2.0)
	sofa(o + Vector3(2.0, mz, 6.6), 2.6, PI)
	art(o + Vector3(-6.0, mz + 1.9, 7.85), PI, 2.4, 1.2, s.throw)
	# downstairs: a sunken lounge round a fire table, a grand chandelier from the double height
	rug(o + Vector3(-5.5, 0, -2.5), Vector2(7.0, 5.0))
	sofa(o + Vector3(-5.5, 0, -0.4), 5.0, 0.0)
	sofa(o + Vector3(-9.2, 0, -3.0), 3.0, PI * 0.5)
	box(Vector3(2.4, 0.34, 1.2), o + Vector3(-5.5, 0.17, -3.0), flat(Color(0.08, 0.08, 0.09), 0.2, 0.5))
	box(Vector3(2.0, 0.05, 0.4), o + Vector3(-5.5, 0.37, -3.0), flat(Color(1.0, 0.5, 0.15), 1.0, 0.0, 6.0))
	light(o + Vector3(-5.5, 0.8, -3.0), Color(1.0, 0.55, 0.25), 1.2, 6.0)
	for r in 3:
		for k in 10:
			var a := TAU * k / 10.0 + r * 0.3
			var rr := 1.2 - r * 0.35
			ball(0.08, o + Vector3(-5.5 + cos(a) * rr, h - 1.4 - r * 0.6, -2.5 + sin(a) * rr), flat(s.accent, 0.2, 0.0, 4.0))
	cyl(0.01, 1.2, o + Vector3(-5.5, h - 0.6, -2.5), flat(s.metal, 0.3, 0.9))
	# kitchen and bar along the back wall under the mezzanine
	kitchen_run(o + Vector3(1.0, 0, 7.6), 7.0, PI)
	island(o + Vector3(1.0, 0, 4.4), 4.2, 4)
	box(Vector3(0.6, 1.1, 3.6), o + Vector3(12.2, 0.55, 3.0), flat(s.wood, 0.3))
	box(Vector3(0.7, 0.05, 3.7), o + Vector3(12.2, 1.12, 3.0), flat(s.metal, 0.25, 0.9))
	for r in 4:
		for c in 6:
			cyl(0.035, 0.26, o + Vector3(12.75, 1.5 + r * 0.42, 1.6 + c * 0.55), flat([Color(0.4, 0.06, 0.08), Color(0.85, 0.7, 0.35), Color(0.15, 0.3, 0.12)][(r + c) % 3], 0.1, 0.0, 0.5), 0.025, 8)
	# a grand piano at the corner glass
	var black := flat(Color(0.02, 0.02, 0.025), 0.08, 0.2)
	box(Vector3(1.5, 0.35, 2.0), o + Vector3(-10.6, 0.85, -5.6), black, 0.6)
	box(Vector3(1.3, 0.08, 0.25), o + Vector3(-10.1, 0.9, -4.8), flat(Color(0.95, 0.95, 0.92), 0.3), 0.6)
	for p: Vector3 in [Vector3(-11.2, 0, -6.2), Vector3(-10.0, 0, -6.4), Vector3(-10.6, 0, -4.9)]:
		cyl(0.05, 0.7, o + p + Vector3(0, 0.35, 0), black)
	art(o + Vector3(12.85, 3.0, -4.0), -PI * 0.5, 3.0, 2.0, s.accent.darkened(0.25))
	for p: Vector3 in [Vector3(-12.2, 0, 1.0), Vector3(6.0, 0, -7.2), Vector3(12.0, 0, -7.0), Vector3(-12.0, mz, 7.2)]:
		plant(o + p, 1.8)
	# the terrace beyond the glass: deck, glass rail, a lit hot tub, loungers and planters
	var deck: Material = Materials.pbr("brown_planks_03", Color(0.85, 0.8, 0.75), 4.0, 0.8) if Materials.has("brown_planks_03") else flat(s.wood, 0.7)
	var tf := MeshInstance3D.new()
	var tpm := PlaneMesh.new()
	tpm.size = Vector2(26.0, 9.0)
	tf.mesh = tpm
	tf.material_override = deck
	tf.position = o + Vector3(0, 0.0, -12.5)
	root.add_child(tf)
	box(Vector3(26.6, 0.6, 9.4), o + Vector3(0, -0.31, -12.5), flat(Color(0.2, 0.2, 0.21), 0.9))
	box(Vector3(26.0, 1.1, 0.04), o + Vector3(0, 0.55, -17.0), glass())
	box(Vector3(26.0, 0.05, 0.08), o + Vector3(0, 1.1, -17.0), flat(s.metal, 0.3, 0.9))
	cyl(1.7, 0.7, o + Vector3(5.0, 0.35, -13.0), flat(Color(0.85, 0.83, 0.8), 0.4), -1.0, 28)
	var tub := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.55
	cm.bottom_radius = 1.55
	cm.height = 0.04
	cm.radial_segments = 28
	tub.mesh = cm
	tub.material_override = water()
	tub.position = o + Vector3(5.0, 0.68, -13.0)
	root.add_child(tub)
	light(o + Vector3(5.0, 1.0, -13.0), Color(0.3, 0.85, 1.0), 1.4, 5.0)
	for k in 3:
		var lx := -8.0 + k * 2.2
		box(Vector3(0.75, 0.3, 1.9), o + Vector3(lx, 0.25, -13.5), flat(Color(0.95, 0.93, 0.9), 0.9))
		box(Vector3(0.75, 0.5, 0.1), o + Vector3(lx, 0.55, -12.5), flat(Color(0.95, 0.93, 0.9), 0.9)).rotation.x = 0.6
	for p: Vector3 in [Vector3(-12.0, 0, -16.2), Vector3(12.0, 0, -16.2), Vector3(0.0, 0, -16.4)]:
		plant(o + p, 1.4)
	light(o + Vector3(-4.0, h - 0.6, -2.0), s.accent, 1.8, 14.0, true)
	light(o + Vector3(2.0, mz - 0.4, 5.0), s.accent, 1.2, 9.0)
	light(o + Vector3(-4.0, mz + 2.6, 5.0), s.accent, 1.0, 9.0)
	label(title, o + Vector3(-3.0, mz + 2.6, 7.85), PI, s.trim if style == "casino" else s.accent, 54, 0.007)
	return [["PENTHOUSE · DOUBLE-HEIGHT LIVING", o + Vector3(8.0, 2.2, 1.5), o + Vector3(-9.0, 1.4, -6.0)],
		["PENTHOUSE · KITCHEN & BAR", o + Vector3(-6.0, 1.7, 0.8), o + Vector3(6.0, 1.1, 6.0)],
		["PENTHOUSE · MEZZANINE SUITE", o + Vector3(6.0, mz + 1.7, 3.2), o + Vector3(-8.0, mz + 0.6, -3.0)],
		["PENTHOUSE · TERRACE & HOT TUB", o + Vector3(-11.0, 2.2, -9.0), o + Vector3(7.0, 0.4, -15.0)]]

# --------------------------------------------------------------------------------------------- the city outside
## towers of lit windows round `c`, from `r_in` to `r_out` metres out, their roofs about the floors' heights
func skyline(c: Vector3, r_in: float, r_out: float, rng: RandomNumberGenerator, night: bool) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.06, 0.07, 0.09);
uniform vec3 lit : source_color = vec3(1.0, 0.85, 0.6);
uniform float on = 0.45;
varying vec3 lp;
varying vec3 ln;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 q = abs(ln.x) > 0.5 ? vec2(lp.z, lp.y) : vec2(lp.x, lp.y);
	vec2 cell = floor(q / vec2(2.4, 3.4));
	vec2 f = fract(q / vec2(2.4, 3.4));
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.25, f.y) * step(f.y, 0.85) * (1.0 - step(0.5, abs(ln.y)));
	float lit_on = step(1.0 - on, h(cell + floor(lp.xz * 0.01)));
	ALBEDO = base;
	EMISSION = lit * win * lit_on * 2.2;
	ROUGHNESS = 0.5;
}
"""
	var mats: Array = []
	for col in ([Color(1.0, 0.85, 0.6), Color(0.6, 0.85, 1.0), Color(1.0, 0.5, 0.85)] if style != "nexus" else [Color(1.0, 0.86, 0.62), Color(0.95, 0.92, 0.85)]):
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("lit", col)
		m.set_shader_parameter("on", 0.5 if night else 0.3)
		mats.append(m)
	for k in 70:
		var a := rng.randf() * TAU
		var d := rng.randf_range(r_in, r_out)
		var w := rng.randf_range(14.0, 30.0)
		var top := rng.randf_range(60.0, 260.0)
		var bm := BoxMesh.new()
		bm.size = Vector3(w, top, w * rng.randf_range(0.7, 1.3))
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mats[k % mats.size()]
		mi.position = c + Vector3(cos(a) * d, top * 0.5 - 40.0, sin(a) * d)
		mi.rotation.y = rng.randf() * PI
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if style != "nexus" and k % 4 == 0:
			var crown := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(w * 1.02, 0.5, bm.size.z * 1.02)
			crown.mesh = cb
			crown.material_override = flat([s.accent, s.get("accent2", s.accent)][k % 2], 0.4, 0.0, 4.0)
			crown.position = mi.position + Vector3(0, top * 0.5, 0)
			crown.rotation.y = mi.rotation.y
			root.add_child(crown)

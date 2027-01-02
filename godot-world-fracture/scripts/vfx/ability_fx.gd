extends RefCounted
## Ability visuals. Nov 15 (owner: "the abilities look like shit — think Destiny, Ready Player One with a splash of
## anime") gave them a holo look — scanlined rings, a gridded pillar, neon voxel debris. Jan 1 (owner, on the trailer:
## "Abilities need to look more like destiny right now they look cheap"): every burst is now drawn by its ELEMENT, as
## Destiny's read at a glance —
##   solar   a white-hot core, a fireball that burns away into its noise, embers rising, a scorch with glowing flecks
##   void    an implosion (the energy drawn in) then the purple shell bursting out with a dark heart, wisps drawn inward
##   arc     a blue-white flash, lightning forking out along the ground, a spray of fast sparks, a crackle that flickers
##   frost   an icy burst, crystals jutting from the ground that hold a moment and break, frost on the ground, ice chips
## with a soft shockwave on the ground and the element's light. `element_of(col)` reads the element from a kit's colour,
## so every caller keeps its call. Everything is unshaded additive geometry, a shader or a GPUParticles3D.
##   charge(rig, seconds, col)                         the wind-up: the body lit in its element, an orb gathering
##   blast(parent, at, radius, col, col2, ui, shake)   a super's / a melee ability's release (big)
##   burst(parent, at, radius, col)                    a grenade's or a bolt's hit (smaller, no hit-stop)
##   bolt(parent, from, to, col)                       a thrown ability: arc lightning, or a glowing projectile
##   dash(parent, rig, dir, col, ui)                   afterimages, a streak, speed lines
## `ui` is a Control to draw the flash and speed lines on (null skips them); `shake` a Callable(strength).

const EfkFx := preload("res://scripts/vfx/efk_fx.gd")

const RIM := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.4, 0.9, 1.0, 1.0); uniform float power = 1.0; uniform float width = 2.0;
void fragment() { float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), width);
	float m = (0.25 + f) * power; ALBEDO = col.rgb * m * 2.0; ALPHA = clamp(m, 0.0, 1.0); }"

## the energy volume: a sphere whose body (solar: bright at the heart; void: bright at the rim over a dark heart) burns
## away into moving noise as k goes 0 → 1
const ENERGY := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color; uniform vec4 hot : source_color; uniform float k = 0.0; uniform float rim_only = 0.0;
uniform float seed = 0.0; uniform float gain = 2.2;
varying vec3 lp;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { lp = VERTEX; }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// the rim band peaks just inside the silhouette and fades to nothing at it: no hard glass-bubble edge
	float rim = pow(1.0 - f, 2.2) * smoothstep(0.0, 0.35, f) * 2.2;
	float body = mix(pow(f, 1.5), rim, rim_only);
	float n = n3(lp * 3.0 + vec3(0.0, -TIME * 2.6, seed)) * 0.6 + n3(lp * 7.5 + vec3(seed, TIME * 1.7, 0.0)) * 0.4;
	float burn = smoothstep(k - 0.18, k + 0.18, n * 0.85 + 0.15);
	// the noise breaks the surface into wisps and tongues rather than a smooth shell
	float a = body * burn * (0.35 + 1.1 * n) * (1.0 - k * 0.5);
	vec3 c = mix(col.rgb, hot.rgb, clamp(pow(body, 2.0) * (1.2 - k), 0.0, 1.0));
	ALBEDO = c * a * gain; ALPHA = clamp(a, 0.0, 1.0); }"

## the shockwave on the ground: a soft bright band running out with a faint wash inside it
const SHOCK := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color; uniform vec4 hot : source_color; uniform float k = 0.0;
void fragment() { float r = length(UV - vec2(0.5)) * 2.0;
	float band = exp(-pow((r - 0.86) / 0.07, 2.0)); float wash = exp(-pow((r - 0.65) / 0.25, 2.0)) * 0.18;
	float a = (band * 1.6 + wash) * (1.0 - k) * step(r, 1.0); ALBEDO = mix(hot.rgb, col.rgb, r) * a; ALPHA = clamp(a, 0.0, 1.0); }"

## what a burst leaves on the ground (drawn over it, not added): solar's scorch with glowing flecks, void's bruise, arc's
## burn with bright cracks, frost's rime — a noisy edge, faded out as k goes 0 → 1
const MARK := "shader_type spatial; render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform vec4 col : source_color; uniform vec4 base : source_color; uniform float fleck = 0.0; uniform float k = 0.0;
uniform float seed = 0.0; uniform float opacity = 0.78;
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() { vec2 p = UV - vec2(0.5); float r = length(p) * 2.0;
	float n = n2(UV * 9.0) * 0.6 + n2(UV * 23.0) * 0.4;
	float mask = smoothstep(1.0, 0.55, r + (n - 0.5) * 0.5);
	float fl = step(0.8, n2(UV * 40.0 + vec2(seed))) * smoothstep(0.9, 0.1, r) * fleck;
	vec3 c = mix(base.rgb, col.rgb * 2.5, fl * (1.0 - k));
	ALBEDO = c; ALPHA = clamp(mask * opacity * (1.0 - k) + fl * (1.0 - k), 0.0, 1.0); }"

## a barricade (the Goliath's BULWARK): an energy wall — a hex lattice, a bright frame and base line, a shimmer running
## up it, the faces faint between — rising out of the ground as `rise` goes 0 → 1
const BARRIER := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color; uniform float rise = 1.0; uniform vec3 size = vec3(3.6, 2.2, 0.5);
varying vec3 lp;
void vertex() { lp = VERTEX; }
float hexd(vec2 p) { vec2 r = vec2(1.0, 1.732); vec2 h = r * 0.5; vec2 a = mod(p, r) - h; vec2 b = mod(p - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 q = abs(g); return max(q.x * 0.866 + q.y * 0.5, q.y); }
void fragment() {
	vec2 p = (size.x >= size.z ? lp.xy : lp.zy) * 3.2;
	float hx = smoothstep(0.40, 0.47, hexd(p));
	vec3 e = abs(lp) / (size * 0.5);
	float ew = size.x >= size.z ? e.x : e.z;
	float frame = smoothstep(0.92, 1.0, max(ew, e.y));
	float base = smoothstep(0.93, 1.0, -lp.y / (size.y * 0.5));
	float shimmer = smoothstep(0.82, 1.0, sin(lp.y * 3.0 - TIME * 4.0 + p.x * 0.3));
	float up = step(lp.y + size.y * 0.5, size.y * rise);
	float a = (0.07 + hx * 0.32 + frame * 0.85 + base * 1.2 + shimmer * 0.12) * up;
	ALBEDO = col.rgb * a * 2.0; ALPHA = clamp(a, 0.0, 1.0); }"

static func barrier(parent: Node3D, centre: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := _mat(BARRIER, { "col": col, "rise": 0.0, "size": size })
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = centre
	mi.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("rise", v), 0.0, 1.0, 0.25).set_ease(Tween.EASE_OUT)
	# the slam it rises with: a shockwave along the ground
	var sm := _mat(SHOCK, { "col": col, "hot": Color(1, 0.95, 0.8), "k": 0.0 })
	var sh := _plane_fx(parent, centre - Vector3(0, size.y * 0.5 - 0.06, 0), 0.4, sm)
	var ts := sh.create_tween()
	ts.tween_property(sh, "scale", Vector3.ONE * maxf(size.x, size.z) * 0.9, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ts.parallel().tween_method(func(v: float) -> void: sm.set_shader_parameter("k", v), 0.0, 1.0, 0.35)
	_free_later(sh, 0.5)
	return mi

## per element: [main colour, hot core, shockwave, ground mark base, fleck, particle colour]
const ELEMENTS := {
	"solar": { "col": Color(1.0, 0.45, 0.08), "hot": Color(1.0, 0.92, 0.6), "mark": Color(0.05, 0.03, 0.02), "fleck": 1.0, "spark": Color(1.0, 0.62, 0.2), "rim": 0.0 },
	"void": { "col": Color(0.62, 0.24, 1.0), "hot": Color(0.95, 0.75, 1.0), "mark": Color(0.08, 0.02, 0.12), "fleck": 0.35, "spark": Color(0.78, 0.5, 1.0), "rim": 1.0 },
	"arc": { "col": Color(0.35, 0.85, 1.0), "hot": Color(0.92, 0.98, 1.0), "mark": Color(0.03, 0.05, 0.08), "fleck": 0.8, "spark": Color(0.7, 0.95, 1.0), "rim": 0.55 },
	"frost": { "col": Color(0.5, 0.72, 1.0), "hot": Color(0.9, 0.97, 1.0), "mark": Color(0.55, 0.68, 0.82), "fleck": 0.2, "spark": Color(0.85, 0.95, 1.0), "rim": 0.75, "opacity": 0.42 },
}

## the element a colour belongs to (the kits carry colours: solar orange, void purple, arc cyan, frost blue)
static func element_of(c: Color) -> String:
	var best := "arc"
	var d := INF
	for e: String in ["solar", "void", "arc", "frost"]:
		var h := c.h - (ELEMENTS[e].col as Color).h
		h = absf(h - roundf(h))
		if h < d:
			d = h
			best = e
	# frost and arc sit close: the paler, less saturated blue is frost
	if best in ["arc", "frost"]:
		best = "frost" if c.h > 0.585 else "arc"
	return best

static var _shaders: Dictionary = {}

static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]

static func _mat(code: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(code)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

static func _add(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _free_later(n: Node, secs: float) -> void:
	if n.get_tree():
		n.get_tree().create_timer(secs).timeout.connect(n.queue_free)
	else:
		n.queue_free()

# ---------------------------------------------------------------------------------------------- the charge
## the body lights up in its element (a Fresnel shell over every skinned mesh, scanlined) while an orb gathers at the
## chest from a ring of motes; both die with the release
static func charge(rig: Node3D, seconds: float, col: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Charge"
	rig.add_child(root)
	var rim := _mat(RIM, { "col": col, "power": 0.0, "width": 2.2 })
	for ch in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null or mi.get_parent() == null:
			continue
		var shell := MeshInstance3D.new()
		shell.mesh = mi.mesh
		shell.skeleton = mi.skeleton
		shell.skin = mi.skin
		shell.material_override = rim
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.get_parent().add_child(shell)
		shell.transform = mi.transform
		shell.set_meta("charge_shell", true)
		_free_later(shell, seconds + 0.35)
	var tw := root.create_tween()
	tw.tween_method(func(v: float) -> void: rim.set_shader_parameter("power", v), 0.0, 1.6, seconds)
	tw.tween_method(func(v: float) -> void: rim.set_shader_parameter("power", v), 1.6, 0.0, 0.3)
	# the orb: a core that grows and brightens, motes pulled in from a 1.5 m ring
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.radial_segments = 12
	sm.rings = 6
	orb.mesh = sm
	orb.material_override = _add(Color(col.r, col.g, col.b, 0.9))
	orb.position = Vector3(0, 1.25, 0.25)
	root.add_child(orb)
	orb.scale = Vector3.ONE * 0.2
	var tw2 := orb.create_tween()
	tw2.tween_property(orb, "scale", Vector3.ONE * 2.6, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var light := OmniLight3D.new()
	light.light_color = col
	light.omni_range = 5.0
	light.light_energy = 0.0
	light.position = orb.position
	root.add_child(light)
	root.create_tween().tween_property(light, "light_energy", 6.0, seconds)
	var motes := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	pm.emission_sphere_radius = 1.5
	pm.radial_velocity_min = -4.0
	pm.radial_velocity_max = -2.5
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.color = col
	motes.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	motes.draw_pass_1 = qm
	motes.material_override = _add(col)
	(motes.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	motes.amount = 48
	motes.lifetime = 0.5
	motes.explosiveness = 0.1
	motes.position = orb.position
	root.add_child(motes)
	motes.emitting = true
	_free_later(root, seconds + 0.1)
	return root

# ---------------------------------------------------------------------------------------------- the bursts
## a super's or a melee ability's release: the element's burst at full size, the screen's impact frame, a hit-stop, a kick
static func blast(parent: Node3D, at: Vector3, radius: float, col: Color, col2: Color, ui: Control, shake: Callable) -> void:
	var el := element_of(col)
	_elemental(parent, at - Vector3(0, 0.95, 0), radius, el, true)
	if ui:
		_impact_frame(ui, ELEMENTS[el].col, col2)
	hit_stop(parent, 0.11, 0.25)
	if shake.is_valid():
		shake.call(1.0)

## a grenade's or a thrown ability's hit: the element's burst, smaller, no hit-stop
static func burst(parent: Node3D, at: Vector3, radius: float, col: Color) -> void:
	_elemental(parent, at, radius, element_of(col), false)

static var _soft_tex: Texture2D
## a soft round dot for the particles (bright centre, no edge)
static func _soft() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_soft_tex = t
	return _soft_tex

static func _dot_mat(c: Color) -> StandardMaterial3D:
	var m := _add(c)
	m.albedo_texture = _soft()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	return m

## particles thrown from `at`: `n` of them for `life` s, `vel` m/s out in a `spread` cone round `dir`, `grav` pull, `size` m
static func _spray(parent: Node3D, at: Vector3, n: int, life: float, dir: Vector3, spread: float, vel: Vector2, grav: Vector3, size: float, c: Color, radial := 0.0, shell := 0.0) -> void:
	var ps := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = vel.x
	pm.initial_velocity_max = vel.y
	pm.gravity = grav
	pm.damping_min = 1.0
	pm.damping_max = 3.0
	pm.radial_velocity_min = radial
	pm.radial_velocity_max = radial * 0.6
	if shell > 0.0:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
		pm.emission_sphere_radius = shell
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	pm.color = c
	ps.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	ps.draw_pass_1 = qm
	ps.material_override = _dot_mat(c)
	ps.amount = n
	ps.lifetime = life
	ps.one_shot = true
	ps.explosiveness = 0.95
	parent.add_child(ps)
	ps.global_position = at
	ps.emitting = true
	_free_later(ps, life + 0.3)

static func _sphere_fx(parent: Node3D, at: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	return mi

static func _plane_fx(parent: Node3D, at: Vector3, size: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * size
	return mi

## the burst itself, by element, on the ground point `ground` (`big`: a super's size, with a second wave and more of it)
static func _elemental(parent: Node3D, ground: Vector3, radius: float, el: String, big: bool) -> void:
	# on computers Effekseer's effect for the element plays in the burst too (vfx/efk_fx.gd; web and phones: this alone)
	EfkFx.burst(parent, ground, radius, el, big)
	var E: Dictionary = ELEMENTS[el]
	var col: Color = E.col
	var hot: Color = E.hot
	var centre := ground + Vector3(0, minf(1.0, radius * 0.25), 0)
	var seed := randf() * 50.0
	# the core: a white-hot flash that swells for a blink and is gone
	var cm := _mat(ENERGY, { "col": hot, "hot": Color(1, 1, 1), "k": 0.0, "rim_only": 0.0, "seed": seed, "gain": 3.0 })
	var core := _sphere_fx(parent, centre, cm)
	core.scale = Vector3.ONE * 0.15
	var tc := core.create_tween()
	tc.tween_property(core, "scale", Vector3.ONE * radius * 0.32, 0.07).set_ease(Tween.EASE_OUT)
	tc.tween_method(func(v: float) -> void: cm.set_shader_parameter("k", v), 0.0, 1.0, 0.16)
	_free_later(core, 0.3)
	# the volume: the element's energy swelling out and burning away (void is drawn in first, then bursts)
	var vm := _mat(ENERGY, { "col": col, "hot": hot, "k": 0.0, "rim_only": float(E.rim), "seed": seed + 7.0, "gain": 2.4 if big else 2.0 })
	var vol := _sphere_fx(parent, centre, vm)
	var tv := vol.create_tween()
	var out_r := radius * (0.85 if big else 0.7)
	if el == "void":
		vol.scale = Vector3.ONE * radius * 0.7
		tv.tween_property(vol, "scale", Vector3.ONE * radius * 0.22, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tv.tween_property(vol, "scale", Vector3.ONE * out_r, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tv.parallel().tween_method(func(v: float) -> void: vm.set_shader_parameter("k", v), 0.0, 1.0, 0.38)
	else:
		vol.scale = Vector3.ONE * radius * 0.2
		tv.tween_property(vol, "scale", Vector3.ONE * out_r, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tv.parallel().tween_method(func(v: float) -> void: vm.set_shader_parameter("k", v), 0.0, 1.0, 0.7 if el == "solar" else 0.5)
	_free_later(vol, 0.9)
	# the shockwave (and a super's second, a beat later)
	for w in (2 if big else 1):
		var sm := _mat(SHOCK, { "col": col, "hot": hot, "k": 0.0 })
		var sh := _plane_fx(parent, ground + Vector3(0, 0.06 + w * 0.02, 0), 0.3, sm)
		var ts := sh.create_tween()
		if w > 0 or el == "void":
			ts.tween_interval(0.1 if w > 0 else 0.15)
		ts.tween_property(sh, "scale", Vector3.ONE * radius * (1.25 - 0.3 * w), 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		ts.parallel().tween_method(func(v: float) -> void: sm.set_shader_parameter("k", v), 0.0, 1.0, 0.45)
		_free_later(sh, 0.7)
	# what it leaves on the ground
	var mk := _mat(MARK, { "col": E.spark, "base": E.mark, "fleck": float(E.fleck), "k": 0.0, "seed": seed, "opacity": float(E.get("opacity", 0.78)) })
	var mark := _plane_fx(parent, ground + Vector3(0, 0.035, 0), radius * (0.75 if big else 0.6), mk)
	var tm := mark.create_tween()
	tm.tween_interval(1.4 if big else 0.9)
	tm.tween_method(func(v: float) -> void: mk.set_shader_parameter("k", v), 0.0, 1.0, 1.4)
	_free_later(mark, 3.2)
	# the element's own pieces
	var n := 70 if big else 36
	match el:
		"solar":
			_spray(parent, centre, n, 1.1, Vector3.UP, 75.0, Vector2(4.0, 10.0) * (1.0 + radius * 0.08), Vector3(0, 1.5, 0), 0.16, E.spark)
			_spray(parent, centre, int(n / 3.0), 1.6, Vector3.UP, 30.0, Vector2(1.0, 3.0), Vector3(0, 2.5, 0), 0.45, Color(1.0, 0.5, 0.15, 0.5))
		"void":
			# wisps drawn in from a shell round it, then a spray out
			_spray(parent, centre, n, 0.45, Vector3.UP, 180.0, Vector2(0.0, 0.5), Vector3.ZERO, 0.2, E.spark, -radius * 3.0, radius * 0.9)
			_spray(parent, centre, int(n / 2.0), 0.8, Vector3.UP, 90.0, Vector2(5.0, 11.0), Vector3(0, -2.0, 0), 0.14, E.hot)
		"arc":
			_spray(parent, centre, n, 0.35, Vector3.UP, 85.0, Vector2(9.0, 20.0), Vector3(0, -14.0, 0), 0.07, E.spark)
			for i in (8 if big else 5):
				var a := TAU * (float(i) + randf() * 0.6) / float(8 if big else 5)
				var end := ground + Vector3(cos(a), 0.0, sin(a)) * radius * randf_range(0.7, 1.1) + Vector3(0, 0.1, 0)
				_lightning(parent, centre, end, col, hot, 0.22 + randf() * 0.1, 0.35)
		"frost":
			_spray(parent, centre, n, 0.9, Vector3.UP, 70.0, Vector2(3.0, 8.0), Vector3(0, -9.8, 0), 0.1, E.spark)
			_crystals(parent, ground, radius * (0.85 if big else 0.6), 22 if big else 10, col, hot)
	# the element's light, gone with the flash
	var fl := OmniLight3D.new()
	fl.light_color = col.lerp(hot, 0.3)
	fl.omni_range = radius * 2.6
	fl.light_energy = 12.0 if big else 7.0
	parent.add_child(fl)
	fl.global_position = centre
	fl.create_tween().tween_property(fl, "light_energy", 0.0, 0.55).set_ease(Tween.EASE_OUT)
	_free_later(fl, 0.65)

## a lightning bolt from `a` to `b`: a jagged line of bright segments (a cross of two ribbons each, so it reads from any
## side) re-drawn every flicker with new kinks for `life` seconds; `jag` is how far it kinks as a share of its length
static func _lightning(parent: Node3D, a: Vector3, b: Vector3, col: Color, hot: Color, life: float, jag: float) -> void:
	var im := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _add(Color(hot.r, hot.g, hot.b, 1.0))
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = Vector3.ZERO
	mi.top_level = true
	var draw := func(_v: float) -> void:
		im.clear_surfaces()
		var len := a.distance_to(b)
		var segs := clampi(int(len / 0.45), 4, 18)
		var dirv := (b - a).normalized()
		var side := dirv.cross(Vector3.UP)
		if side.length() < 0.1:
			side = dirv.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(dirv).normalized()
		var pts: Array[Vector3] = [a]
		for i in range(1, segs):
			var t := float(i) / segs
			var off := (side * randf_range(-1.0, 1.0) + up * randf_range(-1.0, 1.0)) * len * jag * 0.18 * sin(t * PI)
			pts.append(a.lerp(b, t) + off)
		pts.append(b)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in pts.size() - 1:
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			for w: Array in [[side, 0.035, hot], [up, 0.035, hot], [side, 0.12, Color(col.r, col.g, col.b, 0.35)], [up, 0.12, Color(col.r, col.g, col.b, 0.35)]]:
				var o: Vector3 = (w[0] as Vector3) * float(w[1])
				im.surface_set_color(w[2])
				for v in [p0 - o, p0 + o, p1 + o, p0 - o, p1 + o, p1 - o]:
					im.surface_add_vertex(v)
		im.surface_end()
	draw.call(0.0)
	var tw := mi.create_tween()
	var flickers := 4
	for i in flickers:
		tw.tween_interval(life / flickers)
		tw.tween_callback(func() -> void: draw.call(0.0))
	tw.tween_callback(mi.queue_free)

## frost: ice crystals jutting out of the ground round `at`, pointed prisms leaning outward, grown in a blink, held, broken
static func _crystals(parent: Node3D, at: Vector3, radius: float, n: int, col: Color, hot: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.86, 1.0, 0.55)
	mat.emission_enabled = true
	mat.emission = col.lerp(hot, 0.4)
	mat.emission_energy_multiplier = 1.4
	mat.roughness = 0.08
	mat.metallic_specular = 1.0
	mat.rim_enabled = true
	mat.rim = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in n:
		var a := TAU * (float(i) + randf() * 0.7) / float(n)
		var d := radius * sqrt(randf_range(0.15, 1.0))
		var h := randf_range(0.8, 2.2) * (1.0 - 0.4 * d / maxf(radius, 0.01)) * clampf(radius * 0.4, 0.7, 2.6)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = h * 0.2
		cm.height = h
		cm.radial_segments = 5
		cm.rings = 1
		var sh := MeshInstance3D.new()
		sh.mesh = cm
		sh.material_override = mat
		parent.add_child(sh)
		var out := Vector3(cos(a), 0, sin(a))
		sh.global_position = at + out * d
		sh.look_at(sh.global_position + out, Vector3.UP)
		sh.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(-55.0, -25.0)))
		sh.translate_object_local(Vector3(0, h * 0.4, 0))
		sh.scale = Vector3(1, 0.05, 1)
		var tw := sh.create_tween()
		tw.tween_interval(randf() * 0.06)
		tw.tween_property(sh, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.9 + randf() * 0.4)
		tw.tween_property(sh, "scale", Vector3(0.2, 0.2, 0.2), 0.18).set_ease(Tween.EASE_IN)
		tw.tween_callback(sh.queue_free)

## a thrown ability: arc — a bolt of lightning to the target and a crackle on it; solar / void / frost — a glowing round
## of the element's colour with a trail flying from `a` to `b` at 70 m/s, bursting small on arrival
static func bolt(parent: Node3D, a: Vector3, b: Vector3, col: Color) -> void:
	var el := element_of(col)
	var E: Dictionary = ELEMENTS[el]
	if el == "arc":
		_lightning(parent, a, b, E.col, E.hot, 0.2, 0.5)
		_spray(parent, b, 18, 0.3, Vector3.UP, 90.0, Vector2(4.0, 10.0), Vector3(0, -12.0, 0), 0.06, E.spark)
		return
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	head.mesh = sm
	head.material_override = _add(Color(E.hot.r, E.hot.g, E.hot.b, 1.0))
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(head)
	head.global_position = a
	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.7)
	halo.mesh = qm
	var hm := _add(Color(E.col.r, E.col.g, E.col.b, 0.8))
	hm.albedo_texture = _soft()
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.material_override = hm
	head.add_child(halo)
	# the trail: particles left where it has been
	var tr := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3.ZERO
	pm.spread = 180.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.3
	pm.color = E.col
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	tr.process_material = pm
	var tq := QuadMesh.new()
	tq.size = Vector2(0.22, 0.22)
	tr.draw_pass_1 = tq
	tr.material_override = _dot_mat(E.col)
	tr.amount = 40
	tr.lifetime = 0.25
	tr.local_coords = false
	head.add_child(tr)
	tr.emitting = true
	var secs := clampf(a.distance_to(b) / 70.0, 0.04, 0.5)
	var tw := head.create_tween()
	tw.tween_property(head, "global_position", b, secs)
	tw.tween_callback(func() -> void:
		if is_instance_valid(parent):
			_elemental(parent, b, 1.4, el, false)
		head.queue_free())

## the screen's impact frame for a super: white then the element for a frame each, radial speed lines from the centre
## for a quarter second, a jagged impact star that pops and goes
static func _impact_frame(ui: Control, col: Color, col2: Color) -> void:
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_interval(0.03)
	tw.tween_property(flash, "color", Color(col.r, col.g, col.b, 0.5), 0.03)
	tw.tween_property(flash, "color", Color(col2.r, col2.g, col2.b, 0.0), 0.16)
	tw.tween_callback(flash.queue_free)
	var lines := SpeedLines.new()
	lines.col = col
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(lines)
	lines.create_tween().tween_property(lines, "k", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_free_later(lines, 0.3)
	var star := ImpactStar.new()
	star.col = col
	star.col2 = col2
	star.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(star)
	star.create_tween().tween_property(star, "k", 1.0, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_free_later(star, 0.24)

## a hit-stop: the world at `scale` speed for `secs` of real time (anime's frozen hit), then back
static func hit_stop(n: Node, secs: float, scale: float) -> void:
	var tree := n.get_tree()
	if tree == null or Engine.time_scale < 1.0:
		return
	Engine.time_scale = scale
	tree.create_timer(secs, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

# ---------------------------------------------------------------------------------------------- the dash
## the dash: three afterimages of the body left behind along the way (the rig's meshes in the element's rim shader,
## each fading over a third of a second), a streak, a short speed-line burst
static func dash(parent: Node3D, rig: Node3D, dir: Vector3, col: Color, ui: Control) -> void:
	# three afterimages, each left where the body is as it goes (the chase camera follows the body, so one left at
	# the start would sit in the camera's face; spaced over the dash they trail across the frame)
	for i in 3:
		var tree := parent.get_tree()
		if i == 0 or tree == null:
			_ghost(parent, rig, col)
		else:
			tree.create_timer(0.06 * i).timeout.connect(func(): if is_instance_valid(rig) and is_instance_valid(parent): _ghost(parent, rig, col))
	# the streak: a stretched quad along the dash, additive, gone in a quarter second
	var streak := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 5.0)
	streak.mesh = qm
	var sm := _add(Color(col.r, col.g, col.b, 0.7))
	streak.material_override = sm
	parent.add_child(streak)
	streak.global_position = rig.global_position + Vector3(0, 1.0, 0) - dir * 2.0
	streak.look_at(streak.global_position + dir, Vector3.UP)
	streak.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var tw2 := streak.create_tween()
	tw2.tween_property(streak, "global_position", streak.global_position + dir * 4.0, 0.22)
	tw2.parallel().tween_property(sm, "albedo_color:a", 0.0, 0.22)
	tw2.tween_callback(streak.queue_free)
	if ui:
		var lines := SpeedLines.new()
		lines.col = col
		lines.k = 0.4
		lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(lines)
		lines.create_tween().tween_property(lines, "k", 1.0, 0.22)
		_free_later(lines, 0.24)

## one afterimage: the body's meshes in this frame's pose, in the element's rim, fading over half a second
static func _ghost(parent: Node3D, rig: Node3D, col: Color) -> void:
	var m := _mat(RIM, { "col": col, "power": 1.2, "width": 1.4 })
	var ghost := _snapshot(rig, m)
	if ghost == null:
		return
	parent.add_child(ghost)
	ghost.global_transform = rig.global_transform
	var tw := ghost.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 1.2, 0.0, 0.5)
	tw.tween_callback(ghost.queue_free)

## a frozen copy of the rig's visible meshes (the skinned pose as it stands this frame, baked by the renderer's
## skeleton: the copy keeps the skeleton binding, so it moves with the rig until it is reparented — it is placed and
## left at once, so the pose is the dash's first frame)
static func _snapshot(rig: Node3D, mat: Material) -> Node3D:
	var root := Node3D.new()
	var any := false
	for ch in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null or mi.has_meta("charge_shell") or mi.has_meta("ghost"):
			continue
		var copy := MeshInstance3D.new()
		# a skinned mesh is baked in this frame's pose (its own local space); a rigid one is used as it is. The bake
		# needs the skin registered with the renderer (a drawn frame): without one (headless) there is no afterimage
		# rather than a rest-pose one
		if mi.skeleton != NodePath("") and mi.get_node_or_null(mi.skeleton) != null:
			var baked: Mesh = mi.bake_mesh_from_current_skeleton_pose()
			if baked == null or baked.get_surface_count() == 0:
				copy.free()
				continue
			copy.mesh = baked
		else:
			copy.mesh = mi.mesh
		copy.set_meta("ghost", true)
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(copy)
		copy.transform = rig.global_transform.affine_inverse() * mi.global_transform
		any = true
	if not any:
		root.free()
		return null
	return root

# ---------------------------------------------------------------------------------------------- screen pieces
class SpeedLines extends Control:
	var col := Color(0.4, 0.9, 1.0)
	var k := 0.0:
		set(v):
			k = v
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var n := 44
		var r_out := size.length() * 0.6
		for i in n:
			var a := TAU * (float(i) + 0.37 * sin(float(i) * 3.1)) / n
			var inner := r_out * (0.18 + 0.5 * k + 0.08 * sin(float(i) * 7.0))
			var outer := r_out * (0.6 + 0.4 * k)
			var w := 3.0 * (1.0 - k) + 0.5
			draw_line(c + Vector2(cos(a), sin(a)) * inner, c + Vector2(cos(a), sin(a)) * outer, Color(col.r, col.g, col.b, (1.0 - k) * 0.85), w)

class ImpactStar extends Control:
	var col := Color(0.4, 0.9, 1.0)
	var col2 := Color(0.8, 0.4, 1.0)
	var k := 0.0:
		set(v):
			k = v
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * (0.08 + 0.3 * k)
		var pts := PackedVector2Array()
		for i in 16:
			var a := TAU * i / 16.0 - PI * 0.5
			var rr := r if i % 2 == 0 else r * (0.38 + 0.1 * sin(float(i) * 5.0))
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		var a_out := (1.0 - k)
		draw_colored_polygon(pts, Color(1, 1, 1, a_out * 0.9))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col.r, col.g, col.b, a_out), 4.0)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col2.r, col2.g, col2.b, a_out * 0.7), 9.0)

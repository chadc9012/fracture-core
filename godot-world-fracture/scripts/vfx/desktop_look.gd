extends Node
const Settings := preload("res://scripts/front/settings_store.gd")
## The current-generation look on a computer (owner, Dec 6 15:43: "your still making my game look like something from
## the 90s early 2000s ... give clean updated best quality now re do everything lighting" -> "fix the game with the best
## graphics now"). The game draws with Godot's desktop renderer (Forward+) on PC / Mac (project.godot; phones keep the
## mobile renderer and are left exactly as they were). On Forward+, every scene that comes into the tree is lit the way
## current games are, without each scene having to ask:
##   * screen-space reflections (wet streets, glass, polished floors mirror what's around them), ambient occlusion and
##     screen-space indirect light (bounce) in the corners and under things
##   * light distance + height fog, and on a real graphics card a thin volumetric fog the sun shafts through (none on an
##     Intel Mac, and no SDFGI anywhere: the owner's plan, Dec 6 16:47 — they stall its GPU)
##   * each scene's own tone grade kept (ACES where it had none), a little bloom, filtered sun shadows in four cascades
## A scene opts out with set_meta("keep_look", true) on its Environment. Autoload (project.godot: DesktopLook).

## for tests: how many environments and suns were brought up
var envs := 0
var suns := 0
var fills := 0
var lights := 0
var _lod: Node

## integrated graphics (Intel): the lighter set
static func integrated() -> bool:
	return RenderingServer.get_video_adapter_vendor().to_lower().contains("intel") or RenderingServer.get_video_adapter_name().to_lower().contains("intel")

static func active() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus" or compat()

## the Compatibility renderer on a computer (the Intel MacBook: project.godot since Dec 25). It has no SSR / SSAO / SSIL /
## SDFGI / volumetric fog / FSR 2, so only what it can draw is applied (owner's Dec 29 steps): glow with a high threshold, a
## contrast/saturation grade, four-cascade blended sun shadows out to 250-400 m, shadows only on hero lights with a distance fade
static func compat() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility" and not OS.has_feature("web")

## the owner's light rule (Dec 29): a streetlight or lamp a block away is not worth a shadow map. Only hero lights (vehicle
## headlights = spots with real energy, or a node marked `hero_light`) keep shadows; every light fades out at 40 m (+15 m)
## so the GPU stops evaluating it blocks away. Returns { "shadow": bool, "fade_begin": float, "fade_length": float, "fade_shadow": float }
static func light_plan(is_spot: bool, energy: float, hero_meta: bool) -> Dictionary:
	var hero := hero_meta or (is_spot and energy >= 1.5)
	return { "shadow": hero, "fade_begin": 40.0, "fade_length": 15.0, "fade_shadow": 25.0 if hero else 0.0 }

func _upgrade_light(l: Light3D) -> void:
	if not is_instance_valid(l) or l.has_meta("keep_look") or l.has_meta("light_planned"):
		return
	l.set_meta("light_planned", true)
	var plan := light_plan(l is SpotLight3D, l.light_energy, l.has_meta("hero_light"))
	l.shadow_enabled = bool(plan.shadow) and l.shadow_enabled
	if bool(plan.shadow) and _lod != null:
		_lod.register(l)             # hero lights: the manager keeps a shadow on only the nearest few
	l.distance_fade_enabled = true
	l.distance_fade_begin = float(plan.fade_begin)
	l.distance_fade_length = float(plan.fade_length)
	if bool(plan.shadow):
		l.distance_fade_shadow = float(plan.fade_shadow)
	lights += 1

func _ready() -> void:
	if not active():
		return
	if integrated() and not compat():
		_light_viewport(get_tree().root)
	_lod = load("res://scripts/vfx/light_lod.gd").new()
	_lod.name = "LightLod"
	add_child(_lod)
	get_tree().node_added.connect(_on_node)
	_walk(get_tree().root)

func _walk(n: Node) -> void:
	_on_node(n)
	for c in n.get_children():
		_walk(c)

func _on_node(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		_upgrade_light.call_deferred(n)
	elif n is SubViewport and integrated() and not compat():
		# after its host has set it up (Data.tune_viewport / Phone.fit_viewport run right after creating it)
		get_tree().process_frame.connect(_light_viewport.bind(n), CONNECT_ONE_SHOT)
	elif n is WorldEnvironment:
		# scenes often set the environment right after adding the node: look the next frame
		_upgrade_we.call_deferred(n)
	elif n is Camera3D:
		_upgrade_cam.call_deferred(n)
	elif n is DirectionalLight3D:
		_upgrade_sun.call_deferred(n)

func _upgrade_we(we: WorldEnvironment) -> void:
	if is_instance_valid(we) and we.environment:
		upgrade(we.environment)

func _upgrade_cam(cam: Camera3D) -> void:
	if is_instance_valid(cam) and cam.environment:
		upgrade(cam.environment)

func _upgrade_sun(sun: DirectionalLight3D) -> void:
	if not is_instance_valid(sun) or sun.has_meta("keep_look"):
		return
	sun.shadow_enabled = true
	if compat():
		# Compatibility: each scene keeps its own key light; only the shadow quality is set (owner, Dec 29)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = clampf(sun.directional_shadow_max_distance, 250.0 if integrated() else 400.0, 400.0)
		sun.directional_shadow_blend_splits = true
		sun.shadow_bias = maxf(sun.shadow_bias, 0.04)
		sun.shadow_normal_bias = maxf(sun.shadow_normal_bias, 1.5)
		suns += 1
		return
	# the owner's lighting steps (Dec 6 16:48): a daytime key light off-axis at 30-45 degrees elevation, energy 1.2-2.2,
	# and a soft fill from the opposite side so the shadow side and silhouettes separate (a moon is left as it is)
	var day := sun.light_energy >= 0.6
	if day:
		sun.rotation_degrees.x = clampf(sun.rotation_degrees.x, -45.0, -30.0)
		sun.light_energy = clampf(sun.light_energy, 1.2, 2.2)
		if OS.get_environment("DL_NOFILL") == "":   # look-dev: DL_NOFILL=1 / DL_NOSSIL=1 to compare without them
			_fill(sun)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = clampf(sun.directional_shadow_max_distance, 120.0, 200.0)
	# filtered (PCF) edges, not the angular-size (PCSS) penumbra: on the Mac GPU that striped every car's and rail's
	# shadow (Mac shots, Dec 6)
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 1.5
	sun.shadow_bias = maxf(sun.shadow_bias, 0.04)
	sun.shadow_normal_bias = maxf(sun.shadow_normal_bias, 1.5)
	suns += 1

## a shadowless fill light from the far side of the sun, a quarter of its strength, a little cooler (sky light)
func _fill(sun: DirectionalLight3D) -> void:
	var p := sun.get_parent()
	if p == null or p.has_node("DesktopFill"):
		return
	var f := DirectionalLight3D.new()
	f.name = "DesktopFill"
	f.set_meta("keep_look", true)
	f.shadow_enabled = false
	f.light_energy = sun.light_energy * 0.25
	f.light_color = sun.light_color.lerp(Color(0.7, 0.8, 1.0), 0.6)
	f.light_specular = 0.2
	f.rotation_degrees = Vector3(-20.0, sun.rotation_degrees.y + 180.0, 0.0)
	p.add_child(f)
	fills += 1

## an Intel GPU (the owner's Iris Plus) lost its device drawing the city at full 1080p with 4x MSAA (Mac shots, Dec 6;
## 720p was fine): TAA instead of MSAA, and the 3D at 70 % upscaled with FSR 2 — the console way of holding the frame
## rate; the HUD stays sharp
func _light_viewport(vp: Viewport) -> void:
	if not is_instance_valid(vp):
		return
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.use_taa = false   # FSR 2 does its own temporal anti-aliasing
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	vp.scaling_3d_scale = 0.7
	(load("res://scripts/phone.gd") as GDScript).apply_res(vp)     # unless the owner asked for a resolution floor (front/res_rules.gd)
	light_viewports += 1

var light_viewports := 0

## Compatibility: glow only on what is truly bright, a touch of contrast and saturation — each scene's own grade kept
func _upgrade_env_compat(env: Environment) -> void:
	var night := env.ambient_light_energy > 1.2 or (env.background_mode == Environment.BG_COLOR and env.background_color.get_luminance() < 0.1)
	if not env.glow_enabled:
		env.glow_enabled = true
		env.glow_normalized = true
		env.glow_intensity = 0.5 if night else 0.4
		env.glow_strength = 0.8
		env.glow_bloom = 0.0
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE if night else Environment.GLOW_BLEND_MODE_SOFTLIGHT
		env.glow_hdr_threshold = 1.2
	if not env.adjustment_enabled:
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.10
		env.adjustment_saturation = 1.05

## bring one Environment up to the current-generation look (idempotent: a second call changes nothing)
func upgrade(env: Environment) -> void:
	if env.has_meta("keep_look") or env.has_meta("desktop_look"):
		return
	env.set_meta("desktop_look", true)
	if compat():
		_upgrade_env_compat(env)
		envs += 1
		return
	var night := env.ambient_light_energy > 1.2 or (env.background_mode == Environment.BG_COLOR and env.background_color.get_luminance() < 0.1)
	# the owner's plan (Dec 6 16:47): no heavy real-time GI, and no volumetric fog on an Intel Mac — they stall its GPU.
	# On a real graphics card the air itself is lit (owner, Dec 25: "Volumetric Fog / Volumetric light"): a thin
	# volumetric fog the sun shines through, shafts behind trees and buildings, lamps glowing in it at night
	# SDFGI only on ULTRA with a real graphics card (owner, Jan 1; his Dec 6 rule: never on the Intel Mac)
	env.sdfgi_enabled = Settings.ultra() and not integrated()
	if env.sdfgi_enabled:
		env.sdfgi_use_occlusion = true
		env.sdfgi_cascades = 4
	env.volumetric_fog_enabled = not integrated()
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.006 if night else 0.0035
		env.volumetric_fog_albedo = Color(0.9, 0.92, 0.95)
		env.volumetric_fog_anisotropy = 0.6          # light scattered forward: the shafts read looking toward the sun
		env.volumetric_fog_length = 120.0
		env.volumetric_fog_detail_spread = 2.0
		env.volumetric_fog_ambient_inject = 0.15
		env.volumetric_fog_sky_affect = 0.15
		env.volumetric_fog_temporal_reprojection_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.8
	env.ssao_power = 1.5
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.9
	if OS.get_environment("DL_NOSSIL") != "":
		env.ssil_enabled = false
	if integrated():
		# an Intel GPU (the owner's MacBook Pro) lost its device in the city street with SSIL + SSR on top of 4.6M
		# triangles (Mac shots, Dec 6): ambient occlusion only there
		env.ssil_enabled = false
		env.ssr_enabled = false
	if env.fog_enabled:
		env.fog_density = minf(env.fog_density, 0.0025 if night else 0.0012)
		env.fog_height_density = maxf(env.fog_height_density, 0.02)
	# the image: each scene keeps its own grade — the exposure, white point and glow it was tuned to (and the phones show).
	# Forcing exposure 0.95-1.1 and white 6 on top (Dec 6) washed every computer frame out flat and pale next to the phone
	# (Dec 25 side-by-side in Eldergrove: exposure 0.78 / white 1.0 tuned, 0.95 / 6.0 forced); only a scene with no
	# tone mapping at all is brought to ACES
	if env.tonemap_mode == Environment.TONE_MAPPER_LINEAR:
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = clampf(env.tonemap_exposure, 0.95, 1.1)
		env.tonemap_white = 6.0
	if not env.glow_enabled:
		env.glow_enabled = true
		# glow only on what is truly bright (signs, lamps), never a wash over the whole frame
		env.glow_intensity = 0.55 if night else 0.3
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.4 if night else 1.2
	if not env.adjustment_enabled:
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.08
	envs += 1

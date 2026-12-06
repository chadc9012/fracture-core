extends Node
## The current-generation look on a computer (owner, Dec 6 15:43: "your still making my game look like something from
## the 90s early 2000s ... give clean updated best quality now re do everything lighting" -> "fix the game with the best
## graphics now"). The game draws with Godot's desktop renderer (Forward+) on PC / Mac (project.godot; phones keep the
## mobile renderer and are left exactly as they were). On Forward+, every scene that comes into the tree is lit the way
## current games are, without each scene having to ask:
##   * global illumination: SDFGI, light bouncing off the ground and the walls into the shade (the flat, unlit-looking
##     shadows were the biggest "old game" tell)
##   * screen-space reflections (wet streets, glass, polished floors mirror what's around them), ambient occlusion and
##     screen-space indirect light in the corners and under things
##   * volumetric fog that the sun and lamps shine through (light shafts, lamp halos), from the scene's own fog colour
##   * ACES tone mapping, a little bloom, soft filtered sun shadows over a long range in four cascades
## A scene opts out with set_meta("keep_look", true) on its Environment. Autoload (project.godot: DesktopLook).

## for tests: how many environments and suns were brought up
var envs := 0
var suns := 0

static func active() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

func _ready() -> void:
	if not active():
		return
	get_tree().node_added.connect(_on_node)
	_walk(get_tree().root)

func _walk(n: Node) -> void:
	_on_node(n)
	for c in n.get_children():
		_walk(c)

func _on_node(n: Node) -> void:
	if n is WorldEnvironment:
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
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = maxf(sun.directional_shadow_max_distance, 260.0)
	# filtered (PCF) edges, not the angular-size (PCSS) penumbra: on the Mac GPU that striped every car's and rail's
	# shadow (Mac shots, Dec 6)
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 1.5
	sun.shadow_bias = maxf(sun.shadow_bias, 0.04)
	sun.shadow_normal_bias = maxf(sun.shadow_normal_bias, 1.5)
	sun.light_volumetric_fog_energy = 1.4
	suns += 1

## bring one Environment up to the current-generation look (idempotent: a second call changes nothing)
func upgrade(env: Environment) -> void:
	if env.has_meta("keep_look") or env.has_meta("desktop_look"):
		return
	env.set_meta("desktop_look", true)
	var night := env.ambient_light_energy > 1.2 or (env.background_mode == Environment.BG_COLOR and env.background_color.get_luminance() < 0.1)
	# bounce light
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_bounce_feedback = 0.5
	env.sdfgi_energy = 1.0
	# reflections and contact shading
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 3.0
	env.ssr_depth_tolerance = 0.3
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssil_enabled = true
	env.ssil_radius = 5.0
	env.ssil_intensity = 1.0
	# the air: volumetric fog in the scene's own fog colour, lit by the sun and the lamps; the distance fog thinned to
	# match so the horizon still fades
	env.volumetric_fog_enabled = true
	env.volumetric_fog_albedo = env.fog_light_color if env.fog_enabled else Color(0.82, 0.86, 0.92)
	# thin: a clear day reads crisp to the skyline (Mac shots, Dec 6: a denser fog turned the city into beige soup)
	env.volumetric_fog_density = clampf(env.fog_density * 0.6, 0.0006, 0.006 if night else 0.0025) if env.fog_enabled else (0.004 if night else 0.0008)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 260.0
	env.volumetric_fog_gi_inject = 1.0
	if env.fog_enabled:
		env.fog_density *= 0.35
	# the image
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = maxf(env.tonemap_exposure, 1.0)
	env.tonemap_white = 6.0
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

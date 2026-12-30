extends SceneTree
## the owner's Dec 29 graphics steps on the Compatibility renderer (vfx/desktop_look.gd). "compat look: N failed"
const DL := preload("res://scripts/vfx/desktop_look.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	var dl: Node = DL.new()
	root.add_child(dl)
	# glow + grade, on an environment with none
	var env := Environment.new()
	dl._upgrade_env_compat(env)
	ok(env.glow_enabled and env.glow_normalized and absf(env.glow_intensity - 0.4) < 0.001 and absf(env.glow_strength - 0.8) < 0.001, "glow: normalized, intensity 0.4, strength 0.8")
	ok(env.glow_blend_mode == Environment.GLOW_BLEND_MODE_SOFTLIGHT and absf(env.glow_hdr_threshold - 1.2) < 0.001, "day glow blends soft light, threshold 1.2")
	ok(env.adjustment_enabled and absf(env.adjustment_contrast - 1.10) < 0.001 and absf(env.adjustment_saturation - 1.05) < 0.001, "contrast 1.10, saturation 1.05")
	var night := Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = Color(0.01, 0.01, 0.03)
	dl._upgrade_env_compat(night)
	ok(night.glow_blend_mode == Environment.GLOW_BLEND_MODE_ADDITIVE and night.glow_intensity <= 0.5, "night glow is additive, intensity <= 0.5")
	var tuned := Environment.new()
	tuned.glow_enabled = true
	tuned.glow_intensity = 0.9
	tuned.adjustment_enabled = true
	tuned.adjustment_contrast = 1.3
	dl._upgrade_env_compat(tuned)
	ok(absf(tuned.glow_intensity - 0.9) < 0.001 and absf(tuned.adjustment_contrast - 1.3) < 0.001, "a scene's own grade is kept")
	# the light rule
	var minor: Dictionary = DL.light_plan(false, 3.0, false)
	var head: Dictionary = DL.light_plan(true, 4.0, false)
	var dim_spot: Dictionary = DL.light_plan(true, 0.5, false)
	ok(not minor.shadow and head.shadow and not dim_spot.shadow, "shadows only on hero lights (headlight spots / marked)")
	ok(DL.light_plan(false, 1.0, true).shadow, "a node marked hero_light keeps its shadow")
	ok(minor.fade_begin == 40.0 and minor.fade_length == 15.0, "every light fades at 40 m + 15 m")
	var lamp := OmniLight3D.new()
	lamp.shadow_enabled = true
	root.add_child(lamp)
	dl._upgrade_light(lamp)
	ok(not lamp.shadow_enabled and lamp.distance_fade_enabled and lamp.distance_fade_begin == 40.0 and lamp.distance_fade_length == 15.0, "a streetlamp loses its shadow and gets the distance fade")
	var hl := SpotLight3D.new()
	hl.light_energy = 4.0
	hl.shadow_enabled = true
	root.add_child(hl)
	dl._upgrade_light(hl)
	ok(hl.shadow_enabled and hl.distance_fade_shadow == 25.0, "a headlight keeps its shadow, fading at 25 m")
	# the sun
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	var was_integrated := DL.integrated()
	dl.call("_upgrade_sun", sun)
	if DL.compat():
		ok(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and sun.directional_shadow_blend_splits and sun.directional_shadow_max_distance >= 250.0, "sun: 4 splits, blended, 250+ m")
	else:
		print("(sun check skipped: this run is not on the Compatibility renderer, was_integrated=%s)" % was_integrated)
	ok(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling", false) == true, "occlusion culling is on in Project Settings")
	ok(ProjectSettings.get_setting("shader_globals/wetness", null) != null, "the global `wetness` exists for the layering shader")
	print("compat look: %d failed" % failed)
	quit(failed)

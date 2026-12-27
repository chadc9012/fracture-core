extends RefCounted
## The phone budget in one place (owner, Nov 8: "upgrade game … to fit android"). Every 3D view calls `fit_viewport` on
## its SubViewport and `fit_sun` on its key light instead of setting MSAA and shadows itself, so the S22 Ultra gets one
## consistent trade: 2× MSAA + FXAA, the 3D scene rendered at 80 % of the screen and upscaled, 2048 px shadow maps with
## hard filtering and a shorter shadow distance; a desktop keeps 4× MSAA, full scale and soft shadows.

static func on_phone() -> bool:
	return OS.has_feature("mobile") or OS.get_name() in ["Android", "iOS"]

const Settings := preload("res://scripts/front/settings_store.gd")
const ResRules := preload("res://scripts/front/res_rules.gd")

## the graphics tier in force: the player's setting, or by device (settings_store.gd)
static func tier() -> String:
	return Settings.tier()

## the crowd / traffic budget as a share of the desktop count (civilians, traffic cars, wildlife)
static func crowd() -> float:
	match tier():
		"low":
			return 0.45
		"medium":
			return 0.7
	return 1.0

## how far small dressing (lamps, planters, bollards, banners) stays drawn
static func dressing_range() -> float:
	match tier():
		"low":
			return 60.0
		"medium":
			return 95.0
	return 140.0

## how far a parked car stays drawn (0 = always; a car is ~20 draws, a phone block parks twenty of them)
static func car_range() -> float:
	match tier():
		"low":
			return 55.0
		"medium":
			return 90.0
	return 0.0

## how far a forest draws the full Meshy tree (~10k triangles) before its leaf cards take over (region_flora.gd
## tree_lods): a dense forest stands a tree every ~3 m, so the ring's area is the near triangle budget
static func tree_detail_range() -> float:
	match tier():
		"low":
			return 9.0
		"medium":
			return 14.0
	return 22.0

## props under this size cast no shadow (a second draw per cascade for a few pixels)
static func shadowless_below() -> float:
	match tier():
		"low":
			return 1e9
		"medium":
			return 4.0
	return 1.5

static func fit_viewport(vp: SubViewport) -> void:
	match tier():
		"low":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			# FSR 1 instead of bilinear (owner, Nov 15: "the city looks pixelated"): the same 0.6 render scale, but the
			# upscale is edge-aware and sharpened, so neon edges and text stop blocking up
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.fsr_sharpness = 0.15
			vp.scaling_3d_scale = 0.65
			vp.positional_shadow_atlas_size = 1024
			vp.mesh_lod_threshold = 8.0
		"medium":
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.fsr_sharpness = 0.2
			vp.scaling_3d_scale = 0.85
			vp.positional_shadow_atlas_size = 2048
			# 4 px simplified meshes until they shattered (owner's phone test, Nov 9): the Meshy city models and the bodies
			# import without LODs now (their faces split into shards when simplified) and the rest keep a gentler threshold
			vp.mesh_lod_threshold = 2.0
		_:
			vp.msaa_3d = Viewport.MSAA_4X
	# how sharply textures are sampled at a slant (the road ahead, a wall seen along its length): 2× blurred them
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_2X if tier() == "low" else (Viewport.ANISOTROPY_8X if tier() == "medium" else Viewport.ANISOTROPY_16X)
	if Settings.full_res():
		# every pixel of the screen, whatever the tier's render scale, and textures a notch sharper
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
		vp.texture_mipmap_bias = -0.35
		vp.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
	apply_res(vp)

## the owner's RENDER RESOLUTION floor (front/res_rules.gd) on top of whatever the tier chose: at least 1080p / 1440p / 4K on the
## 3D image's short side; "auto" changes nothing. Above 1x the engine supersamples (bilinear: FSR cannot draw bigger than the screen).
static func apply_res(vp: Viewport) -> void:
	var sc: float = ResRules.scale(Settings.render_res(), _short_side())
	if sc <= 0.0:
		if vp.scaling_3d_scale > 1.0:        # back to Auto after a supersampling floor: undo it
			vp.scaling_3d_scale = 1.0
		return
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = sc

static func _short_side() -> int:
	var w := DisplayServer.window_get_size()
	if w.x <= 0 or w.y <= 0:                  # no real window (headless): the project's design size
		w = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width", 540)), int(ProjectSettings.get_setting("display/window/size/viewport_height", 1170)))
	return mini(w.x, w.y)

## the model to load for `path`: its 4K version under res://models/hd/ when HD TEXTURES is on and one exists
static func model_path(path: String) -> String:
	if Settings.hd_textures() and path.begins_with("res://models/"):
		var hd := "res://models/hd/" + path.trim_prefix("res://models/")
		if ResourceLoader.exists(hd):
			return hd
	return path

## shadow edges (realism pass, Nov 24): hard-filtered shadows read as cut paper; the tiers above LOW get the soft filter's
## cheapest setting (MEDIUM, the phone default) or its low one (HIGH / ULTRA). Called by main.gd at start and after a
## settings save; project.godot keeps the hard filter as the boot default.
static func apply_global() -> void:
	var q := RenderingServer.SHADOW_QUALITY_HARD
	match tier():
		"medium":
			q = RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW
		"low":
			q = RenderingServer.SHADOW_QUALITY_HARD
		_:
			q = RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(q)
	RenderingServer.positional_soft_shadow_filter_set_quality(q)

static func fit_sun(sun: DirectionalLight3D, phone_distance := 120.0) -> void:
	var t := tier()
	if t == "low":
		sun.shadow_enabled = false
		return
	if t != "medium":
		return
	# one orthogonal cascade to 70 m: every caster is drawn once for the shadow, not twice, and nothing past 70 m is
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, minf(phone_distance, 70.0))
	sun.shadow_blur = 0.8

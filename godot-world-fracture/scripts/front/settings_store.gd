extends RefCounted
## Player settings (user://settings.json), pure: graphics tier, look sensitivity and inversion, volumes. `tier()` resolves
## "auto" to the device (phone → medium); scripts/phone.gd and the views read it. Keep every option here, not in a view.

const PATH := "user://settings.json"
const DEFAULTS := { "graphics": "auto", "sensitivity": 1.0, "invert_look": false, "master": 0.8, "music": 0.7, "sfx": 0.9, "voices": 1.0, "simple_hud": true, "radio": "", "perf_readout": false, "gore": "reduced", "orientation": "auto", "full_res": false, "hd_textures": false, "street_shading": false, "cinematic": true, "first_person": false, "weather": "live", "language": "strong", "aim_assist": "standard", "colorblind": "off", "subtitles": true, "subtitle_size": "normal", "gps_voice": true, "render_res": "auto" }
const TIERS := ["low", "medium", "high"]

static var _cache: Dictionary = {}

static func load_all() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var s := DEFAULTS.duplicate()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			for k in parsed:
				s[k] = parsed[k]
	_cache = s
	return s

static func save(s: Dictionary) -> void:
	_cache = s
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(s))
	load("res://scripts/phone.gd").apply_global()   # a new graphics tier changes the shadow filter at once (load: phone.gd preloads this file)

static func get_value(key: String) -> Variant:
	return load_all().get(key, DEFAULTS.get(key))

static func set_value(key: String, v: Variant) -> void:
	var s := load_all()
	s[key] = v
	save(s)
	if key == "graphics":
		apply_renderer()

## ULTRA (owner, Jan 1: "volumetric … global illumination, screen space reflection … ambient occlusion"; asked: a quality
## setting for both): the Compatibility renderer stays the computers' default (his Dec 25 pick for the Intel Mac); ULTRA
## switches a computer to Forward+, where desktop_look.gd turns on SSR, SSAO, SSIL, volumetric fog and — on a real
## graphics card — SDFGI. Godot reads the renderer at start, so it is written to RENDERER_OVERRIDE (project.godot
## application/config/project_settings_override) and takes effect at the next launch. Phones and the web never change.
const RENDERER_OVERRIDE := "user://graphics_override.cfg"
static func ultra() -> bool:
	return String(get_value("graphics")) == "ultra"

static func apply_renderer() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web"):
		return
	if ultra():
		var f := FileAccess.open(RENDERER_OVERRIDE, FileAccess.WRITE)
		if f:
			f.store_string("[rendering]\n\nrenderer/rendering_method=\"forward_plus\"\n")
	elif FileAccess.file_exists(RENDERER_OVERRIDE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RENDERER_OVERRIDE))

## the renderer the game is drawing with right now, and whether a restart would change it
static func renderer_now() -> String:
	return String(RenderingServer.get_current_rendering_method())

static func restart_needed() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web"):
		return false
	return (renderer_now() == "forward_plus") != ultra()

## the graphics tier in force: the saved one, or by device when "auto"
static func tier() -> String:
	var g := String(get_value("graphics"))
	if g == "ultra":
		return "high"
	if g in TIERS:
		return g
	return "medium" if (OS.has_feature("mobile") or OS.get_name() in ["Android", "iOS"]) else "high"

## FULL RESOLUTION (owner, Nov 23: "push it as far as it will go"): the 3D scene drawn at every pixel of the screen
## instead of the tier's render scale (phones: 85 % upscaled), with sharper texture sampling. Costs frame rate and battery.
## RENDER RESOLUTION floor for the 3D image (res_rules.gd): auto / 1080p / 1440p / 4k
static func render_res() -> String:
	var v := String(get_value("render_res"))
	return v if v in ["auto", "1080p", "1440p", "4k"] else "auto"

static func full_res() -> bool:
	return bool(get_value("full_res"))

## HD TEXTURES: the 4K versions of the models that have them (res://models/hd/…) instead of the 2K ones. Four times the
## graphics memory per model, so it is off unless the player turns it on.
static func hd_textures() -> bool:
	return bool(get_value("hd_textures"))

static func sensitivity() -> float:
	return clampf(float(get_value("sensitivity")), 0.3, 3.0)

static func invert() -> bool:
	return bool(get_value("invert_look"))

## screen orientation: "auto" turns with the phone (and so obeys its rotation lock), "landscape" and "portrait" hold that
## way whatever the lock says (owner's phone test, Nov 9: "it wouldn't let me rotate the screen" — the lock was on)
const ORIENTATIONS := ["auto", "landscape", "portrait"]

static func apply_orientation() -> void:
	var o := String(get_value("orientation"))
	# AUTO turns with the phone even with the rotation lock on: Godot's own "sensor" asks Android for FULL_USER, which
	# obeys the lock, so on Android the activity is asked for FULL_SENSOR (10) directly (owner, Nov 10: "the screen is
	# still locked and won't rotate")
	if o == "auto" and Engine.has_singleton("AndroidRuntime"):
		var rt = Engine.get_singleton("AndroidRuntime")
		var act = rt.getActivity() if rt else null
		if act:
			act.setRequestedOrientation(10)
			return
	var m: DisplayServer.ScreenOrientation = DisplayServer.SCREEN_SENSOR
	if o == "landscape":
		m = DisplayServer.SCREEN_SENSOR_LANDSCAPE
	elif o == "portrait":
		m = DisplayServer.SCREEN_SENSOR_PORTRAIT
	DisplayServer.screen_set_orientation(m)

## the next orientation in AUTO → LANDSCAPE → PORTRAIT, saved and applied; returns it
static func cycle_orientation() -> String:
	var o := String(get_value("orientation"))
	var n: String = ORIENTATIONS[(ORIENTATIONS.find(o) + 1) % ORIENTATIONS.size()]
	set_value("orientation", n)
	apply_orientation()
	return n

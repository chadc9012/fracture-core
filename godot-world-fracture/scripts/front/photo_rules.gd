extends RefCounted
## Photo mode's rules (pure): the looks, the field-of-view limits and the file name. photo_mode.gd is the view.
const LOOKS := [
	{ "id": "natural", "name": "NATURAL", "tint": Color(1, 1, 1), "sat": 1.0, "contrast": 1.0, "grain": 0.0, "vignette": 0.0 },
	{ "id": "vivid", "name": "VIVID", "tint": Color(1.0, 0.98, 0.95), "sat": 1.45, "contrast": 1.12, "grain": 0.0, "vignette": 0.25 },
	{ "id": "noir", "name": "NOIR", "tint": Color(1, 1, 1), "sat": 0.0, "contrast": 1.35, "grain": 0.06, "vignette": 0.55 },
	{ "id": "neon", "name": "NEON NIGHT", "tint": Color(0.82, 0.9, 1.25), "sat": 1.3, "contrast": 1.2, "grain": 0.02, "vignette": 0.4 },
	{ "id": "retro", "name": "90s FILM", "tint": Color(1.12, 1.0, 0.82), "sat": 0.8, "contrast": 1.05, "grain": 0.12, "vignette": 0.5 },
]
const FOV_MIN := 25.0
const FOV_MAX := 100.0

static func look_at(i: int) -> Dictionary:
	return LOOKS[posmod(i, LOOKS.size())]

static func clamp_fov(f: float) -> float:
	return clampf(f, FOV_MIN, FOV_MAX)

## "photo_20261225_203015.png" from a unix time (UTC; the name only has to be unique and sortable)
static func file_name(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "photo_%04d%02d%02d_%02d%02d%02d.png" % [d.year, d.month, d.day, d.hour, d.minute, d.second]

## a second shot in the same second gets _2, _3 ...
static func unique_name(unix: int, taken: Array) -> String:
	var base := file_name(unix)
	if not taken.has(base):
		return base
	var n := 2
	while taken.has(base.replace(".png", "_%d.png" % n)):
		n += 1
	return base.replace(".png", "_%d.png" % n)

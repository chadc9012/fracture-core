extends RefCounted
## ACCESSIBILITY rules (pure; owner's review Dec 25: "no accessibility code"). access.gd is the view that applies them.
##   colour-blind filters: PROTAN / DEUTAN / TRITAN. `simulate` is how that eye sees a colour (Machado 2009, severity 1);
##   `correct` is the daltonize shift: the part of the colour that eye loses is moved into the channels it still sees.
##   subtitles: on/off and a size.
const MODES := ["off", "protan", "deutan", "tritan"]
const SIM := {
	"protan": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
	"deutan": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
	"tritan": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
}
const SHIFT := 1.5   # how much of the lost red-green difference moves into green and blue (0.7 is the textbook value; too weak for protan)
const SUB_SIZES := { "normal": 20, "large": 26, "xlarge": 34 }

static func mode(s: String) -> String:
	return s if MODES.has(s) else "off"

static func simulate(c: Color, m: String) -> Color:
	if not SIM.has(m):
		return c
	var v := Vector3(c.r, c.g, c.b)
	var r: Array = SIM[m]
	return Color(clampf(v.dot(r[0]), 0.0, 1.0), clampf(v.dot(r[1]), 0.0, 1.0), clampf(v.dot(r[2]), 0.0, 1.0), c.a)

static func correct(c: Color, m: String) -> Color:
	if not SIM.has(m):
		return c
	var s := simulate(c, m)
	var e := Vector3(c.r - s.r, c.g - s.g, c.b - s.b)
	return Color(clampf(c.r, 0.0, 1.0), clampf(c.g + SHIFT * e.x + e.y, 0.0, 1.0), clampf(c.b + SHIFT * e.x + e.z, 0.0, 1.0), c.a)

static func sub_size(key: String) -> int:
	return int(SUB_SIZES.get(key, SUB_SIZES.normal))

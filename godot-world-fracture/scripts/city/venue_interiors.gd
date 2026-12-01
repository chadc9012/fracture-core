extends RefCounted
## The rooms of Thalassia's places of entertainment (owner, Dec 1: "making each one where you can walk inside"): the Pearl
## Cinema, the Grand Tidal Theatre, the Royal Palace's throne hall and the Reef Arcade. Each is built into an
## interior_view.gd with its kit (shell, box, cyl, light, sign, spot, people, staff) the way interiors.gd's buildings are, and
## `use` answers ENTER at their spots. Every name is original; nothing here is a casino (owner, Dec 1: "No casino").

const SCREEN_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
// the film on the big screen: slow colour fields with a letterbox; `lit` is 1 during a show, a dim idle loop otherwise
uniform float lit = 0.0;
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 c = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) + uv.x * 0.7 + sin(uv.y * 5.0 + t * 0.8) * 0.25 + t * 0.07));
	float bars = step(0.1, uv.y) * step(uv.y, 0.9);
	float flick = 0.85 + 0.15 * sin(t * 6.0 + uv.x * 9.0);
	ALBEDO = c * bars * flick * mix(0.12, 1.0, lit);
}
"""

const CABINET_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float hue = 0.0;
void fragment() {
	vec2 g = floor(UV * vec2(10.0, 14.0));
	float t = floor(TIME * 3.0 + hue * 10.0);
	float n = fract(sin(dot(g + t * 1.7, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 base = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) + hue));
	ALBEDO = base * (0.35 + 0.9 * step(0.62, n));
}
"""

const VELVET := Color(0.45, 0.07, 0.14)
const GOLD := Color(0.91, 0.72, 0.29)

static func _shader_mat(code: String, params := {}) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

## rows of seats in two blocks either side of a centre aisle: x from the aisle out to `outer`, rows from z0 to z1
static func _seats(v, outer: float, aisle: float, z0: float, z1: float, step: float, fabric: Color) -> int:
	var base = v.mat(fabric, 0.9)
	var back = v.mat(fabric * 0.8, 0.9)
	var n := 0
	var z := z0
	while z >= z1:
		for side in [-1.0, 1.0]:
			var x: float = aisle
			while x <= outer:
				var sx: float = side * x
				v.box(Vector3(0.78, 0.45, 0.8), Vector3(sx, 0.3, z), base, false)
				v.box(Vector3(0.78, 0.75, 0.16), Vector3(sx, 0.8, z - 0.36), back, false)
				n += 1
				x += 0.95
		z -= step
	return n

static func _chandelier(v, at: Vector3, r: float, c: Color) -> void:
	var gold = v.glow(c, 2.2)
	v.cyl(0.05, 2.0, at, v.mat(Color(0.3, 0.25, 0.1), 0.4, 0.8), false)
	for k in 12:
		var a := k * TAU / 12.0
		v.box(Vector3(0.22, 0.4, 0.22), at + Vector3(cos(a) * r, -0.2, sin(a) * r), gold, false)
	v.box(Vector3(r * 2.0, 0.12, 0.12), at + Vector3(0, 0.1, 0), v.mat(GOLD, 0.3, 0.9), false)
	v.box(Vector3(0.12, 0.12, r * 2.0), at + Vector3(0, 0.1, 0), v.mat(GOLD, 0.3, 0.9), false)
	v.light(at + Vector3(0, -0.6, 0), c, 1.4, 16.0)

# --------------------------------------------------------------------------------------------- the Pearl Cinema
## a lobby with the box office and the snack bar, and the screening room: a big screen, eight rows of seats
static func cinema(v) -> void:
	var r := Rect2(-14, -38, 28, 38)
	v.environment(Color(0.55, 0.5, 0.75), 0.55)
	var carpet = v.mat(Color(0.2, 0.06, 0.2), 0.95)
	var wall = v.mat(Color(0.1, 0.09, 0.16), 0.9)
	v.shell(r, 8.0, carpet, wall, v.mat(Color(0.04, 0.04, 0.07), 0.95))
	# the partition between lobby and hall, with an 8 m opening
	v.box(Vector3(10.0, 8.0, 0.3), Vector3(-9.0, 4.0, -10.0), wall)
	v.box(Vector3(10.0, 8.0, 0.3), Vector3(9.0, 4.0, -10.0), wall)
	v.box(Vector3(8.0, 3.2, 0.3), Vector3(0, 6.4, -10.0), wall, false)
	v.sign("PEARL CINEMA", Vector3(0, 6.6, -9.8), 0.0, Color(1.0, 0.8, 0.45), 100)
	v.sign("NOW SHOWING", Vector3(0, 5.6, -9.8), 0.0, Color(0.5, 0.95, 1.0), 48)
	# the lobby: box office on the left, the snack bar on the right, posters, a neon trim
	v.box(Vector3(7.0, 1.1, 1.2), Vector3(-8.5, 0.55, -4.5), v.mat(Color(0.12, 0.1, 0.18), 0.5))
	v.box(Vector3(7.2, 0.06, 1.3), Vector3(-8.5, 1.13, -4.5), v.glow(Color(0.4, 0.9, 1.0), 1.6), false)
	v.sign("BOX OFFICE", Vector3(-8.5, 3.0, -5.2), 0.0, Color(0.5, 0.95, 1.0), 64)
	v.spot("ticket", "BOX OFFICE · TICKET 25 NEX", Vector3(-8.5, 0, -2.9))
	v.box(Vector3(7.0, 1.1, 1.2), Vector3(8.5, 0.55, -4.5), v.mat(Color(0.12, 0.1, 0.18), 0.5))
	v.box(Vector3(2.0, 1.6, 0.9), Vector3(6.2, 1.9, -4.7), v.glass(Color(0.85, 0.9, 1.0, 0.25)), false)
	v.box(Vector3(1.6, 0.9, 0.7), Vector3(6.2, 1.55, -4.7), v.glow(Color(1.0, 0.85, 0.4), 1.4), false)
	v.sign("SNACKS", Vector3(8.5, 3.0, -5.2), 0.0, Color(1.0, 0.8, 0.45), 64)
	v.spot("snack", "SNACK BAR · POPCORN 10 NEX", Vector3(8.5, 0, -2.9))
	var posters := [Color(1.0, 0.25, 0.7), Color(0.3, 0.9, 1.0), Color(1.0, 0.55, 0.2), Color(0.6, 0.4, 1.0)]
	for k in 4:
		var x := -11.0 + k * 7.3
		v.box(Vector3(2.4, 3.2, 0.1), Vector3(x if k < 2 else x + 0.4, 3.2, -0.5 + 0.0), v.glow(posters[k], 1.1), false)
	for sd in [-1.0, 1.0]:
		v.box(Vector3(0.12, 0.12, 9.6), Vector3(sd * 13.8, 0.1, -5.0), v.glow(Color(0.3, 0.9, 1.0), 2.0), false)
	_chandelier(v, Vector3(0, 6.4, -4.5), 1.4, Color(1.0, 0.85, 0.55))
	# the screening room
	var screen_mat := _shader_mat(SCREEN_SHADER, {"lit": 0.0})
	v.data["screen"] = screen_mat
	v.box(Vector3(20.0, 9.0, 0.2), Vector3(0, 4.8, -37.5), screen_mat, false, true)
	v.box(Vector3(21.0, 9.8, 0.1), Vector3(0, 4.8, -37.6), v.mat(Color(0.02, 0.02, 0.03), 0.9), false)
	v.box(Vector3(24.0, 0.4, 3.0), Vector3(0, 0.2, -36.0), v.mat(Color(0.12, 0.05, 0.12), 0.9), false)
	var seats := _seats(v, 10.4, 1.4, -16.0, -33.0, 2.1, VELVET)
	v.data["seats"] = seats
	for k in 6:
		var z := -14.0 - k * 4.0
		for sd in [-1.0, 1.0]:
			v.box(Vector3(0.1, 0.1, 0.1), Vector3(sd * 0.6, 0.05, z), v.glow(Color(1.0, 0.8, 0.4), 3.0), false)
	var wash = v.light(Vector3(0, 6.0, -24.0), Color(0.5, 0.4, 0.9), 0.5, 26.0)
	v.light(Vector3(0, 6.0, -14.0), Color(1.0, 0.85, 0.6), 0.4, 14.0)
	v.spot("seat", "TAKE A SEAT · THE SHOW", Vector3(0, 0, -22.0), 2.2)
	v.people([[Vector3(-4.0, 0, -18.0), PI], [Vector3(5.0, 0, -22.0), PI], [Vector3(-6.0, 0, -26.0), PI], [Vector3(3.0, 0, -29.0), PI],
		[Vector3(-3.0, 0, -4.0), PI * 0.5], [Vector3(2.0, 0, -6.5), PI]], 31)
	var t := [0.0]
	v.animate.append(func(dt: float) -> void:
		t[0] += dt
		var show: float = float(v.data.get("show", 0.0))
		if show > 0.0:
			v.data["show"] = maxf(show - dt, 0.0)
		var lit := clampf(float(v.data.get("show", 0.0)) / 3.0, 0.0, 1.0)
		screen_mat.set_shader_parameter("lit", lit)
		wash.light_color = Color.from_hsv(fmod(t[0] * 0.08, 1.0), 0.5, 1.0)
		wash.light_energy = 0.4 + 1.2 * lit)

# --------------------------------------------------------------------------------------------- the Grand Tidal Theatre
## a foyer with the box office and a bar, and a classic playhouse: a proscenium and curtain, a stage, stalls, two balconies
static func theatre(v) -> void:
	var r := Rect2(-16, -50, 32, 50)
	v.environment(Color(0.75, 0.55, 0.45), 0.55)
	var ivory = v.mat(Color(0.82, 0.76, 0.62), 0.6)
	var gold = v.mat(GOLD, 0.3, 0.9)
	v.shell(r, 15.0, v.mat(Color(0.35, 0.08, 0.12), 0.85), v.mat(Color(0.5, 0.18, 0.18), 0.85), v.mat(Color(0.18, 0.1, 0.1), 0.9))
	# the foyer's partition and its arch
	v.box(Vector3(12.0, 15.0, 0.4), Vector3(-10.0, 7.5, -11.0), ivory)
	v.box(Vector3(12.0, 15.0, 0.4), Vector3(10.0, 7.5, -11.0), ivory)
	v.box(Vector3(8.0, 8.0, 0.4), Vector3(0, 11.0, -11.0), ivory, false)
	v.sign("GRAND TIDAL THEATRE", Vector3(0, 12.4, -10.7), 0.0, Color(1.0, 0.85, 0.45), 90)
	v.box(Vector3(8.4, 0.3, 0.5), Vector3(0, 7.2, -10.9), gold, false)
	# the foyer: box office, the bar, columns, chandeliers
	v.box(Vector3(7.0, 1.2, 1.2), Vector3(-9.0, 0.6, -6.0), v.mat(Color(0.25, 0.1, 0.08), 0.5))
	v.box(Vector3(7.2, 0.08, 1.3), Vector3(-9.0, 1.24, -6.0), gold, false)
	v.sign("BOX OFFICE", Vector3(-9.0, 3.3, -6.6), 0.0, Color(1.0, 0.85, 0.45), 60)
	v.spot("ticket", "BOX OFFICE · SEAT 40 NEX", Vector3(-9.0, 0, -4.4))
	v.box(Vector3(7.0, 1.2, 1.2), Vector3(9.0, 0.6, -6.0), v.mat(Color(0.25, 0.1, 0.08), 0.5))
	v.box(Vector3(7.2, 0.08, 1.3), Vector3(9.0, 1.24, -6.0), gold, false)
	v.sign("INTERVAL BAR", Vector3(9.0, 3.3, -6.6), 0.0, Color(1.0, 0.85, 0.45), 60)
	v.spot("bar", "INTERVAL BAR · A DRINK", Vector3(9.0, 0, -4.4))
	for sd in [-1.0, 1.0]:
		for z in [-3.0, -8.0]:
			v.cyl(0.5, 9.0, Vector3(sd * 4.0, 0, z), ivory)
			v.cyl(0.7, 0.4, Vector3(sd * 4.0, 9.0, z), gold, false)
	_chandelier(v, Vector3(0, 11.0, -5.0), 2.2, Color(1.0, 0.85, 0.55))
	# the auditorium: stage at the far end
	v.box(Vector3(30.0, 1.4, 11.0), Vector3(0, 0.7, -44.0), v.mat(Color(0.3, 0.2, 0.14), 0.5))
	v.box(Vector3(30.0, 0.05, 0.6), Vector3(0, 1.45, -38.4), v.glow(Color(1.0, 0.8, 0.4), 2.0), false)
	# the proscenium: two piers, a header, gilded
	for sd in [-1.0, 1.0]:
		v.box(Vector3(3.0, 14.0, 1.4), Vector3(sd * 10.0, 7.0, -38.0), ivory)
		v.box(Vector3(0.3, 14.0, 1.5), Vector3(sd * 8.4, 7.0, -38.0), gold, false)
	v.box(Vector3(23.0, 3.0, 1.4), Vector3(0, 12.5, -38.0), ivory, false)
	v.box(Vector3(23.0, 0.3, 1.5), Vector3(0, 11.0, -38.0), gold, false)
	v.sign("TIDAL OVERTURE", Vector3(0, 12.6, -37.2), 0.0, Color(1.0, 0.85, 0.45), 70)
	# the backdrop: the sea, lit
	v.box(Vector3(26.0, 12.0, 0.2), Vector3(0, 7.4, -49.5), v.glow(Color(0.1, 0.5, 0.7), 1.0), false)
	# the curtain: closed until the show, then it rises
	var curtain = v.box(Vector3(16.0, 11.0, 0.5), Vector3(0, 6.9, -37.4), v.mat(Color(0.6, 0.06, 0.12), 0.85), false, true)
	v.data["curtain"] = curtain
	v.box(Vector3(16.5, 0.8, 0.7), Vector3(0, 12.2, -37.2), v.mat(Color(0.6, 0.06, 0.12), 0.85), false)
	# stalls
	var seats := _seats(v, 12.0, 1.4, -14.0, -32.0, 2.0, Color(0.55, 0.08, 0.14))
	v.data["seats"] = seats
	# the two balconies: ledges on the side walls with gilded rails, held on columns
	for sd in [-1.0, 1.0]:
		for lvl in 2:
			var y := 4.6 + lvl * 3.4
			v.box(Vector3(4.0, 0.3, 22.0), Vector3(sd * 13.6, y, -24.0), v.mat(Color(0.3, 0.08, 0.1), 0.8), false)
			v.box(Vector3(0.12, 0.9, 22.0), Vector3(sd * 11.7, y + 0.6, -24.0), gold, false)
			for z in [-14.0, -24.0, -34.0]:
				v.box(Vector3(0.5, y, 0.5), Vector3(sd * 11.6, y * 0.5, z), ivory, lvl == 0)
	# lights on the stage and a wash over the house
	var sp1 = v.light(Vector3(-5.0, 9.0, -43.0), Color(1.0, 0.8, 0.5), 1.0, 18.0)
	var sp2 = v.light(Vector3(5.0, 9.0, -43.0), Color(0.5, 0.8, 1.0), 1.0, 18.0)
	_chandelier(v, Vector3(0, 11.5, -24.0), 2.6, Color(1.0, 0.85, 0.55))
	v.light(Vector3(0, 9.0, -30.0), Color(1.0, 0.8, 0.6), 0.7, 22.0)
	v.spot("seat", "TAKE A SEAT · THE SHOW", Vector3(0, 0, -23.0), 2.2)
	# the ensemble on the stage and some of the house
	v.people([[Vector3(-3.0, 1.4, -43.0), 0.0], [Vector3(0.5, 1.4, -42.0), 0.0], [Vector3(3.5, 1.4, -44.0), 0.0],
		[Vector3(-5.0, 0, -18.0), PI], [Vector3(6.0, 0, -22.0), PI], [Vector3(-7.0, 0, -27.0), PI], [Vector3(4.0, 0, -29.0), PI],
		[Vector3(-12.0, 0, -7.0), PI * 0.5], [Vector3(2.0, 0, -7.5), PI]], 37)
	var t := [0.0]
	v.animate.append(func(dt: float) -> void:
		t[0] += dt
		var show: float = float(v.data.get("show", 0.0))
		if show > 0.0:
			v.data["show"] = maxf(show - dt, 0.0)
		var up := 1.0 if float(v.data.get("show", 0.0)) > 1.0 else 0.0
		curtain.position.y = lerpf(curtain.position.y, 6.9 + 11.5 * up, minf(1.0, dt * 1.6))
		sp1.position.x = -5.0 + sin(t[0] * 0.8) * 4.0 * up
		sp2.position.x = 5.0 + cos(t[0] * 0.7) * 4.0 * up
		sp1.light_energy = 1.0 + 1.6 * up
		sp2.light_energy = 1.0 + 1.6 * up)

# --------------------------------------------------------------------------------------------- the Royal Palace
## the throne hall: a long red carpet between two rows of columns to the dais, windows on the sea, banners, the court
static func palace(v) -> void:
	var r := Rect2(-13, -54, 26, 54)
	v.environment(Color(0.8, 0.72, 0.55), 0.6)
	var ivory = v.mat(Color(0.84, 0.8, 0.68), 0.55)
	var gold = v.mat(GOLD, 0.25, 0.9)
	v.shell(r, 17.0, v.mat(Color(0.65, 0.6, 0.5), 0.5, 0.1), v.mat(Color(0.78, 0.72, 0.58), 0.7), v.mat(Color(0.35, 0.28, 0.18), 0.8))
	v.box(Vector3(4.4, 0.05, 46.0), Vector3(0, 0.03, -27.0), v.mat(Color(0.6, 0.06, 0.12), 0.9), false)
	for sd in [-1.0, 1.0]:
		v.box(Vector3(0.18, 0.06, 46.0), Vector3(sd * 2.3, 0.04, -27.0), gold, false)
	# the colonnade, with windows of the sea between the columns
	for k in 7:
		var z := -7.0 - k * 6.5
		for sd in [-1.0, 1.0]:
			v.cyl(0.8, 17.0, Vector3(sd * 6.4, 0, z), ivory)
			v.cyl(1.1, 0.6, Vector3(sd * 6.4, 16.4, z), gold, false)
			v.box(Vector3(0.2, 9.0, 4.0), Vector3(sd * 12.7, 8.8, z - 3.25), v.glow(Color(0.15, 0.6, 0.8), 1.3), false)
			v.box(Vector3(0.3, 9.6, 0.3), Vector3(sd * 12.7, 8.8, z - 1.1), gold, false)
	# banners down the columns
	for k in 7:
		var z := -7.0 - k * 6.5
		for sd in [-1.0, 1.0]:
			v.box(Vector3(0.1, 4.6, 1.3), Vector3(sd * 5.5, 11.0, z), v.mat(Color(0.55, 0.07, 0.12) if k % 2 == 0 else Color(0.1, 0.3, 0.6), 0.8), false)
	# the dais and the throne
	for k in 4:
		v.box(Vector3(14.0 - k * 2.0, 0.4, 7.0 - k * 1.2), Vector3(0, 0.2 + k * 0.4, -49.0 + k * 0.0), v.mat(Color(0.7, 0.66, 0.55), 0.5), false)
	v.box(Vector3(1.8, 1.0, 1.4), Vector3(0, 2.1, -51.0), gold)
	v.box(Vector3(1.8, 3.4, 0.4), Vector3(0, 3.7, -51.8), gold)
	v.box(Vector3(0.5, 0.5, 0.2), Vector3(0, 4.7, -51.5), v.glow(Color(0.3, 0.95, 1.0), 3.0), false)
	v.box(Vector3(10.0, 12.0, 0.2), Vector3(0, 8.0, -53.7), v.glow(Color(0.1, 0.55, 0.75), 1.1), false)
	v.sign("THE ROYAL PALACE", Vector3(0, 14.5, -53.4), 0.0, Color(1.0, 0.85, 0.45), 100)
	v.spot("throne", "THE TIDE THRONE", Vector3(0, 0, -46.0), 2.6)
	v.spot("gallery", "THE GALLERY PLAQUE", Vector3(-10.5, 0, -14.0), 2.2)
	v.box(Vector3(0.2, 1.6, 2.4), Vector3(-12.6, 1.4, -14.0), gold, false)
	# chandeliers down the hall
	for z in [-14.0, -28.0, -42.0]:
		_chandelier(v, Vector3(0, 13.5, z), 2.4, Color(1.0, 0.85, 0.55))
	# the court: guards along the carpet, courtiers near the dais
	var court: Array = []
	for k in 6:
		for sd in [-1.0, 1.0]:
			court.append([Vector3(sd * 3.4, 0, -10.0 - k * 6.0), -sd * PI * 0.5])
	court.append([Vector3(-3.0, 0, -44.0), 0.0])
	court.append([Vector3(3.0, 0, -44.0), 0.0])
	court.append([Vector3(-8.0, 0, -38.0), PI * 0.5])
	court.append([Vector3(8.0, 0, -36.0), -PI * 0.5])
	v.people(court, 41)

# --------------------------------------------------------------------------------------------- the Reef Arcade
## a dark hall of lit cabinets in rows, a claw machine, an air-hockey table and a prize counter
static func arcade(v) -> void:
	var r := Rect2(-12, -26, 24, 26)
	v.environment(Color(0.55, 0.45, 0.8), 1.3, Color(0.02, 0.02, 0.04), true)
	v.shell(r, 5.0, v.mat(Color(0.07, 0.07, 0.12), 0.7, 0.2), v.mat(Color(0.08, 0.08, 0.16), 0.8), v.mat(Color(0.03, 0.03, 0.06), 0.9))
	v.sign("REEF ARCADE", Vector3(0, 4.0, -0.2), PI, Color(1.0, 0.3, 0.8), 80)
	var hues := [0.0, 0.12, 0.3, 0.5, 0.62, 0.78]
	var body = v.mat(Color(0.05, 0.05, 0.1), 0.4, 0.5)
	var n := 0
	for row in 3:
		var z := -7.0 - row * 6.0
		for k in 5:
			var x := -9.0 + k * 4.5
			if absf(x) < 1.0:
				continue
			# two backs-to-back cabinets down each row
			for face in [-1.0, 1.0]:
				var hue: float = hues[(n + k + row) % hues.size()]
				v.box(Vector3(1.0, 2.0, 0.9), Vector3(x, 1.0, z + face * 0.5), body)
				v.box(Vector3(0.8, 0.7, 0.05), Vector3(x, 1.6, z + face * 0.5 + face * 0.46), _shader_mat(CABINET_SHADER, {"hue": hue}), false)
				v.box(Vector3(0.7, 0.1, 0.4), Vector3(x, 1.05, z + face * 0.5 + face * 0.4), v.glow(Color.from_hsv(hue, 0.7, 1.0), 1.8), false)
				n += 1
	v.data["cabinets"] = n
	for sd in [-1.0, 1.0]:
		v.box(Vector3(0.1, 0.1, 24.0), Vector3(sd * 11.8, 0.1, -13.0), v.glow(Color(1.0, 0.3, 0.8) if sd < 0.0 else Color(0.3, 0.9, 1.0), 2.4), false)
	v.box(Vector3(24.0, 0.1, 0.1), Vector3(0, 4.9, -25.8), v.glow(Color(0.3, 0.9, 1.0), 2.4), false)
	# the claw machine: a glass case of prizes
	v.box(Vector3(2.0, 0.9, 2.0), Vector3(-8.0, 0.45, -3.6), body)
	v.box(Vector3(1.9, 1.7, 1.9), Vector3(-8.0, 1.75, -3.6), v.glass(Color(0.7, 0.9, 1.0, 0.25)), false)
	for k in 8:
		v.box(Vector3(0.4, 0.4, 0.4), Vector3(-8.0 + (k % 3 - 1) * 0.5, 1.1 + (k / 3) * 0.12, -3.6 + (k % 2 - 0.5) * 0.7), v.glow(Color.from_hsv(k * 0.13, 0.6, 1.0), 0.9), false)
	v.spot("claw", "CLAW MACHINE · 8 NEX", Vector3(-8.0, 0, -2.2))
	# air hockey
	v.box(Vector3(1.4, 0.8, 3.0), Vector3(8.0, 0.4, -3.8), v.mat(Color(0.1, 0.12, 0.2), 0.4))
	v.box(Vector3(1.2, 0.04, 2.8), Vector3(8.0, 0.82, -3.8), v.glow(Color(0.3, 0.8, 1.0), 1.0), false)
	v.spot("hockey", "AIR HOCKEY · 5 NEX", Vector3(8.0, 0, -2.0))
	# the cabinets' own spot: a cabinet at the end of the first row
	v.spot("play", "ARCADE CABINET · 5 NEX", Vector3(-4.5, 0, -10.2), 2.2)
	# the prize counter at the back
	v.box(Vector3(10.0, 1.1, 1.2), Vector3(0, 0.55, -23.0), body)
	v.box(Vector3(10.0, 2.4, 0.4), Vector3(0, 2.4, -25.5), v.mat(Color(0.1, 0.1, 0.2), 0.6), false)
	for k in 10:
		v.box(Vector3(0.7, 0.7, 0.4), Vector3(-4.5 + k, 2.2 + (k % 2) * 0.8, -25.2), v.glow(Color.from_hsv(k * 0.1, 0.6, 1.0), 1.0), false)
	v.sign("PRIZES", Vector3(0, 4.2, -24.8), 0.0, Color(1.0, 0.85, 0.45), 70)
	v.spot("prizes", "PRIZE COUNTER", Vector3(0, 0, -21.4))
	v.light(Vector3(-6, 4.2, -8), Color(1.0, 0.3, 0.8), 1.4, 12.0)
	v.light(Vector3(6, 4.2, -14), Color(0.3, 0.9, 1.0), 1.4, 12.0)
	v.light(Vector3(0, 4.2, -20), Color(1.0, 0.85, 0.5), 1.2, 12.0)
	v.light(Vector3(-6, 4.2, -18), Color(0.6, 0.4, 1.0), 1.6, 12.0)
	v.light(Vector3(6, 4.2, -5), Color(1.0, 0.4, 0.9), 1.6, 12.0)
	v.people([[Vector3(-1.5, 0, -8.6), 0.0], [Vector3(4.5, 0, -14.4), PI], [Vector3(-3.0, 0, -15.6), 0.0], [Vector3(9.0, 0, -9.0), -PI * 0.5]], 43)

# --------------------------------------------------------------------------------------------- what ENTER does
static func use(v, id: String) -> bool:
	match id:
		"ticket":
			if String(v.kind) == "cinema":
				if float(v.data.get("show", 0.0)) > 3.0:
					v.controls.toast("The next show is already running. Take a seat.")
				elif v.pay(25, "a ticket"):
					v.controls.toast("Ticket stamped — screen one, any seat. The lights go down at your seat.")
					v.data["ticket"] = true
			else:
				if v.pay(40, "a seat"):
					v.controls.toast("Stalls, row D. The Tidal Overture begins when you take your seat.")
					v.data["ticket"] = true
		"snack":
			if v.pay(10, "popcorn"):
				v.controls.toast("Salted popcorn and a tall cup of kelp-lime fizz — 10 Nex.")
		"bar":
			if v.pay(12, "an interval drink"):
				v.controls.toast("A glass of sea-glass cordial — 12 Nex. Cheers.")
		"seat":
			if bool(v.data.get("ticket", false)) or float(v.data.get("show", 0.0)) > 0.0:
				if float(v.data.get("show", 0.0)) <= 0.0:
					v.data["ticket"] = false
					v.data["show"] = 60.0
					v.controls.toast("The lights go down…" if String(v.kind) == "cinema" else "The curtain rises.")
			else:
				v.controls.toast("Buy a ticket at the box office first.")
		"throne":
			v.controls.toast("The Tide Throne: cold stone and gold. The court looks away politely.")
		"gallery":
			v.controls.toast("THE ROYAL PALACE — golden spires under the sea. The hall looks out on the Abyssal Gate.")
		"play":
			if v.pay(5, "a game"):
				var win := randf() < 0.4
				if win:
					_tickets(v, 8)
				v.controls.toast("HIGH SCORE! +8 tickets (%d)." % int(v.data.get("tickets", 0)) if win else "GAME OVER. Insert coin.")
		"hockey":
			if v.pay(5, "a game"):
				var win2 := randf() < 0.5
				if win2:
					_tickets(v, 9)
				v.controls.toast("Goal! You take the match. +9 tickets (%d)." % int(v.data.get("tickets", 0)) if win2 else "Puck in your own net. Best of three?")
		"claw":
			if v.pay(8, "the claw"):
				var win3 := randf() < 0.3
				if win3:
					_tickets(v, 20)
				v.controls.toast("The claw holds — a prize! +20 tickets (%d)." % int(v.data.get("tickets", 0)) if win3 else "The claw lets go at the last second.")
		"prizes":
			var tk := int(v.data.get("tickets", 0))
			if tk >= 20:
				v.data["tickets"] = tk - 20
				v.controls.toast("20 tickets for a plush Pearl Jelly. %d tickets left." % (tk - 20))
			else:
				v.controls.toast("Prize counter: \"A plush jelly is 20 tickets — you have %d. Win more on the machines.\"" % tk)
		_:
			return false
	return true

## the arcade pays in tickets for prizes, never in Nex (no gambling: owner, Dec 1, "No casino")
static func _tickets(v, n: int) -> void:
	v.data["tickets"] = int(v.data.get("tickets", 0)) + n

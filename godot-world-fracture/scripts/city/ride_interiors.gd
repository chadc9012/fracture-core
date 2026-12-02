extends RefCounted
## Tidewater Park's rides you can board (thalassia_venues.gd doors; interiors.gd registry). Each is the ride's own cabin — a
## small glass room — with a ticket at the door. Buy it and the ride runs ~24 s: the cabin stays put and the dome's skyline
## and the sea move round you (one shader on an inside-out cylinder, driven from here), so you feel the wheel turn, the
## carousel spin, the tower climb and drop, the coaster bank through its loop. A fare is a toast and the price in Nex.
##   kinds: ride-wheel, ride-carousel, ride-tower, ride-coaster

const Materials := preload("res://scripts/city/materials.gd")
const RIDE_SECS := 24.0

const RIDES := {
	"ride-wheel": {"title": "TIDEWATER FERRIS WHEEL", "label": "FERRIS WHEEL", "fare": 12, "col": Color(0.4, 0.9, 1.0),
		"start": "The gondola lifts off the platform. Hold on — the whole dome is turning below you.",
		"top": "The top. The glass dome, the avenues in rings, the sea beyond it all.",
		"end": "Back on the platform. The attendant unlatches the door: \"Mind your step.\""},
	"ride-carousel": {"title": "TIDEWATER CAROUSEL", "label": "CAROUSEL", "fare": 8, "col": Color(1.0, 0.8, 0.45),
		"start": "The organ wheezes into a waltz and the platform starts to turn.",
		"top": "Faster now. The horses rise and fall and the park smears into ribbons of light.",
		"end": "The music winds down and the horses settle. A kid nearby wants another go."},
	"ride-tower": {"title": "TIDEWATER DROP TOWER", "label": "DROP TOWER", "fare": 15, "col": Color(0.65, 0.45, 1.0),
		"start": "The harness clicks. The cabin starts to climb the mast — slowly, on purpose.",
		"top": "Hold. The whole of Thalassia lies below you. Three. Two...",
		"end": "The brakes catch it a metre above the ground. Your stomach lands a moment later."},
	"ride-coaster": {"title": "TIDEWATER COASTER", "label": "COASTER", "fare": 20, "col": Color(1.0, 0.55, 0.25),
		"start": "The lap bar locks. The chain clanks you up the lift hill.",
		"top": "Over the crest — the loop is coming. Eyes open!",
		"end": "The train glides into the station. Your hair will never be the same."},
}

const SKY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front;
// the world outside the cabin, painted on the inside of a cylinder: a dusk sky, a skyline of lit towers all round, the sea.
// `yaw` turns it, `lift` slides the horizon (up = you are higher), `hue` tints the lights.
uniform float yaw = 0.0;
uniform float lift = 0.0;
uniform vec3 tint = vec3(0.4, 0.9, 1.0);
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	float u = fract(UV.x + yaw);
	float v = UV.y;
	float horizon = 0.5 + lift;
	vec3 sky = mix(vec3(0.02, 0.04, 0.14), vec3(0.45, 0.28, 0.5), smoothstep(0.0, horizon, v));
	vec3 col = sky;
	if (v > horizon) {
		float d = (v - horizon) / max(0.001, 1.0 - horizon);
		vec3 sea = mix(vec3(0.05, 0.22, 0.34), vec3(0.01, 0.05, 0.12), d);
		// the dome's streets and lamps, as rings of light that spread as you rise
		float g = step(0.93, fract(u * 60.0 + h1(floor(d * 18.0)))) * smoothstep(0.0, 0.3, d);
		float rings = step(0.92, fract(d * 14.0));
		col = sea + tint * (g * 0.9 + rings * 0.25) * (1.0 - d * 0.5);
	} else {
		// towers: a row of columns, each with its own height and window grid
		float col_i = floor(u * 48.0);
		float top = horizon - 0.04 - 0.22 * h1(col_i);
		if (v > top) {
			float wx = step(0.55, fract(u * 48.0 * 3.0)) * step(0.5, fract(v * 90.0));
			float on = step(0.45, h1(floor(u * 48.0 * 3.0) + floor(v * 90.0) * 7.0));
			col = vec3(0.04, 0.05, 0.1) + tint * wx * on * 0.8;
		}
	}
	ALBEDO = col;
}
"""

static func is_ride(kind: String) -> bool:
	return RIDES.has(kind)

static func title_of(kind: String) -> String:
	return String(RIDES[kind].title)

static func label_of(kind: String) -> String:
	return String(RIDES[kind].label)

static func build(v) -> void:
	var k := String(v.kind)
	var info: Dictionary = RIDES[k]
	var col: Color = info.col
	v.title = String(info.title)
	v.environment(Color(0.5, 0.45, 0.65), 0.7, Color(0.02, 0.03, 0.08), true)
	var r := Rect2(-3.2, -9.0, 6.4, 9.0)
	var rail = Materials.pbr("metal_plate_02", Color(0.55, 0.6, 0.7), 2.0, 1.0, 0.8) if Materials.has("metal_plate_02") else v.mat(Color(0.3, 0.33, 0.4), 0.4, 0.7)
	var deck = Materials.pbr("rubber_tiles", Color(0.5, 0.5, 0.6), 1.5) if Materials.has("rubber_tiles") else v.mat(Color(0.2, 0.2, 0.26), 0.8)
	v.shell(r, 3.4, deck, v.glass(Color(0.7, 0.85, 1.0, 0.18)), rail, 2.4)
	# the frame: corner posts, a belt rail round the glass, a lit sign over the door
	for cx in [r.position.x, r.end.x]:
		for cz in [r.position.y, r.end.y]:
			v.box(Vector3(0.25, 3.4, 0.25), Vector3(cx, 1.7, cz), rail)
	v.box(Vector3(6.5, 0.12, 0.12), Vector3(0, 1.0, r.position.y), rail, false)
	v.box(Vector3(0.12, 0.12, 9.1), Vector3(r.position.x, 1.0, -4.5), rail, false)
	v.box(Vector3(0.12, 0.12, 9.1), Vector3(r.end.x, 1.0, -4.5), rail, false)
	v.sign(String(info.label), Vector3(0, 3.0, r.end.y - 0.2), PI, col, 56)
	v.box(Vector3(6.2, 0.06, 0.06), Vector3(0, 3.25, r.position.y + 0.2), v.glow(col, 2.4), false)
	v.light(Vector3(0, 3.0, -4.5), col.lightened(0.4), 1.6, 8.0)
	# ride-specific furniture inside the cabin
	match k:
		"ride-wheel":
			v.box(Vector3(5.0, 0.45, 0.9), Vector3(0, 0.25, -8.0), v.mat(Color(0.2, 0.3, 0.5), 0.6))
		"ride-carousel":
			for i in 3:
				var hx := -1.8 + i * 1.8
				var horse: MeshInstance3D = v.box(Vector3(0.5, 1.1, 1.3), Vector3(hx, 1.0, -7.4), v.glow(Color.from_hsv(0.08 + i * 0.12, 0.6, 1.0), 1.0), false, true)
				v.cyl(0.05, 2.6, Vector3(hx, 0.8, -7.4), v.mat(Color(0.9, 0.9, 0.95), 0.3, 0.8), false)
				var base_y: float = horse.position.y
				var ph := float(i) * 1.3
				v.animate.append(func(_dt):
					horse.position.y = base_y + 0.25 * sin(v._t * 2.4 + ph) * float(v.data.get("power", 0.0)))
		"ride-tower":
			v.box(Vector3(5.0, 0.5, 0.9), Vector3(0, 0.3, -8.0), v.mat(Color(0.3, 0.2, 0.45), 0.6))
			for sd in [-1.0, 1.0]:
				v.box(Vector3(0.18, 0.9, 0.18), Vector3(sd * 1.0, 1.0, -7.5), v.glow(col, 1.4), false)
		"ride-coaster":
			v.box(Vector3(5.2, 0.5, 1.0), Vector3(0, 0.3, -7.9), v.mat(Color(0.45, 0.2, 0.1), 0.6))
			v.box(Vector3(5.2, 0.12, 0.2), Vector3(0, 1.0, -6.9), v.glow(col, 1.8), false)
	# the world outside
	var sky := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 18.0
	cm.bottom_radius = 18.0
	cm.height = 40.0
	cm.radial_segments = 48
	cm.rings = 1
	sky.mesh = cm
	var sh := Shader.new()
	sh.code = SKY_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	sm.set_shader_parameter("yaw", 0.0)
	sm.set_shader_parameter("lift", 0.0)
	sky.material_override = sm
	sky.position = Vector3(0, 8.0, -4.5)
	v.world.add_child(sky)
	v.spot("ticket", "%s · TICKET %d NEX" % [String(info.label), int(info.fare)], Vector3(0, 0, -1.8), 1.8)
	v.data["t"] = -1.0
	v.data["power"] = 0.0
	v.animate.append(func(dt): _tick(v, sky, sm, k, dt))

## the ride's motion: t runs 0..RIDE_SECS after the ticket, the sky moves, the cabin keeps still
static func _tick(v, sky: Node3D, sm: ShaderMaterial, k: String, dt: float) -> void:
	var t := float(v.data.get("t", -1.0))
	var yaw := float(sm.get_shader_parameter("yaw"))
	if t < 0.0:
		# idle: the sky drifts slowly so the room is never dead
		sm.set_shader_parameter("yaw", fmod(yaw + dt * 0.004, 1.0))
		return
	t += dt
	v.data["t"] = t
	var a := clampf(t / RIDE_SECS, 0.0, 1.0)
	var ease_io := sin(a * PI)              # 0 → 1 → 0 across the ride
	v.data["power"] = ease_io
	var lift := 0.0
	var spin := 0.0
	var roll := 0.0
	match k:
		"ride-wheel":
			spin = 0.03 * ease_io
			lift = 0.18 * ease_io
		"ride-carousel":
			spin = 0.16 * ease_io
		"ride-tower":
			# slow climb to 55 %, hold, then drop
			if a < 0.55:
				lift = lerpf(0.0, 0.42, a / 0.55)
			elif a < 0.68:
				lift = 0.42
			else:
				lift = lerpf(0.42, 0.0, minf(1.0, pow((a - 0.68) / 0.12, 1.6)))
			spin = 0.0
		"ride-coaster":
			spin = 0.09 * ease_io
			lift = 0.2 * sin(a * TAU * 2.0) * ease_io
			roll = 0.35 * sin(a * TAU * 3.0) * ease_io
	sm.set_shader_parameter("yaw", fmod(yaw + spin * dt, 1.0))
	sm.set_shader_parameter("lift", lift)
	sky.rotation.z = roll
	if k == "ride-tower":
		sky.position.y = 8.0 - lift * 20.0
	if t >= RIDE_SECS * 0.45 and not v.data.get("said_top", false):
		v.data["said_top"] = true
		v.controls.toast(String(RIDES[k].top))
	if t >= RIDE_SECS:
		v.data["t"] = -1.0
		v.data["power"] = 0.0
		v.data["said_top"] = false
		sm.set_shader_parameter("lift", 0.0)
		sky.rotation.z = 0.0
		sky.position.y = 8.0
		v.controls.toast(String(RIDES[k].end))

static func use(v, id: String) -> bool:
	if id != "ticket":
		return false
	var k := String(v.kind)
	if float(v.data.get("t", -1.0)) >= 0.0:
		v.controls.toast("The ride is running — enjoy it.")
	elif v.pay(int(RIDES[k].fare), "a ride ticket"):
		v.data["t"] = 0.0
		v.data["said_top"] = false
		v.controls.toast(String(RIDES[k].start) + String(v.goal("ride")))
	return true

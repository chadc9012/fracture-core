extends RefCounted
## Runway approach assist (owner, Dec 5 22:08, with a starter runway_approach_assist.gd): for a jet flown at Fort
## Kessler (fort_jet.gd, its real runway) or out of Skyways (skyways_view.gd, the strip it took off along).
## `metrics` measures the aircraft against a runway — the two ends of its centre line, landed from whichever end the
## nose points away from — and `assist` gives the gentle help: inside ASSIST_R of the threshold and under ASSIST_H,
## the wings are levelled and, while the stick is centred, the nose is eased onto the runway's heading. `cue` is
## the HUD line: distance to the threshold, which way and how far to turn, and high / low against a 3° glide path.
## The landing itself (flare, approach airbrake, hard landings) stays vehicle_handling.gd's.

const ASSIST_R := 900.0        # metres from the threshold
const ASSIST_H := 140.0        # metres above the strip
const CUE_R := 3500.0          # the HUD line shows inside this
const GLIDE := 3.0             # degrees
const ROLL_LEVEL := 2.4        # 1/s, how fast the wings come level
const YAW_EASE := 0.5          # 1/s, how fast the nose comes onto the heading
const YAW_EASE_MAX := 0.26     # rad (15°): bigger errors are the pilot's to fix

## a: one end of the centre line, b: the other (y = the strip's height). yaw: Godot's (the nose is -z)
static func metrics(pos: Vector3, yaw: float, a: Vector3, b: Vector3) -> Dictionary:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var length := ab.length()
	if length < 1.0:
		return { "valid": false }
	var nose := Vector2(-sin(yaw), -cos(yaw))
	# land toward the end the nose points at: the threshold is the other one
	var from := a
	var dir := ab / length
	if nose.dot(dir) < 0.0:
		from = b
		dir = -dir
	var rel := Vector2(pos.x - from.x, pos.z - from.z)
	var along := rel.dot(dir)                       # metres past the threshold (negative: still on approach)
	var right := Vector2(-dir.y, dir.x)             # the runway's right hand, looking down it
	var lateral := rel.dot(right)
	var rwy_yaw := atan2(-dir.x, -dir.y)
	var err := wrapf(rwy_yaw - yaw, -PI, PI)        # + : turn left (yaw grows to the left)
	var height := pos.y - from.y
	var to_threshold := maxf(0.0, -along)
	var glide_h := to_threshold * tan(deg_to_rad(GLIDE))
	return {
		"valid": true, "along": along, "lateral": lateral, "heading_err": err, "height": height,
		"to_threshold": to_threshold, "glide_h": glide_h, "length": length,
		"over_strip": along >= 0.0 and along <= length and absf(lateral) < 40.0,
		"near": to_threshold <= ASSIST_R and along <= length and height <= ASSIST_H and absf(lateral) < 250.0,
		"distance": Vector2(rel.x, rel.y).length(),
	}

## level the wings and, with the stick centred, ease the nose onto the runway — only inside the assist window
static func assist(state, m: Dictionary, steer: float, dt: float) -> bool:
	if not m.get("valid", false) or not m.near or not state.airborne:
		return false
	state.roll = lerpf(state.roll, 0.0, 1.0 - exp(-ROLL_LEVEL * dt))
	var err: float = m.heading_err
	if absf(steer) < 0.1 and absf(err) < YAW_EASE_MAX:
		state.yaw += err * (1.0 - exp(-YAW_EASE * dt))
	return true

## the HUD line, or "" when the runway is far off
static func cue(m: Dictionary) -> String:
	if not m.get("valid", false) or float(m.distance) > CUE_R:
		return ""
	if bool(m.over_strip):
		return "RWY · OVER THE STRIP · %d m LEFT" % int(float(m.length) - float(m.along))
	var deg := int(round(rad_to_deg(float(m.heading_err))))
	var turn := "ON HDG" if absf(deg) <= 2 else (("◄ %d°" % absf(deg)) if deg > 0 else ("%d° ►" % absf(deg)))
	var h: float = m.height
	var g: float = m.glide_h
	var path := "ON GLIDE"
	if h > g + maxf(15.0, g * 0.25):
		path = "HIGH"
	elif h < g - maxf(10.0, g * 0.2):
		path = "LOW"
	var dist := ("%.1f km" % (float(m.to_threshold) / 1000.0)) if float(m.to_threshold) >= 1000.0 else ("%d m" % int(m.to_threshold))
	return "RWY %s   %s   %s%s" % [dist, turn, path, "   ASSIST" if bool(m.near) else ""]

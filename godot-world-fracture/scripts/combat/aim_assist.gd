extends RefCounted
## Aim assist the console-shooter way (owner, Dec 3: "aim assist recoil control hitmarkers … better then call of duty").
## Pure maths, so tests/combat/aim_assist_test.gd drives it without a scene; gunplay.gd gathers the targets (alive,
## hostile, in sight) and applies the results. Three parts, none of which ever aims for the player on its own:
##   SLOWDOWN   while the crosshair is over a target's bubble the look turns slower (it is easier to stay on, not
##              dragged onto); strongest at the bubble's middle
##   ROTATION   while the player is moving or looking and a target is in the bubble, the view follows a share of that
##              target's sideways / up-down motion across the screen (a strafing trooper stays under the crosshair as you
##              track it — the thumb still does the tracking)
##   ADS SNAP   raising the sights with a target near the crosshair eases the view onto it over the sights' rise time
## A target's bubble is its body seen from here (an angular radius from its width and distance) plus a little margin, so a
## far target gets a small bubble and a near one a big one. Allies, cover, props and anything behind a wall get nothing.

const MODES := ["off", "standard", "strong"]
const MAX_DIST := 90.0
const BUBBLE_PAD := 0.022          # rad (~1.3°) of margin round the body
const BUBBLE_MAX := 0.16           # rad (~9°): a body up close
const SLOW_HIP := 0.32             # the look slows by up to this share from the hip…
const SLOW_ADS := 0.48             # …and down the sights
const ROT_HIP := 0.30              # the share of a target's screen motion the view follows from the hip…
const ROT_ADS := 0.50              # …and down the sights
const ROT_STEP_MAX := 0.05         # rad a frame the follow may add (a target that teleports or respawns is not chased)
const SNAP_CONE := 0.14            # rad (~8°) a target may be off the crosshair for the sights to snap onto it
const SNAP_RATE := 14.0            # 1/s, the snap's ease

## how strong the setting is (OFF / STANDARD / STRONG)
static func strength(mode: String) -> float:
	match mode:
		"off": return 0.0
		"strong": return 1.35
	return 1.0

## the yaw of a direction in the mover's convention (operator_player.gd: forward is (-sin yaw, 0, -cos yaw))
static func yaw_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)

static func pitch_of(v: Vector3) -> float:
	var n := v.normalized()
	return asin(clampf(n.y, -1.0, 1.0))

## the angular radius (rad) a target of half-width `half_w` at `dist` metres gets
static func bubble(dist: float, half_w: float) -> float:
	if dist <= 0.01:
		return BUBBLE_MAX
	return minf(BUBBLE_MAX, atan2(half_w, dist) + BUBBLE_PAD)

## the best target for the crosshair: `cands` are {p: Vector3 the aim point, r: half-width m, id}; returns
## {i, angle, bubble, ratio} (i = -1 for none) — the one deepest inside its own bubble wins
static func pick(from: Vector3, dir: Vector3, cands: Array, max_dist := MAX_DIST) -> Dictionary:
	var best := { "i": -1, "angle": 0.0, "bubble": 0.0, "ratio": 99.0 }
	for i in cands.size():
		var c: Dictionary = cands[i]
		var to: Vector3 = (c.p as Vector3) - from
		var d := to.length()
		if d < 0.8 or d > max_dist:
			continue
		var b := bubble(d, float(c.get("r", 0.35)))
		var a := dir.angle_to(to)
		var ratio := a / b
		if ratio < 1.0 and ratio < float(best.ratio):
			best = { "i": i, "angle": a, "bubble": b, "ratio": ratio }
	return best

## the look multiplier (1 = untouched) for a crosshair `ratio` of the way out of a bubble (0 = dead centre)
static func slowdown(ratio: float, ads: float, s: float) -> float:
	if s <= 0.0 or ratio >= 1.0:
		return 1.0
	var depth := sqrt(clampf(1.0 - ratio, 0.0, 1.0))
	return clampf(1.0 - lerpf(SLOW_HIP, SLOW_ADS, clampf(ads, 0.0, 1.0)) * s * depth, 0.3, 1.0)

## the view's follow (yaw, pitch to add) from how far the target moved across the view since last frame: `d_yaw`,
## `d_pitch` its change in direction from the camera; `engaged` when the player is moving or looking
static func follow(d_yaw: float, d_pitch: float, engaged: bool, ads: float, s: float) -> Vector2:
	if s <= 0.0 or not engaged:
		return Vector2.ZERO
	var share := lerpf(ROT_HIP, ROT_ADS, clampf(ads, 0.0, 1.0)) * minf(s, 1.5)
	var v := Vector2(wrapf(d_yaw, -PI, PI), d_pitch) * share
	return v.limit_length(ROT_STEP_MAX)

## the share of the remaining error the ADS snap takes this frame
static func snap_k(dt: float, s: float) -> float:
	if s <= 0.0:
		return 0.0
	return clampf(1.0 - exp(-SNAP_RATE * minf(s, 1.5) * dt), 0.0, 1.0)

## on for this device: thumbs and sticks get it, a mouse never does (it would only fight the hand)
static func device_ok() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or not Input.get_connected_joypads().is_empty()

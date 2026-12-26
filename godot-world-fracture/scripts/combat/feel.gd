extends RefCounted
## The on-foot feel: Destiny × Call of Duty (owner, Dec 1: "Can we mix the combat styles destiny and Call of duty
## together", taking the open "Destiny's moment-to-moment feel" row). Every number the mix sets lives here, and the two rule
## sets that are more than a number — the tactical sprint and the jump abilities — are pure state machines here too, so
## tests/combat/feel_test.gd drives them without a scene. operator_player.gd / gunplay.gd / weapons.gd read them.
##
##  CALL OF DUTY: the snap. A run gets to a full sprint in about half a second; a second press of SPRINT while sprinting
##    (or a double tap) is the TACTICAL SPRINT — faster, a few seconds, weapon lowered, on its own recharge — and a slide off
##    it carries further. Sights come up and guns come out quicker, and a gun fires a beat after a sprint ends
##    (sprint-to-fire, by the gun's handling). A kill is confirmed on the HUD: ELIMINATED / HEADSHOT.
##  DESTINY: the space magic. Shields over the hull and the abilities stay; each frame gets its own JUMP in the air (the
##    second press): GOLIATH's LIFT (a strong rise that keeps going while the button is held — here, a long boost),
##    NYX's DOUBLE JUMP (a second jump with a push where the stick points) and CIPHER's GLIDE (fall slowly and drift until
##    the next press or the ground). The grenade, the class ability (the dodge) and the jump join the ability tiles as
##    cooldown rings, and the super lands as a moment.

# ------------------------------------------------------------------------------------------------- movement (CoD)
const ACCEL := 15.0              # m/s² from a stand up to a run: ~0.36 s (was 9.5, 0.55 s — the Nov 28 "weight" pass read as stiff and sluggish on Dec 26; Destiny is ~0.15 s, GTA ~0.35 s)
const SPRINT_ACCEL := 8.0        # m/s² from a run to a sprint (was 3.6: two seconds to full sprint)
const TAC_SPRINT := 8.9          # m/s, the tactical sprint (the sprint is 7.2)
const TAC_SECONDS := 3.2         # how long one lasts
const TAC_RECHARGE := 6.5        # before the next
const DOUBLE_TAP := 0.32         # s between two sprint presses for a tactical sprint from a run
const TAC_SLIDE := 1.25          # a slide off a tactical sprint runs this much further (speed)

## the tactical sprint's state: {t: seconds left, cool: recharge left, last_press: when sprint last went down, held}
static func tac_new() -> Dictionary:
	return { "t": 0.0, "cool": 0.0, "last_press": -99.0, "held": false }

## one frame: `sprint` is the SPRINT input (held), `moving_fast` the body already at a sprint, `blocked` anything that ends
## it (aiming, firing, crouching, a slide). Returns true while the tactical sprint runs.
static func tac_step(s: Dictionary, dt: float, now: float, sprint: bool, moving_fast: bool, blocked: bool) -> bool:
	s.cool = maxf(0.0, float(s.cool) - dt)
	var pressed := sprint and not bool(s.held)
	s.held = sprint
	if float(s.t) > 0.0:
		s.t = maxf(0.0, float(s.t) - dt)
		if blocked or not sprint:
			s.t = 0.0
		if float(s.t) <= 0.0:
			s.cool = TAC_RECHARGE
		return float(s.t) > 0.0
	if pressed:
		var double := now - float(s.last_press) <= DOUBLE_TAP
		s.last_press = now
		# a second press while already sprinting, or a quick double tap, starts it
		if (moving_fast or double) and float(s.cool) <= 0.0 and not blocked:
			s.t = TAC_SECONDS
			return true
	return false

## 0..1 ready, for the HUD ring (1 = ready, and full while it runs)
static func tac_ready(s: Dictionary) -> float:
	if float(s.t) > 0.0:
		return 1.0
	return 1.0 - clampf(float(s.cool) / TAC_RECHARGE, 0.0, 1.0)

# ------------------------------------------------------------------------------------------------- the jump (Destiny)
const JUMPS := {
	"goliath": { "kind": "lift", "name": "LIFT", "color": Color(1.0, 0.62, 0.25), "cool": 1.2 },
	"nyx": { "kind": "double", "name": "DOUBLE JUMP", "color": Color(0.75, 0.4, 1.0), "cool": 1.0 },
	"cipher": { "kind": "glide", "name": "GLIDE", "color": Color(0.35, 0.85, 1.0), "cool": 0.8 },
}
const LIFT_V := 7.4               # m/s up, the Lift's launch
const LIFT_T := 0.55              # …and it keeps pushing for this long (a thrust, not a hop)
const LIFT_PUSH := 9.0            # m/s² while it pushes
const DOUBLE_V := 6.4             # m/s up, the second jump
const DOUBLE_PUSH := 3.2          # m/s put along the stick on the second jump
const GLIDE_FALL := -2.1          # m/s, the slowest a glide falls
const GLIDE_GRAVITY := 0.22       # gravity's share while gliding
const GLIDE_KEEP := 1.15          # the flat speed is kept (and a little more) while gliding
const GLIDE_LIFT := 2.6           # m/s up as the glide opens (a lift off the press, then the slow fall)
const MIN_AIR := 0.08             # s off the ground before the air press counts (the jump's own press is not it)

static func jump_for(frame: String) -> Dictionary:
	return JUMPS.get(frame.to_lower(), JUMPS.nyx)

## the jump's state: {kind, used (this flight), glide, lift_t, cool}
static func jump_new(frame: String) -> Dictionary:
	return { "kind": String(jump_for(frame).kind), "frame": frame.to_lower(), "used": false, "glide": false, "lift_t": 0.0, "cool": 0.0 }

## an air press: what it does to the vertical speed and the flat velocity. Returns {y_vel, flat, fired}
static func jump_press(s: Dictionary, y_vel: float, flat: Vector3, air_t: float, stick: Vector3) -> Dictionary:
	var out := { "y_vel": y_vel, "flat": flat, "fired": false }
	if air_t < MIN_AIR:
		return out
	if String(s.kind) == "glide":
		if bool(s.glide):
			s.glide = false            # the next press lets go
			return out
		if bool(s.used) or float(s.cool) > 0.0:
			return out
		s.glide = true
		s.used = true
		out.fired = true
		out.y_vel = maxf(y_vel, GLIDE_LIFT)
		return out
	if bool(s.used) or float(s.cool) > 0.0:
		return out
	s.used = true
	out.fired = true
	if String(s.kind) == "lift":
		out.y_vel = maxf(y_vel, LIFT_V)
		s.lift_t = LIFT_T
	else:
		out.y_vel = maxf(y_vel, DOUBLE_V)
		if stick.length() > 0.1:
			out.flat = flat + stick.normalized() * DOUBLE_PUSH
	return out

## every airborne frame: the Lift's thrust and the glide's slow fall. Returns {y_vel, gravity_scale, flat_scale}
static func jump_air(s: Dictionary, dt: float, y_vel: float) -> Dictionary:
	var out := { "y_vel": y_vel, "gravity": 1.0, "flat": 1.0 }
	if float(s.lift_t) > 0.0:
		s.lift_t = maxf(0.0, float(s.lift_t) - dt)
		out.y_vel = y_vel + LIFT_PUSH * dt
	if bool(s.glide):
		out.gravity = GLIDE_GRAVITY
		out.y_vel = maxf(y_vel, GLIDE_FALL)
		out.flat = GLIDE_KEEP
	return out

## the ground again: the jump comes back after its short cool
static func jump_land(s: Dictionary) -> void:
	if bool(s.used):
		s.cool = float(jump_for(String(s.frame)).cool)
	s.used = false
	s.glide = false
	s.lift_t = 0.0

static func jump_tick(s: Dictionary, dt: float) -> void:
	s.cool = maxf(0.0, float(s.cool) - dt)

## 0..1 ready for the HUD ring
static func jump_ready(s: Dictionary) -> float:
	if bool(s.used):
		return 0.0
	return 1.0 - clampf(float(s.cool) / maxf(float(jump_for(String(s.frame)).cool), 0.01), 0.0, 1.0)

# ------------------------------------------------------------------------------------------------- guns (CoD)
const ADS_SLOW := 0.26            # s to raise the sights at handling 0 (was 0.35)
const ADS_FAST := 0.08            # … at handling 100 (was 0.1)
const DRAW_SLOW := 0.4            # s to bring a gun out at handling 0 (was 0.55)
const DRAW_FAST := 0.12           # … at handling 100 (was 0.15)
const SPRINT_OUT_SLOW := 0.22     # s after a sprint before the gun fires, handling 0
const SPRINT_OUT_FAST := 0.06     # … handling 100
const TAC_OUT_EXTRA := 0.08       # a tactical sprint holds the gun lower: this much longer

static func ads_time(handling: float) -> float:
	return lerpf(ADS_SLOW, ADS_FAST, clampf(handling / 100.0, 0.0, 1.0))

static func draw_time(handling: float) -> float:
	return lerpf(DRAW_SLOW, DRAW_FAST, clampf(handling / 100.0, 0.0, 1.0))

static func sprint_out(handling: float, tactical: bool) -> float:
	return lerpf(SPRINT_OUT_SLOW, SPRINT_OUT_FAST, clampf(handling / 100.0, 0.0, 1.0)) + (TAC_OUT_EXTRA if tactical else 0.0)

## the kill confirm's words (gunplay → touch_controls.kill_confirm)
static func confirm_text(name: String, head: bool, kind: String) -> String:
	var how := "HEADSHOT" if head else ("FINISHER" if kind == "FINISHER" else ("MELEE" if kind == "MELEE" else ("GRENADE" if kind == "GRENADE" else "")))
	var who := name.to_upper()
	return "ELIMINATED  %s%s" % [who, ("  ·  " + how) if how != "" else ""]

extends SceneTree
## Destiny × CoD feel (feel.gd, owner Dec 1: "mix the combat styles destiny and Call of duty together"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/combat/feel_test.gd
## The pure rules (the tactical sprint, the three air jumps, the gun timings, the confirm's words), then the real stack: a
## parkour operator sprints and tactical-sprints faster, slides further off it, each frame's air jump does its own thing,
## the trigger out of a sprint fires a beat late, a kill is confirmed on the HUD, the kit row carries the grenade, the
## dodge and the jump, and a super lands as a moment that always lets the world's clock go again.
const Feel := preload("res://scripts/combat/feel.gd")
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
const Enemies = preload("res://scripts/combat/enemies.gd")
const Controls = preload("res://scripts/player/touch_controls.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

var failed := 0
var _keep: Variant = null

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_keep = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	_rules()
	await _stack()
	Engine.time_scale = 1.0
	if _keep == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		var f := FileAccess.open(Gear.PROFILE, FileAccess.WRITE)
		f.store_string(_keep)
	print("feel test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

# ------------------------------------------------------------------------------------------------ the rules
func _rules() -> void:
	# tactical sprint: a second press while at a sprint, or a quick double tap
	var s := Feel.tac_new()
	ok(not Feel.tac_step(s, 0.1, 0.0, true, false, false), "a first press at a run: an ordinary sprint")
	Feel.tac_step(s, 0.1, 0.1, false, true, false)
	ok(Feel.tac_step(s, 0.1, 0.2, true, true, false), "a second press while sprinting: TACTICAL SPRINT")
	var t := 0.0
	while Feel.tac_step(s, 0.1, 0.3 + t, true, true, false):
		t += 0.1
	ok(absf(t - Feel.TAC_SECONDS) < 0.15, "it lasts %.1f s" % t)
	ok(Feel.tac_ready(s) == 0.0 and not Feel.tac_step(s, 0.1, 9.0, false, true, false) and not Feel.tac_step(s, 0.1, 9.1, true, true, false), "then recharges: no new one at once")
	for i in 70:
		Feel.tac_step(s, 0.1, 10.0 + i * 0.1, false, false, false)
	ok(Feel.tac_ready(s) == 1.0, "ready again after %.1f s" % Feel.TAC_RECHARGE)
	var d := Feel.tac_new()
	Feel.tac_step(d, 0.05, 1.0, true, false, false)
	Feel.tac_step(d, 0.05, 1.1, false, false, false)
	ok(Feel.tac_step(d, 0.05, 1.2, true, false, false), "a double tap from a run starts it too")
	ok(not Feel.tac_step(d, 0.05, 1.25, true, true, true), "aiming / firing / a slide ends it")
	# the jumps
	var lift := Feel.jump_new("goliath")
	ok(not bool(Feel.jump_press(lift, 3.0, Vector3.ZERO, 0.02, Vector3.ZERO).fired), "the ground jump's own press is not the air jump")
	var r := Feel.jump_press(lift, -1.0, Vector3.ZERO, 0.3, Vector3.ZERO)
	ok(bool(r.fired) and float(r.y_vel) == Feel.LIFT_V, "GOLIATH: the Lift launches at %.1f m/s" % Feel.LIFT_V)
	var a := Feel.jump_air(lift, 0.1, 7.0)
	ok(float(a.y_vel) > 7.0, "…and keeps pushing while it burns")
	ok(not bool(Feel.jump_press(lift, 2.0, Vector3.ZERO, 0.6, Vector3.ZERO).fired), "once a flight")
	Feel.jump_land(lift)
	ok(Feel.jump_ready(lift) == 0.0, "back on the ground it recharges a moment")
	Feel.jump_tick(lift, 2.0)
	ok(Feel.jump_ready(lift) == 1.0, "then it's ready")
	var dbl := Feel.jump_new("nyx")
	r = Feel.jump_press(dbl, -2.0, Vector3(2, 0, 0), 0.3, Vector3(0, 0, -1))
	ok(bool(r.fired) and float(r.y_vel) == Feel.DOUBLE_V and (r.flat as Vector3).z < -3.0, "NYX: a double jump with a push along the stick")
	var gl := Feel.jump_new("cipher")
	r = Feel.jump_press(gl, -4.0, Vector3.ZERO, 0.4, Vector3.ZERO)
	a = Feel.jump_air(gl, 0.1, -4.0)
	ok(bool(r.fired) and bool(gl.glide) and float(r.y_vel) == Feel.GLIDE_LIFT and float(Feel.jump_air(gl, 0.1, -4.0).y_vel) == Feel.GLIDE_FALL and float(a.gravity) < 0.5, "CIPHER: the glide falls no faster than %.1f m/s" % -Feel.GLIDE_FALL)
	Feel.jump_press(gl, -2.0, Vector3.ZERO, 0.8, Vector3.ZERO)
	ok(not bool(gl.glide), "the next press lets go of the glide")
	# guns
	ok(Feel.ads_time(55) < 0.18 and Feel.ads_time(0) <= 0.26, "sights up in %.2f s at handling 55 (was 0.21)" % Feel.ads_time(55))
	ok(Feel.draw_time(50) < 0.27, "a swap in %.2f s at handling 50 (was 0.35)" % Feel.draw_time(50))
	ok(Feel.sprint_out(100, false) < Feel.sprint_out(0, false) and Feel.sprint_out(50, true) > Feel.sprint_out(50, false), "sprint-to-fire: quicker with handling, slower out of a tactical sprint")
	ok(Feel.confirm_text("Raider Grunt", true, "GUN") == "ELIMINATED  RAIDER GRUNT  ·  HEADSHOT", "the kill confirm's words")

# ------------------------------------------------------------------------------------------------ the stack
func _stack() -> void:
	var p := Gear.profile_load()
	p.erase("feats")
	Gear.profile_save(p)
	var pl = Player.new()
	root.add_child(pl)
	pl.build({})
	pl.parkour = true
	pl.bounds = Rect2(-500, -500, 1000, 1000)
	pl.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var c := Controls.new()
	c.scripted = true
	root.add_child(c)
	c._ready()
	var g = Gunplay.new()
	root.add_child(g)
	g.controls = c
	g.setup(pl, pl.obstacles)
	g.grenades.persist = false
	var en = Enemies.new()
	root.add_child(en)
	en.setup(pl, g)
	en.respawn_enabled = false
	await process_frame
	ok(not (pl.jump_ability as Dictionary).is_empty(), "the operator carries its frame's air jump (%s)" % String(pl.jump_ability.get("kind", "")))
	# the sprint ramp: from a stand to a full sprint
	var t := 0.0
	while Vector2(pl.velocity.x, pl.velocity.z).length() < Player.SPRINT - 0.1 and t < 4.0:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true)
		t += 1.0 / 60.0
	ok(t < 1.3, "a stand to a full sprint in %.2f s (was ~1.9)" % t)
	# the tactical sprint: a second press
	pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, false)
	for i in 60:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true)
	var top := Vector2(pl.velocity.x, pl.velocity.z).length()
	ok(pl.tactical and top > Player.SPRINT + 1.0, "TACTICAL SPRINT: %.1f m/s (sprint %.1f)" % [top, Player.SPRINT])
	# a slide off it carries further than one off a sprint
	var z0: float = pl.position.z
	pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true, true)
	for i in 50:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, false, true)
	var tac_slide: float = absf(pl.position.z - z0)
	ok(not pl.tactical, "the slide ends the tactical sprint")
	for i in 90:
		pl.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, false)
	pl.tac.cool = 99.0      # no tactical sprint this time
	for i in 120:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true)
	z0 = pl.position.z
	pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true, true)
	for i in 50:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, false, true)
	ok(tac_slide > absf(pl.position.z - z0) + 0.5, "a slide off the tactical sprint runs further (%.1f m against %.1f)" % [tac_slide, absf(pl.position.z - z0)])
	for i in 60:
		pl.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, false)
	# the air jumps on the real body
	for frame in ["goliath", "nyx", "cipher"]:
		pl.set_jump_frame(frame)
		pl.position = Vector3(0, 0, 0)
		pl.y_vel = 0.0
		pl.grounded = true
		pl.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, true, false)
		var peak_plain := _flight(pl, false)
		pl.position = Vector3(0, 0, 0)
		pl.grounded = true
		pl.y_vel = 0.0
		Feel.jump_tick(pl.jump_ability, 5.0)
		pl.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, true, false)
		var res := _flight(pl, true)
		if frame == "cipher":
			ok(res.air > peak_plain.air + 0.5, "CIPHER: the glide stays up %.1f s against %.1f" % [res.air, peak_plain.air])
		else:
			ok(res.peak > peak_plain.peak + 0.6, "%s: the air jump climbs to %.1f m against %.1f" % [frame.to_upper(), res.peak, peak_plain.peak])
	# sprint-to-fire: the first shot out of a sprint is late
	pl.set_jump_frame("nyx")
	pl.tac.cool = 99.0
	for i in 120:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true)
	var gun = g.gun()
	var mag0: int = gun.mag
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = pl.position + Vector3(0, 1.6, 3)
	var fired_at := -1.0
	var tt := 0.0
	for i in 40:
		pl.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, true)
		g.step(1.0 / 60.0, cam, true, false, 7.0)
		tt += 1.0 / 60.0
		if gun.mag < mag0 and fired_at < 0.0:
			fired_at = tt
	ok(fired_at > 0.05, "the trigger out of a sprint fires after %.2f s" % fired_at)
	ok(Vector2(pl.velocity.x, pl.velocity.z).length() < Player.SPRINT - 0.5, "and firing drops the body out of the sprint")
	g.step(1.0 / 60.0, cam, false, false, 0.0)
	# the kill confirm
	var foe = en.spawn("raider", pl.position + Vector3(3, 0, -4))
	g.grenade_hit(foe.target, 99999.0, foe.target.box.get_center())
	ok(c.confirm_text().begins_with("ELIMINATED  RAIDER GRUNT"), "a kill is confirmed: \"%s\"" % c.confirm_text())
	# the kit row
	var kit: Array = g.close.kit_tiles()
	var glyphs: Array = kit.map(func(k): return String(k.glyph))
	ok(glyphs == ["grenade", "dodge", "jump"], "the kit row: grenade, dodge, jump (%s)" % str(glyphs))
	g.close.step(1.0 / 60.0, cam)
	ok(c.kit.size() == 3, "and the HUD gets it every frame")
	# the super's moment
	g.close.abilities.energy = 999.0
	var cast_ok: bool = g.close.abilities.cast(2)
	ok(not cast_ok or c.super_playing(), "the super lands as a moment on the HUD")
	if cast_ok:
		ok(Engine.time_scale < 1.0, "the world slows for a breath (%.2f)" % Engine.time_scale)
		var waited := 0
		while Engine.time_scale < 1.0 and waited < 120:
			await process_frame
			waited += 1
		ok(Engine.time_scale == 1.0, "and the clock comes back")
	for n in [pl, c, g, en, cam]:
		n.queue_free()
	await process_frame

## one jump to the ground: {peak, air} — pressing again once off the ground when `air_press`
func _flight(pl, air_press: bool) -> Dictionary:
	var peak := 0.0
	var air := 0.0
	var pressed := false
	for i in 600:
		var press := air_press and not pressed and air > 0.25
		if press:
			pressed = true
		pl.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, press, false)
		air += 1.0 / 60.0
		peak = maxf(peak, pl.position.y)
		if pl.grounded and air > 0.1:
			break
	return { "peak": peak, "air": air }

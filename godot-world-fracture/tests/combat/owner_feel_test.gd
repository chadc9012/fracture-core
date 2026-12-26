extends SceneTree
## The owner's Dec 26 code, built as given: the ADS & recoil controller (combat/ads_recoil_controller.gd), the dynamic
## crosshair (player/dynamic_crosshair.gd) and the combat feedback HUD (player/combat_feedback_hud.gd) — his numbers
## checked: the auto rifle's pattern climbs and springs back, ADS takes 0.68 of the kick, bloom 0.45° a shot to 3.2°,
## ADS look 0.62, the crosshair's gap is the spread cone through the FOV and fades to 0.25 down the sights, hit marks
## white / red / gold, at most six damage arcs, an arc on the left for a shooter on the left that stays on it as you turn.
## Run: godot --headless --path . -s tests/combat/owner_feel_test.gd
const AdsRecoil := preload("res://scripts/combat/ads_recoil_controller.gd")
const DynCross := preload("res://scripts/player/dynamic_crosshair.gd")
const Feedback := preload("res://scripts/player/combat_feedback_hud.gd")

var ok := true

class FakeGun extends RefCounted:
	var ads := 0.0
	var aiming := false

func _check(what: String, cond: bool, info := "") -> void:
	print(("PASS " if cond else "FAIL ") + what + ("" if info == "" else "  (" + info + ")"))
	if not cond:
		ok = false

func _burst(c, n: int, gap: float) -> void:
	for i in n:
		c.register_shot()
		for k in int(round(gap / (1.0 / 60.0))):
			c.step(1.0 / 60.0)

func _initialize() -> void:
	await process_frame      # the tree up first: transforms and the viewport's size are live from here
	# --- the recoil pattern: his auto rifle
	var src := FakeGun.new()
	var c = AdsRecoil.new()
	c.ads_source = src
	c.drive_camera = false
	root.add_child(c)
	c.configure("AUTO", 2.0, 0.7)
	_burst(c, 8, 0.11)
	var want := 0.0
	for v in c.recoil_pattern:
		want += (v as Vector2).y
	_check("an 8-shot burst climbs by the pattern (%.1f° of %.1f°)" % [c._current_recoil.y, want], absf(c._current_recoil.y - want) < 1.6)
	_check("bloom grows %.2f° a shot to its cap (%.2f°)" % [c.bloom_per_shot_deg, c.bloom_deg()], absf(c.bloom_deg() - 3.2) < 0.01)
	var hip_spread: float = c.current_spread_deg
	for k in 90:
		c.step(1.0 / 60.0)
	_check("off the trigger it springs back to where the burst began (%.2f°)" % c._current_recoil.length(), c._current_recoil.length() < 0.3)
	_check("the bloom settles", c.bloom_deg() == 0.0 and c._shot_index == 0)
	_check("hip spread is the gun's cone plus the bloom (%.2f°)" % hip_spread, absf(hip_spread - (2.0 + 3.2)) < 0.01)
	# the same burst down the sights: 0.68 of the kick, the tighter cone, the slower look
	src.ads = 1.0
	src.aiming = true
	c.step(0.0)
	var c2 = AdsRecoil.new()
	c2.ads_source = src
	c2.drive_camera = false
	root.add_child(c2)
	c2.configure("AUTO", 2.0, 0.7)
	c2._rng.seed = c._rng.seed
	c._rng.seed = 26
	c2._rng.seed = 26
	c.configure("AUTO", 2.0, 0.7)
	src.ads = 0.0
	c.step(0.0)
	c.register_shot()
	src.ads = 1.0
	c2.step(0.0)
	c2.register_shot()
	_check("down the sights a shot kicks 0.68 as hard (%.2f° vs %.2f°)" % [c2._target_recoil.y, c._target_recoil.y], absf(c2._target_recoil.y / c._target_recoil.y - 0.68) < 0.02)
	c2.step(1.0 / 60.0)
	_check("down the sights the look slows to 0.62", absf(c2.get_look_sensitivity_multiplier() - 0.62) < 0.001)
	_check("down the sights the cone is the aimed one (%.2f°)" % (c2.current_spread_deg - c2.bloom_deg()), absf(c2.current_spread_deg - c2.bloom_deg() - 0.7) < 0.01)
	# the families of his checklist
	var sn = AdsRecoil.new()
	sn.configure("SNIPER")
	var smg = AdsRecoil.new()
	smg.configure("SMG")
	_check("a sniper's single kick is 2.5–3.8°", sn.recoil_pattern[0].y >= 2.5 and sn.recoil_pattern[0].y <= 3.8 and sn.return_speed >= 10.0)
	_check("an SMG jitters wider, blooms more and rewards bursting down the sights", smg.random_jitter_deg.x > 0.18 and smg.bloom_per_shot_deg > 0.45 and smg.ads_recoil_mult < 0.68)
	sn.free()
	smg.free()

	# --- the crosshair: the cone through the camera's FOV
	var cam := Camera3D.new()
	cam.fov = 75.0
	root.add_child(cam)
	var x = DynCross.new()
	root.add_child(x)
	x.build()
	src.ads = 0.0
	src.aiming = false
	var w = AdsRecoil.new()
	w.ads_source = src
	w.drive_camera = false
	root.add_child(w)
	w.configure("AUTO", 2.6, 0.35)
	w.step(0.0)
	x.camera = cam
	x.weapon_controller = w
	for i in 60:
		x._process(1.0 / 60.0)
	var vh: float = x.get_viewport_rect().size.y
	var want_gap := 5.0 + deg_to_rad(2.6) * (vh * 0.5) / tan(deg_to_rad(37.5))
	_check("the hip gap is the 2.6° cone in pixels (%.1f of %.1f px)" % [x.gap(), want_gap], absf(x.gap() - want_gap) < 0.5)
	src.ads = 1.0
	cam.fov = 52.0
	w.step(0.0)
	for i in 60:
		x._process(1.0 / 60.0)
	var ads_gap := 5.0 + deg_to_rad(0.35) * (vh * 0.5) / tan(deg_to_rad(26.0))
	_check("down the sights the ticks close in to the 0.35° cone (%.1f of %.1f px)" % [x.gap(), ads_gap], absf(x.gap() - ads_gap) < 0.5 and x.gap() < want_gap)
	_check("and fade to a quarter", absf(x.tick_top.modulate.a - 0.25) < 0.01)
	w.register_shot()
	w.register_shot()
	src.ads = 0.0
	cam.fov = 75.0
	w.step(0.0)
	x._process(1.0 / 60.0)
	_check("a shot's bloom pushes them out smoothly (no jump: %.1f px a frame)" % (x.gap() - ads_gap), x.gap() > ads_gap and x.gap() < want_gap)

	# --- the hit feedback
	var f = Feedback.new()
	root.add_child(f)
	f.build()
	f.show_hit_marker(false, true)
	_check("a kill's mark is gold and snaps to 1.55", f.hit_marker.modulate.is_equal_approx(f.kill_hit_color) and absf(f.hit_marker.scale.x - 1.55) < 0.01)
	f.show_hit_marker(true, false)
	_check("a crit's is red", f.hit_marker.modulate.is_equal_approx(f.crit_hit_color))
	for i in 20:
		f._process(1.0 / 60.0)
	_check("and it is gone in a fifth of a second", f.hit_marker.modulate.a == 0.0)
	cam.global_transform = Transform3D(Basis(), Vector3.ZERO)     # looking down -z
	f.camera = cam
	f.register_damage_from(Vector3(-20, 0, 0))                     # a shooter to the left
	f._process(1.0 / 60.0)
	var arc = f._arcs.filter(func(a) -> bool: return a.life > 0.0)[0]
	_check("a shooter on the left lights the left of the ring (%.2f rad)" % arc.node.rotation, absf(arc.node.rotation + PI * 0.5) < 0.01)
	cam.rotate_y(PI * 0.5)                                         # turn to face him
	f._process(1.0 / 60.0)
	_check("turn to face him and the arc swings to the top (%.2f rad)" % arc.node.rotation, absf(arc.node.rotation) < 0.01)
	for i in 9:
		f.register_damage_from(Vector3(cos(i * 0.7) * 30.0, 0, sin(i * 0.7) * 30.0))
	_check("at most six arcs at once (%d)" % f.live_arcs(), f.live_arcs() == 6)
	for i in 90:
		f._process(1.0 / 60.0)
	_check("they fade out", f.live_arcs() == 0)

	print("Owner feel test: ", ok)
	quit(0 if ok else 1)

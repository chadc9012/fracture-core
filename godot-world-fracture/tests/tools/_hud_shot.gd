extends Node
## Look-dev for the on-foot HUD's layout alone (touch_controls.gd + board_hud.gd + the GPS dial + a mission line, a
## banner and a toast) over a plain sky — fast under llvmpipe, where a land view takes minutes. OUT=<dir>; run it at
## --resolution 540x1170 (an upright phone) and 1170x540 (sideways). WF_TOUCH=1 adds the phone buttons.
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const Gps := preload("res://scripts/nav/gps.gd")
const OpsHud := preload("res://scripts/mission/ops_hud.gd")

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.55, 0.5)
	add_child(env)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	var c: Control = TouchControls.new()
	host.add_child(c)
	await get_tree().process_frame
	c.set_armed(true)
	# a stand-in for the operator's gunplay: Destiny's three on the weapon card (board_hud.gd reads hud_weapons)
	var fake := GDScript.new()
	fake.source_code = "extends Node\nvar player: Node\nvar guns := [1, 2, 3]\nvar holstered := false\nfunc hud_weapons() -> Array:\n\treturn [{\"i\": 0, \"name\": \"Spearhead Mk-IV\", \"ammo\": \"primary\", \"mag\": 32, \"reserve\": 192, \"current\": true, \"empty\": false, \"category\": \"Assault Rifle\"}, {\"i\": 1, \"name\": \"Long Shot\", \"ammo\": \"special\", \"mag\": 5, \"reserve\": 5, \"current\": false, \"empty\": false, \"category\": \"Sniper Rifle\"}, {\"i\": 2, \"name\": \"Hammer\", \"ammo\": \"heavy\", \"mag\": 0, \"reserve\": 0, \"current\": false, \"empty\": true, \"category\": \"Light Machine Gun\"}]\n"
	fake.reload()
	var gp := Node.new()
	gp.set_script(fake)
	var body := Node.new()
	body.add_to_group("operator_body")
	add_child(body)
	gp.set("player", body)
	gp.add_to_group("gunplay")
	add_child(gp)
	c.weapon_name.text = "Spearhead Mk-IV"
	c.ammo.text = "32 / 192"
	c.show_hull(0.8, 0.0, 0.0, 0.6, 172.0, 60.0)
	c.show_grenade({ "name": "BREACHER FRAG", "charges": 2, "max": 2, "recharge": 0.0, "color": Color(1.0, 0.7, 0.2) })
	# a view's own top row (arrival_view.gd: ← STREET · ✈ FLIGHTS)
	var row := HBoxContainer.new()
	row.position = Vector2(222 if get_viewport().get_visible_rect().size.x < 760.0 else 250, 8)
	row.add_theme_constant_override("separation", 8)
	host.add_child(row)
	for t in [["← STREET", 96], ["✈ FLIGHTS", 110]]:
		var b := Button.new()
		b.text = t[0]
		b.custom_minimum_size = Vector2(t[1], 44)
		row.add_child(b)
	# a view's own line at the top left (scenario_runner.gd: the HUD rule's y)
	var vl := Label.new()
	vl.position = Vector2(16, preload("res://scripts/player/board_hud.gd").view_line_y(get_viewport().get_visible_rect().size.x))
	vl.add_theme_font_size_override("font_size", 15)
	vl.text = "◆ RESCUE · the medic · 140 m"
	host.add_child(vl)
	var g: Control = Gps.new()
	g.area = "North Grove · Verdant Forest"
	host.add_child(g)
	for k in 2:
		var l := Label.new()
		l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		l.offset_left = -356
		l.offset_right = -14
		l.offset_top = [272, 318][k]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 14)
		l.text = ["◆ FRACTURE BREACH · 87 s · held 4%", "◆ THE SPIRE HIVE · 2 / 3 · Hold the zone · 12 m"][k]
		host.add_child(l)
	# nav markers (nav_markers.gd): an event ahead, an objective to the right, the waypoint behind (pinned)
	var NM := preload("res://scripts/nav/nav_markers.gd")
	for m in [[Vector3(-8, 0, -60), "FRACTURE BREACH", Color(0.98, 0.82, 0.35), "event"], [Vector3(30, 0, -25), "B", Color(1.0, 0.35, 0.3), "objective"], [Vector3(10, 0, 140), "Ridge", Color(0.95, 0.3, 0.85), "waypoint"]]:
		var n := Node3D.new()
		add_child(n)
		n.position = m[0]
		NM.mark(n, m[1], m[2], m[3], 0.0)
	NM.attach(host, null, c)
	var oh: Control = OpsHud.new()
	host.add_child(oh)
	oh.setup(null)
	oh.banner("WORLD EVENT", "FRACTURE BREACH  ·  hold the zone", Color(1.0, 0.85, 0.3), 30.0)
	c.toast("Click to aim with the mouse · Esc frees the cursor · P pauses")
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png((out if out != "" else "/tmp") + "/hud_%dx%d.png" % [sz.x, sz.y])
	get_tree().quit()

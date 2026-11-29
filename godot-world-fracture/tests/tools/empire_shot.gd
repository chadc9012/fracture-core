extends Node
## Look-dev for EMPIRE as a scene (autoloads):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x738 res://tests/tools/empire_shot.tscn -- out.png biz|crew|faction [demo]
## "demo" shows a sample empire (the real profile is put back after).
var frames := 0
var out := "user://empire.png"
var _saved := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var f := FileAccess.open("user://profile.json", FileAccess.READ)
	_saved = f.get_as_text() if f else ""
	if args.size() > 2 and args[2] == "demo":
		var Gear = load("res://scripts/gear/gear_store.gd")
		var E = load("res://scripts/life/empire.gd")
		var p: Dictionary = Gear.profile_load()
		p.erase("empire")
		p.nex = 150000
		p.a05_choice = "free"
		var t: float = E.now_s()
		E.buy(p, "noodle-bar", t - 86400 * 2, 9999)
		E.buy(p, "chop-shop", t - 86400 * 4, 9999)
		E.buy(p, "nightclub", t - 86400, 9999)
		E.upgrade(p, "noodle-bar", t - 86400 * 2)
		E.found_crew(p, "Night Saints", "violet", 9999)
		E.hire(p); E.hire(p)
		E.take_turf(p, "neon-slums", 300.0)
		E.take_turf(p, "neon-market", 300.0)
		E.join(p, "resonants", t - 86400 * 9)
		p.nex = 42350
		Gear.profile_save(p)
	var v = load("res://scripts/life/empire_view.gd").new()
	v.tab = args[1] if args.size() > 1 else "biz"
	add_child(v)

func _process(_dt: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		var f := FileAccess.open("user://profile.json", FileAccess.WRITE)
		f.store_string(_saved)
		get_tree().quit()

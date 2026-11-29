extends Node
## Look-dev for HOME & FAMILY as a scene (autoloads):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x738 res://tests/tools/home_shot.tscn -- out.png family|homes [demo]
## "demo" shows a sample family (the real profile is put back after).
var frames := 0
var out := "user://home.png"
var _saved := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var f := FileAccess.open("user://profile.json", FileAccess.READ)
	_saved = f.get_as_text() if f else ""
	if args.size() > 2 and args[2] == "demo":
		var Gear = load("res://scripts/gear/gear_store.gd")
		var Family = load("res://scripts/life/family.gd")
		var p: Dictionary = Gear.profile_load()
		p.erase("life")
		p.nex = 60000
		var d: int = Family.today()
		Family.buy_home(p, "vrd-cabin", 9999)
		Family.move_family(p, "vrd-cabin")
		Family.ask_to_move_in(p, { "id": "zahra", "name": "Zahra Haddad", "age": 35, "job": "trader" }, 72, d - 12)
		Family.have_child(p, d - 4)
		Family.adopt(p, 7, d - 2)
		Family.adopt_pet(p, "horse", d)
		Family.adopt_pet(p, "dog", d)
		Gear.profile_save(p)
	var v = load("res://scripts/life/home_view.gd").new()
	v.tab = args[1] if args.size() > 1 else "family"
	add_child(v)

func _process(_dt: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		var f := FileAccess.open("user://profile.json", FileAccess.WRITE)
		f.store_string(_saved)
		get_tree().quit()

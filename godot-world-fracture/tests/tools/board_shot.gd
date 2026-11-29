extends Node
## Look-dev for the SIDE MISSIONS board as a scene (it needs the autoloads, which --script mode doesn't have):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x738 res://tests/tools/board_shot.tscn -- out.png [nex]
## With a Nex figure, the board is shown for a profile holding that much (the real profile is put back after).
var frames := 0
var out := "user://board.png"
var _saved := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		var f := FileAccess.open("user://profile.json", FileAccess.READ)
		_saved = f.get_as_text() if f else ""
		var Gear = load("res://scripts/gear/gear_store.gd")
		var p: Dictionary = Gear.profile_load()
		p.nex = int(args[1])
		Gear.profile_save(p)
	add_child(load("res://scripts/mission/side_board.gd").new())

func _process(_dt: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		if _saved != "":
			var f := FileAccess.open("user://profile.json", FileAccess.WRITE)
			f.store_string(_saved)
		get_tree().quit()

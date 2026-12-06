extends Node
## The game tour (owner, Dec 5: "i want to see everything"): the whole game opened the way its own menus open it, one
## place per run, a picture of each. Not a test.
##   OUT=x.png SPOT=<spot> [WAIT=90] [FRAMES=40] xvfb-run godot --resolution 1280x720 --path godot-world-fracture \
##     res://tests/tools/_tour_shot.tscn
## SPOT:
##   title                          the title screen as the game opens
##   menu                           the Director (the ☰ MENU's world screen)
##   go:<action>[:<arg>]            main._director_launch, as the Director's LAUNCH does (operator, character, patrol:<land>,
##                                  race, skyways, crucible, raid, strike:rift, drive, life, descent, dungeon:<id>, …)
##   street:<style>:<day|night>     the street hub (nexus, neon, coast)
##   door:<id>[:<style>]            in through one of the street's doors (garage, mall, casino, sports, tower, airport, …)
## WAIT is real seconds after opening (the software renderer here loads slowly); FRAMES the least frames drawn.

func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d

func _ready() -> void:
	var spot := _env("SPOT", "title")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _settle(30, 5.0)
	var parts := spot.split(":")
	var kind := parts[0]
	if kind != "title":
		if main.has_method("_close_title"):
			main._close_title()
		if main.get("creator"):
			main._close_creator()
		await _settle(5, 1.0)
	match kind:
		"menu":
			main._open_director()
		"go":
			main._director_launch(parts[1], parts[2] if parts.size() > 2 else "")
		"street":
			main._open_street(parts.size() < 3 or parts[2] != "day", parts[1] if parts.size() > 1 else "nexus", true)
		"door":
			var style := parts[2] if parts.size() > 2 else "nexus"
			main._open_street(true, style, true)
			await _settle(40, 20.0)
			if main.street:
				main.street._enter_door(parts[1])
	await _settle(int(_env("FRAMES", "40")), float(_env("WAIT", "90")))
	get_viewport().get_texture().get_image().save_png(_env("OUT", "tour.png"))
	print("TOUR wrote ", spot)
	get_tree().quit(0)

## at least `frames` frames and `secs` real seconds
func _settle(frames: int, secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	while n < frames or Time.get_ticks_msec() - t0 < secs * 1000.0:
		await get_tree().process_frame
		n += 1

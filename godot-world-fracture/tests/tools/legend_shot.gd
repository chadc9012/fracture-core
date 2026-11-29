extends Node
## Look-dev for the LEGEND page (legend_view.gd): a demo profile (run it with its own XDG_DATA_HOME — it writes the
## profile), the page PAGE (story / classes / techs / forge) saved to OUT. STRIKE=1 strikes a Legendary first.
##   OUT=x.png PAGE=forge godot --path . res://tests/tools/legend_shot.tscn
const Gear := preload("res://scripts/gear/gear_store.gd")
const Forge := preload("res://scripts/progress/forge.gd")
const LegendView := preload("res://scripts/progress/legend_view.gd")
var _n := 0
var _v: Control

func _ready() -> void:
	var p := Gear.profile_load()
	p["feats"] = { "classes": ["bulwark", "riftwalker"], "techs": ["iron-counter", "last-stand", "clean-slate"], "cls": "bulwark", "counts": {} }
	p["world_story"] = { "points": 340, "global": { "points": 3820, "at": 1 }, "seen": 1 }
	p.erase("forge")
	Forge.state(p)
	for m in Forge.MATERIALS:
		Forge.give(p, m, 24)
	Forge.new_blueprint(p, 11)
	Forge.new_blueprint(p, 57)
	Gear.profile_save(p)
	_v = LegendView.new()
	_v.online = false
	_v.page = OS.get_environment("PAGE") if OS.get_environment("PAGE") != "" else "story"
	add_child(_v)

func _process(_d: float) -> void:
	_n += 1
	if _n == 3 and OS.get_environment("STRIKE") == "1":
		_v.strike(String(Forge.known(Gear.profile_load())[1].id), 0.0)
	if _n == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()

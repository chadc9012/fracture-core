extends Node
## The LIFE panel on each tab with a lived-in profile (two businesses, a crew on two districts, a marriage, the FDI).
## Run: xvfb-run godot --path . --resolution 1280x720 res://tests/tools/life_shot.tscn -- out-prefix
## (writes a scratch profile: run it in a throwaway user dir)

const Life := preload("res://scripts/progress/life.gd")
const LifeView := preload("res://scripts/progress/life_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

var v: Control
var n := 0
var tabs := ["BUSINESSES", "CREW", "FAMILY", "FACTION"]
var out := "/tmp/life"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	var now := int(Time.get_unix_time_from_system())
	var p := { "xp": 30000, "nex": 400000, "callsign": "REAPER" }
	Life.buy(p, "food-truck", now - 5 * 3600)
	Life.buy(p, "cafe", now - 3 * 3600)
	Life.upgrade(p, "food-truck", now - 5 * 3600)
	Life.found_crew(p, "Neon Jackals", "cyan", now - 6 * 3600)
	Life.recruit(p, now - 6 * 3600)
	Life.recruit(p, now - 6 * 3600)
	Life.claim(p, "Market Grid", now - 6 * 3600)
	Life.claim(p, "The Rooftops", now - 6 * 3600)
	for i in 9:
		Life.date(p, "rosa", now - 40 * 86400 + i * 5 * 3600)
	Life.propose(p, "rosa", now - 30 * 86400)
	Life.move(p, "townhouse")
	Life.child(p, now - 20 * 86400)
	Life.join(p, "fdi", now)
	for i in 6:
		Life.serve(p, now)
	Gear.profile_save(p)
	v = LifeView.new()
	add_child(v)

func _process(_d: float) -> void:
	n += 1
	if n % 20 == 0:
		var k := n / 20 - 1
		if k > 0:
			get_viewport().get_texture().get_image().save_png("%s-%s.png" % [out, tabs[k - 1].to_lower()])
		if k >= tabs.size():
			get_tree().quit()
			return
		v.tab = tabs[k]
		v._build()

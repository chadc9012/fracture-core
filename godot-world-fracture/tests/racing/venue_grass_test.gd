extends Node
## Real grass on the race lands on computers (pack_venue.gd _grass; owner, Dec 6: "best graphics now"): the mountain
## grows blades beside the road, never on it, never on the rock faces; the night city grows none.
##   godot --headless --path godot-world-fracture res://tests/racing/venue_grass.tscn
## Prints "venue grass: N failed". (The headless renderer isn't the desktop one: the test turns the grass on by hand.)

const Track := preload("res://scripts/racing/track.gd")
const PackVenue := preload("res://scripts/racing/pack_venue.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var t := Track.new("wsc-mountain-king")
	var v := PackVenue.new()
	add_child(v)
	v.build(t)
	var p := t.at(2600.0)
	var side: Vector3 = v._side(2600.0)
	ok(not v._grass_here(p.x, p.z), "no grass on the road")
	var grown := 0
	for k in range(4, 40):
		var q := p + side * float(k)
		if v._grass_here(q.x, q.z):
			grown += 1
		q = p - side * float(k)
		if v._grass_here(q.x, q.z):
			grown += 1
	ok(grown >= 12, "grass beside it on the gentle ground (%d of 72 spots)" % grown)
	var g := preload("res://scripts/vfx/grass_field.gd").new()
	add_child(g)
	g.setup(v._grass_here, func(x: float, z: float) -> float: return v.terrain_y(Vector3(x, 0.0, z)), Color.DARK_GREEN, Color.YELLOW_GREEN)
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = p + Vector3(0, 2.0, 0)
	cam.current = true
	g._fill(cam.global_position)
	ok(g.multimesh != null and g.multimesh.instance_count > 200, "the field fills round the car (%d clumps)" % (g.multimesh.instance_count if g.multimesh else 0))
	print("venue grass: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)

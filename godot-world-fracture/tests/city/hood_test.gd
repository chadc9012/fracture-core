extends SceneTree
## The hood (owner's list, Dec 5: "a slums district south of Nexus and Neon City"; hood.gd): the Southside bus stands on
## both cities' avenues, and the hood it takes you to is built for each — its own name (the Lowline, Palm Hollow), rows
## of worn houses either side of a cracked road, the corner store, the court, the vacant lot's burn barrel, people out,
## and every ENTER answering; the way out is the bus.
##   godot --path godot-world-fracture --script res://tests/city/hood_test.gd   (needs a display: xvfb-run)
## Prints "hood: N failed".

const InteriorView := preload("res://scripts/city/interior_view.gd")
const Hood := preload("res://scripts/city/hood.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# the bus stop on the avenue, for Nexus City and Neon City (read from the source: the street needs the game's autoloads)
	var src := FileAccess.get_file_as_string("res://scripts/city/street_slice.gd")
	ok(src.contains('"id": "hood", "label": "SOUTHSIDE BUS · THE LOWLINE"') and src.contains('"style": "nexus" }'), "Nexus City's avenue has the Southside bus to the Lowline")
	ok(src.contains('"id": "hood", "label": "SOUTHSIDE BUS · PALM HOLLOW"'), "Neon City's avenue has the Southside bus to Palm Hollow")
	ok(preload("res://scripts/city/interiors.gd").DOORS.has("hood"), "the street's door opens the hood")
	for style in ["nexus", "neon"]:
		var v = InteriorView.new()
		v.kind = "hood"
		v.style = style
		root.add_child(v)
		for i in 3:
			await process_frame
		var name := String(Hood.NAME[style])
		ok(Hood.title(style).begins_with(name), "%s: it's %s" % [style, name])
		ok(int(v.data.get("houses", 0)) >= 24, "%s: rows of houses either side (%d)" % [style, int(v.data.get("houses", 0))])
		var ids := {}
		for s in v.spots:
			ids[String(s.id)] = s
		for id in ["exit", "store", "hoops", "barrel"]:
			ok(ids.has(id), "%s: the %s is there" % [style, id])
		ok(v.room.size.y > 150.0, "%s: a long road to walk (%.0f m)" % [style, v.room.size.y])
		# every ENTER but the bus answers with something
		for id in ["store", "hoops", "barrel"]:
			ok(Hood.use(v, id), "%s: ENTER at the %s does something" % [style, id])
		var crowd := 0
		for m in v.find_children("*", "MultiMeshInstance3D", true, false):
			crowd += (m as MultiMeshInstance3D).multimesh.instance_count if (m as MultiMeshInstance3D).multimesh else 0
		ok(crowd >= 20, "%s: people out on the street (%d)" % [style, crowd])
		v.queue_free()
		await process_frame
	print("hood: %d failed" % failed)
	quit(1 if failed else 0)

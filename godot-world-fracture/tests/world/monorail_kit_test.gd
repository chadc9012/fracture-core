extends SceneTree
## monorail_kit.gd: one MultiMesh per part, even spacing, the right counts for a 300 m avenue. "monorail: N failed"
const K := preload("res://scripts/world/monorail_kit.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var r: Dictionary = K.build(host, -11.0, 13.0, -150.0, 150.0)
	ok(r.counts.girders == 30 and r.counts.piers == 10 and r.counts.gantries == 3, "300 m: 30 girders, 10 piers, 3 gantries %s" % str(r.counts))
	ok(r.parts.size() == 4, "four MultiMeshes = four draw calls for the whole spine")
	var z0: float = r.xforms.girders[0].origin.z
	var z1: float = r.xforms.girders[1].origin.z
	ok(absf((z1 - z0) - 10.0) < 0.001, "girders butt end to end (10 m apart: %s -> %s)" % [z0, z1])
	ok(absf(r.xforms.piers[1].origin.z - r.xforms.piers[0].origin.z - 30.0) < 0.001, "piers every 30 m")
	var aabb: AABB = (r.parts.Gantries.multimesh.mesh as Mesh).get_aabb()
	ok(aabb.size.x > 21.0 and aabb.size.x < 23.0 and aabb.size.y > 1.5, "the gantry spans the avenue (%s)" % str(aabb.size))
	var pm: AABB = (r.parts.Piers.multimesh.mesh as Mesh).get_aabb()
	ok(absf(pm.size.y - 12.4) < 0.6, "a pier reaches the ground from the deck (%s)" % str(pm.size.y))
	print("monorail: %d failed" % failed)
	quit(failed)

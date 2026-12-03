extends SceneTree
## Contact shadows (scripts/vfx/contact_shadow.gd): a soft patch under a person, a car the size of its footprint, street
## furniture; once each (asking again returns the same one); alpha-blended, not a multiply (the Mobile renderer's
## scaled colour buffer turned a multiply into hard black squares); a CharacterRig gets one when it is built.
##   godot --headless --path . --script res://tests/vfx/contact_shadow_test.gd

const CS := preload("res://scripts/vfx/contact_shadow.gd")
const CharacterRig := preload("res://scripts/character/character_rig.gd")
const NpcStreet := preload("res://scripts/npc/npc_street.gd")
const People := preload("res://scripts/npc/people.gd")

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok:
		fails += 1

func _init() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var p := Node3D.new()
	root.add_child(p)
	var a := CS.person(p)
	check("a patch under a person", a != null and a.get_parent() == p and absf(a.position.y) < 0.05)
	check("only one", CS.person(p) == a and p.get_children().filter(func(c): return c.name == "ContactShadow").size() == 1)
	check("alpha-blended, not a multiply", (a.material_override as ShaderMaterial).shader.code.contains("blend_mix") and not (a.material_override as ShaderMaterial).shader.code.contains("blend_mul"))
	var car := Node3D.new()
	root.add_child(car)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.9, 1.3, 4.5)
	body.mesh = bm
	body.position = Vector3(0, 0.8, 0.2)
	car.add_child(body)
	var c := CS.car(car)
	var sz: Vector2 = (c.mesh as PlaneMesh).size
	check("a car's patch covers its footprint and a little more (%s)" % str(sz), sz.x > 1.9 and sz.x < 3.0 and sz.y > 4.5 and sz.y < 5.8 and absf(c.position.z - 0.2) < 0.01)
	var bench := Node3D.new()
	root.add_child(bench)
	var b := CS.pad(bench, Vector2(1.8, 0.7))
	check("street furniture gets one, only near the camera", b != null and b.visibility_range_end < 60.0)
	var strip := CS.strip(root, Vector3(14.3, 0.186, 0), Vector2(1.4, 260.0), true)
	check("a strip along a wall's foot", strip != null and (strip.mesh as PlaneMesh).size == Vector2(1.4, 260.0))
	var rig := CharacterRig.new()
	root.add_child(rig)
	rig.build(NpcStreet.look_for(People.by_id("marcus")))
	check("a built character stands on one", rig.get_node_or_null("ContactShadow") != null)
	rig.build(NpcStreet.look_for(People.by_id("rosa")))
	check("and still one after a rebuild", rig.get_children().filter(func(n): return n.name == "ContactShadow").size() == 1)
	print("contact shadow test: %d failed" % fails)
	quit(1 if fails > 0 else 0)

extends Node
## The owner's Destiny-style gear spec (Dec 25) where the game didn't have it yet: elemental shields (the matching element
## strips them ×2 and pops them in a burst that hurts what's near), the perk buffs the HUD shows, the engram that pops out
## of a foe glowing in its rarity's colour and is picked up by walking over it, the enemies' 0.5 s tell before a burst.
## Run: godot --headless --path . res://tests/gear/gear_spec.tscn

const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Weapons := preload("res://scripts/combat/weapons.gd")
const EngramDrop := preload("res://scripts/gear/engram_drop.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")

var fails := 0
func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _ready() -> void:
	# --- an elemental shield
	var t := Gunplay.Target.new(AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.8, 0.8)), 100.0)
	t.shield_max = 40.0
	t.shield = 40.0
	t.shield_element = "VOLT"
	check("a Volt gun matches a Volt shield (old name ARC too)", Gunplay.shield_matches(t, "VOLT") and Gunplay.shield_matches(t, "ARC"))
	check("a Thermal gun doesn't", not Gunplay.shield_matches(t, "THERMAL"))
	var plain := t.take(10.0, true, 1.5)
	t.shield = 40.0
	var matched := t.take(10.0, true, 3.0)
	check("the matching element strips the shield twice as fast (%.0f vs %.0f)" % [float(matched.shield), float(plain.shield)], absf(float(matched.shield) - 2.0 * float(plain.shield)) < 0.01)
	var gp: Node3D = Gunplay.new()
	add_child(gp)
	var near := Gunplay.Target.new(AABB(Vector3(1.6, 0, -0.4), Vector3(0.8, 1.8, 0.8)), 100.0)
	var far := Gunplay.Target.new(AABB(Vector3(20, 0, 0), Vector3(0.8, 1.8, 0.8)), 100.0)
	gp.targets.append(t)
	gp.targets.append(near)
	gp.targets.append(far)
	gp.shield_burst(t, "VOLT")
	check("the burst hurts a foe beside it (%.0f hp left) and stuns it (Volt)" % near.hp, near.hp < 100.0 and near.stun > 0.0)
	check("and not one 20 m off", far.hp == 100.0)
	# --- the perk buffs on the HUD
	var g := Weapons.Gun.new("AUTO")
	g.perks = ["rampage", "outlaw"]
	g.on_kill(true)
	g.on_kill(false)
	var names := g.active_buffs().map(func(b): return String(b.name))
	check("two kills, one a headshot: Rampage ×2 and Outlaw show (%s)" % ", ".join(names), "Rampage" in names and "Outlaw" in names and int(g.active_buffs()[0].stacks) == 2)
	g._tick(7.0)
	check("and run out", g.active_buffs().is_empty())
	# --- an engram pops out of the foe and is picked up by walking over it
	var who := Node3D.new()
	add_child(who)
	who.global_position = Vector3(30, 0, 0)
	var e: Node3D = EngramDrop.new()
	add_child(e)
	e.launch(Vector3(0, 0, 0), "legendary", who, func(_x: float, _z: float) -> float: return 0.0)
	var top := 0.0
	for i in 180:
		e.step(1.0 / 60.0)
		top = maxf(top, e.position.y)
	check("it pops up out of the foe (%.1f m) and comes down to hover" % top, top > 1.5 and e.settled and e.position.y > 0.5 and e.position.y < 1.3)
	check("glowing in its rarity's colour (Legendary purple)", EngramDrop.colour("legendary").b > 0.8 and EngramDrop.colour("exotic").r > 0.9 and EngramDrop.colour("rare").b > 0.9)
	var got := [false]
	e.picked.connect(func(_r: String) -> void: got[0] = true)
	who.global_position = e.global_position + Vector3(2.0, -0.9, 0)
	for i in 120:
		if not is_instance_valid(e) or got[0]:
			break
		e.step(1.0 / 60.0)
	check("walking up to it, it drifts in and is picked up", got[0])
	# --- the enemies' tell
	check("a gunner's burst waits half a second behind a muzzle glint", is_equal_approx(Enemies.TELL_S, 0.5))
	# --- first person: the camera at the eyes, the body off the camera's layers, the gun kept
	var op: Node3D = preload("res://scripts/player/operator_player.gd").new()
	add_child(op)
	var c3 := Camera3D.new()
	add_child(c3)
	op.attach_camera(c3)
	op.set_first_person(true)
	op.cam_yaw = 0.0
	op.cam_pitch = 0.2
	op._place_camera(1.0)
	var eye_y: float = op.position.y + 1.55
	check("first person: the camera at the eyes (%.2f m up), looking where the look points" % c3.position.y, absf(c3.position.y - eye_y) < 0.1 and Vector2(c3.position.x - op.position.x, c3.position.z - op.position.z).length() < 0.3 and absf(c3.rotation.x - 0.2) < 0.01)
	check("and the body is off its layers", (c3.cull_mask & op.FP_LAYER) == 0)
	op.set_first_person(false)
	op._place_camera(1.0)
	check("third person again: the camera back behind", Vector2(c3.position.x - op.position.x, c3.position.z - op.position.z).length() > 1.0 and (c3.cull_mask & op.FP_LAYER) != 0)
	# --- the energy shield: a hit lights it where it struck, then it fades back out
	var sh: MeshInstance3D = preload("res://scripts/vfx/energy_shield.gd").make(Vector3(0.8, 1.8, 0.8), Color(0.4, 0.9, 1.0))
	add_child(sh)
	check("an enemy's shield shell is unseen until struck", not sh.visible)
	sh.flash_at(Vector3(0.3, 1.2, 0.4), 0.7)
	check("a hit lights it at the point struck", sh.visible and sh.mat.get_shader_parameter("hit_pos") == Vector3(0.3, 1.2, 0.4))
	for i in 40:
		sh._process(1.0 / 60.0)
	check("and it fades back out", not sh.visible)
	print("gear_spec: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)

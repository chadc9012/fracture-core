extends RefCounted
## The Goliath's guns at Fort Kessler (owner, Nov 23: "tanks ... military", the Fort Zancudo frames). The same gunnery
## as the city's tank (street_slice.gd _arm_tank / _gunner): the Turret node goes under a pivot so it can traverse and
## swings toward where the camera looks (a one-mesh tank aims from an unseen pivot on its roof instead); CANNON fires a shell (1.7 s reload), MISSILES fires the four-tube pod at the
## foe nearest the crosshair (7 s to reload). The rounds fly and burst through gunplay's ordnance (heavy_weapons.gd),
## which hurts the garrison like any blast.

const Sound := preload("res://scripts/audio/sound.gd")

const CANNON_RELOAD := 1.7
const MISSILE_RELOAD := 7.0
const TRAVERSE := 2.2          # rad/s

var turret: Node3D
var info := {}
var cannon_cd := 0.0
var missile_cd := 0.0
var missiles_left := 4
var shots := 0

## split the turret off the hull (once per tank; kept on the node's meta). False if the model has none.
func arm(c: Node3D) -> bool:
	cannon_cd = 0.0
	missile_cd = 0.0
	missiles_left = 4
	if c.has_meta("turret_pivot"):
		turret = c.get_meta("turret_pivot")
		info = c.get_meta("turret_info")
		return is_instance_valid(turret)
	var t := c.find_child("Turret", true, false) as Node3D
	if t == null:
		return _arm_hull(c)
	var box := _world_aabb(t)
	if box.size.length() < 0.1:
		turret = null
		return false
	var f: Vector3 = -c.global_transform.basis.z
	f = Vector3(f.x, 0, f.z).normalized()
	var ctr := box.get_center()
	var pivot := Node3D.new()
	pivot.name = "TurretPivot"
	t.get_parent().add_child(pivot)
	pivot.global_position = Vector3(ctr.x, box.position.y, ctr.z)
	t.reparent(pivot, true)
	var reach := 0.0
	for i in 8:
		reach = maxf(reach, (box.get_endpoint(i) - pivot.global_position).dot(f))
	var side := f.cross(Vector3.UP).normalized()
	var half_w := 0.0
	for i in 8:
		half_w = maxf(half_w, absf((box.get_endpoint(i) - pivot.global_position).dot(side)))
	info = { "reach": reach, "h": box.size.y * 0.55, "top": box.size.y, "half_w": half_w }
	c.set_meta("turret_pivot", pivot)
	c.set_meta("turret_info", info)
	turret = pivot
	return true

## a tank in one mesh (the Meshy Goliath has no separate Turret node): the gun sight rides an unseen pivot on the hull
## roof, so the shells still go where the camera looks while the model stays whole
func _arm_hull(c: Node3D) -> bool:
	var box := _world_aabb(c)
	if box.size.length() < 0.1:
		turret = null
		return false
	var f: Vector3 = -c.global_transform.basis.z
	f = Vector3(f.x, 0, f.z).normalized()
	var ctr := box.get_center()
	var pivot := Node3D.new()
	pivot.name = "GunPivot"
	c.add_child(pivot)
	pivot.global_position = Vector3(ctr.x, box.position.y + box.size.y * 0.55, ctr.z)
	var half_len := 0.0
	var half_w := 0.0
	var side := f.cross(Vector3.UP).normalized()
	for i in 8:
		var e := box.get_endpoint(i) - ctr
		half_len = maxf(half_len, e.dot(f))
		half_w = maxf(half_w, absf(e.dot(side)))
	info = { "reach": half_len * 0.9, "h": box.size.y * 0.25, "top": box.size.y * 0.45, "half_w": half_w * 0.6 }
	c.set_meta("turret_pivot", pivot)
	c.set_meta("turret_info", info)
	turret = pivot
	return true

## each frame at the wheel: traverse, then the buttons. `foes`: enemies.gd rows (the pod's lock); `obstacles`: the
## base's boxes (where the crosshair's line stops)
func step(dt: float, c: Node3D, speed_ref: RefCounted, cam: Camera3D, controls: Node, ordnance: Node3D, obstacles: Array, foes: Array) -> void:
	if turret == null or not is_instance_valid(turret):
		return
	cannon_cd = maxf(0.0, cannon_cd - dt)
	if missiles_left < 4:
		missile_cd -= dt
		if missile_cd <= 0.0:
			missiles_left = 4
			Sound.sfx("tank_reload", -8.0, 0.02)
	# where the crosshair points: the first box or the ground along the camera's line, else 250 m out
	var cf: Vector3 = -cam.global_transform.basis.z
	var from: Vector3 = cam.global_position
	var best := 250.0
	for b in obstacles:
		var bb: AABB = b
		var p: Variant = bb.intersects_ray(from, cf)
		if p != null:
			var d := from.distance_to(p)
			if d > 4.0 and d < best:
				best = d
	if cf.y < -0.01:
		var dg := from.y / -cf.y
		if dg > 4.0 and dg < best:
			best = dg
	var aim := from + cf * best
	var f: Vector3 = -c.global_transform.basis.z
	f = Vector3(f.x, 0, f.z).normalized()
	var to := Vector3(aim.x - turret.global_position.x, 0, aim.z - turret.global_position.z)
	if to.length() > 0.5:
		var want := f.signed_angle_to(to.normalized(), Vector3.UP)
		var dd := angle_difference(turret.rotation.y, want)
		turret.rotation.y += clampf(dd, -TRAVERSE * dt, TRAVERSE * dt)
	var tf := f.rotated(Vector3.UP, turret.rotation.y)
	var muzzle: Vector3 = turret.global_position + tf * float(info.reach) + Vector3.UP * float(info.h)
	var flat := Vector2(aim.x - muzzle.x, aim.z - muzzle.z).length()
	var elev := clampf(atan2(aim.y - muzzle.y, maxf(flat, 1.0)), -0.2, 0.35)
	var dir := (tf * cos(elev) + Vector3.UP * sin(elev)).normalized()
	ordnance.skip_box = -1
	if controls.cannon() and cannon_cd <= 0.0:
		cannon_cd = CANNON_RELOAD
		ordnance.fire_shell(muzzle, dir)
		shots += 1
		# the hull rocks back on the shot
		if absf(speed_ref.speed) < 6.0:
			speed_ref.speed -= 1.2 * signf(tf.dot(f))
	if controls.take_missiles():
		if missiles_left > 0:
			var side := tf.cross(Vector3.UP).normalized()
			var base: Vector3 = turret.global_position + Vector3.UP * float(info.top) * 0.95 - tf * 0.4
			var pods: Array = []
			for k in missiles_left:
				var sgn := -1.0 if k % 2 == 0 else 1.0
				pods.append(base + side * sgn * float(info.half_w) * 0.85 + Vector3.UP * 0.25 * float(k / 2))
			ordnance.fire_missiles(pods, Vector3.UP * 0.8 + tf * 0.4, aim, _lock(muzzle, dir, foes, controls))
			missiles_left = 0
			missile_cd = MISSILE_RELOAD
		else:
			Sound.sfx("dry", -4.0)
	var can := "CANNON ▮ READY" if cannon_cd <= 0.0 else "CANNON %d%%" % int(100.0 * (1.0 - cannon_cd / CANNON_RELOAD))
	var pod := "●".repeat(missiles_left) + "○".repeat(4 - missiles_left)
	if missiles_left == 0:
		pod += " %d%%" % int(100.0 * (1.0 - missile_cd / MISSILE_RELOAD))
	if controls.ammo:
		controls.ammo.text = "%s   MISSILES %s   %d km/h" % [can, pod, int(absf(speed_ref.speed) * 3.6)]

## the pod's lock: the live soldier nearest the barrel's line inside 25°, out to 140 m
func _lock(from: Vector3, dir: Vector3, foes: Array, controls: Node) -> Variant:
	var pick: Variant = null
	var best := deg_to_rad(25.0)
	for e in foes:
		if not e.target.alive():
			continue
		var v: Vector3 = (e.target.box as AABB).get_center() - from
		if v.length() > 140.0 or v.length() < 4.0:
			continue
		var a := dir.angle_to(v)
		if a < best:
			best = a
			pick = e.target
	if pick != null:
		controls.toast("LOCKED")
	return pick

func _world_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var list: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		list.append(n)
	for mi: MeshInstance3D in list:
		var b: AABB = mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

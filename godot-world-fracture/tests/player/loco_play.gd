extends Node3D
## Captured locomotion (owner, Dec 3: Mixamo walk / run / sprint): the operator's body blends the rifle 8-way set by
## pace and direction — standing plays the rifle idle, walking forward the walk, back-pedalling the walk backward, a
## side-step the strafe, a run the run and a sprint the sprint; the legs really move (the thigh swings through the
## cycle), and a crouch hands the legs to the captured crouch.
const Player := preload("res://scripts/player/operator_player.gd")
const MoveClips := preload("res://scripts/character/move_clips.gd")
const DT := 1.0 / 60.0
var ok := true
var op: Node3D

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _ready() -> void:
	# the weights alone
	var w: Dictionary = Player.loco_weights(0.0, false, 1, 0)
	_check("standing is all idle", is_equal_approx(float(w.loco_idle), 1.0))
	w = Player.loco_weights(1.4, false, 1, 0)
	_check("a walk forward is the walk", float(w.loco_walk) > 0.9, str(w))
	w = Player.loco_weights(1.4, false, -1, 0)
	_check("a back-pedal is the walk backward", float(w.loco_walk_back) > 0.9, str(w))
	w = Player.loco_weights(1.4, false, 0, -1)
	_check("a step left is the left strafe", float(w.loco_strafe_left) > 0.9, str(w))
	w = Player.loco_weights(1.4, false, 0.7, 0.7)
	_check("a diagonal blends walk and strafe", absf(float(w.loco_walk) - float(w.loco_strafe_right)) < 0.01 and float(w.loco_walk) > 0.4, str(w))
	w = Player.loco_weights(5.0, false, 1, 0)
	_check("a run is the run", float(w.loco_run) > 0.9, str(w))
	w = Player.loco_weights(7.2, true, 1, 0)
	_check("a sprint is the sprint", float(w.loco_sprint) > 0.99, str(w))
	var total := 0.0
	for k in w:
		total += float(w[k])
	_check("the weights sum to one", is_equal_approx(total, 1.0), str(total))

	for n in ["loco_idle", "loco_walk", "loco_walk_back", "loco_strafe_left", "loco_strafe_right", "loco_run", "loco_run_back", "loco_sprint"]:
		_check("clip %s imported" % n, MoveClips.has(n) and MoveClips.length_of(n) > 0.3, "%.2fs" % MoveClips.length_of(n))

	op = Player.new()
	add_child(op)
	op.build()
	op.parkour = true
	op.bounds = Rect2(-200, -200, 400, 400)
	op.ground_at = func(_x: float, _z: float) -> float: return 0.0
	op.cam_yaw = 0.0
	op.armed_pose = true   # gun out: the rifle set's whole body (unarmed, the idle and the arms stay the body's own)
	await get_tree().process_frame
	_check("the body has the action layer and the skeleton", op.rig != null and op.rig.action != null and op.rig.skeleton != null)
	await _phase("idle", Vector2.ZERO, false, "loco_idle")
	await _phase("walk", Vector2(0, 0.45), false, "loco_walk")
	await _phase("run", Vector2(0, 1), false, "loco_run")
	await _phase("sprint", Vector2(0, 1), true, "loco_sprint")
	# no gun out: the arms stay the body's own swing, the standing idle too
	op.armed_pose = false
	var sk: Skeleton3D = op.rig.skeleton
	for i in 60:
		op.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
		await get_tree().process_frame
	_check("unarmed, standing leaves the body's own idle", float(op.rig.action.locomotion_weights().loco_idle) < 0.01)
	# the crouch takes the legs back
	for i in 60:
		op.step(DT, Vector2(0, 0.5), Vector2.ZERO, false, false, true)
		await get_tree().process_frame
	_check("a crouch hands the legs to the captured crouch", not op.rig.action.locomotion_on() and op.rig.action.mocap_name().begins_with("crouch"), op.rig.action.mocap_name())
	get_tree().quit(0 if ok else 1)

## holds the stick for 1.5 s; checks the dominant blended clip and that the left thigh swings (moving gaits)
func _phase(label: String, stick: Vector2, sprint: bool, want: String) -> void:
	var sk: Skeleton3D = op.rig.skeleton
	var thigh := sk.find_bone("mixamorig_LeftUpLeg")
	var lo := INF
	var hi := -INF
	for i in 90:
		op.step(DT, stick, Vector2.ZERO, false, sprint, false)
		await get_tree().process_frame
		if i > 45 and thigh >= 0:
			var q := sk.get_bone_pose_rotation(thigh)
			var ang := (q * Vector3(0, -1, 0)).z
			lo = minf(lo, ang)
			hi = maxf(hi, ang)
	var lw: Dictionary = op.rig.action.locomotion_weights()
	var best := ""
	for k in lw:
		if best == "" or float(lw[k]) > float(lw[best]):
			best = k
	var sp := Vector2(op.velocity.x, op.velocity.z).length()
	_check("%s plays %s" % [label, want], op.rig.action.locomotion_on() and best == want, "best %s  speed %.2f  %s" % [best, sp, str(lw)])
	if want != "loco_idle":
		_check("%s swings the thigh" % label, hi - lo > 0.25, "swing %.2f" % (hi - lo))

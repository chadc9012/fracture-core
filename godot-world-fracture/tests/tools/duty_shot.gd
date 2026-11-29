extends Node
## Look-dev for Fort Kessler's duties (fort_duty.gd): an enlisted operator in uniform with the fire team at the barracks'
## DUTY ROSTER, and the roster open. Usage: godot --path . res://tests/tools/duty_shot.tscn -- out_prefix
const FortView := preload("res://scripts/military/fort_view.gd")
const FortDuty := preload("res://scripts/military/fort_duty.gd")
var _n := 0
var _v: Control
var _out := ""

func _process(_d: float) -> void:
	_n += 1
	if _n == 1:
		_out = OS.get_cmdline_user_args()[0]
		_v = FortView.new()
		add_child(_v)
	if _n == 5:
		_v.set_process(false)
		_v.controls.scripted = true
		_v.soldier = { "army": { "rank": 4 } }
		_v.duty.uniform()
		_v.duty.start("patrol")
		_v.enemies.hull = 1e9
		_v.operator.position = FortDuty.BOARD + Vector3(1.0, 0, 7.0)
		_v.operator.heading = 0.0
		_v.operator.cam_yaw = PI * 0.92
		_v.operator.position += Vector3(0, 0, 0)
		_v.duty._fall_in()
	if _n > 5 and _n < 60:
		_v._process(0.016)
	if _n == 60:
		get_viewport().get_texture().get_image().save_png("%s-squad.png" % _out)
		_v.duty.open_board()
	if _n == 66:
		get_viewport().get_texture().get_image().save_png("%s-roster.png" % _out)
		get_tree().quit()

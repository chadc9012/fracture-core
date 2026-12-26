extends Control
## The owner's dynamic crosshair (Dec 26, docs/reference/owner-code-dec26/dynamic_crosshair.md), built as given: four
## ticks round a centre pip, pushed out by the weapon's spread cone projected through the camera's vertical FOV
## (current_spread_deg → pixels), smoothed, clamped, and faded down the sights (ads_blend).
## (game) the node is the HUD's crosshair (touch_controls.gd): anchored at the screen centre, it builds its own ticks
## and dot (a dark outline under each, readable on sand and snow) when none are wired, and with no weapon controller
## (a turret, a vehicle gun) it holds the ticks at the hip gap.

@export var camera: Camera3D
@export var weapon_controller: Node # Expects current_spread_deg (float) and ads_blend (float)

@export var tick_top: Control
@export var tick_bottom: Control
@export var tick_left: Control
@export var tick_right: Control
@export var center_dot: Control

@export var min_gap_px: float = 5.0
@export var max_gap_px: float = 180.0
@export var ads_tick_alpha: float = 0.25
@export var smooth_speed: float = 20.0

var _current_gap: float = 16.0

## (game) the ticks and dot, white with a dark rim, when the scene did not wire its own
func build(tick_len := 9.0, tick_w := 2.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tick_top == null:
		tick_top = _tick(Vector2(tick_w, tick_len))
		tick_bottom = _tick(Vector2(tick_w, tick_len))
		tick_left = _tick(Vector2(tick_len, tick_w))
		tick_right = _tick(Vector2(tick_len, tick_w))
	if center_dot == null:
		center_dot = _tick(Vector2(3.0, 3.0))
		center_dot.position = -center_dot.size * 0.5
	_apply_tick_positions(_current_gap)

func _tick(sz: Vector2) -> Control:
	var rim := ColorRect.new()
	rim.color = Color(0, 0, 0, 0.45)
	rim.size = sz + Vector2(2, 2)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0.9)
	c.size = sz
	c.position = Vector2(1, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.add_child(c)
	add_child(rim)
	return rim

func _process(delta: float) -> void:
	if camera == null or weapon_controller == null or not is_instance_valid(weapon_controller):
		# (game) no gun feeding it: the ticks rest at the hip gap
		_current_gap = lerpf(_current_gap, 16.0, clampf(delta * smooth_speed, 0.0, 1.0))
		_apply_tick_positions(_current_gap)
		_apply_ads_fade(0.0)
		return

	var spread_deg: float = float(weapon_controller.get("current_spread_deg"))
	var ads_blend: float = float(weapon_controller.get("ads_blend"))

	var viewport_h := get_viewport_rect().size.y
	var half_fov_rad := deg_to_rad(maxf(camera.fov * 0.5, 1.0))
	var px_per_rad := (viewport_h * 0.5) / maxf(tan(half_fov_rad), 0.001)

	var target_gap := clampf(min_gap_px + deg_to_rad(spread_deg) * px_per_rad, min_gap_px, max_gap_px)
	_current_gap = lerpf(_current_gap, target_gap, clampf(delta * smooth_speed, 0.0, 1.0))

	_apply_tick_positions(_current_gap)
	_apply_ads_fade(ads_blend)

func _apply_tick_positions(gap: float) -> void:
	if tick_top:
		tick_top.position = Vector2(-tick_top.size.x * 0.5, -gap - tick_top.size.y)
	if tick_bottom:
		tick_bottom.position = Vector2(-tick_bottom.size.x * 0.5, gap)
	if tick_left:
		tick_left.position = Vector2(-gap - tick_left.size.x, -tick_left.size.y * 0.5)
	if tick_right:
		tick_right.position = Vector2(gap, -tick_right.size.y * 0.5)

func _apply_ads_fade(ads_blend: float) -> void:
	var tick_alpha := lerpf(1.0, ads_tick_alpha, clampf(ads_blend, 0.0, 1.0))
	for t in [tick_top, tick_bottom, tick_left, tick_right]:
		if t:
			t.modulate.a = tick_alpha
	if center_dot:
		center_dot.modulate.a = lerpf(1.0, 0.85, clampf(ads_blend, 0.0, 1.0))

## (game) the gap the ticks sit at now, in pixels from the centre
func gap() -> float:
	return _current_gap

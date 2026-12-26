extends Control
## The owner's combat feedback HUD (Dec 26, docs/reference/owner-code-dec26/combat_feedback_hud.md), built as given:
## a hit marker over the crosshair that snaps up on a confirmed hit and fades (white body, red crit, gold kill), and a
## ring of pooled damage arcs that point at where each hit came from in the world — turning keeps an arc on its shooter —
## a new hit near an existing arc refreshing it rather than stacking.
## (game) the HUD (touch_controls.gd) makes it: `build()` makes the X marker (four diagonal ticks, drawn) and a white arc
## texture for the indicators when the scene wires none; `show_hit_marker` also takes a tint (a shield hit's blue,
## Dec 3's tiers) and a shield-broken ring; the camera is the play camera, handed over by gunplay each frame.

@export var camera: Camera3D
@export var hit_marker: Control
@export var damage_ring_pivot: Control
@export var indicator_texture: Texture2D # Curved arc/chevron pointing outward/up
@export var ring_radius_px: float = 135.0
@export var max_indicators: int = 6

@export var normal_hit_color := Color(1.0, 1.0, 1.0, 1.0)
@export var crit_hit_color := Color(1.0, 0.25, 0.25, 1.0)
@export var kill_hit_color := Color(1.0, 0.82, 0.25, 1.0)

class DamageArc:
	var node: TextureRect
	var world_pos: Vector3
	var life: float = 0.0
	var max_life: float = 0.9

var _arcs: Array[DamageArc] = []
var _hit_timer: float = 0.0
var _hit_duration: float = 0.16
var _ring := 0.0          # (game) the shield-broken ring's time left

## (game) the marker and the ring's arcs when the scene wired none
func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hit_marker == null:
		hit_marker = Control.new()
		hit_marker.size = Vector2(44, 44)
		hit_marker.position = -hit_marker.size * 0.5
		hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hit_marker.draw.connect(_draw_x)
		add_child(hit_marker)
	if damage_ring_pivot == null:
		damage_ring_pivot = Control.new()
		damage_ring_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(damage_ring_pivot)
		move_child(damage_ring_pivot, 0)
	if indicator_texture == null:
		indicator_texture = arc_texture()
	_ready()

func _draw_x() -> void:
	var c := hit_marker.size * 0.5
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var dn: Vector2 = d.normalized()
		hit_marker.draw_line(c + dn * 7.0, c + dn * 17.0, Color(0, 0, 0, 0.55), 4.6)
		hit_marker.draw_line(c + dn * 7.0, c + dn * 17.0, Color.WHITE, 2.6)
	if _ring > 0.0:
		var k := _ring / 0.3
		var r := lerpf(14.0, 30.0, 1.0 - k)
		hit_marker.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, k), 3.0, true)

## (game) a white arc, bright at its middle and soft at its ends, 44 × 24, its curve bowed outward (up)
static func arc_texture() -> Texture2D:
	var w := 88
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var centre := Vector2(w * 0.5, h * 3.2)
	var r0 := h * 2.55
	var r1 := h * 2.95
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(centre)
			var band := clampf(minf(d - r0, r1 - d) / 3.0, 0.0, 1.0)
			var ends := clampf(1.0 - absf(p.x - w * 0.5) / (w * 0.5), 0.0, 1.0)
			var a := band * pow(ends, 0.6)
			if a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hit_marker:
		hit_marker.modulate.a = 0.0
		hit_marker.pivot_offset = hit_marker.size * 0.5

	if damage_ring_pivot and indicator_texture and _arcs.is_empty():
		for i in range(max_indicators):
			var tex := TextureRect.new()
			tex.texture = indicator_texture
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.size = Vector2(44, 24)
			tex.pivot_offset = Vector2(tex.size.x * 0.5, ring_radius_px)
			tex.visible = false
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			damage_ring_pivot.add_child(tex)

			var arc := DamageArc.new()
			arc.node = tex
			_arcs.append(arc)

func show_hit_marker(is_crit: bool = false, is_kill: bool = false, tint := Color(0, 0, 0, 0), ring := false) -> void:
	if hit_marker == null:
		return
	_hit_duration = 0.24 if is_kill else 0.15
	_hit_timer = _hit_duration

	var col := normal_hit_color
	if is_kill:
		col = kill_hit_color
	elif is_crit:
		col = crit_hit_color
	elif tint.a > 0.0:
		col = tint        # (game) a shield hit's blue

	hit_marker.modulate = col
	hit_marker.pivot_offset = hit_marker.size * 0.5
	hit_marker.scale = Vector2.ONE * (1.55 if is_kill else 1.3)
	_ring = 0.3 if ring else 0.0
	hit_marker.queue_redraw()

func register_damage_from(source_world_pos: Vector3, duration: float = 0.9) -> void:
	if _arcs.is_empty():
		return

	# Reuse an existing arc if the threat is close in angle
	var target_arc: DamageArc = null
	var best_score := 999999.0
	for arc in _arcs:
		if arc.life <= 0.0:
			target_arc = arc
			break
		var dist := arc.world_pos.distance_to(source_world_pos)
		if dist < best_score:
			best_score = dist
			target_arc = arc

	if target_arc == null:
		target_arc = _arcs[0]

	target_arc.world_pos = source_world_pos
	target_arc.max_life = duration
	target_arc.life = duration
	target_arc.node.visible = true

func _process(delta: float) -> void:
	# 1. Hit-marker decay
	if hit_marker:
		if _hit_timer > 0.0:
			_hit_timer = maxf(_hit_timer - delta, 0.0)
			var t := 1.0 - (_hit_timer / maxf(_hit_duration, 0.001))
			hit_marker.scale = Vector2.ONE.lerp(Vector2(1.3, 1.3), 1.0 - t)
			hit_marker.modulate.a = 1.0 - ease(t, 2.0)
		else:
			hit_marker.modulate.a = 0.0
		if _ring > 0.0:
			_ring = maxf(_ring - delta, 0.0)
			hit_marker.queue_redraw()

	# 2. Directional damage arcs
	if camera == null or not is_instance_valid(camera) or damage_ring_pivot == null:
		return

	var cam_pos := camera.global_position
	var cam_fwd := -camera.global_transform.basis.z
	cam_fwd.y = 0.0
	if cam_fwd.length_squared() < 0.0001:
		cam_fwd = Vector3.FORWARD
	cam_fwd = cam_fwd.normalized()

	var center := damage_ring_pivot.size * 0.5
	for arc in _arcs:
		if arc.life <= 0.0:
			arc.node.visible = false
			continue

		arc.life = maxf(arc.life - delta, 0.0)
		var to_src := arc.world_pos - cam_pos
		to_src.y = 0.0
		if to_src.length_squared() < 0.0001:
			to_src = -cam_fwd
		to_src = to_src.normalized()

		var angle := cam_fwd.signed_angle_to(to_src, Vector3.UP)
		arc.node.position = center - arc.node.pivot_offset
		arc.node.rotation = -angle # Screen Y is inverted relative to world UP

		var alpha := clampf(arc.life / maxf(arc.max_life, 0.001), 0.0, 1.0)
		arc.node.modulate = Color(1.0, 0.22, 0.18, alpha * alpha)

## (game) the arcs alive now
func live_arcs() -> int:
	var n := 0
	for a in _arcs:
		if a.life > 0.0:
			n += 1
	return n

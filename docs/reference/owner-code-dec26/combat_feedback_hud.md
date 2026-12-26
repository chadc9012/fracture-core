To add directional damage indicators and hit markers to a Godot 4 HUD, use a centered Control ring with rotated arc/chevron textures for incoming threats (computed from the camera's horizontal basis vs. the damage source's world position) and a separate transient hit-marker Control (white for body hits, red/amber for crits, gold for kills) that scales up briefly and fades out on confirmed damage.
How to Build Damage Indicators & Hit Markers
1
Add Centered Hit-Marker and Indicator Layers
HUD Tree
Under your CanvasLayer HUD (mouse_filter = MOUSE_FILTER_IGNORE), add:

HitMarker (Control centered on screen, containing four diagonal ticks or a crisp X TextureRect so it never collides with your spread ticks).

DamageRingPivot (Control centered on screen, radius = 120–160 px).
Verification: Running the scene centers both layers cleanly across resolutions without blocking mouse input.

2
Project Incoming Damage Into Camera-Relative Yaw
Angle Math
When taking damage from source_pos, compute the horizontal direction from the camera to source_pos, then get the signed yaw angle relative to -camera.global_transform.basis.z around Vector3.UP. Rotate a pooled arc/chevron TextureRect around DamageRingPivot to that angle and decay its alpha over 0.6–1.1 s.
Verification: Getting shot from the left lights up the left arc; turning 90° rotates the active arc to stay aligned with the real world threat.

3
Pulse Hit Markers With Severity Tiers
Hit Confirmation
Expose a show_hit_marker(is_crit: bool, is_kill: bool) method called only when your raycast/projectile confirms a hit. Snap scale to 1.35 (or 1.6 on kills), set color (WHITE / RED / GOLD), and tween/lerp back to 1.0 + alpha = 0.0 over 0.12–0.22 s.
Verification: Shooting targets flashes crisp X ticks without interfering with dynamic_crosshair.gd's spread gap.

4
Cap Active Arcs and Avoid Duplicate Spawns
Pooling & Clutter
Keep a small pool (e.g., 6–8 indicator nodes). If a new hit arrives within ~15° of an existing arc, refresh its alpha and angle instead of stacking overlapping bright chevrons.
Verification: Taking rapid burst fire from one turret stays readable instead of blowing out the center of the HUD.

Drop-In HUD Feedback Controller (combat_feedback_hud.gd)
Attach this to your HUD root (or a CombatFeedback Control node) and wire camera, hit_marker, and damage_ring_pivot:
GDScript
extends Control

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

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hit_marker:
		hit_marker.modulate.a = 0.0
		hit_marker.pivot_offset = hit_marker.size * 0.5

	if damage_ring_pivot and indicator_texture:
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

func show_hit_marker(is_crit: bool = false, is_kill: bool = false) -> void:
	if hit_marker == null:
		return
	_hit_duration = 0.24 if is_kill else 0.15
	_hit_timer = _hit_duration

	var col := normal_hit_color
	if is_kill:
		col = kill_hit_color
	elif is_crit:
		col = crit_hit_color

	hit_marker.modulate = col
	hit_marker.pivot_offset = hit_marker.size * 0.5
	hit_marker.scale = Vector2.ONE * (1.55 if is_kill else 1.3)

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

	# 2. Directional damage arcs
	if camera == null or damage_ring_pivot == null:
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
Quick Troubleshooting Checks
Arc points opposite the shooter: Flip the sign on arc.node.rotation (angle vs. -angle) depending on whether your indicator_texture faces up (-Y) or down (+Y).
Hit markers missed on moving targets: Trigger show_hit_marker() from the server/hit-resolution callback rather than client muzzle fire, and add a short audio tick (~60–90 ms pitch bump on crits).
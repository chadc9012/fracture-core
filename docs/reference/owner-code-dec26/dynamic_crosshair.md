To expand a Godot 4 HUD crosshair in sync with current_spread_deg and ADS (ads_blend), convert the weapon's angular spread into screen-space pixel radius using the active Camera3D's vertical FOV and viewport height, then move four outer tick Control nodes outward from the screen center while smoothly fading/tightening them as ads_blend approaches 1.0.
How to Sync the Crosshair With Spread & ADS
1
Build a Centered Crosshair Control Hierarchy
HUD Tree
Under your CanvasLayer HUD, add a full-rect Control (CrosshairRoot, mouse_filter = MOUSE_FILTER_IGNORE) with four ColorRect or TextureRect ticks (TopTick, BottomTick, LeftTick, RightTick) and an optional CenterDot. Anchor all ticks to the center (0.5, 0.5) so offsets radiate evenly.
Verification: Running the scene shows a crisp center pip with four symmetrical ticks around it regardless of window resolution.

2
Project current_spread_deg Through Camera FOV
Angle-to-Pixel Math
Compute half_fov_rad = deg_to_rad(camera.fov * 0.5) and pixels_per_rad = (viewport_height * 0.5) / tan(half_fov_rad). Then spread_px = deg_to_rad(current_spread_deg) * pixels_per_rad. Add a small min_gap_px (4–6 px) so ticks never overlap the center dot at tight ADS spread.
Verification: Switching from hipfire (2.6°) to ADS (0.35°) visibly pulls the ticks inward in exact proportion to the zoom change.

3
Fade or Collapse Outer Ticks During ADS
ADS Polish
Multiply tick opacity (modulate.a) by lerpf(1.0, ads_tick_alpha, ads_blend) (for example 0.25–0.45, or 0.0 for optic-only weapons) and optionally add a brief hit-marker / recoil-flash pulse when register_shot() fires.
Verification: ADSing keeps the sight picture clean while hipfire/bloom stays clearly legible.

4
Clamp & Dampen Tick Offsets
Smoothing
Use lerpf() (or move_toward()) with delta on the final pixel gap, and clamp spread_px to a sensible max (e.g., 180 px) so extreme bloom never flies off the HUD.
Verification: Rapidly toggling ADS or firing bursts expands and contracts the reticle smoothly with no single-frame teleport jumps.

Drop-In HUD Crosshair Script (dynamic_crosshair.gd)
Attach this to CrosshairRoot and wire camera and weapon_controller (your ads_recoil_controller.gd node):
GDScript
extends Control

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

func _process(delta: float) -> void:
	if camera == null or weapon_controller == null:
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
Quick Tuning Checks
Aspect Ratio / Resolution Scaling: Because px_per_rad uses get_viewport_rect().size.y and camera.fov, the reticle stays accurately matched to your actual spread cone across 1080p, 1440p, and windowed Mac splits.
Hit-Marker Pulse: Trigger a short 0.08 s scale/alpha flash on a separate HitMarker node on confirmed damage rather than pulsing the spread ticks themselves.
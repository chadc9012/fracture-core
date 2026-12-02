extends Node3D
## The map's waypoint where you walk (waypoint.gd): a tall beam of light on the spot (seen over the trees and roofs, as
## GTA's and Destiny's markers are) and, since Dec 1, Destiny's nav marker over it (nav_markers.gd: the diamond, its name
## and how far, pinned to the screen's edge when it is off the screen; it replaced the name and arrow at the top of the
## screen, which sat over the compass). Reaching it (8 m) clears it. It also keeps `here` (where you are) for the map's YOU. Owned by the region views that put
## you on foot (arrival_view.gd, descent.gd): setup(region, hud_parent, map_id), step(dt, you).

const Waypoint := preload("res://scripts/nav/waypoint.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const COL := Color(0.95, 0.3, 0.85)

var region: Control
var map_id := ""
var wp := {}
var beam: MeshInstance3D
var pin: Node3D               # on the ground at the spot: what the nav marker marks
var hud: Control              # the view's touch_controls (its toast)
var _here_t := 0.0
var _check_t := 0.0

func setup(r: Control, hud_parent: Control, id: String) -> void:
	region = r
	map_id = id
	hud = hud_parent
	beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.4
	cm.height = 160.0
	cm.radial_segments = 12
	cm.rings = 1
	beam.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(COL.r, COL.g, COL.b, 0.35)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	add_child(beam)
	pin = Node3D.new()
	pin.visible = false
	NavMarkers.mark(pin, "WAYPOINT", COL, "waypoint", 1.5)
	add_child(pin)
	_refresh()

func _refresh() -> void:
	var w := Waypoint.get_waypoint()
	wp = w if String(w.get("map", "")) == map_id else {}


func step(dt: float, you: Node3D) -> void:
	_check_t -= dt
	if _check_t <= 0.0:
		_check_t = 1.0
		_refresh()
	var o: Vector2 = region.origin()
	_here_t -= dt
	if _here_t <= 0.0:
		_here_t = 2.0
		Waypoint.set_here(map_id, you.position.x + o.x, you.position.z + o.y, float(you.get("heading")) if you.get("heading") != null else 0.0)
	var on := not wp.is_empty()
	beam.visible = on
	pin.visible = on
	if not on:
		return
	var lx := float(wp.x) - o.x
	var lz := float(wp.z) - o.y
	var gy: float = region.ground(lx, lz)
	beam.position = Vector3(lx, gy + 80.0, lz)
	pin.position = Vector3(lx, gy, lz)
	var d := Vector2(lx - you.position.x, lz - you.position.z)
	var dist := d.length()
	if dist < 8.0:
		if hud and hud.has_method("toast"):
			hud.toast("◆ %s reached" % String(wp.get("name", "")) if String(wp.get("name", "")) != "" else "◆ Waypoint reached")
		Waypoint.clear_waypoint()
		wp = {}
		pin.visible = false
		return
	pin.set_meta("nav_label", String(wp.get("name", "")) if String(wp.get("name", "")) != "" else "WAYPOINT")

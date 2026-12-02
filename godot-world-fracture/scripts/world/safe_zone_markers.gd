extends Node3D
## The safe zones of the land you walk (safe_zones.gd), as you see them from far off: a tall column of light over each,
## a ring on the ground and a glow. Unknown ones burn amber, a flare to walk toward; found ones turn green.
## Placed by arrival_view.gd in the region's world (local coordinates = map − region.origin()).

const SafeZones := preload("res://scripts/world/safe_zones.gd")
const UNKNOWN := Color(1.0, 0.72, 0.3)
const FOUND := Color(0.35, 1.0, 0.6)

var _marks := {}     # poi id -> { "col": MeshInstance3D, "ring": MeshInstance3D, "light": OmniLight3D }
var map_id := ""

func setup(region: Control, id: String, profile: Dictionary) -> void:
	map_id = id
	var o: Vector2 = region.origin()
	for z in SafeZones.zones(id):
		var lx: float = float(z.x) - o.x
		var lz: float = float(z.z) - o.y
		var gy: float = region.ground(lx, lz)
		var root := Node3D.new()
		root.name = "SafeZone_" + String(z.id)
		root.position = Vector3(lx, gy, lz)
		add_child(root)
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.9
		cm.bottom_radius = 1.6
		cm.height = 70.0
		cm.radial_segments = 12
		cm.cap_top = false
		cm.cap_bottom = false
		col.mesh = cm
		col.position.y = 35.0
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(col)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = SafeZones.RADIUS * 0.5 - 0.35
		tm.outer_radius = SafeZones.RADIUS * 0.5
		tm.rings = 48
		ring.mesh = tm
		ring.position.y = 0.25
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)
		var light := OmniLight3D.new()
		light.position.y = 3.0
		light.omni_range = 18.0
		light.light_energy = 1.6
		root.add_child(light)
		_marks[String(z.id)] = { "col": col, "ring": ring, "light": light }
		paint(String(z.id), SafeZones.is_found(profile, id, String(z.id)))

static func _mat(c: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.disable_receive_shadows = true
	m.no_depth_test = false
	return m

## colours a safe zone found (green) or unknown (amber)
func paint(poi_id: String, found: bool) -> void:
	if not _marks.has(poi_id):
		return
	var c := FOUND if found else UNKNOWN
	var mk: Dictionary = _marks[poi_id]
	(mk.col as MeshInstance3D).material_override = _mat(c, 0.32)
	(mk.ring as MeshInstance3D).material_override = _mat(c, 0.85)
	(mk.light as OmniLight3D).light_color = c

func is_found_colour(poi_id: String) -> bool:
	if not _marks.has(poi_id):
		return false
	return (_marks[poi_id].light as OmniLight3D).light_color == FOUND

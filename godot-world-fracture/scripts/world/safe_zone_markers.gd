extends Node3D
## The safe zones of the land you walk (safe_zones.gd), as you see them from far off: a tall column of light over each,
## a ring of glowing posts round its edge, a glow, and a SAFE ZONE sign over it seen through trees. Unknown ones burn amber, a flare to walk toward; found ones turn green.
## Placed by arrival_view.gd in the region's world (local coordinates = map − region.origin()).

const SafeZones := preload("res://scripts/world/safe_zones.gd")
const UNKNOWN := Color(1.0, 0.72, 0.3)
const FOUND := Color(0.35, 1.0, 0.6)

const POSTS := 20

var _marks := {}     # poi id -> { "col": MeshInstance3D, "ring": MultiMeshInstance3D, "light": OmniLight3D, "tag": Label3D }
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
		cm.top_radius = 1.8
		cm.bottom_radius = 2.6
		cm.height = 120.0
		cm.radial_segments = 12
		cm.cap_top = false
		cm.cap_bottom = false
		col.mesh = cm
		col.position.y = 60.0
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(col)
		# the edge of the safe area: a ring of short glowing posts, each standing on the ground where it is
		var ring := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var post := CylinderMesh.new()
		post.top_radius = 0.07
		post.bottom_radius = 0.1
		post.height = 1.1
		post.radial_segments = 6
		mm.mesh = post
		mm.instance_count = POSTS
		for k in POSTS:
			var a := TAU * float(k) / float(POSTS)
			var px := cos(a) * SafeZones.RADIUS
			var pz := sin(a) * SafeZones.RADIUS
			var py: float = region.ground(lx + px, lz + pz) - gy
			mm.set_instance_transform(k, Transform3D(Basis(), Vector3(px, py + 0.55, pz)))
		ring.multimesh = mm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)
		var light := OmniLight3D.new()
		light.position.y = 3.0
		light.omni_range = 18.0
		light.light_energy = 1.6
		root.add_child(light)
		# the sign you follow: always on screen at the same size, seen through the trees (a forest hides the column)
		var tag := Label3D.new()
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = true
		tag.pixel_size = 0.0012
		tag.font_size = 30
		tag.outline_size = 10
		tag.outline_modulate = Color(0, 0, 0, 0.75)
		tag.position.y = 7.0
		tag.render_priority = 10
		root.add_child(tag)
		_marks[String(z.id)] = { "col": col, "ring": ring, "light": light, "tag": tag, "name": String(z.name) }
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
	(mk.ring as MultiMeshInstance3D).material_override = _mat(c, 0.7)
	(mk.light as OmniLight3D).light_color = c
	var tag: Label3D = mk.tag
	tag.text = ("▼\nSAFE ZONE\n%s" % String(mk.name).to_upper()) if found else "▼\nSAFE ZONE"
	tag.modulate = c

func is_found_colour(poi_id: String) -> bool:
	if not _marks.has(poi_id):
		return false
	return (_marks[poi_id].light as OmniLight3D).light_color == FOUND

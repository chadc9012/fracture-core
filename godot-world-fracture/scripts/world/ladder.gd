extends Node3D
## A ladder (owner, Dec 29: "player should be able to Climb up ladders … Let players have a option to slide down ladders
## for quicker movement instead of Climbing down"). Put one against a wall: its foot at the node, rising `height` up its
## +y, the climber standing on its +z side (`out`). It draws its own two rails and rungs, and joins the "ladders" group;
## operator_player.gd climbs any ladder in that group, in every scene — a street's fire escape, a rooftop, a dock, a
## crane, a watchtower.
##   var l := Ladder.new(); l.height = 6.0; l.position = foot; l.rotation.y = yaw; parent.add_child(l)
## (`top_lip`: how far the rails stand above the top, the hand-hold for the step off; 0 for a ladder into a hatch.)
@export var height := 4.0
@export var width := 0.5
@export var top_lip := 1.0
@export var colour := Color(0.42, 0.43, 0.45)
const RUNG := 0.3               # metres between rungs

func _ready() -> void:
	add_to_group("ladders")
	if get_child_count() == 0:
		_build()

func _build() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.metallic = 0.75
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tall := height + top_lip
	for sx in [-1.0, 1.0]:
		_bar(st, Vector3(sx * width * 0.5, tall * 0.5, 0.0), Vector3(0.05, tall, 0.06))
	var y := RUNG
	while y < height + 0.01:
		_bar(st, Vector3(0, y, 0), Vector3(width, 0.035, 0.035))
		y += RUNG
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)

static func _bar(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	var p := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	var faces := [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]
	for f in faces:
		for t in [[0, 1, 2], [0, 2, 3]]:
			for k in t:
				st.add_vertex(c + p[f[k]])

## where it stands, in the world: the foot (on the ground), the top (the step-off height), and the side one climbs from
func foot() -> Vector3:
	return global_position

func top_y() -> float:
	return global_position.y + height

func out() -> Vector3:
	var o := global_transform.basis.z
	o.y = 0.0
	return o.normalized()

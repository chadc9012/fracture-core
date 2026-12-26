extends Node
## Snow tire tracks (owner, Dec 25 18:21, his snow_track_stamper guide, as given): an offscreen SubViewport (1024 px over
## `track_world_size` metres round the player, snapped to its texel grid so tracks never swim) where each wheel paints a
## tire patch; the road shader (world/road_kit.gd `track_tex`) reads it and packs the snow into ruts. A pool of
## `max_stamps` patches, reused oldest first, so old tracks give way as new ones land.
## One change to his stamper: each stamp keeps its WORLD spot and is re-placed every frame as the origin follows the
## player — placed once in viewport pixels, the ruts would slide along with the car.
## street_slice.gd adds it when snow lies on the road (every road material: the batches carry copies) and sets
## `snow_amount` / `follow_target`.

@export var road_materials: Array[ShaderMaterial] = []
@export var follow_target: Node3D
@export var track_world_size: float = 128.0
@export var max_stamps: int = 512
var snow_amount := 0.0
var on_wheels := false          # a car (four tire patches) or a walker (two boots)
var track_viewport: SubViewport
var stamp_container: Node2D
var track_origin: Vector2 = Vector2.ZERO
var _stamp_pool: Array[Node2D] = []
var _stamp_world: Array[Vector2] = []
var _stamp_idx: int = 0
var _last: Dictionary = {}      # wheel index -> where it last stamped (x, z)

## the wheels in the car's own frame (a car is ~1.6 m wide and ~2.7 m between the axles); on foot, the two boots
const CAR_WHEELS := [Vector3(-0.78, 0, 1.35), Vector3(0.78, 0, 1.35), Vector3(-0.78, 0, -1.35), Vector3(0.78, 0, -1.35)]
const FEET := [Vector3(-0.12, 0, 0), Vector3(0.12, 0, 0)]

func _ready() -> void:
	track_viewport = SubViewport.new()
	track_viewport.size = Vector2i(1024, 1024)
	track_viewport.disable_3d = true
	track_viewport.transparent_bg = false
	track_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	track_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(track_viewport)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(1024, 1024)
	track_viewport.add_child(bg)
	stamp_container = Node2D.new()
	track_viewport.add_child(stamp_container)
	for i in range(max_stamps):
		var s := Polygon2D.new()
		s.polygon = PackedVector2Array([Vector2(-1.2, -2.6), Vector2(1.2, -2.6), Vector2(1.2, 2.6), Vector2(-1.2, 2.6)])
		s.color = Color.WHITE
		s.visible = false
		stamp_container.add_child(s)
		_stamp_pool.append(s)
		_stamp_world.append(Vector2.ZERO)
	for road_material in road_materials:
		road_material.set_shader_parameter("track_tex", track_viewport.get_texture())
		road_material.set_shader_parameter("has_tracks", 1.0)

func _process(_delta: float) -> void:
	if follow_target == null or not is_instance_valid(follow_target) or track_viewport == null:
		return
	var texel := track_world_size / float(track_viewport.size.x)
	var pos := follow_target.global_position
	track_origin = Vector2(snappedf(pos.x, texel), snappedf(pos.z, texel))
	# every stamp to its world spot under the moved origin
	var px := float(track_viewport.size.x)
	for i in _stamp_pool.size():
		var s := _stamp_pool[i]
		if s.visible:
			s.position = ((_stamp_world[i] - track_origin) / track_world_size + Vector2(0.5, 0.5)) * px
	for road_material in road_materials:
		road_material.set_shader_parameter("track_origin", track_origin)
		road_material.set_shader_parameter("track_world_size", track_world_size)
	_stamp_wheels()

## each wheel (or boot) stamps a patch every 0.35 m it travels on the ground
func _stamp_wheels() -> void:
	if snow_amount <= 0.05:
		return
	var pts: Array = CAR_WHEELS if on_wheels else FEET
	var xf := follow_target.global_transform
	var yaw := atan2(xf.basis.z.x, xf.basis.z.z)
	for k in pts.size():
		var w: Vector3 = xf * (pts[k] as Vector3)
		var p := Vector2(w.x, w.z)
		if _last.has(k) and (_last[k] as Vector2).distance_to(p) < 0.35:
			continue
		_last[k] = p
		stamp_wheel(w, yaw, snow_amount)

func stamp_wheel(world_pos: Vector3, yaw_rad: float, amount: float) -> void:
	if amount <= 0.05 or _stamp_pool.is_empty():
		return
	var rel := Vector2(world_pos.x, world_pos.z) - track_origin
	var uv := rel / track_world_size + Vector2(0.5, 0.5)
	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
		return
	var stamp := _stamp_pool[_stamp_idx]
	_stamp_world[_stamp_idx] = Vector2(world_pos.x, world_pos.z)
	_stamp_idx = (_stamp_idx + 1) % _stamp_pool.size()
	stamp.position = uv * Vector2(track_viewport.size)
	stamp.rotation = -yaw_rad
	stamp.modulate.a = clampf(amount * 0.65, 0.0, 0.85)
	stamp.visible = true

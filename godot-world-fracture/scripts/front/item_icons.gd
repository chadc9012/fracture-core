extends Node
## Destiny's item icons (owner, Dec 1: "make more like destiny" → Item icons): weapon tiles and cards show the gun itself,
## rendered once from the model gunplay.gd holds (models/weapons, Weapons.FRAMES[f].model) side-on, muzzle to the right,
## in a small off-screen SubViewport, and cached by model file for the session. `icon_for(item, rect)` fills the
## TextureRect at once when that model is cached, otherwise when its turn comes (one model every few frames). Melee
## weapons and armour have no model here, so they keep their text tiles. character_menu.gd owns one.

const Weapons := preload("res://scripts/combat/weapons.gd")
const Phone := preload("res://scripts/phone.gd")
const MODELS := "res://models/weapons/"
const SIZE := Vector2i(320, 140)
const SETTLE_FRAMES := 3

static var cache := {}          # model file → Texture2D

var _queue: Array = []          # model files still to render
var _waiting := {}              # model file → [TextureRect]
var _vp: SubViewport
var _cam: Camera3D
var _busy := ""
var _frames := 0
var _shown: Node3D

## the model file a weapon item renders from ("" for melee, the bow, armour)
static func model_file(it: Dictionary) -> String:
	if String(it.get("slot", "")) not in ["primary", "secondary", "heavy"]:
		return ""
	var f := Weapons.frame_for(it)
	if not Weapons.FRAMES.has(f):
		return ""
	return String(Weapons.FRAMES[f].get("model", ""))

## a TextureRect sized for a tile or card, filled now or once its model is rendered
func icon_rect(it: Dictionary) -> TextureRect:
	if model_file(it) == "":
		return null
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_for(it, r)
	return r

func icon_for(it: Dictionary, rect: TextureRect) -> void:
	var m := model_file(it)
	if m == "" or DisplayServer.get_name() == "headless":     # nothing renders headless (the tests)
		return
	if cache.has(m):
		rect.texture = cache[m]
		return
	if not _waiting.has(m):
		_waiting[m] = []
		_queue.append(m)
	(_waiting[m] as Array).append(rect)

func pending() -> int:
	return _queue.size() + (1 if _busy != "" else 0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 1.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_vp.add_child(env)
	# a key from the front-left above, a cool rim from behind: the studio light Destiny's icons have
	var key := DirectionalLight3D.new()
	key.light_energy = 2.0
	key.rotation_degrees = Vector3(-35, -120, 0)
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 0.8
	rim.light_color = Color(0.6, 0.8, 1.0)
	rim.rotation_degrees = Vector3(-20, 60, 0)
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_vp.add_child(_cam)

func _process(_dt: float) -> void:
	if _busy == "":
		_start_next()
		return
	_frames += 1
	if _frames < SETTLE_FRAMES:
		return
	var tex: Texture2D = null
	var img := _vp.get_texture().get_image()
	if img and not img.is_empty():
		tex = ImageTexture.create_from_image(img)
	if tex:
		cache[_busy] = tex
	for r in _waiting.get(_busy, []):
		if is_instance_valid(r) and tex:
			(r as TextureRect).texture = tex
	_waiting.erase(_busy)
	if _shown:
		_shown.queue_free()
		_shown = null
	_busy = ""
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _start_next() -> void:
	while not _queue.is_empty():
		var m: String = _queue.pop_front()
		var path := Phone.model_path(MODELS + m)
		if not ResourceLoader.exists(path):
			_waiting.erase(m)
			continue
		_shown = (load(path) as PackedScene).instantiate() as Node3D
		_vp.add_child(_shown)
		var box := _box(_shown)
		_shown.position = -box.get_center()
		# side-on: the muzzle points right (the models' barrels run along -Z)
		var aspect := float(SIZE.x) / float(SIZE.y)
		_cam.size = maxf(box.size.z, box.size.y * aspect) * 1.12
		_cam.position = Vector3(maxf(4.0, box.size.length() * 2.0), 0, 0)
		_cam.look_at(Vector3.ZERO, Vector3.UP)
		_cam.near = 0.05
		_cam.far = absf(_cam.position.x) * 2.0 + 4.0
		_busy = m
		_frames = 0
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		return

static func _box(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is VisualInstance3D and not (n is Light3D):
			var b: AABB = (root.global_transform.affine_inverse() * (n as VisualInstance3D).global_transform) * (n as VisualInstance3D).get_aabb()
			out = b if first else out.merge(b)
			first = false
	return out

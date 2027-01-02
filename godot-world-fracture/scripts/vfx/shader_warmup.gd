extends Node
## Shader pre-compile while loading (owner, Jan 1: "shader stutter — precompile every shader while loading"; Dec 25:
## "trigger all particle effects (gunfire, explosions, rain, tire smoke) once behind a loading screen at startup"). The
## Compatibility renderer builds a shader the first time something is drawn with it, and that frame hitches — the first
## shot, the first rain, the first explosion. While the title screen is up (main.gd adds this), everything is drawn once
## into a small hidden SubViewport with its own world: every shader file in res://shaders (spatial on a quad, sky as a
## sky, canvas on a rect), the shaders the game builds in code (the road kit, the street and night skies), the combat
## effects (muzzle flash, impacts, blasts), the rain, smoke and dust emitters. A few items a frame so the title never
## stutters; then it frees itself. Skipped headless (nothing to compile) and when `enabled` is false.

signal finished

const PER_FRAME := 2           # each frame that compiles stalls a little: two at a time keeps the title responsive
var done := 0
var total := 0
var _vp: SubViewport
var _world: Node3D
var _queue: Array[Callable] = []
var _frames := 0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		finished.emit()
		queue_free()
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(192, 108)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 4)
	_world.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, 30, 0)
	_world.add_child(sun)
	var omni := OmniLight3D.new()      # an omni too: lit variants of the shaders differ per light type
	omni.position = Vector3(1, 1, 2)
	omni.shadow_enabled = true
	_world.add_child(omni)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.sky = Sky.new()
	we.environment.sky.sky_material = ProceduralSkyMaterial.new()
	we.environment.fog_enabled = true
	we.environment.glow_enabled = true
	_world.add_child(we)
	_queue_all(we.environment)
	total = _queue.size()

func _queue_all(env: Environment) -> void:
	# every shader file
	var dir := DirAccess.open("res://shaders")
	if dir:
		for f in dir.get_files():
			if f.ends_with(".gdshader"):
				var path := "res://shaders/" + f
				_queue.append(func() -> void: _draw_shader(load(path) as Shader, env))
	# the shaders built in code
	_queue.append(func() -> void: _draw_material(load("res://scripts/world/road_kit.gd").material_world("city")))
	_queue.append(func() -> void:
		var sm: ShaderMaterial = load("res://scripts/city/street_slice.gd").day_sky()
		env.sky.sky_material = sm)
	_queue.append(func() -> void: env.sky.sky_material = load("res://scripts/city/night_fx.gd").sky())
	_queue.append(func() -> void: env.sky.sky_material = ProceduralSkyMaterial.new())
	# the effects
	var Combat := load("res://scripts/vfx/combat_fx.gd")
	_queue.append(func() -> void: Combat.muzzle(_world, Vector3.ZERO, Vector3.FORWARD, 1.0))
	_queue.append(func() -> void: Combat.impact(_world, Vector3(0.5, 0, 0), Vector3.BACK, false))
	_queue.append(func() -> void: Combat.impact(_world, Vector3(-0.5, 0, 0), Vector3.BACK, true))
	_queue.append(func() -> void: Combat.blast(_world, Vector3(0, 0, -1), 2.0))
	_queue.append(func() -> void: load("res://scripts/city/wet_night.gd").rain(_world, 64))
	var Fx := load("res://scripts/vfx/fx.gd")
	_queue.append(func() -> void: _world.add_child(Fx.hologram("globe")))
	_queue.append(func() -> void: _world.add_child(Fx.portal(1.0)))
	_queue.append(func() -> void: _world.add_child(Fx.energy_field(2.0)))
	# the Effekseer effects over the element bursts (computers): each played once, so its materials compile here and not on
	# the first super
	var Efk := load("res://scripts/vfx/efk_fx.gd")
	if Efk.available():
		var names := {}
		for el in Efk.PICK:
			names[Efk.PICK[el][0]] = true
			names[Efk.PICK[el][1]] = true
		for n in names:
			_queue.append(func() -> void:
				var em := load("res://scripts/world/addons.gd").make("EffekseerEmitter3D") as Node3D
				if em:
					em.set("effect", Efk.effect(String(n)))
					em.set("autofree", true)
					_world.add_child(em)
					em.call("play"))

func _draw_shader(sh: Shader, env: Environment) -> void:
	if sh == null:
		return
	var m := ShaderMaterial.new()
	m.shader = sh
	match sh.get_mode():
		Shader.MODE_SKY:
			env.sky.sky_material = m
		Shader.MODE_CANVAS_ITEM:
			var r := ColorRect.new()
			r.size = Vector2(32, 32)
			r.material = m
			_vp.add_child(r)
		Shader.MODE_PARTICLES:
			var p := GPUParticles3D.new()
			p.process_material = m
			p.draw_pass_1 = QuadMesh.new()
			_world.add_child(p)
		_:
			_draw_material(m)

func _draw_material(m: Material) -> void:
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.material_override = m
	q.position = Vector3(randf_range(-1.5, 1.5), randf_range(-0.8, 0.8), 0)
	_world.add_child(q)

func _process(_dt: float) -> void:
	if _queue.is_empty():
		_frames += 1
		if _frames > 3:          # the last items drawn for a few frames, then gone
			finished.emit()
			queue_free()
		return
	for i in mini(PER_FRAME, _queue.size()):
		var job: Callable = _queue.pop_front()
		job.call()
		done += 1

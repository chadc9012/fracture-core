extends Node3D
## Dust off the ground under the player (owner, Dec 25: "Interactive world, dust when … sliding through sand while in the
## desert"): a slide ploughs a spray of sand up behind the feet, a hard landing throws a ring of it out, a sprint kicks
## a little up at each stride. Only on loose ground — the desert lands' sand and dirt — in the ground's own colour.
## One particle system, emitted by hand (emit_particle), following nothing: the puffs stay where they were raised.

var operator: Node3D
var col := Color(0.86, 0.7, 0.5)
var _p: GPUParticles3D
var _stride := 0.0

func setup(op: Node3D, ground_col: Color) -> void:
	operator = op
	col = ground_col
	_p = GPUParticles3D.new()
	_p.amount = 160
	_p.lifetime = 1.6
	_p.local_coords = false
	_p.emitting = true
	_p.amount_ratio = 1.0
	_p.visibility_aabb = AABB(Vector3(-4000, -200, -4000), Vector3(8000, 400, 8000))
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3(0, -2.5, 0)
	m.damping_min = 1.5
	m.damping_max = 3.0
	m.scale_min = 0.6
	m.scale_max = 1.6
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 2.2))
	var ct := CurveTexture.new()
	ct.curve = curve
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.7))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	_p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	qm.albedo_texture = tex
	q.material = qm
	_p.draw_pass_1 = q
	add_child(_p)
	# the emitter itself spawns nothing by its own clock: every puff comes from emit_particle
	_p.amount_ratio = 0.0
	if op.has_signal("landed"):
		op.landed.connect(_on_landed)

func _puff(at: Vector3, vel: Vector3, alpha := 0.6) -> void:
	var c := Color(col.r, col.g, col.b, alpha)
	_p.emit_particle(Transform3D(Basis(), at), vel, c, Color(), GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR)

func _on_landed(speed: float) -> void:
	var at := operator.global_position + Vector3(0, 0.1, 0)
	var n := int(clampf(speed * 1.5, 6.0, 24.0))
	for i in n:
		var a := TAU * i / n + randf() * 0.3
		_puff(at, Vector3(cos(a), 0.25, sin(a)) * randf_range(1.5, 3.0) * clampf(speed / 8.0, 0.6, 1.6))

func _process(dt: float) -> void:
	if operator == null or not is_instance_valid(operator):
		return
	var v: Vector3 = operator.get("velocity") if "velocity" in operator else Vector3.ZERO
	var hs := Vector2(v.x, v.z).length()
	var on_ground: bool = bool(operator.get("grounded")) if "grounded" in operator else true
	if not on_ground or hs < 0.5:
		return
	var feet := operator.global_position + Vector3(0, 0.08, 0)
	var back := -Vector3(v.x, 0, v.z).normalized()
	var slide: bool = operator.sliding() if operator.has_method("sliding") else false
	if slide:
		# a slide ploughs sand up behind and out to both sides, every frame
		for i in 3:
			var side := back.cross(Vector3.UP) * randf_range(-1.0, 1.0)
			_puff(feet + side * 0.25, back * randf_range(0.5, 2.0) + side * 1.4 + Vector3(0, randf_range(0.8, 1.8), 0))
	elif hs > 5.5:
		# a sprint: a little kicked up with every stride
		_stride += dt * hs / 1.6
		if _stride >= 1.0:
			_stride = 0.0
			for i in 2:
				_puff(feet, back * randf_range(0.6, 1.4) + Vector3(randf_range(-0.3, 0.3), randf_range(0.3, 0.7), randf_range(-0.3, 0.3)), 0.35)

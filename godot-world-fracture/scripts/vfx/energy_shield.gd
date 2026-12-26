extends MeshInstance3D
## An energy shield shell round something (the owner's Fresnel shield, shaders/energy_shield.gdshader): a capsule fitted
## to `size`, clear in the middle, glowing at the rim; `flash_at(point)` lights it up where the shot struck. Shielded
## enemies carry one (enemies.gd), in their shield element's colour, invisible until hit.
##   var s := EnergyShield.make(Vector3(0.8, 1.9, 0.8), colour); parent.add_child(s); s.flash_at(hit_point)

const SHADER := preload("res://shaders/energy_shield.gdshader")
const FLASH := 0.45
var mat: ShaderMaterial
var age := 100.0
var flashes := 0

static func make(size: Vector3, col: Color, idle := 0.0) -> MeshInstance3D:
	var s: MeshInstance3D = (load("res://scripts/vfx/energy_shield.gd") as GDScript).new()
	var cm := CapsuleMesh.new()
	cm.radius = maxf(size.x, size.z) * 0.62
	cm.height = maxf(size.y * 1.08, cm.radius * 2.0)
	cm.radial_segments = 24
	cm.rings = 8
	s.mesh = cm
	s.position = Vector3(0, size.y * 0.5, 0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.mat = ShaderMaterial.new()
	s.mat.shader = SHADER
	s.mat.set_shader_parameter("shield_color", Vector3(col.r, col.g, col.b))
	s.mat.set_shader_parameter("idle", idle)
	s.mat.set_shader_parameter("flash_len", FLASH)
	s.material_override = s.mat
	s.visible = idle > 0.0
	return s

## a shot struck it here (world space): the splash and the rim flare; `charge` 0..1 dims it as the shield drains
func flash_at(point: Vector3, charge := 1.0) -> void:
	flashes += 1
	age = 0.0
	visible = true
	mat.set_shader_parameter("hit_pos", point)
	mat.set_shader_parameter("hit_age", 0.0)
	mat.set_shader_parameter("strength", clampf(0.35 + charge * 0.65, 0.0, 1.0))

func _process(dt: float) -> void:
	if age >= FLASH:
		return
	age += dt
	mat.set_shader_parameter("hit_age", age)
	if age >= FLASH and float(mat.get_shader_parameter("idle")) <= 0.0:
		visible = false

extends Node
## The sun and moon moving (owner, Dec 25 18:21: his weather_cycle_controller's "_update_sun_moon"). The street's light is
## built for its phase of the real clock (region_3d.gd city_phase: day / golden / dusk / night) and calibrated there
## (street_slice.gd); this carries it on through the hour from where the street was built, by his cycle math:
##   sun_pitch = (time_of_day - 6) / 24 * TAU, elevation = sin(sun_pitch) — the light climbs and sinks on that curve,
##   and swings round 15° an hour (TAU a day). The moon by night moves the same way.
## A real day by default, so the phase and the sun agree; `speed` (the DAY_SPEED env for look-dev) runs it faster.
## In a thunderstorm the sky's lightning flash briefly lifts the light (his "+ _lightning_flash * 4.5", eased to 1.5 —
## region_weather.gd already lifts the ambient).

const ELEV_SWING := 60.0        # degrees of elevation between noon and the horizon (his sin curve, scaled)
const YAW_PER_HOUR := 15.0

var light: DirectionalLight3D
var sky_mat: ShaderMaterial
var speed := 1.0
var hour0 := 12.0
var _elapsed_h := 0.0
var _base_rot := Vector3.ZERO
var _base_energy := 1.0
var _moon0 := Vector3.ZERO

func setup(sun: DirectionalLight3D, sky: ShaderMaterial, start_hour: float) -> void:
	light = sun
	sky_mat = sky
	hour0 = start_hour
	_base_rot = sun.rotation_degrees
	_base_energy = sun.light_energy
	if sky and sky.get_shader_parameter("moon_dir") != null:
		_moon0 = (sky.get_shader_parameter("moon_dir") as Vector3).normalized()
	if OS.get_environment("DAY_SPEED") != "":
		speed = float(OS.get_environment("DAY_SPEED"))

static func elevation_at(time_of_day: float) -> float:
	return sin((time_of_day - 6.0) / 24.0 * TAU)

func time_of_day() -> float:
	return fmod(hour0 + _elapsed_h, 24.0)

func _process(delta: float) -> void:
	if light == null or not is_instance_valid(light):
		return
	_elapsed_h += delta * speed / 3600.0
	var t := time_of_day()
	var d_elev := (elevation_at(t) - elevation_at(hour0)) * ELEV_SWING
	var pitch := clampf(_base_rot.x - d_elev, -80.0, -4.0)        # rotation.x is negative above the horizon
	light.rotation_degrees = Vector3(pitch, _base_rot.y + _elapsed_h * YAW_PER_HOUR, _base_rot.z)
	# the night sky's moon disc (night_fx.gd `moon_dir`, placed for the avenue's framing) moves as the light moves:
	# round by the same yaw, up or down by the same elevation
	if sky_mat and _moon0 != Vector3.ZERO:
		var m := Basis(Vector3.UP, deg_to_rad(_elapsed_h * YAW_PER_HOUR)) * _moon0
		var flat := Vector2(m.x, m.z).length()
		var el := atan2(m.y, flat) + deg_to_rad(d_elev)
		var az := Vector2(m.x, m.z).normalized() if flat > 0.001 else Vector2(0, -1)
		sky_mat.set_shader_parameter("moon_dir", Vector3(az.x * cos(el), sin(el), az.y * cos(el)))
	var flash := 0.0
	if sky_mat and sky_mat.get_shader_parameter("lightning_flash") != null:
		flash = float(sky_mat.get_shader_parameter("lightning_flash"))
	light.light_energy = maxf(light.light_energy, 0.0) if flash <= 0.0 else _base_energy + flash * 1.5

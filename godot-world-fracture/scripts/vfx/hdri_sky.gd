extends RefCounted
## Real skies (owner, Dec 6: "rendering … download what you need to make it look more realistic"): twelve CC0 Poly Haven
## "puresky" HDRIs in textures/hdri/ (2K, downloaded Dec 6). The painted skies (region_sky.gd, the street's) blend one in
## under their own sun, moon and horizon glow, so the clouds and the light in the sky are photographed, and the sky that
## lights and reflects in the scene (Godot bakes the radiance from it once) is a real one.
##
## SUN_U: where each panorama's sun (or moon) sits across it (0..1, measured from the files); `rot_for` turns the panorama
## so that sun lines up with the scene's DirectionalLight3D and the shadows agree with the sky.

const DIR := "res://textures/hdri/"
const SUN_U := {
	"belfast_sunset_puresky": 0.6047, "kloofendal_48d_partly_cloudy_puresky": 0.595, "kloofendal_misty_morning_puresky": 0.6033,
	"kloofendal_overcast_puresky": 0.5818, "qwantani_dusk_2_puresky": 0.6086, "qwantani_late_afternoon_puresky": 0.6003,
	"qwantani_moonrise_puresky": 0.6003, "qwantani_night_puresky": 0.783, "qwantani_noon_puresky": 0.6003,
	"qwantani_sunset_puresky": 0.5999, "syferfontein_18d_clear_puresky": 0.5999, "wasteland_clouds_puresky": 0.5999,
}
## the panorama for each painted look
const FOR_LOOK := { "day": "kloofendal_48d_partly_cloudy_puresky", "sunset": "qwantani_sunset_puresky", "moon": "qwantani_night_puresky",
	"storm": "kloofendal_overcast_puresky", "dusk": "qwantani_dusk_2_puresky", "noon": "qwantani_noon_puresky", "clear": "syferfontein_18d_clear_puresky",
	"golden": "qwantani_late_afternoon_puresky", "misty": "kloofendal_misty_morning_puresky", "haze": "wasteland_clouds_puresky", "violet": "belfast_sunset_puresky" }
## how much of the photograph shows through the painted sky, per look
const AMOUNT := { "day": 0.85, "sunset": 0.8, "moon": 0.7, "storm": 0.8 }

static func texture(name: String) -> Texture2D:
	var p := DIR + name + ".hdr"
	return load(p) as Texture2D if ResourceLoader.exists(p) else null

## the panorama's turn (0..1 of a full circle) that puts its sun in the direction `to_light` (towards the light)
static func rot_for(name: String, to_light: Vector3) -> float:
	var u_light := atan2(to_light.x, -to_light.z) / TAU + 0.5
	return fposmod(float(SUN_U.get(name, 0.6)) - u_light, 1.0)

## the shader parameters that blend `name` into a sky shader with the pano uniforms (region_sky.gd CODE)
static func params(name: String, to_light: Vector3, amount: float) -> Dictionary:
	# NOHDRI=1 shows the painted sky alone (before / after look-dev shots)
	var t := texture(name) if OS.get_environment("NOHDRI") != "1" else null
	if t == null:
		return { "pano_amt": 0.0 }
	return { "pano": t, "pano_amt": amount, "pano_rot": rot_for(name, to_light) }

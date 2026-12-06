extends Node
## Look-dev for the sea (water3d.gdshader) on Sunset Beach in the sports district: CAMS shots from fixed cameras. Not a test.
var sd
var n := 0
var cams := [[Vector3(0, 1.7, 24), Vector3(6, -0.5, 40)], [Vector3(-30, 22, -5), Vector3(5, 0, 45)], [Vector3(10, 4, 20), Vector3(-20, 0, 50)]]
func _ready():
	sd = load("res://scripts/city/sports_district.gd").new()
	add_child(sd)
func _process(_d):
	n += 1
	if n == 3:
		sd.show_view(sd.BEACH_VIEW)
	var k := (n - 10) / 40
	if n >= 10 and (n - 10) % 40 == 0 and k < cams.size():
		sd.cam.position = sd.BEACH + cams[k][0]
		sd.cam.look_at(sd.BEACH + cams[k][1])
	if n >= 10 and (n - 10) % 40 == 39 and k < cams.size():
		get_viewport().get_texture().get_image().save_png("/tmp/sea_%d.png" % k)
	if n > 10 + cams.size() * 40:
		get_tree().quit()

extends SceneTree
## Thalassia's seabed rules (scripts/world/seabed.gd, owner Nov 29 "underwater terrain and underwater city"): the board's
## seven lands each own a bearing, the ground inside the dome is never touched, the trench is the only deep cut, the
## coral range stands proud, the ruins are terraced, and every placement stays inside its sector and the terrain.
##   godot --headless --path godot-world-fracture --script res://tests/world/seabed_test.gd
const S := preload("res://scripts/world/seabed.gd")
const DOME := 85.0
const HALF := 160.0
const BASE := -36.0
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func at(bearing: float, d: float) -> Vector2:
	var a := deg_to_rad(bearing)
	return Vector2(sin(a), -cos(a)) * d

func _init() -> void:
	ok(S.SECTORS.size() == 7, "the board's seven lands are all here")
	# bearings: north is -z, east is +x
	ok(is_equal_approx(S.bearing_of(Vector2(0, -10)), 0.0) and is_equal_approx(S.bearing_of(Vector2(10, 0)), 90.0), "compass bearings: north -z, east +x")
	for s in S.SECTORS:
		ok(S.sector_at(at(float(s.bearing), 120.0)).id == s.id, "%s is found on its own bearing" % s.name)
	ok(S.sector_at(at(0.0, 120.0)).id == "" or float(S.sector_at(at(0.0, 120.0)).w) < 0.2, "the gap due north belongs to no land")
	# the dome's ground is left alone, and the shaping fades in from its rim
	var inside := true
	for k in 360:
		inside = inside and S.shape(at(k, DOME - 1.0), BASE, DOME) == BASE
	ok(inside, "inside the dome the ground is untouched at every bearing")
	var edge := true
	for k in 360:
		edge = edge and absf(S.shape(at(k, DOME + 7.0), BASE, DOME) - BASE) < 0.6
	ok(edge, "just past the rim it still meets the deck (within 0.6 m)")
	# the trench is the one deep cut
	var tr_min := 0.0
	var other_min := 0.0
	for k in 360:
		for d in range(DOME + 10, 156, 3):
			var h := S.shape(at(k, d), BASE, DOME) - BASE
			if S.sector_at(at(k, d)).id == "trench" or S.trench_depth(at(k, d)) > 0.5:
				tr_min = minf(tr_min, h)
			else:
				other_min = minf(other_min, h)
	ok(tr_min < -18.0 and other_min > -14.0, "the Abyssal Trench drops past 18 m, nowhere else past 14 m (%.1f / %.1f)" % [tr_min, other_min])
	var floor_ok := true
	var top_ok := true
	for k in range(0, 360, 5):
		for d in range(DOME + 6, 220, 7):
			var h := S.shape(at(k, d), BASE, DOME) - BASE
			floor_ok = floor_ok and h >= -S.MAX_DROP - 0.01
			top_ok = top_ok and h <= S.MAX_RISE + 0.01
	ok(floor_ok and top_ok, "the shaped ground stays within its drop and rise limits")
	# the coral range stands proud, the kelp valley lies low
	var coral_max := -99.0
	var kelp_mean := 0.0
	var n := 0
	for k in range(-20, 21, 4):
		for d in range(100, 150, 5):
			coral_max = maxf(coral_max, S.shape(at(315.0 + k, d), BASE, DOME) - BASE)
			kelp_mean += S.shape(at(225.0 + k, d), BASE, DOME) - BASE
			n += 1
	kelp_mean /= n
	ok(coral_max > 8.0, "the Coralreef Range rises past 8 m (%.1f)" % coral_max)
	ok(kelp_mean < 0.0, "Kelpwood Valley lies below the open seabed (mean %.1f)" % kelp_mean)
	# the ruins are terraced: heights sit near 1.6 m steps
	var stepped := 0
	var seen := 0
	for k in range(-12, 13, 3):
		for d in range(110, 150, 4):
			var h := S.shape(at(45.0 + k, d), BASE, DOME)
			var off := absf(fposmod(h - 1.4, 1.6))
			off = minf(off, 1.6 - off)
			seen += 1
			if off < 0.55:
				stepped += 1
	ok(float(stepped) / seen > 0.55, "the Sunken Ruins lie in terraces (%d of %d near a tread)" % [stepped, seen])
	# the same point gives the same height, always
	ok(S.shape(Vector2(100, -80), BASE, DOME) == S.shape(Vector2(100, -80), BASE, DOME) and S.noise(3.3, 4.4) == S.noise(3.3, 4.4), "the shaping is deterministic")
	# placements stay in their sector, off the dome, inside the terrain
	for s in S.SECTORS:
		var pts := S.spots(String(s.id), 60, 99, DOME, HALF)
		var good := pts.size() >= 40
		for p in pts:
			good = good and S.sector_at(p).id == s.id and p.length() > DOME and absf(p.x) < HALF and absf(p.y) < HALF
		ok(good, "%s: %d placements, each in its land, off the dome, in the terrain" % [s.name, pts.size()])
	print("seabed test: %d failed" % fails)
	quit(fails)

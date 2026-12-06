extends SceneTree
## Engine banks and traffic doppler (scripts/audio/engine_bank.gd): a bank per car class with a loop that exists, its
## note by gear and revs, and the doppler's pitch for a car closing, passing and leaving.
##   godot --headless --path godot-world-fracture --script res://tests/audio/engine_bank_test.gd
const Bank = preload("res://scripts/audio/engine_bank.gd")
const Catalog = preload("res://scripts/garage/catalog.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	# every class the catalog uses has a bank, every bank's loop ships
	var classes := {}
	for v in Catalog.VEHICLES:
		classes[String(v.cls)] = true
	for v in Catalog.SHOWROOM:
		classes[String(v.get("cls", ""))] = true
	var missing: Array[String] = []
	for c in classes:
		if c != "" and not Bank.BANKS.has(c):
			missing.append(c)
	ok(missing.is_empty(), "every catalog class has an engine bank %s" % str(missing))
	var files := true
	var samples := {}
	for k in Bank.BANKS:
		var s: String = Bank.BANKS[k].sample
		samples[s] = true
		files = files and FileAccess.file_exists("res://audio/sfx/%s.wav" % s)
	ok(files and samples.size() >= 5, "each bank's loop is in the build (%d distinct)" % samples.size())
	ok(Bank.for_class("nonsense") == Bank.BANKS.street, "an unknown class falls back to the street engine")
	# the classes sound different
	var s1 := Bank.note(Bank.for_class("super"), 3, 0.8)
	var s2 := Bank.note(Bank.for_class("street"), 3, 0.8)
	var s3 := Bank.note(Bank.for_class("armored"), 3, 0.8)
	ok(s1 > s2 and s2 > s3, "a supercar revs higher than a saloon, an armoured truck lowest (%.2f / %.2f / %.2f)" % [s1, s2, s3])
	ok(Bank.note(Bank.for_class("muscle"), 2, 0.9) > Bank.note(Bank.for_class("muscle"), 2, 0.1) and Bank.note(Bank.for_class("muscle"), 4, 0.0) > Bank.note(Bank.for_class("muscle"), 1, 0.0), "the note climbs with revs and with gear")
	# doppler: a car 40 m ahead driving at us at 20 m/s is higher, one driving away lower, one at the side unchanged
	var closing := Bank.doppler(Vector3(0, 0, -40), Vector3(0, 0, 20))
	var leaving := Bank.doppler(Vector3(0, 0, 40), Vector3(0, 0, 20))
	var beside := Bank.doppler(Vector3(30, 0, 0), Vector3(0, 0, 20))
	ok(closing > 1.1 and leaving < 0.9 and absf(beside - 1.0) < 0.02, "doppler: closing %.2f, leaving %.2f, abeam %.2f" % [closing, leaving, beside])
	ok(Bank.doppler(Vector3(0, 0, -40), Vector3(0, 0, 400)) <= Bank.MAX_PITCH and Bank.doppler(Vector3(0, 0, 40), Vector3(0, 0, 400)) >= Bank.MIN_PITCH, "it is clamped")
	ok(Bank.doppler(Vector3.ZERO, Vector3(0, 0, 20)) == 1.0, "no division at zero distance")
	# the pass swell
	ok(Bank.pass_db(3.0, 14.0) > Bank.pass_db(25.0, 14.0) + 6.0, "louder at the pass than 25 m off")
	ok(Bank.pass_db(3.0, 14.0) > Bank.pass_db(3.0, 2.0), "and louder fast than idling")
	print("engine bank: %d failed" % failed)
	quit(1 if failed > 0 else 0)

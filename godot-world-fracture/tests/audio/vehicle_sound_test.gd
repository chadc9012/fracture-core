extends SceneTree
## Vehicle and underwater sound (owner list Dec 5): the pop / blow-off rules, the new sound effects ship and loop cleanly, and the
## underwater low-pass closes the Master bus as the dive deepens and opens again on the surface.
##   godot --headless --path godot-world-fracture --script res://tests/audio/vehicle_sound_test.gd
const VS := preload("res://scripts/audio/vehicle_sound.gd")
const AudioNode := preload("res://scripts/audio/audio.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	ok(VS.backfire(true, 0.9, 1.0, 1.0), "a hard upshift under power pops")
	ok(not VS.backfire(true, 0.3, 1.0, 1.0), "a gentle upshift does not")
	ok(VS.backfire(false, 0.9, 0.0, 1.0), "lifting off at high revs pops")
	ok(not VS.backfire(false, 0.4, 0.0, 1.0), "lifting off at low revs does not")
	ok(VS.blowoff(1.0, 0.0, 0.6, 2.0), "a lift after a long pull blows off")
	ok(not VS.blowoff(1.0, 0.0, 0.6, 0.4), "not after a short pull")
	ok(not VS.blowoff(1.0, 0.0, 0.1, 2.0), "not when crawling")
	for n in ["tank_tread", "backfire", "blowoff", "underwater"]:
		var s := load("res://audio/sfx/%s.wav" % n) as AudioStreamWAV
		ok(s != null and s.get_length() > 0.3, "%s.wav loads (%.2f s)" % [n, s.get_length() if s else 0.0])
		if s and n in ["tank_tread", "underwater"]:
			var d := s.data
			var cnt := d.size() / 2
			var sum := 0.0
			for i in range(1, cnt, 7):
				sum += absf(float(d.decode_s16(i * 2)) - float(d.decode_s16((i - 1) * 2)))
			var typical := sum / (cnt / 7.0)
			var wrap := absf(float(d.decode_s16(0)) - float(d.decode_s16((cnt - 1) * 2)))
			ok(wrap < typical * 6.0 + 200.0, "%s loops without a click (wrap step %d, typical %d)" % [n, wrap, typical])
	ok(AudioNode.underwater_cutoff(0.0) > 20000.0 and AudioNode.underwater_cutoff(1.0) < 800.0, "cutoff runs 20 kHz -> under 800 Hz")
	ok(AudioNode.underwater_cutoff(0.5) < AudioNode.underwater_cutoff(0.2), "cutoff falls as the dive deepens")
	process_frame.connect(_stage2, CONNECT_ONE_SHOT)
	a = AudioNode.new()
	root.add_child(a)

var a: Node

func _stage2() -> void:
	a.set_underwater(1.0)
	for i in 60:
		a._underwater_step(0.05)
	var n := AudioServer.get_bus_effect_count(0)
	var fx := AudioServer.get_bus_effect(0, n - 1) as AudioEffectLowPassFilter
	ok(fx != null and fx.cutoff_hz < 800.0 and AudioServer.is_bus_effect_enabled(0, n - 1), "fully under: Master low-passed (%.0f Hz)" % (fx.cutoff_hz if fx else -1.0))
	a.set_underwater(0.0)
	for i in 60:
		a._underwater_step(0.05)
	ok(not AudioServer.is_bus_effect_enabled(0, n - 1) and fx.cutoff_hz > 20000.0, "back in the air: filter off")
	print("vehicle sound test: %d failed" % fails)
	quit(fails)

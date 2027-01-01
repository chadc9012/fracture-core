extends Node
## Runs vfx/shader_warmup.gd under a real renderer (not headless) and reports how many items it drew and how long it
## took. Not a test (headless has nothing to compile): xvfb-run godot --rendering-driver opengl3 --path . res://tests/tools/_warmup_run.tscn
var w: Node
var n := 0
var t0 := 0
func _ready() -> void:
	t0 = Time.get_ticks_msec()
	w = load("res://scripts/vfx/shader_warmup.gd").new()
	w.finished.connect(func() -> void:
		print("WARMUP drew %d of %d in %d frames, %d ms" % [w.done, w.total, n, Time.get_ticks_msec() - t0])
		get_tree().quit())
	add_child(w)
func _process(_d: float) -> void:
	n += 1
	if n > 600:
		print("WARMUP stuck at %d of %d" % [w.done, w.total])
		get_tree().quit()

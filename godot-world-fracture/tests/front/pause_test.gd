extends SceneTree
## pause_menu.gd: offline, the ⏸ button stops the tree and RESUME starts it again; a view freed under the menu never
## leaves the game stopped; P toggles it from a keyboard.
const TouchControls := preload("res://scripts/player/touch_controls.gd")

var frame := 0
var ticks := 0
var tc: Control
var ok := true
var counter: Node

class Counter extends Node:
	var n := 0
	func _process(_dt: float) -> void:
		n += 1

func _initialize() -> void:
	tc = TouchControls.new()
	tc.scripted = true
	root.add_child(tc)
	counter = Counter.new()
	root.add_child(counter)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 5:
		ok = ok and tc.pause_button != null
		tc.pause_button.pressed.emit()
	elif frame == 7:
		ok = ok and paused and root.has_node("PauseMenu")
		ticks = counter.n
	elif frame == 20:
		ok = ok and counter.n == ticks          # nothing pausable ran while paused
		(root.get_node("PauseMenu") as Node).call("close")
	elif frame == 23:
		ok = ok and not paused and not root.has_node("PauseMenu") and counter.n > ticks
		tc.open_pause()
	elif frame == 25:
		ok = ok and paused
		root.get_node("PauseMenu").queue_free()  # the view went away under it
	elif frame == 28:
		ok = ok and not paused
		print("Pause test: ", ok)
		quit(0 if ok else 1)
		return true
	return false

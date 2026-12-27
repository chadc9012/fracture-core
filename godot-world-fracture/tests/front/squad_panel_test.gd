extends SceneTree
## the SQUAD chip + panel builds, shows a squad's header when one is started (offline: stays "not in a squad"). "squad panel: N failed"
const P := preload("res://scripts/front/squad_panel.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var host := Control.new()
	root.add_child(host)
	var p: Control = P.attach(host)
	await process_frame
	var f := 0
	if p.get_node_or_null("SquadPanel") == null and p.name != "SquadPanel":
		f += 1
	if p._chip.text != "SQUAD" or not p._head.text.begins_with("Not in a squad"):
		f += 1
	p._box.visible = true
	p.chat.say("hello")                    # not in a squad: nothing happens, no error
	print("squad panel: %d failed" % f)
	quit(f)

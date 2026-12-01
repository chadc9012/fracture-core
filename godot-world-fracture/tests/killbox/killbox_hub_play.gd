extends Node
## The Killbox on its own (main.gd _open_killbox → modes_hub.gd with direct "pvp"): the page opens straight on the
## Killbox with its six playlists and the ranks panel, Quickplay VS BOTS hosts an arena match from the playlist with
## its rank, the match's LEAVE comes back to the Killbox page, and BACK there closes the hub (to the main menu).
## Run: godot --headless --path . res://tests/killbox/killbox_hub_play.tscn

const ModesHub := preload("res://scripts/modes/modes_hub.gd")
const Crucible := preload("res://scripts/killbox/crucible.gd")

var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _texts(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	for c in n.find_children("*", "Button", true, false):
		out.append((c as Button).text)
	return out

func _ready() -> void:
	var hub := ModesHub.new()
	hub.direct = "pvp"
	var closed := [false]
	hub.closed.connect(func(): closed[0] = true)
	add_child(hub)
	await get_tree().process_frame
	var t := _texts(hub.page)
	check("the Killbox page opens on its own", t.has("KILLBOX"))
	var lists := 0
	for pl in Crucible.PLAYLISTS:
		if t.has(String(pl.name)):
			lists += 1
	check("all six playlists are on it (%d)" % lists, lists == Crucible.PLAYLISTS.size())
	check("Valor and Glory are shown", t.any(func(s): return String(s).begins_with("VALOR")) and t.any(func(s): return String(s).begins_with("GLORY")))
	hub.pvp_bots = true
	hub._queue("quickplay")
	await get_tree().process_frame
	var v: Control = hub.view
	check("Quickplay hosts a match from the playlist (%s · %s)" % [v.get("arena_id") if v else "", v.get("mode_id") if v else ""], v != null and String(v.get("playlist")) == "quickplay" and String(v.get("mode_id")) in ["clash", "dominion"])
	v.closed.emit()
	await get_tree().process_frame
	check("leaving the match comes back to the Killbox page", hub.view == null and hub.page.visible and _texts(hub.page).has("KILLBOX"))
	var back: Button = null
	for b in hub.page.find_children("*", "Button", true, false):
		if (b as Button).text == "← BACK":
			back = b
	back.pressed.emit()
	check("BACK closes the Killbox (to the main menu)", closed[0])
	print("killbox hub: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)

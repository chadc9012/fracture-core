extends Node
## Online play (Nov 18): who you are online and the rooms the game uses, over Supabase Realtime (realtime.gd).
##   world:<city>       everyone in that city's open world: presence (name, look frame) and positions on foot / in a car
##                      (online_world.gd draws them); street-race lobbies and player challenges are messages here
##   race:<id>          one race between players: the start, each car's progress, the finishes
##   pvp:<arena>        an online Killbox match (arena_view.gd online mode): positions, shots, hits, eliminations
## One node under the root ("Online"), made on first use: `Online.shared(tree)`. Your id is your cloud account's when
## you're signed in (cloud_save.gd), else a guest id kept in user://online.json; your name is your operator's.

const Realtime := preload("res://scripts/net/realtime.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const SAVE := "user://online.json"

var rt: Node
var id := ""
var display := ""
## the open-world shard our squad leader is in (squad_chat.gd), 0 = none; online_world.gd starts there
var squad_shard := 0
## off: no socket at all (the headless tests that don't test online play, the settings toggle)
static var enabled := true
## tests point the socket at a local stand-in
static var url_override := ""

## online play runs in the game; the headless tests stay offline unless they point it at the stand-in
static func live() -> bool:
	return enabled and (url_override != "" or DisplayServer.get_name() != "headless")

static var _node: Node
## made ready to use at once (its identity and socket node exist before it is in the tree) and added to the root
## deferred: a view that asks for it while the root is still adding its children (a mission opened in the same frame
## as the scene that holds it) made add_child fail with "Parent node is busy" and left online play without a node
static func shared(tree: SceneTree) -> Node:
	if _node and is_instance_valid(_node):
		return _node
	var n := tree.root.get_node_or_null("Online")
	if n == null:
		n = load("res://scripts/net/online.gd").new()
		n.name = "Online"
		n._setup(tree)
		tree.root.add_child.call_deferred(n)
	_node = n
	return n

func _ready() -> void:
	if rt == null:
		_setup(get_tree())

func _setup(tree: SceneTree) -> void:
	rt = Realtime.new()
	rt.name = "Realtime"
	if url_override != "":
		rt.url = url_override
	add_child(rt)
	_identity(tree)
	rt.me = id

func _identity(tree: SceneTree) -> void:
	var d := {}
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f:
		var v: Variant = JSON.parse_string(f.get_as_text())
		if v is Dictionary:
			d = v
	var cloud: Node = tree.get_first_node_in_group("cloud")
	var uid := ""
	if cloud and cloud.has_method("signed_in") and cloud.signed_in():
		uid = String(cloud.session.get("user_id", ""))
	if uid != "":
		id = "u-" + uid.left(12)
	else:
		if String(d.get("guest", "")) == "":
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			d.guest = "g-%08x" % rng.randi()
			var w := FileAccess.open(SAVE, FileAccess.WRITE)
			if w:
				w.store_string(JSON.stringify(d))
		id = String(d.guest)
	display = String(CharacterStore.load_look().get("name", "")).strip_edges()
	if display == "":
		display = "Operator " + id.right(4).to_upper()

## a small online preference kept with the guest id (story co-op open / private…)
static func pref(key: String, default: Variant) -> Variant:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f:
		var v: Variant = JSON.parse_string(f.get_as_text())
		if v is Dictionary:
			return (v as Dictionary).get(key, default)
	return default

static func set_pref(key: String, value: Variant) -> void:
	var d := {}
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f:
		var v: Variant = JSON.parse_string(f.get_as_text())
		if v is Dictionary:
			d = v
		f.close()
	d[key] = value
	var w := FileAccess.open(SAVE, FileAccess.WRITE)
	if w:
		w.store_string(JSON.stringify(d))

func online() -> bool:
	return live() and rt.is_open()

func room(name: String) -> RefCounted:
	if not live():
		return null
	return rt.room(name)

## the line for a HUD: connected or not, and how many others share `r`
func status(r: RefCounted = null) -> String:
	if not enabled:
		return "OFFLINE"
	if not rt.is_open():
		return "CONNECTING…"
	return "ONLINE · %d here" % ((r.members.size() + 1) if r else 1)

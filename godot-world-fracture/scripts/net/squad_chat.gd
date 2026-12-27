extends Node
## One squad's chat room (squad_rules.gd): create or join by code, say something, hear only the squad. The leader's open-world
## shard is shared too, so the squad lands in the same 100-player room (online.squad_shard, read by online_world.gd).
const Online := preload("res://scripts/net/online.gd")
const Rules := preload("res://scripts/net/squad_rules.gd")
signal line(from_name: String, text: String)
signal full                         # we were the one too many and stepped out
signal changed                      # who is in the squad, or the squad itself

var net: Node
var room: RefCounted
var code := ""
var kind := "squad"
var _last := {}                     # sender -> time of their last accepted line
var _t := 0.0

func setup(use_net: Node = null) -> void:
	net = use_net if use_net else Online.shared(get_tree())

func in_squad() -> bool:
	return room != null

## start a squad: returns its code ("" when offline)
func create(k := "squad") -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return join(Rules.make_code(rng), k)

## join a squad by code; "" when the code is malformed or we are offline
func join(raw: String, k := "squad") -> String:
	var c := Rules.clean_code(raw)
	if c == "" or net == null:
		return ""
	leave()
	var r: RefCounted = net.room(Rules.room_name(c))
	if r == null:
		return ""
	room = r
	code = c
	kind = k if Rules.KINDS.has(k) else "squad"
	room.track({ "name": net.display, "kind": kind })
	room.message.connect(_on_message)
	room.joined.connect(func(_k: String, _m: Dictionary):
		_enforce_cap()
		changed.emit())
	room.left.connect(func(_k: String): changed.emit())
	changed.emit()
	return code

## a squad holds fireteam 3 / squad 6 / party 12: when more are in the room, the ones with the highest ids step out
func _enforce_cap() -> void:
	if room == null:
		return
	var ids: Array = members().keys()
	ids.append(net.id)
	ids.sort()
	if ids.size() > Rules.capacity(kind) and ids.find(net.id) >= Rules.capacity(kind):
		leave()
		full.emit()

func leave() -> void:
	if room:
		room.leave()
	room = null
	code = ""
	_last.clear()
	if net:
		net.set("squad_shard", 0)
	changed.emit()

func members() -> Dictionary:
	return room.members if room else {}

func member_names() -> Array:
	var out: Array = []
	for k in members().keys():
		out.append(String(members()[k].get("name", k)))
	return out

func say(text: String) -> bool:
	var s := Rules.clean_line(text)
	if room == null or s == "":
		return false
	room.send("chat", { "text": s, "name": net.display })
	line.emit(net.display, s)
	return true

## the squad leader announces which open-world shard they are in; the rest follow it on their next join
func announce_shard(n: int) -> void:
	if room and Rules.leader(net.id, members()) == net.id:
		room.send("shard", { "n": n })

func _on_message(event: String, data: Dictionary, from: String) -> void:
	if not members().has(from):
		return                          # not on this squad's presence list
	if event == "chat":
		if Rules.accept(from, members(), String(data.get("text", "")), float(_last.get(from, -1.0e9)), _t):
			_last[from] = _t
			line.emit(String(members()[from].get("name", "?")), Rules.clean_line(String(data.text)))
	elif event == "shard" and from == Rules.leader(net.id, members()):
		net.set("squad_shard", int(data.get("n", 0)))

func _process(dt: float) -> void:
	_t += dt

func _exit_tree() -> void:
	if room:
		room.leave()

extends Node
## The wanted level on the street (world/wanted.gd; owner, Dec 3: "open world" → a GTA wanted level). street_slice.gd
## owns one. It hands the street racing police (street_life.gd) the street's one wanted level as their heat, so the
## cruisers, roadblocks, siren, escape and bust come with every star; and it adds the rest:
##   crimes      `crime(kind, at)`: witnessed when a walker or an officer is near; street_slice calls it for shots in
##               public (not in a firefight with hostiles), a walker's call to the police and a locked car broken into; this node
##               catches the officers being shot at or downed
##   on foot     from two stars and while you're on foot, officers (then SWAT, a heavy, a drone) come in from up and down the street at
##               SPAWN_M and fight; they never stand again once down, and they leave once the stars are gone
##   their eyes  an officer on foot who can see you keeps the stars from cooling (street_life `extra_seen`)
##   wasted      downed while wanted: the hospital bill (wanted_bill), the stars clear, everyone stands down

const Wanted := preload("res://scripts/world/wanted.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const WITNESS_M := 40.0          # a walker this near sees it
const SPAWN_M := 45.0            # officers come in from this far up or down the street
const SEE_M := 38.0              # an officer this near sees you
const REFILL_S := 6.0            # a downed officer's place is filled again after this

var slice: Node
var wanted: RefCounted = Wanted.new()
var squad: Array = []            # [{e: Enemy, kind}]
var _refill := 0.0
var _rng := RandomNumberGenerator.new()
signal said(line: String)

func setup(s: Node) -> void:
	slice = s
	_rng.seed = 41
	if slice.get("life") and slice.life:
		slice.life.heat = wanted
		slice.life.extra_seen = officer_sees
	var en: Node = slice.get("enemies")
	if en:
		en.enemy_hit.connect(func(e: RefCounted) -> void:
			if _is_officer(e):
				crime("hit_police", e.mover.position))
		en.bot_down.connect(func(e: RefCounted, _team: int, by_player: bool) -> void:
			if by_player and _is_officer(e):
				crime("down_police", e.mover.position))
		en.operator_down.connect(_on_down)

func _is_officer(e: RefCounted) -> bool:
	for s in squad:
		if s.e == e:
			return true
	return false

## the same crime counts again only after this long (a spray of shots is one crime, not thirty)
const AGAIN_S := { "gunfire": 10.0, "hit_police": 8.0, "reported": 20.0, "steal_car": 5.0, "down_police": 0.0 }
var _last := {}

## a crime at `at`: counts when someone saw it; returns the toast line ("" when nothing changed)
func crime(kind: String, at: Vector3) -> String:
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(_last.get(kind, -1e9)) + float(AGAIN_S.get(kind, 5.0)):
		return ""
	if not witnessed(at):
		return ""
	_last[kind] = now
	var line: String = wanted.crime(kind, true)
	_say(line)
	return line

## a walker near enough, or an officer
func witnessed(at: Vector3) -> bool:
	var civ: Node = slice.get("civilians")
	if civ:
		for w in civ.walkers:
			if w.mover.visible and w.mover.position.distance_to(at) < WITNESS_M:
				return true
	return officer_sees(at)

## an officer on foot near enough to see `at`
func officer_sees(at: Vector3) -> bool:
	for s in squad:
		var e: RefCounted = s.e
		if e.target.alive() and e.mover.position.distance_to(at) < SEE_M:
			return true
	return false

func _say(line: String) -> void:
	if line == "":
		return
	said.emit(line)
	if slice.get("controls") and slice.controls:
		slice.controls.toast(line)
	Sound.sfx("buzzer", -8.0)

func step(dt: float) -> void:
	var en: Node = slice.get("enemies")
	if en == null:
		return
	# the downed ones go; the rest stay while the stars do
	var keep: Array = []
	for s in squad:
		var e: RefCounted = s.e
		if not en.enemies.has(e):
			continue
		if wanted.level <= 0 or not e.target.alive():
			if not e.target.alive() and wanted.level > 0:
				_refill = REFILL_S
			if wanted.level <= 0 or float(e.mover.get_meta("down_t", 0.0)) > 6.0:
				en.remove(e)
				continue
			e.mover.set_meta("down_t", float(e.mover.get_meta("down_t", 0.0)) + dt)
		keep.append(s)
	squad = keep
	if wanted.level <= 0:
		return
	_refill = maxf(0.0, _refill - dt)
	if _refill > 0.0 or slice.get("driving_car"):
		return          # at the wheel it's the cruisers' chase (street_life.gd); officers come once you're on foot
	var want: Dictionary = wanted.foot_squad()
	for kind in ["police", "swat", "heavy", "drone"]:
		var have := 0
		for s in squad:
			if s.kind == kind and (s.e as RefCounted).target.alive():
				have += 1
		if have < int(want[kind]):
			_send(kind)
			return          # one a frame: they arrive in a stream, not a wall

func _send(kind: String) -> void:
	var en: Node = slice.enemies
	var op: Node3D = slice.operator
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var at := op.position + Vector3(_rng.randf_range(-6.0, 6.0), 0, dir * SPAWN_M)
	if slice.has_method("street_span"):
		var sp: Vector2 = slice.street_span()
		if at.z < sp.x + 5.0 or at.z > sp.y - 5.0:
			at.z = op.position.z - dir * SPAWN_M
	var type: String = { "police": "police", "swat": "swat", "heavy": "elite", "drone": "drone" }[kind]
	var e: RefCounted = en.spawn(type, at, [at, op.position])
	e.stays_down = true
	e.state = en.State.ALERT
	squad.append({ "e": e, "kind": kind })

func _on_down() -> void:
	if wanted.level <= 0:
		return
	var p := Gear.profile_load()
	var bill: int = wanted.wasted_bill(int(p.get("nex", 0)))
	p.nex = int(p.get("nex", 0)) - bill
	Gear.profile_save(p)
	if slice.get("life") and slice.life and slice.life.has_method("_clear_units"):
		slice.life._clear_units()
	_say("WASTED — the hospital bill: %d Nex" % bill)

## everyone off the street (the view closing)
func clear() -> void:
	var en: Node = slice.get("enemies")
	for s in squad:
		if en:
			en.remove(s.e)
	squad = []

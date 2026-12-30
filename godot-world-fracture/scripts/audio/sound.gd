extends RefCounted
## Static front for the Audio autoload (scripts/audio/audio.gd), for every script that makes sound: `Sound.sfx("rifle")`.
## The autoload registers itself in `inst`; without one (the headless `--script` tests, where autoload names do not
## resolve at compile time) every call is a silent no-op, so the pure rules stay testable and never depend on the mixer.

static var inst: Node = null

static func sfx(name: String, volume_db := 0.0, jitter := 0.08) -> void:
	if inst:
		inst.sfx(name, volume_db, jitter)

## the player's own shot, layered (audio.gd `gun`): the gun and the action cycling under it
static func gun(cue: String, volume_db := 0.0) -> void:
	if inst:
		inst.gun(cue, volume_db)

## where the player is, for the guns' echo (audio.gd SPACES: street / interior / open); pop it when the view closes
static func space_push(owner: Object, kind: String) -> void:
	if inst:
		inst.space_push(owner, kind)

static func space_pop(owner: Object) -> void:
	if inst:
		inst.space_pop(owner)

static func sfx_at(name: String, at: Vector3, from: Vector3, volume_db := 0.0) -> void:
	if inst:
		inst.sfx_at(name, at, from, volume_db)

static func loop(key: String, name: String, volume_db := -6.0, pitch := 1.0) -> void:
	if inst:
		inst.loop(key, name, volume_db, pitch)

static func loop_set(key: String, pitch: float, volume_db: float) -> void:
	if inst:
		inst.loop_set(key, pitch, volume_db)

static func loop_stop(key: String) -> void:
	if inst:
		inst.loop_stop(key)

## 0 = in the air, 1 = fully under: muffles the whole mix and brings in the water bed (audio.gd, eased)
static func underwater(amount: float) -> void:
	if inst:
		inst.set_underwater(amount)

static func loops_stop() -> void:
	if inst:
		inst.loops_stop()

## a looping sound fixed in the world (Dec 1, the sound pass: waterfalls, rivers): a 3D player on `parent` at `at` (in
## the parent's own space), heard within `range_m` and louder near it. Works without the autoload too (it plays nothing in headless tests, but the
## node is there to check). Returns the player.
static func emitter(parent: Node, name: String, at: Vector3, volume_db := 0.0, range_m := 60.0) -> AudioStreamPlayer3D:
	var path := "res://audio/sfx/%s.wav" % name
	if not parent or not ResourceLoader.exists(path):
		return null
	var s := load(path) as AudioStreamWAV
	if s and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s = s.duplicate() as AudioStreamWAV    # the one-shot cue elsewhere keeps its own setting
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = s.data.size() / 2
	var p := AudioStreamPlayer3D.new()
	p.name = "Emitter_" + name
	p.stream = s
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	p.volume_db = volume_db
	p.unit_size = range_m * 0.2
	p.max_distance = range_m
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.autoplay = true
	p.position = at
	parent.add_child(p)
	return p

static func ambience(bed: String, volume_db := -10.0) -> void:
	if inst:
		inst.ambience(bed, volume_db)

static func bed_for(region_or_style: String) -> String:
	return inst.bed_for(region_or_style) if inst else "nexus-hum"

static func music(path: String, volume_db := -6.0) -> void:
	if inst:
		inst.music(path, volume_db)

static func music_stop() -> void:
	if inst:
		inst.music_stop()

static func radio_on(station: String) -> void:
	if inst:
		inst.radio_on(station)

static func radio_next() -> void:
	if inst:
		inst.radio_next()

## the car's sound system's bass (0..1; catalog.gd audio parts)
static func radio_bass(k: float) -> void:
	if inst:
		inst.radio_bass(k)

static func radio_off() -> void:
	if inst:
		inst.radio_off()

static func radio_station() -> String:
	return String(inst.radio.station) if inst else ""

static func radio_line() -> String:
	return inst.radio_line() if inst else "RADIO OFF"

static func voice(id: String) -> void:
	if inst:
		inst.voice(id)

## play a voiced line by its file (scripts/cinema/lines.gd path()); returns its length in seconds, 0 if none
static func voice_path(path: String) -> float:
	return inst.voice_path(path) if inst else 0.0

## someone on the street shouting (reactions.gd): a voiced line played where they stand, quieter with distance, on
## its own few players so it never cuts off a conversation or a cutscene line (and doesn't duck the music)
static func bark(path: String, at: Vector3, from: Vector3, volume_db := 0.0) -> void:
	if inst and inst.has_method("bark"):
		inst.bark(path, at, from, volume_db)

static func voice_stop() -> void:
	if inst:
		inst.voice_stop()

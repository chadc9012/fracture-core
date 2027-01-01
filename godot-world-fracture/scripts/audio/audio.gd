extends Node
## The `Audio` autoload (schedule step 8: sound). One place every system asks for sound, on the four buses the settings
## screen controls (default_bus_layout.tres: Master, Music, SFX, Voices):
##  - `sfx(name)` / `sfx_at(name, at, from)`: a cue from audio/sfx (scripts/build-sfx.py builds the set; an authored WAV of
##    the same name replaces one), from a pool, with a little pitch jitter so repeats never machine-gun; `sfx_at` fades
##    with distance from the listener the caller names (the SubViewports have their own worlds, so distance is done here
##    rather than with AudioStreamPlayer3D)
##  - `loop(key, name)` / `loop_set` / `loop_stop`: engines, rotors, wind — one looping player per key, pitched live
##  - `ambience(bed)`: the regional bed from audio/ambience (the web's AMBIENCE_FILES map, `bed_for(region)`), crossfaded
##  - `music(path)` / `music_stop()`: the title's music; `radio_on(station)` / `radio_next()` / `radio_off()` stream the
##    broadcast (scripts/audio/radio.gd) on the Music bus
##  - `voice(id)`: a recorded line from audio/voices on the Voices bus, ducking the music while it speaks
## Every path is checked with ResourceLoader.exists so a missing file is silence, never an error, and everything runs
## headless (the Dummy driver) so the tests can play through.

const Radio := preload("res://scripts/audio/radio.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Settings := preload("res://scripts/front/settings_store.gd")
const SFX_DIR := "res://audio/sfx/"
const AMBIENCE_DIR := "res://audio/ambience/"
const VOICE_DIR := "res://audio/voices/"
const POOL := 24             # a tank salvo, a burst and the hit ticks at once (Nov 11)
## voice limiting (owner, Jan 1: "Voice limiting at least 10 voices at once"): POOL voices in all (24 ≥ his 10), and no
## one cue holds more than PER_CUE of them — the seventh copy of a gun replaces its own oldest copy instead of taking a
## voice from the explosions, the hits or the speech
const PER_CUE := 6
var _cue_of: Dictionary = {}    # player -> the cue name it is playing
const HEAR_FULL := 4.0        # m: no attenuation inside
const HEAR_FAR := 90.0        # m: silent beyond
const DUCK_DB := -9.0

## the web's regional beds (audio.ts AMBIENCE_FILES), plus the street styles
const BEDS := { "veridan": "forest-wilds", "swamps": "swamp-marsh", "thalassia": "underwater-city", "nexus": "nexus-hum", "frostspire": "frost-spire", "solara": "solara-dunes", "wastelands": "wasteland-wind", "ember": "ember-peaks",
	"neon": "nexus-hum", "neon-city": "nexus-hum", "riverdale": "nexus-hum", "miami": "underwater-city", "coast": "underwater-city", "sky": "wasteland-wind",
	"storm": "wasteland-wind", "crystal-badlands": "solara-dunes", "shattered-reefs": "underwater-city", "goldenreach": "forest-wilds", "old-harrow": "forest-wilds", "floating-islands": "wasteland-wind",
	"eldergrove": "forest-wilds", "skyhaven": "wasteland-wind", "aurora-gate": "frost-spire", "horizon-gate": "wasteland-wind" }

var radio := Radio.new()
var _pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _loops: Dictionary = {}          # key → AudioStreamPlayer
var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _amb_bed := ""
var _amb_fade := 0.0                 # 0 → a is live, 1 → b is live
var _amb_to_b := false
var _music: AudioStreamPlayer
var _music_base_db := 0.0
var _voice: AudioStreamPlayer
var _streams: Dictionary = {}
## what the last call played, for the tests and the HUD: ["sfx", name] / ["voice", id] / ["radio", path]
var last: Array = []
var played: Array[String] = []

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sound.inst = self
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_guns_bus()
	_amb_a = _player("SFX")
	_amb_b = _player("SFX")
	_music = _player("Music")
	_music_bus0 = _music.bus
	_music.finished.connect(_on_music_finished)
	_voice = _player("Voices")
	_voice.finished.connect(func(): _duck(false))
	apply_settings()

# ---------------------------------------------------------------------------------------------------- the guns' space
## Gunfire on its own bus, "Guns" (into SFX, so the SFX volume still rules it), through a reverb set by where the player
## is (Dec 3, "sound audio … better then call of duty"): between the city's buildings a shot slaps back off the walls,
## indoors it booms in the room, out in the lands it barely echoes. Views push their space while they are open and pop it
## as they close (`space_push` / `space_pop`); the top of the stack is the space in force; none = the street.
const GUN_CUES := ["rifle", "smg", "lmg", "sidearm", "sniper", "shotgun", "heavy", "fusion", "launcher", "gun_mech"]
const SPACES := {
	"street":   { "predelay_msec": 55.0, "room_size": 0.55, "damping": 0.55, "spread": 0.8, "hipass": 0.25, "dry": 1.0, "wet": 0.22 },
	"interior": { "predelay_msec": 12.0, "room_size": 0.42, "damping": 0.35, "spread": 0.9, "hipass": 0.15, "dry": 1.0, "wet": 0.32 },
	"open":     { "predelay_msec": 90.0, "room_size": 0.75, "damping": 0.75, "spread": 1.0, "hipass": 0.35, "dry": 1.0, "wet": 0.08 },
}
## the player's own gun, laid under the shot: the action cycling (gun_mech takes), this far under the shot's level
const MECH_DB := -11.0
var _spaces: Array = []        # [[owner id, kind]]
var space := "street"

func _guns_bus() -> void:
	if AudioServer.get_bus_index("Guns") >= 0:
		return
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, "Guns")
	AudioServer.set_bus_send(i, "SFX")
	AudioServer.add_bus_effect(i, AudioEffectReverb.new())
	_apply_space()

## the bus a cue plays on: the guns (and their far takes) on Guns, the rest on SFX
static func bus_for(name: String) -> String:
	var base := name
	for suf in ["_far", "_2", "_3"]:
		if base.ends_with(suf):
			base = base.substr(0, base.length() - suf.length())
	return "Guns" if base in GUN_CUES else "SFX"

func space_push(owner: Object, kind: String) -> void:
	space_pop(owner)
	_spaces.append([owner.get_instance_id(), kind if SPACES.has(kind) else "street"])
	_apply_space()

func space_pop(owner: Object) -> void:
	var id := owner.get_instance_id()
	_spaces = _spaces.filter(func(e: Array) -> bool: return int(e[0]) != id)
	_apply_space()

func _apply_space() -> void:
	space = String(_spaces.back()[1]) if not _spaces.is_empty() else "street"
	var i := AudioServer.get_bus_index("Guns")
	if i < 0 or AudioServer.get_bus_effect_count(i) == 0:
		return
	var r := AudioServer.get_bus_effect(i, 0) as AudioEffectReverb
	var pr: Dictionary = SPACES[space]
	for k in pr:
		r.set(k, float(pr[k]))

## the player's own shot: the gun's cue and, under it, the action cycling
func gun(cue: String, volume_db := 0.0) -> void:
	sfx(cue, volume_db, 0.05)
	sfx("gun_mech", volume_db + MECH_DB, 0.07)

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

## bus volumes from the settings (the settings screen calls this live)
func apply_settings() -> void:
	for pair in [["master", "Master"], ["music", "Music"], ["sfx", "SFX"], ["voices", "Voices"]]:
		var i := AudioServer.get_bus_index(pair[1])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(Settings.get_value(pair[0])), 0.001)))

func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_streams[path] = s
	return s

static func _looping(s: AudioStream, on: bool) -> void:
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if on else AudioStreamWAV.LOOP_DISABLED
		if on:
			(s as AudioStreamWAV).loop_end = (s as AudioStreamWAV).data.size() / 2
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = on
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = on

# ---------------------------------------------------------------------------------------------------- cues
## takes per cue: `rifle`, `rifle_2`, `rifle_3` (tools/make_sfx.py VARIANTS) — one is picked at random each time
var _takes := {}
func _take(name: String) -> String:
	if not _takes.has(name):
		var n := 1
		while ResourceLoader.exists(SFX_DIR + "%s_%d.wav" % [name, n + 1]):
			n += 1
		_takes[name] = n
	var k: int = _takes[name]
	if k <= 1:
		return name
	var i := randi() % k
	return name if i == 0 else "%s_%d" % [name, i + 1]

func sfx(name: String, volume_db := 0.0, jitter := 0.08) -> void:
	var s := _stream(SFX_DIR + _take(name) + ".wav")
	last = ["sfx", name]
	played.append(name)
	if played.size() > 64:
		played.pop_front()
	if s == null:
		return
	# the cue's own cap: at PER_CUE copies playing, the oldest of them takes the new one
	var mine: Array = []
	for q in _pool:
		if q.playing and _cue_of.get(q, "") == name:
			mine.append(q)
	if mine.size() >= PER_CUE:
		var oldest: AudioStreamPlayer = mine[0]
		for q in mine:
			if q.get_playback_position() > oldest.get_playback_position():
				oldest = q
		_start(oldest, s, name, volume_db, jitter)
		return
	# a free player if there is one, else the one that started longest ago — except a footstep, which never cuts off
	# another sound (a squad sprinting must not steal the gunfire's voices)
	var p := _pool[_pool_i % POOL]
	var free := false
	for i in POOL:
		var q := _pool[(_pool_i + i) % POOL]
		if not q.playing:
			p = q
			_pool_i += i
			free = true
			break
	if not free and name.begins_with("step"):
		return
	_pool_i += 1
	_start(p, s, name, volume_db, jitter)

func _start(p: AudioStreamPlayer, s: AudioStream, name: String, volume_db: float, jitter: float) -> void:
	p.stream = s
	p.bus = bus_for(name)
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-jitter, jitter)
	_cue_of[p] = name
	p.play()

## a cue in the world: quieter with distance from the listener (the operator or the camera)
## past this a gun with a recorded far take (`rifle_far`, tools/make_recorded_sfx.py) plays that instead: a shot across
## the street is its rolling report, not a quieter crack
const FAR_FROM := 30.0

func sfx_at(name: String, at: Vector3, from: Vector3, volume_db := 0.0) -> void:
	var d := at.distance_to(from)
	if d >= HEAR_FAR:
		return
	var att := 0.0 if d <= HEAR_FULL else -6.0 * log(d / HEAR_FULL) / log(2.0)
	if d > FAR_FROM and _has_far(name):
		# the far take is already distant and quieter: it takes half the fall-off from FAR_FROM on
		sfx(name + "_far", volume_db - 6.0 * log(FAR_FROM / HEAR_FULL) / log(2.0) - 3.0 * log(d / FAR_FROM) / log(2.0) + 6.0, 0.04)
		return
	sfx(name, volume_db + att)

var _far := {}
func _has_far(name: String) -> bool:
	if not _far.has(name):
		_far[name] = ResourceLoader.exists(SFX_DIR + name + "_far.wav")
	return _far[name]

# ---------------------------------------------------------------------------------------------------- loops
func loop(key: String, name: String, volume_db := -6.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p == null:
		p = _player("SFX")
		_loops[key] = p
	var s := _stream(SFX_DIR + name + ".wav")
	if s == null:
		return
	_looping(s, true)
	if p.stream != s or not p.playing:
		p.stream = s
		p.play()
	p.volume_db = volume_db
	p.pitch_scale = pitch

func loop_set(key: String, pitch: float, volume_db: float) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p:
		p.pitch_scale = clampf(pitch, 0.3, 3.0)
		p.volume_db = volume_db

func loop_stop(key: String) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p:
		p.stop()

func loops_stop() -> void:
	for k in _loops:
		(_loops[k] as AudioStreamPlayer).stop()


# ------------------------------------------------------------------------------------------------ underwater
## Under the surface everything is muffled (owner list Dec 5, "Sound: ... underwater"): a low-pass on the Master bus whose
## cutoff closes as `amount` goes 0 -> 1, plus a bed of rumble and bubbles. `set_underwater` is the target; it eases in and
## out (a dive is not a switch) from `_process` (`_underwater_step`).
const UW_OPEN_HZ := 20500.0
const UW_SHUT_HZ := 650.0
var _uw := 0.0
var _uw_target := 0.0
var _uw_fx: AudioEffectLowPassFilter

## the low-pass cutoff for a muffle amount (exponential, so it sweeps evenly to the ear)
static func underwater_cutoff(amount: float) -> float:
	return UW_OPEN_HZ * pow(UW_SHUT_HZ / UW_OPEN_HZ, clampf(amount, 0.0, 1.0))

func set_underwater(amount: float) -> void:
	_uw_target = clampf(amount, 0.0, 1.0)

func underwater_now() -> float:
	return _uw

func _underwater_step(dt: float) -> void:
	if is_equal_approx(_uw, _uw_target):
		return
	_uw = move_toward(_uw, _uw_target, dt * 3.0)
	_apply_underwater()

func _apply_underwater() -> void:
	if _uw_fx == null:
		_uw_fx = AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(0, _uw_fx)
	AudioServer.set_bus_effect_enabled(0, AudioServer.get_bus_effect_count(0) - 1, _uw > 0.001)
	_uw_fx.cutoff_hz = underwater_cutoff(_uw)
	if _uw > 0.001:
		loop("underwater", "underwater", lerpf(-40.0, -14.0, _uw), 1.0)
	else:
		loop_stop("underwater")

# ---------------------------------------------------------------------------------------------------- ambience
static func bed_for(region_or_style: String) -> String:
	return String(BEDS.get(region_or_style, "nexus-hum"))

func ambience_bed() -> String:
	return _amb_bed

func music_playing() -> bool:
	return _music.playing

## crossfade to a bed ("" = fade out)
func ambience(bed: String, volume_db := -10.0) -> void:
	if bed == _amb_bed:
		return
	_amb_bed = bed
	var target := _amb_b if not _amb_to_b else _amb_a
	_amb_to_b = not _amb_to_b
	target.volume_db = -60.0
	if bed == "":
		target.stop()
	else:
		var s := _stream(AMBIENCE_DIR + bed + ".mp3")
		if s == null:
			target.stop()
		else:
			_looping(s, true)
			target.stream = s
			target.play()
	target.set_meta("base_db", volume_db)

func _process(dt: float) -> void:
	_underwater_step(dt)
	# the ambience crossfade
	var want := 1.0 if _amb_to_b else 0.0
	_amb_fade = move_toward(_amb_fade, want, dt / 1.8)
	var live := _amb_b if _amb_to_b else _amb_a
	var dying := _amb_a if _amb_to_b else _amb_b
	var k := _amb_fade if _amb_to_b else 1.0 - _amb_fade
	live.volume_db = lerpf(-60.0, float(live.get_meta("base_db", -10.0)), k)
	dying.volume_db = lerpf(float(dying.get_meta("base_db", -10.0)), -60.0, k)
	if k >= 1.0 and dying.playing:
		dying.stop()

# ---------------------------------------------------------------------------------------------------- music and radio
func music(path: String, volume_db := -6.0) -> void:
	radio.station = ""
	var s := _stream(path)
	if s == null:
		return
	_looping(s, true)
	_music_base_db = volume_db
	_music.stream = s
	_music.volume_db = volume_db
	_music.play()

func music_stop() -> void:
	_music.stop()
	radio.station = ""

## each recording's gain to an even loudness (tools/radio_gain.py → data/radio_gain.json): ads, idents and talk no longer
## drop 10–18 dB under the songs
var _radio_gain: Dictionary = {}
func _gain_of(path: String) -> float:
	if _radio_gain.is_empty():
		var f := FileAccess.open("res://data/radio_gain.json", FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_radio_gain = d if d is Dictionary else { "": 0.0 }
	return float(_radio_gain.get(path, 0.0))

func radio_on(station: String) -> void:
	radio.tune(station)
	_music_base_db = -2.0 + 3.0 * radio_bass_k     # a sound system plays it louder
	_play_on_air()

## the car's sound system (catalog.gd audio parts, `bass` 0..1; owner Dec 30 "sound systems"): the radio runs through
## the CarStereo bus, its low end lifted up to +9 dB and the whole a little louder; 0 takes it back to the plain radio
var radio_bass_k := 0.0
var _music_bus0 := "Master"
func radio_bass(k: float) -> void:
	radio_bass_k = clampf(k, 0.0, 1.0)
	var i := AudioServer.get_bus_index("CarStereo")
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, "CarStereo")
		AudioServer.set_bus_send(i, "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master")
		AudioServer.add_bus_effect(i, AudioEffectEQ6.new())
	var eq := AudioServer.get_bus_effect(i, 0) as AudioEffectEQ6
	eq.set_band_gain_db(0, 9.0 * radio_bass_k)    # 32 Hz
	eq.set_band_gain_db(1, 7.0 * radio_bass_k)    # 100 Hz
	eq.set_band_gain_db(2, 2.0 * radio_bass_k)    # 320 Hz
	_music.bus = "CarStereo" if radio_bass_k > 0.0 else _music_bus0
	_music_base_db = -2.0 + 3.0 * radio_bass_k if radio.station != "" else _music_base_db
	if _music.playing and radio.station != "":
		_music.volume_db = _music_base_db + _gain_of(String(_music.stream.resource_path)) if _music.stream else _music.volume_db

func radio_next() -> void:
	var nxt := Radio.next_station(radio.station)
	if nxt == "":
		radio_off()
	else:
		radio_on(nxt)

func radio_off() -> void:
	radio.station = ""
	_music.stop()

func radio_line() -> String:
	return radio.line()

func _play_on_air() -> void:
	var now := radio.on_air()
	if now.is_empty():
		_music.stop()
		return
	var s := _stream(String(now.path))
	last = ["radio", String(now.path)]
	if s == null:
		# a missing recording: skip it
		radio.advance()
		if radio.station != "":
			call_deferred("_play_on_air")
		return
	_looping(s, false)
	_music.stream = s
	_music_base_db = -2.0 + _gain_of(String(now.path))
	_music.volume_db = _music_base_db
	_music.play()

func _on_music_finished() -> void:
	if radio.station != "":
		radio.advance()
		_play_on_air()

# ---------------------------------------------------------------------------------------------------- voices
func voice(id: String) -> void:
	var s := _stream(VOICE_DIR + id + ".wav")
	last = ["voice", id]
	if s == null:
		return
	_voice.stream = s
	_voice.play()
	_duck(true)

## a voiced line from anywhere (the cutscenes and the mission's subtitles: audio/voices/lines); returns its length
func voice_path(path: String) -> float:
	var s := _stream(path)
	last = ["voice", path]
	if s == null:
		return 0.0
	_voice.stream = s
	_voice.play()
	_duck(true)
	return s.get_length()

func voice_stop() -> void:
	_voice.stop()

## street barks (Sound.bark): three players taken in turn, attenuated like sfx_at; past BARK_FAR nothing plays
const BARK_FAR := 45.0
var _barks: Array[AudioStreamPlayer] = []
var _bark_i := 0
func bark(path: String, at: Vector3, from: Vector3, volume_db := 0.0) -> void:
	var d := at.distance_to(from)
	if d >= BARK_FAR:
		return
	var s := _stream(path)
	last = ["bark", path]
	if s == null:
		return
	if _barks.is_empty():
		for i in 3:
			_barks.append(_player("Voices"))
	var p: AudioStreamPlayer = _barks[_bark_i % _barks.size()]
	_bark_i += 1
	p.stream = s
	p.volume_db = volume_db + (0.0 if d <= HEAR_FULL else -6.0 * log(d / HEAR_FULL) / log(2.0))
	p.pitch_scale = randf_range(0.97, 1.03)
	p.play()

func _duck(on: bool) -> void:
	_music.volume_db = _music_base_db + (DUCK_DB if on else 0.0)

func stop_all() -> void:
	loops_stop()
	ambience("")
	music_stop()
	_voice.stop()

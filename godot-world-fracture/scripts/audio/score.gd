extends Node
## Mission music (owner, Dec 6: "I want separate cinematic music for missions"). Every mission has its own score and
## every scene its own cue: a chapter names its cue (`music` in tools/campaign/story/ch*.py, the cue list in
## data/music/score.json) and this node cross-fades to it. Boss cues climb through their phases (`_p2`, `_p3`) as the
## boss's hull falls.
##
## Which file plays, first that exists:
##   res://audio/score/m<mission>/<cue>.ogg               the owner's own track for this mission (AI-made, dropped in)
##   res://audio/score/themes/<theme>.ogg                 the owner's recurring theme (the Harbinger, the Five, Cole)
##   res://audio/score/placeholder/m<mission>/<cue>.ogg   Claude's placeholder score (tools/make_score.py)
##   res://audio/score/placeholder/themes/<theme>.ogg
## So a track the owner adds replaces its placeholder with no code change. The cue sheets with the prompts:
## docs/story/fracture-descent/music-cue-sheets.md.

const SCORE := "res://data/music/score.json"
const FADE := 1.6
const VOLUME_DB := -9.0

static var _score: Dictionary = {}

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _on_a := true
var mission := ""
var cue := ""
var phase := 1
var playing_path := ""

static func score() -> Dictionary:
	if _score.is_empty():
		var f := FileAccess.open(SCORE, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_score = d if d is Dictionary else { "missions": {} }
	return _score

static func cue_def(mission_id: String, cue_id: String) -> Dictionary:
	var own: Dictionary = (score().get("missions", {}).get(mission_id, {}).get("cues", {}) as Dictionary).get(cue_id, {})
	if not own.is_empty():
		return own
	# a recurring theme (the Harbinger's, the Five's, Cole's) plays in any mission that names it
	for m in score().get("missions", {}).values():
		var d: Dictionary = (m.get("cues", {}) as Dictionary).get(cue_id, {})
		if String(d.get("theme", "")) != "":
			return d
	return {}

## the file a cue plays at a phase ("" = none): the owner's track first, then the placeholder
static func path_for(mission_id: String, cue_id: String, ph := 1) -> String:
	var d := cue_def(mission_id, cue_id)
	if d.is_empty():
		return ""
	var theme := String(d.get("theme", ""))
	var suffix := "" if ph <= 1 else "_p%d" % ph
	var names: Array = []
	if theme != "":
		names = ["res://audio/score/themes/%s%s.ogg" % [cue_id, suffix], "res://audio/score/placeholder/themes/%s%s.ogg" % [cue_id, suffix]]
	else:
		names = ["res://audio/score/m%s/%s%s.ogg" % [mission_id, cue_id, suffix], "res://audio/score/placeholder/m%s/%s%s.ogg" % [mission_id, cue_id, suffix]]
	for p: String in names:
		if ResourceLoader.exists(p):
			return p
	return ""

func _ready() -> void:
	_a = _player()
	_b = _player()

func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = -60.0
	if AudioServer.get_bus_index("Music") >= 0:
		p.bus = "Music"
	add_child(p)
	return p

## cross-fade to a mission's cue (the same cue keeps playing; "" fades out)
func play(mission_id: String, cue_id: String, ph := 1) -> void:
	if cue_id == "":
		stop()
		return
	var path := path_for(mission_id, cue_id, ph)
	if path == "" and ph > 1:
		path = path_for(mission_id, cue_id, 1)      # a boss cue without phase versions keeps its one track
	mission = mission_id
	cue = cue_id
	phase = ph
	if path == "" or path == playing_path:
		return
	var s: Variant = load(path)
	if not (s is AudioStream):
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	playing_path = path
	var into := _b if _on_a else _a
	var out := _a if _on_a else _b
	_on_a = not _on_a
	into.stream = s
	into.volume_db = -40.0
	into.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(into, "volume_db", VOLUME_DB, FADE)
	tw.tween_property(out, "volume_db", -60.0, FADE)
	tw.chain().tween_callback(out.stop)

## the boss's hull fraction (1 → 0): phase 2 under two thirds, phase 3 under one third
func boss_hull(frac: float) -> void:
	if cue == "" or String(cue_def(mission, cue).get("type", "")) != "boss":
		return
	var ph := 1 if frac > 0.66 else (2 if frac > 0.33 else 3)
	if ph > phase:
		play(mission, cue, ph)

func stop() -> void:
	cue = ""
	playing_path = ""
	for p in [_a, _b]:
		if p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -60.0, FADE)
			tw.tween_callback(p.stop)

func is_playing() -> bool:
	return (_a.playing and _a.volume_db > -50.0) or (_b.playing and _b.volume_db > -50.0)

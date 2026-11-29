extends RefCounted
## The radio (schedule step 8; a port of src/game/radio-stations.ts over data/radio.json, exported by
## scripts/export-godot-radio.ts): the owner's stations that have recordings, each a linear broadcast — tuning in plays the
## station's short ID, then the rotation in order, and after every `ad_every` programs one original commercial (never
## mid-song). Pure: `on_air()` says what plays now, `advance()` moves past the item that just finished, `tune()` picks a
## station. The Audio autoload streams it; the saved station id lives in the player's settings ("radio").

const PATH := "res://data/radio.json"
## the pirate station (owner, Nov 29: "Jetset radio style", the pirate radio DJ): not in the exported dial — an original DJ
## (data/pirate_dj.json, voiced by tools/make_pirate_radio.py) over the dial's own music, cutting in after every track
## with word from the street. The voiced line is general; `line()` names what's actually on: this week's exotic at the
## black market, today's hot stock, the meets.
const PIRATE := "pirate"
const PIRATE_PATH := "res://data/pirate_dj.json"
const PIRATE_MIX := ["hiphop", "house", "oldschool"]     # whose records the pirates spin, a track of each in turn
const Gear := preload("res://scripts/gear/gear_store.gd")

static var _data: Dictionary = {}
static var _pirate: Dictionary = {}
static var _all: Array = []

var station := ""          # "" = off
var intro := true           # the station ID still to play
var program := 0
var since_ad := 0
var ad := 0
var ad_break := false

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_data = parsed if parsed is Dictionary else { "stations": [], "ads": [], "adEvery": 2 }
	return _data

static func stations() -> Array:
	if _all.is_empty():
		_all = (data().stations as Array).duplicate()
		var p := pirate_def()
		if not p.is_empty():
			_all.append(p)
	return _all

static func pirate_data() -> Dictionary:
	if _pirate.is_empty():
		var f := FileAccess.open(PIRATE_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_pirate = parsed if parsed is Dictionary else { "segments": [] }
	return _pirate

## the pirate station as a dial entry: its ident, and the mixed stations' records interleaved
static func pirate_def() -> Dictionary:
	var pd := pirate_data()
	if (pd.get("segments", []) as Array).is_empty():
		return {}
	var lists: Array = []
	for id in PIRATE_MIX:
		for st in data().stations:
			if String(st.id) == id:
				lists.append(st.tracks)
	var tracks: Array = []
	var i := 0
	var more := true
	while more:
		more = false
		for l in lists:
			if i < (l as Array).size():
				tracks.append(l[i])
				more = true
		i += 1
	return { "id": PIRATE, "name": String(pd.get("name", "Pirate 88.3")), "genre": "Pirate radio", "ident": pd.get("ident"), "tracks": tracks, "dj": true }

## the HUD's word from the street for a segment's topic, from what's really on today
static func pirate_line(topic: String, day: int = -1) -> String:
	if day < 0:
		day = Gear.today()
	var stock := Gear.shop_stock("rusty", day)
	match topic:
		"exotic":
			for o in stock:
				if bool(o.get("exotic", false)):
					return "this week's exotic at Rusty Trigger: %s · %d Nex" % [String(o.name), int(o.price)]
		"hot":
			for o in stock:
				if bool(o.get("hot", false)):
					return "hot at the black market today: %s · %d Nex" % [String(o.name), int(o.price)]
		"contraband":
			var names: Array[String] = []
			for o in stock:
				if String(o.get("kind", "")) == "contraband":
					names.append(String(o.name))
			return "contraband at Rusty Trigger: " + ", ".join(names)
		"race":
			return "street meets on the avenue · follow the Race pins"
		"skate":
			return "skate race at the yellow ring, east sidewalk · gold under 1:40"
	return "you're on Rooftop Signal · stay loud"

## how many programs between breaks: the pirates cut in after every track
static func every(id: String) -> int:
	return 1 if id == PIRATE else int(data().get("adEvery", 2))

static func station_def(id: String) -> Dictionary:
	for s in stations():
		if String(s.id) == id:
			return s
	return {}

static func station_ids() -> Array[String]:
	var out: Array[String] = []
	for s in stations():
		out.append(String(s.id))
	return out

## the station after `id` on the dial ("" → the first; the last → off)
static func next_station(id: String) -> String:
	var ids := station_ids()
	if ids.is_empty():
		return ""
	if id == "":
		return ids[0]
	var i := ids.find(id)
	return "" if i < 0 or i == ids.size() - 1 else ids[i + 1]

func tune(id: String) -> void:
	station = id
	intro = true
	program = 0
	since_ad = 0
	ad = 0
	ad_break = false

## what plays now: {title, artist, path, advertisement, ident}, or {} when off
func on_air() -> Dictionary:
	var def := station_def(station)
	if def.is_empty():
		return {}
	var ident: Variant = def.get("ident")
	if intro and ident is Dictionary:
		return { "title": String(ident.title), "artist": String(ident.artist), "path": String(ident.path), "advertisement": false, "ident": true }
	if ad_break and station == PIRATE:
		var segs: Array = pirate_data().get("segments", [])
		if not segs.is_empty():
			var sg: Dictionary = segs[ad % segs.size()]
			return { "title": String(pirate_data().get("dj", "DJ")), "artist": String(def.name), "path": String(sg.path), "advertisement": false, "ident": false, "dj": true, "topic": String(sg.topic) }
	if ad_break:
		var ads: Array = data().ads
		if not ads.is_empty():
			var a: Dictionary = ads[ad % ads.size()]
			return { "title": String(a.title), "artist": String(a.artist), "path": String(a.path), "advertisement": true, "ident": false }
	var tracks: Array = def.tracks
	if tracks.is_empty():
		return {}
	var t: Dictionary = tracks[maxi(0, program) % tracks.size()]
	return { "title": String(t.title), "artist": String(t.artist), "path": String(t.path), "advertisement": false, "ident": false }

## the item that was on air finished: the ID leads into the first program (it never counts toward an ad break), a finished
## program counts toward the next break, a finished ad returns to the music
func advance() -> void:
	if intro:
		intro = false
		ad_break = false
		return
	if ad_break:
		ad += 1
		since_ad = 0
		ad_break = false
		return
	program += 1
	since_ad += 1
	ad_break = since_ad >= every(station)

## the HUD line: "BLOCK SIGNAL · Kinggg Dream — Bodega Gate"
func line() -> String:
	var now := on_air()
	if now.is_empty():
		return "RADIO OFF"
	var def := station_def(station)
	if bool(now.ident):
		return "%s · tuning in" % String(def.name).to_upper()
	if bool(now.get("dj", false)):
		return "%s · %s: %s" % [String(def.name).to_upper(), String(now.title).to_upper(), pirate_line(String(now.topic))]
	if bool(now.advertisement):
		return "%s · a word from %s" % [String(def.name).to_upper(), String(now.title)]
	return "%s · %s — %s" % [String(def.name).to_upper(), String(now.artist), String(now.title)]

extends RefCounted
## The World Story (owner, Nov 29: Shangri-La Frontier's shared world progress, in the game's own version). One meter for
## the whole game: every player's big clears push it — a boss, a raid, a unique, a unique scenario, story missions — and
## at each threshold the world turns a page for everyone: a stage name, a world announcement, and what it opens.
##
## Each profile keeps what it gave (`world_story.points`, riding the cloud save as data.godot.profile.data.world_story);
## the web's /api/world-story sums every save and returns the world's total (`fetch`), cached in the profile as
## `world_story.global` with the time it was read. Offline the meter is what you gave yourself plus the last total read.
## The stage is read by the systems it opens: unique scenarios (`when.story`, scenarios.gd), the forge's Legendary odds
## (`legend_mult`), and the materials raids pay (`raid_mult`).

const Gear := preload("res://scripts/gear/gear_store.gd")

## what a payment gives the meter, by Progression.grant's source
const POINTS := { "boss": 5, "raid": 25, "unique": 50, "scenario": 10, "quest": 2, "mission": 2, "killbox_win": 1, "army": 1 }
const STAGES := [
	{ "at": 0, "name": "The Silence After", "text": "The Fracture has settled into an uneasy quiet. Nobody knows what the world will do next." },
	{ "at": 1000, "name": "I · The Tides Answer", "text": "So many Resonants fighting in the open has woken the rifts. New unique scenarios now wait in the wilds for everyone." },
	{ "at": 5000, "name": "II · The Anvil Accord", "text": "The forges of Nexus pool what they have learned. Legendary odds at every anvil rise by a quarter, for everyone." },
	{ "at": 20000, "name": "III · The Deep Shift", "text": "The raids have cracked the old vaults open. Every raid clear pays half again the materials, for everyone." },
	{ "at": 60000, "name": "IV · The Fracture Turns", "text": "The world has changed because of you. Everyone who gave to it carries the title Witness of the Turning." },
]
const TITLE := "Witness of the Turning"
## the web game's published host (sky_sovereign.gd serves its world-firsts from the same place)
const WEB := "https://world-fracture.lovable.app"

static func state(p: Dictionary) -> Dictionary:
	if not (p.get("world_story") is Dictionary):
		p["world_story"] = {}
	var w: Dictionary = p.world_story
	if not w.has("points"):
		w["points"] = 0
	if not (w.get("global") is Dictionary):
		w["global"] = { "points": 0, "at": 0 }
	if not w.has("seen"):
		w["seen"] = 0
	return w

static func given(p: Dictionary) -> int:
	return int(state(p).points)

## the world's total as far as this profile knows: the last total read from the web, or what you gave if that is more
static func total(p: Dictionary) -> int:
	return maxi(int(state(p).global.points), given(p))

static func stage_of(points: int) -> int:
	var s := 0
	for i in STAGES.size():
		if points >= int(STAGES[i].at):
			s = i
	return s

static func stage(p: Dictionary) -> int:
	return stage_of(total(p))

## 0..1 through the current stage toward the next (1 at the last)
static func progress(p: Dictionary) -> float:
	var s := stage(p)
	if s >= STAGES.size() - 1:
		return 1.0
	var a := float(STAGES[s].at)
	var b := float(STAGES[s + 1].at)
	return clampf((float(total(p)) - a) / (b - a), 0.0, 1.0)

## a payment's share (Progression.grant); returns the toast lines (a stage turning shows its announcement)
static func contribute(p: Dictionary, source: String) -> Array:
	var n := int(POINTS.get(source, 0))
	if n <= 0:
		return []
	var before := stage(p)
	state(p).points = given(p) + n
	return announcements(p) if stage(p) > before else []

## the stages that turned since this profile last saw one (each told once)
static func announcements(p: Dictionary) -> Array:
	var w := state(p)
	var s := stage(p)
	var out: Array = []
	while int(w.seen) < s:
		w.seen = int(w.seen) + 1
		var st: Dictionary = STAGES[int(w.seen)]
		out.append("WORLD STORY · %s — %s" % [String(st.name), String(st.text)])
		if int(w.seen) == STAGES.size() - 1 and given(p) > 0:
			var titles: Array = p.get("titles", []) if p.get("titles") is Array else []
			if not titles.has(TITLE):
				titles.append(TITLE)
			p["titles"] = titles
	return out

# ------------------------------------------------------------------------------------------------- what it opens
static func legend_mult(p: Dictionary) -> float:
	return 1.25 if stage(p) >= 2 else 1.0

static func raid_mult(p: Dictionary) -> float:
	return 1.5 if stage(p) >= 3 else 1.0

# ------------------------------------------------------------------------------------------------- the world's total
## parse /api/world-story: {points, firsts} ({} when the body is not what it should be)
static func parse(body: String) -> Dictionary:
	var j: Variant = JSON.parse_string(body)
	if not (j is Dictionary) or not ((j as Dictionary).has("points")):
		return {}
	return { "points": int(j.points), "firsts": j.get("firsts", {}) if j.get("firsts") is Dictionary else {} }

## takes in a read: the total and the forge's world-firsts; returns the announcements it brings
static func take(p: Dictionary, read: Dictionary, now_unix: int) -> Array:
	if read.is_empty():
		return []
	state(p).global = { "points": int(read.points), "at": now_unix }
	if read.get("firsts") is Dictionary:
		state(p)["firsts"] = read.firsts
	return announcements(p)

## the world's first Legendary of a blueprint as last read ({} unknown)
static func first_of(p: Dictionary, bp: String) -> Dictionary:
	var f: Variant = state(p).get("firsts", {})
	return (f as Dictionary).get(bp, {}) if f is Dictionary else {}

## asks the web for the world's total (null-safe: {} offline or on any failure). `owner` hosts the request.
static func fetch(owner: Node) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 8.0
	owner.add_child(http)
	if http.request(WEB + "/api/world-story") != OK:
		http.queue_free()
		return {}
	var res: Array = await http.request_completed
	http.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		return {}
	return parse((res[3] as PackedByteArray).get_string_from_utf8())

extends RefCounted
## The World Street Championship (owner, Dec 5: "use this link to design races in game"; docs/racing-championship-design.md
## §5): a season of six rounds on the championship's tracks (track_pack.gd SERIES, in `round` order), points by place,
## the standings across the season's drivers, and the champion's reward when the sixth round is run. Rounds are raced in
## order; running an earlier one again is practice and scores nothing. Each scored round also counts on the street
## ladder (street_career.gd's reputation, UNKNOWN to LEGEND). Saved to street_championship.json. Pure, no nodes.

const TrackPack := preload("res://scripts/racing/track_pack.gd")
const SAVE_PATH := "user://street_championship.json"
## the points by finishing place (the top ten score)
const POINTS := [25, 18, 15, 12, 10, 8, 6, 4, 2, 1]
## the street reputation a round pays by place (the later rounds are the harder races)
const REP := [[220, 140, 90, 50], [260, 160, 100, 60], [340, 200, 120, 70], [420, 250, 150, 80], [520, 300, 180, 90], [700, 400, 220, 110]]
## the season's prize to its top three, and what the champion is called
const BONUS := [50000, 25000, 12000]
const TITLE := "World Street Champion"
const PLAYER := "You"

var season := 1
## track id -> {place, order: [names in finishing order]}
var results := {}
var points := {}
var titles := 0
var path := SAVE_PATH

static func rounds() -> Array:
	return TrackPack.series_ids()

## the next round to race this season ("" once all six are run)
func next_round() -> String:
	for id in rounds():
		if not results.has(id):
			return id
	return ""

func round_of(id: String) -> int:
	return rounds().find(id) + 1

func finished() -> bool:
	return next_round() == ""

## the standings: [[name, points]], most first (ties by the better best finish, then by name)
func standings() -> Array:
	var best := {}
	for id in results:
		var order: Array = results[id].order
		for i in order.size():
			var n := String(order[i])
			best[n] = mini(int(best.get(n, 99)), i + 1)
	var rows: Array = []
	for n in points:
		rows.append([n, int(points[n]), int(best.get(n, 99))])
	rows.sort_custom(func(a, b):
		if a[1] != b[1]:
			return a[1] > b[1]
		if a[2] != b[2]:
			return a[2] < b[2]
		return String(a[0]) < String(b[0]))
	return rows.map(func(r): return [r[0], r[1]])

func position_of(name: String) -> int:
	var rows := standings()
	for i in rows.size():
		if rows[i][0] == name:
			return i + 1
	return rows.size() + 1

## a round run: `order` is every driver's name in finishing order (the player as "You"). Scores it when it is the next
## round; returns {scored, round, place, points, rep (the ladder's {nex, rep, tier_up}), done, champion, bonus, title}
func record(id: String, order: Array, career: RefCounted = null) -> Dictionary:
	var out := { "scored": false, "round": round_of(id), "place": order.find(PLAYER) + 1, "points": 0, "rep": {},
		"done": false, "champion": "", "bonus": 0, "title": "" }
	if id != next_round() or id == "":
		return out
	for i in order.size():
		var n := String(order[i])
		var pts: int = POINTS[i] if i < POINTS.size() else 0
		points[n] = int(points.get(n, 0)) + pts
		if n == PLAYER:
			out.points = pts
	if not points.has(PLAYER):
		points[PLAYER] = 0
	results[id] = { "place": out.place, "order": order.duplicate() }
	out.scored = true
	if career and out.place > 0:
		var r: Array = REP[clampi(out.round - 1, 0, REP.size() - 1)]
		out.rep = career.finish("championship-%s" % id, out.place, { "prize": [0], "rep": r })
	if finished():
		out.done = true
		var rows := standings()
		out.champion = String(rows[0][0])
		var mine := position_of(PLAYER)
		if mine <= BONUS.size():
			out.bonus = int(BONUS[mine - 1])
		if mine == 1:
			titles += 1
			out.title = TITLE
	return out

## a fresh season (the last one's titles kept)
func new_season() -> void:
	season += 1
	results = {}
	points = {}

func to_dict() -> Dictionary:
	return { "season": season, "results": results, "points": points, "titles": titles }

func from_dict(d: Dictionary) -> void:
	season = int(d.get("season", 1))
	results = d.get("results", {})
	points = d.get("points", {})
	titles = int(d.get("titles", 0))

func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))

static func load_or_fresh(from := SAVE_PATH) -> RefCounted:
	var c = load("res://scripts/racing/street_championship.gd").new()
	c.path = from
	var f := FileAccess.open(from, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			c.from_dict(d)
	return c

extends RefCounted
## One-claim unique encounters (owner, Dec 6: "only a solo or one party can claim these rewards and once a unique
## encounter is defeated no one can do them again no replay … give the players that defeated it a title and amazing
## rewards … this goes for all the unique encounter bosses not just Vyrak").
##
## The authority is the web game's claim board (src/routes/api/unique-claims.ts): one row per unique, first accepted
## POST wins (primary key), so two parties finishing at once cannot both win. The phone game and the web game share
## it (the same encounter ids), so a boss claimed in either is gone in both.
##   GET  <WEB>/api/unique-claims            -> { claims: [{ uniqueId, callsign, party, at }] }
##   POST <WEB>/api/unique-claims (Bearer)   -> { won, claim }   (400: not claimable — story-locked or a returning anomaly)
##
## The profile keeps the last board read (`unique_claims` = { id: { callsign, party, at } }) so the journal and the lairs
## know offline, and a kill made with no connection waits in `unique_claim_pending` until it can be posted: the server
## still decides, so a kill posted late loses to one that reached it first (and earns no claim reward). The claimer's
## title and the exclusive reward are paid only on `won` (encounters.gd `claim_rewards`).

const WEB := "https://world-fracture.lovable.app"
const SESSION := "user://session.json"
## the uniques the web keeps replayable on purpose (src/game/unique-claims.ts STORY_LOCKED_UNIQUES and the region
## anomalies that come back): the main story never depends on a claimable one
const NOT_CLAIMABLE := ["vaelith", "unbroken-glass", "system-core"]

## tests only: answer every claim as a winning server would, with no network (tests set it; the game never does)
static var fake_server := false

static func claimable(eid: String) -> bool:
	return eid != "" and not NOT_CLAIMABLE.has(eid)

## the board as this profile last read it
static func board(p: Dictionary) -> Dictionary:
	var b: Variant = p.get("unique_claims", {})
	return b if b is Dictionary else {}

static func claim_of(p: Dictionary, eid: String) -> Dictionary:
	var c: Variant = board(p).get(eid, {})
	return c if c is Dictionary else {}

static func is_claimed(p: Dictionary, eid: String) -> bool:
	return claimable(eid) and not claim_of(p, eid).is_empty()

## this operator's own claim (the title and the reward are theirs)
static func is_mine(p: Dictionary, eid: String, callsign: String) -> bool:
	var c := claim_of(p, eid)
	return not c.is_empty() and (c.get("party", []) as Array).has(clean(callsign))

## the same callsign rule as the web: upper case, A-Z 0-9 space _ -, 16 characters
static func clean(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges().to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch in [" ", "_", "-"]:
			out += ch
	out = out.substr(0, 16)
	return out if out != "" else "OPERATOR"

static func party_text(c: Dictionary) -> String:
	var party: Array = c.get("party", [])
	var n := party.size()
	return String(c.get("callsign", "OPERATOR")) if n <= 1 else "%s and %d %s" % [String(c.callsign), n - 1, "ally" if n == 2 else "allies"]

## what the empty lair says to everyone after the claim
static func empty_lair_text(p: Dictionary, eid: String, boss_name: String) -> String:
	var c := claim_of(p, eid)
	return "" if c.is_empty() else "The lair is empty. %s was claimed by %s and will not return." % [boss_name, party_text(c)]

static func title_for(boss_name: String) -> String:
	return "Claimer of " + boss_name

## reads `{ claims: [...] }` from the wire into { id: claim }; malformed rows are dropped
static func parse_board(text: String) -> Dictionary:
	var d: Variant = JSON.parse_string(text)
	var out := {}
	if not (d is Dictionary) or not (d.get("claims") is Array):
		return out
	for r in d.claims:
		if not (r is Dictionary):
			continue
		var id := String(r.get("uniqueId", ""))
		var at := float(r.get("at", 0))
		if not claimable(id) or at <= 0.0 or out.has(id):
			continue
		var cs := clean(String(r.get("callsign", "")))
		var party: Array = [cs]
		if r.get("party") is Array:
			for n in r.party:
				var nn := clean(String(n))
				if not party.has(nn):
					party.append(nn)
		out[id] = { "callsign": cs, "party": party.slice(0, 4), "at": at }
	return out

static func _token() -> String:
	var f := FileAccess.open(SESSION, FileAccess.READ)
	if f == null:
		return ""
	var s: Variant = JSON.parse_string(f.get_as_text())
	if not (s is Dictionary):
		return ""
	if float(s.get("expires_at", 0)) > 0.0 and float(s.expires_at) < Time.get_unix_time_from_system():
		return ""      # expired: the cloud save refreshes it on its next sync
	return String(s.get("access_token", ""))

static func signed_in() -> bool:
	return _token() != ""

## GET the board into the profile (returns the board, or {} when the server could not be reached)
static func fetch(owner: Node, p: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 8.0
	owner.add_child(http)
	if http.request(WEB + "/api/unique-claims") != OK:
		http.queue_free()
		return {}
	var res: Array = await http.request_completed
	http.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		return {}
	var b := parse_board((res[3] as PackedByteArray).get_string_from_utf8())
	p["unique_claims"] = b
	return b

## POST a kill. { "state": "won" | "lost" | "offline" | "not_claimable", "claim": {...} }
static func claim(owner: Node, p: Dictionary, eid: String, callsign: String, party: Array = []) -> Dictionary:
	if not claimable(eid):
		return { "state": "not_claimable", "claim": {} }
	var token := _token()
	var body := { "uniqueId": eid, "callsign": clean(callsign), "party": party.map(func(n): return clean(String(n))) }
	if fake_server:
		var c := { "callsign": clean(callsign), "party": [clean(callsign)], "at": Time.get_unix_time_from_system() * 1000.0 }
		var held := claim_of(p, eid)
		if not held.is_empty():
			return { "state": "lost", "claim": held }
		var bd := board(p)
		bd[eid] = c
		p["unique_claims"] = bd
		return { "state": "won", "claim": c }
	if token == "":
		p["unique_claim_pending"] = body
		return { "state": "offline", "claim": {} }
	var http := HTTPRequest.new()
	http.timeout = 10.0
	owner.add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + token])
	if http.request(WEB + "/api/unique-claims", headers, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		p["unique_claim_pending"] = body
		return { "state": "offline", "claim": {} }
	var res: Array = await http.request_completed
	http.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) >= 500 or int(res[1]) == 401:
		p["unique_claim_pending"] = body
		return { "state": "offline", "claim": {} }
	if int(res[1]) == 400:
		return { "state": "not_claimable", "claim": {} }
	var d: Variant = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if not (d is Dictionary):
		p["unique_claim_pending"] = body
		return { "state": "offline", "claim": {} }
	p.erase("unique_claim_pending")
	var row := parse_board(JSON.stringify({ "claims": [d.get("claim", {})] }))
	var c: Dictionary = row.get(eid, {})
	if not c.is_empty():
		board(p)[eid] = c
		p["unique_claims"] = board(p)
	return { "state": "won" if bool(d.get("won", false)) else "lost", "claim": c }

## a kill that could not be posted, posted now (call when the game is back online)
static func post_pending(owner: Node, p: Dictionary) -> Dictionary:
	var body: Variant = p.get("unique_claim_pending")
	if not (body is Dictionary):
		return {}
	return await claim(owner, p, String(body.get("uniqueId", "")), String(body.get("callsign", "")), body.get("party", []))

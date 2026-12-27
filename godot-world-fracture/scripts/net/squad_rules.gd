extends RefCounted
## SQUAD-ONLY CHAT (owner, Dec 26: "talk to other players only in your fireteam, squad or party"). Chat never goes in a
## city room; it goes in its own room "squad:<code>" that only the people holding the code join, and what arrives is
## filtered again here: a line from anyone who is not on the squad's presence list is dropped.
## Fireteam 3, squad 6, party 12.
const KINDS := { "fireteam": 3, "squad": 6, "party": 12 }
const MAX_LEN := 140
const MIN_GAP := 0.8              # seconds between two lines from one sender
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"     # no 0/O/1/I
const CODE_LEN := 5

static func make_code(rng: RandomNumberGenerator) -> String:
	var s := ""
	for i in CODE_LEN:
		s += CODE_CHARS[rng.randi() % CODE_CHARS.length()]
	return s

static func clean_code(raw: String) -> String:
	var s := raw.strip_edges().to_upper()
	var out := ""
	for ch in s:
		if CODE_CHARS.contains(ch):
			out += ch
	return out if out.length() == CODE_LEN else ""

static func room_name(code: String) -> String:
	return "squad:" + code

static func capacity(kind: String) -> int:
	return int(KINDS.get(kind, KINDS.squad))

## a line ready to send: control characters out, trimmed, cut to MAX_LEN; "" when nothing is left
static func clean_line(raw: String) -> String:
	var s := ""
	for ch in raw:
		if ch.unicode_at(0) >= 32 and ch.unicode_at(0) != 127:
			s += ch
	s = s.strip_edges()
	return s.substr(0, MAX_LEN)

## do we show this line? only from someone on the squad (not us), with text, and not faster than MIN_GAP
static func accept(sender: String, members: Dictionary, text: String, last_at: float, now: float) -> bool:
	return members.has(sender) and clean_line(text) != "" and now - last_at >= MIN_GAP

## a room is full for a newcomer when `others` + 1 would pass the kind's capacity
static func is_full(kind: String, others: int) -> bool:
	return others + 1 > capacity(kind)

## the squad's leader: the lowest presence key (everyone computes the same one, no vote needed)
static func leader(my_id: String, members: Dictionary) -> String:
	var best := my_id
	for k in members.keys():
		if String(k) < best:
			best = String(k)
	return best

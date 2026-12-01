extends SceneTree
## Writes data/dialogue/reactions.json — every line people shout when something happens on the street
## (scripts/npc/reactions.gd): the street's pool in each of the four street voices (CIVILIAN M1/M2/F1/F2), and every
## named person's own two lines per kind in their tone, STRONG and CLEAN, with their name, body and age from
## data/dialogue/people.json, so tools/make_voices.py voices each in that person's voice. civilians.gd and npc_street.gd
## play them with Sound.bark (Lines.find(SPEAKER, text)).
##   godot --headless --path godot-world-fracture --script res://tools/dump_reactions.gd
##   python3 tools/make_voices.py <piper dir> --only RX_

const Reactions := preload("res://scripts/npc/reactions.gd")
const People := preload("res://scripts/npc/people.gd")

func _initialize() -> void:
	var pj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/people.json"))
	var who: Dictionary = pj.get("people", {})
	var lines: Array = []
	var seen := {}
	# the street: each voice says every line of the pool, both registers
	for body in Reactions.STREET_VOICES:
		for v in Reactions.STREET_VOICES[body]:
			for kind in Reactions.STREET:
				for reg in 2:
					var pool: Array = Reactions.STREET[kind][reg]
					for t in pool:
						var lid := "RX_%s_%s" % [String(v).replace(" ", "").to_lower(), _slug(String(t))]
						_add(lines, seen, lid, { "speaker": v, "text": t })
	# the named people: their own lines in their tone
	for pid in who:
		var meta: Dictionary = who[pid]
		var p := People.by_id(pid)
		if p.is_empty():
			continue
		var tone := Reactions.tone_of(String(p.get("personality", "")), People.is_police(p))
		var name := String(meta.get("name", p.get("name", pid))).to_upper()
		for kind in Reactions.NAMED_KINDS:
			for rough in [true, false]:
				for t in Reactions.own_lines(pid, tone, kind, rough):
					_add(lines, seen, "RX_%s_%s" % [pid, _slug(String(t))], { "speaker": name, "text": t, "person": pid,
						"body": String(meta.get("body", p.get("body", "male"))), "age": int(meta.get("age", p.get("age", 35))) })
	var f := FileAccess.open("res://data/dialogue/reactions.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({ "source": "tools/dump_reactions.gd (scripts/npc/reactions.gd)", "lines": lines }, "\t"))
	print("reactions.json: %d lines" % lines.size())
	quit()

func _add(lines: Array, seen: Dictionary, lid: String, l: Dictionary) -> void:
	if seen.has(lid):
		return
	seen[lid] = true
	l.id = lid
	lines.append(l)

static func _slug(t: String) -> String:
	var out := ""
	for c in t.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
		elif not out.ends_with("_"):
			out += "_"
	# a short readable head and the text's hash: two lines that start alike stay two files
	return "%s_%s" % [out.trim_suffix("_").left(24).trim_suffix("_"), ("%08x" % (hash(t) & 0xffffffff)).left(6)]

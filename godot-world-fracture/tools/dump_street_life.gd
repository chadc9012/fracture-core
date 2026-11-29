extends SceneTree
## Writes data/dialogue/street_life.json — every line the people say to each other (scripts/npc/street_life.gd TIES)
## and over their counters (scripts/npc/merchants.gd: handing over each ware, the haggle answers, the pitches), with
## the speaker's name, body and age from data/dialogue/people.json, so tools/make_voices.py voices each in that
## person's own voice and npc_street.gd plays it (Lines.find(SPEAKER, text)).
##   godot --headless --path godot-world-fracture --script res://tools/dump_street_life.gd
##   python3 tools/make_voices.py <piper dir> --only SL_   (and --only SH_)

const Life := preload("res://scripts/npc/street_life.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const People := preload("res://scripts/npc/people.gd")

var who := {}

func _initialize() -> void:
	var pj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/people.json"))
	who = pj.get("people", {})
	var lines: Array = []
	var seen := {}
	for t in Life.TIES:
		var exs: Array = t[3]
		for e in exs.size():
			var ex := Life.exchange(t, e)
			for i in ex.size():
				_add(lines, seen, "SL_%s_%s_%d_%d" % [t[0], t[1], e, i], String(ex[i][0]), String(ex[i][1]))
	for id in Merchants.SHOPS:
		for w in Merchants.SHOPS[id].get("wares", []):
			_add(lines, seen, "SH_%s_%s" % [id, String(w.id).replace("-", "_")], id, String(w.line))
		var pers := String(People.by_id(id).get("personality", "warm"))
		_add(lines, seen, "SH_%s_haggle_yes" % id, id, String(Merchants.HAGGLE_YES.get(pers, "")))
		_add(lines, seen, "SH_%s_haggle_no" % id, id, String(Merchants.HAGGLE_NO.get(pers, "")))
		_add(lines, seen, "SH_%s_outfit" % id, id, "Good pick. That one's going to look sharp on you.")
		for k in ["Cash first. What do you want?", "For you? I've got something under the counter today.", "Take a look — it's all fresh today.",
				"Sold out — come back tomorrow, I restock first thing.", "We already shook on it. Fifteen off, today only.", "Asked and answered. Prices are on the board."]:
			_add(lines, seen, "SH_%s_say_%d" % [id, k.length()], id, k)
	# the people in a tie talk about you to each other (either side of any exchange), and "speak of the devil"
	var tied := {}
	for t in Life.TIES:
		tied[String(t[0])] = true
		tied[String(t[1])] = true
	for pid in tied:
		for topic in Life.GOSSIP:
			var exs: Array = Life.GOSSIP[topic]
			for e in exs.size():
				for i in (exs[e] as Array).size():
					_add(lines, seen, "SG_%s_%s_%d_%d" % [pid, topic, e, i], pid, String(exs[e][i][1]))
		_add(lines, seen, "SG_%s_devil" % pid, pid, Life.SPEAK_OF)
	# everyone on the streets: their rain lines and their packing-up line, in their own voice
	for p in People.PEOPLE + People.NEON:
		var pid := String(p.id)
		var pers := String(p.get("personality", "warm"))
		for i in (Life.RAIN_LINES.get(pers, Life.RAIN_LINES.warm) as Array).size():
			_add(lines, seen, "SW_%s_%d" % [pid, i], pid, Life.rain_line(pers, i))
		_add(lines, seen, "SC_%s" % pid, pid, Life.close_line(pers))
	var f := FileAccess.open("res://data/dialogue/street_life.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({ "source": "tools/dump_street_life.gd (street_life.gd TIES, merchants.gd)", "lines": lines }, "\t"))
	print("street_life.json: %d lines" % lines.size())
	quit()

func _add(lines: Array, seen: Dictionary, lid: String, pid: String, text: String) -> void:
	if text == "" or seen.has(lid):
		return
	seen[lid] = true
	var p := People.by_id(pid)
	var meta: Dictionary = who.get(pid, {})
	var name := String(meta.get("name", p.get("name", pid)))
	lines.append({ "id": lid, "person": pid, "speaker": speaker(pid, name), "body": String(meta.get("body", p.get("body", "male"))), "age": int(meta.get("age", p.get("age", 35))), "text": text })

## the name the voice index keys on: the people.json speaker (their name, upper case)
static func speaker(_pid: String, name: String) -> String:
	return name.to_upper()

extends RefCounted
## The codex: what the story has recovered, kept in the profile (`codex`: id -> { title, text, mission }) and shown as a
## card when an entry is first unlocked (`card`). Mission 146 (The Origin's Memory) is the first to write it: its
## entries are the script's own evidence and records (conv-11), in the script's words where it has them.

const ENTRIES := {
	"six-channels": { "mission": "146", "title": "THE SIX CHANNELS",
		"text": "Recovered from the first memory in the Memory Vault.\n1. The six fragments were originally connected through a shared structure.\n2. The structure was experiencing interference before the separation.\n3. The custodians attempted to isolate individual channels.\n4. The interference continued after isolation.\n5. The original separation was authorized as a protective measure, not a permanent solution.\nThe interference wasn't coming from outside the structure — it came from within the connected system.\nTHE ORIGINAL SIGIL: a circle with six separated points. The archive's reconstructions seal the ring or add a seventh point." },
	"internal-breach": { "mission": "146", "title": "THE INTERNAL BREACH",
		"text": "Three memory chambers: the first warning (it reproduced memories nobody had recorded), the uninvited presence (it answered isolation; \"Observation is not the same as contact\"), and the last agreement (no one authority decides for everyone; the separation must preserve independent review)." },
	"voss-warning": { "mission": "146", "title": "DR. ELIAN VOSS · THE MEMORY VAULT",
		"text": "Voss's recording: the thing inside the Origin could reproduce authorization patterns, imitate the records and make an instruction appear legitimate. It could not reproduce independent agreement. \"Don't trust the first version of anything you see.\"" },
	"memory-eater": { "mission": "146", "title": "THE MEMORY EATER",
		"text": "An anomalous archive manifestation in the Inner Memory Chamber; its energy signature runs through the corrupted records. \"THE MEMORY THAT REMAINS.\" Contained, not destroyed: its core stays, motionless. NOVA has evidence of a connection to the presence the custodians feared — not proof." },
	"custodians-agreement": { "mission": "146", "title": "THE CUSTODIANS' FINAL AGREEMENT",
		"text": "\"No single authority may restore what was separated. No single authority may declare the danger ended. The record must survive beyond us, and the decision must remain with those who inherit it.\"" },
	"witness-beyond": { "mission": "146", "title": "THE WITNESS BEYOND",
		"text": "A second record, placed where the connected structure could never reach. Its sigil: a circle of six separated points, and a seventh outside the circle. The coordinate matches nothing in the planetary database." },
}

## unlock `id` in the profile dictionary `p`: true the first time
static func unlock(p: Dictionary, id: String) -> bool:
	if not ENTRIES.has(id):
		return false
	var c: Dictionary = p.get("codex", {})
	if c.has(id):
		return false
	var e: Dictionary = ENTRIES[id]
	c[id] = { "title": String(e.title), "text": String(e.text), "mission": String(e.mission) }
	p["codex"] = c
	return true

static func has(p: Dictionary, id: String) -> bool:
	return (p.get("codex", {}) as Dictionary).has(id)

## the unlock card: a panel over the HUD with the entry's title and text; gone on a tap, a key, or after `seconds`
static func card(parent: Control, id: String, seconds := 14.0) -> PanelContainer:
	var e: Dictionary = ENTRIES.get(id, {})
	if e.is_empty() or parent == null:
		return null
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	pc.position = Vector2(-500, -190)
	pc.custom_minimum_size = Vector2(470, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.09, 0.9)
	sb.border_color = Color(0.35, 0.9, 1.0, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(16)
	pc.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	var head := Label.new()
	head.text = "CODEX UNLOCKED"
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	v.add_child(head)
	var t := Label.new()
	t.text = String(e.title)
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	v.add_child(t)
	var body := Label.new()
	body.text = String(e.text)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(438, 0)
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color(0.86, 0.92, 0.96))
	v.add_child(body)
	pc.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			pc.queue_free())
	parent.add_child(pc)
	var tw := pc.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(pc.queue_free)
	return pc

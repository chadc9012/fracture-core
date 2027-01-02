extends Control
## The SIDE MISSIONS board (☰ MENU): every side mission by category — character quests, faction missions, world
## events — with who gives it and where; locked until the main story opens it (side_mission.gd `is_open`), ✓ when done.
## `play(id)` asks main.gd to open it.

signal play(id: String)
signal closed

const SideMission := preload("res://scripts/mission/side_mission.gd")
const Army := preload("res://scripts/military/army.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Underworld := preload("res://scripts/progress/underworld.gd")
const TITLES := { "underworld": "THE UNDERWORLD · heists, a gang, a syndicate (open from the start)", "character": "CHARACTER QUESTS", "faction": "FACTION MISSIONS", "army": "THE ARMY · FRONTIER DEFENSE INITIATIVE (optional)", "event": "WORLD EVENTS", "heist": "HEISTS · THE GRAND CASINO", "story": "STORY SIDE MISSIONS · scenes from the main story's regions", "origin": "THE ORIGIN ARCHIVE · more of how the Fracture began (optional)" }

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.05, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var head := Label.new()
	head.text = "SIDE MISSIONS"
	head.position = Vector2(24, 14)
	head.add_theme_font_size_override("font_size", 26)
	head.modulate = Color(1.0, 0.85, 0.5)
	add_child(head)
	var back := Button.new()
	back.text = "← BACK"
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.position = Vector2(-130, 12)
	back.custom_minimum_size = Vector2(110, 40)
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 64
	scroll.offset_left = 16
	scroll.offset_right = -16
	scroll.offset_bottom = -12
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var p: Dictionary = SideMission._profile()
	var story_done: Array = p.get("aftershock_done", [])
	var choice := String(p.get("a05_choice", ""))
	for cat in ["underworld", "character", "faction", "army", "event", "heist"]:
		var h := Label.new()
		h.text = TITLES[cat]
		h.add_theme_font_size_override("font_size", 18)
		h.modulate = Color(0.55, 0.85, 1.0)
		list.add_child(h)
		if cat == "army":
			_army_row(list, p)
		if cat == "underworld":
			var ul := Label.new()
			ul.text = "Your standing: %s. Skip the main story if you like: this road is yours from the first night." % Underworld.title(p)
			ul.modulate = Color(0.95, 0.75, 0.6)
			ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(ul)
		for m in SideMission.missions():
			if String(m.get("category", "")) != cat:
				continue
			var open := SideMission.is_open(m, story_done, choice)
			var ranked := Army.mission_open(m, p)
			var done := SideMission.is_done(String(m.id))
			var b := Button.new()
			var who := String(m.get("giver", "")).capitalize()
			var tag := ("✓ " if done else "") + String(m.title)
			if not open and String(m.get("needs", "")) != "" and not SideMission.is_done(String(m.needs)):
				tag = "🔒 " + String(m.title) + "  · after " + String(SideMission.mission_of(String(m.needs)).get("title", m.needs))
			elif not open:
				tag = "🔒 " + String(m.title) + "  · after Mission " + String(m.get("after", "")).trim_prefix("0")
			elif not ranked:
				var a: Dictionary = m.get("army", {})
				tag = ("✓ " + String(m.title) + "  · you serve already") if a.has("enlist") else ("🔒 " + String(m.title) + "  · needs the rank of " + Army.RANKS[int(a.get("needs", 1))])
				open = false
			b.text = "%s\n%s%s · %s" % [tag, (who + " · ") if who != "" else "", String(m.get("region", "")), String(m.get("beat", ""))]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 58)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not open
			b.clip_text = true
			var id := String(m.id)
			b.pressed.connect(func(): play.emit(id))
			list.add_child(b)

## your standing in the army, and the way out of it
func _army_row(list: Control, p: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	list.add_child(row)
	var l := Label.new()
	l.text = ("Serving · %s · Fort Kessler signs out %s" % [Army.title(p), "its jets, tank and trucks" if Army.cleared(p, "jet") else ("its tank and trucks" if Army.cleared(p, "tank") else "its trucks and Humvees")]) if Army.enlisted(p) else "Not enlisted. Joining is up to you: start with The Recruiting Desk."
	l.modulate = Color(0.85, 0.9, 0.7)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	if Army.enlisted(p):
		var d := Button.new()
		d.text = "DISCHARGE"
		d.custom_minimum_size = Vector2(150, 40)
		d.pressed.connect(func():
			if d.text == "DISCHARGE":
				d.text = "SURE? TAP AGAIN"
				return
			var pp := Gear.profile_load()
			Army.discharge(pp)
			Gear.profile_save(pp)
			l.text = "Honourably discharged. The recruiting desk is open if you want back in."
			d.queue_free())
		row.add_child(d)

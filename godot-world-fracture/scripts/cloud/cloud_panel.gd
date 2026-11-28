extends Control
## The ACCOUNT panel over the title / globe: ← BACK pinned in the header (owner, Nov 28: "Account setup needs a back
## button" — on a phone the old single column ran 120 px past the bottom edge and BACK, SYNC and SIGN OUT were off
## screen), the saved profile on this phone and the account it syncs to, sign-in (Google, or an emailed link / code),
## SYNC NOW / SIGN OUT, and a link to the web game on the same account. The body scrolls; nothing sits off screen.
## Talks to cloud_save.gd.

signal closed

const Progression := preload("res://scripts/progress/progression.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const WEB_GAME := "https://world-fracture.lovable.app"

var cloud: Node
var _email: LineEdit
var _code: LineEdit
var _line: Label
var _send: Button
var _verify: Button
var _sync: Button
var _out: Button
var _google: Button
var _card: Label
var _who: Label
var _sign_box: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# header: BACK always on screen
	var head := HBoxContainer.new()
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	head.offset_left = 16
	head.offset_right = -16
	head.offset_top = 10
	head.offset_bottom = 62
	head.add_theme_constant_override("separation", 16)
	add_child(head)
	var back := Button.new()
	back.text = "← BACK"
	back.custom_minimum_size = Vector2(130, 48)
	back.pressed.connect(func(): closed.emit())
	head.add_child(back)
	var title := Label.new()
	title.text = "ACCOUNT"
	title.add_theme_font_size_override("font_size", 26)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_FILL
	head.add_child(title)
	# body scrolls
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 70
	scroll.offset_left = 16
	scroll.offset_right = -16
	scroll.offset_bottom = -8
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	# the saved profile on this phone
	box.add_child(_heading("SAVED PROFILE"))
	_card = Label.new()
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_theme_font_size_override("font_size", 17)
	_card.modulate = Color(0.92, 0.95, 1.0)
	box.add_child(_card)
	_who = Label.new()
	_who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_who.modulate = Color(0.6, 1.0, 0.85)
	box.add_child(_who)
	_sync = _btn("SYNC NOW", _on_sync)
	box.add_child(_sync)
	_out = _btn("SIGN OUT", func(): cloud.sign_out(); _line.text = "Signed out — your profile stays on this phone"; _refresh())
	box.add_child(_out)
	# sign in
	_sign_box = VBoxContainer.new()
	_sign_box.add_theme_constant_override("separation", 10)
	box.add_child(_sign_box)
	_sign_box.add_child(_heading("SIGN IN"))
	var blurb := Label.new()
	blurb.text = "One account carries your operator, gear and story between this phone and the web game. Sign in with Google, or with your email: we send a link — open it on this phone and you're in."
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.modulate = Color(0.8, 0.85, 0.9)
	_sign_box.add_child(blurb)
	_google = _btn("SIGN IN WITH GOOGLE", func(): cloud.sign_in_google())
	_google.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_sign_box.add_child(_google)
	_email = LineEdit.new()
	_email.placeholder_text = "you@example.com"
	_email.custom_minimum_size = Vector2(0, 48)
	_email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	_sign_box.add_child(_email)
	_send = _btn("SEND SIGN-IN LINK", _on_send)
	_sign_box.add_child(_send)
	_code = LineEdit.new()
	_code.placeholder_text = "…or the code, if the email shows one"
	_code.custom_minimum_size = Vector2(0, 48)
	_code.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_sign_box.add_child(_code)
	_verify = _btn("SIGN IN WITH THE CODE", _on_verify)
	_sign_box.add_child(_verify)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.modulate = Color(0.6, 1.0, 0.85)
	box.add_child(_line)
	# links
	box.add_child(_heading("LINKS"))
	var web := _btn("OPEN THE WEB GAME  ↗", func(): OS.shell_open(WEB_GAME))
	web.tooltip_text = WEB_GAME
	box.add_child(web)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)
	cloud.status_changed.connect(func(t: String): _line.text = t; _refresh())
	_refresh()

func _heading(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 14)
	l.modulate = Color(0.55, 0.75, 1.0)
	return l

func _btn(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(f)
	return b

## what is saved on this phone: the operator, level and wallet, how far the story has gone
static func profile_lines() -> String:
	var look := CharacterStore.load_look() if CharacterStore.exists() else {}
	var p := _read("user://profile.json")
	var name := String(look.get("name", "")).strip_edges()
	if name == "":
		name = "No operator yet" if look.is_empty() else "Operator"
	var lines := [name]
	if not look.is_empty():
		lines.append("%s · %s" % [String(look.get("frame", "")).to_upper(), String(look.get("body", "")).to_upper()])
	lines.append(Progression.line(p) if p.size() > 0 else "LV 1 · 0 NEX")
	var story := _read("user://aftershock.json")
	var done: Array = story.get("done", []) if story.get("done", []) is Array else []
	if done.size() > 0:
		lines.append("Story: %d chapters cleared" % done.size())
	return "\n".join(lines)

static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}

func _refresh() -> void:
	var in_: bool = cloud.signed_in()
	_sign_box.visible = not in_
	_sync.visible = in_
	_out.visible = in_
	_card.text = profile_lines()
	if in_:
		var email := String(cloud.session.get("email", ""))
		_who.text = "Saved to your account%s%s" % [(" " + email) if email != "" else "", ("\nLast sync: " + String(cloud.last_sync)) if String(cloud.last_sync) != "" else ""]
	else:
		_who.text = "Saved on this phone only — sign in to keep it on your account"
	if _line.text == "":
		_line.text = cloud.status()

func _on_send() -> void:
	_send.disabled = true
	await cloud.send_link(_email.text)
	_send.disabled = false

func _on_verify() -> void:
	_verify.disabled = true
	if await cloud.verify_code(_email.text, _code.text):
		_line.text = await cloud.sync()
	_verify.disabled = false
	_refresh()

func _on_sync() -> void:
	_sync.disabled = true
	_line.text = "Syncing…"
	_line.text = await cloud.sync()
	_sync.disabled = false
	_refresh()

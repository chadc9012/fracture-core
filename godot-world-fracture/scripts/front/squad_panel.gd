extends Control
## SQUAD chip + chat panel (owner, Dec 26: talk only to your fireteam / squad / party). Closed: a small chip under the daily goals.
## Open: START (makes a code) or type a code and JOIN; then a chat log and a line to type. Only the squad hears it
## (net/squad_rules.gd, net/squad_chat.gd). Attached by street_slice when online play is on.
const Chat := preload("res://scripts/net/squad_chat.gd")
const Rules := preload("res://scripts/net/squad_rules.gd")
const Online := preload("res://scripts/net/online.gd")

var chat: Node
var _chip: Button
var _box: PanelContainer
var _log: RichTextLabel
var _code_in: LineEdit
var _say_in: LineEdit
var _head: Label
var _kind: OptionButton

static func attach(host: Control) -> Control:
	var p: Control = load("res://scripts/front/squad_panel.gd").new()
	host.add_child(p)
	return p

func _ready() -> void:
	name = "SquadPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	chat = Chat.new()
	add_child(chat)
	chat.setup()
	chat.line.connect(_on_line)
	chat.changed.connect(_refresh)
	chat.changed.connect(func(): _said_shard = -1)       # someone joined or left: say the shard again
	chat.full.connect(func(): _log.append_text("[color=#ff8866]That squad is full.[/color]\n"))
	_chip = Button.new()
	_chip.text = "SQUAD"
	_chip.focus_mode = Control.FOCUS_NONE
	_chip.position = Vector2(108, 318)
	_chip.size = Vector2(76, 28)
	_chip.pressed.connect(func(): _box.visible = not _box.visible)
	add_child(_chip)
	_box = PanelContainer.new()
	_box.visible = false
	_box.position = Vector2(12, 356)
	_box.custom_minimum_size = Vector2(330, 0)
	add_child(_box)
	var v := VBoxContainer.new()
	_box.add_child(v)
	_head = Label.new()
	v.add_child(_head)
	var top := HBoxContainer.new()
	v.add_child(top)
	_kind = OptionButton.new()
	for k in Rules.KINDS.keys():
		_kind.add_item(String(k).capitalize())
	_kind.select(1)
	top.add_child(_kind)
	var start := Button.new()
	start.text = "START"
	start.pressed.connect(func(): chat.create(_kind_name()))
	top.add_child(start)
	_code_in = LineEdit.new()
	_code_in.placeholder_text = "CODE"
	_code_in.max_length = 5
	_code_in.custom_minimum_size = Vector2(70, 0)
	top.add_child(_code_in)
	var join := Button.new()
	join.text = "JOIN"
	join.pressed.connect(func(): chat.join(_code_in.text, _kind_name()))
	top.add_child(join)
	var out := Button.new()
	out.text = "LEAVE"
	out.pressed.connect(func(): chat.leave())
	top.add_child(out)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(320, 120)
	v.add_child(_log)
	_say_in = LineEdit.new()
	_say_in.placeholder_text = "Say something to your squad…"
	_say_in.max_length = Rules.MAX_LEN
	_say_in.text_submitted.connect(func(t: String):
		if chat.say(t):
			_say_in.clear())
	v.add_child(_say_in)
	_refresh()

var _said_shard := -1
var _ann_t := 0.0

## the squad leader tells the squad which open-world shard it is in (again whenever someone joins, so late joiners follow)
func _process(dt: float) -> void:
	_ann_t += dt
	if _ann_t < 1.0 or not chat.in_squad():
		return
	_ann_t = 0.0
	var w: Node = get_parent().get("online") if get_parent() else null
	if w != null and int(w.shard) != _said_shard:
		_said_shard = int(w.shard)
		chat.announce_shard(_said_shard)

func _kind_name() -> String:
	return String(Rules.KINDS.keys()[_kind.selected])

func _refresh() -> void:
	if chat.in_squad():
		var n: int = chat.members().size() + 1
		_head.text = "%s %s · %d/%d" % [chat.kind.to_upper(), chat.code, n, Rules.capacity(chat.kind)]
		_chip.text = "SQUAD %d" % n
	else:
		_head.text = "Not in a squad — only a squad hears you"
		_chip.text = "SQUAD"

func _on_line(who: String, text: String) -> void:
	_log.append_text("[color=#7fe8b0]%s[/color]: %s\n" % [who.replace("[", "("), text.replace("[", "(")])

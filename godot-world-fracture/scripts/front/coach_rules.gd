extends RefCounted
## The first-hour coach (owner's list Dec 25: "onboarding and the first hour"; audit finding: no tutorial). Pure rules: the
## lessons in teaching order, which one is next, and when an action sample completes it. Mission 1 teaches by doing (its
## morning tasks); this teaches the controls once the player is on the street: movement first, then the gun, then (after the
## first shot) aim, reload, dodge, melee, the class ability and cover. Each lesson ends when the player does the thing.

const LESSONS := [
	{"id": "move", "after": "", "key": "move", "touch": "MOVE  ·  hold the left thumb and slide", "desk": "MOVE  ·  W A S D"},
	{"id": "look", "after": "", "key": "look", "touch": "LOOK  ·  drag the right side of the screen", "desk": "LOOK  ·  hold right mouse and drag"},
	{"id": "jump", "after": "", "key": "jump", "touch": "JUMP  ·  tap JUMP", "desk": "JUMP  ·  Space"},
	{"id": "sprint", "after": "", "key": "sprint", "touch": "SPRINT  ·  hold SPRINT while you move", "desk": "SPRINT  ·  hold Shift while you move"},
	{"id": "fire", "after": "", "key": "fire", "touch": "FIRE  ·  hold FIRE, slide the thumb to aim", "desk": "FIRE  ·  left mouse"},
	{"id": "ads", "after": "fire", "key": "ads", "touch": "AIM DOWN SIGHTS  ·  tap the sight button", "desk": "AIM DOWN SIGHTS  ·  hold right mouse"},
	{"id": "reload", "after": "fire", "key": "reload", "touch": "RELOAD  ·  tap RELOAD (an empty magazine does it itself)", "desk": "RELOAD  ·  R"},
	{"id": "dodge", "after": "fire", "key": "dodge", "touch": "DODGE  ·  tap DODGE to roll clear of a hit", "desk": "DODGE  ·  C"},
	{"id": "melee", "after": "fire", "key": "melee", "touch": "MELEE  ·  tap MELEE up close (hold for the heavy strike)", "desk": "MELEE  ·  F"},
	{"id": "ability", "after": "fire", "key": "ability", "touch": "ABILITY  ·  tap an ability button when it is charged", "desk": "ABILITY  ·  1 2 3"},
	{"id": "cover", "after": "fire", "key": "cover", "touch": "COVER  ·  tap COVER beside a wall or crate, again to leave", "desk": "COVER  ·  B beside a wall or crate"},
]

## the next lesson to show: the first not done whose `after` lesson (if any) is done; {} when all are done
static func next(done: Array) -> Dictionary:
	for l in LESSONS:
		if done.has(l.id):
			continue
		if String(l.after) != "" and not done.has(l.after):
			continue
		return l
	return {}

## a lesson completes when its key is truthy in the sample (a Vector2 counts when it is not zero)
static func complete(lesson: Dictionary, sample: Dictionary) -> bool:
	var v: Variant = sample.get(lesson.key, false)
	if v is Vector2:
		return (v as Vector2).length() > 0.2
	return bool(v)

static func text(lesson: Dictionary, touch: bool) -> String:
	return String(lesson.touch if touch else lesson.desk)

static func all_ids() -> Array:
	return LESSONS.map(func(l): return l.id)

extends RefCounted
## The tutorial missions (owner, Jan 2 06:09: "missions 1-4 should really be tutorial so player learns how to play"; he
## picked the split): every stage of missions 1-4 teaches a few controls. A lesson shows once, the first time its stage
## comes, as one line at the top of the screen; the stage waits until the player has done it (or WAIT_MAX has gone by, so
## a lesson can never lock the story), then ticks it off. Done lessons are kept in the profile (`tutored`), so a replay
## teaches nothing twice, and after mission 4 there are no lesson lines. Pure rules: tests/front/tutor_test.gd.
##
##   M01 The Fracture         the apartment: move, look, sprint, use · the street as the powers wake: fire, reload, melee,
##                            then the blast and the dash, then the grapple (Mission 01's own controls, mission/player.gd)
##   M02 No Way Back          move, look, sprint, jump · crouch and slide in the tunnel · vault and climb in the first fight
##   M03 The Missing Signal   aim, fire, reload · swap guns, cover
##   M04 First Contact        the class ability, the air jump · the grenade, the abilities and the super
## (the main story, mission/aftershock.gd, the line Mission 01 rolls into; the original set's Missions 02-04 teach nothing)

## how long a lesson holds its stage before it lets go (the player may not find a low wall, or a super may be spent)
const WAIT_MAX := 45.0

## id -> key the sample sets, desk line, touch line. `m01_` lessons read Mission 01's controller.
const LESSONS := {
	# Mission 01 (its own controls: mission_01.gd _input / mission/player.gd)
	"m01_move": { "key": "move", "desk": "MOVE  ·  W A S D", "touch": "MOVE  ·  hold the left thumb and slide" },
	"m01_look": { "key": "look", "desk": "LOOK  ·  move the mouse (click to capture it)", "touch": "LOOK  ·  drag the right side of the screen" },
	"m01_sprint": { "key": "sprint", "desk": "RUN  ·  hold Shift while you move", "touch": "RUN  ·  push the stick all the way" },
	"m01_use": { "key": "use", "desk": "USE  ·  E by something you can use", "touch": "USE  ·  tap USE by something you can use" },
	"m01_fire": { "key": "fire", "desk": "FIRE  ·  left mouse", "touch": "FIRE  ·  hold FIRE" },
	"m01_reload": { "key": "reload", "desk": "RELOAD  ·  R", "touch": "RELOAD  ·  tap RELOAD" },
	"m01_melee": { "key": "melee", "desk": "MELEE  ·  F up close", "touch": "MELEE  ·  tap MELEE up close" },
	"m01_blast": { "key": "blast", "desk": "RESONANCE BLAST  ·  Q", "touch": "RESONANCE BLAST  ·  tap BLAST" },
	"m01_dash": { "key": "dash", "desk": "DASH  ·  Space", "touch": "DASH  ·  tap DASH" },
	"m01_grapple": { "key": "grapple", "desk": "GRAPPLE  ·  G at a ledge above you", "touch": "GRAPPLE  ·  tap GRAPPLE at a ledge above you" },
	# Missions 02-04 (the game's controls: player/touch_controls.gd, player/operator_player.gd)
	"move": { "key": "move", "desk": "MOVE  ·  W A S D", "touch": "MOVE  ·  hold the left thumb and slide" },
	"look": { "key": "look", "desk": "LOOK  ·  move the mouse", "touch": "LOOK  ·  drag the right side of the screen" },
	"sprint": { "key": "sprint", "desk": "SPRINT  ·  hold Shift while you move", "touch": "SPRINT  ·  hold SPRINT while you move" },
	"jump": { "key": "jump", "desk": "JUMP  ·  Space", "touch": "JUMP  ·  tap JUMP" },
	"crouch": { "key": "crouch", "desk": "CROUCH  ·  X", "touch": "CROUCH  ·  tap CROUCH" },
	"slide": { "key": "slide", "desk": "SLIDE  ·  X while you sprint", "touch": "SLIDE  ·  tap CROUCH while you sprint" },
	"vault": { "key": "vault", "desk": "VAULT / CLIMB  ·  run at a low wall or a ledge and press Space", "touch": "VAULT / CLIMB  ·  run at a low wall or a ledge and tap JUMP" },
	"ads": { "key": "ads", "desk": "AIM DOWN SIGHTS  ·  hold right mouse", "touch": "AIM DOWN SIGHTS  ·  tap the sight button" },
	"fire": { "key": "fire", "desk": "FIRE  ·  left mouse", "touch": "FIRE  ·  hold FIRE, slide the thumb to aim" },
	"reload": { "key": "reload", "desk": "RELOAD  ·  R", "touch": "RELOAD  ·  tap RELOAD (an empty magazine does it itself)" },
	"swap": { "key": "swap", "desk": "SWAP GUNS  ·  Q", "touch": "SWAP GUNS  ·  tap SWAP" },
	"cover": { "key": "cover", "desk": "COVER  ·  B beside a wall or crate, again to leave", "touch": "COVER  ·  tap COVER beside a wall or crate, again to leave" },
	"dodge": { "key": "dodge", "desk": "CLASS ABILITY  ·  C to dodge clear of a hit", "touch": "CLASS ABILITY  ·  tap DODGE to roll clear of a hit" },
	"air_jump": { "key": "air_jump", "desk": "AIR JUMP  ·  Space again in the air", "touch": "AIR JUMP  ·  tap JUMP again in the air" },
	"grenade": { "key": "grenade", "desk": "GRENADE  ·  J (K picks the kind)", "touch": "GRENADE  ·  tap GRENADE" },
	"ability": { "key": "ability", "desk": "ABILITIES  ·  1 2 3 — 3 is your super when its bar is full", "touch": "ABILITIES  ·  tap an ability button; the third is your super" },
}

## which lessons each stage teaches, in order: Mission 01's phases (m01_story.gd) and the campaign's chapter ids
const STAGES := {
	"m01:MORNING": ["m01_move", "m01_look", "m01_sprint", "m01_use"],
	"m01:SURGE": ["m01_fire", "m01_reload", "m01_melee"],
	"m01:ANCHOR": ["m01_blast", "m01_dash"],
	"m01:CLEAR": ["m01_grapple"],
	# the main story (mission/aftershock.gd, data/dialogue/aftershock.json) — the line Mission 01 rolls into; only chapters
	# the player walks or fights in (a cutscene chapter closes on its own)
	"A02B": ["move", "look", "sprint", "jump"],      # No Way Back · Restore the Transport
	"A02C": ["crouch", "slide"],                     # · The Abandoned Maintenance Tunnel
	"A02D": ["vault"],                               # · First Organized Resistance
	"A03C": ["ads", "fire", "reload"],               # The Missing Signal · The Eastern Industrial District
	"A03F": ["swap", "cover"],                       # · Observation Breach
	"A04C": ["dodge", "air_jump"],                   # First Contact · Northern Communications Array
	"A04F": ["grenade", "ability"],                  # · Communications Breach
}

## lessons a session can't teach (the frame has no air jump) are left out; `skip` names them
static func stage_lessons(stage: String, skip: Array = []) -> Array:
	return (STAGES.get(stage, []) as Array).filter(func(id: String) -> bool: return not skip.has(id))

## the next lesson of a stage not yet done; "" when the stage has nothing left to teach
static func next(stage: String, done: Array, skip: Array = []) -> String:
	for id: String in stage_lessons(stage, skip):
		if not done.has(id):
			return id
	return ""

## the stage may go on: nothing left to teach, or the lesson on show has waited WAIT_MAX
static func stage_clear(stage: String, done: Array, waited: float, skip: Array = []) -> bool:
	return next(stage, done, skip) == "" or waited >= WAIT_MAX

## a lesson completes when its key is truthy in the sample (a Vector2 counts when it is pushed)
static func complete(id: String, sample: Dictionary) -> bool:
	var v: Variant = sample.get(String((LESSONS.get(id, {}) as Dictionary).get("key", "")), false)
	if v is Vector2:
		return (v as Vector2).length() > 0.2
	return bool(v)

static func text(id: String, touch: bool) -> String:
	var l: Dictionary = LESSONS.get(id, {})
	return String(l.get("touch" if touch else "desk", ""))

## the street coach's lesson for the same control (front/coach_rules.gd), so the street does not teach it again
const COACH := { "move": "move", "look": "look", "jump": "jump", "sprint": "sprint", "fire": "fire", "ads": "ads",
	"reload": "reload", "dodge": "dodge", "ability": "ability", "cover": "cover", "m01_melee": "melee" }

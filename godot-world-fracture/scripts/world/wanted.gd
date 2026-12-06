extends "res://scripts/racing/street_career.gd".Heat
## The WANTED LEVEL (owner, Dec 3: "open world" → a GTA wanted level, the first of four). One wanted level for the whole
## street: it IS the street racing police's heat (street_life.gd `heat`, street_career.gd Heat), so the same stars send
## the cruisers, the roadblocks from three stars, the siren, the escape and the bust whether they came from an illegal
## race or from a crime on foot. This adds what a crime does to it, what each star sends on foot, and being WASTED.
##   crimes   `crime(kind)` — a star floor and a bump: shooting in public, a car break-in, a call to the police, hitting
##            or downing an officer. Only crimes someone saw count (`witnessed`); a star level only ever climbs here.
##   on foot  `foot_squad()` — how many officers, and which (patrol officers, SWAT, a heavy, a drone), come at you on
##            foot for the stars you have; at one star only the cruisers come, to arrest you
##   wasted   `wasted_bill()` — downed while wanted: the stars clear and the hospital bills you
## Escape and bust stay the Heat's (unseen long enough → escaped; held still with a unit alongside → busted).
## Pure: street_slice.gd and wanted_view.gd drive it.

## kind → [the star level it raises you to at least, the stars it adds on top when you already have that many]
const CRIMES := {
	"gunfire": [1, 0],          # shots in public with nothing hostile about
	"reported": [1, 0],         # a walker called it in
	"steal_car": [1, 0],        # someone's locked car broken into in front of people (its alarm goes)
	"brandish": [1, 0],         # a gun on people until their hands went up
	"hit_police": [2, 1],       # shooting at an officer or a cruiser
	"down_police": [3, 1],      # an officer down
}
const MAX_STARS := 5
## what each star sends on foot: [patrol officers, SWAT, heavies, drones]
## (one star is the cruisers alone: they pull up alongside to cuff you; officers on foot come shooting from two stars)
const FOOT := [[0, 0, 0, 0], [0, 0, 0, 0], [2, 0, 0, 0], [2, 2, 0, 0], [1, 3, 1, 1], [0, 4, 2, 2]]
const HOSPITAL_BASE := 250
const HOSPITAL_PER_STAR := 150

var crimes_log: Array = []      # [kind, stars after] (the tests and the HUD's line)

## a crime: "" when it changed nothing, else the line for the toast
func crime(kind: String, witnessed := true) -> String:
	if not witnessed or not CRIMES.has(kind):
		return ""
	var c: Array = CRIMES[kind]
	var floor_stars := int(c[0])
	var target := maxi(level, floor_stars)
	if level >= floor_stars and level > 0:
		target = level + int(c[1])
	target = mini(MAX_STARS, target)
	crimes_log.append([kind, target])
	if target == level:
		unseen = 0.0          # they know where you are again
		return ""
	var was := level
	start(target)
	return ("WANTED — %s" % stars_text()) if was == 0 else ("WANTED %s — %s" % [stars_text(), _why(kind)])

static func _why(kind: String) -> String:
	return { "gunfire": "shots fired", "reported": "someone called it in", "steal_car": "a car break-in", "brandish": "a gun on people",
		"hit_police": "shots at the police", "down_police": "an officer down" }.get(kind, "")

func stars_text() -> String:
	var s := ""
	for i in MAX_STARS:
		s += "★" if i < level else "☆"
	return s

## who comes on foot at this level: {police, swat, heavy, drone}
func foot_squad() -> Dictionary:
	var f: Array = FOOT[clampi(level, 0, MAX_STARS)]
	return { "police": int(f[0]), "swat": int(f[1]), "heavy": int(f[2]), "drone": int(f[3]) }

## downed while wanted: the bill, and the stars clear (0 when you weren't wanted)
func wasted_bill(holding_nex: int) -> int:
	if level <= 0:
		return 0
	var bill := mini(maxi(0, holding_nex), HOSPITAL_BASE + HOSPITAL_PER_STAR * level)
	last_level = level
	level = 0
	unseen = 0.0
	pursuit = 0.0
	bust = 0.0
	return bill

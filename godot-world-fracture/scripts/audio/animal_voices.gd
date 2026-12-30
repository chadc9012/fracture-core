extends RefCounted
## Who says what (owner, Dec 29: "animal sounds … everything in the game needs a corresponding sound"): every species of
## wildlife.gd and when it calls. Pure: `listen()` takes the critters and the listener and returns the calls to play this
## frame as [cue, Vector3 position, dB]; wildlife_view.gd plays them (Sound.sfx_at, quieter with distance).
##   idle    the calls an animal makes now and then, `every` [min, max] seconds apart, only `when` it is its time
##           ("day" / "night" / "any"); nothing while it rests or is down
##   alarm   the moment it notices you or bolts (ALERT / FLEE, a bird taking off)
##   attack  a predator breaking into the chase
##   hurt    shot or caught
##   hear    how far it carries (m): a hawk or a howl a long way, a squirrel only close
## The cues are tools/make_world_sfx.py's (name, name_2, name_3 picked at random by Audio).
const Wildlife := preload("res://scripts/wildlife/wildlife.gd")

const VOICES := {
	"DEER": { "idle": ["deer_bleat"], "every": [30.0, 70.0], "when": "any", "alarm": "deer_snort", "hurt": "animal_hurt", "db": -6.0, "hear": 60.0 },
	"HORSE": { "idle": ["horse_snort", "horse_snort", "horse_whinny"], "every": [14.0, 40.0], "when": "any", "alarm": "horse_whinny", "hurt": "horse_whinny", "db": -4.0, "hear": 80.0 },
	"BOAR": { "idle": ["boar_grunt"], "every": [6.0, 16.0], "when": "any", "alarm": "boar_grunt", "hurt": "animal_hurt", "db": -6.0, "hear": 40.0 },
	"RABBIT": { "idle": [], "alarm": "rabbit_thump", "hurt": "animal_hurt", "db": -10.0, "hear": 20.0 },
	"FOX": { "idle": ["fox_scream"], "every": [50.0, 110.0], "when": "night", "alarm": "fox_scream", "hurt": "animal_hurt", "db": -6.0, "hear": 90.0 },
	"REPTILE": { "idle": [], "alarm": "snake_hiss", "hurt": "", "db": -12.0, "hear": 12.0 },
	"WOLF": { "idle": ["wolf_howl"], "every": [35.0, 80.0], "when": "night", "alarm": "dog_growl", "attack": "dog_growl", "hurt": "animal_hurt", "db": -2.0, "hear": 220.0 },
	"BEAR": { "idle": ["bear_huff"], "every": [14.0, 35.0], "when": "any", "alarm": "bear_huff", "attack": "bear_roar", "hurt": "bear_roar", "db": -2.0, "hear": 90.0 },
	"POLAR_BEAR": { "idle": ["bear_huff"], "every": [14.0, 35.0], "when": "any", "alarm": "bear_huff", "attack": "bear_roar", "hurt": "bear_roar", "db": -2.0, "hear": 90.0 },
	"PANTHER": { "idle": ["big_cat_growl"], "every": [40.0, 90.0], "when": "night", "alarm": "big_cat_growl", "attack": "big_cat_scream", "hurt": "big_cat_growl", "db": -3.0, "hear": 80.0 },
	"COUGAR": { "idle": ["big_cat_growl"], "every": [40.0, 90.0], "when": "any", "alarm": "big_cat_growl", "attack": "big_cat_scream", "hurt": "big_cat_growl", "db": -3.0, "hear": 90.0 },
	"CROCODILE": { "idle": ["gator_bellow"], "every": [60.0, 130.0], "when": "any", "alarm": "gator_hiss", "attack": "gator_hiss", "hurt": "gator_hiss", "db": -3.0, "hear": 70.0 },
	"ALLIGATOR": { "idle": ["gator_bellow"], "every": [60.0, 130.0], "when": "any", "alarm": "gator_hiss", "attack": "gator_hiss", "hurt": "gator_hiss", "db": -3.0, "hear": 70.0 },
	"RAPTOR": { "idle": ["hawk_cry"], "every": [18.0, 45.0], "when": "day", "alarm": "", "hurt": "hawk_cry", "db": -6.0, "hear": 220.0 },
	"SONGBIRD": { "idle": ["bird_chirp"], "every": [3.0, 11.0], "when": "day", "alarm": "wing_flap", "hurt": "", "db": -12.0, "hear": 45.0 },
	"FISH": { "idle": [], "alarm": "splash_small", "hurt": "", "db": -14.0, "hear": 20.0 },
	"SHARK": { "idle": [], "alarm": "", "hurt": "", "db": 0.0, "hear": 0.0 },
	"SNAKE": { "idle": [], "alarm": "snake_rattle", "hurt": "snake_hiss", "db": -8.0, "hear": 18.0 },
	"COYOTE": { "idle": ["coyote_howl"], "every": [35.0, 80.0], "when": "night", "alarm": "dog_bark_small", "attack": "dog_growl", "hurt": "animal_hurt", "db": -3.0, "hear": 200.0 },
	"SQUIRREL": { "idle": ["squirrel_chatter"], "every": [10.0, 28.0], "when": "day", "alarm": "squirrel_chatter", "hurt": "", "db": -12.0, "hear": 30.0 },
	"RACCOON": { "idle": ["raccoon_chitter"], "every": [15.0, 35.0], "when": "night", "alarm": "raccoon_chitter", "hurt": "animal_hurt", "db": -10.0, "hear": 30.0 },
	"DOG": { "idle": ["dog_bark"], "every": [9.0, 26.0], "when": "any", "alarm": "dog_bark", "hurt": "animal_hurt", "db": -4.0, "hear": 90.0 },
	"TERRIER": { "idle": ["dog_bark_small"], "every": [8.0, 22.0], "when": "any", "alarm": "dog_bark_small", "hurt": "animal_hurt", "db": -6.0, "hear": 60.0 },
	"CAT": { "idle": ["cat_meow"], "every": [15.0, 45.0], "when": "any", "alarm": "cat_hiss", "hurt": "cat_meow", "db": -8.0, "hear": 30.0 },
	"PARROT": { "idle": ["parrot_squawk"], "every": [5.0, 15.0], "when": "day", "alarm": "parrot_squawk", "hurt": "", "db": -8.0, "hear": 70.0 },
	"HERON": { "idle": ["heron_croak"], "every": [30.0, 70.0], "when": "any", "alarm": "heron_croak", "hurt": "", "db": -8.0, "hear": 60.0 },
	"PIGEON": { "idle": ["pigeon_coo"], "every": [6.0, 16.0], "when": "day", "alarm": "wing_flap", "hurt": "", "db": -12.0, "hear": 25.0 },
	"CROW": { "idle": ["crow_caw"], "every": [8.0, 22.0], "when": "day", "alarm": "crow_caw", "hurt": "", "db": -7.0, "hear": 110.0 },
	"VULTURE": { "idle": [], "alarm": "", "hurt": "", "db": 0.0, "hear": 0.0 },
	"OWL": { "idle": ["owl_hoot"], "every": [12.0, 32.0], "when": "night", "alarm": "wing_flap", "hurt": "", "db": -8.0, "hear": 120.0 },
}
const GAP := 0.2              # never two calls starting closer together than this (a field of birds is not a wall)
const MAX_A_FRAME := 2

var _next := {}               # Critter -> seconds until its next idle call
var _was := {}                # Critter -> [state, down]
var _gap := 0.0
var _rng := RandomNumberGenerator.new()

func _init(seed := 3) -> void:
	_rng.seed = seed

static func voice(species: String) -> Dictionary:
	return VOICES.get(species, {})

func _time_ok(v: Dictionary, night: bool) -> bool:
	match String(v.get("when", "any")):
		"day":
			return not night
		"night":
			return night
	return true

## this frame's calls: [[cue, Vector3, dB], …], nearest first; `ground` gives the height at (x, z)
func listen(critters: Array, listener: Vector3, dt: float, night: bool, ground: Callable = Callable()) -> Array:
	_gap = maxf(_gap - dt, 0.0)
	var out: Array = []
	for c in critters:
		var v := voice(c.species)
		var prev: Array = _was.get(c, [c.state, c.down])
		_was[c] = [c.state, c.down]
		if v.is_empty() or float(v.get("hear", 0.0)) <= 0.0:
			continue
		var p3 := Vector3(c.pos.x, (float(ground.call(c.pos.x, c.pos.y)) if ground.is_valid() else 0.0) + c.alt + 0.5, c.pos.y)
		var d := p3.distance_to(listener)
		var cue := ""
		var was_down: bool = float(prev[1]) >= 0.0
		var down: bool = c.down >= 0.0
		if down and not was_down:
			cue = String(v.get("hurt", ""))
		elif not down:
			var st: int = c.state
			var st0: int = int(prev[0])
			if st != st0:
				if st == Wildlife.St.CHASE:
					cue = String(v.get("attack", ""))
				elif (st == Wildlife.St.ALERT or st == Wildlife.St.FLEE or st == Wildlife.St.FLY) and st0 != Wildlife.St.ALERT and st0 != Wildlife.St.FLEE:
					cue = String(v.get("alarm", ""))
			if cue == "" and (v.get("idle", []) as Array).size() > 0 and st != Wildlife.St.REST:
				if not _next.has(c):
					var e: Array = v.get("every", [10.0, 30.0])
					_next[c] = _rng.randf_range(0.0, float(e[1]))      # stagger: the woods do not all start at once
				_next[c] = float(_next[c]) - dt
				if float(_next[c]) <= 0.0:
					var e: Array = v.get("every", [10.0, 30.0])
					_next[c] = _rng.randf_range(float(e[0]), float(e[1]))
					if _time_ok(v, night):
						var idle: Array = v.idle
						cue = String(idle[_rng.randi() % idle.size()])
		if cue == "" or d > float(v.hear):
			continue
		out.append([cue, p3, float(v.get("db", 0.0)), d, c])
	out.sort_custom(func(a, b): return float(a[3]) < float(b[3]))
	var played: Array = []
	for o in out:
		# an alarm, an attack or a hurt always plays; the idle chatter waits its turn
		var urgent: bool = String(o[0]) == String(voice(o[4].species).get("alarm", "")) or String(o[0]) == String(voice(o[4].species).get("attack", "")) or String(o[0]) == String(voice(o[4].species).get("hurt", ""))
		if played.size() >= MAX_A_FRAME or (_gap > 0.0 and not urgent):
			continue
		played.append([o[0], o[1], o[2]])
		_gap = GAP
	return played

func forget(c: Object) -> void:
	_next.erase(c)
	_was.erase(c)

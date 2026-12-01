extends RefCounted
## What is on at the Grand Tidal Theatre (owner, Dec 1: "classical theater and modern theater be acted out … from Romeo and
## Juliet to Hamilton, more than these two shows"). Six shows, classical to modern: four from the public domain — Romeo and
## Juliet, Macbeth, A Midsummer Night's Dream, The Pirates of Penzance (their words are Shakespeare's and Gilbert's) — and two
## ORIGINAL modern shows written for this game, a hip-hop history musical and a rock opera. No copyrighted script or lyric is
## used: nothing here is quoted from Hamilton or any other living work.
##
## A show is a cast (each in a costume: two colours tinted over the body), a set, a backdrop and key-light colour, and beats
## [seconds, kind, …]:
##   ["at", who, x, z, floor_y]    walks on: appears there, standing on that floor (the balcony is higher than the stage)
##   ["walk", who, x, z]           strolls there
##   ["face", who, degrees]        0 = toward the audience, 90 = stage right, 180 = back to the house
##   ["line", who, text]           says it — a subtitle ("ALL" for the company)
##   ["light", color, energy]      the stage lights   ["back", color]   the backdrop   ["card", text]   an act card
## The show ends a few seconds after the last beat with a bow, applause and the curtain down. theatre_shows.gd `Director`
## runs one (tick(dt)); venue_interiors.gd `theatre` builds the room, sets and the programme board.

const STAGE_Y := 1.4
const FRONT_Z := -40.6      # the bow line

const SHOWS := [
	{
		"id": "romeo", "title": "ROMEO AND JULIET", "by": "William Shakespeare · c. 1597", "era": "classical", "kind": "TRAGEDY",
		"price": 40, "set": "balcony", "back": Color("#2a1a4a"),
		"blurb": "Two households, one balcony, and the most famous goodnight in the language.",
		"cast": [
			{"n": "CHORUS", "body": "male", "frame": "goliath", "c": ["#2b2b3a", "#8a8a9c"]},
			{"n": "ROMEO", "body": "male", "frame": "cipher", "c": ["#2c4f9a", "#d8d0b8"]},
			{"n": "JULIET", "body": "female", "frame": "nyx", "c": ["#e8dcc0", "#caa04a"]},
			{"n": "NURSE", "body": "female", "frame": "goliath", "c": ["#6b3a2a", "#d8c8a8"]},
		],
		"beats": [
			[0.0, "light", "#ffd9a0", 1.4], [0.0, "back", "#2a1a4a"], [0.5, "at", "CHORUS", 0.0, -43.0, 1.4],
			[1.0, "line", "CHORUS", "Two households, both alike in dignity, in fair Verona, where we lay our scene, from ancient grudge break to new mutiny, where civil blood makes civil hands unclean."],
			[12.0, "walk", "CHORUS", 11.0, -44.0],
			[12.5, "at", "ROMEO", -9.0, -45.0, 1.4], [12.5, "at", "JULIET", 6.0, -47.5, 4.35],
			[13.5, "line", "ROMEO", "But soft, what light through yonder window breaks? It is the east, and Juliet is the sun."],
			[20.0, "line", "JULIET", "O Romeo, Romeo, wherefore art thou Romeo? Deny thy father and refuse thy name."],
			[27.0, "walk", "ROMEO", -4.5, -44.0],
			[27.5, "line", "ROMEO", "I take thee at thy word. Call me but love, and I'll be new baptized; henceforth I never will be Romeo."],
			[35.0, "line", "JULIET", "My bounty is as boundless as the sea, my love as deep; the more I give to thee, the more I have, for both are infinite."],
			[43.0, "at", "NURSE", 10.0, -47.0, 4.35], [43.5, "line", "NURSE", "Madam!"],
			[46.0, "line", "JULIET", "Good night, good night! Parting is such sweet sorrow, that I shall say good night till it be morrow."],
			[53.0, "card", "ACT V · THE TOMB"], [53.0, "light", "#9ab6ff", 1.1], [53.0, "back", "#0e1430"],
			[55.0, "at", "JULIET", 2.0, -44.5, 1.4], [55.0, "face", "ROMEO", 0.0],
			[56.0, "line", "ROMEO", "Thus with a kiss I die."],
			[62.0, "line", "CHORUS", "For never was a story of more woe than this of Juliet and her Romeo."],
		],
	},
	{
		"id": "macbeth", "title": "MACBETH", "by": "William Shakespeare · c. 1606", "era": "classical", "kind": "TRAGEDY",
		"price": 40, "set": "cauldron", "back": Color("#0e1a12"),
		"blurb": "Three witches, a dagger in the air, and a crown that costs everything.",
		"cast": [
			{"n": "FIRST WITCH", "body": "female", "frame": "nyx", "c": ["#14141c", "#2b4a2b"]},
			{"n": "SECOND WITCH", "body": "female", "frame": "cipher", "c": ["#16121c", "#3a4a2a"]},
			{"n": "THIRD WITCH", "body": "female", "frame": "goliath", "c": ["#101418", "#2a4a3a"]},
			{"n": "MACBETH", "body": "male", "frame": "goliath", "c": ["#5a1a1a", "#c9a24a"]},
			{"n": "LADY MACBETH", "body": "female", "frame": "cipher", "c": ["#4a1030", "#d8c0a0"]},
		],
		"beats": [
			[0.0, "light", "#6fff9a", 1.2], [0.0, "back", "#0e1a12"],
			[0.5, "at", "FIRST WITCH", -4.0, -45.0, 1.4], [0.5, "at", "SECOND WITCH", 0.0, -46.5, 1.4], [0.5, "at", "THIRD WITCH", 4.0, -45.0, 1.4],
			[1.5, "line", "ALL", "Double, double toil and trouble; fire burn and cauldron bubble."],
			[8.5, "line", "SECOND WITCH", "By the pricking of my thumbs, something wicked this way comes."],
			[15.5, "card", "ACT II · THE DAGGER"], [15.5, "light", "#ff6a4a", 1.3], [15.5, "back", "#2a0c0c"],
			[16.0, "at", "MACBETH", 11.0, -42.0, 1.4], [16.5, "walk", "MACBETH", 2.5, -42.0],
			[18.0, "line", "MACBETH", "Is this a dagger which I see before me, the handle toward my hand? Come, let me clutch thee."],
			[26.0, "line", "MACBETH", "Tomorrow, and tomorrow, and tomorrow, creeps in this petty pace from day to day."],
			[33.0, "line", "MACBETH", "Life's but a walking shadow, a poor player that struts and frets his hour upon the stage, and then is heard no more."],
			[41.0, "card", "ACT V · THE SLEEPWALKER"], [41.0, "light", "#ffb070", 0.9], [41.0, "back", "#1a1024"],
			[42.0, "at", "LADY MACBETH", -9.0, -43.0, 1.4], [42.5, "walk", "LADY MACBETH", -3.0, -42.0],
			[44.0, "line", "LADY MACBETH", "Out, damned spot! Out, I say!"],
			[48.0, "line", "LADY MACBETH", "All the perfumes of Arabia will not sweeten this little hand."],
			[54.0, "light", "#6fff9a", 1.2], [54.0, "back", "#0e1a12"],
			[55.0, "line", "THIRD WITCH", "Fair is foul, and foul is fair: hover through the fog and filthy air."],
		],
	},
	{
		"id": "dream", "title": "A MIDSUMMER NIGHT'S DREAM", "by": "William Shakespeare · c. 1595", "era": "classical", "kind": "COMEDY",
		"price": 40, "set": "forest", "back": Color("#0a1a2a"),
		"blurb": "Fairies, a weaver with a donkey's head, and a night that never happened.",
		"cast": [
			{"n": "OBERON", "body": "male", "frame": "goliath", "c": ["#2a5a3a", "#b8d890"]},
			{"n": "TITANIA", "body": "female", "frame": "nyx", "c": ["#6a3a8a", "#e8d0f0"]},
			{"n": "PUCK", "body": "female", "frame": "cipher", "c": ["#2f8f5a", "#d8e050"]},
			{"n": "BOTTOM", "body": "male", "frame": "cipher", "c": ["#7a5a2a", "#d0b080"]},
		],
		"beats": [
			[0.0, "light", "#aee0ff", 1.2], [0.0, "back", "#0a1a2a"],
			[0.5, "at", "OBERON", -8.0, -45.0, 1.4], [0.5, "at", "TITANIA", 8.0, -45.0, 1.4], [0.5, "at", "PUCK", 0.0, -42.0, 1.4],
			[1.5, "line", "OBERON", "I know a bank where the wild thyme blows, where oxlips and the nodding violet grows."],
			[8.5, "line", "PUCK", "Lord, what fools these mortals be!"],
			[12.0, "at", "BOTTOM", 14.0, -43.0, 1.4], [12.5, "walk", "BOTTOM", 4.0, -42.5],
			[13.5, "line", "BOTTOM", "I have had a most rare vision. I have had a dream, past the wit of man to say what dream it was."],
			[21.0, "line", "BOTTOM", "The eye of man hath not heard, the ear of man hath not seen, man's hand is not able to taste, his tongue to conceive, nor his heart to report, what my dream was."],
			[30.0, "line", "TITANIA", "Methought I was enamoured of an ass."],
			[35.0, "light", "#ffcff0", 1.5], [35.0, "back", "#1a1030"],
			[35.5, "line", "OBERON", "Be as thou wast wont to be; see as thou wast wont to see."],
			[41.0, "walk", "PUCK", 0.0, -41.5], [41.0, "face", "PUCK", 0.0],
			[41.5, "line", "PUCK", "If we shadows have offended, think but this, and all is mended: that you have but slumbered here, while these visions did appear."],
		],
	},
	{
		"id": "pirates", "title": "THE PIRATES OF PENZANCE", "by": "Gilbert & Sullivan · 1879", "era": "classical", "kind": "COMIC OPERA",
		"price": 45, "set": "ship", "back": Color("#0c1c3c"),
		"blurb": "A pirate king, a very model of a Major-General, and policemen who creep with cat-like tread.",
		"cast": [
			{"n": "PIRATE KING", "body": "male", "frame": "goliath", "c": ["#2a0f0f", "#b02020"]},
			{"n": "MAJOR-GENERAL", "body": "male", "frame": "cipher", "c": ["#a02020", "#e8d060"]},
			{"n": "SERGEANT", "body": "male", "frame": "goliath", "c": ["#1a2a5a", "#9aa0b0"]},
			{"n": "MABEL", "body": "female", "frame": "nyx", "c": ["#d8a0c0", "#f0e0e8"]},
		],
		"beats": [
			[0.0, "light", "#ffd9a0", 1.3], [0.0, "back", "#0c1c3c"],
			[0.5, "at", "PIRATE KING", -6.0, -44.0, 1.4], [1.0, "face", "PIRATE KING", 0.0],
			[1.5, "line", "PIRATE KING", "Oh, better far to live and die under the brave black flag I fly, than play a sanctimonious part with a pirate head and a pirate heart."],
			[10.0, "at", "MAJOR-GENERAL", 12.0, -42.0, 1.4], [10.5, "walk", "MAJOR-GENERAL", 3.0, -42.0],
			[11.5, "line", "MAJOR-GENERAL", "I am the very model of a modern Major-General, I've information vegetable, animal, and mineral,"],
			[18.0, "line", "MAJOR-GENERAL", "I know the kings of England, and I quote the fights historical, from Marathon to Waterloo, in order categorical."],
			[25.0, "light", "#9ab6ff", 1.2], [25.0, "back", "#0a1430"],
			[25.5, "at", "SERGEANT", -12.0, -43.0, 1.4], [26.0, "walk", "SERGEANT", -3.0, -42.5],
			[27.0, "line", "SERGEANT", "When constabulary duty's to be done, a policeman's lot is not a happy one."],
			[34.0, "line", "SERGEANT", "With cat-like tread, upon our prey we steal; in silence dread, our cautious way we feel."],
			[41.0, "light", "#ffd9ec", 1.4], [41.0, "back", "#1c2048"],
			[41.5, "at", "MABEL", 9.0, -44.0, 1.4], [42.0, "walk", "MABEL", 5.0, -42.0],
			[43.0, "line", "MABEL", "Poor wandering one! Though thou hast surely strayed, take heart of grace, thy steps retrace."],
		],
	},
	{
		"id": "tide", "title": "THE FOUNDING TIDE", "by": "An original hip-hop musical · Thalassia Company", "era": "modern", "kind": "HIP-HOP MUSICAL",
		"price": 60, "set": "skyline", "back": Color("#061c34"),
		"blurb": "Four builders, one impossible dome, and the night the glass held. Original words and rhymes.",
		"cast": [
			{"n": "IDRIS VALE", "body": "male", "frame": "cipher", "c": ["#202a3a", "#38e8ff"]},
			{"n": "MARISOL QUAY", "body": "female", "frame": "nyx", "c": ["#6a1a4a", "#ffcf5a"]},
			{"n": "BRAM TIDEWELL", "body": "male", "frame": "goliath", "c": ["#1a1a1a", "#8f6bff"]},
			{"n": "BUILDER", "body": "female", "frame": "cipher", "c": ["#c25a1a", "#f0d060"]},
		],
		"beats": [
			[0.0, "light", "#38e8ff", 1.6], [0.0, "back", "#061c34"],
			[0.5, "at", "BUILDER", -10.0, -44.0, 1.4], [0.5, "at", "IDRIS VALE", 0.0, -45.0, 1.4],
			[1.5, "line", "BUILDER", "Sixty fathoms down, no sky, no sun — one dream and a dome, and the work's begun."],
			[8.0, "walk", "IDRIS VALE", 0.0, -42.0],
			[8.5, "line", "IDRIS VALE", "I got a blueprint, a wrench, and a wave to climb; every wall we raise is a heartbeat, every rivet is a rhyme."],
			[15.5, "at", "MARISOL QUAY", 11.0, -43.0, 1.4], [16.0, "walk", "MARISOL QUAY", 5.0, -42.0],
			[16.5, "line", "MARISOL QUAY", "Money talks, but the pressure talks louder; you can't buy a seal, you've got to build it prouder."],
			[23.5, "light", "#8f6bff", 1.7], [23.5, "back", "#14082e"],
			[24.0, "at", "BRAM TIDEWELL", -12.0, -43.0, 1.4], [24.5, "walk", "BRAM TIDEWELL", -5.0, -42.0],
			[25.0, "line", "BRAM TIDEWELL", "Glass in the deep? You're dreaming, friend. One crack in the dark and it's the end."],
			[32.0, "light", "#38e8ff", 1.9], [32.0, "back", "#06304a"], [32.0, "face", "IDRIS VALE", 0.0],
			[32.5, "line", "IDRIS VALE", "Then let it hold when the whole world leans — we weld it with hope and the sweat in our sleeves."],
			[40.0, "light", "#ffcf5a", 2.0], [40.0, "back", "#103a5a"],
			[40.5, "line", "ALL", "Seal it tight, light it bright, hold the line from the deep tonight!"],
			[47.0, "line", "MARISOL QUAY", "Say it loud, Thalassia — the lights are on. A city under the sea, and we're not gone."],
		],
	},
	{
		"id": "lights", "title": "FRACTURE LIGHTS", "by": "An original rock opera · Thalassia Company", "era": "modern", "kind": "ROCK OPERA",
		"price": 55, "set": "stage", "back": Color("#05050a"),
		"blurb": "A singer, a guitar and a drum kit on a stage full of light. Original songs.",
		"cast": [
			{"n": "THE SINGER", "body": "female", "frame": "cipher", "c": ["#2a1a3a", "#ff3fb4"]},
			{"n": "THE GUITARIST", "body": "male", "frame": "cipher", "c": ["#1a1a1a", "#38e8ff"]},
			{"n": "THE DRUMMER", "body": "male", "frame": "goliath", "c": ["#3a1a1a", "#ffcf5a"]},
		],
		"beats": [
			[0.0, "light", "#ff3fb4", 1.8], [0.0, "back", "#05050a"],
			[0.5, "at", "THE DRUMMER", -7.0, -47.0, 1.4], [0.5, "at", "THE GUITARIST", 7.0, -44.0, 1.4], [0.5, "at", "THE SINGER", 0.0, -43.0, 1.4],
			[1.5, "line", "THE SINGER", "The sky came down in pieces — we picked up every one."],
			[7.0, "line", "THE SINGER", "Now the cracks are shining brighter than the sun."],
			[13.0, "light", "#38e8ff", 2.0], [13.5, "walk", "THE GUITARIST", 3.5, -42.0],
			[14.0, "line", "THE GUITARIST", "Hold the light, hold the line, we were born in the break."],
			[20.0, "light", "#ffcf5a", 2.0],
			[20.5, "line", "THE SINGER", "Every ending's just a doorway when the whole world shakes."],
			[27.0, "light", "#ff3fb4", 2.4], [27.0, "walk", "THE SINGER", -3.0, -41.5],
			[27.5, "line", "THE DRUMMER", "Count it in — four, three, two — fracture lights are calling you!"],
			[34.0, "light", "#ffffff", 2.6],
			[34.5, "line", "ALL", "Shine through the break! Shine through the break!"],
		],
	},
]

static func by_id(id: String) -> Dictionary:
	for s in SHOWS:
		if String(s.id) == id:
			return s
	return {}

static func length_of(show: Dictionary) -> float:
	return Director.length_of(show)

static func read_time(text: String) -> float:
	return Director.read_time(text)

## runs one show on the room's stage: spawns the cast, plays the beats, bows, applauds, clears
class Director extends RefCounted:
	var v
	var show: Dictionary = {}
	var t := 0.0
	var i := 0
	var running := false
	var bowing := 0.0
	var cast := {}               # name -> actor {mover, move, key, fy}
	var goals := {}              # name -> Vector2 (the walk's end)
	var lines_said := 0
	var finished := 0            # shows completed in this visit
	var on_light: Callable       # (Color, energy)
	var on_back: Callable        # (Color)
	var on_set: Callable         # (String set name or "")
	var on_curtain: Callable     # (bool up)

	func _init(view) -> void:
		v = view

	## how long a show runs: the last beat's time plus the time to read its line, and a few seconds for the bow
	static func length_of(sh: Dictionary) -> float:
		var end := 0.0
		for b in sh.beats:
			var bt := float(b[0])
			if String(b[1]) == "line":
				bt += read_time(String(b[3]))
			end = maxf(end, bt)
		return end + 2.0

	static func read_time(text: String) -> float:
		return clampf(float(text.length()) * 0.055 + 1.5, 3.0, 9.0)

	func start(s: Dictionary) -> void:
		if running:
			return
		show = s
		t = 0.0
		i = 0
		bowing = 0.0
		lines_said = 0
		running = true
		cast.clear()
		goals.clear()
		for k in s.cast.size():
			var c: Dictionary = s.cast[k]
			var a: Dictionary = v.actor(Vector3(0, -50.0, -48.0), 0.0, String(c.body), String(c.frame), c.c, "%s-%s" % [s.id, c.n], 1.4)
			(a.mover as Node3D).visible = false
			cast[String(c.n)] = a
		if on_set.is_valid():
			on_set.call(String(s.set))
		if on_back.is_valid():
			on_back.call(s.back)
		if on_curtain.is_valid():
			on_curtain.call(true)
		v.caption("%s · %s" % [String(s.title), String(s.by)], 4.0)

	func tick(dt: float) -> void:
		if not running:
			return
		t += dt
		while i < show.beats.size() and float(show.beats[i][0]) <= t:
			_beat(show.beats[i])
			i += 1
		_walk()
		if i >= show.beats.size() and t >= length_of(show) - 2.0 and bowing <= 0.0:
			_bow()
		if bowing > 0.0:
			bowing -= dt
			if bowing <= 0.0:
				_finish()

	func _actor(who: String) -> Dictionary:
		return cast.get(who, {})

	func _beat(b: Array) -> void:
		match String(b[1]):
			"at":
				var a := _actor(String(b[2]))
				if a.is_empty():
					return
				var m: Node3D = a.mover
				a.fy[0] = float(b[5])
				m.position = Vector3(float(b[3]), float(b[5]), float(b[4]))
				m.visible = true
				m.heading = 0.0
				goals.erase(String(b[2]))
			"walk":
				goals[String(b[2])] = Vector2(float(b[3]), float(b[4]))
			"face":
				var a2 := _actor(String(b[2]))
				if not a2.is_empty():
					a2.mover.heading = deg_to_rad(float(b[3]))
			"line":
				lines_said += 1
				var text := String(b[3])
				var who := String(b[2])
				v.caption("%s\n“%s”" % [who, text], read_time(text))
			"light":
				if on_light.is_valid():
					on_light.call(Color(String(b[2])), float(b[3]))
			"back":
				if on_back.is_valid():
					on_back.call(Color(String(b[2])))
			"card":
				v.caption(String(b[2]), 3.5)

	## strolls toward each goal; stops and faces the house on arrival
	func _walk() -> void:
		for who in cast:
			var a: Dictionary = cast[who]
			a.move = Vector2.ZERO
			if not goals.has(who):
				continue
			var m: Node3D = a.mover
			var to: Vector2 = goals[who] - Vector2(m.position.x, m.position.z)
			if to.length() < 0.35:
				goals.erase(who)
				m.heading = 0.0
				continue
			var d := to.normalized()
			a.move = Vector2(d.x, -d.y) * 0.58

	func _bow() -> void:
		var names := cast.keys()
		for k in names.size():
			var a: Dictionary = cast[names[k]]
			var m: Node3D = a.mover
			if not m.visible:
				m.position = Vector3(0, 1.4, -45.0)
				m.visible = true
			a.fy[0] = 1.4
			goals[names[k]] = Vector2((float(k) - float(names.size() - 1) * 0.5) * 2.4, FRONT_Z)
		bowing = 8.0
		if on_light.is_valid():
			on_light.call(Color("#fff0c8"), 2.2)
		v.caption("THE COMPANY BOWS — applause", 7.0)

	func _finish() -> void:
		running = false
		v.drop_actors()
		cast.clear()
		goals.clear()
		finished += 1
		if on_set.is_valid():
			on_set.call("")
		if on_curtain.is_valid():
			on_curtain.call(false)
		if on_light.is_valid():
			on_light.call(Color("#ffd9a0"), 1.0)
		if on_back.is_valid():
			on_back.call(Color("#0a2a3a"))

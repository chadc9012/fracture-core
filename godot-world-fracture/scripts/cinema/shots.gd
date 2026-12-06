extends RefCounted
## The shot planner for scenes with no staged set (owner list Dec 5, "More cinematic cutscenes"). Pure: for a run of lines
## it picks the camera set-up per line the way a cut is edited — an establishing wide to open, a close or an over-the-shoulder
## on whoever is speaking, a reaction cut to the listener when the speaker changes, a low hero angle for a heavy line, a slow
## orbit on a long one, a wide to close — never the same framing twice running, every shot a slow move (a push or a drift),
## never a static frame. Returns beats' camera keys (`from`, `from1`, `look`, `look_up`, `orbit`) for cutscene.gd.
const WIDE := "wide"
const CLOSE := "close"
const OTS := "ots"
const REACTION := "reaction"
const LOW := "low"
const ORBIT := "orbit"
const LONG_LINE := 5.5         # seconds: a line this long gets a moving shot, not a push
const HEAVY_LINE := 90         # characters: a heavy line gets the hero angle
const MIN_DIST := 1.4          # m: the camera is never closer to its subject than this

## `speakers`: who says each line ("PLAYER", "NOVA", a name); `secs`: how long each runs; `pos`: where each speaker is
## ("" key: everyone else), `partner`: the other party's position when there is one (a listener to cut to); `away`: the
## flat direction the scene faces (the way on); `texts`: the line texts (length drives the hero angle).
static func plan(speakers: Array, secs: Array, pos: Dictionary, partner: Variant, away: Vector3, texts: Array = []) -> Array:
	var out: Array = []
	var f := Vector3(away.x, 0, away.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, -1)
	var side := f.cross(Vector3.UP).normalized()
	var prev_kind := ""
	var prev_speaker := ""
	var n := speakers.size()
	for i in n:
		var who := String(speakers[i])
		var s: Vector3 = pos.get(who, pos.get("", Vector3.ZERO))
		# the listener: the partner, or — when the partner is the one speaking — the operator
		var listener: Vector3 = s + f * 6.0
		if partner is Vector3 and s.distance_to(partner) > 1.0:
			listener = partner
		elif partner is Vector3 and pos.has("PLAYER") and (pos["PLAYER"] as Vector3).distance_to(s) > 1.0:
			listener = pos["PLAYER"]
		var sl := listener - s
		sl.y = 0.0
		var toward := sl.normalized() if sl.length() > 0.2 else f
		var secs_i := float(secs[i]) if i < secs.size() else 3.0
		var text_len := String(texts[i]).length() if i < texts.size() else 0
		var kind: String
		if i == 0:
			kind = WIDE
		elif i == n - 1 and n > 2:
			kind = WIDE
		elif who != prev_speaker:
			kind = REACTION if (i % 3 == 0 and prev_kind != REACTION) else (OTS if prev_kind != OTS else CLOSE)
		elif secs_i >= LONG_LINE:
			kind = ORBIT
		elif text_len >= HEAVY_LINE and prev_kind != LOW:
			kind = LOW
		else:
			kind = CLOSE if prev_kind != CLOSE else (LOW if prev_kind != LOW else ORBIT)
		if kind == prev_kind:
			kind = ORBIT if kind != ORBIT else CLOSE
		out.append(_shot(kind, s, listener, toward, side, f, i))
		prev_kind = kind
		prev_speaker = who
	return out

static func _shot(kind: String, s: Vector3, listener: Vector3, toward: Vector3, side: Vector3, f: Vector3, i: int) -> Dictionary:
	var flip := -1.0 if i % 2 == 1 else 1.0      # alternate the side, so the edit crosses the scene
	var b := { "kind": kind, "look": s, "look_up": 1.4 }
	match kind:
		WIDE:
			var from := s - f * 9.0 + side * 4.0 * flip + Vector3(0, 3.6, 0)
			b.from = from
			b.from1 = from + side * -3.0 * flip + f * 1.5
			b.look_up = 1.0
		CLOSE:
			var from := s + toward * 2.6 + side * 0.5 * flip + Vector3(0, 1.55, 0)
			b.from = from
			b.from1 = s + toward * 2.0 + side * 0.4 * flip + Vector3(0, 1.58, 0)
			b.look_up = 1.55
		OTS:
			# over the listener's shoulder at the speaker
			var behind := listener - toward * 1.5 + side * 0.55 * flip + Vector3(0, 1.75, 0)
			var base := behind if listener.distance_to(s) > 1.0 else s + toward * 2.4 + side * 0.7 + Vector3(0, 1.7, 0)
			b.from = base
			b.from1 = base + toward * -0.4 + side * 0.1 * flip
			b.look_up = 1.5
		REACTION:
			# the listener's face, as the line lands
			var l := listener if listener.distance_to(s) > 1.0 else s + toward * 3.0
			var from2 := l - toward * 2.4 + side * 0.4 * flip + Vector3(0, 1.5, 0)
			b.look = l
			b.from = from2
			b.from1 = from2 + toward * 0.5
			b.look_up = 1.5
		LOW:
			var fl := s + toward * 3.2 + side * 1.2 * flip + Vector3(0, 0.45, 0)
			b.from = fl
			b.from1 = fl + Vector3(0, 0.35, 0) + toward * -0.6
			b.look_up = 1.9
		ORBIT:
			b.orbit = { "radius": 5.5, "height": 2.2, "deg0": 20.0 + 40.0 * i, "deg1": 20.0 + 40.0 * i + 42.0 * flip }
			b.look_up = 1.5
	if not b.has("orbit") and (b.from as Vector3).distance_to(b.look) < MIN_DIST:
		b.from = (b.look as Vector3) + Vector3(MIN_DIST, 1.6, 0)
		b.from1 = b.from
	return b

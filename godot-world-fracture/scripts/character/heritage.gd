extends RefCounted
## Heritage (owner, Dec 5: the creator "GTA online mixed with destiny"): GTA Online's start — pick two parents and how
## much you take after each — on the game's named faces (data/character.json "faces"). The face's sculpt is the two
## parents' sculpts mixed by RESEMBLANCE; the head is the parent you take after more; SKIN TONE runs between the two
## parents' tones along the skin ramp (porcelain … deep). Hair, beard and markings stay what APPEARANCE set them to,
## except the first time the parents are picked (then they come from the parent you take after).
##
## Kept on the look as look.heritage = { "a": <face id>, "b": <face id>, "mix": 0..1, "skin": 0..1 } (character_store
## keeps unknown keys); look.face is the parent's id when the mix sits at either end, "" in between.

const Catalog := preload("res://scripts/character/catalog.gd")
const Store := preload("res://scripts/character/character_store.gd")
const FaceMorphs := preload("res://scripts/character/face_morphs.gd")

## the human skin ramp, light to dark (the fantasy tones and the head's own "natural" sit outside it)
const RAMP := ["porcelain", "fair", "olive", "tan", "bronze", "brown", "deep"]

## the heritage a look starts from: its own, or its named face twice
static func of(look: Dictionary) -> Dictionary:
	var h: Variant = look.get("heritage")
	var faces := Catalog.faces(String(look.get("body", "male")))
	if h is Dictionary and not Catalog.face(String(look.body), String(h.get("a", ""))).is_empty() and not Catalog.face(String(look.body), String(h.get("b", ""))).is_empty():
		return { "a": String(h.a), "b": String(h.b), "mix": clampf(float(h.get("mix", 0.5)), 0.0, 1.0), "skin": clampf(float(h.get("skin", 0.5)), 0.0, 1.0) }
	var f := String(look.get("face", ""))
	if Catalog.face(String(look.get("body", "male")), f).is_empty():
		f = String(faces[0].id) if not faces.is_empty() else ""
	var other := f
	for e: Dictionary in faces:
		if String(e.id) != f:
			other = String(e.id)
			break
	return { "a": f, "b": other, "mix": 0.0, "skin": 0.0 }

## the look with heritage `h` applied. `fresh`: the parents were just picked — hair, beard and marks come with them too.
static func apply(look: Dictionary, h: Dictionary, fresh := false) -> Dictionary:
	var body := String(look.get("body", "male"))
	if body == "robot":
		return look
	var fa := Catalog.face(body, String(h.a))
	var fb := Catalog.face(body, String(h.b))
	if fa.is_empty() or fb.is_empty():
		return look
	var mix := clampf(float(h.get("mix", 0.5)), 0.0, 1.0)
	var lead := fa if mix < 0.5 else fb
	var out := look.duplicate(true)
	if fresh:
		out = Store.apply_face(out, String(lead.id))
	out.head = String(lead.head)
	out.morphs = blend_morphs(fa.get("morphs", {}), fb.get("morphs", {}), mix)
	out.skin = skin_between(String(fa.get("skin", "natural")), String(fb.get("skin", "natural")), float(h.get("skin", mix)))
	out.heritage = { "a": String(h.a), "b": String(h.b), "mix": mix, "skin": float(h.get("skin", mix)) }
	out.face = String(fa.id) if mix <= 0.001 else (String(fb.id) if mix >= 0.999 else "")
	return out

## each sculpt key between the two parents (a key one parent lacks is 0 for them)
static func blend_morphs(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = 0.0
	for k in b:
		out[k] = 0.0
	for k in out:
		out[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), t)
	return FaceMorphs.clean(out)

## a tone between two parents' tones along RAMP; a parent off the ramp ("natural", the fantasy tones) is taken whole
## on their side of the slider
static func skin_between(a: String, b: String, t: float) -> String:
	var ia := RAMP.find(a)
	var ib := RAMP.find(b)
	if ia < 0 or ib < 0:
		return a if t < 0.5 else b
	return String(RAMP[int(round(lerpf(float(ia), float(ib), clampf(t, 0.0, 1.0))))])

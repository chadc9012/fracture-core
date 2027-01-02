extends RefCounted
## Effekseer effects over the abilities' element bursts (owner, Jan 1: Effekseer on computer builds; web and phones keep
## the built-in bursts alone). Effects are Effekseer's own MIT sample set (effects/effekseer/, LICENSE.txt there), picked
## from a look-dev sheet (tests/tools/_efk_sheet.gd) and checked in the bursts (tests/tools/_efk_abilities.gd):
##   solar   big: ef_fire03 (the ground cracks open, a fire eruption)      small: ef_fire02 (a ring blast)
##   arc     big: MagicThunder (a bolt from the sky into the blast)          small: electric_dust (a crackling sphere)
##   void    ef_holy01 (the light swirl with its rays) tinted void violet, big and small
## The arc pair are Effekseer's CC0 samples (effects/effekseer/cc0/, CREDITS.md), converted from the editor's .efkproj with
## the editor's own EffekseerCore. Frost keeps the built-in burst alone: no sample reads as its jagged crystals (the
## plug-in set's ice flashes its spikes for a frame or two; the CC0 set's frost is snowflakes) — it wants an effect made
## for it in the Effekseer editor.
## Each is scaled from its natural size to the burst's radius and frees itself when it is done.
##   available() · burst(parent, ground, radius, element, big) → the emitter, or null where Effekseer isn't loaded

const Addons := preload("res://scripts/world/addons.gd")
const DIR := "res://effects/effekseer/"
## element → [big effect, small effect, the big effect's own radius in metres (at scale 1), tint, (the small one's radius)]
const PICK := {
	"solar": ["ef_fire03", "ef_fire02", 5.0, Color(1, 1, 1)],
	"arc": ["cc0/NextSoft01/MagicThunder", "cc0/AndrewFM01/electric_dust", 3.0, Color(0.7, 0.9, 1.0), 2.0],
	"void": ["ef_holy01", "ef_holy01", 3.0, Color(0.75, 0.35, 1.0)],
}

static var _cache: Dictionary = {}

## Effekseer on this build; EFK=0 in the environment turns it off
static func available() -> bool:
	if OS.get_environment("EFK") == "0":
		return false
	return Addons.has("effects")

static func effect(name: String) -> Resource:
	if not _cache.has(name):
		_cache[name] = load(DIR + name + ".efkefc") if ResourceLoader.exists(DIR + name + ".efkefc") else null
	return _cache[name]

static func burst(parent: Node3D, ground: Vector3, radius: float, el: String, big: bool) -> Node3D:
	if parent == null or not parent.is_inside_tree() or not available() or not PICK.has(el):
		return null
	var p: Array = PICK[el]
	var fx := effect(String(p[0] if big else p[1]))
	if fx == null:
		return null
	var em := Addons.make("EffekseerEmitter3D") as Node3D
	if em == null:
		return null
	em.set("effect", fx)
	em.set("autofree", true)
	em.set("color", p[3])
	# the big ones fill the burst, the small ones sit inside it
	var own: float = float(p[2]) if big or p.size() < 5 else float(p[4])
	em.scale = Vector3.ONE * clampf(radius / own * (1.0 if big or p.size() >= 5 else 0.7), 0.25, 4.0)
	parent.add_child(em)
	em.global_position = ground
	em.call("play")
	return em

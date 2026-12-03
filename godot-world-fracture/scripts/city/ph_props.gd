extends RefCounted
## Real street furniture and furnishings from Poly Haven (CC0; models/ph, LICENSE.md) — owner, Dec 3: "better texture
## and models for the entire game … interiors need to look real". Scanned and hand-modelled props at true scale with
## their own PBR maps (1k colour, normal, ARM): fire hydrants, metal trash cans, a payphone, utility boxes, air-con
## units and security cameras on the walls, manhole covers, planter boxes, road barriers, café sets; sofas, armchairs,
## coffee and side tables, cabinets, ceiling lamps, frames, vases and potted plants indoors.
##   var n := PhProps.make("fire_hydrant", "clean")        # a Node3D, feet on its origin, centred on its footprint
## Several Poly Haven files pack variants side by side (a clean and an aged hydrant, a clean and a rusty can, four
## shrubs); `variant` keeps one (VARIANTS). Small things hide past `far` metres and cast no shadow (phone budget).

const DIR := "res://models/ph/"

## file name per model (the 1k glTF)
static func path(name: String) -> String:
	return DIR + name + "/" + name + "_1k.gltf"

## variant → [keep the children whose name contains any of these, drop those containing any of these]
const VARIANTS := {
	"fire_hydrant": { "clean": [[], ["_aged"]], "aged": [["_aged"], []] },
	"metal_trash_can": { "clean": [[], ["_rust"]], "rust": [["_rust"], []] },
	"exterior_aircon_unit": { "clean": [[], ["_rusted"]], "rusted": [["_rusted"], []] },
	"shrub_02": { "a": [["_a"], []], "b": [["_b"], []], "c": [["_c"], []], "d": [["_d"], []] },
	"outdoor_table_chair_set_01": { "set": [[], []], "chair": [["_chair_01"], []] },
}

static var _cache := {}

static func has(name: String) -> bool:
	return ResourceLoader.exists(path(name))

## the model as a Node3D: feet at y 0, centred on its footprint; `far` > 0 hides it beyond that distance
static func make(name: String, variant := "", far := 0.0, shadows := true) -> Node3D:
	var p := path(name)
	if not ResourceLoader.exists(p):
		return null
	if not _cache.has(p):
		_cache[p] = load(p)
	var n := (_cache[p] as PackedScene).instantiate() as Node3D
	var spec: Array = VARIANTS.get(name, {}).get(variant, [])
	if not spec.is_empty():
		for c in n.get_children():
			var cn := String(c.name)
			var keep := (spec[0] as Array).is_empty() or (spec[0] as Array).any(func(k): return cn.contains(k))
			if (spec[1] as Array).any(func(k): return cn.contains(k)):
				keep = false
			if not keep:
				n.remove_child(c)
				c.free()
	var ab := aabb(n)
	var holder := Node3D.new()
	holder.add_child(n)
	n.position = Vector3(-(ab.position.x + ab.size.x * 0.5), -ab.position.y, -(ab.position.z + ab.size.z * 0.5))
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if far > 0.0:
			g.visibility_range_end = far
			g.visibility_range_end_margin = 4.0
		if not shadows:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.set_meta("size", ab.size)
	holder.set_meta("file", name)
	return holder

static func aabb(n: Node3D) -> AABB:
	var ab := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		var t := Transform3D()
		var x: Node = g
		while x != n and x != null:
			t = (x as Node3D).transform * t
			x = x.get_parent()
		var a: AABB = t * g.get_aabb()
		ab = a if first else ab.merge(a)
		first = false
	return ab

extends RefCounted
## Destiny-style modular armour (owner, Jan 2 10:30: "Make the armor editable and character like destiny"). Each armour
## slot shows its own look: a Frostveil chest can wear Desert Viper legs, Shade Recon gauntlets and a Nexus helmet.
##
## No new models: the 15 Meshy armour bodies (models/operators/bodies/real-armour-<set>-<body>.glb, one skinned mesh each
## on the Mixamo skeleton) are cut at load into the slot regions by the bone that carries each vertex most —
##   gauntlets  forearms and hands
##   legs       thighs, shins, feet
##   chest      hips, spine, neck, collarbones and upper arms (Destiny's chest pieces cover the shoulders and biceps; the
##              waist stays with the chest, as a cut at the belt left a gap between two sets' waists)
## and each region is worn from the set its slot shows. The cut pieces keep their own skin binds and are bound onto the
## one body skeleton (character_rig.gd `_assemble_armour`), so every piece follows the same animation.
##
## The helmet has no region in the armour bodies (they were made headless for the operator's own face): a helmet look
## comes from a whole Meshy character that wears one — its Head-bone region cut out the same way (HELMETS).
##
## The look of a slot: the inventory's per-slot "Look" (gear_store transmog) when that set has a piece, else the worn
## piece's own set when it has one, else the base body's (the first of chest, legs, gauntlets that has one).

const Catalog := preload("res://scripts/character/catalog.gd")

const BODY_SLOTS := ["chest", "gauntlets", "legs"]
const SLOT_REGION := { "chest": "chest", "gauntlets": "arms", "legs": "legs", "helmet": "head" }

## helmets: a set id → the whole Meshy character (models/characters/<id>.glb) whose head is that helmet. Every armour set
## with a body has one; the names stay the sets' own
## (the eight characters whose heads are helmets, checked in tests/character/armour_parts_test.gd HELMETS=…; the
## others show a face and are left out)
const HELMETS := {
	"crimson-ronin": "nexus-executor", "obsidian-titan": "nexus-executor",
	"frostwrought-aegis": "nexus-heavy", "frostveil-knight": "nexus-heavy", "titan-bulwark": "nexus-heavy",
	"nexus-enforcer": "nexus-infantry", "neon-tactical": "nexus-infantry", "solar-sentinel": "nexus-infantry",
	"ghost-recon": "nexus-sniper", "neon-ghost": "nexus-sniper", "void-serpent": "nexus-sniper", "verdant-warden": "nexus-sniper",
	"desert-viper": "army", "wasteland-ranger": "raider-captain", "cinder-vanguard": "raider-grunt",
}

## the region a Mixamo bone's vertices belong to
static func region_of(bone: String) -> String:
	var n := bone.get_slice(":", bone.get_slice_count(":") - 1)
	if n.contains("ForeArm") or n.contains("Hand"):
		return "arms"
	if n.contains("UpLeg") or n.contains("Leg") or n.contains("Foot") or n.contains("Toe"):
		return "legs"
	if n.contains("Head") or n.contains("Eye"):
		return "head"
	return "chest"

## every set with a Meshy armour body (models/operators/bodies/real-armour-<set>-<male|female>.glb); some are not in
## gear.json's armorSets (made for the armour looks), so their names are here
const BODY_SETS := { "nexus-enforcer": "Nexus Enforcer", "neon-ghost": "Neon Ghost", "obsidian-titan": "Obsidian Titan",
	"crimson-ronin": "Crimson Ronin", "verdant-warden": "Verdant Warden", "frostwrought-aegis": "Frostwrought Aegis",
	"cinder-vanguard": "Cinder Bastion", "desert-viper": "Desert Viper", "void-serpent": "Null Serpent",
	"titan-bulwark": "Colossus Bulwark", "ghost-recon": "Shade Recon", "solar-sentinel": "Sun Sentinel",
	"wasteland-ranger": "Wasteland Ranger", "frostveil-knight": "Frostveil Knight", "neon-tactical": "Neon Tactical" }

## the sets that have a piece for a slot (the appearance lists): [{id, name}], by name
static func sets_for(slot: String, body: String) -> Array:
	var names := {}
	for s in preload("res://scripts/gear/gear_store.gd").data().get("armorSets", []):
		names[String(s.id)] = String(s.name)
	for id in BODY_SETS:
		if not names.has(id):
			names[id] = BODY_SETS[id]
	var out: Array = []
	for id in names:
		if has_piece(String(id), slot, body):
			out.append({ "id": id, "name": names[id] })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.name) < String(b.name))
	return out

static func has_piece(set_id: String, slot: String, body: String) -> bool:
	if set_id == "":
		return false
	if slot == "helmet":
		return HELMETS.has(set_id) and ResourceLoader.exists(Catalog.model_path(String(HELMETS[set_id])))
	if slot in BODY_SLOTS:
		return Catalog.armour_body(set_id, body) != ""
	return false

## slot → the set it shows ("" = none). gear: gear_store's save (equipped, items, transmog); helmet_off hides the helmet
static func looks(gear: Dictionary, body: String) -> Dictionary:
	var G := preload("res://scripts/gear/gear_store.gd")
	var tm: Dictionary = gear.get("transmog", {})
	var out := {}
	for slot in ["helmet"] + BODY_SLOTS:
		var pick := String(tm.get(slot, ""))
		if not has_piece(pick, slot, body):
			pick = String(G.worn(gear, slot).get("set", "")) if gear.has("equipped") else ""
			if not has_piece(pick, slot, body):
				pick = ""
		out[slot] = pick
	var base := base_set(out)
	for slot in BODY_SLOTS:
		if out[slot] == "":
			out[slot] = base
	if bool(gear.get("helmet_off", false)):
		out.helmet = ""
	return out

## the body the rest are fitted on: the chest's, else the legs', else the gauntlets'
static func base_set(looks: Dictionary) -> String:
	for slot in ["chest", "legs", "gauntlets"]:
		if String(looks.get(slot, "")) != "":
			return String(looks[slot])
	return ""

## the regions each set supplies: set → [regions] (the base set also carries any region no slot names)
static func plan(looks: Dictionary) -> Dictionary:
	var out := {}
	for slot in BODY_SLOTS:
		var s := String(looks.get(slot, ""))
		if s == "":
			continue
		if not out.has(s):
			out[s] = []
		(out[s] as Array).append(SLOT_REGION[slot])
	return out

# ---------------------------------------------------------------------------------------------------------- cutting
static var _cut_cache := {}

## the mesh with only the triangles whose vertices (`need` of three: two for body pieces, all three for a helmet's clean
## edge) the given regions carry; vertex arrays are shared, only
## the index list is cut. Cached by the mesh and the regions.
static func cut(mesh: Mesh, skin: Skin, sk: Skeleton3D, regions: Array, need := 2) -> ArrayMesh:
	var key := "%s|%d|%s|%d" % [mesh.resource_path, mesh.get_instance_id(), ",".join(regions), need]
	if _cut_cache.has(key):
		return _cut_cache[key]
	var bind_region: Array = []
	for i in skin.get_bind_count():
		var nm := String(skin.get_bind_name(i))
		if nm == "" and sk:
			nm = sk.get_bone_name(skin.get_bind_bone(i))
		# a Meshy helper bone (Bone_0xx: twist and segment bones that carry much of a shin or a sleeve) takes the region of
		# the Mixamo bone it hangs from
		if sk and not nm.contains("mixamorig"):
			var hb := sk.find_bone(nm)
			hb = sk.get_bone_parent(hb) if hb >= 0 else -1
			while hb >= 0 and not sk.get_bone_name(hb).contains("mixamorig"):
				hb = sk.get_bone_parent(hb)
			if hb >= 0:
				nm = sk.get_bone_name(hb)
		# "neck" is asked for on its own only by a helmet (it closes the gap to the collar); otherwise the neck is the chest's
		var r := region_of(nm)
		if "neck" in regions and nm.ends_with("Neck"):
			r = "neck"
		bind_region.append(r)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES] if arr[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS] if arr[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if bones.is_empty() or verts.is_empty():
			continue
		var per := bones.size() / verts.size()
		var keep := PackedByteArray()
		keep.resize(verts.size())
		for v in verts.size():
			var best := 0
			var bw := -1.0
			for k in per:
				var w := weights[v * per + k]
				if w > bw:
					bw = w
					best = bones[v * per + k]
			keep[v] = 1 if best < bind_region.size() and String(bind_region[best]) in regions else 0
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(verts.size())
			for v in verts.size():
				idx[v] = v
		var nidx := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			if keep[a] + keep[b] + keep[c] >= need:
				nidx.append(a)
				nidx.append(b)
				nidx.append(c)
		if nidx.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = nidx
		var fmt: int = (mesh as ArrayMesh).surface_get_format(s) if mesh is ArrayMesh else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_cut_cache[key] = out
	return out

## how many triangles a cut mesh holds (tests)
static func tri_count(mesh: Mesh) -> int:
	var n := 0
	if mesh == null:
		return 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n

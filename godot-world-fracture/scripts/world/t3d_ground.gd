extends Node3D
## The region's ground on Terrain3D (owner, Jan 1: Terrain3D on computer builds; ULTRA only): Terrain3D draws the height
## grid as GPU clipmap terrain (geomorphed detail levels round the camera, no chunk pop, no skirt seams) and our own look
## stays — shaders/terrain3d.gdshader's covers, baked erosion normals, real ground detail, beaches, wet streets — run as a
## Terrain3D shader override: Terrain3D's generated header and vertex stage (the clipmap) + our uniforms and fragment.
## The height grid is resampled 2x (cubic through the original samples) so hills read round instead of 23 m facets; the
## walking surface stays region_3d's own bilinear 257 grid (collision here is off), so the feet never change.
##   available()  — on this build and setting;  setup(heights, n, span, source_material, camera);  sync() after edits
## Everything else keeps setting parameters on the source ShaderMaterial (region_3d _ground_mat); sync() copies them over,
## and _process does it every 0.25 s so pal / grass_near / weather changes arrive by themselves.

const Addons := preload("res://scripts/world/addons.gd")
const Settings := preload("res://scripts/front/settings_store.gd")
const UPSAMPLE := 2

var terrain: Node3D          # Terrain3D (built through Addons.make: web builds never name the class)
var source: ShaderMaterial
var _params := {}            # last value pushed, by uniform name
var _t := 0.0

## on a computer with the add-on, under ULTRA (T3D=1 in the environment forces it for look-dev and tests, T3D=0 stops it)
static func available() -> bool:
	if not Addons.has("terrain"):
		return false
	var env := OS.get_environment("T3D")
	if env != "":
		return env == "1"
	return Settings.ultra()

func setup(heights: PackedFloat32Array, n: int, span: float, mat: ShaderMaterial, cam: Camera3D) -> bool:
	source = mat
	terrain = Addons.make("Terrain3D") as Node3D
	if terrain == null:
		return false
	terrain.name = "Terrain3D"
	terrain.set("free_editor_textures", false)    # the assets are built here, never saved to a file
	add_child(terrain)
	var m := (n - 1) * UPSAMPLE + 1
	var spacing := span / float(m - 1)
	terrain.set("vertex_spacing", spacing)
	terrain.set("region_size", 256 if m <= 256 * 30 else 512)
	terrain.set("collision_mode", 0)              # DISABLED: region_3d walks its own grid
	terrain.set("cast_shadows", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)   # as the chunked ground (cost)
	terrain.set("mesh_size", 48)
	terrain.set("mesh_lods", 7)
	if cam:
		terrain.call("set_camera", cam)
	# heights → an RF image, 2x through the original samples (Catmull-Rom between them)
	var img := Image.create_from_data(m, m, false, Image.FORMAT_RF, upsample(heights, n, UPSAMPLE).to_byte_array())
	var data: Object = terrain.get("data")
	if data == null:   # Terrain3D builds its data when it enters the tree: setup() needs this node inside a running tree
		terrain.queue_free()
		terrain = null
		return false
	var imgs: Array[Image] = [img, null, null]
	data.call("import_images", imgs, Vector3(-span * 0.5, 0.0, -span * 0.5), 0.0, 1.0)
	data.call("calc_height_range", true)
	# material: Terrain3D's header + clipmap vertex, our fragment
	# one placeholder texture asset: with none, Terrain3D switches on its checkered debug view (our fragment draws the
	# ground; its texture arrays are never sampled)
	var assets: Object = terrain.get("assets")
	var ta: Resource = Addons.make("Terrain3DTextureAsset") as Resource
	if assets and ta:
		var timg := Image.create_empty(16, 16, true, Image.FORMAT_RGBA8)
		timg.fill(Color(0.5, 0.5, 0.5, 0.5))
		timg.generate_mipmaps()
		ta.set("name", "wf_ground")
		ta.set("albedo_texture", ImageTexture.create_from_image(timg))
		var nimg := Image.create_empty(16, 16, true, Image.FORMAT_RGBA8)
		nimg.fill(Color(0.5, 0.5, 1.0, 0.5))
		nimg.generate_mipmaps()
		ta.set("normal_texture", ImageTexture.create_from_image(nimg))
		assets.call("set_texture_asset", 0, ta)
	var tm: Object = terrain.get("material")
	tm.set("show_checkered", false)
	tm.set("world_background", 0)                 # NONE: no flat plane past the map (region_3d has its skirt and sea)
	tm.set("shader_override_enabled", true)
	var base: String = (tm.get("shader_override") as Shader).code
	var code := compose(base, (mat.shader as Shader).code)
	if code == "":
		push_warning("t3d_ground: could not compose the shader; Terrain3D's default look is used")
	else:
		var sh := Shader.new()
		sh.code = code
		tm.set("shader_override", sh)
	sync(true)
	print("t3d_ground: Terrain3D ground %dx%d at %.1f m (shader %s)" % [m, m, spacing, "ours" if code != "" else "Terrain3D default"])
	return true

## Terrain3D's generated code up to its vertex(), then our uniforms / helpers, a vertex() that is Terrain3D's plus our
## varyings, then our fragment(). Empty when either part is not where it should be (a Terrain3D update changed the layout).
static func compose(t3d: String, ours: String) -> String:
	var tv := t3d.find("void vertex() {")
	var tf := t3d.find("// Fragment", tv)
	var ov := ours.find("void vertex() {")
	if tv < 0 or ov < 0 or tf < 0:
		return ""
	var ov_end := ours.find("\n}", ov)
	if ov_end < 0:
		return ""
	var t3d_vertex := t3d.substr(tv, tf - tv)
	var tail := t3d_vertex.rfind("// Convert model space to view space")
	if tail < 0:
		return ""
	# ours without its first line (shader_type) and render_mode, without its vertex()
	var head := ours.substr(0, ov)
	var lines := PackedStringArray()
	for l in head.split("\n"):
		if l.begins_with("shader_type") or l.begins_with("render_mode"):
			continue
		lines.append(l)
	var our_rest := ours.substr(ov_end + 2)
	var vtx := t3d_vertex.substr(0, tail) + """	// World Fracture: our varyings (terrain3d.gdshader): map coordinates, world x/z/y and the world normal from the heights
	{
		vec2 g = v_vertex.xz * _vertex_density;
		float hl = interpolated_height(g - vec2(1.0, 0.0));
		float hr = interpolated_height(g + vec2(1.0, 0.0));
		float hu = interpolated_height(g - vec2(0.0, 1.0));
		float hd = interpolated_height(g + vec2(0.0, 1.0));
		wnorm = normalize(vec3(hl - hr, 2.0 * _vertex_spacing, hu - hd));
		NORMAL = wnorm;
		TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)));
		BINORMAL = normalize(cross(TANGENT, NORMAL));
		UV = (v_vertex.xz - t3d_map_min) / bounds.z;
		wpos = bounds.xy + UV * bounds.z;
		ewpos = v_vertex.xz;
		wy = v_vertex.y;
	}
""" + t3d_vertex.substr(tail)
	# Terrain3D's header ends where its vertex() starts; its "Fragment" part is replaced by ours
	return t3d.substr(0, tv) + "\n// ---- World Fracture ground (shaders/terrain3d.gdshader) ----\nuniform vec2 t3d_map_min = vec2(0.0);\n" \
		+ "\n".join(lines) + "\n" + vtx + "\n" + our_rest

## the grid at `k`x resolution: every original sample kept exactly (the walking grid's corners), Catmull-Rom between
static func upsample(h: PackedFloat32Array, n: int, k: int) -> PackedFloat32Array:
	if k <= 1:
		return h
	var m := (n - 1) * k + 1
	# rows first (along x), then columns
	var rows := PackedFloat32Array()
	rows.resize(m * n)
	for j in n:
		for i in m:
			var fi := float(i) / k
			var i1 := mini(int(fi), n - 2)
			var t := fi - i1
			var a := h[j * n + i1]
			var b := h[j * n + i1 + 1]
			# past the edge: the slope carried on (a clamped end sample bends a straight slope)
			var p0 := h[j * n + i1 - 1] if i1 > 0 else 2.0 * a - b
			var p3 := h[j * n + i1 + 2] if i1 + 2 < n else 2.0 * b - a
			rows[j * m + i] = _cr(p0, a, b, p3, t)
	var out := PackedFloat32Array()
	out.resize(m * m)
	for jj in m:
		var fj := float(jj) / k
		var j1 := mini(int(fj), n - 2)
		var t := fj - j1
		var r1 := j1 * m
		var r2 := (j1 + 1) * m
		for i in m:
			var a := rows[r1 + i]
			var b := rows[r2 + i]
			var p0 := rows[(j1 - 1) * m + i] if j1 > 0 else 2.0 * a - b
			var p3 := rows[(j1 + 2) * m + i] if j1 + 2 < n else 2.0 * b - a
			out[jj * m + i] = _cr(p0, a, b, p3, t)
	return out

static func _cr(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	if t <= 0.0:
		return p1
	var t2 := t * t
	return 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t2 * t)

## copy the source material's parameters that changed (force: all)
func sync(force := false) -> void:
	if terrain == null or source == null or source.shader == null:
		return
	var tm: Object = terrain.get("material")
	var b: Vector4 = source.get_shader_parameter("bounds") if source.get_shader_parameter("bounds") != null else Vector4(0, 0, 1000, 0)
	if force:
		# our UV runs 0..1 over the map: its engine-space corner, from the imported grid's placement
		var span := b.z
		_set_param(tm, "t3d_map_min", Vector2(-span * 0.5, -span * 0.5))
	for u in source.shader.get_shader_uniform_list():
		var nm: String = u.name
		var v = source.get_shader_parameter(nm)
		if v == null:
			continue
		if not force and _params.has(nm) and typeof(_params[nm]) == typeof(v) and _same(_params[nm], v):
			continue
		_params[nm] = v
		_set_param(tm, nm, v)

## straight onto Terrain3D's material RID: its own set_shader_param only takes uniforms its compiled shader reports,
## and those exist only once a renderer has compiled it (so the first sync, right after setup, would be dropped)
static func _set_param(tm: Object, nm: String, v) -> void:
	var rid: RID = tm.call("get_material_rid")
	if not rid.is_valid():
		return
	RenderingServer.material_set_param(rid, nm, (v as Texture).get_rid() if v is Texture else v)

static func _same(a, b) -> bool:
	if a is Object or b is Object:
		return a == b
	return a == b

func _process(dt: float) -> void:
	_t += dt
	if _t >= 0.25:
		_t = 0.0
		sync()

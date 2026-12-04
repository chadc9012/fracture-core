extends Node3D
## The region's ground as chunked level-of-detail terrain (owner, Dec 3: the terrain pipeline): the 257-vertex height grid is cut
## into 32-cell chunks; each is drawn at full detail near the camera and at half / quarter resolution further out, with a
## skirt under its edges so neighbouring detail levels never show a crack. Vertices keep the grid's own UVs and normals, so
## terrain3d.gdshader (cover lookup, baked normals, detail) works unchanged; the walking surface is still the 257 grid.
##   setup(heights, n, span, material)   then it follows the viewport camera by itself (LOD checks every 0.25 s)

const CHUNK := 32                 # cells a side
const STRIDES := [1, 2, 4]        # vertex stride per LOD: 32, 16, 8 cells a side
const NEAR := [110.0, 300.0]      # metres from the camera (to the chunk's nearest edge) where LOD 1 and LOD 2 begin
const SKIRT := 3.0

var heights := PackedFloat32Array()
var norms := PackedVector3Array()
var n := 0
var span := 0.0
var mat: Material
var chunks := []                  # {node, cx, cz, lod, meshes: [Mesh|null x 3], centre: Vector2}
var _t := 0.0

static func chunk_count(grid_n: int) -> int:
	return (grid_n - 1) / CHUNK

## LOD for a chunk whose nearest edge is `d` metres from the camera
static func lod_for(d: float) -> int:
	return 0 if d < NEAR[0] else (1 if d < NEAR[1] else 2)

static func compatible(grid_n: int) -> bool:
	return (grid_n - 1) % CHUNK == 0 and grid_n > CHUNK

func setup(h: PackedFloat32Array, grid_n: int, land_span: float, material: Material) -> void:
	heights = h
	n = grid_n
	span = land_span
	mat = material
	norms.resize(n * n)
	var step := span / (n - 1)
	for j in n:
		for i in n:
			var hl := heights[j * n + maxi(i - 1, 0)]
			var hr := heights[j * n + mini(i + 1, n - 1)]
			var hu := heights[maxi(j - 1, 0) * n + i]
			var hd := heights[mini(j + 1, n - 1) * n + i]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * step, hu - hd).normalized()
	var cn := chunk_count(n)
	for cz in cn:
		for cx in cn:
			var mi := MeshInstance3D.new()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			var x0 := -span / 2.0 + cx * CHUNK * step
			var z0 := -span / 2.0 + cz * CHUNK * step
			var c := {"node": mi, "cx": cx, "cz": cz, "lod": -1, "meshes": [null, null, null],
				"rect": Rect2(x0, z0, CHUNK * step, CHUNK * step)}
			chunks.append(c)
			_set_lod(c, 0)
	set_process(true)

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		update_lods(Vector2(cam.global_position.x, cam.global_position.z))

func update_lods(p: Vector2) -> void:
	for c in chunks:
		var r: Rect2 = c.rect
		var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
		_set_lod(c, lod_for(p.distance_to(q)))

func _set_lod(c: Dictionary, lod: int) -> void:
	if c.lod == lod:
		return
	c.lod = lod
	if c.meshes[lod] == null:
		c.meshes[lod] = build_chunk(c.cx, c.cz, STRIDES[lod])
	(c.node as MeshInstance3D).mesh = c.meshes[lod]

func build_chunk(cx: int, cz: int, stride: int) -> ArrayMesh:
	var step := span / (n - 1)
	var per := CHUNK / stride + 1
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in per:
		for i in per:
			var gi := cx * CHUNK + i * stride
			var gj := cz * CHUNK + j * stride
			verts.append(Vector3(-span / 2.0 + gi * step, heights[gj * n + gi], -span / 2.0 + gj * step))
			nrm.append(norms[gj * n + gi])
			uvs.append(Vector2(float(gi) / (n - 1), float(gj) / (n - 1)))
	for j in per - 1:
		for i in per - 1:
			var a := j * per + i
			idx.append_array([a, a + 1, a + per, a + 1, a + per + 1, a + per])
	# skirts: each edge vertex repeated SKIRT metres lower, a double-sided strip under the edge
	var edges := []
	for i in per - 1:
		edges.append([i, i + 1])                                              # north (j = 0)
		edges.append([(per - 1) * per + i, (per - 1) * per + i + 1])          # south
		edges.append([i * per, (i + 1) * per])                                # west
		edges.append([i * per + per - 1, (i + 1) * per + per - 1])            # east
	for e in edges:
		var base := verts.size()
		for k in 2:
			verts.append(verts[e[k]] - Vector3(0, SKIRT, 0))
			nrm.append(nrm[e[k]])
			uvs.append(uvs[e[k]])
		idx.append_array([e[0], e[1], base, e[1], base + 1, base])
		idx.append_array([e[0], base, e[1], e[1], base, base + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

func triangles() -> int:
	var t := 0
	for c in chunks:
		var m: ArrayMesh = c.node.mesh
		if m:
			t += m.surface_get_array_index_len(0) / 3
	return t

extends RefCounted
## The planet's cube-sphere (owner, Dec 3: the cube-sphere projection): a cube's six faces pushed onto the sphere with the
## spherified mapping, so triangles are an even size from the equator to the poles (a UV sphere crams its triangles into
## the poles). Normals are the positions. The texture is a Cubemap made from data/planet/veyra_cube.jpgb (tools/planet/bake_cubemap.py).

const CUBE_FILE := "res://data/planet/veyra_cube.jpgb"
const FACE := 1024

## the unit sphere for a point on the cube (spherified: x*sqrt(1 - y²/2 - z²/2 + y²z²/3) ...)
static func spherify(p: Vector3) -> Vector3:
	var x2 := p.x * p.x
	var y2 := p.y * p.y
	var z2 := p.z * p.z
	return Vector3(p.x * sqrt(1.0 - y2 * 0.5 - z2 * 0.5 + y2 * z2 / 3.0),
		p.y * sqrt(1.0 - z2 * 0.5 - x2 * 0.5 + z2 * x2 / 3.0),
		p.z * sqrt(1.0 - x2 * 0.5 - y2 * 0.5 + x2 * y2 / 3.0))

static func mesh(radius := 1.0, cells := 40) -> ArrayMesh:
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	# per face: an origin and the two axes spanning it, wound outwards
	var faces := [[Vector3(1, -1, -1), Vector3(0, 2, 0), Vector3(0, 0, 2)], [Vector3(-1, -1, -1), Vector3(0, 0, 2), Vector3(0, 2, 0)],
		[Vector3(-1, 1, -1), Vector3(0, 0, 2), Vector3(2, 0, 0)], [Vector3(-1, -1, -1), Vector3(2, 0, 0), Vector3(0, 0, 2)],
		[Vector3(-1, -1, 1), Vector3(2, 0, 0), Vector3(0, 2, 0)], [Vector3(-1, -1, -1), Vector3(0, 2, 0), Vector3(2, 0, 0)]]
	for f in faces:
		var base := verts.size()
		for j in cells + 1:
			for i in cells + 1:
				var p: Vector3 = f[0] + f[1] * (float(i) / cells) + f[2] * (float(j) / cells)
				var s := spherify(p)
				verts.append(s * radius)
				nrm.append(s)
		for j in cells:
			for i in cells:
				var a := base + j * (cells + 1) + i
				idx.append_array([a, a + 1, a + cells + 1, a + 1, a + cells + 2, a + cells + 1])
	# make every triangle face outwards (the face axes above are not all right-handed)
	for t in range(0, idx.size(), 3):
		var n := (verts[idx[t + 1]] - verts[idx[t]]).cross(verts[idx[t + 2]] - verts[idx[t]])
		if n.dot(verts[idx[t]]) > 0.0:
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func has_cube() -> bool:
	return FileAccess.file_exists(CUBE_FILE)

## the planet's Cubemap from the baked 3 x 2 face grid (+X -X +Y / -Y +Z -Z); null when the file is missing
static func cubemap() -> Cubemap:
	if not has_cube():
		return null
	var img := Image.new()
	if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(CUBE_FILE)) != OK:
		return null
	img.convert(Image.FORMAT_RGB8)
	var faces: Array[Image] = []
	for f in 6:
		var face := img.get_region(Rect2i((f % 3) * FACE, (f / 3) * FACE, FACE, FACE))
		face.generate_mipmaps()
		faces.append(face)
	var cm := Cubemap.new()
	cm.create_from_images(faces)
	return cm

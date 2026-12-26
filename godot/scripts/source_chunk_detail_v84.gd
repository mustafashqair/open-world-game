extends RefCounted
## V84 world-fields and per-tile road/rock/cliff geometry, isolated from the city baseline.
const Fields = preload("res://scripts/source_world_fields_v84.gd")
const ROADS := "res://data/source_world_roads_v68.raw.json"
const NATURE_ROCKS_SPEC := "res://data/nature_rocks.json"
const NATURE_ROCKS_BIN := "res://assets/nature_rocks.bin"
const SOURCE_COMMIT := "584c75e66a69210ffee878d0824b0cfee90d726a"
const ROCK_SHA256 := "f06288151fd0e5be94fea4a36ff911971e7318ea55d004af6ac326367e7788c5"
var fields = Fields.new()
var nature_rock_meshes: Array = []
var rock_geo_cache: ArrayMesh
var chunk_rock_material: StandardMaterial3D
var chunk_cliff_material: StandardMaterial3D
var road_material := ShaderMaterial.new()
var road_count := 0
## Source S.veg scatter density for chunk rocks (pump part-001.txt:268,270
## -> LIB.chunk -> scatter part-000.txt:657-661, N=floor(260*veg)). The
## production default 1.0 preserves the previous hardcoded
## rocks_for(..., 1.0) call in append_decor byte-for-byte; only the gated
## preset path in main.gd may change it. Already-built chunks keep their
## rocks until rebuilt (source rebuilds all chunks on veg change,
## part-001.txt:4394-4395; this slice does not force a live rebuild).
var vegetation_density := 1.0

func set_vegetation_density(value: float) -> float:
	vegetation_density = maxf(value, 0.0)
	return vegetation_density

func configure(city: Vector2) -> bool:
	if not FileAccess.file_exists(ROADS) or FileAccess.get_sha256(NATURE_ROCKS_BIN) != ROCK_SHA256:
		return false
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROADS))
	if not raw is Dictionary or raw.get("source_commit") != SOURCE_COMMIT:
		return false
	var roads: Array = raw.get("roads", [])
	var villages: Array = raw.get("generation", {}).get("non_city_villages", [])
	if roads.is_empty() or not _load_nature_rocks() or not fields.build() or not fields.build_mountains(roads, villages):
		return false
	var village_clips: Array = []
	for village: Dictionary in villages:
		village_clips.append_array([float(village.x), float(village.z), 61.0])
	fields.set_clips([city.x, city.y, 220.0], village_clips)
	var road_path := "res://assets/source_road_v84.webp"
	var tex: Texture2D
	if ResourceLoader.exists(road_path):
		tex = load(road_path) as Texture2D
	elif FileAccess.file_exists(road_path):
		var image := Image.load_from_file(road_path)
		if image != null and not image.is_empty():
			image.generate_mipmaps()
			tex = ImageTexture.create_from_image(image)
	if tex == null: return false
	road_material.shader = preload("res://scripts/source_road_reg_v84.gdshader")
	road_material.set_shader_parameter("road_texture", tex)
	road_count = roads.size()
	return true

func append_decor(body: StaticBody3D, cell: Vector2i, tile: Vector2, lo: Vector2, hi: Vector2, grid: PackedVector3Array, n: int, size: float) -> void:
	# V84 decor is generated in source-tile coordinates; account for a clipped world-edge tile.
	var offset := tile - lo
	var rd: Dictionary = fields.roads_for(cell.x, cell.y, size)
	var rp: PackedFloat32Array = rd.rp
	for k in range(0, rp.size(), 3):
		var x := rp[k] + offset.x
		var z := rp[k+2] + offset.y
		rp[k] = x
		rp[k+1] = ground_y(grid, n, (hi-lo), Vector2(x,z)) + 0.12
		rp[k+2] = z
	rd.rp = rp
	var road := _make_chunk_road_mesh(rd)
	if road != null:
		var node := MeshInstance3D.new()
		node.name = "ChunkRoads"
		node.mesh = road
		node.material_override = road_material
		body.add_child(node)
	var rk: PackedFloat32Array = fields.rocks_for(cell.x, cell.y, size, vegetation_density)
	rk = place_decor(rk, 5, offset, hi-lo, grid, n, tile)
	var rocks := _make_chunk_rock_multimesh(rk)
	if rocks != null:
		rocks.name = "ChunkRocks"
		body.add_child(rocks)
	if n >= 16:
		var cl: PackedFloat32Array = fields.cliffs_for(cell.x, cell.y, size)
		cl = place_decor(cl, 6, offset, hi-lo, grid, n, tile)
		var cliffs := _make_chunk_cliff_mesh(cl, n)
		if cliffs != null:
			var node := MeshInstance3D.new()
			node.name = "ChunkCliffs"
			node.mesh = cliffs
			node.material_override = _chunk_cliff_material()
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(node)

func place_decor(data: PackedFloat32Array, stride: int, offset: Vector2, span: Vector2, grid: PackedVector3Array, n: int, tile: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in range(0, data.size(), stride):
		var local := Vector2(data[k], data[k+2]) + offset
		if local.x < 0.0 or local.y < 0.0 or local.x >= span.x or local.y >= span.y:
			continue
		var source := tile + Vector2(data[k], data[k+2])
		var authored_offset := data[k+1] - float(fields.height(source.x, source.y))
		out.append_array(PackedFloat32Array([local.x, ground_y(grid, n, span, local) + authored_offset, local.y]))
		for j in range(3, stride): out.append(data[k+j])
	return out

static func ground_y(grid: PackedVector3Array, n: int, span: Vector2, p: Vector2) -> float:
	# Same diagonal and triangles as the visible and collision terrain.
	var g := (p/span*float(n)).clamp(Vector2.ZERO, Vector2.ONE*float(n))
	var i := mini(floori(g.x),n-1)
	var j := mini(floori(g.y),n-1)
	var u := g.x - i
	var v := g.y - j
	var a := j*(n+1)+i
	var b := grid[a+1].y
	var c := grid[a+n+1].y
	if u+v <= 1.0: return grid[a].y*(1.0-u-v)+b*u+c*v
	return b*(1.0-v)+grid[a+n+2].y*(u+v-1.0)+c*(1.0-u)

func _chunk_rock_material() -> StandardMaterial3D:

	if chunk_rock_material == null:
		chunk_rock_material = StandardMaterial3D.new()
		chunk_rock_material.albedo_color = Color8(119, 116, 108)
		chunk_rock_material.roughness = 1.0
		chunk_rock_material.vertex_color_use_as_albedo = true
	return chunk_rock_material

func _chunk_cliff_material() -> StandardMaterial3D:

	if chunk_cliff_material == null:
		chunk_cliff_material = StandardMaterial3D.new()
		chunk_cliff_material.vertex_color_use_as_albedo = true
		chunk_cliff_material.roughness = 0.92
		chunk_cliff_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return chunk_cliff_material

func _make_icosahedron_detail1() -> ArrayMesh:

	if rock_geo_cache != null:
		return rock_geo_cache
	var t: = (1.0 + sqrt(5.0)) / 2.0
	var raw: Array = [
		Vector3(-1.0, t, 0.0), Vector3(1.0, t, 0.0), Vector3(-1.0, - t, 0.0), Vector3(1.0, - t, 0.0),
		Vector3(0.0, -1.0, t), Vector3(0.0, 1.0, t), Vector3(0.0, -1.0, - t), Vector3(0.0, 1.0, - t),
		Vector3(t, 0.0, -1.0), Vector3(t, 0.0, 1.0), Vector3( - t, 0.0, -1.0), Vector3( - t, 0.0, 1.0)]
	var faces: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for i in raw.size():
		raw[i] = (raw[i] as Vector3).normalized()
	var verts: = PackedVector3Array()
	var norms: = PackedVector3Array()
	for f in faces:
		var a: Vector3 = raw[int(f[0])]
		var b: Vector3 = raw[int(f[1])]
		var c: Vector3 = raw[int(f[2])]
		var ab: Vector3 = ((a + b) * 0.5).normalized()
		var bc: Vector3 = ((b + c) * 0.5).normalized()
		var ca: Vector3 = ((c + a) * 0.5).normalized()
		for tri in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
			var p0: Vector3 = tri[0]
			var p1: Vector3 = tri[1]
			var p2: Vector3 = tri[2]
			var fn: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
			verts.append(p0)
			verts.append(p1)
			verts.append(p2)
			norms.append(fn)
			norms.append(fn)
			norms.append(fn)
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	rock_geo_cache = mesh
	return mesh

func _make_chunk_road_mesh(cd: Dictionary) -> ArrayMesh:

	var rp: PackedFloat32Array = cd["rp"]
	var ri: PackedInt32Array = cd["ri"]
	var rq: PackedFloat32Array = cd.get("rq", PackedFloat32Array())
	if rp.size() < 9 or ri.size() < 3 or rp.size() % 3 != 0 or ri.size() % 3 != 0:
		return null
	var count: = rp.size() / 3
	var verts: = PackedVector3Array()
	verts.resize(count)
	var norms: = PackedVector3Array()
	norms.resize(count)
	var uvs: = PackedVector2Array()
	uvs.resize(count)
	var has_rq: bool = rq.size() == rp.size() and rq.size() > 0
	var custom: = PackedFloat32Array()
	if has_rq:
		custom.resize(rp.size())
	for v in count:
		verts[v] = Vector3(rp[v * 3], rp[v * 3 + 1], rp[v * 3 + 2])
		norms[v] = Vector3.UP
		if has_rq:
			uvs[v] = Vector2(rq[v * 3], rq[v * 3 + 1])
			custom[v * 3] = rq[v * 3]
			custom[v * 3 + 1] = rq[v * 3 + 1]
			custom[v * 3 + 2] = rq[v * 3 + 2]
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if has_rq:

		arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_INDEX] = ri
	var mesh: = ArrayMesh.new()
	var surface_flags: int = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) if has_rq else 0
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, surface_flags)
	return mesh

func _make_chunk_rock_multimesh(rk: PackedFloat32Array) -> MultiMeshInstance3D:

	if rk.size() < 5 or rk.size() % 5 != 0:
		return null
	var count: = rk.size() / 5
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _make_icosahedron_detail1()
	mm.instance_count = count
	for i in count:
		var k: = i * 5
		var s: = rk[k + 3]
		var yaw: = rk[k + 4]
		var basis: = Basis(Vector3.UP, yaw).scaled(Vector3(s, s * 0.65, s))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(rk[k], rk[k + 1], rk[k + 2])))
		var gray: = 0.75 + fmod(yaw, 1.0) * 0.5
		mm.set_instance_color(i, Color(gray, gray, gray))
	var mmi: = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _chunk_rock_material()
	return mmi

func _load_nature_rocks() -> bool:

	if not nature_rock_meshes.is_empty():
		return true
	var spec: = JSON.parse_string(FileAccess.get_file_as_string(NATURE_ROCKS_SPEC)) as Dictionary
	if spec.is_empty() or not spec.has("rocks"):
		push_error("Nature rock manifest is missing.")
		return false
	var bin: PackedByteArray = FileAccess.get_file_as_bytes(NATURE_ROCKS_BIN)
	if bin.is_empty():
		push_error("Nature rock geometry bin is missing.")
		return false
	var spb: = StreamPeerBuffer.new()
	spb.data_array = bin
	for rock in spec["rocks"]:
		var lods: Array = []
		for lod in (rock as Dictionary)["lods"]:
			var o: = int(lod["o"])
			var n: = int(lod["n"])
			var m: = int(lod["m"])
			if o < 0 or n < 1 or m < 3 or o + n * 28 + m * 2 > bin.size():
				push_error("Nature rock LOD range is invalid.")
				return false
			var verts: = PackedVector3Array()
			verts.resize(n)
			spb.seek(o)
			for v in n:
				verts[v] = Vector3(spb.get_float(), spb.get_float(), spb.get_float())
			var norms: = PackedVector3Array()
			norms.resize(n)
			spb.seek(o + n * 12)
			for v in n:
				norms[v] = Vector3(spb.get_float(), spb.get_float(), spb.get_float())
			var colors: = PackedColorArray()
			colors.resize(n)
			var co: = o + n * 24
			for v in n:
				colors[v] = Color(bin[co + v * 4] / 255.0, bin[co + v * 4 + 1] / 255.0, bin[co + v * 4 + 2] / 255.0)
			var idx: = PackedInt32Array()
			idx.resize(m)
			var io: = o + n * 28
			for t in m:
				idx[t] = bin[io + t * 2] | (bin[io + t * 2 + 1] << 8)
			var arrays: = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = idx
			var mesh: = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			lods.append(mesh)
		nature_rock_meshes.append(lods)
	return not nature_rock_meshes.is_empty()

func _make_chunk_cliff_mesh(cl: PackedFloat32Array, res: int) -> ArrayMesh:

	if cl.size() < 6 or cl.size() % 6 != 0 or nature_rock_meshes.is_empty():
		return null
	var verts: = PackedVector3Array()
	var norms: = PackedVector3Array()
	var colors: = PackedColorArray()
	var idx: = PackedInt32Array()
	for e in range(0, cl.size(), 6):
		var type: = int(cl[e + 5])
		if type < 0 or type >= nature_rock_meshes.size():
			continue
		var lods: Array = nature_rock_meshes[type]
		var lod: = 0
		if res < 32:
			lod = mini(1, lods.size() - 1)
		var src: Array = (lods[lod] as ArrayMesh).surface_get_arrays(0)
		var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var sc: PackedColorArray = src[Mesh.ARRAY_COLOR]
		var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var lx: = cl[e]
		var ly: = cl[e + 1]
		var lz: = cl[e + 2]
		var s: = cl[e + 3]
		var yaw: = cl[e + 4]
		var cs: = cos(yaw)
		var snw: = sin(yaw)
		var base: = verts.size()
		for v in sv.size():
			var p: = sv[v]
			verts.append(Vector3(lx + (p.x * cs + p.z * snw) * s, ly + p.y * s, lz + ( - p.x * snw + p.z * cs) * s))
			var nrm: = sn[v]
			norms.append(Vector3(nrm.x * cs + nrm.z * snw, nrm.y, - nrm.x * snw + nrm.z * cs))
			colors.append(sc[v])
		for t in si:
			idx.append(base + int(t))
	if verts.is_empty():
		return null
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

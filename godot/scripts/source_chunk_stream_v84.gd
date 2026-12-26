extends Node3D
## V84's 128 m stream schedule, adapted to the unified game's V71 coordinate frame.
const SIZE := 128.0
const RADIUS := 3
const INTERVAL := 0.25
const BUDGET := 2
var source_origin: Vector2
var height_at: Callable
var details: RefCounted
var live: Dictionary = {}
var queue: Array[Dictionary] = []
var center := Vector2i.ZERO
# Batch 21 (#11 slice 4): adjustable tile radius; default RADIUS (3)
# preserves existing callers exactly until set_radius_tiles is called
# via the gated preset application in main.gd (source R=S.view,
# part-001.txt:273-274). Takes effect at the next reschedule.
var radius_tiles := RADIUS
var timer := 0.0
var material := StandardMaterial3D.new()

func set_radius_tiles(tiles: int) -> int:
	radius_tiles = maxi(0, tiles)
	return radius_tiles

func begin(local_player: Vector3, origin: Vector2, sampler: Callable, source_details: RefCounted = null) -> void:
	source_origin = origin
	height_at = sampler
	details = source_details
	material.albedo_color = Color("#77845d")
	material.roughness = 1.0
	reschedule(cell_at(local_player))
	pump(9) # Spawn tile and immediate neighbors before physics starts.

func cell_at(local_pos: Vector3) -> Vector2i:
	return Vector2i(floori((local_pos.x + source_origin.x) / SIZE), floori((local_pos.z + source_origin.y) / SIZE))

func tick(delta: float, local_pos: Vector3) -> void:
	timer += delta
	if timer < INTERVAL: return
	timer = fmod(timer, INTERVAL)
	var next := cell_at(local_pos)
	if next != center: reschedule(next)
	pump(BUDGET)

func reschedule(next: Vector2i) -> void:
	center = next
	for key: Vector2i in live.keys():
		if absi(key.x - next.x) > radius_tiles + 1 or absi(key.y - next.y) > radius_tiles + 1:
			remove_chunk(key)
	queue.clear()
	for dz in range(-radius_tiles, radius_tiles + 1):
		for dx in range(-radius_tiles, radius_tiles + 1):
			var d2 := dx * dx + dz * dz
			if d2 > radius_tiles * radius_tiles + radius_tiles: continue
			var cell := next + Vector2i(dx, dz)
			# Include clipped edge tiles to cover all source coordinates [-5000,5000].
			if cell.x < -40 or cell.x > 39 or cell.y < -40 or cell.y > 39: continue
			var ring := maxi(absi(dx), absi(dz))
			var resolution := 32 if ring <= 1 else (16 if ring == 2 else 8)
			if not live.has(cell) or int(live[cell].res) != resolution:
				queue.append({"cell":cell, "res":resolution, "d2":d2})
	queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.d2) < int(b.d2))

func remove_chunk(cell: Vector2i) -> void:
	var old: StaticBody3D = live[cell].body
	old.queue_free()
	live.erase(cell)

func pump(max_builds: int) -> void:
	for i in mini(max_builds, queue.size()):
		var entry: Dictionary = queue.pop_front()
		var cell: Vector2i = entry.cell
		if live.has(cell): remove_chunk(cell)
		live[cell] = {"res":entry.res, "body":build_chunk(cell, int(entry.res))}

func sampled_height(x: float, z: float) -> float:
	return float(height_at.call(x - source_origin.x, z - source_origin.y))

func edge_height(x: float, z: float, lo: Vector2, hi: Vector2, i: int, j: int, n: int) -> float:
	# Nested 32/16/8 grids share the same piecewise-linear border across LOD transitions.
	if (i == 0 or i == n) and (j == 0 or j == n): return sampled_height(x, z)
	if i == 0 or i == n:
		var a := lo.y + floorf((z - lo.y) * 8.0 / (hi.y - lo.y)) * (hi.y - lo.y) / 8.0
		var b := a + (hi.y - lo.y) / 8.0
		return lerpf(sampled_height(x, a), sampled_height(x, b), (z-a)/(b-a))
	if j == 0 or j == n:
		var a := lo.x + floorf((x - lo.x) * 8.0 / (hi.x - lo.x)) * (hi.x - lo.x) / 8.0
		var b := a + (hi.x - lo.x) / 8.0
		return lerpf(sampled_height(a, z), sampled_height(b, z), (x-a)/(b-a))
	return sampled_height(x, z)

func build_chunk(cell: Vector2i, n: int) -> StaticBody3D:
	var tile := Vector2(cell) * SIZE
	var lo := tile.max(Vector2(-5000, -5000))
	var hi := (tile + Vector2.ONE * SIZE).min(Vector2(5000, 5000))
	var grid := PackedVector3Array()
	var stride := n + 1
	grid.resize(stride * stride)
	for j in stride:
		for i in stride:
			var x := lerpf(lo.x, hi.x, float(i)/n)
			var z := lerpf(lo.y, hi.y, float(j)/n)
			grid[j * stride + i] = Vector3(x-lo.x, edge_height(x,z,lo,hi,i,j,n), z-lo.y)
	var mesh_tool := SurfaceTool.new()
	mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			var a := j * stride + i
			var c := a + stride
			for k: int in [a, a+1, c, a+1, c+1, c]: mesh_tool.add_vertex(grid[k])
	mesh_tool.index()
	mesh_tool.generate_normals()
	var mesh := mesh_tool.commit()
	var chunk := StaticBody3D.new()
	chunk.position = Vector3(lo.x-source_origin.x, 0, lo.y-source_origin.y)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	chunk.add_child(visual)
	var ground := CollisionShape3D.new()
	ground.shape = mesh.create_trimesh_shape()
	chunk.add_child(ground)
	if details != null: details.append_decor(chunk, cell, tile, lo, hi, grid, n, SIZE)
	add_child(chunk, true)
	return chunk

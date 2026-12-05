extends "res://scripts/source_world_height_v63.gd"

# Deterministic port of v50g3 part-000.txt:452-480 (buildRoads).
# This generates the nine actual base WORLD.roads from the pinned region/height
# source before village spur roads or mountain envelopes are added.
const SOURCE_ROADS_COMMIT := "584c75e66a69210ffee878d0824b0cfee90d726a"
const GRID_STEP_M := 100.0
const CITY_WALL_RADIUS_M := 210.0 # source CITY2 default: part-000.txt:683
const CITY_WALL_RADIUS_LEGACY_M := 150.0
const PALACE3D_NORTH_GATE_OFFSET_M := 245.0 # -ANX50.A.zN; part-000.txt:687
const ROUTE_SEGMENT_M := 25.0
const ROUTE_SIMPLIFY_STEP := 5

var _roads_gx := 0
var _roads_gz := 0
var _roads_passable := PackedInt32Array()

func generate_base_roads() -> Dictionary:
	if not is_ready():
		return {"ok": false, "error": "source terrain fields are not configured"}
	_roads_gx = roundi(2.0 * _half_width / GRID_STEP_M)
	_roads_gz = roundi(2.0 * _half_height / GRID_STEP_M)
	if _roads_gx < 2 or _roads_gz < 2:
		return {"ok": false, "error": "source map dimensions are invalid"}
	_roads_passable.resize(_roads_gx * _roads_gz)
	_roads_passable.fill(-1)
	var city := world_city_position()
	var gate_n := Vector2(city.x, city.y - PALACE3D_NORTH_GATE_OFFSET_M)
	var gate_s := Vector2(city.x, city.y + CITY_WALL_RADIUS_M)
	var gate_e := Vector2(city.x + CITY_WALL_RADIUS_M, city.y)
	var gate_w := Vector2(city.x - CITY_WALL_RADIUS_M, city.y)
	var acc_ice := _from_uv(0.546, 0.178)
	var acc_red := _from_uv(0.187, 0.362)
	var acc_black := _from_uv(0.325, 0.739)
	var acc_desert := _from_uv(0.785, 0.509)
	var acc_southnat := _from_uv(0.592, 0.739)
	var definitions: Array[Dictionary] = [
		{"name": "main-ice", "from": gate_n, "to": acc_ice},
		{"name": "main-red", "from": gate_w, "to": acc_red},
		{"name": "main-black", "from": gate_s, "to": acc_black},
		{"name": "main-desert", "from": gate_e, "to": acc_desert},
		{"name": "ice-red", "from": acc_ice, "to": acc_red},
		{"name": "red-black", "from": acc_red, "to": acc_black},
		{"name": "ice-desert", "from": acc_ice, "to": acc_desert},
		{"name": "desert-southnat", "from": acc_desert, "to": acc_southnat},
		{"name": "black-southnat", "from": acc_black, "to": acc_southnat},
	]
	var roads: Array[PackedFloat32Array] = []
	var report: Array[Dictionary] = []
	for definition in definitions:
		var from_point: Vector2 = definition["from"]
		var to_point: Vector2 = definition["to"]
		var start_cell := _snap(from_point)
		var end_cell := _snap(to_point)
		var path := _astar(start_cell, end_cell)
		if path.is_empty():
			report.append({"name": definition["name"], "ok": false, "km": 0.0})
			continue
		path[0] = from_point
		var simplified := _simplify(path, ROUTE_SIMPLIFY_STEP)
		var points := _catmull_rom(simplified, ROUTE_SEGMENT_M)
		var length_m := 0.0
		for i in range(2, points.size(), 2):
			length_m += Vector2(points[i] - points[i - 2], points[i + 1] - points[i - 1]).length()
		roads.append(points)
		report.append({"name": definition["name"], "ok": true, "km": snappedf(length_m / 1000.0, 0.1)})
	return {
		"ok": report.size() == 9 and roads.size() == 9,
		"source_commit": SOURCE_ROADS_COMMIT,
		"source_file": "v50g3/code/part-000.txt",
		"source_lines": "452-480; caller at 851",
		"city": city,
		"routes": report,
		"roads": roads,
	}

func _from_uv(u: float, v: float) -> Vector2:
	return Vector2((u * 2.0 - 1.0) * _half_width, (v * 2.0 - 1.0) * _half_height)

func _grid_x(i: int) -> float:
	return -_half_width + (float(i) + 0.5) * GRID_STEP_M

func _grid_z(j: int) -> float:
	return -_half_height + (float(j) + 0.5) * GRID_STEP_M

func _is_passable(cell_index: int) -> bool:
	if cell_index < 0 or cell_index >= _roads_passable.size():
		return false
	if _roads_passable[cell_index] < 0:
		var i := cell_index % _roads_gx
		var j := cell_index / _roads_gx
		var x := _grid_x(i)
		var z := _grid_z(j)
		var fields := query(x, z)
		var distance_to_coast := float(fields.get("coast_distance", -1.0e9))
		_roads_passable[cell_index] = 1 if distance_to_coast > 40.0 and height(x, z) > 0.4 else 0
	return _roads_passable[cell_index] == 1

func _snap(point: Vector2) -> Vector2i:
	var i := roundi((point.x + _half_width) / GRID_STEP_M - 0.5)
	var j := roundi((point.y + _half_height) / GRID_STEP_M - 0.5)
	for radius in 60:
		for dj in range(-radius, radius + 1):
			for di in range(-radius, radius + 1):
				if maxi(absi(di), absi(dj)) != radius:
					continue
				var a := i + di
				var b := j + dj
				if a >= 0 and b >= 0 and a < _roads_gx and b < _roads_gz and _is_passable(b * _roads_gx + a):
					return Vector2i(a, b)
	return Vector2i(i, j)

func _wiggle_cost(x: float, z: float) -> float:
	return 1.0 + 0.35 * (1.0 + _noise(x * 0.003 + 5.0, z * 0.003 - 3.0)) / 2.0

func _astar(start: Vector2i, target: Vector2i) -> Array[Vector2]:
	var count := _roads_gx * _roads_gz
	var costs := PackedFloat32Array()
	costs.resize(count)
	costs.fill(1.0e30)
	var parents := PackedInt32Array()
	parents.resize(count)
	parents.fill(-1)
	var heap: Array[Array] = []
	var start_index := start.y * _roads_gx + start.x
	var target_index := target.y * _roads_gx + target.x
	if start_index < 0 or target_index < 0 or start_index >= count or target_index >= count:
		return []
	costs[start_index] = 0.0
	_heap_push(heap, [0.0, start_index])
	while not heap.is_empty():
		var item := _heap_pop(heap)
		var cell_index := int(item[1])
		if cell_index == target_index:
			break
		var i := cell_index % _roads_gx
		var j := cell_index / _roads_gx
		for dj in range(-1, 2):
			for di in range(-1, 2):
				if di == 0 and dj == 0:
					continue
				var a := i + di
				var b := j + dj
				if a < 0 or b < 0 or a >= _roads_gx or b >= _roads_gz:
					continue
				var next_index := b * _roads_gx + a
				if not _is_passable(next_index):
					continue
				var diagonal_cost := 1.414 if di != 0 and dj != 0 else 1.0
				var next_cost := costs[cell_index] + diagonal_cost * _wiggle_cost(_grid_x(a), _grid_z(b))
				if next_cost < costs[next_index]:
					costs[next_index] = next_cost
					parents[next_index] = cell_index
					var heuristic := Vector2(float(a - target.x), float(b - target.y)).length()
					_heap_push(heap, [next_cost + heuristic, next_index])
	if parents[target_index] < 0 and target_index != start_index:
		return []
	var reverse_path: Array[Vector2] = []
	var cursor := target_index
	while cursor >= 0:
		reverse_path.append(Vector2(_grid_x(cursor % _roads_gx), _grid_z(cursor / _roads_gx)))
		if cursor == start_index:
			break
		cursor = parents[cursor]
	reverse_path.reverse()
	return reverse_path

func _heap_push(heap: Array[Array], item: Array) -> void:
	heap.append(item)
	var index := heap.size() - 1
	while index > 0:
		var parent := (index - 1) / 2
		if float(heap[parent][0]) <= float(heap[index][0]):
			break
		var temporary := heap[parent]
		heap[parent] = heap[index]
		heap[index] = temporary
		index = parent

func _heap_pop(heap: Array[Array]) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var index := 0
		while true:
			var left := 2 * index + 1
			var right := left + 1
			var smallest := index
			if left < heap.size() and float(heap[left][0]) < float(heap[smallest][0]):
				smallest = left
			if right < heap.size() and float(heap[right][0]) < float(heap[smallest][0]):
				smallest = right
			if smallest == index:
				break
			var temporary := heap[smallest]
			heap[smallest] = heap[index]
			heap[index] = temporary
			index = smallest
	return top

func _simplify(points: Array[Vector2], step: int) -> Array[Vector2]:
	var output: Array[Vector2] = [points[0]]
	for i in range(step, points.size() - 1, step):
		output.append(points[i])
	output.append(points[points.size() - 1])
	return output

func _catmull_rom(points: Array[Vector2], segment_length: float) -> PackedFloat32Array:
	var output := PackedFloat32Array()
	for i in range(points.size() - 1):
		var p0 := points[clampi(i - 1, 0, points.size() - 1)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[clampi(i + 2, 0, points.size() - 1)]
		var segments := maxi(2, ceili(p1.distance_to(p2) / segment_length))
		for k in segments:
			var t := float(k) / float(segments)
			var t2 := t * t
			var t3 := t2 * t
			var x := 0.5 * ((2.0 * p1.x) + (-p0.x + p2.x) * t + (2.0 * p0.x - 5.0 * p1.x + 4.0 * p2.x - p3.x) * t2 + (-p0.x + 3.0 * p1.x - 3.0 * p2.x + p3.x) * t3)
			var z := 0.5 * ((2.0 * p1.y) + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
			output.append(x)
			output.append(z)
	var final_point := points[points.size() - 1]
	output.append(final_point.x)
	output.append(final_point.y)
	return output

extends RefCounted

# Source dependency port from v50g3 part-001.txt: setupMountains() lines 667-686.
# Computes only road mask + chamfer clearance, accepting source-format WORLD.roads.
# It does not build roads, villages, the mountain envelope, or alter gameplay.
const SOURCE_COMMIT := "584c75e66a69210ffee878d0824b0cfee90d726a"
const ROAD_SAMPLE_SPACING_M := 15.0
const ROAD_MARK_RADIUS_M := 20.0

func build_road_clearance(roads: Array, half_width: float, half_height: float, cell: float = 20.0) -> Dictionary:
	if half_width <= 0.0 or half_height <= 0.0 or cell <= 0.0:
		return {}
	var n := roundi(2.0 * half_width / cell)
	if n < 2 or absf(float(n) * cell - 2.0 * half_width) > 0.001:
		return {}
	var nz := roundi(2.0 * half_height / cell)
	if nz != n or absf(float(nz) * cell - 2.0 * half_height) > 0.001:
		return {}
	var count := n * n
	if count > 4_000_000:
		return {}
	for path in roads:
		if not (path is Array or path is PackedFloat32Array or path is PackedFloat64Array):
			return {}
		if path.size() % 2 != 0:
			return {}
		for value in path:
			if not is_finite(float(value)):
				return {}
	var road_mask := PackedByteArray()
	road_mask.resize(count)
	road_mask.fill(0)
	for path in roads:
		for i in range(0, path.size() - 3, 2):
			var ax := float(path[i])
			var az := float(path[i + 1])
			var bx := float(path[i + 2])
			var bz := float(path[i + 3])
			var steps := maxi(1, ceili(Vector2(bx - ax, bz - az).length() / ROAD_SAMPLE_SPACING_M))
			for sample in range(steps + 1):
				var t := float(sample) / float(steps)
				_mark(road_mask, ax + (bx - ax) * t, az + (bz - az) * t, ROAD_MARK_RADIUS_M, half_width, half_height, cell, n)
	var distance := PackedFloat32Array()
	distance.resize(count)
	distance.fill(1.0e9)
	for i in count:
		if road_mask[i] != 0:
			distance[i] = 0.0
	for j in n:
		for i in n:
			var k := j * n + i
			var value := distance[k]
			if i > 0:
				value = minf(value, distance[k - 1] + 3.0)
			if j > 0:
				value = minf(value, distance[k - n] + 3.0)
				if i > 0:
					value = minf(value, distance[k - n - 1] + 4.0)
				if i < n - 1:
					value = minf(value, distance[k - n + 1] + 4.0)
			distance[k] = value
	for j in range(n - 1, -1, -1):
		for i in range(n - 1, -1, -1):
			var k := j * n + i
			var value := distance[k]
			if i < n - 1:
				value = minf(value, distance[k + 1] + 3.0)
			if j < n - 1:
				value = minf(value, distance[k + n] + 3.0)
				if i < n - 1:
					value = minf(value, distance[k + n + 1] + 4.0)
				if i > 0:
					value = minf(value, distance[k + n - 1] + 4.0)
			distance[k] = value
	for i in count:
		distance[i] = distance[i] / 3.0 * cell
	return {"source_commit": SOURCE_COMMIT, "n": n, "cell": cell, "half_width": half_width, "half_height": half_height, "road_mask": road_mask, "distance_m": distance}

func _mark(mask: PackedByteArray, x: float, z: float, radius: float, half_width: float, half_height: float, cell: float, n: int) -> void:
	var i0 := floori((x - radius + half_width) / cell)
	var i1 := floori((x + radius + half_width) / cell)
	var j0 := floori((z - radius + half_height) / cell)
	var j1 := floori((z + radius + half_height) / cell)
	for j in range(maxi(0, j0), mini(n - 1, j1) + 1):
		for i in range(maxi(0, i0), mini(n - 1, i1) + 1):
			mask[j * n + i] = 1

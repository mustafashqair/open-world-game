extends RefCounted

# Isolated port of v50g3 part-000.txt:427-450, 491-595.
# Provides source-derived region weights and signed coast distance only.
const SOURCE_COMMIT := "584c75e66a69210ffee878d0824b0cfee90d726a"
const GRID_SUPERSAMPLE := 2
const BLUR_SIGMA := 4.0
const BLUR_RADIUS := 10
const _U32_MASK := 0xffffffff
const _U32_MOD := 4294967296.0
const _F2 := 0.3660254037844386
const _G2 := 0.21132486540518713
const _GRADIENTS := [[1,1],[-1,1],[1,-1],[-1,-1],[1,0],[-1,0],[0,1],[0,-1]]

var _half_width := 0.0
var _half_height := 0.0
var _seed := 0
var _amp := 0.0
var _city_uv := Vector2.ZERO
var _nx := 0
var _nz := 0
var _cell_x := 0.0
var _cell_z := 0.0
var _channels := PackedFloat32Array()
var _signed_distance := PackedFloat32Array()
var _permutation := PackedInt32Array()
var _initialized := false

func configure_from_file(path: String = "res://data/source_world_regions_v62.json") -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return false
	return configure(parsed)

func configure(source: Dictionary) -> bool:
	_initialized = false
	_source_rows_cache.clear()
	if str(source.get("source_commit", "")) != SOURCE_COMMIT:
		return false
	var grid: Variant = source.get("region_grid", {})
	if not grid is Dictionary:
		return false
	var width := int(grid.get("w", 0))
	var height := int(grid.get("h", 0))
	var rows: Variant = grid.get("rows", [])
	if width < 2 or height < 2 or not rows is Array or rows.size() != height:
		return false
	for row in rows:
		if not row is String or row.length() != width:
			return false
		for i in width:
			if row.unicode_at(i) < 48 or row.unicode_at(i) > 53:
				return false
	_half_width = float(source.get("half_width", 0.0))
	_half_height = float(source.get("half_height", 0.0))
	_seed = int(source.get("seed", 0))
	_amp = float(source.get("flat_amp", 0.0))
	var uv: Variant = source.get("city_uv", [])
	if _half_width <= 0.0 or _half_height <= 0.0 or not uv is Array or uv.size() != 2:
		return false
	_city_uv = Vector2(float(uv[0]), float(uv[1]))
	_nx = width * GRID_SUPERSAMPLE
	_nz = height * GRID_SUPERSAMPLE
	_cell_x = 2.0 * _half_width / float(_nx)
	_cell_z = 2.0 * _half_height / float(_nz)
	if not _init_noise(_seed):
		return false
	_source_rows_cache = rows
	_build_fields(rows, width, height)
	_initialized = true
	return true

func is_ready() -> bool:
	return _initialized

func world_city_position() -> Vector2:
	return Vector2((_city_uv.x * 2.0 - 1.0) * _half_width, (_city_uv.y * 2.0 - 1.0) * _half_height)

# Returns source-order channels [sea, natural, desert, ice, red, black]
# and the signed coast distance (metres; land positive, sea negative).
func query(x: float, z: float) -> Dictionary:
	if not _initialized:
		return {}
	var warped_x := x + 150.0 * _noise(x * 0.002 + 11.0, z * 0.002)
	var warped_z := z + 150.0 * _noise(x * 0.002 - 5.0, z * 0.002 + 3.0)
	var fx := (warped_x + _half_width) / _cell_x - 0.5
	var fz := (warped_z + _half_height) / _cell_z - 0.5
	var raw := PackedFloat32Array()
	raw.resize(7)
	for channel in 6:
		raw[channel] = _bilinear_channel(channel, fx, fz)
	raw[6] = _bilinear_distance(fx, fz)
	var land_sum := raw[1] + raw[2] + raw[3] + raw[4] + raw[5] + 0.000001
	var weights: Array[float] = [raw[0], raw[1] / land_sum, raw[2] / land_sum, raw[3] / land_sum, raw[4] / land_sum, raw[5] / land_sum]
	return {"region_weights": weights, "coast_distance": raw[6]}

func _build_fields(rows: Array, width: int, height: int) -> void:
	var count := _nx * _nz
	_channels.resize(6 * count)
	_channels.fill(0.0)
	for j in _nz:
		var gz := (float(j) + 0.5) / float(GRID_SUPERSAMPLE) - 0.5
		var j0 := floori(gz)
		var tz := gz - float(j0)
		for i in _nx:
			var gx := (float(i) + 0.5) / float(GRID_SUPERSAMPLE) - 0.5
			var i0 := floori(gx)
			var tx := gx - float(i0)
			var k := j * _nx + i
			_add_cell(_cell_id(i0, j0, width, height), k, (1.0 - tx) * (1.0 - tz), count)
			_add_cell(_cell_id(i0 + 1, j0, width, height), k, tx * (1.0 - tz), count)
			_add_cell(_cell_id(i0, j0 + 1, width, height), k, (1.0 - tx) * tz, count)
			_add_cell(_cell_id(i0 + 1, j0 + 1, width, height), k, tx * tz, count)
	var kernel := PackedFloat32Array()
	kernel.resize(BLUR_RADIUS * 2 + 1)
	var kernel_sum := 0.0
	for q in range(-BLUR_RADIUS, BLUR_RADIUS + 1):
		var value := exp(-float(q * q) / (2.0 * BLUR_SIGMA * BLUR_SIGMA))
		kernel[q + BLUR_RADIUS] = value
		kernel_sum += value
	for i in kernel.size():
		kernel[i] /= kernel_sum
	for channel in 6:
		_blur_channel(channel * count, kernel, count)
	var sea := PackedByteArray()
	var land := PackedByteArray()
	sea.resize(count)
	land.resize(count)
	for i in count:
		var is_sea := _channels[i] >= 0.5
		sea[i] = 1 if is_sea else 0
		land[i] = 0 if is_sea else 1
	var sea_distance := _chamfer(sea)
	var land_distance := _chamfer(land)
	_signed_distance.resize(count)
	var mean_cell := (_cell_x + _cell_z) * 0.5
	for i in count:
		if land[i] != 0:
			_signed_distance[i] = maxf(0.0, float(sea_distance[i]) / 3.0 * mean_cell - 0.5 * mean_cell) + 40.0 * (0.5 - _channels[i])
		else:
			_signed_distance[i] = -(maxf(0.0, float(land_distance[i]) / 3.0 * mean_cell - 0.5 * mean_cell) + 40.0 * (_channels[i] - 0.5))
	for _pass in 2:
		var previous := _signed_distance.duplicate()
		for j in range(1, _nz - 1):
			for i in range(1, _nx - 1):
				var k := j * _nx + i
				_signed_distance[k] = (previous[k] * 4.0 + previous[k - 1] + previous[k + 1] + previous[k - _nx] + previous[k + _nx]) / 8.0

func _cell_id(i: int, j: int, width: int, height: int) -> int:
	var cj := clampi(j, 0, height - 1)
	var ci := clampi(i, 0, width - 1)
	return int(_source_rows_cache[cj].unicode_at(ci) - 48)

# Assigned only while constructing the fields; source row strings remain immutable.
var _source_rows_cache: Array = []

func _add_cell(channel: int, index: int, amount: float, count: int) -> void:
	_channels[channel * count + index] += amount

func _blur_channel(offset: int, kernel: PackedFloat32Array, count: int) -> void:
	var temp := PackedFloat32Array()
	temp.resize(count)
	for j in _nz:
		for i in _nx:
			var total := 0.0
			for q in range(-BLUR_RADIUS, BLUR_RADIUS + 1):
				var ci := clampi(i + q, 0, _nx - 1)
				total += _channels[offset + j * _nx + ci] * kernel[q + BLUR_RADIUS]
			temp[j * _nx + i] = total
	for j in _nz:
		for i in _nx:
			var total := 0.0
			for q in range(-BLUR_RADIUS, BLUR_RADIUS + 1):
				var cj := clampi(j + q, 0, _nz - 1)
				total += temp[cj * _nx + i] * kernel[q + BLUR_RADIUS]
			_channels[offset + j * _nx + i] = total

func _chamfer(source: PackedByteArray) -> PackedFloat32Array:
	var distance := PackedFloat32Array()
	distance.resize(source.size())
	distance.fill(1000000000.0)
	for i in source.size():
		if source[i] != 0:
			distance[i] = 0.0
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			var v := distance[k]
			if i > 0:
				v = minf(v, distance[k - 1] + 3.0)
			if j > 0:
				v = minf(v, distance[k - _nx] + 3.0)
				if i > 0:
					v = minf(v, distance[k - _nx - 1] + 4.0)
				if i < _nx - 1:
					v = minf(v, distance[k - _nx + 1] + 4.0)
			distance[k] = v
	for j in range(_nz - 1, -1, -1):
		for i in range(_nx - 1, -1, -1):
			var k := j * _nx + i
			var v := distance[k]
			if i < _nx - 1:
				v = minf(v, distance[k + 1] + 3.0)
			if j < _nz - 1:
				v = minf(v, distance[k + _nx] + 3.0)
				if i < _nx - 1:
					v = minf(v, distance[k + _nx + 1] + 4.0)
				if i > 0:
					v = minf(v, distance[k + _nx - 1] + 4.0)
			distance[k] = v
	return distance

func _bilinear_channel(channel: int, x: float, z: float) -> float:
	var fx := clampf(x, 0.0, float(_nx) - 1.001)
	var fz := clampf(z, 0.0, float(_nz) - 1.001)
	var i := floori(fx)
	var j := floori(fz)
	var tx := fx - float(i)
	var tz := fz - float(j)
	var k := channel * _nx * _nz + j * _nx + i
	var count := _nx * _nz
	return (_channels[k] * (1.0 - tx) + _channels[k + 1] * tx) * (1.0 - tz) + (_channels[k + _nx] * (1.0 - tx) + _channels[k + _nx + 1] * tx) * tz

func _bilinear_distance(x: float, z: float) -> float:
	var fx := clampf(x, 0.0, float(_nx) - 1.001)
	var fz := clampf(z, 0.0, float(_nz) - 1.001)
	var i := floori(fx)
	var j := floori(fz)
	var tx := fx - float(i)
	var tz := fz - float(j)
	var k := j * _nx + i
	return (_signed_distance[k] * (1.0 - tx) + _signed_distance[k + 1] * tx) * (1.0 - tz) + (_signed_distance[k + _nx] * (1.0 - tx) + _signed_distance[k + _nx + 1] * tx) * tz

func _init_noise(seed_value: int) -> bool:
	var permutation := PackedInt32Array()
	permutation.resize(256)
	for i in 256:
		permutation[i] = i
	var state := _to_i32(seed_value)
	for i in range(255, 0, -1):
		state = _to_i32(state + 0x6d2b79f5)
		var t := _imul(_to_i32(state ^ (_u32(state) >> 15)), 1 | state)
		t = _to_i32((t + _imul(_to_i32(t ^ (_u32(t) >> 7)), 61 | t)) ^ t)
		var random_value := float(_u32(t ^ (_u32(t) >> 14))) / _U32_MOD
		var j := int(floor(random_value * float(i + 1)))
		var swap := permutation[i]
		permutation[i] = permutation[j]
		permutation[j] = swap
	_permutation.resize(512)
	for i in 512:
		_permutation[i] = permutation[i & 255]
	return true

func _u32(value: int) -> int:
	return value & _U32_MASK

func _to_i32(value: int) -> int:
	var unsigned := _u32(value)
	return unsigned - 4294967296 if unsigned >= 2147483648 else unsigned

func _imul(a: int, b: int) -> int:
	var ua := _u32(a)
	var ub := _u32(b)
	var low := (ua & 0xffff) * (ub & 0xffff)
	var cross := ((ua >> 16) * (ub & 0xffff) + (ub >> 16) * (ua & 0xffff)) & 0xffff
	return _to_i32(low + (cross << 16))

func _noise(x: float, y: float) -> float:
	var skew := (x + y) * _F2
	var i := floori(x + skew)
	var j := floori(y + skew)
	var unskew := float(i + j) * _G2
	var x0 := x - (float(i) - unskew)
	var y0 := y - (float(j) - unskew)
	var i1 := 1 if x0 > y0 else 0
	var j1 := 1 - i1
	var x1 := x0 - float(i1) + _G2
	var y1 := y0 - float(j1) + _G2
	var x2 := x0 - 1.0 + 2.0 * _G2
	var y2 := y0 - 1.0 + 2.0 * _G2
	var ii := i & 255
	var jj := j & 255
	var value := 0.0
	var q := 0.5 - x0 * x0 - y0 * y0
	if q > 0.0:
		q *= q
		var g: Array = _GRADIENTS[_permutation[ii + _permutation[jj]] & 7]
		value += q * q * (float(g[0]) * x0 + float(g[1]) * y0)
	q = 0.5 - x1 * x1 - y1 * y1
	if q > 0.0:
		q *= q
		var g1: Array = _GRADIENTS[_permutation[ii + i1 + _permutation[jj + j1]] & 7]
		value += q * q * (float(g1[0]) * x1 + float(g1[1]) * y1)
	q = 0.5 - x2 * x2 - y2 * y2
	if q > 0.0:
		q *= q
		var g2: Array = _GRADIENTS[_permutation[ii + 1 + _permutation[jj + 1]] & 7]
		value += q * q * (float(g2[0]) * x2 + float(g2[1]) * y2)
	return 70.0 * value

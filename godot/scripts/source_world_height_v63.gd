extends "res://scripts/source_world_query_v62.gd"

# Isolated port of the source base-height branch in v50g3 part-000.txt:553-565.
# Requires the v62 region/coast field and seeded simplex permutation. This does not
# generate mountains, palace hills, roads/camps/solids, or alter gameplay terrain.
const HEIGHT_BASELINE_M := 3.0
const OCEAN_BASE_M := -3.0

# Source-compatible base elevation query, in metres. The optional no_hill argument
# is accepted for call-shape compatibility but has no effect: hill fields are absent.
func height(x: float, z: float, _no_hill: bool = false) -> float:
	if not _initialized:
		return HEIGHT_BASELINE_M
	# Reuse source query's exact coordinate warp, sampling its raw fields rather than
	# normalized regionW() output because source height() uses raw qry channels.
	var warped_x := x + 150.0 * _noise(x * 0.002 + 11.0, z * 0.002)
	var warped_z := z + 150.0 * _noise(x * 0.002 - 5.0, z * 0.002 + 3.0)
	var fx := (warped_x + _half_width) / _cell_x - 0.5
	var fz := (warped_z + _half_height) / _cell_z - 0.5
	var q := PackedFloat32Array()
	q.resize(6)
	for channel in 6:
		q[channel] = _bilinear_channel(channel, fx, fz)
	var coast_distance := _bilinear_distance(fx, fz)
	var land := q[1] + q[2] + q[3] + q[4] + q[5] + 0.000001
	var amplitude_factor := (q[1] + q[2] * 1.25 + q[3] * 0.5 + q[4] * 0.83 + q[5] * 0.67) / land
	var h := HEIGHT_BASELINE_M + _amp * amplitude_factor * (
		0.75 * _noise(x * 0.0066, z * 0.0066) +
		0.25 * _noise(x * 0.0182 + 40.0, z * 0.0182)
	)
	# Match the source's natural-region lakes and keep clear of the city center.
	if q[1] > 0.55 and coast_distance > 100.0:
		var city_distance := Vector2(x, z).distance_to(world_city_position())
		h -= 5.0 * _smooth_step(0.6, 0.7, _noise(x * 0.0025 + 31.0, z * 0.0025 - 17.0)) \
			* _smooth_step(0.55, 0.8, q[1]) \
			* _smooth_step(600.0, 800.0, city_distance) \
			* _smooth_step(100.0, 180.0, coast_distance)
	# The source adds mtnAmt() only when WD.mt exists. v62 has no WD.mt, so the
	# source-equivalent value here is zero; palace/hill geometry is likewise absent.
	if coast_distance >= 50.0:
		return h
	if coast_distance >= 0.0:
		return OCEAN_BASE_M + (h - OCEAN_BASE_M) * _smooth_step(0.0, 50.0, coast_distance)
	var ocean_depth := -coast_distance
	return OCEAN_BASE_M - 37.0 * _smooth_step(0.0, 600.0, ocean_depth) - 5.0 * _smooth_step(600.0, 1400.0, ocean_depth)

func _smooth_step(a: float, b: float, value: float) -> float:
	var t := clampf((value - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

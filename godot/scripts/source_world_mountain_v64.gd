extends "res://scripts/source_world_height_v63.gd"

# Isolated port of terrainLib().mtnAmt() from v50g3 part-000.txt:533-542.
# The caller must provide a source-format mountain envelope. This delta does not
# build the real world envelope or attach mountains to rendered/gameplay terrain.
const MOUNTAIN_SOURCE_COMMIT := "584c75e66a69210ffee878d0824b0cfee90d726a"

func mountain_amount(x: float, z: float, envelope: Dictionary) -> float:
	if not _initialized or str(envelope.get("source_commit", "")) != MOUNTAIN_SOURCE_COMMIT:
		return 0.0
	var n := int(envelope.get("n", 0))
	var cell := float(envelope.get("cell", 0.0))
	var half_width := float(envelope.get("half_width", 0.0))
	var half_height := float(envelope.get("half_height", 0.0))
	var values: Variant = envelope.get("E", [])
	if n < 2 or cell <= 0.0 or half_width <= 0.0 or half_height <= 0.0:
		return 0.0
	if not (values is Array or values is PackedFloat32Array) or values.size() != n * n:
		return 0.0
	var fx := (x + half_width) / cell - 0.5
	var fz := (z + half_height) / cell - 0.5
	if fx < 0.0 or fz < 0.0 or fx >= float(n - 1) or fz >= float(n - 1):
		return 0.0
	var i := floori(fx)
	var j := floori(fz)
	var tx := fx - float(i)
	var tz := fz - float(j)
	var k := j * n + i
	var e00 := float(values[k])
	var e10 := float(values[k + 1])
	var e01 := float(values[k + n])
	var e11 := float(values[k + n + 1])
	var e := (e00 * (1.0 - tx) + e10 * tx) * (1.0 - tz) + (e01 * (1.0 - tx) + e11 * tx) * tz
	if e < 0.05:
		return 0.0
	var r1 := 1.0 - absf(_noise(x * 0.0042 + 5.3, z * 0.0042 - 2.1))
	var r2 := 1.0 - absf(_noise(x * 0.011 - 7.7, z * 0.011 + 9.4))
	var valley := _smooth_step(0.62, 0.97, 1.0 - absf(_noise(x * 0.0018 + 17.2, z * 0.0018 - 3.9))) * minf(1.0, e / 25.0)
	var shape := 0.62 + 0.50 * r1 * r1 + 0.20 * r2 * r2
	var amount := e * shape * (1.0 - 0.40 * valley) + 2.2 * _noise(x * 0.03 + 3.0, z * 0.03 - 4.0) * minf(1.0, e / 30.0)
	return maxf(0.0, amount)

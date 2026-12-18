class_name NpcKeepout
extends RefCounted
## Stage 2 port of v50g3 NPCK (npc-keepout), part-000:768-841.
## Palace + garden + royal north annex keep-out zone for non-guard actors.
## Pure geometry; no scene nodes. Coordinates are Godot world XZ (city centre 0,0).

const E := {"x0": -56.0, "x1": 56.0, "z0": -232.0, "z1": -37.0}
const A_X := 68.0
const A_ZN := -245.0
const CITY_WR := 150.0
const MARGIN := {"side": 8.0, "south": 10.0, "north": 10.0, "gate": 15.0}
const GOAL_PAD := 6.0

var boxes: Array = []
var band: Array = []
var st := {"snaps": 0, "steers": 0, "goal_moved": 0, "repick": 0, "others": 0}

func _init() -> void:
	var zj := -sqrt(CITY_WR * CITY_WR - A_X * A_X)
	boxes = [
		[E["x0"] - MARGIN["side"], E["x1"] + MARGIN["side"], E["z0"] - MARGIN["north"], E["z1"] + MARGIN["south"]],
		[-A_X - MARGIN["side"], A_X + MARGIN["side"], A_ZN - MARGIN["north"], zj + MARGIN["side"]],
		[-20.0, 20.0, E["z1"], E["z1"] + MARGIN["gate"]],
	]
	band = [-25.0, 25.0, E["z1"], E["z1"] + 40.0]

func _sd_box(b: Array, x: float, z: float) -> float:
	var dx := maxf(b[0] - x, x - b[1])
	var dz := maxf(b[2] - z, z - b[3])
	if dx > 0.0 or dz > 0.0:
		return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()
	return maxf(dx, dz)

func sd(x: float, z: float) -> float:
	var d := 1e9
	for b in boxes:
		d = minf(d, _sd_box(b, x, z))
	return d

func inside(x: float, z: float, pad: float = 0.0) -> bool:
	return sd(x, z) < pad

func in_band(x: float, z: float) -> bool:
	return x > band[0] and x < band[1] and z > band[2] and z < band[3]

func bad_goal(x: float, z: float) -> bool:
	return in_band(x, z) or sd(x, z) < GOAL_PAD

func exit(x: float, z: float, pad: float = 0.0) -> Variant:
	if sd(x, z) >= pad:
		return null
	var best: Variant = null
	var bd := 1e9
	var stack: Array = [[x, z, 0]]
	while not stack.is_empty():
		var cur: Array = stack.pop_back()
		var px: float = cur[0]
		var pz: float = cur[1]
		var lvl: int = cur[2]
		if sd(px, pz) >= pad - 0.001:
			var q := Vector2(px - x, pz - z).length()
			if q < bd:
				bd = q
				best = [px, pz]
			continue
		if lvl > 1:
			continue
		for b in boxes:
			if _sd_box(b, px, pz) < pad:
				stack.append([b[0] - pad - 0.01, pz, lvl + 1])
				stack.append([b[1] + pad + 0.01, pz, lvl + 1])
				stack.append([px, b[2] - pad - 0.01, lvl + 1])
				stack.append([px, b[3] + pad + 0.01, lvl + 1])
	return best

func goal_out(p: Vector2) -> Variant:
	if not in_band(p.x, p.y):
		return null
	var cands := [Vector2(band[0] - 1.5, p.y), Vector2(band[1] + 1.5, p.y), Vector2(p.x, band[3] + 1.5)]
	var best: Variant = null
	var bd := 1e9
	for q in cands:
		var e = exit(q.x, q.y, GOAL_PAD)
		var r: Vector2 = Vector2(e[0], e[1]) if e != null else q
		if in_band(r.x, r.y):
			continue
		var d := r.distance_to(p)
		if d < bd:
			bd = d
			best = r
	if best != null:
		st["goal_moved"] = int(st["goal_moved"]) + 1
	return best

func out(p: Vector2, pad: float = 0.0) -> Variant:
	var e = exit(p.x, p.y, pad)
	if e == null:
		return null
	return Vector2(e[0], e[1])

## guard dict exemption mirrors source api.exempt (part-000:813).
func exempt(g: Dictionary) -> bool:
	return (bool(g.get("castle", false)) or bool(g.get("pal_r", false))
		or String(g.get("role", "")) in ["gate", "palace_gate"]
		or bool(g.get("angry", false)) or g.get("inv") != null
		or String(g.get("ai_state", "")) == "fight"
		or (g.get("last_seen") != null and float(g.get("search_t", 0.0)) > 0.0))

func keep(p: Vector2) -> Variant:
	var d := sd(p.x, p.y)
	if d >= 0.05 or d < -1.2:
		return null
	var e = exit(p.x, p.y, 0.05)
	if e == null:
		return null
	st["snaps"] = int(st["snaps"]) + 1
	return Vector2(e[0], e[1])

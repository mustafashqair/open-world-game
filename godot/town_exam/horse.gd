## Whistle horse. IDLE -> COMING (heard, reaction delay) -> MOVING (on ground) -> ARRIVED (~3 m).
## Never teleports: every step moves at most SPEED*dt horizontally; Y is snapped to terrain height.
extends RefCounted

enum S { IDLE, COMING, MOVING, ARRIVED, MOUNTED }
const SPEED := 9.0
const REACTION := 0.4
const STOP_DIST := 3.0
const MOUNT_DIST := 3.6
const BODY_R := 0.8
const HEAR_RANGE := 400.0
const STUCK_TIME := 4.0
const LOST_RANGE := 600.0

var state: int = S.IDLE
var pos: Vector3
var t: float = 0.0
var state_t: float = 0.0
var height_at: Callable
var obstacles: Array = [] # [Vector2 center, float radius]
var target_ref: Callable # returns Vector3 or null when target is gone
var transitions: Array = [] # [t, from, to, dist, reason]
var max_step_h: float = 0.0
var max_ground_err: float = 0.0
var _best_dist: float = INF
var _no_progress_t: float = 0.0
var _best_target: Vector2 = Vector2(INF, INF)
var _side: float = 1.0

func _init(start: Vector3, h: Callable) -> void:
	height_at = h
	pos = Vector3(start.x, h.call(start.x, start.z), start.z)

func on_command(cmd: StringName, _source: StringName) -> void:
	var tp = target_ref.call() if target_ref.is_valid() else null
	match cmd:
		&"whistle":
			if tp == null: return
			if state in [S.IDLE, S.ARRIVED] and _flat(pos).distance_to(_flat(tp)) <= HEAR_RANGE and _flat(pos).distance_to(_flat(tp)) > STOP_DIST + 0.5:
				_go(S.COMING, "whistle")
		&"cancel":
			if state in [S.COMING, S.MOVING]:
				_go(S.IDLE, "cancel")
		&"mount":
			if tp != null and state in [S.IDLE, S.ARRIVED] and _flat(pos).distance_to(_flat(tp)) <= MOUNT_DIST:
				_go(S.MOUNTED, "mount")

func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

func dist_to_target() -> float:
	var tp = target_ref.call() if target_ref.is_valid() else null
	return -1.0 if tp == null else _flat(pos).distance_to(_flat(tp))

func _go(s: int, reason: String) -> void:
	transitions.append([snappedf(t, 0.001), S.keys()[state], S.keys()[s], snappedf(dist_to_target(), 0.01), reason])
	state = s
	state_t = 0.0
	_best_dist = INF
	_best_target = Vector2(INF, INF)
	_no_progress_t = 0.0

func _blocked(p: Vector2) -> bool:
	for o in obstacles:
		if p.distance_to(o[0]) < float(o[1]) + BODY_R:
			return true
	return false

func step(dt: float) -> void:
	t += dt
	state_t += dt
	if state != S.COMING and state != S.MOVING:
		return
	var tp = target_ref.call() if target_ref.is_valid() else null
	if tp == null:
		_go(S.IDLE, "target_lost"); return
	var d: float = _flat(pos).distance_to(_flat(tp))
	if d > LOST_RANGE:
		_go(S.IDLE, "target_out_of_range"); return
	if state == S.COMING:
		if state_t >= REACTION: _go(S.MOVING, "start_moving")
		return
	if d <= STOP_DIST:
		_go(S.ARRIVED, "arrived"); return
	var dir: Vector2 = (_flat(tp) - _flat(pos)).normalized()
	var stride: float = minf(SPEED * dt, d - STOP_DIST)
	var cand: Vector2 = _flat(pos) + dir * stride
	if _blocked(cand):
		var found := false
		for k in range(1, 13):
			for sgn in [_side, -_side]:
				var dd: Vector2 = dir.rotated(deg_to_rad(15.0 * k) * sgn)
				var c2: Vector2 = _flat(pos) + dd * stride
				if not _blocked(c2):
					cand = c2; _side = sgn; found = true; break
			if found: break
		if not found:
			cand = _flat(pos)
	var prev := pos
	pos = Vector3(cand.x, height_at.call(cand.x, cand.y), cand.y)
	max_step_h = maxf(max_step_h, Vector2(prev.x, prev.z).distance_to(cand))
	max_ground_err = maxf(max_ground_err, absf(pos.y - float(height_at.call(pos.x, pos.z))))
	# Stuck detection: no new best distance for STUCK_TIME. The best distance is re-based whenever the
	# target has moved > 2 m since it was recorded, so a player who runs off is not mistaken for "stuck",
	# and circling/sliding along an enclosure (distance oscillates) still counts as no progress.
	var nd: float = _flat(pos).distance_to(_flat(tp))
	if _flat(tp).distance_to(_best_target) > 2.0:
		_best_target = _flat(tp); _best_dist = nd; _no_progress_t = 0.0
	elif nd < _best_dist - 0.05:
		_best_dist = nd; _no_progress_t = 0.0
	else:
		_no_progress_t += dt
		if _no_progress_t >= STUCK_TIME:
			_go(S.IDLE, "stuck_gave_up")

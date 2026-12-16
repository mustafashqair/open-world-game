## Guard: WATCH -> CHASE (in range + line of sight) -> SEARCH (LOS lost for LOSE_TIME) -> RETURN (walk) -> WATCH.
extends RefCounted

enum S { WATCH, CHASE, SEARCH, RETURN }
const SIGHT := 34.0		  # main.gd:94 GUARD_SIGHT
const WALK := 1.8			# main.gd:95 GUARD_PATROL_SPEED
const RUN := 4.5
const LOSE_TIME := 3.0
const SEARCH_TIME := 2.0
const LEASH := 60.0

var state: int = S.WATCH
var post: Vector3
var pos: Vector3
var obstacles: Array = []
var target_ref: Callable
var t: float = 0.0
var state_t: float = 0.0
var unseen_t: float = 0.0
var last_seen: Vector3
var transitions: Array = []
var max_step: float = 0.0

func _init(p: Vector3) -> void:
	post = p; pos = p; last_seen = p

func has_los(a: Vector3, b: Vector3) -> bool:
	var A := Vector2(a.x, a.z); var B := Vector2(b.x, b.z)
	for o in obstacles:
		var c: Vector2 = o[0]; var r: float = o[1]
		var ab := B - A
		var tt: float = clampf((c - A).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		if (A + ab * tt).distance_to(c) < r: return false
	return true

func _go(s: int, reason: String) -> void:
	transitions.append([snappedf(t, 0.001), S.keys()[state], S.keys()[s], reason])
	state = s; state_t = 0.0

func _move_to(p: Vector3, speed: float, dt: float) -> void:
	var to := p - pos; to.y = 0.0
	var stride: float = minf(speed * dt, to.length())
	if stride <= 0.0: return
	var prev := pos
	pos += to.normalized() * stride
	max_step = maxf(max_step, prev.distance_to(pos))

func step(dt: float) -> void:
	t += dt; state_t += dt
	var tp = target_ref.call() if target_ref.is_valid() else null
	var sees: bool = tp != null and pos.distance_to(tp) <= SIGHT and has_los(pos, tp)
	match state:
		S.WATCH:
			if sees: last_seen = tp; unseen_t = 0.0; _go(S.CHASE, "spotted")
		S.CHASE:
			if tp == null:
				_go(S.SEARCH, "target_gone"); return
			if sees:
				last_seen = tp; unseen_t = 0.0
			else:
				unseen_t += dt
			if unseen_t >= LOSE_TIME:
				_go(S.SEARCH, "los_lost"); return
			if pos.distance_to(post) > LEASH:
				_go(S.RETURN, "leash"); return
			_move_to(last_seen, RUN, dt)
		S.SEARCH:
			if sees: last_seen = tp; unseen_t = 0.0; _go(S.CHASE, "reacquired"); return
			if state_t >= SEARCH_TIME: _go(S.RETURN, "search_timeout")
		S.RETURN:
			if sees and pos.distance_to(post) < LEASH * 0.8: last_seen = tp; unseen_t = 0.0; _go(S.CHASE, "spotted"); return
			_move_to(post, WALK, dt)
			if pos.distance_to(post) < 0.05: _go(S.WATCH, "at_post")

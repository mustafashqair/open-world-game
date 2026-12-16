## Civilian schedule: WORK (walk to and stay at own work_pos) -> RETURN (walk home) -> IDLE.
extends RefCounted

enum S { WORK, RETURN, IDLE }
const SPEED := 1.4
const PERIOD := 120.0
const WORK_END := 60.0
const RETURN_END := 90.0

var state: int = S.IDLE
var pos: Vector3
var home: Vector3
var work_pos: Vector3
var forbidden: Array = [] # [Vector2 center, float radius]
var t: float = 0.0
var dest: Vector3
var transitions: Array = []
var max_step: float = 0.0
var valid := true

func _init(home_p: Vector3, work_p: Vector3, forbidden_zones: Array = []) -> void:
	home = home_p; work_pos = work_p; pos = home_p; dest = home_p; forbidden = forbidden_zones
	for z in forbidden:
		if Vector2(work_p.x, work_p.z).distance_to(z[0]) < float(z[1]):
			valid = false
			push_warning("villager work_pos inside forbidden zone: rejected")

func phase_for(time: float) -> int:
	var p: float = fmod(time, PERIOD)
	if p < WORK_END: return S.WORK
	if p < RETURN_END: return S.RETURN
	return S.IDLE

func step(dt: float) -> void:
	t += dt
	var ph := phase_for(t)
	if ph != state:
		transitions.append([snappedf(t, 0.001), S.keys()[state], S.keys()[ph]])
		state = ph
	dest = work_pos if state == S.WORK else home
	if not valid:
		dest = pos
	var to: Vector3 = dest - pos
	var stride: float = minf(SPEED * dt, to.length())
	if stride > 0.0:
		var prev := pos
		pos += to.normalized() * stride
		max_step = maxf(max_step, prev.distance_to(pos))

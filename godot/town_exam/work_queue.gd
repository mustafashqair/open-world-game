## VWORK budgeted queue. Hard caps: PER_STEP items per fixed step (=> PER_STEP*60 per sim second),
## MAX_QUEUE items total. Priority 0 (high) never age-dropped; 1 dropped after 3 s; 2 after 1 s.
## Fairness: within a priority, round-robin across sources.
extends RefCounted

const PER_STEP := 8
const MAX_QUEUE := 256
const MAX_AGE := [INF, 3.0, 1.0]

var queues: Array = [{}, {}, {}]   # priority -> {source: Array[[enqueue_t, payload]]}
var rr: Array = [[], [], []]		# round-robin order of sources per priority
var now: float = 0.0
var processed: Array = []
var dropped_age: int = 0
var dropped_overflow: int = 0
var max_seen: int = 0
var per_step_max: int = 0

func size() -> int:
	var n := 0
	for q in queues:
		for s in q.keys(): n += q[s].size()
	return n

func push(source: StringName, priority: int, payload) -> void:
	priority = clampi(priority, 0, 2)
	if not queues[priority].has(source):
		queues[priority][source] = []
		rr[priority].append(source)
	queues[priority][source].append([now, payload])
	while size() > MAX_QUEUE:
		_drop_one_lowest()
	max_seen = maxi(max_seen, size())

func _drop_one_lowest() -> void:
	for p in [2, 1, 0]:
		var oldest_s = null; var oldest_t := INF
		for s in queues[p].keys():
			if queues[p][s].size() > 0 and queues[p][s][0][0] < oldest_t:
				oldest_t = queues[p][s][0][0]; oldest_s = s
		if oldest_s != null:
			queues[p][oldest_s].pop_front(); dropped_overflow += 1; return

func step(dt: float) -> int:
	now += dt
	for p in [1, 2]:
		for s in queues[p].keys():
			while queues[p][s].size() > 0 and now - float(queues[p][s][0][0]) > MAX_AGE[p]:
				queues[p][s].pop_front(); dropped_age += 1
	var done := 0
	for p in [0, 1, 2]:
		var progressed := true
		while done < PER_STEP and progressed:
			progressed = false
			for i in rr[p].size():
				if done >= PER_STEP: break
				var s = rr[p][0]
				rr[p].push_back(rr[p].pop_front())
				if queues[p][s].size() > 0:
					var it = queues[p][s].pop_front()
					processed.append([p, s, it[1], now])
					done += 1; progressed = true
	per_step_max = maxi(per_step_max, done)
	return done

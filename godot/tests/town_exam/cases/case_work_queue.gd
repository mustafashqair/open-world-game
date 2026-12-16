extends RefCounted
const Q := preload("res://town_exam/work_queue.gd")
const T := preload("res://tests/town_exam/t.gd")
const DT := 1.0 / 60.0

func run() -> int:
	var t := T.new("work_queue")
	var q := Q.new()
	for i in 120: q.push(&"terrain", 1, i)
	var steps := 0
	while q.size() > 0:
		q.step(DT); steps += 1
	t.ok(steps == 15 and q.per_step_max == 8 and q.dropped_age == 0, "batch_120_in_15_steps", "steps=%d sim_time=%.3fs per_step_max=%d" % [steps, steps * DT, q.per_step_max])
	# fairness: two sources, same priority, interleaved
	var q2 := Q.new()
	for i in 40: q2.push(&"a", 1, i)
	for i in 40: q2.push(&"b", 1, i)
	q2.step(DT)
	var srcs := []
	for it in q2.processed: srcs.append(it[1])
	t.ok(srcs.count(&"a") == 4 and srcs.count(&"b") == 4, "round_robin_fair", str(srcs))
	# priority: high first
	var q3 := Q.new()
	for i in 20: q3.push(&"low", 2, i)
	for i in 3: q3.push(&"hi", 0, i)
	q3.step(DT)
	t.ok(q3.processed[0][1] == &"hi" and q3.processed[2][1] == &"hi", "priority_first", str(q3.processed.slice(0, 4)))
	# overload: 30 items/step inflow for 10 s (1800/s vs 480/s capacity)
	var q4 := Q.new()
	for s in 600:
		for i in 30: q4.push(StringName("s%d" % (i % 3)), 1 + (i % 2), i)
		q4.step(DT)
	t.ok(q4.max_seen <= Q.MAX_QUEUE and q4.per_step_max <= Q.PER_STEP, "bounded_under_overload", "max_queue=%d per_step_max=%d dropped_age=%d dropped_overflow=%d" % [q4.max_seen, q4.per_step_max, q4.dropped_age, q4.dropped_overflow])
	# high priority never age-dropped
	var q5 := Q.new()
	for i in 50: q5.push(&"x", 0, i)
	var n := 0
	while q5.size() > 0: q5.step(DT); n += 1
	t.ok(q5.processed.size() == 50 and q5.dropped_age == 0, "high_priority_kept", "processed=%d" % q5.processed.size())
	return t.done()

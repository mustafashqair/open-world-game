extends RefCounted
const Vill := preload("res://town_exam/villager.gd")
const Guard := preload("res://town_exam/guard.gd")
const T := preload("res://tests/town_exam/t.gd")
const DT := 1.0 / 60.0

func run() -> int:
	var t := T.new("npc")
	var v := Vill.new(Vector3(0, 0, 0), Vector3(30, 0, 10), [[Vector2(-50, 0), 5.0]])
	var dest_bad := 0
	for i in 60 * 239:
		v.step(DT)
		if v.state == Vill.S.WORK and v.dest != v.work_pos: dest_bad += 1
	var seq := []
	for tr in v.transitions: seq.append(tr[2])
	print("  villager transitions=%s" % [v.transitions])
	t.ok(dest_bad == 0, "villager_work_dest_is_work_pos", "bad_steps=%d" % dest_bad)
	t.ok(seq == ["WORK", "RETURN", "IDLE", "WORK", "RETURN", "IDLE"], "villager_schedule_2_cycles", str(seq))
	t.ok(v.max_step <= Vill.SPEED * DT + 1e-5, "villager_no_teleport", "max_step=%.5f limit=%.5f" % [v.max_step, Vill.SPEED * DT])
	t.ok(v.pos.distance_to(v.home) < 0.01, "villager_home_when_idle", "dist=%.4f" % v.pos.distance_to(v.home))
	print("EXPECT_WARN villager work_pos inside forbidden zone")
	var vb := Vill.new(Vector3.ZERO, Vector3(-50, 0, 1), [[Vector2(-50, 0), 5.0]])
	t.ok(not vb.valid, "villager_rejects_forbidden_work_pos", "valid=%s" % vb.valid)

	# guard
	var g := Guard.new(Vector3(0, 0, 0))
	g.obstacles = [[Vector2(20, 14), 10.0]]
	var target = [Vector3(20, 0, 0)]
	g.target_ref = func(): return target[0]
	var chase_t := -1.0; var lost_t := -1.0
	var hidden_at := -1.0
	for i in 60 * 90:
		if i == 60 * 4:
			target[0] = Vector3(20, 0, 28); hidden_at = g.t   # behind the rock
		g.step(DT)
		if g.state == Guard.S.CHASE and chase_t < 0: chase_t = g.t
	print("  guard transitions=%s" % [g.transitions])
	var seq2 := []
	for tr in g.transitions: seq2.append(tr[2])
	t.ok(seq2.size() >= 4 and seq2.slice(0, 4) == ["CHASE", "SEARCH", "RETURN", "WATCH"], "guard_cycle", str(seq2))
	t.ok(g.max_step <= Guard.RUN * DT + 1e-5, "guard_no_teleport", "max_step=%.5f limit=%.5f" % [g.max_step, Guard.RUN * DT])
	t.ok(g.pos.distance_to(g.post) < 0.06 and g.state == Guard.S.WATCH, "guard_back_at_post", "dist=%.3f" % g.pos.distance_to(g.post))
	var ret_steps_ok := true
	# the return leg must be walking speed: check via transitions timing vs distance is indirect; do a direct run
	var g2 := Guard.new(Vector3.ZERO); g2.state = Guard.S.RETURN; g2.pos = Vector3(30, 0, 0); g2.target_ref = func(): return null
	var steps := 0
	while g2.state == Guard.S.RETURN and steps < 60 * 60:
		g2.step(DT); steps += 1
	var exp_steps := int(ceil(30.0 / (Guard.WALK * DT)))
	t.ok(absi(steps - exp_steps) <= 1 and g2.max_step <= Guard.WALK * DT + 1e-6, "guard_returns_walking", "steps=%d expected~%d max_step=%.5f" % [steps, exp_steps, g2.max_step])
	# anti-eternal-chase: target removed entirely
	var g3 := Guard.new(Vector3.ZERO); var tg = [Vector3(10, 0, 0)]; g3.target_ref = func(): return tg[0]
	for i in 60: g3.step(DT)
	tg[0] = null
	var chase_after := 0
	for i in 60 * 30:
		g3.step(DT)
		if g3.state == Guard.S.CHASE: chase_after += 1
	t.ok(chase_after == 0 and g3.state == Guard.S.WATCH, "guard_no_eternal_chase_target_gone", "chase_steps_after_gone=%d final=%s" % [chase_after, Guard.S.keys()[g3.state]])
	# target visible-in-range but LOS blocked from start: never chases
	var g4 := Guard.new(Vector3.ZERO); g4.obstacles = [[Vector2(10, 0), 3.0]]; g4.target_ref = func(): return Vector3(20, 0, 0)
	for i in 600: g4.step(DT)
	t.ok(g4.state == Guard.S.WATCH, "guard_needs_los", Guard.S.keys()[g4.state])
	return t.done()

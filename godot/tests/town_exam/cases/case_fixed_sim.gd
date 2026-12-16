extends RefCounted
const Sim := preload("res://town_exam/fixed_sim.gd")
const T := preload("res://tests/town_exam/t.gd")

class World:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var rng := RandomNumberGenerator.new()
	var inputs: PackedVector2Array
	func _init(seed_v: int, inp: PackedVector2Array) -> void:
		rng.seed = seed_v; inputs = inp
	func step(dt: float, i: int) -> void:
		var a: Vector2 = inputs[i % inputs.size()] * 6.0 + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		vel = (vel + a * dt) * 0.98
		pos += vel * dt

func _inputs() -> PackedVector2Array:
	var r := RandomNumberGenerator.new(); r.seed = 7
	var a := PackedVector2Array()
	for i in 97: a.append(Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)))
	return a

func _run(seed_v: int, frame_rng_seed: int, steps: int, lo: float, hi: float) -> Array:
	var wd := World.new(seed_v, _inputs())
	var s := Sim.new(wd.step, 5)
	var fr := RandomNumberGenerator.new(); fr.seed = frame_rng_seed
	var frames := 0
	while s.steps_total < steps:
		var dt := fr.randf_range(lo, hi) if lo != hi else lo
		# never overshoot the step budget, so both runs stop on the same step count
		s.max_steps_per_frame = mini(5, steps - s.steps_total)
		s.advance(dt); frames += 1
	return [wd.pos, s.steps_total, s.dropped_time, frames]

func run() -> int:
	var t := T.new("fixed_sim")
	var a := _run(42, 1, 1200, 1.0 / 60.0, 1.0 / 60.0)
	var b := _run(42, 2, 1200, 0.004, 0.06)   # 16..250 fps irregular, <=4 steps/frame, no drop
	var c := _run(43, 1, 1200, 1.0 / 60.0, 1.0 / 60.0)
	var diff: float = (a[0] as Vector2).distance_to(b[0])
	t.ok(a[1] == 1200 and b[1] == 1200, "same_step_count", "a=%d b=%d frames_a=%d frames_b=%d" % [a[1], b[1], a[3], b[3]])
	t.ok(diff <= 1e-9, "determinism_same_seed_diff_fps", "pos_a=%s pos_b=%s diff=%.12f tol=1e-9" % [a[0], b[0], diff])
	t.ok((a[0] as Vector2).distance_to(c[0]) > 1e-3, "different_seed_differs", "diff=%.4f" % (a[0] as Vector2).distance_to(c[0]))
	# spiral of death: 2 s hitch
	var cnt := [0]
	var s := Sim.new(func(_d, _i): cnt[0] += 1, 5)
	var n := s.advance(2.0)
	t.ok(n == 5 and s.accumulator < Sim.STEP, "hitch_capped", "steps=%d acc=%.5f dropped=%.4f clamps=%d" % [n, s.accumulator, s.dropped_time, s.clamp_events])
	# sustained overload: 300 frames of 0.2 s (5 fps); accumulator must stay bounded
	var mx := 0.0
	for i in 300:
		s.advance(0.2); mx = maxf(mx, s.accumulator)
	t.ok(mx < Sim.STEP and s.steps_total == 5 + 300 * 5, "overload_bounded", "max_acc=%.5f steps=%d dropped=%.3f s" % [mx, s.steps_total, s.dropped_time])
	# background resume: one 30 s frame
	var before := s.steps_total
	s.advance(30.0)
	t.ok(s.steps_total - before == 5, "background_resume", "steps_run=%d dropped_total=%.3f" % [s.steps_total - before, s.dropped_time])
	# bad dt
	s.advance(-1.0); s.advance(NAN)
	t.ok(s.accumulator >= 0.0 and s.accumulator < Sim.STEP, "bad_dt_ignored", "acc=%.5f" % s.accumulator)
	return t.done()

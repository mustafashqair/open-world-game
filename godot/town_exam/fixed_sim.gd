## Fixed 60 Hz simulation step, decoupled from render FPS.
## Policy when a frame needs more than MAX_STEPS_PER_FRAME steps:
##  - run MAX_STEPS_PER_FRAME steps, then DROP all remaining whole steps
##	(simulation time falls behind wall time by `dropped_time`; logged, never replayed);
##  - keep only the sub-step remainder (< STEP) for render interpolation.
##  - the accumulator is therefore always < STEP after advance(): it can never grow unbounded.
extends RefCounted

const STEP := 1.0 / 60.0
const MAX_FRAME_DT := 0.25 # a single frame_dt above this is clamped first (pause / breakpoint / background)

var max_steps_per_frame: int = 5
var accumulator: float = 0.0
var steps_total: int = 0
var dropped_time: float = 0.0
var clamp_events: int = 0
var step_fn: Callable

func _init(fn: Callable = Callable(), max_steps: int = 5) -> void:
	step_fn = fn
	max_steps_per_frame = max_steps

func sim_time() -> float:
	return float(steps_total) * STEP

func advance(frame_dt: float) -> int:
	if is_nan(frame_dt) or frame_dt < 0.0:
		frame_dt = 0.0
	if frame_dt > MAX_FRAME_DT:
		dropped_time += frame_dt - MAX_FRAME_DT
		clamp_events += 1
		frame_dt = MAX_FRAME_DT
	accumulator += frame_dt
	var n := 0
	while accumulator >= STEP and n < max_steps_per_frame:
		if step_fn.is_valid():
			step_fn.call(STEP, steps_total)
		accumulator -= STEP
		steps_total += 1
		n += 1
	if accumulator >= STEP:
		var excess: float = floorf(accumulator / STEP) * STEP
		dropped_time += excess
		accumulator -= excess
		clamp_events += 1
	return n

func alpha() -> float:
	return accumulator / STEP

## 15-minute day cycle behind a kill switch (default OFF).
## OFF: sun values are exactly the legacy constants and the EXR loader is never called.
## ON: day_fraction = start + sim_time / PERIOD (sim time only, never wall clock).
extends RefCounted

const PERIOD := 900.0
const LEGACY_SUN_ENERGY := 1.15
const LEGACY_SUN_PITCH_DEG := -52.0
const EXR_PATHS := ["res://assets/sky/transmittance.exr", "res://assets/sky/irradiance.exr"]

var enabled := false
var start_fraction := 0.30
var exr_loader: Callable   # injected; real game would pass ResourceLoader.load
var exr_loads: int = 0
var _luts: Array = []

func _init(on: bool = false, loader: Callable = Callable()) -> void:
	enabled = on
	exr_loader = loader
	if enabled:
		_load_luts()

func _load_luts() -> void:
	for p in EXR_PATHS:
		exr_loads += 1
		if exr_loader.is_valid(): _luts.append(exr_loader.call(p))

func day_fraction(sim_time: float) -> float:
	if not enabled: return start_fraction
	return fposmod(start_fraction + sim_time / PERIOD, 1.0)

func sun_pitch_deg(sim_time: float) -> float:
	if not enabled: return LEGACY_SUN_PITCH_DEG
	return -75.0 * _elevation(sim_time)

func sun_energy(sim_time: float) -> float:
	if not enabled: return LEGACY_SUN_ENERGY
	var elev := _elevation(sim_time)
	return LEGACY_SUN_ENERGY * clampf(0.08 + 0.92 * smoothstep(-0.15, 0.35, elev), 0.0, 1.0)

## Sun elevation in [-1, 1]: 0 at sunrise (fraction 0.25) and sunset (0.75), 1 at noon (0.5), -1 at midnight (0.0).
func _elevation(sim_time: float) -> float:
	return sin((day_fraction(sim_time) - 0.25) * TAU)

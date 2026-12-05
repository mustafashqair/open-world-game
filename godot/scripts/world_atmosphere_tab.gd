class_name WorldAtmosphereTab
extends Node
## Opt-in Day/Night Cycle & Bruneton EXR Atmosphere controller for «العالم المفتوح».
## Grounded in tab/v50g3 (ENV 15-minute cycle, sun vector, cNH/cNZ/cDH/cDZ/cDu sky palette,
## REGTINT biome tints, RN Arabic region names, and v41/atmo/*.exr Bruneton LUTs).
##
## Mobile / gl_compatibility design (Galaxy A14):
## - Only the two compact 2D LUTs (`transmittance.exr` 256x64 = 28 KB, `irradiance.exr` 64x16 = 2.2 KB)
##   are sampled at runtime (~40 KB total memory, negligible CPU cost, zero GLES3 4D-volume shader overhead).
## - The three 4D-packed scattering volumes (`scattering.exr`, `single_mie_scattering.exr`,
##   `higher_order_scattering.exr`, each 256x4096 RGBA16F ~= 24 MB uncompressed VRAM combined)
##   are imported & verified under `res://assets/sky/` for completeness, but intentionally left
##   unbound at runtime on `gl_compatibility` to protect Galaxy A14's 4 GB RAM budget.

const DAY_DURATION_SEC := 900.0 # Exact tab/v50g3: 15-minute full day
const HOURS_PER_SEC := 24.0 / DAY_DURATION_SEC

const EXR_TRANSMITTANCE_PATH := "res://assets/sky/transmittance.exr"
const EXR_IRRADIANCE_PATH := "res://assets/sky/irradiance.exr"

const ACTIVE_EXR_PATHS := [
	EXR_TRANSMITTANCE_PATH,
	EXR_IRRADIANCE_PATH,
]

# Exact tab/v50g3 sky palette constants (part-000).
const C_NH := Color(0x0b1426ff) # Night horizon
const C_NZ := Color(0x02050fff) # Night zenith
const C_DH := Color(0xbcd6eeff) # Day horizon
const C_DZ := Color(0x2f78d8ff) # Day zenith
const C_DU := Color(0xf0905aff) # Dawn / dusk warm glow
const C_MOON := Color(0.68, 0.78, 0.96, 1.0)

# Exact tab/v50g3 region tint multipliers (part-000 REGTINT).
const REGTINT := [
	Vector3(1.00, 1.00, 1.00), # 0: water
	Vector3(1.00, 1.00, 1.00), # 1: natural/temperate
	Vector3(1.08, 0.94, 0.78), # 2: desert
	Vector3(0.84, 0.94, 1.10), # 3: ice
	Vector3(1.12, 0.74, 0.68), # 4: red/volcanic
	Vector3(0.78, 0.78, 0.85), # 5: dark/obsidian
]

# Exact tab/v50g3 Arabic biome names (part-000 RN).
const REGION_NAMES_AR := [
	"مياه",
	"المنطقة الطبيعية",
	"المنطقة الصحراوية",
	"المنطقة الجليدية",
	"المنطقة الحمراء",
	"المنطقة السوداء",
]

# Exact tab/v50g3 landmark coordinates (source space X, Z) & radii in meters.
const LANDMARKS_AR := [
	{"name": "القصر", "pos": Vector2(28.0, -769.0), "radius": 95.0},
	{"name": "السوق", "pos": Vector2(58.0, -632.0), "radius": 52.0},
	{"name": "المدينة", "pos": Vector2(28.0, -607.0), "radius": 185.0},
	{"name": "قرية تل الأمل", "pos": Vector2(-706.6, 160.0), "radius": 120.0},
	{"name": "الغابة", "pos": Vector2(288.0, -467.0), "radius": 160.0},
]

var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _use_day_cycle: bool = false
var _use_sky_exr: bool = false

var _transmittance_img: Image
var _irradiance_img: Image
var _exr_luts_loaded: bool = false
var _sky_material: ProceduralSkyMaterial
var _sky_resource: Sky

# Baseline snapshot for lossless restore when switches are turned off.
var _has_snapshot: bool = false
var _orig_bg_mode: Environment.BGMode = Environment.BG_COLOR
var _orig_bg_color: Color = Color("#91a8b8")
var _orig_sky: Sky = null
var _orig_ambient_source: Environment.AmbientSource = Environment.AMBIENT_SOURCE_COLOR
var _orig_ambient_color: Color = Color("#e5e1d4")
var _orig_ambient_energy: float = 0.70
var _orig_fog_enabled: bool = false
var _orig_fog_color: Color = Color(0.5, 0.6, 0.7, 1.0)
var _orig_fog_density: float = 0.01
var _orig_sun_rot_deg: Vector3 = Vector3(-54.0, -32.0, 0.0)
var _orig_sun_color: Color = Color.WHITE
var _orig_sun_energy: float = 1.25


func attach(
	world_env: WorldEnvironment,
	sun_light: DirectionalLight3D,
	use_day_cycle: bool,
	use_sky_exr: bool
) -> bool:
	_world_env = world_env
	_sun_light = sun_light
	_use_day_cycle = use_day_cycle
	_use_sky_exr = use_sky_exr

	if _world_env == null or _world_env.environment == null or _sun_light == null:
		return false

	if not _has_snapshot:
		_capture_baseline_snapshot()

	if _use_sky_exr:
		_load_exr_luts()
		_ensure_procedural_sky()

	return true


func _capture_baseline_snapshot() -> void:
	var env := _world_env.environment
	_orig_bg_mode = env.background_mode
	_orig_bg_color = env.background_color
	_orig_sky = env.sky
	_orig_ambient_source = env.ambient_light_source
	_orig_ambient_color = env.ambient_light_color
	_orig_ambient_energy = env.ambient_light_energy
	_orig_fog_enabled = env.fog_enabled
	_orig_fog_color = env.fog_light_color
	_orig_fog_density = env.fog_density
	_orig_sun_rot_deg = _sun_light.rotation_degrees
	_orig_sun_color = _sun_light.light_color
	_orig_sun_energy = _sun_light.light_energy
	_has_snapshot = true


func restore_defaults() -> void:
	if not _has_snapshot or _world_env == null or _world_env.environment == null or _sun_light == null:
		return
	var env := _world_env.environment
	env.background_mode = _orig_bg_mode
	env.background_color = _orig_bg_color
	env.sky = _orig_sky
	env.ambient_light_source = _orig_ambient_source
	env.ambient_light_color = _orig_ambient_color
	env.ambient_light_energy = _orig_ambient_energy
	env.fog_enabled = _orig_fog_enabled
	env.fog_light_color = _orig_fog_color
	env.fog_density = _orig_fog_density
	_sun_light.rotation_degrees = _orig_sun_rot_deg
	_sun_light.light_color = _orig_sun_color
	_sun_light.light_energy = _orig_sun_energy


func _load_image_from_exr_resource(res_path: String) -> Image:
	if not ResourceLoader.exists(res_path):
		return null
	var tex := ResourceLoader.load(res_path) as Texture2D
	if tex != null:
		var img := tex.get_image()
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			return img
	return null


func _load_exr_luts() -> void:
	_transmittance_img = _load_image_from_exr_resource(EXR_TRANSMITTANCE_PATH)
	_irradiance_img = _load_image_from_exr_resource(EXR_IRRADIANCE_PATH)
	_exr_luts_loaded = (_transmittance_img != null and _irradiance_img != null)


func _ensure_procedural_sky() -> void:
	if _sky_material == null:
		_sky_material = ProceduralSkyMaterial.new()
		_sky_material.sun_angle_max = 18.0
		_sky_material.sun_curve = 0.08
		_sky_material.sky_curve = 0.18
		_sky_material.ground_curve = 0.08
	if _sky_resource == null:
		_sky_resource = Sky.new()
		_sky_resource.sky_material = _sky_material
		# Real-time update disabled on mobile to avoid regenerating radiance cubemaps every frame.
		_sky_resource.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.sky = _sky_resource
		_world_env.environment.background_mode = Environment.BG_SKY


func is_exr_active() -> bool:
	return _use_sky_exr and _exr_luts_loaded


static func _sample_row_bilinear(img: Image, u: float, row_y: int) -> Color:
	var w := img.get_width()
	var y := clampi(row_y, 0, img.get_height() - 1)
	var fx := clampf(u, 0.0, 1.0) * float(w - 1)
	var x0 := int(floor(fx))
	var x1 := mini(w - 1, x0 + 1)
	var t := fx - float(x0)
	return img.get_pixel(x0, y).lerp(img.get_pixel(x1, y), t)


func sample_transmittance(mu_s: float) -> Color:
	if _transmittance_img == null:
		return Color(1.0, 0.90, 0.72, 1.0)
	# Bruneton ground row is y = height - 1; x=0 is zenith (mu_s=1.0), x=w-1 is horizon (mu_s=-0.15).
	var u := 1.0 - clampf((mu_s + 0.15) / 1.15, 0.0, 1.0)
	var c := _sample_row_bilinear(_transmittance_img, u, _transmittance_img.get_height() - 1)
	return Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0), 1.0)


func sample_irradiance(mu_s: float) -> Color:
	if _irradiance_img == null:
		return Color(0.04, 0.09, 0.20, 1.0)
	# Bruneton ground row is y = height - 1; x=0 is below horizon (-0.2), x=w-1 is zenith (+1.0).
	var u := clampf((mu_s + 0.2) / 1.2, 0.0, 1.0)
	var c := _sample_row_bilinear(_irradiance_img, u, _irradiance_img.get_height() - 1)
	return Color(maxf(c.r, 0.0), maxf(c.g, 0.0), maxf(c.b, 0.0), 1.0)


static func verify_active_exr_resources() -> Dictionary:
	var report := {"ok": true, "files": {}}
	for path in ACTIVE_EXR_PATHS:
		var exists := ResourceLoader.exists(path)
		var entry := {"exists": exists, "loaded": false, "width": 0, "height": 0}
		if exists:
			var tex := ResourceLoader.load(path) as Texture2D
			if tex != null:
				entry["loaded"] = true
				var sz := tex.get_size()
				entry["width"] = int(sz.x)
				entry["height"] = int(sz.y)
			else:
				report["ok"] = false
		else:
			report["ok"] = false
		report["files"][path] = entry
	return report


static func resolve_zone_name_ar(source_pos: Vector3, region_weights: Array = []) -> String:
	var p := Vector2(source_pos.x, source_pos.z)
	for lm in LANDMARKS_AR:
		var lm_pos: Vector2 = lm["pos"]
		if p.distance_to(lm_pos) <= float(lm["radius"]):
			return String(lm["name"])
	if region_weights.size() >= 6:
		var best_idx := 1
		var best_w := -1.0
		for i in range(1, 6):
			var w := float(region_weights[i])
			if w > best_w:
				best_w = w
				best_idx = i
		if float(region_weights[0]) > 0.65:
			best_idx = 0
		return REGION_NAMES_AR[best_idx]
	return "العالم المفتوح"


static func format_clock_ar(hour: float) -> String:
	var h_norm := fposmod(hour, 24.0)
	var hh := int(floor(h_norm))
	var mm := int(floor((h_norm - float(hh)) * 60.0))
	var period := "ليلاً"
	if hh >= 5 and hh < 7:
		period = "فجراً"
	elif hh >= 7 and hh < 12:
		period = "صباحاً"
	elif hh >= 12 and hh < 16:
		period = "ظهراً"
	elif hh >= 16 and hh < 19:
		period = "مساءً"
	return "%02d:%02d %s" % [hh, mm, period]


func apply_hour(hour: float, source_pos: Vector3, region_weights: Array = []) -> Dictionary:
	var h := fposmod(hour, 24.0)
	var angle := (h - 6.0) / 24.0 * TAU
	var sd := Vector3(cos(angle), sin(angle), 0.3).normalized()
	var el := sd.y
	var day := smoothstep(-0.08, 0.25, el)
	var dusk := maxf(0.0, 1.0 - absf(el) / 0.3)

	var hor := C_NH.lerp(C_DH, day).lerp(C_DU, dusk * 0.65)
	var zen := C_NZ.lerp(C_DZ, day)

	# Apply v50g3 regional tint when biome weights are supplied.
	if region_weights.size() >= 6:
		var tint := Vector3.ZERO
		var wsum := 0.0
		for i in range(1, 6):
			var w := float(region_weights[i])
			tint += REGTINT[i] * w
			wsum += w
		if wsum > 0.001:
			tint /= wsum
			hor = Color(clampf(hor.r * tint.x, 0.0, 1.0), clampf(hor.g * tint.y, 0.0, 1.0), clampf(hor.b * tint.z, 0.0, 1.0), 1.0)
			zen = Color(
				clampf(zen.r * (1.0 + (tint.x - 1.0) * 0.5), 0.0, 1.0),
				clampf(zen.g * (1.0 + (tint.y - 1.0) * 0.5), 0.0, 1.0),
				clampf(zen.b * (1.0 + (tint.z - 1.0) * 0.5), 0.0, 1.0),
				1.0
			)

	var sun_col := Color(1.0, 0.86, 0.62, 1.0).lerp(C_DU, dusk * 0.6)
	var sun_energy := 1.45 * day
	var trans_col := Color.WHITE
	var irr_col := Color.BLACK

	if is_exr_active():
		trans_col = sample_transmittance(el)
		irr_col = sample_irradiance(el)
		# Modulate sunlight color using physical Bruneton transmittance LUT.
		var trans_peak := maxf(maxf(trans_col.r, trans_col.g), maxf(trans_col.b, 0.001))
		var trans_tint := Color(trans_col.r / trans_peak, trans_col.g / trans_peak, trans_col.b / trans_peak, 1.0)
		sun_col = sun_col.lerp(trans_tint, 0.65)
		sun_energy = lerpf(0.0, 1.55, day) * clampf(0.45 + 0.55 * trans_peak, 0.0, 1.0)
		# Modulate sky horizon/zenith subtly with physical Bruneton sky irradiance.
		var irr_boost := Color(
			clampf(irr_col.r * 3.8, 0.0, 0.45),
			clampf(irr_col.g * 3.2, 0.0, 0.50),
			clampf(irr_col.b * 2.4, 0.0, 0.60),
			1.0
		)
		hor = Color(clampf(hor.r + irr_boost.r * 0.35, 0.0, 1.0), clampf(hor.g + irr_boost.g * 0.35, 0.0, 1.0), clampf(hor.b + irr_boost.b * 0.35, 0.0, 1.0), 1.0)
		zen = Color(clampf(zen.r + irr_boost.r * 0.25, 0.0, 1.0), clampf(zen.g + irr_boost.g * 0.25, 0.0, 1.0), clampf(zen.b + irr_boost.b * 0.30, 0.0, 1.0), 1.0)

	# Apply to DirectionalLight3D (day sun or soft moonlight fill at night — 1 light for Galaxy A14).
	if _sun_light != null:
		var use_moon := day < 0.06
		var light_dir := sd if use_moon else -sd
		var up_vec := Vector3.FORWARD if absf(light_dir.y) > 0.99 else Vector3.UP
		_sun_light.basis = Basis.looking_at(light_dir, up_vec)
		if use_moon:
			_sun_light.light_color = C_MOON
			_sun_light.light_energy = 0.28 * (1.0 - day)
		else:
			_sun_light.light_color = sun_col
			_sun_light.light_energy = maxf(0.18, sun_energy)

	# Apply to WorldEnvironment.
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		if is_exr_active() and _sky_material != null:
			_ensure_procedural_sky()
			_sky_material.sky_top_color = zen
			_sky_material.sky_horizon_color = hor
			_sky_material.ground_horizon_color = hor.darkened(0.28)
			_sky_material.ground_bottom_color = hor.darkened(0.62)
		else:
			env.background_mode = Environment.BG_COLOR
			env.background_color = hor
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = hor.lerp(Color.WHITE, 0.35)
		env.ambient_light_energy = 0.22 + 0.58 * day
		env.fog_enabled = true
		env.fog_light_color = hor
		env.fog_density = lerpf(0.0022, 0.0010, day)

	var zone_ar := resolve_zone_name_ar(source_pos, region_weights)
	var clock_text := format_clock_ar(h)
	return {
		"hour": h,
		"clock_text": clock_text,
		"zone_ar": zone_ar,
		"sun_elevation": el,
		"day_factor": day,
		"dusk_factor": dusk,
		"exr_active": is_exr_active(),
		"transmittance": trans_col,
		"irradiance": irr_col,
		"sun_energy": _sun_light.light_energy if _sun_light != null else 0.0,
	}

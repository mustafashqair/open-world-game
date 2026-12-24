class_name WeatherTab
extends Node3D
## Stage 2 port of v50g3 weather (ENV/WTYPES/updateEnv), part-000:1869-1967.
## Opt-in via main.enable_weather. Drives cloud/fog/rain/storm smoothing, auto
## weather timer, lightning flash, wind, a camera-wrapped rain MultiMesh, and
## scales sun/fog. Time-of-day stays owned by main/world_atmosphere_tab.

const WTYPES := {
	"clear": {"cloud": 0.25, "fogK": 1.0, "rain": 0.0, "storm": 0.0, "n": "صحو"},
	"cloudy": {"cloud": 0.75, "fogK": 0.8, "rain": 0.0, "storm": 0.0, "n": "غائم"},
	"fog": {"cloud": 0.55, "fogK": 0.22, "rain": 0.0, "storm": 0.0, "n": "ضباب"},
	"rain": {"cloud": 0.9, "fogK": 0.5, "rain": 1.0, "storm": 0.0, "n": "مطر"},
	"storm": {"cloud": 1.0, "fogK": 0.38, "rain": 1.0, "storm": 1.0, "n": "عاصفة"},
}
const RAIN_COUNT := 1200
const BASE_FOG_FAR := 320.0

var w_type := "clear"
var cloud := 0.25
var fog_k := 1.0
var rain := 0.0
var storm := 0.0
var flash := 0.0
var wind := 0.5
var w_timer := 100.0
var auto := true
var _rain_mesh: MultiMeshInstance3D
var _rain_mat: ShaderMaterial
var _env: WorldEnvironment
var _sun: DirectionalLight3D
var _base_sun_energy := 1.25
var _fog_was_enabled := false
var _weather_fog_active := false
var _weather_fog_base: Dictionary = {}
var _fx_scale := 1.0
var _fx_set := false

func _ready() -> void:
	_build_rain()

func attach(env: WorldEnvironment, sun: DirectionalLight3D) -> void:
	_env = env
	_sun = sun
	if sun != null:
		_base_sun_energy = sun.light_energy
	if env != null and env.environment != null:
		_fog_was_enabled = env.environment.fog_enabled

func set_weather(t: String) -> void:
	if WTYPES.has(t):
		w_type = t

## Batch 19 (#11 slice 2): preset fx rain density. Source applySettings
## (part-001.txt:4393) sets rainGeo.setDrawRange(0, floor(RN*min(1,S.fx))*2)
## with RN=2400 (part-000.txt:1926); the Godot counterpart is this rain
## MultiMesh (RAIN_COUNT instances), so the visible count is
## floor(RAIN_COUNT * clamp(fx,0,1)). Stored so a call before _ready()
## takes effect in _build_rain(); untouched until first called (-1 = all).
func set_fx_scale(fx: float) -> void:
	_fx_scale = clampf(fx, 0.0, 1.0)
	_fx_set = true
	if _rain_mesh != null and _rain_mesh.multimesh != null:
		_rain_mesh.multimesh.visible_instance_count = int(floor(float(RAIN_COUNT) * _fx_scale))

func tick(dt: float) -> void:
	if auto:
		w_timer -= dt
		if w_timer < 0.0:
			w_timer = 90.0 + randf() * 120.0
			var q := randf()
			set_weather("clear" if q < 0.66 else ("cloudy" if q < 0.8 else ("fog" if q < 0.86 else ("rain" if q < 0.97 else "storm"))))
	var t: Dictionary = WTYPES[w_type]
	var k := 1.0 - exp(-dt * 0.4)
	cloud += (float(t["cloud"]) - cloud) * k
	fog_k += (float(t["fogK"]) - fog_k) * k
	rain += (float(t["rain"]) - rain) * k
	storm += (float(t["storm"]) - storm) * k
	flash = maxf(0.0, flash - dt * 3.0)
	if storm > 0.5 and randf() < dt * 0.15:
		flash = 1.0
	wind = 0.4 + storm * 1.2 + rain * 0.3

## Call AFTER world_atmosphere_tab.apply_hour so base_energy is this frame's value.
func apply_frame(base_energy: float, cam_pos: Vector3, preserve_external_fog: bool = false) -> void:
	if _sun != null:
		_sun.light_energy = base_energy * (1.0 - cloud * 0.65) + flash * 1.5
	if _env != null and _env.environment != null:
		var e := _env.environment
		if fog_k < 0.98:
			if not _weather_fog_active:
				_weather_fog_base = {
					"enabled": e.fog_enabled,
					"begin": e.fog_depth_begin,
					"end": e.fog_depth_end,
					"color": e.fog_light_color,
					"energy": e.fog_light_energy,
				}
				_weather_fog_active = true
			e.fog_enabled = true
			e.fog_depth_begin = BASE_FOG_FAR * 0.35 * fog_k
			e.fog_depth_end = BASE_FOG_FAR * fog_k
			e.fog_light_color = Color(0.62, 0.66, 0.72).lerp(Color(0.42, 0.45, 0.5), cloud * 0.6)
			e.fog_light_energy = 0.6 + flash
		elif _weather_fog_active:
			e.fog_depth_begin = float(_weather_fog_base["begin"])
			e.fog_depth_end = float(_weather_fog_base["end"])
			e.fog_light_energy = float(_weather_fog_base["energy"])
			if not preserve_external_fog:
				e.fog_light_color = _weather_fog_base["color"]
				e.fog_enabled = bool(_weather_fog_base["enabled"])
			_weather_fog_active = false
			_weather_fog_base.clear()
		# Batch 69: weather never disables fog it did not snapshot itself.
		# External owners acting before apply_frame (day-cycle atmosphere,
		# batch-59 renderer applicator on entered tier/lowauto transitions)
		# keep fog_enabled; only the _weather_fog_active branch above
		# restores the snapshot taken when weather fog began.
	if _rain_mat != null:
		_rain_mat.set_shader_parameter("u_op", rain * 0.5)
		_rain_mat.set_shader_parameter("u_wind", wind)
		_rain_mat.set_shader_parameter("u_cam", cam_pos)
	if _rain_mesh != null:
		_rain_mesh.visible = rain > 0.03

func restore() -> void:
	if _sun != null:
		_sun.light_energy = _base_sun_energy
	if _env != null and _env.environment != null:
		var e := _env.environment
		if _weather_fog_active:
			e.fog_depth_begin = float(_weather_fog_base["begin"])
			e.fog_depth_end = float(_weather_fog_base["end"])
			e.fog_light_color = _weather_fog_base["color"]
			e.fog_light_energy = float(_weather_fog_base["energy"])
			_weather_fog_active = false
			_weather_fog_base.clear()
		e.fog_enabled = _fog_was_enabled
	if _rain_mesh != null:
		_rain_mesh.visible = false

func _build_rain() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.7)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = RAIN_COUNT
	for i in range(RAIN_COUNT):
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	if _fx_set:
		mm.visible_instance_count = int(floor(float(RAIN_COUNT) * _fx_scale))
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = _rain_shader()
	_rain_mat.set_shader_parameter("u_op", 0.0)
	_rain_mat.set_shader_parameter("u_wind", 0.5)
	_rain_mat.set_shader_parameter("u_cam", Vector3.ZERO)
	quad.material = _rain_mat
	_rain_mesh = MultiMeshInstance3D.new()
	_rain_mesh.multimesh = mm
	_rain_mesh.visible = false
	_rain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_mesh.extra_cull_margin = 100.0
	add_child(_rain_mesh)

func _rain_shader() -> Shader:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;\nuniform float u_op = 0.0;\nuniform float u_wind = 0.5;\nuniform vec3 u_cam = vec3(0.0);\nuniform float u_time = 0.0;\nvarying float v_a;\nfloat h(float n){ return fract(sin(n) * 43758.5453); }\nvoid vertex(){\n\tfloat fi = float(INSTANCE_ID);\n\tvec3 seed = vec3(h(fi * 1.3) * 30.0, h(fi * 2.7) * 20.0, h(fi * 4.1) * 30.0);\n\tvec3 p;\n\tp.x = u_cam.x + mod(seed.x - u_cam.x + 15.0, 30.0) - 15.0;\n\tp.z = u_cam.z + mod(seed.z - u_cam.z + 15.0, 30.0) - 15.0;\n\tp.y = u_cam.y + mod(seed.y - u_cam.y - u_time * 16.0 + 10.0, 20.0) - 10.0;\n\tfloat tip = UV.y;\n\tp += tip * vec3(-0.14 * u_wind, 0.7, 0.0);\n\tv_a = 1.0 - tip * 0.7;\n\tVERTEX = p;\n\tNORMAL = vec3(0.0, 1.0, 0.0);\n}\nvoid fragment(){\n\tALBEDO = vec3(0.75, 0.82, 0.95);\n\tALPHA = v_a * u_op;\n}\n"
	return sh

func _process(_dt: float) -> void:
	if _rain_mat != null:
		_rain_mat.set_shader_parameter("u_time", float(Time.get_ticks_msec()) * 0.001)

func save_section(cfg: ConfigFile) -> void:
	cfg.set_value("weather", "w_type", w_type)
	cfg.set_value("weather", "cloud", cloud)
	cfg.set_value("weather", "fog_k", fog_k)
	cfg.set_value("weather", "rain", rain)
	cfg.set_value("weather", "storm", storm)
	cfg.set_value("weather", "w_timer", w_timer)
	cfg.set_value("weather", "auto", auto)

func load_section(cfg: ConfigFile) -> void:
	w_type = String(cfg.get_value("weather", "w_type", w_type))
	if not WTYPES.has(w_type):
		w_type = "clear"
	cloud = clampf(float(cfg.get_value("weather", "cloud", cloud)), 0.0, 1.0)
	fog_k = clampf(float(cfg.get_value("weather", "fog_k", fog_k)), 0.05, 1.0)
	rain = clampf(float(cfg.get_value("weather", "rain", rain)), 0.0, 1.0)
	storm = clampf(float(cfg.get_value("weather", "storm", storm)), 0.0, 1.0)
	w_timer = maxf(0.0, float(cfg.get_value("weather", "w_timer", w_timer)))
	auto = bool(cfg.get_value("weather", "auto", auto))

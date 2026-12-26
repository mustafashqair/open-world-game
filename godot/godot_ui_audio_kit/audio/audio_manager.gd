class_name OpenWorldAudioManager
extends Node
## Autoload-ready SFX & Footstep manager matching v50g3 SFX42 + v40/steps.mp3.
## Uses pooled AudioStreamPlayer (2D) & AudioStreamPlayer3D with graceful missing-file guards.

const DEFAULT_CATALOG_PATH := "res://godot_ui_audio_kit/audio/sfx_catalog.json"

@export var catalog_path: String = DEFAULT_CATALOG_PATH
@export_range(0.0, 1.0, 0.01) var master_volume_linear: float = 0.90
@export var muted: bool = false
@export var pool_2d_size: int = 10
@export var pool_3d_size: int = 8

var _catalog: Dictionary = {}
var _streams: Dictionary = {} # event_id -> Array[AudioStream]
var _last_played_ms: Dictionary = {}
var _missing_warned: Dictionary = {}
var _played_counts: Dictionary = {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _next_2d: int = 0
var _next_3d: int = 0

# Movement cadence state (matches v50g3 SFX42.tick)
var _has_prev_pos: bool = false
var _prev_pos: Vector3 = Vector3.ZERO
var _step_acc: float = 0.0
var _hoof_acc: float = 0.0
var _hoof_idx: int = 0
var _snort_timer: float = 9.0
var _rng := RandomNumberGenerator.new()

# v50g3 ow_v40_steps equivalent (part-002.txt:3920): footstep sounds on by
# default; when false, tick_movement_audio still plays mounted hoofbeats.
var footsteps_enabled := true


func _ready() -> void:
	_rng.randomize()
	_init_pools()
	load_catalog(catalog_path)


func _init_pools() -> void:
	for i in range(pool_2d_size):
		var p := AudioStreamPlayer.new()
		p.name = "Sfx2D_%d" % i
		add_child(p)
		_pool_2d.append(p)
	for i in range(pool_3d_size):
		var p3 := AudioStreamPlayer3D.new()
		p3.name = "Sfx3D_%d" % i
		p3.unit_size = 6.0
		p3.max_distance = 32.0
		add_child(p3)
		_pool_3d.append(p3)


func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> bool:
	_catalog.clear()
	_streams.clear()
	if not FileAccess.file_exists(path):
		push_warning("[OpenWorldAudioManager] Catalog not found: %s" % path)
		return false
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("events"):
		push_warning("[OpenWorldAudioManager] Invalid catalog JSON: %s" % path)
		return false
	_catalog = parsed["events"]
	for event_id in _catalog.keys():
		var ev: Dictionary = _catalog[event_id]
		var loaded: Array[AudioStream] = []
		for clip in ev.get("clips", []):
			var clip_path := String(clip.get("file", ""))
			if clip_path.is_empty():
				continue
			if ResourceLoader.exists(clip_path):
				var res := load(clip_path)
				if res is AudioStream:
					loaded.append(res)
			else:
				_warn_missing_once(clip_path)
		_streams[event_id] = loaded
		_played_counts[event_id] = 0
	return true


func set_master_volume_linear(vol: float) -> void:
	master_volume_linear = clampf(vol, 0.0, 1.0)


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		for p in _pool_2d:
			p.stop()
		for p3 in _pool_3d:
			p3.stop()


func has_event(event_id: String) -> bool:
	return _catalog.has(event_id)


func play_sfx(event_id: String, volume_scale: float = 1.0, pitch_override: float = -1.0) -> bool:
	if muted or master_volume_linear <= 0.001:
		return false
	if not _can_play_event(event_id):
		return false
	var list: Array = _streams.get(event_id, [])
	if list.is_empty():
		_warn_missing_once("event:%s" % event_id)
		return false
	var ev: Dictionary = _catalog[event_id]
	var stream: AudioStream = list[_rng.randi_range(0, list.size() - 1)]
	var player := _acquire_2d()
	player.stream = stream
	var lin := clampf(float(ev.get("volume_linear", 0.5)) * volume_scale * master_volume_linear, 0.0001, 1.0)
	player.volume_db = linear_to_db(lin)
	player.pitch_scale = pitch_override if pitch_override > 0.0 else _rng.randf_range(float(ev.get("pitch_min", 0.92)), float(ev.get("pitch_max", 1.08)))
	player.play()
	_mark_played(event_id)
	return true


func play_sfx_3d(event_id: String, world_pos: Vector3, volume_scale: float = 1.0, pitch_override: float = -1.0) -> bool:
	if muted or master_volume_linear <= 0.001:
		return false
	if not _can_play_event(event_id):
		return false
	var list: Array = _streams.get(event_id, [])
	if list.is_empty():
		_warn_missing_once("event:%s" % event_id)
		return false
	var ev: Dictionary = _catalog[event_id]
	var stream: AudioStream = list[_rng.randi_range(0, list.size() - 1)]
	var player := _acquire_3d()
	player.global_position = world_pos
	player.max_distance = float(ev.get("spatial_max_distance_m", 32.0))
	player.stream = stream
	var lin := clampf(float(ev.get("volume_linear", 0.5)) * volume_scale * master_volume_linear, 0.0001, 1.0)
	player.volume_db = linear_to_db(lin)
	player.pitch_scale = pitch_override if pitch_override > 0.0 else _rng.randf_range(float(ev.get("pitch_min", 0.92)), float(ev.get("pitch_max", 1.08)))
	player.play()
	_mark_played(event_id)
	return true


func play_footstep(surface: String = "grass", speed: float = 4.0) -> bool:
	var event_id := "footstep_grass"
	match surface.to_lower():
		"stone", "cobble", "road", "city", "palace":
			event_id = "footstep_stone"
		"sand", "desert":
			event_id = "footstep_sand"
		_:
			event_id = "footstep_grass"
	var vol := clampf(0.6 + speed / 12.0, 0.35, 1.0)
	return play_sfx(event_id, vol)


func tick_movement_audio(delta: float, player_pos: Vector3, is_mounted: bool, is_airborne: bool, surface: String = "grass") -> void:
	if delta <= 0.0:
		return
	if not _has_prev_pos:
		_prev_pos = player_pos
		_has_prev_pos = true
		return
	var d := Vector2(player_pos.x - _prev_pos.x, player_pos.z - _prev_pos.z).length()
	_prev_pos = player_pos
	if d > 15.0:
		return
	var sp := d / maxf(delta, 0.001)

	if is_mounted:
		_step_acc = 0.0
		if sp > 0.4:
			var gallop := sp > 7.0
			var iv: Array[float] = [0.07, 0.07, 0.07, 0.24] if gallop else [0.18, 0.22, 0.18, 0.22]
			_hoof_acc += delta * clampf(sp / (10.0 if gallop else 4.0), 0.6, 1.6)
			if _hoof_acc >= iv[_hoof_idx % 4]:
				_hoof_acc = 0.0
				_hoof_idx += 1
				var vol := (1.0 if (_hoof_idx % 4 == 0) else 0.8) if gallop else 0.75
				play_sfx("horse_hoof", vol)
		_snort_timer -= delta
		if _snort_timer <= 0.0:
			_snort_timer = _rng.randf_range(10.0, 24.0)
			play_sfx("horse_snort", 0.9)
		return

	if footsteps_enabled and sp > 0.6 and not is_airborne:
		_step_acc += delta
		var interval := clampf(0.95 / sqrt(sp), 0.26, 0.60)
		if _step_acc >= interval:
			_step_acc = 0.0
			play_footstep(surface, sp)
	else:
		_step_acc = 0.2


func get_stats() -> Dictionary:
	var loaded_events := 0
	var loaded_clips := 0
	for k in _streams.keys():
		var arr: Array = _streams[k]
		if not arr.is_empty():
			loaded_events += 1
			loaded_clips += arr.size()
	return {
		"catalog_events": _catalog.size(),
		"loaded_events": loaded_events,
		"loaded_clips": loaded_clips,
		"muted": muted,
		"master_volume_linear": master_volume_linear,
		"played_counts": _played_counts.duplicate(),
	}


func _can_play_event(event_id: String) -> bool:
	if not _catalog.has(event_id):
		return false
	var cooldown_ms := int(_catalog[event_id].get("cooldown_ms", 35))
	var now := Time.get_ticks_msec()
	var prev := int(_last_played_ms.get(event_id, -999999))
	return (now - prev) >= cooldown_ms


func _mark_played(event_id: String) -> void:
	_last_played_ms[event_id] = Time.get_ticks_msec()
	_played_counts[event_id] = int(_played_counts.get(event_id, 0)) + 1


func _acquire_2d() -> AudioStreamPlayer:
	for p in _pool_2d:
		if not p.playing:
			return p
	var chosen := _pool_2d[_next_2d % _pool_2d.size()]
	_next_2d += 1
	return chosen


func _acquire_3d() -> AudioStreamPlayer3D:
	for p3 in _pool_3d:
		if not p3.playing:
			return p3
	var chosen := _pool_3d[_next_3d % _pool_3d.size()]
	_next_3d += 1
	return chosen


func _warn_missing_once(key: String) -> void:
	if _missing_warned.has(key):
		return
	_missing_warned[key] = true
	push_warning("[OpenWorldAudioManager] Missing or unloaded audio resource: %s" % key)

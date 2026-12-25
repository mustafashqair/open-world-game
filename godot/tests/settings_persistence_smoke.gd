extends SceneTree
## Settings persistence smoke (v50g3 ow_settings2 subset + ow_v40_steps).
## Run:
##   godot --headless --path godot --script res://tests/settings_persistence_smoke.gd
## NOTE: headless logic checks only — NOT a Galaxy A14 device test, and
## saving a quality preset does NOT apply renderer values; the batch-9
## render-node application stays OFF unless a test enables it explicitly.

var failures := 0
const TMP := "user://settings_smoke_save.cfg"
const TMP_BAD := "user://settings_smoke_bad.cfg"
const TMP_FIELDS := "user://settings_smoke_fields.cfg"
const TMP_FIELDS_BAD := "user://settings_smoke_fields_bad.cfg"
const TMP_MARKERS := "user://settings_smoke_markers.cfg"
const TMP_MARKERS_BAD := "user://settings_smoke_markers_bad.cfg"
const TMP_LOW := "user://settings_smoke_lowauto.cfg"
const TMP_TIER := "user://settings_smoke_tier.cfg"

func expect(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		failures += 1
		push_error("FAIL " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== SETTINGS PERSISTENCE SMOKE ===")
	var real := ProjectSettings.globalize_path("user://open_world_migration_save_v17.cfg")
	var had := FileAccess.file_exists(real)
	var backup := FileAccess.get_file_as_bytes(real) if had else PackedByteArray()
	if had:
		DirAccess.remove_absolute(real)

	var packed := ResourceLoader.load("res://scenes/main.tscn", "PackedScene") as PackedScene
	expect(packed != null, "main scene loads")
	if packed == null:
		quit(1)
		return
	var game := packed.instantiate()
	game.enable_tab_kit = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)

	# Defaults mirror tab S defaults (part-000.txt:181) and ow_v40_steps (part-002.txt:3920).
	expect(game.quality_preset == "medium", "default preset is medium")
	expect(game.show_fps == true, "default show_fps is true")
	expect(game.steps_enabled == true, "default steps_enabled is true")
	# Defaults mirror PRESETS.medium + auto=true (part-000.txt:173-181).
	expect(game.settings_auto == true, "default settings_auto is true")
	expect(is_equal_approx(game.preset_pr, 1.5), "default pr is 1.5 (medium)")
	expect(game.preset_view == 6, "default view is 6 (medium)")
	expect(game.preset_shadow == 1024, "default shadow is 1024 (medium)")
	expect(is_equal_approx(game.preset_veg, 0.6), "default veg is 0.6 (medium)")
	expect(game.preset_wq == 2, "default wq is 2 (medium)")
	expect(is_equal_approx(game.preset_fx, 0.6), "default fx is 0.6 (medium)")
	expect(is_equal_approx(game.preset_pop, 0.7), "default pop is 0.7 (medium)")
	expect(game.quality_tier_applied == "", "default q_applied is empty (source last=null, part-000.txt:204)")
	expect(typeof(game.quality_prev) == TYPE_DICTIONARY and game.quality_prev.is_empty(), "default q_prev is empty dict")
	expect(game.quality_prev_has_snapshot == false, "default q_prev has no snapshot (absent, not present-empty)")
	expect(game.v41_clouds_enabled == false, "default v41_clouds is false (on only if stored on)")
	expect(game.lowauto_vlow_seen == false, "default lowauto_vlow_seen is false")
	expect(game.lowauto_seen == false, "default lowauto_seen is false")
	expect(game.lowauto_auto_enabled == false, "lowauto on-load switch defaults OFF (batch 23)")
	expect(game.quality_tier_auto_enabled == false, "quality-tier on-load switch defaults OFF (batch 24)")
	expect(game.has_saved_settings_file == false, "fresh instance with the real save removed loaded no settings file")

	# Round-trip through _save_progress/_load_progress on a temp path.
	game.quality_preset = "vlow"
	game.show_fps = false
	game.steps_enabled = false
	expect(game._save_progress(TMP), "save_progress to temp path succeeds")
	game.quality_preset = "medium"
	game.show_fps = true
	game.steps_enabled = true
	expect(game._load_progress(TMP), "load_progress from temp path succeeds")
	expect(game.quality_preset == "vlow", "preset round-trips (vlow)")
	expect(game.show_fps == false, "show_fps round-trips (false)")
	expect(game.steps_enabled == false, "steps_enabled round-trips (false)")

	# Invalid stored values are rejected and keep current values.
	var bad := ConfigFile.new()
	bad.set_value("settings", "preset", "bogus_preset")
	bad.set_value("settings", "show_fps", "yes")
	bad.set_value("settings", "steps_enabled", 0)
	expect(bad.save(TMP_BAD) == OK, "invalid-settings fixture saves")
	game.quality_preset = "low"
	game.show_fps = true
	game.steps_enabled = true
	expect(game._load_progress(TMP_BAD), "load_progress of invalid fixture succeeds")
	expect(game.quality_preset == "low", "unknown preset rejected, current kept")
	expect(game.show_fps == true, "non-bool show_fps rejected, current kept")
	expect(game.steps_enabled == true, "non-bool steps_enabled rejected, current kept")

	# Main wires steps_enabled into the audio manager on each tab-kit tick.
	expect(game.tab_audio != null, "tab_audio mounted with tab kit")
	if game.tab_audio != null:
		game.steps_enabled = false
		game._tick_tab_kit(0.016)
		expect(game.tab_audio.footsteps_enabled == false, "main propagates steps_enabled=false to audio manager")
		game.steps_enabled = true
		game._tick_tab_kit(0.016)
		expect(game.tab_audio.footsteps_enabled == true, "main propagates steps_enabled=true to audio manager")

	# Manager gate: moving ticks play footsteps only when enabled.
	var am_on := OpenWorldAudioManager.new()
	root.add_child(am_on)
	var am_off := OpenWorldAudioManager.new()
	am_off.footsteps_enabled = false
	root.add_child(am_off)
	await physics_frame
	await physics_frame
	var pos := Vector3.ZERO
	am_on.tick_movement_audio(0.1, pos, false, false, "grass")
	am_off.tick_movement_audio(0.1, pos, false, false, "grass")
	for i in range(40):
		pos += Vector3(0.5, 0, 0)
		am_on.tick_movement_audio(0.1, pos, false, false, "grass")
		am_off.tick_movement_audio(0.1, pos, false, false, "grass")
	var on_counts: Dictionary = am_on.get_stats().get("played_counts", {})
	var off_counts: Dictionary = am_off.get_stats().get("played_counts", {})
	expect(int(on_counts.get("footstep_grass", 0)) >= 1, "enabled manager plays footstep_grass while moving")
	var off_steps := 0
	for k in off_counts.keys():
		if String(k).begins_with("footstep"):
			off_steps += int(off_counts[k])
	expect(off_steps == 0, "disabled manager plays no footsteps while moving")
	am_on.queue_free()
	am_off.queue_free()

	# Round-trip for the remaining ow_settings2 fields + ow_q_* + ow_v41_clouds.
	game.quality_preset = "custom"
	game.settings_auto = false
	game.preset_pr = 0.9
	game.preset_view = 5
	game.preset_shadow = 512
	game.preset_veg = 0.4
	game.preset_wq = 2
	game.preset_fx = 0.5
	game.preset_pop = 0.55
	game.quality_tier_applied = "mobile"
	game.quality_prev = {"preset": "low", "auto": true, "fps": false, "pr": 0.75, "view": 4, "shadow": 0, "veg": 0.2, "wq": 1, "fx": 0.3, "pop": 0.4}
	game.quality_prev_has_snapshot = true
	game.v41_clouds_enabled = true
	expect(game._save_progress(TMP_FIELDS), "save_progress for remaining fields succeeds")
	game.settings_auto = true
	game.preset_pr = 1.5
	game.preset_view = 6
	game.preset_shadow = 1024
	game.preset_veg = 0.6
	game.preset_wq = 2
	game.preset_fx = 0.6
	game.preset_pop = 0.7
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game.v41_clouds_enabled = false
	expect(game._load_progress(TMP_FIELDS), "load_progress for remaining fields succeeds")
	expect(game.settings_auto == false, "auto round-trips (false)")
	expect(is_equal_approx(game.preset_pr, 0.9), "pr round-trips independently of preset name (0.9)")
	expect(game.preset_view == 5, "view round-trips (5)")
	expect(game.preset_shadow == 512, "shadow round-trips (512)")
	expect(is_equal_approx(game.preset_veg, 0.4), "veg round-trips (0.4)")
	expect(game.preset_wq == 2, "wq round-trips (2)")
	expect(is_equal_approx(game.preset_fx, 0.5), "fx round-trips (0.5)")
	expect(is_equal_approx(game.preset_pop, 0.55), "pop round-trips (0.55)")
	expect(game.quality_tier_applied == "mobile", "q_applied round-trips (mobile)")
	expect(typeof(game.quality_prev) == TYPE_DICTIONARY and String(game.quality_prev.get("preset", "")) == "low" and is_equal_approx(float(game.quality_prev.get("pr", 0.0)), 0.75), "q_prev snapshot round-trips (preset low, pr 0.75)")
	expect(game.quality_prev_has_snapshot == true, "q_prev_has_snapshot round-trips (true)")
	expect(game.v41_clouds_enabled == true, "v41_clouds round-trips (true)")

	# Invalid remaining-field values are rejected and keep current values.
	var bad2 := ConfigFile.new()
	bad2.set_value("settings", "auto", "yes")
	bad2.set_value("settings", "pr", "fast")
	bad2.set_value("settings", "view", -1)
	bad2.set_value("settings", "shadow", "1024")
	bad2.set_value("settings", "veg", "0.4")
	bad2.set_value("settings", "wq", "2")
	bad2.set_value("settings", "fx", true)
	bad2.set_value("settings", "pop", "0.55")
	bad2.set_value("settings", "q_applied", "ultra")
	bad2.set_value("settings", "q_prev", "nope")
	bad2.set_value("settings", "q_prev_has_snapshot", "yes")
	bad2.set_value("settings", "v41_clouds", "on")
	expect(bad2.save(TMP_FIELDS_BAD) == OK, "invalid-fields fixture saves")
	game.settings_auto = true
	game.preset_pr = 1.5
	game.preset_view = 6
	game.preset_shadow = 1024
	game.preset_veg = 0.6
	game.preset_wq = 2
	game.preset_fx = 0.6
	game.preset_pop = 0.7
	game.quality_tier_applied = "mobile"
	game.quality_prev = {"preset": "low"}
	game.quality_prev_has_snapshot = true
	game.v41_clouds_enabled = false
	expect(game._load_progress(TMP_FIELDS_BAD), "load_progress of invalid-fields fixture succeeds")
	expect(game.settings_auto == true, "non-bool auto rejected, current kept")
	expect(is_equal_approx(game.preset_pr, 1.5), "non-numeric pr rejected, current kept")
	expect(game.preset_view == 6, "negative view rejected, current kept")
	expect(game.preset_shadow == 1024, "non-numeric shadow rejected, current kept")
	expect(is_equal_approx(game.preset_veg, 0.6), "non-numeric veg rejected, current kept")
	expect(game.preset_wq == 2, "non-numeric wq rejected, current kept")
	expect(is_equal_approx(game.preset_fx, 0.6), "bool fx rejected, current kept")
	expect(is_equal_approx(game.preset_pop, 0.7), "non-numeric pop rejected, current kept")
	expect(game.quality_tier_applied == "mobile", "unknown q_applied rejected, current kept")
	expect(typeof(game.quality_prev) == TYPE_DICTIONARY and String(game.quality_prev.get("preset", "")) == "low", "non-dict q_prev rejected, current kept")
	expect(game.quality_prev_has_snapshot == true, "non-bool q_prev_has_snapshot rejected, current kept")
	expect(game.v41_clouds_enabled == false, "non-bool v41_clouds rejected, current kept")

	# Quality-tier helper mirrors qTierDefaults (part-000.txt:204-212) at data level.
	# Batch 12: first explicit "mobile" from the null sentinel records the
	# tier without changing settings, like the source first run.
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.show_fps = false
	game.settings_auto = false
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game._apply_quality_tier("mobile")
	expect(game.quality_tier_applied == "mobile" and game.quality_preset == "low" and is_equal_approx(game.preset_pr, 0.75), "first explicit mobile tier from null sentinel records tier without changing settings")
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.show_fps = false
	game.settings_auto = false
	game.quality_tier_applied = "mobile"
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game._apply_quality_tier("high")
	expect(game.quality_preset == "high", "tier high switches preset to high")
	expect(is_equal_approx(game.preset_pr, 2.0) and game.preset_view == 9 and game.preset_shadow == 2048 and is_equal_approx(game.preset_veg, 1.0) and game.preset_wq == 3 and is_equal_approx(game.preset_fx, 1.0) and is_equal_approx(game.preset_pop, 1.0), "tier high applies PRESETS.high values")
	expect(game.quality_tier_applied == "high", "tier high records q_applied=high")
	expect(String(game.quality_prev.get("preset", "")) == "low" and game.quality_prev.get("fps", true) == false and game.quality_prev.get("auto", true) == false and is_equal_approx(float(game.quality_prev.get("pr", 0.0)), 0.75), "tier high snapshots previous settings into q_prev")
	expect(game.quality_prev_has_snapshot == true, "tier high marks q_prev snapshot present")
	game._apply_quality_tier("high")
	expect(String(game.quality_prev.get("preset", "")) == "low", "repeated tier high is a no-op and does not overwrite q_prev")
	game._apply_quality_tier("mobile")
	expect(game.quality_preset == "low" and is_equal_approx(game.preset_pr, 0.75) and game.preset_shadow == 0, "leaving high restores q_prev snapshot")
	expect(game.show_fps == false and game.settings_auto == false, "restored snapshot brings back fps/auto")
	expect(game.quality_tier_applied == "mobile", "leaving high records q_applied=mobile")
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game.quality_preset = "high"
	game._apply_preset_values("high")
	game.quality_tier_applied = "high"
	game._apply_quality_tier("mobile")
	expect(game.quality_preset == "medium" and is_equal_approx(game.preset_pr, 1.5) and game.preset_view == 6 and game.preset_shadow == 1024, "leaving high with empty q_prev falls back to PRESETS.medium")
	expect(game.quality_prev_has_snapshot == false, "absent q_prev stays absent after medium fallback")
	game._apply_quality_tier("bogus")
	expect(game.quality_tier_applied == "mobile" and game.quality_preset == "medium", "unknown tier is rejected without changes")

	# Batch 12: present-but-empty snapshot is JS-truthy (Object.assign(S,{})
	# leaves S unchanged), unlike the absent case above.
	game.quality_prev = {}
	game.quality_prev_has_snapshot = true
	game.quality_preset = "high"
	game._apply_preset_values("high")
	game.quality_tier_applied = "high"
	game._apply_quality_tier("mobile")
	expect(game.quality_preset == "high" and is_equal_approx(game.preset_pr, 2.0) and game.preset_view == 9, "leaving high with present-but-empty q_prev keeps current values (JS Object.assign(S,{}) semantics)")
	expect(game.quality_tier_applied == "mobile", "present-but-empty path still records q_applied=mobile")

	# Weak-device lowAuto decision mirrors part-000.txt:183-199 at decision
	# level only (never auto-called on load; no renderer application).
	expect(game._is_weak_device_signal(4.0, "") == true, "weak signal: memory 4GB counts as weak")
	expect(game._is_weak_device_signal(8.0, "") == false, "weak signal: memory 8GB alone is not weak")
	expect(game._is_weak_device_signal(-1.0, "") == false, "weak signal: unknown memory alone is not weak")
	expect(game._is_weak_device_signal(8.0, "Mali-G52 MC2") == true, "weak signal: Mali-G5x GPU counts as weak")
	expect(game._is_weak_device_signal(8.0, "Mali-G31") == true, "weak signal: Mali-G31 GPU counts as weak")
	expect(game._is_weak_device_signal(8.0, "Mali-G610") == false, "weak signal: Mali-G610 is not matched by the source regex")
	expect(game._is_weak_device_signal(8.0, "Adreno (TM) 610") == true, "weak signal: Adreno 6xx GPU counts as weak")
	expect(game._is_weak_device_signal(8.0, "Adreno 430") == false, "weak signal: Adreno 4xx GPU is not weak")
	expect(game._is_weak_device_signal(8.0, "powervr rogue") == true, "weak signal: PowerVR GPU counts as weak (case-insensitive)")
	var d_vlow: Dictionary = game._lowauto_decision("medium", true, false, false, false, 2.0, "")
	expect(String(d_vlow.get("apply_preset", "")) == "vlow" and d_vlow.get("set_vlow_marker", false) == true and d_vlow.get("set_low_marker", false) == true and d_vlow.get("weak", false) == true and d_vlow.get("refresh_preset", true) == false, "lowauto: weak medium first run drops to vlow and sets both markers")
	var d_low_to_vlow: Dictionary = game._lowauto_decision("low", true, false, false, false, 2.0, "")
	expect(String(d_low_to_vlow.get("apply_preset", "")) == "vlow" and d_low_to_vlow.get("refresh_preset", false) == true, "lowauto: weak low drops to vlow and requests low refresh")
	var d_custom_nosave: Dictionary = game._lowauto_decision("custom", false, false, false, false, 8.0, "Mali-G52")
	expect(String(d_custom_nosave.get("apply_preset", "")) == "vlow", "lowauto: weak custom without saved settings drops to vlow")
	var d_custom_saved: Dictionary = game._lowauto_decision("custom", true, false, false, false, 2.0, "")
	expect(String(d_custom_saved.get("apply_preset", "x")) == "" and d_custom_saved.get("set_vlow_marker", false) == true and d_custom_saved.get("set_low_marker", false) == true, "lowauto: weak custom with saved settings is left alone, both markers still set")
	var d_notweak: Dictionary = game._lowauto_decision("medium", true, false, false, false, 8.0, "Adreno 730")
	expect(String(d_notweak.get("apply_preset", "x")) == "" and d_notweak.get("weak", true) == false and d_notweak.get("set_vlow_marker", false) == true and d_notweak.get("set_low_marker", false) == true, "lowauto: non-weak medium stays, both markers set on first run")
	var d_seen: Dictionary = game._lowauto_decision("medium", true, true, true, false, 2.0, "")
	expect(String(d_seen.get("apply_preset", "x")) == "" and d_seen.get("set_vlow_marker", true) == false and d_seen.get("set_low_marker", true) == false, "lowauto: both markers already seen means no decision and no new markers")
	var d_optout: Dictionary = game._lowauto_decision("medium", true, false, false, true, 2.0, "")
	expect(String(d_optout.get("apply_preset", "x")) == "" and d_optout.get("set_vlow_marker", true) == false and d_optout.get("set_low_marker", false) == true, "lowauto: opt-out applies nothing, skips vlow marker, still sets low marker")
	var d_high: Dictionary = game._lowauto_decision("high", true, false, false, false, 2.0, "")
	expect(String(d_high.get("apply_preset", "x")) == "" and d_high.get("set_vlow_marker", false) == true and d_high.get("set_low_marker", false) == true, "lowauto: weak high first run applies nothing but sets both markers")
	var d_vlow_seen: Dictionary = game._lowauto_decision("vlow", true, true, true, false, 2.0, "")
	expect(String(d_vlow_seen.get("apply_preset", "x")) == "" and d_vlow_seen.get("refresh_preset", false) == true, "lowauto: vlow requests value refresh even when markers already seen")
	var d_gpu_only: Dictionary = game._lowauto_decision("medium", true, false, false, false, 16.0, "Adreno 530")
	expect(String(d_gpu_only.get("apply_preset", "")) == "vlow" and d_gpu_only.get("weak", false) == true, "lowauto: weak GPU alone (plenty of memory) drops medium to vlow")

	# lowAuto marker persistence: decision flags round-trip through the
	# save and are fed back into the next decision (part-000.txt:187,192-193).
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var d_markers: Dictionary = game._lowauto_decision("medium", true, game.lowauto_vlow_seen, game.lowauto_seen, false, 2.0, "")
	expect(String(d_markers.get("apply_preset", "")) == "vlow" and d_markers.get("set_vlow_marker", false) == true and d_markers.get("set_low_marker", false) == true, "lowauto markers: first decision requests both markers")
	if d_markers.get("set_vlow_marker", false) == true:
		game.lowauto_vlow_seen = true
	if d_markers.get("set_low_marker", false) == true:
		game.lowauto_seen = true
	expect(game._save_progress(TMP_MARKERS), "save_progress for lowauto markers succeeds")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	expect(game._load_progress(TMP_MARKERS), "load_progress for lowauto markers succeeds")
	expect(game.lowauto_vlow_seen == true, "lowauto_vlow_seen round-trips (true)")
	expect(game.lowauto_seen == true, "lowauto_seen round-trips (true)")
	var d_markers2: Dictionary = game._lowauto_decision("medium", true, game.lowauto_vlow_seen, game.lowauto_seen, false, 2.0, "")
	expect(String(d_markers2.get("apply_preset", "x")) == "" and d_markers2.get("set_vlow_marker", true) == false and d_markers2.get("set_low_marker", true) == false, "lowauto markers: persisted seen-flags stop a second decision")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = true
	expect(game._save_progress(TMP_MARKERS), "save_progress for mixed lowauto markers succeeds")
	game.lowauto_vlow_seen = true
	game.lowauto_seen = false
	expect(game._load_progress(TMP_MARKERS), "load_progress for mixed lowauto markers succeeds")
	expect(game.lowauto_vlow_seen == false and game.lowauto_seen == true, "lowauto markers round-trip independently (false/true)")
	var bad3 := ConfigFile.new()
	bad3.set_value("settings", "lowauto_vlow_seen", "1")
	bad3.set_value("settings", "lowauto_seen", 1)
	expect(bad3.save(TMP_MARKERS_BAD) == OK, "invalid-markers fixture saves")
	game.lowauto_vlow_seen = true
	game.lowauto_seen = false
	expect(game._load_progress(TMP_MARKERS_BAD), "load_progress of invalid-markers fixture succeeds")
	expect(game.lowauto_vlow_seen == true and game.lowauto_seen == false, "non-bool lowauto markers rejected, current kept")

	# Batch 9 (#11 slice 1): gated renderer application of pr/view/shadow to
	# stored nodes (source applySettings part-001.txt:4389-4391, CFG.CH=128
	# at part-000.txt:171). Headless node-property state only, not a device test.
	expect(game.renderer_preset_apply_enabled == false, "renderer preset apply defaults OFF")
	var vp9: Viewport = game.get_viewport()
	var env9: Environment = game.world_env_node.environment
	var base_scale: float = vp9.scaling_3d_scale
	var base_fog_on: bool = env9.fog_enabled
	var base_fog_begin: float = env9.fog_depth_begin
	var base_fog_end: float = env9.fog_depth_end
	var base_shadow_on: bool = game.sun_light_node.shadow_enabled
	game._apply_preset_values("vlow")
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(vp9.scaling_3d_scale, base_scale) and env9.fog_enabled == base_fog_on and is_equal_approx(env9.fog_depth_begin, base_fog_begin) and is_equal_approx(env9.fog_depth_end, base_fog_end) and game.sun_light_node.shadow_enabled == base_shadow_on, "renderer apply OFF leaves scaling/fog/shadow untouched")
	game.renderer_preset_apply_enabled = true
	for pname in ["vlow", "low", "medium", "high", "ultra"]:
		game._apply_preset_values(pname)
		game._apply_preset_to_render_nodes()
		var prow: Dictionary = game.QUALITY_PRESET_VALUES[pname]
		var pfar: float = float(prow["view"]) * 128.0
		# Godot clamps scaling_3d_scale readback at 2.0 (probed headless in
		# batch 9); ultra pr=2.5 therefore reads back 2.0. The code applies
		# pr directly with no inherited cap — this expects the engine clamp.
		expect(is_equal_approx(vp9.scaling_3d_scale, minf(float(prow["pr"]), 2.0)), "renderer apply " + pname + ": 3D scaling = pr (Godot-clamped at 2.0)")
		expect(env9.fog_enabled and is_equal_approx(env9.fog_depth_begin, pfar * 0.45) and is_equal_approx(env9.fog_depth_end, pfar * 0.95), "renderer apply " + pname + ": fog near/far from view*128")
		expect(game.sun_light_node.shadow_enabled == (int(prow["shadow"]) > 0), "renderer apply " + pname + ": sun shadow_enabled follows shadow>0")
	game.preset_pr = 1.25
	game.preset_view = 5
	game.preset_shadow = 512
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(vp9.scaling_3d_scale, 1.25) and game.sun_light_node.shadow_enabled == true and is_equal_approx(env9.fog_depth_end, 608.0) and is_equal_approx(env9.fog_depth_begin, 288.0), "renderer apply custom pr1.25/view5/shadow512")
	game.preset_shadow = 0
	game._apply_preset_to_render_nodes()
	expect(game.sun_light_node.shadow_enabled == false, "renderer apply custom shadow0 disables sun shadows")
	game.renderer_preset_apply_enabled = false
	# Batch 19 (#11 slice 2): preset fx drives rain visible count only
	# through the same default-OFF gated path (source part-001.txt:4393).
	var wt19 = load("res://scripts/stage2/weather_tab.gd").new()
	root.add_child(wt19)
	await physics_frame
	game.weather_tab = wt19
	wt19.set_fx_scale(1.0)
	game.preset_fx = 0.3
	game._apply_preset_to_render_nodes()
	expect(wt19._rain_mesh.multimesh.visible_instance_count == 1200, "renderer fx OFF leaves rain visible count untouched at preset fx 0.3")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(wt19._rain_mesh.multimesh.visible_instance_count == 360, "renderer fx ON applies preset fx 0.3 as 360 visible rain instances")
	game.renderer_preset_apply_enabled = false
	game.weather_tab = null
	wt19.queue_free()
	game.preset_fx = 0.6
	# Batch 20 (#11 slice 3): preset shadow resolution maps onto Godot's
	# global directional shadow atlas behind the same default-OFF gate
	# (source part-001.txt:4392, under S.shadow>0). ProjectSettings
	# readback only; no visual/device claim.
	var ps_size_key := "rendering/lights_and_shadows/directional_shadow/size"
	var ps_mobile_key := "rendering/lights_and_shadows/directional_shadow/size.mobile"
	var base_ps_size: int = int(ProjectSettings.get_setting(ps_size_key))
	var base_ps_mobile: int = int(ProjectSettings.get_setting(ps_mobile_key))
	game.preset_shadow = 1024
	game._apply_preset_to_render_nodes()
	expect(int(ProjectSettings.get_setting(ps_size_key)) == base_ps_size and int(ProjectSettings.get_setting(ps_mobile_key)) == base_ps_mobile, "renderer shadow OFF leaves directional shadow size settings untouched at preset shadow 1024")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(int(ProjectSettings.get_setting(ps_size_key)) == 1024 and int(ProjectSettings.get_setting(ps_mobile_key)) == 1024, "renderer shadow ON applies preset shadow 1024 to both directional shadow size settings")
	game.preset_shadow = 0
	game._apply_preset_to_render_nodes()
	expect(int(ProjectSettings.get_setting(ps_size_key)) == 1024 and int(ProjectSettings.get_setting(ps_mobile_key)) == 1024, "renderer shadow 0 leaves directional shadow size settings untouched")
	game.preset_shadow = 2048
	game._apply_preset_to_render_nodes()
	expect(int(ProjectSettings.get_setting(ps_size_key)) == 2048 and int(ProjectSettings.get_setting(ps_mobile_key)) == 2048, "renderer shadow ON applies preset shadow 2048 to both directional shadow size settings")
	game.renderer_preset_apply_enabled = false
	ProjectSettings.set_setting(ps_size_key, base_ps_size)
	ProjectSettings.set_setting(ps_mobile_key, base_ps_mobile)
	RenderingServer.directional_shadow_atlas_set_size(base_ps_size, true)
	game.preset_shadow = 1024
	# Batch 22 (#11 slice 5): preset veg drives the chunk-detail rock
	# scatter density through the same default-OFF gated path (source
	# pump part-001.txt:268,270 -> scatter part-000.txt:661
	# floor(260*veg); Godot fields.rocks_for already carries the same
	# formula/filter, production called it with hardcoded 1.0). Live
	# count probe on cell (0,30): veg 1.0 -> 103 rocks, 0.6 -> 65, 0 -> 0
	# (headless probe outside the counted runs). No visual/device claim.
	var detail22 = load("res://scripts/source_chunk_detail_v84.gd").new()
	game._source_chunk_detail_v84 = detail22
	expect(is_equal_approx(detail22.vegetation_density, 1.0), "chunk detail vegetation density defaults to the pre-existing hardcoded 1.0")
	game.preset_veg = 0.0
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(detail22.vegetation_density, 1.0), "renderer veg OFF leaves chunk detail vegetation density untouched at preset veg 0")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(detail22.vegetation_density, 0.0), "renderer veg ON applies preset veg 0 to chunk detail vegetation density")
	game.preset_veg = 0.6
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(detail22.vegetation_density, 0.6), "renderer veg ON applies preset veg 0.6 to chunk detail vegetation density")
	if detail22.configure(Vector2(28, -607)):
		var rocks06: int = detail22.fields.rocks_for(0, 30, 128.0, detail22.vegetation_density).size() / 5
		expect(rocks06 == 65, "veg 0.6 density yields 65 scatter rocks on probe cell (0,30)")
		detail22.set_vegetation_density(1.0)
		var rocks10: int = detail22.fields.rocks_for(0, 30, 128.0, detail22.vegetation_density).size() / 5
		expect(rocks10 == 103, "veg 1.0 density yields 103 scatter rocks on probe cell (0,30)")
		detail22.set_vegetation_density(0.0)
		expect(detail22.fields.rocks_for(0, 30, 128.0, detail22.vegetation_density).size() == 0, "veg 0 density yields no scatter rocks")
	else:
		expect(false, "chunk detail configure for veg count probe")
	game.renderer_preset_apply_enabled = false
	game._source_chunk_detail_v84 = null
	game.preset_veg = 0.6

	
	# Batch 116 (#11 slice 8): preset wq drives the water-wave count
	# through the same default-OFF gated path (source applySettings
	# U.uWaves.value=S.wq at part-001.txt:4393; PRESETS wq 1/1/2/3/4;
	# water loop breaks at fi>=uWaves part-000.txt:1912-1916). Godot
	# production builds no water material yet, so the seam defaults
	# null and a fake bare ShaderMaterial proves the gated write only
	# (no-shader parameters store/read back headless-probed). No
	# visual claim; prior state restored after.
	var wq116 := ShaderMaterial.new()
	wq116.set_shader_parameter("u_waves", -1)
	expect(game.water_material_v116 == null, "renderer wq production seam defaults null (no water material built yet)")
	game.water_material_v116 = wq116
	game.preset_wq = 3
	game._apply_preset_to_render_nodes()
	expect(game.renderer_preset_apply_enabled == false and int(wq116.get_shader_parameter("u_waves")) == -1, "renderer wq OFF leaves water u_waves sentinel untouched at preset wq 3")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(int(wq116.get_shader_parameter("u_waves")) == 3, "renderer wq ON applies preset wq 3 to water u_waves")
	expect(game.preset_wq == 3, "renderer wq ON leaves the preset wq value itself unchanged")
	game.preset_wq = 1
	game._apply_preset_to_render_nodes()
	expect(int(wq116.get_shader_parameter("u_waves")) == 1, "renderer wq ON applies manual preset wq 1")
	game.preset_wq = 4
	game._apply_preset_to_render_nodes()
	expect(int(wq116.get_shader_parameter("u_waves")) == 4, "renderer wq ON applies manual preset wq 4")
	game.preset_wq = 2
	game._apply_preset_to_render_nodes()
	expect(int(wq116.get_shader_parameter("u_waves")) == 2, "renderer wq ON applies manual preset wq 2")
	game._apply_preset_values("ultra")
	game._apply_preset_to_render_nodes()
	expect(game.preset_wq == 4, "renderer wq preset ultra sets preset wq 4")
	expect(int(wq116.get_shader_parameter("u_waves")) == 4, "renderer wq ON applies preset ultra wq 4 to water u_waves")
	game._apply_preset_values("vlow")
	game._apply_preset_to_render_nodes()
	expect(game.preset_wq == 1, "renderer wq preset vlow sets preset wq 1")
	expect(int(wq116.get_shader_parameter("u_waves")) == 1, "renderer wq ON applies preset vlow wq 1 to water u_waves")
	game.water_material_v116 = null
	game.preset_wq = 3
	game._apply_preset_to_render_nodes()
	expect(game.water_material_v116 == null and game.preset_wq == 3, "renderer wq ON with null seam is a no-op keeping the preset value")
	game.water_material_v116 = wq116
	game.renderer_preset_apply_enabled = false
	game.preset_wq = 4
	game._apply_preset_to_render_nodes()
	expect(int(wq116.get_shader_parameter("u_waves")) == 1, "renderer wq OFF again leaves the last applied u_waves untouched")
	game.water_material_v116 = null
	game.preset_wq = 2
	expect(game.renderer_preset_apply_enabled == false, "renderer wq restoration leaves the applicator switch OFF")
	expect(game.water_material_v116 == null, "renderer wq restoration leaves the production seam null")
	expect(game.preset_wq == 2, "renderer wq restoration leaves preset wq at the medium default 2")
	# Batch 117 (#11 slice 9): pop has no renderer-applicator line
	# (source applySettings part-001:4388-4398 assigns pr/view/shadow/
	# wq/fx/veg only; S.pop is read at use sites). Godot proof: preset
	# pop values feed the fauna POP() factor _fauna_pop_v70 (source
	# part-002:1360) at the preset boundaries, and the gated applicator
	# neither consumes nor rewrites preset_pop. The fauna live tick's
	# preset_pop default itself was wired in batch 115.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "renderer pop preset ultra sets preset pop 1.0")
	expect(is_equal_approx(game._fauna_pop_v70(game.preset_pop), 1.0), "renderer pop ultra feeds fauna POP factor 1.0")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "renderer pop preset vlow sets preset pop 0.35")
	expect(is_equal_approx(game._fauna_pop_v70(game.preset_pop), 0.6), "renderer pop vlow feeds fauna POP factor 0.6")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "renderer pop preset low sets preset pop 0.4")
	expect(is_equal_approx(game._fauna_pop_v70(game.preset_pop), 0.6), "renderer pop low feeds fauna POP factor 0.6")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "renderer pop preset medium sets preset pop 0.7")
	expect(is_equal_approx(game._fauna_pop_v70(game.preset_pop), 1.0), "renderer pop medium feeds fauna POP factor 1.0")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "renderer pop preset high sets preset pop 1.0")
	expect(is_equal_approx(game._fauna_pop_v70(game.preset_pop), 1.0), "renderer pop high feeds fauna POP factor 1.0")
	expect(is_equal_approx(game._fauna_pop_v70(0.5), 1.0), "renderer pop boundary 0.5 is not below the POP threshold")
	expect(is_equal_approx(game._fauna_pop_v70(0.49), 0.6), "renderer pop boundary 0.49 is below the POP threshold")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "renderer pop OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "renderer pop ON applicator leaves preset pop itself unchanged (no source pop line)")
	expect(game.water_material_v116 == null, "renderer pop ON applicator creates no water seam")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "renderer pop restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 118 (#11 pop use site): village stall count nSt =
	# S.pop > 0.5 ? 3 : 2 (source part-001:1359, first remaining pop
	# use site named in the batch-117 tail). Pure decision helper
	# _village_stall_count_v118 beside _fauna_pop_v70; no Godot village
	# builder consumes it yet and no switch is consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "village stall preset ultra sets preset pop 1.0")
	expect(game._village_stall_count_v118(game.preset_pop) == 3, "village stall ultra pop 1.0 gives 3 stalls")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "village stall preset vlow sets preset pop 0.35")
	expect(game._village_stall_count_v118(game.preset_pop) == 2, "village stall vlow pop 0.35 gives 2 stalls")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "village stall preset low sets preset pop 0.4")
	expect(game._village_stall_count_v118(game.preset_pop) == 2, "village stall low pop 0.4 gives 2 stalls")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "village stall preset medium sets preset pop 0.7")
	expect(game._village_stall_count_v118(game.preset_pop) == 3, "village stall medium pop 0.7 gives 3 stalls")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "village stall preset high sets preset pop 1.0")
	expect(game._village_stall_count_v118(game.preset_pop) == 3, "village stall high pop 1.0 gives 3 stalls")
	expect(game._village_stall_count_v118(0.5) == 2, "village stall boundary 0.5 is not above the threshold")
	expect(game._village_stall_count_v118(0.51) == 3, "village stall boundary 0.51 is above the threshold")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "village stall OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "village stall ON applicator leaves preset pop itself unchanged")
	expect(game._village_stall_count_v118(game.preset_pop) == 2, "village stall ON applicator does not change the stall count for pop 0.35")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "village stall restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 119 (#11 pop use site): village villager count nv =
	# min(total, max(6, round(total * S.pop * 0.45))) where total is
	# the sum of house caps (source part-001:1398, second remaining
	# pop use site named in the batch-118 tail, in source order after
	# the stall count at :1359). Pure decision helper
	# _village_villager_count_v119 beside _village_stall_count_v118;
	# no Godot village builder consumes it yet and no switch is
	# consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "village villager preset ultra sets preset pop 1.0")
	expect(game._village_villager_count_v119(40, game.preset_pop) == 18, "village villager ultra pop 1.0 total 40 gives 18 villagers")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "village villager preset vlow sets preset pop 0.35")
	expect(game._village_villager_count_v119(40, game.preset_pop) == 6, "village villager vlow pop 0.35 total 40 gives 6 villagers")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "village villager preset low sets preset pop 0.4")
	expect(game._village_villager_count_v119(40, game.preset_pop) == 7, "village villager low pop 0.4 total 40 gives 7 villagers")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "village villager preset medium sets preset pop 0.7")
	expect(game._village_villager_count_v119(40, game.preset_pop) == 13, "village villager medium pop 0.7 total 40 gives 13 villagers")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "village villager preset high sets preset pop 1.0")
	expect(game._village_villager_count_v119(40, game.preset_pop) == 18, "village villager high pop 1.0 total 40 gives 18 villagers")
	expect(game._village_villager_count_v119(20, 0.35) == 6, "village villager floor 6 applies when rounding gives 3 at total 20 pop 0.35")
	expect(game._village_villager_count_v119(4, 1.0) == 4, "village villager cap total applies below the floor at total 4 pop 1.0")
	expect(game._village_villager_count_v119(30, 1.0) == 14, "village villager half-up rounding gives 14 at total 30 pop 1.0")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "village villager OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._village_villager_count_v119(40, game.preset_pop) == 6, "village villager ON applicator leaves preset pop and count unchanged for pop 0.35 total 40")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "village villager restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 120 (#11 pop use site): village corral horses. After
	# a placed corral/fallback fence the source always makes one
	# horse and a second only when S.pop > 0.5 (source
	# part-001:1410-1411 and :1423-1424, next pop use site named in
	# the batch-119 tail, in source order after the villager count
	# at :1398). Pure decision helper _village_corral_horse_count_v120
	# beside _village_villager_count_v119 returns the placed-corral
	# horse total (1 or 2); no Godot village corral builder consumes
	# it yet and no switch is consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "village corral preset ultra sets preset pop 1.0")
	expect(game._village_corral_horse_count_v120(game.preset_pop) == 2, "village corral ultra pop 1.0 gives 2 horses")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "village corral preset vlow sets preset pop 0.35")
	expect(game._village_corral_horse_count_v120(game.preset_pop) == 1, "village corral vlow pop 0.35 gives 1 horse")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "village corral preset low sets preset pop 0.4")
	expect(game._village_corral_horse_count_v120(game.preset_pop) == 1, "village corral low pop 0.4 gives 1 horse")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "village corral preset medium sets preset pop 0.7")
	expect(game._village_corral_horse_count_v120(game.preset_pop) == 2, "village corral medium pop 0.7 gives 2 horses")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "village corral preset high sets preset pop 1.0")
	expect(game._village_corral_horse_count_v120(game.preset_pop) == 2, "village corral high pop 1.0 gives 2 horses")
	expect(game._village_corral_horse_count_v120(0.5) == 1, "village corral boundary 0.5 adds no second horse")
	expect(game._village_corral_horse_count_v120(0.51) == 2, "village corral boundary 0.51 adds the second horse")
	expect(game._village_corral_horse_count_v120(0.0) == 1, "village corral zero pop still gives the always-placed first horse")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "village corral OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._village_corral_horse_count_v120(game.preset_pop) == 1, "village corral ON applicator leaves preset pop and count unchanged for pop 0.35")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "village corral restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 121 (#11 pop use site): city villager count nv =
	# min(tot, max(hs.length, round(90 * S.pop))) where tot is the sum
	# of residential caps and hs.length is the residential count
	# (source part-001:3321, next pop use site named in the batch-120
	# tail, in source order after the corral horses at :1411/:1424).
	# Pure decision helper _city_villager_count_v121 beside
	# _village_corral_horse_count_v120; no Godot city builder consumes
	# it yet and no switch is consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "city villager preset ultra sets preset pop 1.0")
	expect(game._city_villager_count_v121(120, 40, game.preset_pop) == 90, "city villager ultra pop 1.0 tot 120 res 40 gives 90 villagers")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "city villager preset vlow sets preset pop 0.35")
	expect(game._city_villager_count_v121(120, 40, game.preset_pop) == 40, "city villager vlow pop 0.35 tot 120 res 40 gives floor 40 villagers")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "city villager preset low sets preset pop 0.4")
	expect(game._city_villager_count_v121(120, 40, game.preset_pop) == 40, "city villager low pop 0.4 tot 120 res 40 gives floor 40 villagers")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "city villager preset medium sets preset pop 0.7")
	expect(game._city_villager_count_v121(120, 40, game.preset_pop) == 63, "city villager medium pop 0.7 tot 120 res 40 gives 63 villagers")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "city villager preset high sets preset pop 1.0")
	expect(game._city_villager_count_v121(120, 40, game.preset_pop) == 90, "city villager high pop 1.0 tot 120 res 40 gives 90 villagers")
	expect(game._city_villager_count_v121(120, 50, 0.35) == 50, "city villager residential floor 50 applies at pop 0.35")
	expect(game._city_villager_count_v121(30, 10, 1.0) == 30, "city villager cap tot 30 applies at pop 1.0")
	expect(game._city_villager_count_v121(200, 10, 0.41) == 37, "city villager rounding 36.9 to 37 at pop 0.41")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "city villager OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._city_villager_count_v121(120, 40, game.preset_pop) == 40, "city villager ON applicator leaves preset pop and count unchanged for pop 0.35")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "city villager restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 122 (#11 pop use site): open city shops nOpen =
	# max(6, round(16 * S.pop)) (source part-001:3325, next pop use
	# site named in the batch-121 tail, in source order after the
	# city villager count at :3321). Pure decision helper
	# _city_open_shop_count_v122 beside _city_villager_count_v121;
	# the stall loop, must/hm exceptions and shopkeeper creation are
	# not migrated here, no Godot city builder consumes it yet and
	# no switch is consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "city shops preset ultra sets preset pop 1.0")
	expect(game._city_open_shop_count_v122(game.preset_pop) == 16, "city shops ultra pop 1.0 gives 16 open shops")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "city shops preset vlow sets preset pop 0.35")
	expect(game._city_open_shop_count_v122(game.preset_pop) == 6, "city shops vlow pop 0.35 gives floor 6 open shops")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "city shops preset low sets preset pop 0.4")
	expect(game._city_open_shop_count_v122(game.preset_pop) == 6, "city shops low pop 0.4 gives floor 6 open shops")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "city shops preset medium sets preset pop 0.7")
	expect(game._city_open_shop_count_v122(game.preset_pop) == 11, "city shops medium pop 0.7 gives 11 open shops")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "city shops preset high sets preset pop 1.0")
	expect(game._city_open_shop_count_v122(game.preset_pop) == 16, "city shops high pop 1.0 gives 16 open shops")
	expect(game._city_open_shop_count_v122(0.35) == 6, "city shops floor 6 applies at pop 0.35")
	expect(game._city_open_shop_count_v122(0.0) == 6, "city shops floor 6 applies at pop 0")
	expect(game._city_open_shop_count_v122(0.41) == 7, "city shops rounding 6.56 to 7 at pop 0.41")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "city shops OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._city_open_shop_count_v122(game.preset_pop) == 6, "city shops ON applicator leaves preset pop and count unchanged for pop 0.35")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "city shops restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 123 (#11 pop use site): skeleton-animation budget
	# MAXA = (FRAME4.vl and V4ON('npc4')) ? 5 : S.pop < 0.6
	# ? 8 : 14 (source part-001:4332, next pop use site named
	# in the batch-122 tail, in source order after the open
	# city shops at :3325, inside updateVillages near-scan).
	# Pure decision helper _skeleton_animation_budget_v123
	# beside _city_open_shop_count_v122; the caller supplies
	# the npc4 conjunction, and the near-scan loop, skel
	# assignment and G2V cap-6 pass are not migrated here,
	# no Godot near-scan consumes it yet and no switch is
	# consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "skeleton budget preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "skeleton budget ultra pop 1.0 without npc4 gives 14")
	game._apply_preset_values("vlow")
	expect(is_equal_approx(game.preset_pop, 0.35), "skeleton budget preset vlow sets preset pop 0.35")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 8, "skeleton budget vlow pop 0.35 gives 8")
	game._apply_preset_values("low")
	expect(is_equal_approx(game.preset_pop, 0.4), "skeleton budget preset low sets preset pop 0.4")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 8, "skeleton budget low pop 0.4 gives 8")
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7), "skeleton budget preset medium sets preset pop 0.7")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "skeleton budget medium pop 0.7 gives 14")
	game._apply_preset_values("high")
	expect(is_equal_approx(game.preset_pop, 1.0), "skeleton budget preset high sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "skeleton budget high pop 1.0 gives 14")
	expect(game._skeleton_animation_budget_v123(0.6, false) == 14, "skeleton budget threshold pop 0.6 gives 14")
	expect(game._skeleton_animation_budget_v123(0.0, false) == 8, "skeleton budget pop 0 gives 8")
	expect(game._skeleton_animation_budget_v123(1.0, true) == 5, "skeleton budget npc4 cap gives 5 at pop 1.0")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35), "skeleton budget OFF applicator leaves preset pop unchanged")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 8, "skeleton budget ON applicator leaves preset pop and budget unchanged for pop 0.35")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7), "skeleton budget restoration leaves switch OFF and preset pop at medium default 0.7")
	# Batch 124 (#11 near-scan skel slice): the skel assignment
	# loop right after MAXA on source part-001:4332:
	# for (i = 0; i < near.length && i < MAXA; i++) near[i][1].skel = true.
	# Pure decision helper _near_skel_selection_v124 beside
	# _skeleton_animation_budget_v123; caller supplies sorted
	# near count and MAXA; collection/sort/dead/sleeping/40m
	# gate, actual skel writes, G2V cap-6 stamp and NPCF are
	# not migrated here, no Godot near-scan consumes it yet,
	# no switch consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "near skel preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "near skel budget ultra pop 1.0 without npc4 gives 14")
	var sel124: Array = game._near_skel_selection_v124(20, 14)
	expect(sel124.size() == 20, "near skel selection for 20 near entries has 20 flags")
	expect(sel124[0] == true, "near skel first nearest entry selected at MAXA 14")
	expect(sel124[13] == true and sel124[14] == false, "near skel boundary index 13 selected and 14 not at MAXA 14")
	expect(sel124[19] == false, "near skel last entry not selected at MAXA 14")
	var sel124_small: Array = game._near_skel_selection_v124(3, 14)
	expect(sel124_small.size() == 3 and sel124_small[2] == true, "near skel all 3 entries selected when near count below MAXA 14")
	expect(game._near_skel_selection_v124(0, 14).size() == 0, "near skel empty near list gives empty selection")
	expect(game._near_skel_selection_v124(14, 14)[13] == true, "near skel exact-count list last entry selected at MAXA 14")
	expect(game._near_skel_selection_v124(15, 14)[14] == false, "near skel one-over list index 14 not selected at MAXA 14")
	expect(game._skeleton_animation_budget_v123(1.0, true) == 5, "near skel npc4 cap budget gives 5 at pop 1.0")
	expect(game._near_skel_selection_v124(20, 5)[4] == true and game._near_skel_selection_v124(20, 5)[5] == false, "near skel npc4 cap boundary selected through index 4 only")
	expect(game._skeleton_animation_budget_v123(0.35, false) == 8, "near skel low pop budget gives 8 at pop 0.35")
	expect(game._near_skel_selection_v124(20, 8)[7] == true and game._near_skel_selection_v124(20, 8)[8] == false, "near skel low-pop boundary selected through index 7 only")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._near_skel_selection_v124(20, game._skeleton_animation_budget_v123(game.preset_pop, false))[8] == false, "near skel ON applicator leaves preset pop and selection unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._near_skel_selection_v124(20, 14).size() == 20, "near skel restoration leaves switch OFF preset pop medium 0.7")
	# Batch 125 (#11 near-scan G2V slice): the G2V stamp pass
	# right after the skel loop on source part-001:4332:
	# const g2n = G2V('npc'); if (g2n) for (i = 0; i < near.length
	# and i < 6; i++) near[i][1].__g2f = NPCF. Pure decision
	# helper _near_g2v_selection_v125 beside
	# _near_skel_selection_v124; caller supplies sorted near
	# count and g2n; evaluating G2V (part-000:15), actual
	# __g2f writes, NPCF, collection/sort and skel writes are
	# not migrated here, no Godot near-scan consumes it yet,
	# no switch consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "near g2v preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "near g2v budget ultra pop 1.0 without npc4 gives 14")
	expect(game._near_g2v_selection_v125(20, true).size() == 20, "near g2v selection for 20 near entries has 20 flags")
	expect(game._near_g2v_selection_v125(20, true)[0] == true, "near g2v first nearest entry stamped when g2n true")
	expect(game._near_g2v_selection_v125(20, true)[5] == true and game._near_g2v_selection_v125(20, true)[6] == false, "near g2v boundary index 5 stamped and 6 not at cap 6")
	expect(game._near_g2v_selection_v125(20, true)[19] == false, "near g2v last entry not stamped at cap 6")
	expect(game._near_g2v_selection_v125(3, true).size() == 3 and game._near_g2v_selection_v125(3, true)[2] == true, "near g2v all 3 entries stamped when near count below cap 6")
	expect(game._near_g2v_selection_v125(0, true).size() == 0, "near g2v empty near list gives empty selection")
	expect(game._near_g2v_selection_v125(6, true)[5] == true, "near g2v exact-count list last entry stamped at cap 6")
	expect(game._near_g2v_selection_v125(7, true)[6] == false, "near g2v one-over list index 6 not stamped at cap 6")
	expect(game._near_g2v_selection_v125(20, false)[0] == false, "near g2v gate off stamps no first entry")
	expect(game._near_g2v_selection_v125(20, false)[5] == false, "near g2v gate off stamps no sixth entry")
	expect(game._near_g2v_selection_v125(20, false).size() == 20, "near g2v gate off selection still has 20 flags")
	expect(game._near_skel_selection_v124(20, 14)[13] == true, "near g2v skel chain budget 14 still selects index 13")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._near_g2v_selection_v125(20, true)[5] == true and game._near_g2v_selection_v125(20, true)[6] == false, "near g2v ON applicator leaves preset pop and selection unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._near_g2v_selection_v125(20, true).size() == 20 and game._near_g2v_selection_v125(20, true)[5] == true, "near g2v restoration leaves switch OFF preset pop medium 0.7")

	# Batch 126 (#11 near-scan NPCF/g2n slice): the NPCF counter
	# at source part-001:4331 (NPCF++ before collection) and
	# the downstream g2n throttling branch at :4335:
	# if (g2n and not angry and not talking and __g2f !== NPCF)
	# { k = dd < 30 ? 2 : dd < 80 ? 6 : 0; if (!k) hide and
	# continue; if ((NPCF + i) % k) continue; updateNPC(n,
	# dt * k); if (dd > 50 and visible) hide; continue; }.
	# Pure helpers _npcf_next_v126 and
	# _g2n_throttle_decision_v126 beside
	# _near_g2v_selection_v125; caller supplies flags, stamped
	# equality, dd, incremented NPCF and index; evaluating
	# G2V, record reads/writes, actual stamps, updateNPC,
	# visibility writes, collection/sort and skel writes are
	# not migrated here, no Godot near-scan consumes them yet,
	# no switch consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "npcf g2n preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "npcf g2n budget ultra pop 1.0 without npc4 gives 14")
	expect(game._npcf_next_v126(0) == 1, "npcf counter increments 0 to 1")
	expect(game._npcf_next_v126(41) == 42, "npcf counter increments 41 to 42")
	var dec126: Dictionary = game._g2n_throttle_decision_v126(true, false, false, false, 20.0, 42, 0)
	expect(dec126["applies"] == true and dec126["k"] == 2 and dec126["action"] == "update" and is_equal_approx(float(dec126["dt_factor"]), 2.0) and dec126["hide_after_update"] == false, "npcf g2n near eligible at dist 20 frame 42 index 0 updates with k 2")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, false, 20.0, 42, 1)
	expect(dec126["applies"] == true and dec126["k"] == 2 and dec126["action"] == "skip_continue", "npcf g2n near off-frame at dist 20 frame 42 index 1 skips with k 2")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, false, 30.0, 42, 0)
	expect(dec126["k"] == 6 and dec126["action"] == "update" and is_equal_approx(float(dec126["dt_factor"]), 6.0) and dec126["hide_after_update"] == false, "npcf g2n boundary dist 30 gives k 6 update without hide")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, false, 55.0, 42, 0)
	expect(dec126["k"] == 6 and dec126["action"] == "update" and dec126["hide_after_update"] == true, "npcf g2n dist 55 update hides after update")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, false, 60.0, 42, 1)
	expect(dec126["k"] == 6 and dec126["action"] == "skip_continue", "npcf g2n mid off-frame at dist 60 frame 42 index 1 skips with k 6")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, false, 80.0, 42, 0)
	expect(dec126["applies"] == true and dec126["k"] == 0 and dec126["action"] == "hide_continue", "npcf g2n boundary dist 80 hides and continues with k 0")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, false, 120.0, 42, 0)
	expect(dec126["k"] == 0 and dec126["action"] == "hide_continue", "npcf g2n far dist 120 hides and continues with k 0")
	dec126 = game._g2n_throttle_decision_v126(true, false, false, true, 20.0, 42, 0)
	expect(dec126["applies"] == false and dec126["action"] == "fallthrough", "npcf g2n stamped this frame falls through")
	expect(game._g2n_throttle_decision_v126(false, false, false, false, 20.0, 42, 0)["action"] == "fallthrough" and game._g2n_throttle_decision_v126(true, true, false, false, 20.0, 42, 0)["action"] == "fallthrough" and game._g2n_throttle_decision_v126(true, false, true, false, 20.0, 42, 0)["action"] == "fallthrough", "npcf g2n gate off angry or talking falls through")
	expect(game._near_skel_selection_v124(20, 14)[13] == true and game._near_g2v_selection_v125(20, true)[5] == true, "npcf g2n skel and g2v chain boundaries unchanged")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._npcf_next_v126(41) == 42 and game._g2n_throttle_decision_v126(true, false, false, false, 20.0, 42, 0)["action"] == "update", "npcf g2n ON applicator leaves preset pop counter and decision unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._npcf_next_v126(41) == 42, "npcf g2n restoration leaves switch OFF preset pop medium 0.7")

	# Batch 127 (#11 near-scan downstream branches slice): the
	# per-NPC branches after the batch-126 g2n fallthrough at
	# source part-001:4336-4338: if (FRAME4.lw and V4ON('npc4'))
	# { if (dd > 35 and not angry/talking) { k = dd > 90 ? 5 : 3;
	# if ((NPCF+i)%k) continue; updateNPC(n, dt*k); continue; } }
	# if (v.city) { if (dd > 70) { if ((NPCF+i)%3) continue;
	# updateNPC(n, dt*3); continue; } } updateNPC(n, dt).
	# Pure helper _npc_downstream_decision_v127 after
	# _g2n_throttle_decision_v126; caller supplies the npc4
	# conjunction, angry/talking flags, city flag, dd,
	# incremented NPCF and index; evaluating FRAME4/V4ON,
	# record reads/writes, actual updateNPC calls, qO npcN
	# counting, collection/sort and skel/__g2f writes are
	# not migrated here, no Godot near-scan consumes it yet,
	# no switch consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "npc downstream preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "npc downstream budget ultra pop 1.0 without npc4 gives 14")
	var dec127: Dictionary = game._npc_downstream_decision_v127(true, false, false, false, 40.0, 42, 0)
	expect(dec127["branch"] == "npc4" and dec127["k"] == 3 and dec127["action"] == "update" and is_equal_approx(float(dec127["dt_factor"]), 3.0), "npc downstream eligible at dist 40 frame 42 index 0 updates npc4 k 3")
	dec127 = game._npc_downstream_decision_v127(true, false, false, false, 40.0, 42, 1)
	expect(dec127["branch"] == "npc4" and dec127["k"] == 3 and dec127["action"] == "skip_continue", "npc downstream off-frame at dist 40 frame 42 index 1 skips npc4 k 3")
	dec127 = game._npc_downstream_decision_v127(true, false, false, false, 90.0, 42, 0)
	expect(dec127["branch"] == "npc4" and dec127["k"] == 3 and dec127["action"] == "update", "npc downstream boundary dist 90 gives npc4 k 3 update")
	dec127 = game._npc_downstream_decision_v127(true, false, false, false, 91.0, 42, 3)
	expect(dec127["branch"] == "npc4" and dec127["k"] == 5 and dec127["action"] == "update" and is_equal_approx(float(dec127["dt_factor"]), 5.0), "npc downstream far dist 91 frame 42 index 3 updates npc4 k 5")
	dec127 = game._npc_downstream_decision_v127(true, false, false, false, 91.0, 42, 0)
	expect(dec127["branch"] == "npc4" and dec127["k"] == 5 and dec127["action"] == "skip_continue", "npc downstream far off-frame at dist 91 frame 42 index 0 skips npc4 k 5")
	dec127 = game._npc_downstream_decision_v127(false, false, false, true, 100.0, 42, 0)
	expect(dec127["branch"] == "city" and dec127["k"] == 3 and dec127["action"] == "update", "npc downstream npc4 gate off falls to city k 3 update at dist 100")
	dec127 = game._npc_downstream_decision_v127(true, true, false, true, 100.0, 42, 0)
	expect(dec127["branch"] == "city" and dec127["k"] == 3 and dec127["action"] == "update", "npc downstream angry falls through npc4 to city k 3 update")
	dec127 = game._npc_downstream_decision_v127(true, false, false, false, 35.0, 42, 0)
	expect(dec127["branch"] == "default" and dec127["k"] == 1 and dec127["action"] == "update" and is_equal_approx(float(dec127["dt_factor"]), 1.0), "npc downstream boundary dist 35 falls to default update")
	dec127 = game._npc_downstream_decision_v127(false, false, false, true, 70.0, 42, 0)
	expect(dec127["branch"] == "default" and dec127["k"] == 1 and dec127["action"] == "update", "npc downstream boundary city dist 70 falls to default update")
	dec127 = game._npc_downstream_decision_v127(false, false, false, true, 71.0, 42, 0)
	expect(dec127["branch"] == "city" and dec127["k"] == 3 and dec127["action"] == "update" and is_equal_approx(float(dec127["dt_factor"]), 3.0), "npc downstream city dist 71 frame 42 index 0 updates city k 3")
	dec127 = game._npc_downstream_decision_v127(false, false, false, true, 71.0, 42, 1)
	expect(dec127["branch"] == "city" and dec127["k"] == 3 and dec127["action"] == "skip_continue", "npc downstream city off-frame at dist 71 frame 42 index 1 skips city k 3")
	dec127 = game._npc_downstream_decision_v127(false, false, false, false, 120.0, 42, 0)
	expect(dec127["branch"] == "default" and dec127["k"] == 1 and dec127["action"] == "update", "npc downstream non-city far without npc4 updates default k 1")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._npc_downstream_decision_v127(true, false, false, false, 40.0, 42, 0)["action"] == "update" and game._npc_downstream_decision_v127(true, false, false, false, 40.0, 42, 0)["branch"] == "npc4", "npc downstream ON applicator leaves preset pop and decision unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._npcf_next_v126(41) == 42, "npc downstream restoration leaves switch OFF preset pop medium 0.7")

	# Batch 128 (#11 near-scan collection/sort slice): the
	# collection loop and sort at source part-001:4331-4332:
	# NPCF++; const near = []; for (n of NPCS) { n.skel =
	# false; if (dead/sleeping) continue; dd = hypot to
	# player; if (dd < 40) near.push([dd, n]); } near.sort
	# by dd ascending before MAXA. Pure helper
	# _near_collection_v128 after _npc_downstream_decision
	# _v127; caller supplies candidate dictionaries with
	# dead/sleeping flags, caller-computed dd and opaque
	# id; receiving sorted near entries and skel_reset
	# count over every candidate, as source resets skel
	# before skip/gate. Record reads/writes, actual skel
	# writes, G2V stamps, updateNPC consumption and stall
	# loop :3326 are not migrated here, no Godot near-scan
	# consumes it yet, no switch consulted or lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "near collection preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "near collection budget ultra pop 1.0 without npc4 gives 14")
	var cand128: Array = [{"id": "a30", "dead": false, "sleeping": false, "dist": 30.0}, {"id": "b10", "dead": false, "sleeping": false, "dist": 10.0}, {"id": "c399", "dead": false, "sleeping": false, "dist": 39.9}, {"id": "d40", "dead": false, "sleeping": false, "dist": 40.0}, {"id": "edead5", "dead": true, "sleeping": false, "dist": 5.0}, {"id": "fsleep6", "dead": false, "sleeping": true, "dist": 6.0}, {"id": "g50", "dead": false, "sleeping": false, "dist": 50.0}]
	var coll128: Dictionary = game._near_collection_v128(cand128)
	var near128v: Array = coll128["near"]
	expect(near128v.size() == 3 and near128v[0]["id"] == "b10" and near128v[1]["id"] == "a30" and near128v[2]["id"] == "c399", "near collection sorts below-40 alive entries ascending b10 a30 c399")
	expect(is_equal_approx(float(near128v[0]["dist"]), 10.0) and is_equal_approx(float(near128v[1]["dist"]), 30.0) and is_equal_approx(float(near128v[2]["dist"]), 39.9), "near collection dists ascending 10 30 39.9")
	expect(int(coll128["skel_reset_count"]) == 7, "near collection skel reset count covers every candidate incl dead sleeping far")
	expect(game._near_collection_v128([{"id": "d40", "dead": false, "sleeping": false, "dist": 40.0}])["near"].is_empty(), "near collection boundary dist 40 excluded")
	expect(game._near_collection_v128([{"id": "edead5", "dead": true, "sleeping": false, "dist": 5.0}])["near"].is_empty(), "near collection dead nearest excluded")
	expect(game._near_collection_v128([{"id": "fsleep6", "dead": false, "sleeping": true, "dist": 6.0}])["near"].is_empty(), "near collection sleeping excluded")
	var tie128: Array = game._near_collection_v128([{"id": "t1", "dead": false, "sleeping": false, "dist": 20.0}, {"id": "t2", "dead": false, "sleeping": false, "dist": 10.0}, {"id": "t3", "dead": false, "sleeping": false, "dist": 20.0}])["near"]
	expect(tie128.size() == 3 and tie128[0]["id"] == "t2" and tie128[1]["id"] == "t1" and tie128[2]["id"] == "t3", "near collection ties keep input order t2 t1 t3")
	var empty128: Dictionary = game._near_collection_v128([])
	expect(empty128["near"].is_empty() and int(empty128["skel_reset_count"]) == 0, "near collection empty input gives empty near and zero reset")
	expect(game._near_collection_v128([{"id": "f41", "dead": false, "sleeping": false, "dist": 41.0}, {"id": "f99", "dead": false, "sleeping": false, "dist": 99.0}])["near"].is_empty(), "near collection all far gives empty near")
	var single128: Array = game._near_collection_v128([{"id": "s12", "dead": false, "sleeping": false, "dist": 12.0}])["near"]
	expect(single128.size() == 1 and single128[0]["id"] == "s12" and is_equal_approx(float(single128[0]["dist"]), 12.0), "near collection single below 40 included")
	var cand20_128: Array = []
	for i128 in range(20):
		cand20_128.append({"id": str(i128), "dead": false, "sleeping": false, "dist": float(20 - i128)})
	var near20_128: Array = game._near_collection_v128(cand20_128)["near"]
	expect(near20_128.size() == 20 and near20_128[0]["id"] == "19" and is_equal_approx(float(near20_128[0]["dist"]), 1.0) and near20_128[19]["id"] == "0" and is_equal_approx(float(near20_128[19]["dist"]), 20.0), "near collection reversed 20 entries sort nearest first")
	var skel128: Array = game._near_skel_selection_v124(near20_128.size(), game._skeleton_animation_budget_v123(game.preset_pop, false))
	expect(skel128.size() == 20 and bool(skel128[13]) == true and bool(skel128[14]) == false, "near collection feeds skel selection boundary index 13 true 14 false at budget 14")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	expect(is_equal_approx(game.preset_pop, 0.35) and game._near_collection_v128(cand128)["near"].size() == 3 and game._near_collection_v128(cand128)["near"][0]["id"] == "b10", "near collection ON applicator leaves preset pop and collection unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._npcf_next_v126(41) == 42 and game._near_collection_v128(cand128)["near"].size() == 3, "near collection restoration leaves switch OFF preset pop medium 0.7")


	# Batch 129 (#11 near-scan actual stamp writes slice):
	# the skel loop and G2V stamp pass at source
	# part-001:4332 right after MAXA: for i < near.length
	# and i < MAXA near[i].skel = true; const g2n =
	# G2V('npc'); if (g2n) for i < near.length and i < 6
	# near[i].__g2f = NPCF. Actual-write helper
	# _near_scan_stamp_writes_v129 after
	# _near_collection_v128; caller-owned near record
	# dictionaries are fully validated before any write,
	# masks come from batches 124/125 and npcf from the
	# batch-126 counter. Near records at/after MAXA get
	# skel = false for the near subset. All-candidate
	# reset, G2V evaluation, updateNPC consumption and
	# stall loop :3326 are not migrated here, no Godot
	# near-scan consumes it yet, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "near stamp writes preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "near stamp writes budget ultra pop 1.0 without npc4 gives 14")
	var recs129: Array = []
	for i129 in range(20):
		recs129.append({"id": str(i129), "skel": true, "__g2f": -1})
	var res129: Dictionary = game._near_scan_stamp_writes_v129(recs129, game._skeleton_animation_budget_v123(game.preset_pop, false), true, game._npcf_next_v126(41))
	expect(bool(res129.get("applied", false)) and int(res129.get("count", -1)) == 20 and int(res129.get("skel_true_count", -1)) == 14 and int(res129.get("stamped_count", -1)) == 6, "near stamp writes applied count 20 skel true 14 stamped 6 at npcf 42")
	expect(bool(recs129[0]["skel"]) and int(recs129[0]["__g2f"]) == 42, "near stamp writes first record skel true stamped frame 42")
	expect(bool(recs129[13]["skel"]) and bool(recs129[14]["skel"]) == false, "near stamp writes skel boundary index 13 true 14 false at budget 14")
	expect(int(recs129[5]["__g2f"]) == 42 and int(recs129[6]["__g2f"]) == -1, "near stamp writes stamp boundary index 5 stamped 6 unstamped")
	expect(bool(recs129[19]["skel"]) == false and int(recs129[19]["__g2f"]) == -1, "near stamp writes last record skel false unstamped")
	var recs3_129: Array = [{"id": "a", "skel": false, "__g2f": -1}, {"id": "b", "skel": false, "__g2f": -1}, {"id": "c", "skel": false, "__g2f": -1}]
	var res3_129: Dictionary = game._near_scan_stamp_writes_v129(recs3_129, 14, true, 42)
	expect(int(res3_129.get("skel_true_count", -1)) == 3 and int(recs3_129[2]["__g2f"]) == 42 and bool(recs3_129[2]["skel"]), "near stamp writes small list all skel true and stamped")
	var resempty129: Dictionary = game._near_scan_stamp_writes_v129([], 14, true, 42)
	expect(bool(resempty129.get("applied", false)) and int(resempty129.get("count", -1)) == 0 and int(resempty129.get("skel_true_count", -1)) == 0 and int(resempty129.get("stamped_count", -1)) == 0, "near stamp writes empty list applied zero counts")
	var recsg129: Array = [{"id": "a", "skel": false, "__g2f": -1}, {"id": "b", "skel": false, "__g2f": -1}, {"id": "c", "skel": false, "__g2f": -1}, {"id": "d", "skel": false, "__g2f": -1}, {"id": "e", "skel": false, "__g2f": -1}, {"id": "f", "skel": false, "__g2f": -1}, {"id": "g", "skel": false, "__g2f": -1}]
	var resg129: Dictionary = game._near_scan_stamp_writes_v129(recsg129, 5, false, 42)
	expect(bool(recs129[6]["skel"]) and int(recs129[6]["__g2f"]) == -1, "near stamp writes index 6 skel true but unstamped masks independent")
	expect(int(resg129.get("skel_true_count", -1)) == 5 and int(resg129.get("stamped_count", -1)) == 0 and int(recsg129[0]["__g2f"]) == -1 and int(recsg129[5]["__g2f"]) == -1 and bool(recsg129[4]["skel"]) and bool(recsg129[5]["skel"]) == false, "near stamp writes g2n false skel boundary 5 with no stamps")
	expect(int(res3_129.get("stamped_count", -1)) == 3 and int(recs3_129[0]["__g2f"]) == 42, "near stamp writes small list stamped count 3 first record frame 42")
	var recsbad129: Array = [{"id": "a", "skel": true, "__g2f": -1}, "not-a-record"]
	var resbad129: Dictionary = game._near_scan_stamp_writes_v129(recsbad129, 14, true, 42)
	expect(resbad129.is_empty() and bool(recsbad129[0]["skel"]) and int(recsbad129[0]["__g2f"]) == -1, "near stamp writes invalid record returns empty and writes nothing before it")
	var recsneg129: Array = [{"id": "a", "skel": true, "__g2f": -1}]
	var resneg129: Dictionary = game._near_scan_stamp_writes_v129(recsneg129, -1, true, 42)
	expect(resneg129.is_empty() and bool(recsneg129[0]["skel"]) and int(recsneg129[0]["__g2f"]) == -1, "near stamp writes negative maxa returns empty and writes nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var recson129: Array = [{"id": "a", "skel": false, "__g2f": -1}]
	game._near_scan_stamp_writes_v129(recson129, 14, true, 42)
	expect(is_equal_approx(game.preset_pop, 0.35) and bool(recson129[0]["skel"]) and int(recson129[0]["__g2f"]) == 42, "near stamp writes ON applicator leaves preset pop and writes unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._npcf_next_v126(41) == 42 and game._near_collection_v128(cand128)["near"].size() == 3, "near stamp writes restoration leaves switch OFF preset pop medium 0.7")

	# Batch 130 (#11 near-scan updateNPC consumption slice):
	# per-village NPC branches at source part-001:4335-4338
	# after the near-scan: g2n throttling, then npc4, city
	# and default updateNPC calls. Actual-consumption helper
	# _npc_update_consumption_v130 after batch 129; records
	# fully validated before any call or hide, decisions from
	# batches 126/127, upd130 is the caller updateNPC analogue.
	# G2V/FRAME4 evaluation, dd, production NPCS/L.npcs,
	# cityTick, qO counter and stall loop :3326 not migrated,
	# no production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "npc update consumption preset ultra sets preset pop 1.0")
	expect(game._skeleton_animation_budget_v123(game.preset_pop, false) == 14, "npc update consumption budget ultra pop 1.0 without npc4 gives 14")
	var calls130: Array = []
	var upd130 := func(rec130: Dictionary, scaled130: float):
		calls130.append([String(rec130.get("id", "")), scaled130])
	var recs130: Array = [
	{"id": "r0", "dist": 20.0, "__g2f": -1, "angry": false, "talking": false, "visible": true},
	{"id": "r1", "dist": 20.0, "__g2f": -1, "angry": false, "talking": false, "visible": true},
	{"id": "r2", "dist": 90.0, "__g2f": -1, "angry": false, "talking": false, "visible": true},
	{"id": "r3", "dist": 100.0, "__g2f": 42, "angry": false, "talking": false, "visible": true},
	{"id": "r4", "dist": 40.0, "__g2f": 42, "angry": false, "talking": false, "visible": true},
	{"id": "r5", "dist": 100.0, "__g2f": 42, "angry": false, "talking": false, "visible": true},
	{"id": "r6", "dist": 80.0, "__g2f": 42, "angry": true, "talking": false, "visible": true},
	{"id": "r7", "dist": 20.0, "__g2f": 42, "angry": false, "talking": false, "visible": true},
	{"id": "r8", "dist": 60.0, "__g2f": -1, "angry": false, "talking": false, "visible": true},
	{"id": "r9", "dist": 40.0, "__g2f": 42, "angry": false, "talking": false, "visible": true},
	{"id": "r10", "dist": 60.0, "__g2f": -1, "angry": false, "talking": false, "visible": true},
	{"id": "r11", "dist": 60.0, "__g2f": -1, "angry": false, "talking": false, "visible": true},
	{"id": "r12", "dist": 60.0, "__g2f": -1, "angry": false, "talking": false, "visible": true}]
	var res130: Dictionary = game._npc_update_consumption_v130(recs130, true, true, true, game._npcf_next_v126(41), 0.25, upd130)
	var branch130: Dictionary = res130.get("branch_update_counts", {})
	expect(bool(res130.get("applied", false)) and int(res130.get("count", -1)) == 13 and int(res130.get("update_count", -1)) == 6 and int(res130.get("skip_count", -1)) == 6 and int(res130.get("hide_count", -1)) == 2, "npc update consumption applied count 13 updates 6 skips 6 hides 2 at npcf 42")
	expect(int(branch130.get("g2n", -1)) == 2 and int(branch130.get("npc4", -1)) == 2 and int(branch130.get("city", -1)) == 1 and int(branch130.get("default", -1)) == 1, "npc update consumption branch updates g2n 2 npc4 2 city 1 default 1")
	expect(calls130.size() == 6 and String(calls130[0][0]) == "r0" and is_equal_approx(float(calls130[0][1]), 0.5) and String(calls130[5][0]) == "r12" and is_equal_approx(float(calls130[5][1]), 1.5), "npc update consumption calls order first r0 scaled 0.5 last r12 scaled 1.5")
	expect(bool(recs130[2]["visible"]) == false and bool(recs130[1]["visible"]), "npc update consumption far unstamped record hidden and no visible change on skip")
	expect(bool(recs130[12]["visible"]) == false and bool(recs130[0]["visible"]), "npc update consumption updated far record hidden after update and near record stays visible")
	expect(String(calls130[1][0]) == "r3" and is_equal_approx(float(calls130[1][1]), 1.25) and String(calls130[2][0]) == "r6" and is_equal_approx(float(calls130[2][1]), 0.75), "npc update consumption npc4 k5 scaled 1.25 and city k3 scaled 0.75 calls")
	expect(String(calls130[3][0]) == "r7" and is_equal_approx(float(calls130[3][1]), 0.25) and String(calls130[4][0]) == "r9" and is_equal_approx(float(calls130[4][1]), 0.75), "npc update consumption default scaled 0.25 and npc4 k3 scaled 0.75 calls")
	var resempty130: Dictionary = game._npc_update_consumption_v130([], true, true, true, 42, 0.25, upd130)
	var branche130: Dictionary = resempty130.get("branch_update_counts", {})
	expect(bool(resempty130.get("applied", false)) and int(resempty130.get("count", -1)) == 0 and int(resempty130.get("update_count", -1)) == 0 and int(resempty130.get("skip_count", -1)) == 0 and int(resempty130.get("hide_count", -1)) == 0 and int(branche130.get("default", -1)) == 0, "npc update consumption empty list applied zero counts")
	var recsg130: Array = [{"id": "g0", "dist": 20.0, "__g2f": -1, "visible": true}, {"id": "g1", "dist": 20.0, "__g2f": -1, "visible": true}]
	var resg130: Dictionary = game._npc_update_consumption_v130(recsg130, false, false, false, 42, 0.25, upd130)
	expect(int(resg130.get("update_count", -1)) == 2 and calls130.size() == 8 and String(calls130[6][0]) == "g0" and is_equal_approx(float(calls130[6][1]), 0.25) and String(calls130[7][0]) == "g1" and is_equal_approx(float(calls130[7][1]), 0.25) and bool(recsg130[0]["visible"]), "npc update consumption g2n false falls through to two default updates scaled 0.25")
	var recsbad130: Array = [{"id": "a", "dist": 20.0, "__g2f": -1, "visible": true}, {"id": "bad", "visible": true}]
	var resbad130: Dictionary = game._npc_update_consumption_v130(recsbad130, true, true, true, 42, 0.25, upd130)
	expect(resbad130.is_empty() and calls130.size() == 8 and bool(recsbad130[0]["visible"]), "npc update consumption record without dist returns empty and calls nothing before it")
	var recsinv130: Array = [{"id": "a", "dist": 20.0, "__g2f": -1, "visible": true}]
	var resinv130: Dictionary = game._npc_update_consumption_v130(recsinv130, true, true, true, 42, 0.25, Callable())
	expect(resinv130.is_empty() and calls130.size() == 8 and bool(recsinv130[0]["visible"]), "npc update consumption invalid callable returns empty and touches nothing")
	var recsneg130: Array = [{"id": "a", "dist": 20.0, "__g2f": -1, "visible": true}]
	var resneg130: Dictionary = game._npc_update_consumption_v130(recsneg130, true, true, true, 42, -0.25, upd130)
	expect(resneg130.is_empty() and calls130.size() == 8 and bool(recsneg130[0]["visible"]), "npc update consumption negative dt returns empty and calls nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var recson130: Array = [{"id": "on0", "dist": 20.0, "__g2f": 42, "visible": true}]
	var reson130: Dictionary = game._npc_update_consumption_v130(recson130, true, true, true, 42, 0.25, upd130)
	expect(is_equal_approx(game.preset_pop, 0.35) and int(reson130.get("update_count", -1)) == 1 and calls130.size() == 9 and String(calls130[8][0]) == "on0" and is_equal_approx(float(calls130[8][1]), 0.25), "npc update consumption ON applicator leaves preset pop and default update unchanged")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._skeleton_animation_budget_v123(game.preset_pop, false) == 14 and game._npcf_next_v126(41) == 42 and game._near_collection_v128(cand128)["near"].size() == 3 and int(res130.get("update_count", -1)) == 6, "npc update consumption restoration leaves switch OFF preset pop medium 0.7")

	# Batch 131 (#11 city stall loop slice): source
	# part-001:3325-3326 stall loop consuming nOpen.
	# Actual-consumption helper _city_stall_loop_v131
	# after batch 130; caller-owned stall records
	# fully validated before any call, n_open from
	# batch 122, mk131 is the caller makeNPC analogue.
	# Random house pick, makeNPC itself, production
	# L.stalls/L.houses, guards after :3326 and NPCK
	# rehome not migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "city stall loop preset ultra sets preset pop 1.0")
	expect(game._city_open_shop_count_v122(game.preset_pop) == 16, "city stall loop ultra pop shop count 16")
	var calls131: Array = []
	var created131: Array = []
	var mk131 := func(stall131: Dictionary):
		calls131.append(String(stall131.get("id", "")))
		var made131: Dictionary = {"id": String(stall131.get("id", "")), "type": String(stall131.get("type", ""))}
		created131.append(made131)
		return made131
	var mknull131 := func(stall131n: Dictionary):
		calls131.append(String(stall131n.get("id", "")))
		return null
	var stalls131: Array = [{"id": "s0", "type": "pottery", "deg": 342}, {"id": "s1", "type": "pottery", "deg": 198}, {"id": "s2", "type": "smith", "deg": 30}, {"id": "s3", "type": "cloth", "deg": 35}, {"id": "s4", "type": "spice", "deg": 33}, {"id": "s5", "type": "tools", "deg": 10}, {"id": "s6", "type": "fruit", "deg": 16}, {"id": "s7", "type": "general", "deg": 19}, {"id": "s8", "type": "bakery", "deg": 12}, {"id": "s9", "type": "pharm", "deg": 13}]
	var res131: Dictionary = game._city_stall_loop_v131(stalls131, 0.35, mk131)
	expect(bool(res131.get("applied", false)) and int(res131.get("count", -1)) == 10 and int(res131.get("n_open", -1)) == 6 and int(res131.get("opened_count", -1)) == 2 and int(res131.get("eligible_count", -1)) == 7 and int(res131.get("created_count", -1)) == 7, "city stall loop applied count 10 n_open 6 opened 2 eligible 7 created 7")
	expect(int(res131.get("must_count", -1)) == 4 and int(res131.get("hx_count", -1)) == 1 and int(res131.get("gated_count", -1)) == 2 and int(res131.get("horse_trader_count", -1)) == 1, "city stall loop must 4 hx 1 gated 2 horse trader 1")
	expect(calls131.size() == 7 and String(calls131[0]) == "s1" and String(calls131[6]) == "s9", "city stall loop calls size 7 first s1 last s9")
	expect(String(created131[0].get("id", "")) == "s1" and String(created131[0].get("job", "")) == "تاجر الخيل", "city stall loop hm pottery return gets horse trader job")
	expect(String(created131[1].get("id", "")) == "s2" and not created131[1].has("job"), "city stall loop smith return has no job")
	expect(not calls131.has("s0") and not calls131.has("s5") and not calls131.has("s8"), "city stall loop hx and gated stalls never called")
	var resempty131: Dictionary = game._city_stall_loop_v131([], 1.0, mk131)
	expect(bool(resempty131.get("applied", false)) and int(resempty131.get("count", -1)) == 0 and int(resempty131.get("n_open", -1)) == 16 and int(resempty131.get("opened_count", -1)) == 0 and int(resempty131.get("eligible_count", -1)) == 0 and int(resempty131.get("created_count", -1)) == 0 and int(resempty131.get("horse_trader_count", -1)) == 0 and calls131.size() == 7, "city stall loop empty list applied zero counts n_open 16")
	var resnull131: Dictionary = game._city_stall_loop_v131([{"id": "hn", "type": "pottery", "deg": 198}], 0.35, mknull131)
	expect(int(resnull131.get("eligible_count", -1)) == 1 and int(resnull131.get("created_count", -1)) == 0 and int(resnull131.get("horse_trader_count", -1)) == 0 and int(resnull131.get("opened_count", -1)) == 0 and calls131.size() == 8, "city stall loop hm null return eligible 1 created 0 horse 0 opened 0")
	var reshigh131: Dictionary = game._city_stall_loop_v131([{"id": "h0", "type": "tools", "deg": 10}, {"id": "h1", "type": "bakery", "deg": 12}], 1.0, mk131)
	expect(int(reshigh131.get("opened_count", -1)) == 2 and int(reshigh131.get("created_count", -1)) == 2 and calls131.size() == 10, "city stall loop high pop two non-must stalls both created opened 2")
	var resbad131: Dictionary = game._city_stall_loop_v131([{"id": "a", "type": "smith", "deg": 30}, {"id": "bad", "deg": 10}], 0.35, mk131)
	expect(resbad131.is_empty() and calls131.size() == 10, "city stall loop record without type returns empty and calls nothing")
	var resinv131: Dictionary = game._city_stall_loop_v131([{"id": "a", "type": "smith", "deg": 30}], 0.35, Callable())
	expect(resinv131.is_empty() and calls131.size() == 10, "city stall loop invalid callable returns empty and calls nothing")
	var resinf131: Dictionary = game._city_stall_loop_v131([{"id": "a", "type": "smith", "deg": 30}], INF, mk131)
	expect(resinf131.is_empty() and calls131.size() == 10, "city stall loop non-finite pop returns empty and calls nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var reson131: Dictionary = game._city_stall_loop_v131([{"id": "on0", "type": "smith", "deg": 30}], 0.35, mk131)
	expect(is_equal_approx(game.preset_pop, 0.35) and int(reson131.get("created_count", -1)) == 1 and calls131.size() == 11 and game._city_open_shop_count_v122(0.35) == 6, "city stall loop ON applicator leaves preset pop and creates one")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._city_open_shop_count_v122(game.preset_pop) == 11 and int(res131.get("created_count", -1)) == 7, "city stall loop restoration leaves switch OFF preset pop medium 0.7 shop count 11")

	# Batch 132 (#11 village occupancy slice): source
	# part-001:1399-1401 occupancy loops consuming
	# nv from batch 119. Actual-consumption helper
	# _village_occupancy_loop_v132 after batch 131;
	# caller-owned house records fully validated
	# before any call, mk132 is the caller makeNPC
	# analogue. Production L.houses, makeNPC itself,
	# stall keepers :1402, guards :1403 and L.stat
	# :1404 not migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0), "village occupancy preset ultra sets preset pop 1.0")
	expect(game._village_villager_count_v119(14, game.preset_pop) == 6, "village occupancy ultra pop villager count 6 for total 14")
	var calls132: Array = []
	var madehouses132: Array = []
	var mk132 := func(house132: Dictionary):
		calls132.append(String(house132.get("id", "")))
		var made132d: Dictionary = {"id": String(house132.get("id", "")), "cap": int(house132.get("cap", 0))}
		madehouses132.append(made132d)
		return made132d
	var mknull132 := func(house132n: Dictionary):
		calls132.append(String(house132n.get("id", "")))
		return null
	var houses132: Array = [{"id": "h0", "cap": 2}, {"id": "h1", "cap": 4}, {"id": "h2", "cap": 3}, {"id": "h3", "cap": 4}, {"id": "h4", "cap": 1}]
	var res132: Dictionary = game._village_occupancy_loop_v132(houses132, game.preset_pop, mk132)
	var asg132m: Array = res132.get("assignments", [])
	var occ132m: Array = res132.get("occupancy", [])
	expect(bool(res132.get("applied", false)) and int(res132.get("count", -1)) == 5 and int(res132.get("total_cap", -1)) == 14 and int(res132.get("nv", -1)) == 6 and int(res132.get("assigned_count", -1)) == 6, "village occupancy applied count 5 total 14 nv 6 assigned 6")
	expect(int(res132.get("first_count", -1)) == 5 and int(res132.get("second_count", -1)) == 1 and int(res132.get("created_count", -1)) == 6, "village occupancy first 5 second 1 created 6")
	expect(asg132m.size() == 6 and int(asg132m[0]) == 0 and int(asg132m[1]) == 1 and int(asg132m[2]) == 2 and int(asg132m[3]) == 3 and int(asg132m[4]) == 4 and int(asg132m[5]) == 1, "village occupancy assignments 0 1 2 3 4 then spare tie picks house 1")
	expect(occ132m.size() == 5 and int(occ132m[0]) == 1 and int(occ132m[1]) == 2 and int(occ132m[2]) == 1 and int(occ132m[3]) == 1 and int(occ132m[4]) == 1, "village occupancy occupancy counts 1 2 1 1 1")
	expect(calls132.size() == 6 and String(calls132[0]) == "h0" and String(calls132[5]) == "h1" and madehouses132.size() == 6 and String(madehouses132[0].get("id", "")) == "h0" and String(madehouses132[5].get("id", "")) == "h1" and int(madehouses132[5].get("cap", -1)) == 4, "village occupancy calls size 6 first h0 last h1 in assignment order")
	var houses132s: Array = [{"id": "t0", "cap": 2}, {"id": "t1", "cap": 4}, {"id": "t2", "cap": 3}]
	var res132s: Dictionary = game._village_occupancy_loop_v132(houses132s, 1.0, mk132)
	var asg132s: Array = res132s.get("assignments", [])
	var occ132s: Array = res132s.get("occupancy", [])
	expect(bool(res132s.get("applied", false)) and int(res132s.get("total_cap", -1)) == 9 and int(res132s.get("nv", -1)) == 6 and int(res132s.get("first_count", -1)) == 3 and int(res132s.get("second_count", -1)) == 3 and int(res132s.get("created_count", -1)) == 6 and asg132s.size() == 6 and int(asg132s[3]) == 1 and int(asg132s[4]) == 1 and int(asg132s[5]) == 2 and int(occ132s[1]) == 3 and int(occ132s[2]) == 2 and calls132.size() == 12 and String(calls132[11]) == "t2", "village occupancy second scenario spare picks 1 1 then 2 calls 12")
	var res132z: Dictionary = game._village_occupancy_loop_v132([{"id": "z0", "cap": 0}, {"id": "z1", "cap": 2}], 1.0, mk132)
	var asg132z: Array = res132z.get("assignments", [])
	var occ132z: Array = res132z.get("occupancy", [])
	expect(int(res132z.get("total_cap", -1)) == 2 and int(res132z.get("nv", -1)) == 2 and int(res132z.get("first_count", -1)) == 2 and int(res132z.get("second_count", -1)) == 0 and int(res132z.get("created_count", -1)) == 2 and asg132z.size() == 2 and int(asg132z[0]) == 0 and int(asg132z[1]) == 1 and int(occ132z[0]) == 1 and calls132.size() == 14, "village occupancy cap zero house still gets first loop assignment")
	var resempty132: Dictionary = game._village_occupancy_loop_v132([], 1.0, mk132)
	expect(bool(resempty132.get("applied", false)) and int(resempty132.get("count", -1)) == 0 and int(resempty132.get("total_cap", -1)) == 0 and int(resempty132.get("nv", -1)) == 0 and int(resempty132.get("assigned_count", -1)) == 0 and int(resempty132.get("created_count", -1)) == 0 and calls132.size() == 14, "village occupancy empty list applied zero counts nv 0 calls unchanged")
	var resone132: Dictionary = game._village_occupancy_loop_v132([{"id": "one0", "cap": 2}], 1.0, mk132)
	var asgone132: Array = resone132.get("assignments", [])
	var occone132: Array = resone132.get("occupancy", [])
	expect(int(resone132.get("nv", -1)) == 2 and int(resone132.get("first_count", -1)) == 1 and int(resone132.get("second_count", -1)) == 1 and int(resone132.get("created_count", -1)) == 2 and asgone132.size() == 2 and int(asgone132[1]) == 0 and int(occone132[0]) == 2 and calls132.size() == 16, "village occupancy single cap two house fills by second loop")
	var resnull132: Dictionary = game._village_occupancy_loop_v132([{"id": "n0", "cap": 3}], 0.35, mknull132)
	expect(int(resnull132.get("nv", -1)) == 3 and int(resnull132.get("assigned_count", -1)) == 3 and int(resnull132.get("first_count", -1)) == 1 and int(resnull132.get("second_count", -1)) == 2 and int(resnull132.get("created_count", -1)) == 0 and calls132.size() == 19 and String(calls132[18]) == "n0", "village occupancy null maker assigns 3 creates 0")
	var resbad132: Dictionary = game._village_occupancy_loop_v132([{"id": "a", "cap": 2}, {"id": "bad"}], 1.0, mk132)
	expect(resbad132.is_empty() and calls132.size() == 19, "village occupancy record without cap returns empty and calls nothing")
	var resinv132: Dictionary = game._village_occupancy_loop_v132([{"id": "a", "cap": 2}], 1.0, Callable())
	var resinf132: Dictionary = game._village_occupancy_loop_v132([{"id": "a", "cap": 2}], INF, mk132)
	expect(resinv132.is_empty() and resinf132.is_empty() and calls132.size() == 19, "village occupancy invalid callable and non-finite pop return empty and call nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var reson132: Dictionary = game._village_occupancy_loop_v132([{"id": "on0", "cap": 2}], 0.35, mk132)
	expect(is_equal_approx(game.preset_pop, 0.35) and int(reson132.get("created_count", -1)) == 2 and int(reson132.get("assigned_count", -1)) == 2 and game._village_villager_count_v119(2, 0.35) == 2 and calls132.size() == 21, "village occupancy ON applicator leaves preset pop and creates two")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._village_villager_count_v119(40, game.preset_pop) == 13 and int(res132.get("assigned_count", -1)) == 6 and game._npcf_next_v126(41) == 42, "village occupancy restoration leaves switch OFF preset pop medium 0.7")

	# Batch 133 (#11 city guards slice): source
	# part-001:3327-3333 guards after the stall loop
	# and the NPCK gate. Actual-consumption helper
	# _city_guards_npck_v133 after batch 132;
	# caller-owned npc records fully validated
	# before any call, mk133 is the caller
	# makeNPC analogue, palace_z_base is the
	# caller-resolved PAL3D branch. NPCK
	# sd/ensure/rehome internals, roles :3334
	# and L.stat :3335 not migrated, no
	# production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_open_shop_count_v122(game.preset_pop) == 16, "city guards preset ultra pop 1.0 shop count 16")
	var calls133: Array = []
	var specs133: Array = []
	var mk133 := func(spec133: Dictionary):
		specs133.append(spec133.duplicate())
		var kind133: String = "patrol"
		if spec133.has("gate"):
			kind133 = "gate"
		elif spec133.has("royal"):
			kind133 = "court"
		calls133.append(kind133)
		var slot133: int = int(spec133.get("slot", -1))
		var made133: Dictionary = {"id": kind133 + str(slot133), "guard": true, "slot": slot133, "x": 100.0 + float(slot133), "z": 200.0 + float(slot133), "maxHp": 100}
		if kind133 == "gate":
			made133["gate"] = true
		if spec133.has("royal"):
			made133["royal"] = spec133["royal"]
		return made133
	var reh133: Array = []
	var rehfn133 := func(arr133: Array):
		reh133.append(arr133.size())
		return null
	var npcs133: Array = [{"id": "gate-old-8", "guard": true, "gate": true, "slot": 8, "x": 11.0, "z": 12.0, "maxHp": 100}, {"id": "gate-old-7", "guard": true, "gate": true, "slot": 7, "x": 13.0, "z": 14.0, "maxHp": 100}, {"id": "rg-old", "guard": true, "slot": 1, "x": 15.0, "z": 16.0, "maxHp": 50, "gm": {"key": "rg_patrol"}}, {"id": "civ", "guard": false, "gate": true, "slot": 9, "castleG": true, "x": 17.0, "z": 18.0, "maxHp": 100}, {"id": "patrol-old", "guard": true, "slot": 2, "x": 19.0, "z": 20.0, "maxHp": 100}]
	var res133: Dictionary = game._city_guards_npck_v133(npcs133, mk133, 1000.0, 2000.0, true, true, rehfn133)
	expect(bool(res133.get("applied", false)) and int(res133.get("initial_count", -1)) == 5 and int(res133.get("count", -1)) == 23 and int(res133.get("gate_created", -1)) == 10 and int(res133.get("patrol_created", -1)) == 4 and int(res133.get("courtyard_created", -1)) == 4 and int(res133.get("created_count", -1)) == 18 and bool(res133.get("rehome_called", false)), "city guards applied initial 5 count 23 gate 10 patrol 4 courtyard 4 created 18 rehome called")
	expect(int(res133.get("castle_marked_count", -1)) == 3 and int(res133.get("courtyard_positioned_count", -1)) == 4 and int(res133.get("royal16_count", -1)) == 8 and reh133.size() == 1 and int(reh133[0]) == 23, "city guards castle marked 3 courtyard positioned 4 royal16 8 rehome once with 23")
	expect(calls133.size() == 18 and String(calls133[0]) == "gate" and String(calls133[9]) == "gate" and String(calls133[10]) == "patrol" and String(calls133[13]) == "patrol" and String(calls133[14]) == "court" and String(calls133[17]) == "court" and specs133.size() == 18 and bool(specs133[0].get("gate", false)) and specs133[14].get("royal", false) == true and String(specs133[17].get("royal", "")) == "archer", "city guards calls 18 in gate patrol court order with royal specs")
	expect(bool(npcs133[0].get("castleG", false)) and float(npcs133[0]["post"][0]) == 11.0 and float(npcs133[0]["post"][1]) == 12.0 and bool(npcs133[0].get("royal16", false)) and int(npcs133[0].get("maxHp", -1)) == 160 and int(npcs133[0].get("hp", -1)) == 160, "city guards existing slot 8 marked post and royal 160")
	expect(not bool(npcs133[1].get("castleG", false)) and not bool(npcs133[1].get("royal16", false)) and int(npcs133[1].get("maxHp", -1)) == 100 and bool(npcs133[2].get("royal16", false)) and int(npcs133[2].get("maxHp", -1)) == 80 and int(npcs133[2].get("hp", -1)) == 80 and not bool(npcs133[2].get("castleG", false)) and bool(npcs133[3].get("castleG", false)) and not bool(npcs133[3].get("royal16", false)) and int(npcs133[3].get("maxHp", -1)) == 100, "city guards slot 7 unmarked rg royal 80 non-guard not royal")
	expect(bool(npcs133[5].get("guard", false)) and bool(npcs133[5].get("gate", false)) and int(npcs133[5].get("slot", -1)) == 0 and not bool(npcs133[5].get("castleG", false)) and int(npcs133[5].get("maxHp", -1)) == 100 and bool(npcs133[15].get("guard", false)) and not bool(npcs133[15].get("gate", false)) and int(npcs133[15].get("slot", -1)) == 0 and not bool(npcs133[15].get("castleG", false)) and not bool(npcs133[15].get("royal16", false)), "city guards created gate slot 0 and patrol slot 0 unmarked")
	expect(bool(npcs133[13].get("castleG", false)) and float(npcs133[13]["post"][0]) == 108.0 and float(npcs133[13]["post"][1]) == 208.0 and int(npcs133[13].get("maxHp", -1)) == 160 and bool(npcs133[14].get("castleG", false)) and float(npcs133[14]["post"][0]) == 109.0 and float(npcs133[14]["post"][1]) == 209.0 and int(npcs133[14].get("maxHp", -1)) == 160, "city guards created palace gate slots 8 and 9 marked and royal")
	expect(int(npcs133[19].get("slot", -1)) == 0 and npcs133[19].get("royal", false) == true and bool(npcs133[19].get("castleG", false)) and float(npcs133[19]["post"][0]) == 990.0 and float(npcs133[19]["post"][1]) == 2026.0 and float(npcs133[19].get("x", 0.0)) == 990.0 and float(npcs133[19].get("lx", 0.0)) == 990.0 and float(npcs133[19].get("chkX", 0.0)) == 990.0 and float(npcs133[19].get("tx", 0.0)) == 990.0 and float(npcs133[19].get("z", 0.0)) == 2026.0 and float(npcs133[19].get("lz", 0.0)) == 2026.0 and float(npcs133[19].get("chkZ", 0.0)) == 2026.0 and float(npcs133[19].get("tz", 0.0)) == 2026.0 and is_equal_approx(float(npcs133[19].get("gface", 0.0)), PI) and is_equal_approx(float(npcs133[19].get("face", 0.0)), PI) and int(npcs133[19].get("maxHp", -1)) == 160, "city guards courtyard first positioned 990 2026 PI royal true slot 0")
	expect(int(npcs133[22].get("slot", -1)) == 1 and String(npcs133[22].get("royal", "")) == "archer" and float(npcs133[22]["post"][0]) == 1026.0 and float(npcs133[22]["post"][1]) == 2018.0 and float(npcs133[22].get("x", 0.0)) == 1026.0 and float(npcs133[22].get("z", 0.0)) == 2018.0 and is_equal_approx(float(npcs133[22].get("face", 0.0)), PI) and int(npcs133[22].get("maxHp", -1)) == 160 and int(npcs133[21].get("slot", -1)) == 0 and String(npcs133[21].get("royal", "")) == "archer" and float(npcs133[21]["post"][0]) == 974.0 and float(npcs133[21]["post"][1]) == 2018.0, "city guards courtyard archers positioned slot 1 and slot 0")
	var npcs133e: Array = []
	var res133e: Dictionary = game._city_guards_npck_v133(npcs133e, mk133, 1000.0, 2000.0, false, true, Callable())
	expect(bool(res133e.get("applied", false)) and int(res133e.get("initial_count", -1)) == 0 and int(res133e.get("count", -1)) == 18 and int(res133e.get("created_count", -1)) == 18 and int(res133e.get("castle_marked_count", -1)) == 2 and int(res133e.get("royal16_count", -1)) == 6 and not bool(res133e.get("rehome_called", true)) and reh133.size() == 1 and calls133.size() == 36, "city guards npck off empty applied created 18 rehome not consulted invalid tolerated")
	var npcs133x: Array = [{"id": "x", "guard": false, "x": 1.0, "z": 2.0}]
	var res133x: Dictionary = game._city_guards_npck_v133(npcs133x, mk133, 1000.0, 2000.0, true, false, rehfn133)
	expect(bool(res133x.get("applied", false)) and int(res133x.get("initial_count", -1)) == 1 and int(res133x.get("count", -1)) == 19 and int(res133x.get("created_count", -1)) == 18 and int(res133x.get("castle_marked_count", -1)) == 2 and int(res133x.get("royal16_count", -1)) == 6 and not bool(res133x.get("rehome_called", true)) and reh133.size() == 1 and calls133.size() == 54, "city guards not city applied created 18 rehome not called")
	var victim133: Dictionary = {"id": "v", "guard": true, "gate": true, "slot": 9, "x": 1.0, "z": 2.0, "maxHp": 10}
	var res133inf: Dictionary = game._city_guards_npck_v133([victim133], mk133, INF, 2000.0, true, true, rehfn133)
	var res133nd: Dictionary = game._city_guards_npck_v133([123], mk133, 1000.0, 2000.0, true, true, rehfn133)
	expect(res133inf.is_empty() and res133nd.is_empty() and calls133.size() == 54 and not victim133.has("castleG"), "city guards non-finite palace and non-dict record return empty call nothing")
	var victim2_133: Dictionary = {"id": "v2", "guard": true, "gate": true, "slot": 8, "x": 1.0, "z": 2.0}
	var res133wm: Dictionary = game._city_guards_npck_v133([victim2_133], mk133, 1000.0, 2000.0, false, true, rehfn133)
	var res133nr: Dictionary = game._city_guards_npck_v133([], mk133, 1000.0, 2000.0, true, true, Callable())
	expect(res133wm.is_empty() and res133nr.is_empty() and calls133.size() == 54 and not victim2_133.has("castleG"), "city guards marked record without maxHp and gated invalid rehome return empty")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var reson133: Dictionary = game._city_guards_npck_v133([], mk133, 1000.0, 2000.0, false, true, rehfn133)
	expect(is_equal_approx(game.preset_pop, 0.35) and int(reson133.get("created_count", -1)) == 18 and int(reson133.get("castle_marked_count", -1)) == 2 and int(reson133.get("royal16_count", -1)) == 6 and not bool(reson133.get("rehome_called", true)) and reh133.size() == 1 and calls133.size() == 72, "city guards ON applicator leaves preset pop and creates 18")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._city_open_shop_count_v122(game.preset_pop) == 11 and int(res133.get("created_count", -1)) == 18 and game._npcf_next_v126(41) == 42, "city guards restoration leaves switch OFF preset pop medium 0.7")

	# Batch 134 (#11 village keepers guards slice): source
	# part-001:1402-1404 stall keepers, village guards
	# and L.stat after the occupancy loops. Actual-
	# consumption helper _village_keepers_guards_stat_v134
	# after batch 133; caller-owned house and stall
	# records fully validated before any call,
	# mk134 is the caller makeNPC analogue receiving
	# a spec dict. Production L.houses/L.stalls,
	# makeNPC itself, the corral :1405 onward and
	# city roles :3334/L.stat :3335 not migrated,
	# no production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._village_stall_count_v118(game.preset_pop) == 3 and game._village_villager_count_v119(14, game.preset_pop) == 6, "village keepers guards preset ultra pop 1.0 stall count 3 villager count 6")
	var specs134: Array = []
	var mk134 := func(spec134: Dictionary):
		specs134.append(spec134.duplicate())
		return {"house": spec134.get("house", {}), "shop": spec134.get("shop", null), "guard": spec134.get("guard", false), "slot": int(spec134.get("slot", -1)), "gate": spec134.get("gate", false)}
	var mknull134 := func(spec134n: Dictionary):
		specs134.append(spec134n.duplicate())
		return null
	var houses134: Array = [{"id": "h0", "cap": 2}, {"id": "h1", "cap": 4}, {"id": "h2", "cap": 3}, {"id": "h3", "cap": 4}, {"id": "h4", "cap": 1}]
	var stalls134: Array = [{"id": "s0"}, {"id": "s1"}, {"id": "s2"}, {"id": "s3"}]
	var res134: Dictionary = game._village_keepers_guards_stat_v134(houses134, stalls134, game.preset_pop, mk134)
	var stat134m: Dictionary = res134.get("stat", {})
	expect(bool(res134.get("applied", false)) and int(res134.get("count", -1)) == 5 and int(res134.get("stalls_count", -1)) == 4 and int(res134.get("n_st", -1)) == 3 and int(res134.get("ng", -1)) == 2 and int(res134.get("guards_count", -1)) == 2 and int(res134.get("total_cap", -1)) == 14 and int(res134.get("nv", -1)) == 6 and int(res134.get("keeper_created_count", -1)) == 3 and int(res134.get("guard_created_count", -1)) == 2 and int(res134.get("created_count", -1)) == 5, "village keepers guards applied count 5 stalls 4 nSt 3 ng 2 total 14 nv 6 keepers 3 guards 2 created 5")
	expect(int(stat134m.get("houses", -1)) == 5 and int(stat134m.get("pop", -1)) == 14 and int(stat134m.get("villagers", -1)) == 6 and int(stat134m.get("guards", -1)) == 2 and int(stat134m.get("traders", -1)) == 3, "village keepers guards stat houses 5 pop total 14 villagers 6 guards 2 traders 3")
	expect(specs134.size() == 5 and String(specs134[0]["house"]["id"]) == "h0" and String(specs134[0]["shop"]["id"]) == "s0" and String(specs134[1]["house"]["id"]) == "h3" and String(specs134[1]["shop"]["id"]) == "s1" and String(specs134[2]["house"]["id"]) == "h1" and String(specs134[2]["shop"]["id"]) == "s2", "village keepers guards keeper houses h0 h3 h1 shops s0 s1 s2")
	expect(bool(specs134[3].get("guard", false)) and String(specs134[3]["house"]["id"]) == "h0" and int(specs134[3].get("slot", -1)) == 0 and bool(specs134[3].get("gate", false)) and bool(specs134[4].get("guard", false)) and int(specs134[4].get("slot", -1)) == 1 and bool(specs134[4].get("gate", false)), "village keepers guards main guard specs house h0 slots 0 1 both gate")
	var houses134b: Array = []
	for hb134 in range(18):
		houses134b.append({"id": "b" + str(hb134), "cap": 1})
	var res134b: Dictionary = game._village_keepers_guards_stat_v134(houses134b, stalls134, 0.35, mk134)
	expect(int(res134b.get("n_st", -1)) == 2 and int(res134b.get("ng", -1)) == 3 and int(res134b.get("total_cap", -1)) == 18 and int(res134b.get("nv", -1)) == 6 and int(res134b.get("keeper_created_count", -1)) == 2 and int(res134b.get("guard_created_count", -1)) == 3 and int(res134b.get("created_count", -1)) == 5 and specs134.size() == 10 and String(specs134[6]["house"]["id"]) == "b3" and int(specs134[9].get("slot", -1)) == 2 and specs134[9].get("gate", true) == false, "village keepers guards eighteen houses ng 3 slot 2 not gate calls 10")
	var houses134c: Array = []
	for hc134 in range(30):
		houses134c.append({"id": "c" + str(hc134), "cap": 1})
	var res134c: Dictionary = game._village_keepers_guards_stat_v134(houses134c, stalls134, 0.35, mk134)
	expect(int(res134c.get("ng", -1)) == 4 and int(res134c.get("total_cap", -1)) == 30 and int(res134c.get("nv", -1)) == 6 and int(res134c.get("keeper_created_count", -1)) == 2 and int(res134c.get("guard_created_count", -1)) == 4 and specs134.size() == 16 and int(specs134[15].get("slot", -1)) == 3 and specs134[15].get("gate", true) == false, "village keepers guards thirty houses ng capped 4 calls 16")
	var res134d: Dictionary = game._village_keepers_guards_stat_v134([{"id": "one0", "cap": 2}], stalls134, 0.35, mk134)
	expect(int(res134d.get("count", -1)) == 1 and int(res134d.get("total_cap", -1)) == 2 and int(res134d.get("nv", -1)) == 2 and int(res134d.get("ng", -1)) == 2 and int(res134d.get("created_count", -1)) == 4 and specs134.size() == 20 and String(specs134[17]["house"]["id"]) == "one0" and String(specs134[17]["shop"]["id"]) == "s1" and int(specs134[19].get("slot", -1)) == 1 and bool(specs134[19].get("gate", false)), "village keepers guards single house keepers wrap shops guards 2 calls 20")
	var res134n: Dictionary = game._village_keepers_guards_stat_v134(houses134, stalls134, 0.35, mknull134)
	expect(int(res134n.get("n_st", -1)) == 2 and int(res134n.get("nv", -1)) == 6 and int(res134n.get("keeper_created_count", -1)) == 0 and int(res134n.get("guard_created_count", -1)) == 0 and int(res134n.get("created_count", -1)) == 0 and specs134.size() == 24, "village keepers guards null maker creates 0 calls 24")
	var res134bad: Dictionary = game._village_keepers_guards_stat_v134([{"id": "a", "cap": 2}, {"id": "bad"}], stalls134, 1.0, mk134)
	expect(res134bad.is_empty() and specs134.size() == 24, "village keepers guards record without cap returns empty and calls nothing")
	var res134e: Dictionary = game._village_keepers_guards_stat_v134([], stalls134, 1.0, mk134)
	expect(res134e.is_empty() and specs134.size() == 24, "village keepers guards empty houses returns empty and calls nothing")
	var res134f: Dictionary = game._village_keepers_guards_stat_v134(houses134, [{"id": "s0"}], 1.0, mk134)
	expect(res134f.is_empty() and specs134.size() == 24, "village keepers guards stalls fewer than nSt returns empty and calls nothing")
	var res134nd: Dictionary = game._village_keepers_guards_stat_v134(houses134, [{"id": "s0"}, 123, {"id": "s2"}], 1.0, mk134)
	expect(res134nd.is_empty() and specs134.size() == 24, "village keepers guards non-dict stall returns empty and calls nothing")
	var res134inv: Dictionary = game._village_keepers_guards_stat_v134(houses134, stalls134, 1.0, Callable())
	var res134inf: Dictionary = game._village_keepers_guards_stat_v134(houses134, stalls134, INF, mk134)
	expect(res134inv.is_empty() and res134inf.is_empty() and specs134.size() == 24, "village keepers guards invalid callable and non-finite pop return empty and call nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var reson134: Dictionary = game._village_keepers_guards_stat_v134(houses134, stalls134, 0.35, mk134)
	expect(is_equal_approx(game.preset_pop, 0.35) and int(reson134.get("created_count", -1)) == 4 and int(reson134.get("keeper_created_count", -1)) == 2 and int(res134n.get("guard_created_count", -1)) == 0 and int(reson134.get("guard_created_count", -1)) == 2 and specs134.size() == 28, "village keepers guards ON applicator leaves preset pop and creates 4")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._city_open_shop_count_v122(game.preset_pop) == 11 and int(res134.get("created_count", -1)) == 5 and game._npcf_next_v126(41) == 42, "village keepers guards restoration leaves switch OFF preset pop medium 0.7")
	# Batch 135 (#11 village corral slice): source
	# part-001:1405-1424 corral gate, placement
	# outcome, v3b/fallback fence branches and the
	# obstacle/horse tail. Actual-consumption helper
	# _village_corral_v135 after batch 134; caller-
	# resolved gate/placement/px/pz and caller fence
	# and animal analogues, caller obstacles appended
	# in helper. Placement search, MODELS readiness
	# computation, fence geometry, makeAnimal itself
	# and production L.obst not migrated, no
	# production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._village_corral_horse_count_v120(game.preset_pop) == 2, "village corral preset ultra pop 1.0 horse count 2")
	var calls135: Array = []
	var fence135: Array = []
	var mk135 := func(kind135, x135, z135, flag135):
		calls135.append([String(kind135), float(x135), float(z135), bool(flag135)])
		return {"kind": String(kind135), "x": float(x135), "z": float(z135)}
	var mknull135 := func(kind135n, x135n, z135n, flag135n):
		calls135.append([String(kind135n), float(x135n), float(z135n), bool(flag135n)])
		return null
	var v3bok135 := func(px135, pz135, rad135):
		fence135.append(["v3b", float(px135), float(pz135), float(rad135)])
		return {"built": true}
	var v3bfail135 := func(px135f, pz135f, rad135f):
		fence135.append(["v3b", float(px135f), float(pz135f), float(rad135f)])
		return null
	var fb135 := func(px135b, pz135b, rad135b):
		fence135.append(["fallback", float(px135b), float(pz135b), float(rad135b)])
		return {"built": true}
	var fbnull135 := func(px135n2, pz135n2, rad135n2):
		fence135.append(["fallback", float(px135n2), float(pz135n2), float(rad135n2)])
		return null
	var obs135: Array = []
	var res135: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, game.preset_pop, true, true, obs135, mk135, v3bok135, fb135)
	expect(bool(res135.get("applied", false)) and String(res135.get("branch", "")) == "v3b" and bool(res135.get("placed", false)) and bool(res135.get("gate_on", false)) and is_equal_approx(float(res135.get("rad", -1.0)), 6.0) and int(res135.get("v3b_built_count", -1)) == 1 and int(res135.get("fallback_built_count", -1)) == 0 and int(res135.get("fence_calls", -1)) == 1 and int(res135.get("obstacle_count", -1)) == 1 and int(res135.get("horse_count", -1)) == 2 and int(res135.get("created_count", -1)) == 2 and String(res135.get("first_kind", "")) == "horse" and String(res135.get("second_kind", "")) == "horseW" and obs135.size() == 1 and is_equal_approx(float(obs135[0][0]), 10.0) and is_equal_approx(float(obs135[0][1]), 20.0) and is_equal_approx(float(obs135[0][2]), 5.1) and fence135.size() == 1 and String(fence135[0][0]) == "v3b" and is_equal_approx(float(fence135[0][3]), 6.0) and calls135.size() == 2 and String(calls135[0][0]) == "horse" and is_equal_approx(float(calls135[0][1]), 12.2) and is_equal_approx(float(calls135[0][2]), 21.0) and bool(calls135[0][3]) and String(calls135[1][0]) == "horseW" and is_equal_approx(float(calls135[1][1]), 8.0) and is_equal_approx(float(calls135[1][2]), 18.0), "village corral main v3b branch obstacle horses kinds positions calls")
	var res135b: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 0.7, false, false, obs135, mk135, v3bfail135, fb135)
	expect(String(res135b.get("branch", "")) == "fallback" and int(res135b.get("v3b_built_count", -1)) == 0 and int(res135b.get("fallback_built_count", -1)) == 1 and int(res135b.get("fence_calls", -1)) == 2 and int(res135b.get("horse_count", -1)) == 2 and int(res135b.get("created_count", -1)) == 2 and String(res135b.get("first_kind", "")) == "horseW" and String(res135b.get("second_kind", "")) == "horse" and obs135.size() == 2 and fence135.size() == 3 and String(fence135[1][0]) == "v3b" and String(fence135[2][0]) == "fallback" and calls135.size() == 4 and String(calls135[2][0]) == "horseW" and is_equal_approx(float(calls135[2][1]), 12.2) and String(calls135[3][0]) == "horse" and is_equal_approx(float(calls135[3][2]), 18.0), "village corral fallback branch fence order horses kinds calls 4")
	var res135c: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 0.5, true, true, obs135, mk135, v3bok135, fb135)
	expect(int(res135c.get("horse_count", -1)) == 1 and int(res135c.get("created_count", -1)) == 1 and String(res135c.get("first_kind", "")) == "horse" and String(res135c.get("second_kind", "")) == "" and int(res135c.get("fence_calls", -1)) == 1 and obs135.size() == 3 and fence135.size() == 4 and calls135.size() == 5 and String(calls135[4][0]) == "horse", "village corral pop 0.5 boundary one horse calls 5")
	var res135d51: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 0.51, false, true, obs135, mk135, v3bok135, fb135)
	expect(int(res135d51.get("horse_count", -1)) == 2 and int(res135d51.get("created_count", -1)) == 2 and String(res135d51.get("first_kind", "")) == "horseW" and String(res135d51.get("second_kind", "")) == "horseW" and obs135.size() == 4 and fence135.size() == 5 and calls135.size() == 7 and String(calls135[5][0]) == "horseW" and String(calls135[6][0]) == "horseW" and is_equal_approx(float(calls135[6][1]), 8.0), "village corral pop 0.51 two horses swapped kinds calls 7")
	var res135z: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 0.0, false, false, obs135, mk135, v3bok135, fb135)
	expect(int(res135z.get("horse_count", -1)) == 1 and int(res135z.get("created_count", -1)) == 1 and String(res135z.get("first_kind", "")) == "horseW" and String(res135z.get("second_kind", "")) == "" and obs135.size() == 5 and fence135.size() == 6 and calls135.size() == 8, "village corral zero pop first horse only calls 8")
	var res135neg: Dictionary = game._village_corral_v135(true, true, true, -3.0, -4.0, 0.35, true, false, obs135, mk135, v3bok135, fb135)
	expect(String(res135neg.get("branch", "")) == "v3b" and int(res135neg.get("horse_count", -1)) == 1 and int(res135neg.get("created_count", -1)) == 1 and obs135.size() == 6 and is_equal_approx(float(obs135[5][0]), -3.0) and is_equal_approx(float(obs135[5][1]), -4.0) and is_equal_approx(float(obs135[5][2]), 5.1) and fence135.size() == 7 and calls135.size() == 9 and String(calls135[8][0]) == "horse" and is_equal_approx(float(calls135[8][1]), -0.8) and is_equal_approx(float(calls135[8][2]), -3.0), "village corral negative center obstacle and horse positions calls 9")
	var res135g1: Dictionary = game._village_corral_v135(false, true, true, 10.0, 20.0, 1.0, true, true, obs135, mk135, v3bok135, fb135)
	var res135g2: Dictionary = game._village_corral_v135(true, false, true, 10.0, 20.0, 1.0, true, true, obs135, mk135, v3bok135, fb135)
	var res135g3: Dictionary = game._village_corral_v135(true, true, false, 10.0, 20.0, 1.0, true, true, obs135, mk135, v3bok135, fb135)
	expect(bool(res135g1.get("applied", false)) and String(res135g1.get("branch", "")) == "none" and bool(res135g1.get("gate_on", true)) == false and bool(res135g2.get("gate_on", true)) == false and String(res135g2.get("branch", "")) == "none" and bool(res135g3.get("gate_on", false)) and String(res135g3.get("branch", "")) == "none" and bool(res135g1.get("placed", true)) == false and int(res135g1.get("horse_count", -1)) == 0 and int(res135g2.get("created_count", -1)) == 0 and int(res135g3.get("obstacle_count", -1)) == 0 and fence135.size() == 7 and calls135.size() == 9 and obs135.size() == 6, "village corral gated off and not placed none branches call nothing")
	var res135n: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 1.0, true, false, obs135, mknull135, v3bok135, fb135)
	expect(int(res135n.get("horse_count", -1)) == 2 and int(res135n.get("created_count", -1)) == 0 and String(res135n.get("first_kind", "")) == "horse" and String(res135n.get("second_kind", "")) == "horse" and int(res135n.get("fence_calls", -1)) == 1 and obs135.size() == 7 and fence135.size() == 8 and calls135.size() == 11, "village corral null maker horse count 2 creates 0 calls 11")
	var res135fn: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 0.35, true, true, obs135, mk135, v3bfail135, fbnull135)
	expect(String(res135fn.get("branch", "")) == "fallback" and int(res135fn.get("v3b_built_count", -1)) == 0 and int(res135fn.get("fallback_built_count", -1)) == 0 and int(res135fn.get("fence_calls", -1)) == 2 and int(res135fn.get("horse_count", -1)) == 1 and int(res135fn.get("created_count", -1)) == 1 and obs135.size() == 8 and fence135.size() == 10 and calls135.size() == 12 and String(calls135[11][0]) == "horse", "village corral fallback null builder built 0 tail still runs calls 12")
	var res135inv1: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 1.0, true, true, obs135, Callable(), v3bok135, fb135)
	var res135inv2: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 1.0, true, true, obs135, mk135, Callable(), fb135)
	var res135inv3: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, 1.0, true, true, obs135, mk135, v3bfail135, Callable())
	expect(res135inv1.is_empty() and res135inv2.is_empty() and res135inv3.is_empty() and fence135.size() == 10 and calls135.size() == 12 and obs135.size() == 8, "village corral invalid callables return empty and call nothing")
	var res135inf1: Dictionary = game._village_corral_v135(true, true, true, INF, 20.0, 1.0, true, true, obs135, mk135, v3bok135, fb135)
	var res135inf2: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, INF, true, true, obs135, mk135, v3bok135, fb135)
	var res135inf3: Dictionary = game._village_corral_v135(true, true, true, 10.0, NAN, 1.0, true, true, obs135, mk135, v3bok135, fb135)
	expect(res135inf1.is_empty() and res135inf2.is_empty() and res135inf3.is_empty() and fence135.size() == 10 and calls135.size() == 12 and obs135.size() == 8, "village corral non-finite coordinates and pop return empty and call nothing")
	var obs135b: Array = [[-99.0, -99.0, 1.0]]
	var res135h: Dictionary = game._village_corral_v135(true, true, true, 1.0, 2.0, 0.35, true, true, obs135b, mk135, v3bok135, fb135)
	expect(int(res135h.get("horse_count", -1)) == 1 and int(res135h.get("created_count", -1)) == 1 and int(res135h.get("obstacle_count", -1)) == 1 and obs135b.size() == 2 and is_equal_approx(float(obs135b[0][0]), -99.0) and is_equal_approx(float(obs135b[1][0]), 1.0) and is_equal_approx(float(obs135b[1][1]), 2.0) and is_equal_approx(float(obs135b[1][2]), 5.1) and fence135.size() == 11 and calls135.size() == 13, "village corral preexisting obstacle preserved and appended calls 13")
	var res135i: Dictionary = game._village_corral_v135(true, true, true, 1.0, 2.0, 0.35, false, true, obs135b, mk135, v3bok135, fb135)
	expect(String(res135i.get("first_kind", "")) == "horseW" and int(res135i.get("created_count", -1)) == 1 and obs135b.size() == 3 and is_equal_approx(float(obs135b[2][0]), 1.0) and is_equal_approx(float(obs135b[2][2]), 5.1) and fence135.size() == 12 and calls135.size() == 14 and String(calls135[13][0]) == "horseW" and is_equal_approx(float(calls135[13][1]), 3.2) and is_equal_approx(float(calls135[13][2]), 3.0), "village corral repeated call appends second obstacle calls 14")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var reson135: Dictionary = game._village_corral_v135(true, true, true, 10.0, 20.0, game.preset_pop, true, true, obs135, mk135, v3bok135, fb135)
	expect(is_equal_approx(game.preset_pop, 0.35) and int(reson135.get("horse_count", -1)) == 1 and int(reson135.get("created_count", -1)) == 1 and String(reson135.get("branch", "")) == "v3b" and obs135.size() == 9 and fence135.size() == 13 and calls135.size() == 15, "village corral ON applicator leaves preset pop and creates 1 calls 15")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and game._village_corral_horse_count_v120(game.preset_pop) == 2 and int(res135.get("created_count", -1)) == 2 and fence135.size() == 13 and calls135.size() == 15, "village corral restoration leaves switch OFF preset pop medium 0.7")
	
	# Batch 136 (#11 slice 28): source
	# part-001:3334-3335 city roles count and
	# L.stat. Actual-consumption helper
	# _city_roles_stat_v136 after batch 135;
	# caller-owned npc/house records and
	# caller-resolved cnt/tris/draw/buildMs
	# snapshots. Production L.npcs/L.houses
	# reading, production L.stat writing,
	# cnt/tris/det accumulation and makeNPC
	# itself not migrated, no production
	# caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "city roles stat preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var npcs136: Array = [{"guard": true, "castleG": true, "shop": {"type": "smith"}}, {"guard": true, "castleG": true}, {"guard": true, "gate": true}, {"guard": true}, {"guard": true, "gate": false, "castleG": false}, {"shop": {"type": "fruit"}, "farmer": true}, {"farmer": true, "homeWork": true}, {"homeWork": true}, {}, {"guard": false, "shop": false}]
	var houses136: Array = [{"cap": 2}, {"cap": 0}, {"cap": 4}, {"cap": 3}, {"cap": 0}]
	var counts136: Dictionary = {"mesh": 3, "inst": 2}
	var res136: Dictionary = game._city_roles_stat_v136(npcs136, houses136, counts136, 12345, 67, 123.456)
	var roles136m: Dictionary = res136.get("roles", {})
	var stat136m: Dictionary = res136.get("stat", {})
	var counts136m: Dictionary = stat136m.get("counts", {})
	expect(bool(res136.get("applied", false)) and int(res136.get("count", -1)) == 10 and int(res136.get("houses_count", -1)) == 5 and int(res136.get("residential_count", -1)) == 3 and int(res136.get("total_cap", -1)) == 9 and int(res136.get("role_count", -1)) == 7 and int(roles136m.get("حرس القصر", -1)) == 2 and int(roles136m.get("حرس البوابات", -1)) == 1 and int(roles136m.get("حرس الدوريات", -1)) == 2 and int(roles136m.get("تجار", -1)) == 1 and int(roles136m.get("فلاحون", -1)) == 1 and int(roles136m.get("حرفيون", -1)) == 1 and int(roles136m.get("سكان", -1)) == 2 and int(stat136m.get("houses", -1)) == 5 and int(stat136m.get("residential", -1)) == 3 and int(stat136m.get("pop", -1)) == 9 and int(stat136m.get("visibleTrisEst", -1)) == 12345 and int(stat136m.get("drawCallsEst", -1)) == 67 and is_equal_approx(float(stat136m.get("buildMs", -1.0)), 123.5) and int(counts136m.get("mesh", -1)) == 3 and int(counts136m.get("inst", -1)) == 2 and int(stat136m.get("npcs", {}).get("سكان", -1)) == 2, "city roles stat main priorities roles counts and stat fields")
	var res136e: Dictionary = game._city_roles_stat_v136([], [{"cap": 0}, {"cap": 0}], {}, 0, 0, 12.34)
	expect(bool(res136e.get("applied", false)) and int(res136e.get("count", -1)) == 0 and int(res136e.get("houses_count", -1)) == 2 and int(res136e.get("residential_count", -1)) == 0 and int(res136e.get("total_cap", -1)) == 0 and int(res136e.get("role_count", -1)) == 0 and Dictionary(res136e.get("roles", {"x": 1})).is_empty() and int(res136e.get("stat", {}).get("houses", -1)) == 2 and int(res136e.get("stat", {}).get("pop", -1)) == 0 and is_equal_approx(float(res136e.get("stat", {}).get("buildMs", -1.0)), 12.3), "city roles stat empty npcs and zero caps empty roles stat")
	var res136neg: Dictionary = game._city_roles_stat_v136([{}], [{"cap": -2}, {"cap": 5}, {"cap": 0}, {"cap": 3}], {}, 11, 4, 3.21)
	expect(bool(res136neg.get("applied", false)) and int(res136neg.get("houses_count", -1)) == 4 and int(res136neg.get("residential_count", -1)) == 2 and int(res136neg.get("total_cap", -1)) == 8 and int(res136neg.get("stat", {}).get("pop", -1)) == 8 and int(res136neg.get("roles", {}).get("سكان", -1)) == 1, "city roles stat negative and zero caps filtered from residential and pop")
	var res136miss: Dictionary = game._city_roles_stat_v136([{}, {"guard": false}], [{"cap": 1}], {}, 7, 2, 0.04)
	expect(bool(res136miss.get("applied", false)) and int(res136miss.get("count", -1)) == 2 and int(res136miss.get("role_count", -1)) == 1 and int(res136miss.get("roles", {}).get("سكان", -1)) == 2 and int(res136miss.get("stat", {}).get("visibleTrisEst", -1)) == 7 and is_equal_approx(float(res136miss.get("stat", {}).get("buildMs", -9.0)), 0.0), "city roles stat missing and false fields count residents only")
	var res136shop: Dictionary = game._city_roles_stat_v136([{"shop": {}}], [{"cap": 1}], {}, 1, 1, 1.0)
	expect(bool(res136shop.get("applied", false)) and int(res136shop.get("role_count", -1)) == 1 and int(res136shop.get("roles", {}).get("تجار", -1)) == 1, "city roles stat empty dictionary shop counts traders")
	var res136inv1: Dictionary = game._city_roles_stat_v136(["x"], [{"cap": 1}], {}, 1, 1, 1.0)
	expect(res136inv1.is_empty(), "city roles stat non-dictionary npc returns empty")
	var res136inv2: Dictionary = game._city_roles_stat_v136([{"guard": "yes"}], [{"cap": 1}], {}, 1, 1, 1.0)
	expect(res136inv2.is_empty(), "city roles stat non-bool guard returns empty")
	var res136inv3: Dictionary = game._city_roles_stat_v136([{"guard": true, "castleG": 1}], [{"cap": 1}], {}, 1, 1, 1.0)
	var res136inv4: Dictionary = game._city_roles_stat_v136([{"guard": true, "gate": 1}], [{"cap": 1}], {}, 1, 1, 1.0)
	expect(res136inv3.is_empty() and res136inv4.is_empty(), "city roles stat non-bool castleG and gate return empty")
	var res136inv5: Dictionary = game._city_roles_stat_v136([{"farmer": "y"}], [{"cap": 1}], {}, 1, 1, 1.0)
	var res136inv6: Dictionary = game._city_roles_stat_v136([{"homeWork": 1}], [{"cap": 1}], {}, 1, 1, 1.0)
	expect(res136inv5.is_empty() and res136inv6.is_empty(), "city roles stat non-bool farmer and homeWork return empty")
	var res136inv7: Dictionary = game._city_roles_stat_v136([{"shop": 5}], [{"cap": 1}], {}, 1, 1, 1.0)
	expect(res136inv7.is_empty(), "city roles stat invalid shop type returns empty")
	var res136inv8: Dictionary = game._city_roles_stat_v136([{}], [{"x": 1}], {}, 1, 1, 1.0)
	var res136inv9: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1.5}], {}, 1, 1, 1.0)
	var res136inv10: Dictionary = game._city_roles_stat_v136([{}], ["h"], {}, 1, 1, 1.0)
	expect(res136inv8.is_empty() and res136inv9.is_empty() and res136inv10.is_empty(), "city roles stat invalid houses return empty")
	var res136inv11: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], [], 1, 1, 1.0)
	var res136inv12: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], null, 1, 1, 1.0)
	expect(res136inv11.is_empty() and res136inv12.is_empty(), "city roles stat non-dictionary counts returns empty")
	var res136inv13: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], {}, -1, 1, 1.0)
	var res136inv14: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], {}, 1, -1, 1.0)
	var res136inv15: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], {}, 1, 1, INF)
	var res136inv16: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], {}, 1, 1, NAN)
	var res136inv17: Dictionary = game._city_roles_stat_v136([{}], [{"cap": 1}], {}, 1, 1, -5.0)
	expect(res136inv13.is_empty() and res136inv14.is_empty() and res136inv15.is_empty() and res136inv16.is_empty() and res136inv17.is_empty(), "city roles stat invalid scalars return empty")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var reson136: Dictionary = game._city_roles_stat_v136([{"guard": true, "gate": true}, {"homeWork": true}], [{"cap": 4}], {"mesh": 1}, 42, 3, 7.77)
	expect(is_equal_approx(game.preset_pop, 0.35) and bool(reson136.get("applied", false)) and int(reson136.get("count", -1)) == 2 and int(reson136.get("stat", {}).get("pop", -1)) == 4 and int(reson136.get("roles", {}).get("حرس البوابات", -1)) == 1 and int(reson136.get("roles", {}).get("حرفيون", -1)) == 1 and is_equal_approx(float(reson136.get("stat", {}).get("buildMs", -1.0)), 7.8), "city roles stat ON applicator leaves preset pop and counts roles")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and int(res136.get("role_count", -1)) == 7 and int(res136.get("count", -1)) == 10, "city roles stat restoration leaves switch OFF preset pop medium 0.7")
	
	# Batch 137 (#11 slice 29): source
	# part-001:3336 city build log lines and
	# :3338-3346 cityTick. Actual-consumption
	# helpers _city_build_log_rows_v137 and
	# _city_tick_v137 after batch 136; caller
	# CITY_DEFS-shaped dict and caller-owned
	# city/gate records with caller toast and
	# castle tick analogues. Production console,
	# ENV/PL/U reading, production L records,
	# toast/castleTick themselves and the bounded
	# _update_city_gates_v49 path not migrated,
	# no production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "city tick preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var stat137: Dictionary = {"houses": 5, "residential": 3, "pop": 9, "visibleTrisEst": 12345, "drawCallsEst": 67, "buildMs": 123.5}
	var defs137: Dictionary = {"cCastle": {"role": "قلعة", "w": 84, "d": 78.4, "h": 37.6, "doorSide": "+z", "doorDist": 39.2, "cap": 0, "tris": 7050}, "cGate": {"role": "بوابة", "w": 36, "d": 6.0, "h": 13.5, "doorSide": "+z", "doorDist": 3, "cap": 0, "tris": 2064}, "cWall": {"role": "سور", "w": 10, "d": 1.6, "h": 8, "doorSide": "+z", "doorDist": 0.8, "cap": 0, "tris": 216}}
	var res137log: Dictionary = game._city_build_log_rows_v137("مدينة الياسمين", stat137, defs137)
	var rows137m: Array = res137log.get("rows", [])
	expect(bool(res137log.get("applied", false)) and String(res137log.get("info", "")) == "[المدينة] مدينة الياسمين" and int(res137log.get("row_count", -1)) == 3 and rows137m.size() == 3 and String(rows137m[0].get("النموذج", "")) == "cCastle" and String(rows137m[0].get("الدور", "")) == "قلعة" and int(rows137m[0].get("w", -1)) == 84 and String(rows137m[0].get("الباب", "")) == "+z@39.2" and int(rows137m[0].get("المثلثات", -1)) == 7050 and String(rows137m[1].get("الباب", "")) == "+z@3" and int(res137log.get("stat", {}).get("visibleTrisEst", -1)) == 12345 and int(res137log.get("stat", {}).get("drawCallsEst", -1)) == 67, "city build log rows info stat castle gate doors tris")
	var res137loge: Dictionary = game._city_build_log_rows_v137("مدينة الياسمين", {}, {})
	expect(bool(res137loge.get("applied", false)) and int(res137loge.get("row_count", -1)) == 0 and res137loge.get("rows", []).size() == 0, "city build log rows empty defs applied zero rows")
	var res137logbad1: Dictionary = game._city_build_log_rows_v137("x", [], defs137)
	var res137logbad2: Dictionary = game._city_build_log_rows_v137("x", {}, {"cBad": "no"})
	var res137logbad3: Dictionary = game._city_build_log_rows_v137("x", {}, {5: {"role": "قلعة", "w": 1, "d": 1, "h": 1, "doorSide": "+z", "doorDist": 1, "tris": 1}})
	expect(res137logbad1.is_empty() and res137logbad2.is_empty() and res137logbad3.is_empty(), "city build log rows invalid stat entry key return empty")
	var res137logbad4: Dictionary = game._city_build_log_rows_v137("x", {}, {"cBad": {"doorSide": "+z", "w": 1, "d": 1, "h": 1, "doorDist": 1, "tris": 1}})
	var res137logbad5: Dictionary = game._city_build_log_rows_v137("x", {}, {"cBad": {"role": "قلعة", "w": 1, "d": 1, "h": 1, "doorSide": 3, "doorDist": 1, "tris": 1}})
	var res137logbad6: Dictionary = game._city_build_log_rows_v137("x", {}, {"cBad": {"role": "قلعة", "w": INF, "d": 1, "h": 1, "doorSide": "+z", "doorDist": 1, "tris": 1}})
	var res137logbad7: Dictionary = game._city_build_log_rows_v137("x", {}, {"cBad": {"role": "قلعة", "w": 1, "d": 1, "h": 1, "doorSide": "+z", "doorDist": 1, "tris": "x"}})
	expect(res137logbad4.is_empty() and res137logbad5.is_empty() and res137logbad6.is_empty() and res137logbad7.is_empty(), "city build log rows invalid fields return empty")
	var toasts137: Array = []
	var castle_calls137: Array = []
	var toast137 := func(msg137):
		toasts137.append(String(msg137))
	var castle137cb := func(city_in137, dt_in137):
		castle_calls137.append(float(dt_in137))
	var city137main: Dictionary = {"bulbs": {"visible": false}}
	var gates137main: Array = [{"x": 3.0, "z": 4.0, "near": 2.0, "until": 90.0, "closed": false, "mO": {"visible": true}, "mC": {"visible": false}, "circ": []}, {"x": 100.0, "z": 100.0, "near": 5.0, "until": 50.0, "closed": false, "mO": {"visible": true}, "mC": {"visible": false}, "circ": ["c1", "c2"]}, {"x": 3.0, "z": 4.0, "near": 0.0, "until": 200.0, "closed": false, "circ": ["c3"]}]
	var solid137main: Array = ["c2"]
	var obst137main: Array = []
	var res137tick: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 3.0, 4.0, 23.0, 100.0, 1.0, 0.5, city137main, gates137main, solid137main, obst137main, toast137, castle137cb)
	expect(bool(res137tick.get("applied", false)) and bool(res137tick.get("night", false)) and is_equal_approx(float(res137tick.get("dist", -1.0)), 5.0) and bool(res137tick.get("bulbs_visible", false)) and bool(res137tick.get("bulbs_written", false)) and bool(city137main["bulbs"].get("visible", false)) and bool(res137tick.get("greeted", false)) and bool(res137tick.get("greet_toast", false)) and int(res137tick.get("gate_count", -1)) == 3 and int(res137tick.get("near_reset_count", -1)) == 1 and int(res137tick.get("opened_count", -1)) == 1 and int(res137tick.get("transition_count", -1)) == 1 and int(res137tick.get("mesh_gate_count", -1)) == 1 and int(res137tick.get("solid_push_count", -1)) == 1 and int(res137tick.get("obst_push_count", -1)) == 2 and int(res137tick.get("solid_remove_count", -1)) == 0 and int(res137tick.get("obst_remove_count", -1)) == 0 and int(res137tick.get("toast_count", -1)) == 2 and bool(res137tick.get("castle_called", false)) and castle_calls137.size() == 1 and is_equal_approx(float(castle_calls137[0]), 1.0) and toasts137.size() == 2 and String(toasts137[0]) == "مدينة الياسمين" and String(toasts137[1]) == "الحارس: تفضّل، سأفتح لك البوابة" and solid137main.size() == 2 and String(solid137main[0]) == "c2" and String(solid137main[1]) == "c1" and is_equal_approx(float(gates137main[0].get("near", -1.0)), 3.0) and is_equal_approx(float(gates137main[0].get("until", -1.0)), 125.0) and bool(gates137main[0].get("closed", true)) == false and is_equal_approx(float(gates137main[1].get("near", -1.0)), 0.0) and bool(gates137main[1].get("closed", false)) and bool(gates137main[1]["mO"].get("visible", true)) == false and bool(gates137main[1]["mC"].get("visible", false)) and is_equal_approx(float(gates137main[2].get("near", -1.0)), 1.0) and gates137main[2].get("circ", []).size() == 1 and String(gates137main[2]["circ"][0]) == "c3", "city tick main night bulbs greet guard open close solid obst castle")
	var castle_before137day: int = castle_calls137.size()
	var city137day: Dictionary = {"bulbs": {"visible": true}, "greeted": false}
	var gates137day: Array = [{"x": 165.0, "z": 0.0, "near": 4.0, "until": 50.0, "closed": true, "mO": {"visible": false}, "mC": {"visible": true}, "circ": ["c9"]}]
	var solid137day: Array = ["c9"]
	var obst137day: Array = ["c9"]
	var res137day: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 165.0, 0.0, 12.0, 100.0, 0.5, 0.3, city137day, gates137day, solid137day, obst137day, toast137, castle137cb)
	expect(bool(res137day.get("applied", false)) and bool(res137day.get("night", true)) == false and is_equal_approx(float(res137day.get("dist", -1.0)), 165.0) and bool(res137day.get("bulbs_visible", true)) == false and bool(res137day.get("bulbs_written", false)) and bool(city137day["bulbs"].get("visible", true)) == false and bool(res137day.get("greeted", true)) == false and bool(res137day.get("greet_toast", true)) == false and int(res137day.get("near_reset_count", -1)) == 1 and int(res137day.get("opened_count", -1)) == 0 and int(res137day.get("transition_count", -1)) == 1 and int(res137day.get("mesh_gate_count", -1)) == 1 and int(res137day.get("solid_remove_count", -1)) == 1 and int(res137day.get("obst_remove_count", -1)) == 1 and solid137day.is_empty() and obst137day.is_empty() and is_equal_approx(float(gates137day[0].get("near", -1.0)), 0.0) and bool(gates137day[0].get("closed", true)) == false and bool(gates137day[0]["mO"].get("visible", false)) and bool(gates137day[0]["mC"].get("visible", true)) == false and int(res137day.get("toast_count", -1)) == 0 and castle_calls137.size() == castle_before137day + 1 and toasts137.size() == 2, "city tick day boundary dist 165 bulbs 0.3 gate opens removes castle calls")
	var castle_before137near: int = castle_calls137.size()
	var city137near: Dictionary = {"greeted": true}
	var gates137near: Array = [{"x": 0.0, "z": 0.0, "near": 1.0, "until": 500.0, "closed": false, "circ": []}, {"x": 8.0, "z": 0.0, "near": 3.0, "until": 500.0, "closed": false, "circ": []}]
	var res137near: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.5, 0.9, city137near, gates137near, [], [], toast137, castle137cb)
	expect(bool(res137near.get("applied", false)) and bool(res137near.get("night", false)) and bool(res137near.get("bulbs_visible", false)) and bool(res137near.get("bulbs_written", true)) == false and int(res137near.get("opened_count", -1)) == 0 and int(res137near.get("near_reset_count", -1)) == 1 and int(res137near.get("transition_count", -1)) == 0 and int(res137near.get("toast_count", -1)) == 0 and bool(res137near.get("greet_toast", true)) == false and is_equal_approx(float(gates137near[0].get("near", -1.0)), 1.5) and is_equal_approx(float(gates137near[1].get("near", -1.0)), 0.0) and castle_calls137.size() == castle_before137near + 1 and toasts137.size() == 2, "city tick night near accumulation and pd exactly 8 reset no guard toast")
	var city137greet: Dictionary = {"greeted": false}
	var res137greet: Dictionary = game._city_tick_v137("مدينة مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 12.0, 10.0, 0.1, 0.0, city137greet, [], [], [], toast137, castle137cb)
	expect(bool(res137greet.get("applied", false)) and bool(res137greet.get("greet_toast", false)) and int(res137greet.get("toast_count", -1)) == 1 and toasts137.size() == 3 and String(toasts137[2]) == "مدينة مدينة الياسمين", "city tick greet removes only first city prefix occurrence")
	var city137nullb: Dictionary = {"bulbs": null, "greeted": true}
	var res137nullb: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 6.0, 10.0, 0.1, 0.9, city137nullb, [], [], [], toast137, castle137cb)
	expect(bool(res137nullb.get("applied", false)) and bool(res137nullb.get("night", true)) == false and bool(res137nullb.get("bulbs_visible", false)) and bool(res137nullb.get("bulbs_written", true)) == false and bool(res137nullb.get("greeted", false)) and bool(res137nullb.get("greet_toast", true)) == false and int(res137nullb.get("gate_count", -1)) == 0 and bool(res137nullb.get("castle_called", false)), "city tick null bulbs already greeted env exactly 6 day boundary")
	var toast_before137bad: int = toasts137.size()
	var castle_before137bad: int = castle_calls137.size()
	var city137victim: Dictionary = {"bulbs": {"visible": false}, "greeted": false}
	var gates137victim: Array = [{"x": 0.0, "z": 0.0, "near": 2.0, "until": 90.0, "closed": false, "circ": []}, {"z": 0.0}]
	var solid137victim: Array = ["keep"]
	var res137badgate: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 1.0, 0.9, city137victim, gates137victim, solid137victim, [], toast137, castle137cb)
	expect(res137badgate.is_empty() and bool(city137victim.get("greeted", true)) == false and bool(city137victim["bulbs"].get("visible", true)) == false and solid137victim.size() == 1 and String(solid137victim[0]) == "keep" and is_equal_approx(float(gates137victim[0].get("near", -1.0)), 2.0) and toasts137.size() == toast_before137bad and castle_calls137.size() == castle_before137bad, "city tick invalid later gate returns empty and writes nothing calls nothing")
	var res137bad1: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [{"x": 0.0, "z": 0.0, "near": "x"}], [], [], toast137, castle137cb)
	var res137bad2: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [{"x": 0.0, "z": 0.0, "closed": 1}], [], [], toast137, castle137cb)
	var res137bad3: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [{"x": 0.0, "z": 0.0, "circ": "x"}], [], [], toast137, castle137cb)
	var res137bad4: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [{"x": 0.0, "z": 0.0, "mO": {"visible": true}}], [], [], toast137, castle137cb)
	var res137bad5: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"bulbs": "x"}, [], [], [], toast137, castle137cb)
	var res137bad6: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": "x"}, [], [], [], toast137, castle137cb)
	expect(res137bad1.is_empty() and res137bad2.is_empty() and res137bad3.is_empty() and res137bad4.is_empty() and res137bad5.is_empty() and res137bad6.is_empty() and toasts137.size() == toast_before137bad and castle_calls137.size() == castle_before137bad, "city tick invalid gate fields bulbs greeted return empty and call nothing")
	var res137bad7: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, INF, 0.0, {"greeted": true}, [], [], [], toast137, castle137cb)
	var res137bad8: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, -0.5, 0.0, {"greeted": true}, [], [], [], toast137, castle137cb)
	var res137bad9: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, INF, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [], [], [], toast137, castle137cb)
	var res137bad10: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, INF, {"greeted": true}, [], [], [], toast137, castle137cb)
	var res137bad11: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, NAN, 100.0, 0.1, 0.0, {"greeted": true}, [], [], [], toast137, castle137cb)
	expect(res137bad7.is_empty() and res137bad8.is_empty() and res137bad9.is_empty() and res137bad10.is_empty() and res137bad11.is_empty() and toasts137.size() == toast_before137bad and castle_calls137.size() == castle_before137bad, "city tick invalid scalars return empty and call nothing")
	var res137bad12: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [], [], [], Callable(), castle137cb)
	var res137bad13: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 23.0, 100.0, 0.1, 0.0, {"greeted": true}, [], [], [], toast137, Callable())
	expect(res137bad12.is_empty() and res137bad13.is_empty() and toasts137.size() == toast_before137bad and castle_calls137.size() == castle_before137bad, "city tick invalid callables return empty and call nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var castle_before137on: int = castle_calls137.size()
	var reson137: Dictionary = game._city_tick_v137("مدينة الياسمين", 0.0, 0.0, 0.0, 0.0, 12.0, 10.0, 0.1, 0.0, {"greeted": true}, [], [], [], toast137, castle137cb)
	expect(is_equal_approx(game.preset_pop, 0.35) and bool(reson137.get("applied", false)) and bool(reson137.get("castle_called", false)) and castle_calls137.size() == castle_before137on + 1, "city tick ON applicator leaves preset pop and calls castle")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and bool(res137tick.get("applied", false)) and int(res137tick.get("opened_count", -1)) == 1, "city tick restoration leaves switch OFF preset pop medium 0.7 main tick still applied")
	
	# Batch 138 (#11 slice 30): source
	# part-001:3347 onward first slice
	# :3348-3385 constants, grdGlbInstance
	# selection, grdPlay and grdStartAtk/
	# grdStrike actual consumption over
	# caller guard/npc/clip records with
	# caller play and hurt callables and
	# injected rng01. THREE/skClone/mixer,
	# hurt itself, grdAnim/grdRider/pal/
	# castleTick and production ENV/PL/U
	# not migrated, no production caller,
	# no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "guard preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var consts138: Dictionary = game._guard_constants_v138()
	expect(bool(consts138.get("applied", false)) and is_equal_approx(float(consts138["imp"]["grdSw"]["Attack1"]), 0.77) and is_equal_approx(float(consts138["imp"]["grdSw"]["Attack2"]), 1.10) and is_equal_approx(float(consts138["imp"]["grdSw"]["Attack3"]), 1.57) and is_equal_approx(float(consts138["imp"]["grdSw"]["Attack"]), 1.10) and is_equal_approx(float(consts138["imp"]["grdSp"]["Attack1"]), 0.83) and is_equal_approx(float(consts138["imp"]["grdSp"]["Attack2"]), 0.77) and is_equal_approx(float(consts138["imp"]["grdSp"]["Attack3"]), 1.10) and is_equal_approx(float(consts138["imp"]["grdSp"]["Attack"]), 0.77) and is_equal_approx(float(consts138["gait"]["Walk"]), 1.12) and is_equal_approx(float(consts138["gait"]["Run"]), 2.66) and is_equal_approx(float(consts138["gait"]["CombatWalk"]), 0.74) and is_equal_approx(float(consts138["gait"]["CombatWalkBack"]), 0.68) and int(consts138["pal"]["RD"]) == 22 and int(consts138["pal"]["RN"]) == 12 and int(consts138["pal"]["ALARM_R"]) == 38 and int(consts138["pal"]["CALM_T"]) == 17 and is_equal_approx(float(consts138["pal"]["SUSP_T"]), 1.0) and is_equal_approx(float(consts138["pal"]["FOV"]), cos(deg_to_rad(55.0))), "guard constants imp gait pal exact source values")
	var models138main: Dictionary = {"grdSp": {"npc": true, "clips": ["Idle", "Walk", "Attack1"]}, "grdSw": {"npc": true, "clips": ["Idle"]}}
	var res138inst: Dictionary = game._guard_instance_plan_v138({"gate": true, "slot": 3}, models138main)
	expect(bool(res138inst.get("applied", false)) and String(res138inst.get("key", "")) == "grdSp" and String(res138inst.get("want", "")) == "grdSp" and String(res138inst.get("alt", "")) == "grdSw" and String(res138inst.get("royal", "x")) == "" and is_equal_approx(float(res138inst.get("bounding_scale", -1.0)), 1.7) and bool(res138inst.get("has_model", false)) and res138inst.get("acts", []).size() == 3 and String(res138inst["acts"][0]) == "Idle" and bool(res138inst["record"].get("grd", false)) and String(res138inst["record"].get("key", "")) == "grdSp" and res138inst["record"].has("cur") and res138inst["record"]["cur"] == null and res138inst["record"].has("px") and res138inst["record"]["px"] == null and res138inst["record"].has("lastAtk") and res138inst["record"]["lastAtk"] == null and bool(res138inst["record"].get("dead", true)) == false and int(res138inst["record"].get("vs", -1)) == 0, "guard instance gate slot 3 picks grdSp scale 1.7 skeleton record")
	var res138royal: Dictionary = game._guard_instance_plan_v138({"gate": true, "slot": 9, "royal": "archer"}, {"rgA": {"npc": true, "clips": ["Guard"]}, "grdSw": {"npc": true}})
	var res138royalg: Dictionary = game._guard_instance_plan_v138({"gate": true, "slot": 8}, {"rgG": {"npc": false}, "grdSp": {"npc": true}, "grdSw": {"npc": true, "clips": ["Idle"]}})
	expect(String(res138royal.get("key", "")) == "rgA" and String(res138royal.get("royal", "")) == "rgA" and is_equal_approx(float(res138royal.get("bounding_scale", -1.0)), 1.7) and String(res138royalg.get("royal", "")) == "rgG" and String(res138royalg.get("want", "")) == "grdSw" and String(res138royalg.get("key", "")) == "grdSw" and is_equal_approx(float(res138royalg.get("bounding_scale", -1.0)), 1.4), "guard instance royal archer rgA and unavailable rgG falls back to want")
	var res138alt: Dictionary = game._guard_instance_plan_v138({"gate": true, "slot": 2}, {"grdSp": {"npc": false}, "grdSw": {"npc": true, "clips": {"Idle": {}, "Walk": {}}}})
	var res138none: Dictionary = game._guard_instance_plan_v138({}, {})
	var res138bad1: Dictionary = game._guard_instance_plan_v138([], models138main)
	var res138bad2: Dictionary = game._guard_instance_plan_v138({}, [])
	var res138bad3: Dictionary = game._guard_instance_plan_v138({"slot": "x"}, models138main)
	var res138bad4: Dictionary = game._guard_instance_plan_v138({"gate": 1}, models138main)
	var res138bad5: Dictionary = game._guard_instance_plan_v138({}, {5: {"npc": true}})
	var res138bad6: Dictionary = game._guard_instance_plan_v138({}, {"grdSw": "no"})
	var res138bad7: Dictionary = game._guard_instance_plan_v138({}, {"grdSw": {"npc": "yes"}})
	var res138bad8: Dictionary = game._guard_instance_plan_v138({}, {"grdSw": {"clips": [1]}})
	expect(String(res138alt.get("key", "")) == "grdSw" and res138alt.get("acts", []).size() == 2 and String(res138alt["acts"][1]) == "Walk" and bool(res138none.get("applied", false)) and String(res138none.get("key", "x")) == "" and bool(res138none.get("has_model", true)) == false and is_equal_approx(float(res138none.get("bounding_scale", -1.0)), 0.0) and res138none.get("record", {"x": 1}).is_empty() and res138bad1.is_empty() and res138bad2.is_empty() and res138bad3.is_empty() and res138bad4.is_empty() and res138bad5.is_empty() and res138bad6.is_empty() and res138bad7.is_empty() and res138bad8.is_empty(), "guard instance alt fallback dict clips no-model applied empty and invalid inputs empty")
	var guard138play: Dictionary = {"key": "grdSw", "cur": "Idle", "acts": {"Idle": {"duration": 2.0, "time": 0.5, "enabled": true, "weight": 0.4, "time_scale": 1.0, "loop": "repeat_inf", "clamp": false, "played": true}, "Attack1": {"duration": 1.2, "time": 0.0, "enabled": false, "weight": 0.0, "time_scale": 1.0}}}
	var res138play: Dictionary = game._guard_play_v138(guard138play, "Attack1", 0.08, true, false, 1.5, true, 0.27, 0.99)
	expect(bool(res138play.get("applied", false)) and bool(res138play.get("played", false)) and String(res138play.get("clip", "")) == "Attack1" and String(res138play.get("previous_clip", "")) == "Idle" and is_equal_approx(float(res138play.get("time", -1.0)), 0.27) and is_equal_approx(float(res138play.get("time_scale", -1.0)), 1.5) and String(res138play.get("loop", "")) == "once_clamp" and bool(res138play.get("clamp", false)) and String(res138play.get("crossfade_from", "")) == "Idle" and bool(res138play.get("fade_applied", false)) and String(guard138play.get("cur", "")) == "Attack1" and bool(guard138play["acts"]["Attack1"].get("enabled", false)) and is_equal_approx(float(guard138play["acts"]["Attack1"].get("weight", -1.0)), 1.0) and bool(guard138play["acts"]["Attack1"].get("played", false)) and is_equal_approx(float(guard138play["acts"]["Attack1"].get("time", -1.0)), 0.27) and is_equal_approx(float(guard138play["acts"]["Idle"].get("time", -1.0)), 0.5) and is_equal_approx(float(guard138play["acts"]["Idle"].get("weight", -1.0)), 0.4), "guard play crossfade once explicit t0 writes clip and cur")
	var res138same: Dictionary = game._guard_play_v138(guard138play, "Attack1", 0.08, true, false, 2.0, true, 0.9, 0.5)
	var res138force: Dictionary = game._guard_play_v138(guard138play, "Attack1", 0.08, true, true, 2.0, false, 0.9, 0.5)
	var guard138init: Dictionary = {"key": "grdSp", "cur": null, "acts": {"Walk": {"duration": 2.0, "time": 0.0}}}
	var res138init: Dictionary = game._guard_play_v138(guard138init, "Walk", 0.2, false, false, 0.0, false, 0.0, 0.25)
	var res138missing: Dictionary = game._guard_play_v138(guard138init, "Nope", 0.2, false, false, 1.0, false, 0.0, 0.5)
	expect(bool(res138same.get("played", true)) == false and String(res138same.get("reason", "")) == "same_clip" and is_equal_approx(float(res138same.get("time", -1.0)), 0.27) and bool(res138force.get("played", false)) and is_equal_approx(float(res138force.get("time", -1.0)), 0.0) and is_equal_approx(float(res138force.get("time_scale", -1.0)), 2.0) and bool(res138force.get("fade_applied", true)) == false and bool(res138init.get("played", false)) and String(res138init.get("loop", "")) == "repeat_inf" and bool(res138init.get("clamp", true)) == false and is_equal_approx(float(res138init.get("time", -1.0)), 0.5) and is_equal_approx(float(res138init.get("time_scale", -1.0)), 1.0) and res138init.get("crossfade_from", "x") == null and String(guard138init.get("cur", "")) == "Walk" and bool(res138missing.get("played", true)) == false and String(res138missing.get("reason", "")) == "missing_clip" and String(guard138init.get("cur", "")) == "Walk" and is_equal_approx(float(guard138init["acts"]["Walk"].get("time", -1.0)), 0.5), "guard play same no-force force resets initial random t0 and missing clip no write")
	var guard138victim: Dictionary = {"cur": "Idle", "acts": {"Idle": {"duration": 2.0, "time": 0.5}}}
	var res138pbad1: Dictionary = game._guard_play_v138(guard138victim, "Idle", INF, true, false, 1.0, true, 0.0, 0.0)
	var res138pbad2: Dictionary = game._guard_play_v138(guard138victim, "Idle", 0.1, true, false, 1.0, true, 0.0, 1.0)
	var res138pbad3: Dictionary = game._guard_play_v138(guard138victim, "Idle", 0.1, true, false, 1.0, true, 0.0, -0.1)
	var res138pbad4: Dictionary = game._guard_play_v138(guard138victim, "Idle", 0.1, true, false, 1.0, true, -0.5, 0.0)
	var res138pbad5: Dictionary = game._guard_play_v138([], "Idle", 0.1, true, false, 1.0, true, 0.0, 0.0)
	var res138pbad6: Dictionary = game._guard_play_v138({"acts": []}, "Idle", 0.1, true, false, 1.0, true, 0.0, 0.0)
	var res138pbad7: Dictionary = game._guard_play_v138({"cur": 5, "acts": {"Idle": {"duration": 1.0}}}, "Idle", 0.1, true, false, 1.0, true, 0.0, 0.0)
	var res138pbad8: Dictionary = game._guard_play_v138({"acts": {"Idle": {"duration": "x"}}}, "Idle", 0.1, true, false, 1.0, true, 0.0, 0.0)
	var res138pbad9: Dictionary = game._guard_play_v138({"acts": {"Idle": "no"}}, "Idle", 0.1, true, false, 1.0, true, 0.0, 0.0)
	expect(res138pbad1.is_empty() and res138pbad2.is_empty() and res138pbad3.is_empty() and res138pbad4.is_empty() and res138pbad5.is_empty() and res138pbad6.is_empty() and res138pbad7.is_empty() and res138pbad8.is_empty() and res138pbad9.is_empty() and String(guard138victim.get("cur", "")) == "Idle" and is_equal_approx(float(guard138victim["acts"]["Idle"].get("time", -1.0)), 0.5), "guard play invalid inputs return empty and write nothing")

	var plays138: Array = []
	var hurts138: Array = []
	var play138cb := func(g138, nm138, fade138, once138, force138, ts138, has_t0_138, t0_138, rng138):
		plays138.append({"clip": String(nm138), "fade": float(fade138), "once": bool(once138), "force": bool(force138), "ts": float(ts138), "t0": float(t0_138)})
		return game._guard_play_v138(g138, String(nm138), float(fade138), bool(once138), bool(force138), float(ts138), bool(has_t0_138), float(t0_138), float(rng138))
	var hurt138cb := func(dmg138, n138):
		hurts138.append(float(dmg138))
	var guard138main: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "lastAtk": "Attack1", "acts": {"Idle": {"duration": 2.0, "time": 0.1}, "Attack1": {"duration": 1.0, "time": 0.0}, "Attack2": {"duration": 1.0, "time": 0.0}, "Attack3": {"duration": 1.4, "time": 0.0}}}
	var npc138main: Dictionary = {"gm": guard138main, "atkT": 0.0, "cool": 1.0}
	var res138main: Dictionary = game._guard_strike_v138(npc138main, 14.0, 0.99, play138cb, hurt138cb)
	expect(bool(res138main.get("applied", false)) and String(res138main.get("branch", "")) == "guard" and String(res138main.get("clip", "")) == "Attack3" and int(res138main.get("pool_size", -1)) == 3 and is_equal_approx(float(res138main.get("ti", -1.0)), 1.57) and is_equal_approx(float(res138main.get("lead", -1.0)), 0.5) and is_equal_approx(float(res138main.get("atk_left", -1.0)), 1.1 / 1.5) and is_equal_approx(float(res138main.get("hit_at", -1.0)), 0.5 / 1.5) and bool(res138main.get("play_called", false)) and bool(res138main.get("hurt_called", true)) == false and plays138.size() == 1 and String(plays138[0].get("clip", "")) == "Attack3" and is_equal_approx(float(plays138[0].get("fade", -1.0)), 0.08) and bool(plays138[0].get("once", false)) and bool(plays138[0].get("force", false)) and is_equal_approx(float(plays138[0].get("ts", -1.0)), 1.5) and is_equal_approx(float(plays138[0].get("t0", -1.0)), 1.07) and hurts138.is_empty() and String(guard138main.get("lastAtk", "")) == "Attack3" and is_equal_approx(float(guard138main.get("atkLeft", -1.0)), 1.1 / 1.5) and is_equal_approx(float(guard138main.get("hitAt", -1.0)), 0.5 / 1.5) and is_equal_approx(float(guard138main.get("dmg", -1.0)), 14.0) and is_equal_approx(float(guard138main.get("react", -1.0)), 0.0) and is_equal_approx(float(npc138main.get("atkT", -1.0)), 1.1 / 1.5) and is_equal_approx(float(guard138main.get("pAtk", -1.0)), 1.1 / 1.5) and is_equal_approx(float(npc138main.get("cool", -1.0)), 1.1 / 1.5 + 0.3) and String(guard138main.get("cur", "")) == "Attack3" and is_equal_approx(float(guard138main["acts"]["Attack3"].get("time", -1.0)), 1.07), "guard strike Attack3 lead capped play params writes atk hit cool")
	var guard138avoid: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "lastAtk": "Attack1", "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Attack1": {"duration": 1.0, "time": 0.0}, "Attack2": {"duration": 1.0, "time": 0.0}, "Attack3": {"duration": 1.0, "time": 0.0}}}
	var npc138avoid: Dictionary = {"gm": guard138avoid, "atkT": 0.0, "cool": 0.0}
	var plays_before138avoid: int = plays138.size()
	var res138avoid: Dictionary = game._guard_strike_v138(npc138avoid, 0.0, 0.0, play138cb, hurt138cb)
	expect(String(res138avoid.get("clip", "")) == "Attack2" and String(guard138avoid.get("lastAtk", "")) == "Attack2" and is_equal_approx(float(res138avoid.get("ti", -1.0)), 1.10) and is_equal_approx(float(res138avoid.get("hit_at", -1.0)), 0.0) and is_equal_approx(float(guard138avoid.get("hitAt", -1.0)), 0.0) and is_equal_approx(float(guard138avoid.get("dmg", -1.0)), 0.0) and plays138.size() == plays_before138avoid + 1 and String(plays138[plays138.size() - 1].get("clip", "")) == "Attack2" and is_equal_approx(float(plays138[plays138.size() - 1].get("t0", -1.0)), 0.6) and hurts138.is_empty(), "guard strike lastAtk avoidance next clip and dmg zero hitAt zero")
	var guard138atkonly: Dictionary = {"grd": true, "key": "grdSp", "cur": "Idle", "lastAtk": "Attack", "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Attack": {"duration": 0.9, "time": 0.0}}}
	var npc138atkonly: Dictionary = {"gm": guard138atkonly, "atkT": 0.0, "cool": 0.5}
	var res138atkonly: Dictionary = game._guard_strike_v138(npc138atkonly, 7.0, 0.9, play138cb, hurt138cb)
	expect(String(res138atkonly.get("clip", "")) == "Attack" and int(res138atkonly.get("pool_size", -1)) == 1 and is_equal_approx(float(res138atkonly.get("ti", -1.0)), 0.77) and String(guard138atkonly.get("lastAtk", "")) == "Attack" and bool(guard138atkonly["acts"]["Attack"].get("played", false)) and is_equal_approx(float(guard138atkonly["acts"]["Attack"].get("time", -1.0)), 0.27) and is_equal_approx(float(npc138atkonly.get("cool", -1.0)), 1.1 / 1.5 + 0.3), "guard strike Attack-only fallback pool size one no avoidance")
	var guard138empty: Dictionary = {"grd": true, "key": "grdSw", "hitAt": 0.25, "acts": {"Idle": {"duration": 1.0, "time": 0.0}}}
	var npc138empty: Dictionary = {"gm": guard138empty, "atkT": 0.0, "cool": 2.0}
	var plays_before138empty: int = plays138.size()
	var hurts_before138empty: int = hurts138.size()
	var res138empty: Dictionary = game._guard_strike_v138(npc138empty, 9.0, 0.3, play138cb, hurt138cb)
	expect(String(res138empty.get("branch", "")) == "guard" and String(res138empty.get("clip", "x")) == "" and int(res138empty.get("pool_size", -1)) == 0 and bool(res138empty.get("hurt_called", false)) and bool(res138empty.get("play_called", true)) == false and hurts138.size() == hurts_before138empty + 1 and is_equal_approx(float(hurts138[hurts138.size() - 1]), 9.0) and plays138.size() == plays_before138empty and is_equal_approx(float(res138empty.get("atk_left", -1.0)), 0.0) and is_equal_approx(float(npc138empty.get("atkT", -1.0)), 0.6) and is_equal_approx(float(guard138empty.get("pAtk", -1.0)), 0.6) and is_equal_approx(float(npc138empty.get("cool", -1.0)), 2.0) and is_equal_approx(float(guard138empty.get("hitAt", -1.0)), 0.25), "guard strike empty pool dmg hurts once tail atkT pAtk cool hitAt unchanged")
	var guard138empty0: Dictionary = {"grd": true, "key": "grdSw", "acts": {"Idle": {"duration": 1.0, "time": 0.0}}}
	var npc138empty0: Dictionary = {"gm": guard138empty0, "atkT": 0.0, "cool": 0.1}
	var npc138nogm: Dictionary = {"atkT": 0.0, "cool": 5.0}
	var npc138notgrd: Dictionary = {"gm": {"grd": false, "acts": {}}, "atkT": 0.0, "cool": 1.0}
	var plays_before138fb: int = plays138.size()
	var hurts_before138fb: int = hurts138.size()
	var res138empty0: Dictionary = game._guard_strike_v138(npc138empty0, 0.0, 0.3, play138cb, hurt138cb)
	var res138nogm: Dictionary = game._guard_strike_v138(npc138nogm, 14.0, 0.3, play138cb, hurt138cb)
	var res138notgrd: Dictionary = game._guard_strike_v138(npc138notgrd, 3.0, 0.3, play138cb, hurt138cb)
	expect(bool(res138empty0.get("applied", false)) and bool(res138empty0.get("hurt_called", true)) == false and is_equal_approx(float(npc138empty0.get("atkT", -1.0)), 0.6) and is_equal_approx(float(npc138empty0.get("cool", -1.0)), 0.3) and String(res138nogm.get("branch", "")) == "fallback" and bool(res138nogm.get("hurt_called", false)) and is_equal_approx(float(npc138nogm.get("atkT", -1.0)), 0.6) and is_equal_approx(float(npc138nogm.get("cool", -1.0)), 5.0) and String(res138notgrd.get("branch", "")) == "fallback" and is_equal_approx(float(npc138notgrd.get("cool", -1.0)), 1.0) and not npc138notgrd["gm"].has("pAtk") and plays138.size() == plays_before138fb and hurts138.size() == hurts_before138fb + 2 and is_equal_approx(float(hurts138[hurts138.size() - 2]), 14.0) and is_equal_approx(float(hurts138[hurts138.size() - 1]), 3.0), "guard strike empty pool dmg zero no hurt and non-guard fallback hurt atkT only")
	var guard138victim2: Dictionary = {"grd": true, "key": "grdSw", "lastAtk": "Attack1", "hitAt": 0.25, "acts": {"Attack1": {"duration": 1.0, "time": 0.0}}}
	var npc138victim: Dictionary = {"gm": guard138victim2, "atkT": 0.2, "cool": 1.5}
	var plays_before138bad: int = plays138.size()
	var hurts_before138bad: int = hurts138.size()
	var res138sbad1: Dictionary = game._guard_strike_v138(npc138victim, INF, 0.5, play138cb, hurt138cb)
	var res138sbad2: Dictionary = game._guard_strike_v138(npc138victim, 5.0, 1.0, play138cb, hurt138cb)
	var res138sbad3: Dictionary = game._guard_strike_v138(npc138victim, 5.0, -0.25, play138cb, hurt138cb)
	var res138sbad4: Dictionary = game._guard_strike_v138([], 5.0, 0.5, play138cb, hurt138cb)
	var res138sbad5: Dictionary = game._guard_strike_v138({"gm": "no"}, 5.0, 0.5, play138cb, hurt138cb)
	var res138sbad6: Dictionary = game._guard_strike_v138({"gm": {"grd": "yes"}}, 5.0, 0.5, play138cb, hurt138cb)
	var res138sbad7: Dictionary = game._guard_strike_v138({"gm": {"grd": true, "key": 3, "acts": {}}}, 5.0, 0.5, play138cb, hurt138cb)
	var res138sbad8: Dictionary = game._guard_strike_v138({"gm": {"grd": true, "acts": {"Attack1": "no"}}}, 5.0, 0.5, play138cb, hurt138cb)
	var res138sbad9: Dictionary = game._guard_strike_v138({"gm": {"grd": true, "acts": {}, "hitAt": "x"}}, 5.0, 0.5, play138cb, hurt138cb)
	var res138sbad10: Dictionary = game._guard_strike_v138(npc138victim, 5.0, 0.5, Callable(), hurt138cb)
	var res138sbad11: Dictionary = game._guard_strike_v138(npc138victim, 5.0, 0.5, play138cb, Callable())
	expect(res138sbad1.is_empty() and res138sbad2.is_empty() and res138sbad3.is_empty() and res138sbad4.is_empty() and res138sbad5.is_empty() and res138sbad6.is_empty() and res138sbad7.is_empty() and res138sbad8.is_empty() and res138sbad9.is_empty() and res138sbad10.is_empty() and res138sbad11.is_empty() and is_equal_approx(float(npc138victim.get("atkT", -1.0)), 0.2) and is_equal_approx(float(npc138victim.get("cool", -1.0)), 1.5) and String(guard138victim2.get("lastAtk", "")) == "Attack1" and is_equal_approx(float(guard138victim2.get("hitAt", -1.0)), 0.25) and not guard138victim2.has("atkLeft") and plays138.size() == plays_before138bad and hurts138.size() == hurts_before138bad, "guard strike invalid inputs return empty write nothing call nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var plays_before138on: int = plays138.size()
	var res138on: Dictionary = game._guard_strike_v138({"gm": {"grd": true, "key": "grdSw", "acts": {"Attack2": {"duration": 1.0, "time": 0.0}}}, "cool": 0.0}, 0.0, 0.0, play138cb, hurt138cb)
	expect(is_equal_approx(game.preset_pop, 0.35) and bool(res138on.get("applied", false)) and String(res138on.get("branch", "")) == "guard" and String(res138on.get("clip", "")) == "Attack2" and plays138.size() == plays_before138on + 1, "guard strike ON applicator leaves preset pop and plays attack")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(game.renderer_preset_apply_enabled == false and is_equal_approx(game.preset_pop, 0.7) and bool(res138main.get("applied", false)) and String(res138main.get("clip", "")) == "Attack3", "guard strike restoration leaves switch OFF preset pop medium 0.7 main strike still applied")

	# Batch 139 (#11 slice 31): source
	# part-001:3386-3420 grdAnim actual
	# consumption over caller guard/npc/piv
	# records with caller play/strike/hurt/
	# mixer/stopAll/emissive callables and
	# injected rng01. grdRider/pal/castleTick
	# definition, THREE/mixer/material, hurt
	# itself and production ENV/PL/U not
	# migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "guard anim preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var plays139: Array = []
	var hurts139: Array = []
	var mixers139: Array = []
	var stops139: Array = []
	var semis139: Array = []
	var strikes139: Array = []
	var play139cb := func(g139, nm139, fade139, once139, force139, ts139, has_t0_139, t0_139, rng139):
		plays139.append({"clip": String(nm139), "fade": float(fade139), "once": bool(once139), "force": bool(force139), "ts": float(ts139), "has_t0": bool(has_t0_139), "t0": float(t0_139)})
		return game._guard_play_v138(g139, String(nm139), float(fade139), bool(once139), bool(force139), float(ts139), bool(has_t0_139), float(t0_139), float(rng139))
	var hurt139cb := func(dmg139, n139):
		hurts139.append(float(dmg139))
	var mixer139cb := func(amount139, n139, g139):
		mixers139.append(float(amount139))
	var stop139cb := func(n139, g139):
		stops139.append(1)
	var emis139cb := func(r139, g139c, b139, n139):
		semis139.append([float(r139), float(g139c), float(b139)])
	var strike139cb := func(n139, g139, dmg139, rng139):
		strikes139.append(float(dmg139))
		return game._guard_strike_v138(n139, float(dmg139), float(rng139), play139cb, hurt139cb)
	var guard139idle: Dictionary = {"grd": true, "key": "grdSw", "cur": null, "px": null, "pz": 0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Walk": {"duration": 2.0, "time": 0.0}}}
	var npc139idle: Dictionary = {"gm": guard139idle, "x": 10.0, "z": 20.0, "flash": 0.8, "blkT": 0.15, "group_visible": true, "st": "", "mv": false}
	var piv139idle: Dictionary = {"rotation_x": 0.7, "rotation_z": -0.2, "position_y": 1.5}
	var res139idle: Dictionary = game._guard_anim_v139(npc139idle, piv139idle, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(bool(res139idle.get("applied", false)) and String(res139idle.get("branch", "")) == "mixer" and is_equal_approx(float(res139idle.get("flash", -1.0)), 0.4) and is_equal_approx(float(res139idle.get("blk_t", -1.0)), 0.05) and is_equal_approx(float(piv139idle.get("rotation_x", -1.0)), 0.0) and is_equal_approx(float(piv139idle.get("rotation_z", -1.0)), 0.0) and is_equal_approx(float(piv139idle.get("position_y", -1.0)), 0.0) and String(res139idle.get("locomotion_clip", "")) == "Idle" and is_equal_approx(float(res139idle.get("locomotion_ts", -1.0)), 1.0) and bool(res139idle.get("moving", true)) == false and bool(res139idle.get("mixer_called", false)) and is_equal_approx(float(res139idle.get("mixer_dt", -1.0)), 0.1) and is_equal_approx(float(res139idle.get("acc", -1.0)), 0.0) and is_equal_approx(float(res139idle.get("emissive_r", -1.0)), 0.32) and is_equal_approx(float(res139idle.get("emissive_g", -1.0)), 0.024) and is_equal_approx(float(res139idle.get("emissive_b", -1.0)), 0.012) and plays139.size() == 1 and String(plays139[0].get("clip", "")) == "Idle" and is_equal_approx(float(plays139[0].get("fade", -1.0)), 0.3) and bool(plays139[0].get("once", true)) == false and bool(plays139[0].get("force", true)) == false and bool(plays139[0].get("has_t0", true)) == false and String(guard139idle.get("cur", "")) == "Idle" and is_equal_approx(float(guard139idle["acts"]["Idle"].get("time", -1.0)), 1.0) and is_equal_approx(float(guard139idle.get("px", -1.0)), 10.0) and is_equal_approx(float(guard139idle.get("pz", -1.0)), 20.0) and mixers139.size() == 1 and semis139.size() == 1 and is_equal_approx(float(semis139[0][0]), 0.32), "guard anim idle rest pivot reset flash blk decay emissive mixer acc")
	var guard139walk: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Walk": {"duration": 2.0, "time": 0.0}}}
	var npc139walk: Dictionary = {"gm": guard139walk, "x": 0.2, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": true}
	var piv139walk: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139walk: Dictionary = game._guard_anim_v139(npc139walk, piv139walk, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139walk.get("locomotion_clip", "")) == "Walk" and bool(res139walk.get("moving", false)) and is_equal_approx(float(res139walk.get("vs", -1.0)), 1.2) and is_equal_approx(float(res139walk.get("locomotion_ts", -1.0)), 1.2 / 1.12) and is_equal_approx(float(guard139walk.get("vs", -1.0)), 1.2) and String(guard139walk.get("cur", "")) == "Walk" and is_equal_approx(float(guard139walk["acts"]["Walk"].get("time_scale", -1.0)), 1.2 / 1.12) and String(plays139[plays139.size() - 1].get("clip", "")) == "Walk" and is_equal_approx(float(plays139[plays139.size() - 1].get("fade", -1.0)), 0.2), "guard anim walk vs smoothing gait timeScale")
	var guard139run: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Run": {"duration": 1.0, "time": 0.0}, "Walk": {"duration": 2.0, "time": 0.0}}}
	var npc139run: Dictionary = {"gm": guard139run, "x": 0.9, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": true}
	var piv139run: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139run: Dictionary = game._guard_anim_v139(npc139run, piv139run, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139run.get("locomotion_clip", "")) == "Run" and is_equal_approx(float(res139run.get("vs", -1.0)), 5.4) and is_equal_approx(float(res139run.get("locomotion_ts", -1.0)), 5.4 / 2.66) and String(guard139run.get("cur", "")) == "Run" and is_equal_approx(float(guard139run["acts"]["Run"].get("time_scale", -1.0)), 5.4 / 2.66), "guard anim run vs above threshold gait timeScale")
	var guard139cback: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "CombatWalk": {"duration": 2.0, "time": 0.0}, "CombatWalkBack": {"duration": 2.0, "time": 0.0}}}
	var npc139cback: Dictionary = {"gm": guard139cback, "x": 0.0, "z": 0.2, "face": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "fight", "mv": true}
	var piv139cback: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139cback: Dictionary = game._guard_anim_v139(npc139cback, piv139cback, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139cfwd: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "CombatWalk": {"duration": 2.0, "time": 0.0}, "CombatWalkBack": {"duration": 2.0, "time": 0.0}}}
	var npc139cfwd: Dictionary = {"gm": guard139cfwd, "x": 0.0, "z": -0.2, "face": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "fight", "mv": true}
	var piv139cfwd: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139cfwd: Dictionary = game._guard_anim_v139(npc139cfwd, piv139cfwd, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139cback.get("locomotion_clip", "")) == "CombatWalkBack" and bool(res139cback.get("fight", false)) and is_equal_approx(float(res139cback.get("locomotion_ts", -1.0)), 1.2 / 0.68) and String(guard139cback.get("cur", "")) == "CombatWalkBack" and String(res139cfwd.get("locomotion_clip", "")) == "CombatWalk" and is_equal_approx(float(res139cfwd.get("locomotion_ts", -1.0)), 1.2 / 0.74) and String(guard139cfwd.get("cur", "")) == "CombatWalk", "guard anim combat walk back and forward gait")
	var guard139block: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Block": {"duration": 1.0, "time": 0.0}, "CombatIdle": {"duration": 2.0, "time": 0.0}}}
	var npc139block: Dictionary = {"gm": guard139block, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "fight", "mv": false, "fleeHp": true}
	var piv139block: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139block: Dictionary = game._guard_anim_v139(npc139block, piv139block, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139noflee: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "CombatIdle": {"duration": 2.0, "time": 0.0}}}
	var npc139noflee: Dictionary = {"gm": guard139noflee, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "fight", "mv": false, "fleeHp": true}
	var piv139noflee: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139noflee: Dictionary = game._guard_anim_v139(npc139noflee, piv139noflee, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139block.get("locomotion_clip", "")) == "Block" and bool(res139block.get("fight", false)) and String(guard139block.get("cur", "")) == "Block" and String(res139noflee.get("locomotion_clip", "")) == "CombatIdle" and String(guard139noflee.get("cur", "")) == "CombatIdle", "guard anim fight Block when fleeHp and CombatIdle fallback without Block clip")
	var guard139stance: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Guard": {"duration": 2.0, "time": 0.0}}}
	var npc139stance: Dictionary = {"gm": guard139stance, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false, "castleG": true}
	var piv139stance: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139stance: Dictionary = game._guard_anim_v139(npc139stance, piv139stance, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139noguard: Dictionary = {"grd": true, "key": "grdSw", "cur": "GuardX", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139noguard: Dictionary = {"gm": guard139noguard, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false, "alertT": 2.0}
	var piv139noguard: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139noguard: Dictionary = game._guard_anim_v139(npc139noguard, piv139noguard, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139stance.get("locomotion_clip", "")) == "Guard" and String(guard139stance.get("cur", "")) == "Guard" and String(res139noguard.get("locomotion_clip", "")) == "Idle" and String(guard139noguard.get("cur", "")) == "Idle", "guard anim Guard stance and Idle fallback when Guard clip missing")
	var guard139hitnear: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "hitAt": 0.05, "dmg": 0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139hitnear: Dictionary = {"gm": guard139hitnear, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false, "dead": false}
	var piv139hitnear: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var hurts_before139hit: int = hurts139.size()
	var res139hitnear: Dictionary = game._guard_anim_v139(npc139hitnear, piv139hitnear, 0.1, 10.0, 1.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139hitfar: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "hitAt": 0.05, "dmg": 9.0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139hitfar: Dictionary = {"gm": guard139hitfar, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false, "dead": false}
	var piv139hitfar: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139hitfar: Dictionary = game._guard_anim_v139(npc139hitfar, piv139hitfar, 0.1, 10.0, 10.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(bool(res139hitnear.get("hit_triggered", false)) and bool(res139hitnear.get("hurt_called", false)) and is_equal_approx(float(res139hitnear.get("hurt_dmg", -1.0)), 14.0) and hurts139.size() == hurts_before139hit + 1 and is_equal_approx(float(hurts139[hurts139.size() - 1]), 14.0) and is_equal_approx(float(guard139hitnear.get("hitAt", 99.0)), -0.05) and bool(res139hitfar.get("hit_triggered", true)) == false and bool(res139hitfar.get("hurt_called", true)) == false and hurts139.size() == hurts_before139hit + 1 and is_equal_approx(float(guard139hitfar.get("hitAt", 99.0)), -0.05), "guard anim hitAt crossing hurts fallback 14 only within player distance 3")
	var guard139deadfb: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "dead": false, "hitAt": 0.3, "atkLeft": 0.5, "react": 0.4, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139deadfb: Dictionary = {"gm": guard139deadfb, "x": 0.0, "z": 0.0, "flash": 0.4, "blkT": 0.0, "dead": true, "deadT": 0.1, "group_visible": true}
	var piv139deadfb: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var plays_before139dead: int = plays139.size()
	var mixers_before139dead: int = mixers139.size()
	var res139deadfb: Dictionary = game._guard_anim_v139(npc139deadfb, piv139deadfb, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139deadfb.get("branch", "")) == "dead" and bool(guard139deadfb.get("dead", false)) and is_equal_approx(float(guard139deadfb.get("hitAt", -1.0)), 0.0) and is_equal_approx(float(guard139deadfb.get("atkLeft", -1.0)), 0.0) and is_equal_approx(float(guard139deadfb.get("react", -1.0)), 0.0) and plays139.size() == plays_before139dead + 1 and String(plays139[plays139.size() - 1].get("clip", "")) == "Death" and is_equal_approx(float(plays139[plays139.size() - 1].get("fade", -1.0)), 0.12) and bool(plays139[plays139.size() - 1].get("once", false)) and bool(plays139[plays139.size() - 1].get("force", false)) and is_equal_approx(float(piv139deadfb.get("rotation_x", -1.0)), 1.52 * (1.0 - pow(0.76, 3.0))) and is_equal_approx(float(res139deadfb.get("dead_fallback_rotation_x", -1.0)), 1.52 * (1.0 - pow(0.76, 3.0))) and is_equal_approx(float(res139deadfb.get("emissive_r", -1.0)), 0.0) and is_equal_approx(float(semis139[semis139.size() - 1][0]), 0.0) and is_equal_approx(float(semis139[semis139.size() - 1][1]), 0.0) and bool(res139deadfb.get("mixer_called", false)) and mixers139.size() == mixers_before139dead + 1 and is_equal_approx(float(res139deadfb.get("flash", -1.0)), 0.0), "guard anim dead first frame Death play black emissive fallback rotation mixer")
	var guard139dead: Dictionary = {"grd": true, "key": "grdSw", "cur": null, "dead": false, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Death": {"duration": 1.5, "time": 0.0}}}
	var npc139dead: Dictionary = {"gm": guard139dead, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "dead": true, "deadT": 0.5, "group_visible": true}
	var piv139dead: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var plays_before139dead2: int = plays139.size()
	var mixers_before139dead2: int = mixers139.size()
	var res139dead1: Dictionary = game._guard_anim_v139(npc139dead, piv139dead, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139dead2: Dictionary = game._guard_anim_v139(npc139dead, piv139dead, 0.1, 100.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139dead1.get("branch", "")) == "dead" and String(guard139dead.get("cur", "")) == "Death" and bool(guard139dead["acts"]["Death"].get("played", false)) and is_equal_approx(float(piv139dead.get("rotation_x", -1.0)), 0.0) and res139dead1.get("dead_fallback_rotation_x", "x") == null and plays139.size() == plays_before139dead2 + 1 and mixers139.size() == mixers_before139dead2 + 1 and String(res139dead2.get("branch", "")) == "dead" and bool(res139dead2.get("mixer_called", true)) == false and plays139.size() == plays_before139dead2 + 1 and mixers139.size() == mixers_before139dead2 + 1 and is_equal_approx(float(piv139dead.get("rotation_x", -1.0)), 0.0), "guard anim dead with Death clip no fallback second frame no replay far no mixer")
	var guard139revive: Dictionary = {"grd": true, "key": "grdSw", "cur": "Death", "dead": true, "px": 5.0, "pz": 6.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Death": {"duration": 1.5, "time": 0.0}}}
	var npc139revive: Dictionary = {"gm": guard139revive, "x": 3.0, "z": 4.0, "flash": 0.0, "blkT": 0.0, "dead": false, "group_visible": true, "st": "", "mv": false}
	var piv139revive: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var stops_before139rev: int = stops139.size()
	var res139revive: Dictionary = game._guard_anim_v139(npc139revive, piv139revive, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(bool(res139revive.get("revived", false)) and stops139.size() == stops_before139rev + 1 and bool(guard139revive.get("dead", true)) == false and String(guard139revive.get("cur", "")) == "Idle" and String(res139revive.get("locomotion_clip", "")) == "Idle" and is_equal_approx(float(guard139revive.get("px", -1.0)), 3.0) and is_equal_approx(float(guard139revive.get("pz", -1.0)), 4.0) and String(res139revive.get("branch", "")) == "mixer", "guard anim revive stops all clears cur and px then locomotion")
	var guard139parry: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "pHit": 0, "atkLeft": 0.5, "hitAt": 0.3, "react": 0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Parry": {"duration": 1.0, "time": 0.0}, "BlockHit": {"duration": 1.0, "time": 0.0}, "Hit": {"duration": 1.0, "time": 0.0}}}
	var npc139parry: Dictionary = {"gm": guard139parry, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.5, "atkT": 0.0, "hitT": 1.0, "group_visible": true, "st": "", "mv": false}
	var piv139parry: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var plays_before139parry: int = plays139.size()
	var res139parry: Dictionary = game._guard_anim_v139(npc139parry, piv139parry, 0.1, 10.0, 0.0, 0.0, 0.3, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(bool(res139parry.get("hit_new", false)) and String(res139parry.get("react_clip", "")) == "Parry" and is_equal_approx(float(res139parry.get("blk_t", -1.0)), 0.4) and is_equal_approx(float(guard139parry.get("react", -1.0)), 0.65) and is_equal_approx(float(guard139parry.get("atkLeft", -1.0)), 0.4) and plays139.size() == plays_before139parry + 1 and String(plays139[plays139.size() - 1].get("clip", "")) == "Parry" and is_equal_approx(float(plays139[plays139.size() - 1].get("ts", -1.0)), 1.3) and is_equal_approx(float(plays139[plays139.size() - 1].get("t0", -1.0)), 0.0) and bool(plays139[plays139.size() - 1].get("once", false)) and bool(plays139[plays139.size() - 1].get("force", false)) and String(res139parry.get("locomotion_clip", "x")) == "", "guard anim hitNew Parry blocking rng below 0.6 react 0.75 ts 1.3")
	var guard139blockhit: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "pHit": 0, "atkLeft": 0.5, "react": 0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Parry": {"duration": 1.0, "time": 0.0}, "BlockHit": {"duration": 1.0, "time": 0.0}, "Hit": {"duration": 1.0, "time": 0.0}}}
	var npc139blockhit: Dictionary = {"gm": guard139blockhit, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.5, "atkT": 0.0, "hitT": 1.0, "group_visible": true, "st": "", "mv": false}
	var piv139blockhit: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139blockhit: Dictionary = game._guard_anim_v139(npc139blockhit, piv139blockhit, 0.1, 10.0, 0.0, 0.0, 0.9, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139blockhit.get("react_clip", "")) == "BlockHit" and is_equal_approx(float(guard139blockhit.get("react", -1.0)), 0.65) and String(plays139[plays139.size() - 1].get("clip", "")) == "BlockHit" and is_equal_approx(float(plays139[plays139.size() - 1].get("ts", -1.0)), 1.6) and is_equal_approx(float(plays139[plays139.size() - 1].get("t0", -1.0)), 0.2) and String(guard139blockhit.get("cur", "")) == "BlockHit", "guard anim hitNew BlockHit blocking rng at least 0.6 ts 1.6 t0 0.2")
	var guard139hit: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "pHit": 0, "atkLeft": 0.5, "hitAt": 0.3, "react": 0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Hit": {"duration": 1.0, "time": 0.0}}}
	var npc139hit: Dictionary = {"gm": guard139hit, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "atkT": 0.0, "hitT": 1.0, "group_visible": true, "st": "", "mv": false}
	var piv139hit: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139hit: Dictionary = game._guard_anim_v139(npc139hit, piv139hit, 0.1, 10.0, 0.0, 0.0, 0.9, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139nohit: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "pHit": 0, "atkLeft": 0.5, "react": 0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "BlockHit": {"duration": 1.0, "time": 0.0}}}
	var npc139nohit: Dictionary = {"gm": guard139nohit, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "atkT": 0.0, "hitT": 1.0, "group_visible": true, "st": "", "mv": false}
	var piv139nohit: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var plays_before139nohit: int = plays139.size()
	var res139nohit: Dictionary = game._guard_anim_v139(npc139nohit, piv139nohit, 0.1, 10.0, 0.0, 0.0, 0.9, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(String(res139hit.get("react_clip", "")) == "Hit" and is_equal_approx(float(guard139hit.get("react", -1.0)), 0.4) and is_equal_approx(float(guard139hit.get("atkLeft", -1.0)), 0.0) and is_equal_approx(float(guard139hit.get("hitAt", -1.0)), 0.0) and String(plays139[plays139.size() - 1].get("clip", "")) == "Hit" and is_equal_approx(float(plays139[plays139.size() - 1].get("ts", -1.0)), 1.3) and String(res139nohit.get("react_clip", "x")) == "" and plays139.size() == plays_before139nohit and is_equal_approx(float(guard139nohit.get("atkLeft", -1.0)), 0.4) and is_equal_approx(float(guard139nohit.get("react", -1.0)), 0.0), "guard anim hitNew Hit unblocked clears atkLeft hitAt and no clip when Hit missing")
	var guard139atknew: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "lastAtk": "Attack1", "pAtk": 0, "atkLeft": 0, "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}, "Attack1": {"duration": 1.0, "time": 0.0}, "Attack2": {"duration": 1.0, "time": 0.0}, "Attack3": {"duration": 1.4, "time": 0.0}}}
	var npc139atknew: Dictionary = {"gm": guard139atknew, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "atkT": 1.0, "hitT": 0.0, "cool": 0.0, "group_visible": true, "st": "", "mv": false}
	var piv139atknew: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var strikes_before139atk: int = strikes139.size()
	var res139atknew: Dictionary = game._guard_anim_v139(npc139atknew, piv139atknew, 0.1, 10.0, 0.0, 0.0, 0.0, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139far: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0.5, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139far: Dictionary = {"gm": guard139far, "x": 0.0, "z": 0.0, "flash": 0.8, "blkT": 0.0, "group_visible": true, "st": "", "mv": false}
	var piv139far: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var mixers_before139far: int = mixers139.size()
	var res139far: Dictionary = game._guard_anim_v139(npc139far, piv139far, 0.1, 100.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139throttle: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139throttle: Dictionary = {"gm": guard139throttle, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false, "skel": false, "si": 1}
	var piv139throttle: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139throttle: Dictionary = game._guard_anim_v139(npc139throttle, piv139throttle, 0.1, 50.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139pass: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139pass: Dictionary = {"gm": guard139pass, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false, "skel": false, "si": 3}
	var piv139pass: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var res139pass: Dictionary = game._guard_anim_v139(npc139pass, piv139pass, 0.1, 50.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	expect(bool(res139atknew.get("atk_new", false)) and bool(res139atknew.get("strike_called", false)) and strikes139.size() == strikes_before139atk + 1 and String(guard139atknew.get("lastAtk", "")) == "Attack2" and String(plays139[plays139.size() - 4].get("clip", "")) == "Attack2" and is_equal_approx(float(guard139atknew.get("atkLeft", -1.0)), 1.1 / 1.5 - 0.1) and is_equal_approx(float(npc139atknew.get("atkT", -1.0)), 1.1 / 1.5) and String(res139far.get("branch", "")) == "far_hidden" and is_equal_approx(float(res139far.get("acc", -1.0)), 0.0) and is_equal_approx(float(guard139far.get("acc", -1.0)), 0.0) and is_equal_approx(float(res139far.get("emissive_r", -1.0)), 0.32) and String(res139throttle.get("branch", "")) == "skel_throttle" and is_equal_approx(float(res139throttle.get("acc", -1.0)), 0.1) and bool(res139throttle.get("mixer_called", true)) == false and String(res139pass.get("branch", "")) == "mixer" and bool(res139pass.get("mixer_called", false)) and is_equal_approx(float(res139pass.get("acc", -1.0)), 0.0), "guard anim atkNew strike delegation plus far hidden acc reset and skel throttle pass")
	var guard139victim: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.5}}}
	var npc139victim: Dictionary = {"gm": guard139victim, "x": 0.0, "z": 0.0, "flash": 0.8, "blkT": 0.3, "group_visible": true, "st": "", "mv": false}
	var piv139victim: Dictionary = {"rotation_x": 0.7, "rotation_z": 0.1, "position_y": 2.0}
	var plays_before139bad: int = plays139.size()
	var hurts_before139bad: int = hurts139.size()
	var mixers_before139bad: int = mixers139.size()
	var stops_before139bad: int = stops139.size()
	var semis_before139bad: int = semis139.size()
	var strikes_before139bad: int = strikes139.size()
	var res139bad1: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, INF, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad2: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, -1.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad3: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 1.0, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad4: Dictionary = game._guard_anim_v139([], piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad5: Dictionary = game._guard_anim_v139(npc139victim, [], 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad6: Dictionary = game._guard_anim_v139({}, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad7: Dictionary = game._guard_anim_v139({"gm": {}}, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var npc139badflash: Dictionary = npc139victim.duplicate()
	npc139badflash["flash"] = "x"
	var res139bad8: Dictionary = game._guard_anim_v139(npc139badflash, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var npc139baddead: Dictionary = npc139victim.duplicate()
	npc139baddead["dead"] = "yes"
	var res139bad9: Dictionary = game._guard_anim_v139(npc139baddead, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var guard139badpx: Dictionary = guard139victim.duplicate()
	guard139badpx["px"] = "x"
	var npc139badpx: Dictionary = npc139victim.duplicate()
	npc139badpx["gm"] = guard139badpx
	var res139bad10: Dictionary = game._guard_anim_v139(npc139badpx, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var npc139badface: Dictionary = npc139victim.duplicate()
	npc139badface["face"] = INF
	var res139bad11: Dictionary = game._guard_anim_v139(npc139badface, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad12: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, -1, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad13: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, Callable(), strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad14: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, Callable(), hurt139cb, mixer139cb, stop139cb, emis139cb)
	var res139bad15: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, Callable(), mixer139cb, stop139cb, emis139cb)
	var res139bad16: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, Callable(), stop139cb, emis139cb)
	var res139bad17: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, Callable(), emis139cb)
	var res139bad18: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, Callable())
	var res139bad19: Dictionary = game._guard_anim_v139(npc139victim, piv139victim, 0.1, 10.0, INF, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var guard139on: Dictionary = {"grd": true, "key": "grdSw", "cur": "Idle", "px": 0.0, "pz": 0.0, "vs": 0, "acc": 0, "acts": {"Idle": {"duration": 2.0, "time": 0.0}}}
	var npc139on: Dictionary = {"gm": guard139on, "x": 0.0, "z": 0.0, "flash": 0.0, "blkT": 0.0, "group_visible": true, "st": "", "mv": false}
	var piv139on: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
	var plays_before139on: int = plays139.size()
	var res139on: Dictionary = game._guard_anim_v139(npc139on, piv139on, 0.1, 10.0, 0.0, 0.0, 0.5, 0, play139cb, strike139cb, hurt139cb, mixer139cb, stop139cb, emis139cb)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(res139bad1.is_empty() and res139bad2.is_empty() and res139bad3.is_empty() and res139bad4.is_empty() and res139bad5.is_empty() and res139bad6.is_empty() and res139bad7.is_empty() and res139bad8.is_empty() and res139bad9.is_empty() and res139bad10.is_empty() and res139bad11.is_empty() and res139bad12.is_empty() and res139bad13.is_empty() and res139bad14.is_empty() and res139bad15.is_empty() and res139bad16.is_empty() and res139bad17.is_empty() and res139bad18.is_empty() and res139bad19.is_empty() and String(guard139victim.get("cur", "")) == "Idle" and is_equal_approx(float(npc139victim.get("flash", -1.0)), 0.8) and is_equal_approx(float(piv139victim.get("rotation_x", -1.0)), 0.7) and is_equal_approx(float(guard139victim["acts"]["Idle"].get("time", -1.0)), 0.5) and plays139.size() == plays_before139bad + 1 and hurts139.size() == hurts_before139bad and mixers139.size() == mixers_before139bad + 1 and stops139.size() == stops_before139bad and semis139.size() == semis_before139bad + 1 and strikes139.size() == strikes_before139bad and is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res139on.get("applied", false)) and String(res139on.get("branch", "")) == "mixer" and String(res139on.get("locomotion_clip", "")) == "Idle" and plays139.size() == plays_before139on + 1 and bool(res139idle.get("applied", false)) and String(res139idle.get("branch", "")) == "mixer", "guard anim invalid inputs empty write nothing call nothing ON pop 0.35 and restoration OFF pop 0.7 main idle still applied")

	# Batch 140 (#11 slice 32): source
	# part-001:3421-3446 grdRider actual
	# consumption over caller models/bones/
	# wrap/seat records with caller clone/
	# mixer/pose/add callables. palSym/palMark/
	# palHorn/palNotice/palAlarmOn/palCalm,
	# castleTick definition, THREE/skClone/
	# mixer/material/node creation and
	# production MODELS/SOLH not migrated, no
	# production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "guard rider preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var clones140: Array = []
	var mixers140: Array = []
	var poses140: Array = []
	var adds140: Array = []
	var clone140cb := func(k140):
		clones140.append(String(k140))
		return {"cloned_key": String(k140)}
	var mixer140cb := func(inst140, clip140, t140):
		mixers140.append({"clip": String(clip140), "t": float(t140)})
	var pose140cb := func(bn140, cn140, dir140):
		poses140.append({"bone": String(bn140), "child": String(cn140), "dir": dir140})
	var add140cb := func(w140, piv140):
		adds140.append(piv140)
	var bones140make := func(toes140, arms140):
		var bd140: Dictionary = {"Hips": {"world_position": Vector3(0.0, 1.0, 0.5), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}, "LeftUpLeg": {"world_position": Vector3(0.2, 1.0, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}, "RightUpLeg": {"world_position": Vector3(-0.2, 1.0, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}, "LeftLeg": {"world_position": Vector3(0.25, 0.5, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}, "RightLeg": {"world_position": Vector3(-0.25, 0.5, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}, "LeftFoot": {"world_position": Vector3(0.25, 0.05, 0.05), "is_bone": true, "is_mesh": true, "frustum_culled": true, "cast_shadow": true}, "RightFoot": {"world_position": Vector3(-0.25, 0.05, 0.05), "is_bone": true, "is_mesh": true, "frustum_culled": true, "cast_shadow": true}}
		if toes140:
			bd140["LeftToeBase"] = {"world_position": Vector3(0.25, 0.0, 0.15), "is_bone": true, "is_mesh": true, "frustum_culled": true, "cast_shadow": true}
			bd140["RightToeBase"] = {"world_position": Vector3(-0.25, 0.0, 0.15), "is_bone": true, "is_mesh": true, "frustum_culled": true, "cast_shadow": true}
		if arms140:
			bd140["LeftArm"] = {"world_position": Vector3(0.3, 1.4, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
			bd140["LeftForeArm"] = {"world_position": Vector3(0.35, 1.0, 0.1), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
			bd140["LeftHand"] = {"world_position": Vector3(0.3, 0.9, 0.3), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
		return bd140
	var models140main: Dictionary = {"grdSw": {"npc": true, "clips": {"Idle": {}, "Guard": {}}}, "grdSp": {"npc": true, "clips": {"Idle": {}}}}
	var seat140main: Dictionary = {"seatY": 1.4, "seatZ": 2.0, "gSeat": 0.1}
	var bones140main: Dictionary = bones140make.call(true, true)
	var wrap140main: Dictionary = {}
	var res140main: Dictionary = game._guard_rider_v140(models140main, bones140main, wrap140main, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var aim140main: Array = res140main.get("aims", [])
	var piv140main: Dictionary = res140main.get("pivot", {})
	var pos140main: Array = piv140main.get("position", [])
	var laid140: Vector3 = bones140main["LeftUpLeg"]["aim_dir"]
	expect(bool(res140main.get("applied", false)) and String(res140main.get("branch", "")) == "rider" and String(res140main.get("key", "")) == "grdSw" and String(res140main.get("clip", "")) == "Idle" and bool(res140main.get("mixer_called", false)) and aim140main.size() == 8 and poses140.size() == 8 and clones140.size() == 1 and String(clones140[0]) == "grdSw" and mixers140.size() == 1 and String(mixers140[0].get("clip", "")) == "Idle" and is_equal_approx(float(mixers140[0].get("t", -1.0)), 0.4) and adds140.size() == 1 and int(res140main.get("rider_count", -1)) == 1 and is_equal_approx(float(res140main.get("hip_y", -1.0)), 1.0) and String(piv140main.get("name", "")) == "grdRider" and is_equal_approx(float(piv140main.get("rotation_y", -1.0)), PI) and pos140main.size() == 3 and is_equal_approx(float(pos140main[0]), 0.0) and is_equal_approx(float(pos140main[1]), 0.5) and is_equal_approx(float(pos140main[2]), 2.5) and bool(bones140main["Hips"].get("frustum_culled", true)) == false and bool(bones140main["LeftFoot"].get("cast_shadow", true)) == false and String(aim140main[0].get("bone", "")) == "LeftUpLeg" and String(aim140main[0].get("child", "")) == "LeftLeg" and String(aim140main[2].get("bone", "")) == "LeftFoot" and String(aim140main[2].get("child", "")) == "LeftToeBase" and String(aim140main[5].get("bone", "")) == "RightFoot" and String(aim140main[6].get("bone", "")) == "LeftArm" and String(aim140main[7].get("bone", "")) == "LeftForeArm" and String(aim140main[7].get("child", "")) == "LeftHand", "guard rider grdSw Idle clone mixer 0.4 poses pivot seatY gSeat seatZ hip count traverse flags")
	var toe140dir: Array = aim140main[2].get("dir", [])
	var leg140dir: Array = aim140main[1].get("dir", [])
	var arm140dir: Array = aim140main[6].get("dir", [])
	var fore140dir: Array = aim140main[7].get("dir", [])
	expect(toe140dir.size() == 3 and is_equal_approx(float(toe140dir[0]), 0.0) and is_equal_approx(float(toe140dir[1]), -0.25 / sqrt(1.0625)) and is_equal_approx(float(toe140dir[2]), 1.0 / sqrt(1.0625)) and is_equal_approx(float(leg140dir[0]), 0.1 / sqrt(0.935)) and is_equal_approx(float(leg140dir[1]), -0.95 / sqrt(0.935)) and is_equal_approx(float(leg140dir[2]), -0.15 / sqrt(0.935)) and is_equal_approx(float(arm140dir[0]), 0.1 / sqrt(0.8525)) and is_equal_approx(float(arm140dir[1]), -0.8 / sqrt(0.8525)) and is_equal_approx(float(arm140dir[2]), 0.45 / sqrt(0.8525)) and is_equal_approx(float(fore140dir[0]), -0.25 / sqrt(0.9125)) and is_equal_approx(float(fore140dir[1]), -0.2 / sqrt(0.9125)) and is_equal_approx(float(fore140dir[2]), 0.9 / sqrt(0.9125)) and is_equal_approx(laid140.x, 0.42 / sqrt(1.0648)) and is_equal_approx(laid140.y, -0.28 / sqrt(1.0648)) and is_equal_approx(laid140.z, 0.9 / sqrt(1.0648)), "guard rider normalized aim dirs toe leg arm forearm and bone aim_dir write")
	var bones140fb: Dictionary = bones140make.call(true, true)
	var models140fb: Dictionary = {"grdSw": {"npc": false, "clips": {"Idle": {}}}, "grdSp": {"npc": true, "clips": {"Guard": {}}}}
	var res140fb: Dictionary = game._guard_rider_v140(models140fb, bones140fb, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(String(res140fb.get("key", "")) == "grdSp" and String(res140fb.get("clip", "")) == "Guard" and String(clones140[clones140.size() - 1]) == "grdSp" and String(mixers140[mixers140.size() - 1].get("clip", "")) == "Guard", "guard rider falls back to grdSp and Guard clip when grdSw not npc and Idle missing")
	var clones_before140nm: int = clones140.size()
	var poses_before140nm: int = poses140.size()
	var res140nm: Dictionary = game._guard_rider_v140({"grdSw": {"npc": false, "clips": {"Idle": {}}}, "grdSp": {"npc": false, "clips": {"Guard": {}}}}, bones140make.call(true, true), {}, seat140main, 2, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(bool(res140nm.get("applied", false)) and String(res140nm.get("branch", "")) == "no_model" and String(res140nm.get("key", "x")) == "" and Array(res140nm.get("aims", [])).size() == 0 and int(res140nm.get("rider_count", -1)) == 2 and clones140.size() == clones_before140nm and poses140.size() == poses_before140nm, "guard rider no npc model returns no_model branch with count kept and no calls")
	var poses_before140opt: int = poses140.size()
	var res140opt: Dictionary = game._guard_rider_v140(models140main, bones140make.call(false, false), {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(String(res140opt.get("branch", "")) == "rider" and Array(res140opt.get("aims", [])).size() == 4 and poses140.size() == poses_before140opt + 4, "guard rider missing toe and arm bones skipped leaving four leg aims")
	var bones140toe: Dictionary = bones140make.call(false, false)
	bones140toe["LeftToeBase"] = {"world_position": Vector3(0.25, 0.0, 0.15), "is_bone": true, "is_mesh": true, "frustum_culled": true, "cast_shadow": true}
	var res140toe: Dictionary = game._guard_rider_v140(models140main, bones140toe, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var aim140toe: Array = res140toe.get("aims", [])
	expect(aim140toe.size() == 5 and String(aim140toe[2].get("bone", "")) == "LeftFoot" and String(aim140toe[2].get("child", "")) == "LeftToeBase" and String(aim140toe[3].get("bone", "")) == "RightUpLeg", "guard rider only present left toe aimed right toe skipped in source order")
	var bones140armA: Dictionary = bones140make.call(false, false)
	bones140armA["LeftForeArm"] = {"world_position": Vector3(0.35, 1.0, 0.1), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	bones140armA["LeftHand"] = {"world_position": Vector3(0.3, 0.9, 0.3), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	var res140armA: Dictionary = game._guard_rider_v140(models140main, bones140armA, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var bones140armB: Dictionary = bones140make.call(false, false)
	bones140armB["LeftArm"] = {"world_position": Vector3(0.3, 1.4, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	bones140armB["LeftHand"] = {"world_position": Vector3(0.3, 0.9, 0.3), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	var res140armB: Dictionary = game._guard_rider_v140(models140main, bones140armB, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var aim140armA: Array = res140armA.get("aims", [])
	var aim140armB: Array = res140armB.get("aims", [])
	expect(aim140armA.size() == 5 and String(aim140armA[4].get("bone", "")) == "LeftForeArm" and String(aim140armA[4].get("child", "")) == "LeftHand" and aim140armB.size() == 4, "guard rider forearm hand aimed without upper arm both arm aims skipped without forearm")
	var res140nogseat: Dictionary = game._guard_rider_v140(models140main, bones140make.call(true, true), {}, {"seatY": 1.4, "seatZ": 2.0}, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var pos140nogseat: Array = Dictionary(res140nogseat.get("pivot", {})).get("position", [])
	expect(is_equal_approx(float(pos140nogseat[1]), 0.4) and is_equal_approx(float(pos140nogseat[2]), 2.5), "guard rider absent gSeat defaults zero in pivot y")
	var res140cnt: Dictionary = game._guard_rider_v140(models140main, bones140make.call(true, true), {}, seat140main, 3, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(String(res140cnt.get("branch", "")) == "rider" and int(res140cnt.get("rider_count", -1)) == 4, "guard rider returned count increments caller counter from three to four")
	var mixers_before140nc: int = mixers140.size()
	var res140nc: Dictionary = game._guard_rider_v140({"grdSw": {"npc": true, "clips": {"Walk": {}}}}, bones140make.call(true, true), {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(String(res140nc.get("branch", "")) == "rider" and String(res140nc.get("clip", "x")) == "" and bool(res140nc.get("mixer_called", true)) == false and mixers140.size() == mixers_before140nc and Array(res140nc.get("aims", [])).size() == 8, "guard rider without Idle or Guard clip skips mixer still adds rider")
	var bones140victim: Dictionary = bones140make.call(true, true)
	bones140victim.erase("LeftFoot")
	var clones_before140bad: int = clones140.size()
	var poses_before140bad: int = poses140.size()
	var adds_before140bad: int = adds140.size()
	var res140bad1: Dictionary = game._guard_rider_v140(models140main, bones140victim, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(res140bad1.is_empty() and bool(bones140victim["Hips"].get("frustum_culled", false)) == true and not bones140victim["LeftUpLeg"].has("aim_dir") and clones140.size() == clones_before140bad and poses140.size() == poses_before140bad and adds140.size() == adds_before140bad, "guard rider missing required LeftFoot returns empty writes nothing calls nothing")
	var bones140victim2: Dictionary = bones140make.call(true, true)
	var clones_before140bad2: int = clones140.size()
	var res140bad2: Dictionary = game._guard_rider_v140(5, bones140victim2, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var res140bad3: Dictionary = game._guard_rider_v140(models140main, "x", {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var res140bad4: Dictionary = game._guard_rider_v140(models140main, bones140victim2, {}, [], 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var res140bad5: Dictionary = game._guard_rider_v140(models140main, bones140victim2, 3, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var res140bad6: Dictionary = game._guard_rider_v140(models140main, bones140victim2, {}, seat140main, -1, clone140cb, mixer140cb, pose140cb, add140cb)
	expect(res140bad2.is_empty() and res140bad3.is_empty() and res140bad4.is_empty() and res140bad5.is_empty() and res140bad6.is_empty() and bool(bones140victim2["Hips"].get("frustum_culled", false)) == true and not bones140victim2["LeftUpLeg"].has("aim_dir") and clones140.size() == clones_before140bad2, "guard rider invalid container types and negative counter return empty write nothing call nothing")
	var bones140victim3: Dictionary = bones140make.call(true, true)
	var mixers_before140bad3: int = mixers140.size()
	var poses_before140bad3: int = poses140.size()
	var res140bad7: Dictionary = game._guard_rider_v140(models140main, bones140victim3, {}, {"seatY": INF, "seatZ": 2.0}, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var bones140badinf: Dictionary = bones140make.call(true, true)
	bones140badinf["Hips"] = {"world_position": Vector3(INF, 1.0, 0.5), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	var res140bad8: Dictionary = game._guard_rider_v140(models140main, bones140badinf, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var bones140baddeg: Dictionary = bones140make.call(true, true)
	bones140baddeg["LeftUpLeg"] = {"world_position": Vector3(-0.2, 1.0, 0.0), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	var res140bad9: Dictionary = game._guard_rider_v140(models140main, bones140baddeg, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var res140bad10: Dictionary = game._guard_rider_v140(models140main, bones140victim3, {}, seat140main, 0, Callable(), mixer140cb, pose140cb, add140cb)
	var res140bad11: Dictionary = game._guard_rider_v140({"grdSw": {"npc": true, "clips": 5}}, bones140victim3, {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var clone140badcb := func(k140):
		return 5
	var res140bad12: Dictionary = game._guard_rider_v140(models140main, bones140victim3, {}, seat140main, 0, clone140badcb, mixer140cb, pose140cb, add140cb)
	expect(res140bad7.is_empty() and res140bad8.is_empty() and res140bad9.is_empty() and res140bad10.is_empty() and res140bad11.is_empty() and res140bad12.is_empty() and bool(bones140victim3["Hips"].get("frustum_culled", false)) == true and not bones140victim3["LeftUpLeg"].has("aim_dir") and mixers140.size() == mixers_before140bad3 and poses140.size() == poses_before140bad3, "guard rider invalid seat bone infinity degenerate hip axis callable clips and clone result return empty write nothing")
	var bones140piv: Dictionary = bones140make.call(false, false)
	bones140piv["Hips"] = {"world_position": Vector3(0.0, 1.2, 1.5), "is_bone": true, "is_mesh": false, "frustum_culled": true, "cast_shadow": true}
	var res140piv: Dictionary = game._guard_rider_v140(models140main, bones140piv, {}, {"seatY": 2.0, "seatZ": -1.0, "gSeat": -0.3}, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	var pos140piv: Array = Dictionary(res140piv.get("pivot", {})).get("position", [])
	expect(is_equal_approx(float(res140piv.get("hip_y", -1.0)), 1.2) and pos140piv.size() == 3 and is_equal_approx(float(pos140piv[1]), 0.5) and is_equal_approx(float(pos140piv[2]), 0.5), "guard rider pivot uses Hips y and z offsets with seat values")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var adds_before140on: int = adds140.size()
	var res140on: Dictionary = game._guard_rider_v140(models140main, bones140make.call(true, true), {}, seat140main, 0, clone140cb, mixer140cb, pose140cb, add140cb)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res140on.get("applied", false)) and String(res140on.get("branch", "")) == "rider" and adds140.size() == adds_before140on + 1 and bool(res140main.get("applied", false)) and String(res140main.get("branch", "")) == "rider" and res140bad1.is_empty() and res140bad7.is_empty(), "guard rider ON applicator pop 0.35 during run restoration OFF pop 0.7 main rider still applied invalid still empty")

	# Batch 141 (#11 slice 33): source
	# part-001:3448-3459 palSym/palMark actual
	# consumption over caller cache/npc/group
	# records with caller make/add callables.
	# palHorn/palNotice/palAlarmOn/palCalm,
	# castleTick definition, canvas texture/
	# sprite material/node creation and
	# production guard records not migrated,
	# no production caller, no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "pal mark preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var makes141: Array = []
	var adds141: Array = []
	var make141cb := func(desc141):
		makes141.append(desc141.duplicate())
		return {"map_ch": String(desc141.get("ch", "")), "color": String(desc141.get("color", "")), "depth_test": false, "transparent": true}
	var add141cb := func(g141, spr141):
		adds141.append({"g": g141, "sprite": spr141.duplicate() if typeof(spr141) == TYPE_DICTIONARY else spr141})
	var cache141: Dictionary = {}
	var sym141bang: Dictionary = game._pal_symbol_v141(cache141, "!", make141cb)
	var desc141bang: Dictionary = sym141bang.get("desc", {})
	var mat141bang: Dictionary = sym141bang.get("material", {})
	expect(bool(sym141bang.get("applied", false)) and String(sym141bang.get("branch", "")) == "created" and bool(sym141bang.get("created", false)) and String(sym141bang.get("color", "")) == "#ff5a4a" and makes141.size() == 1 and int(desc141bang.get("canvas", -1)) == 96 and String(desc141bang.get("bg", "")) == "rgba(14,18,24,.88)" and int(desc141bang.get("stroke_width", -1)) == 5 and int(desc141bang.get("circle_radius", -1)) == 40 and is_equal_approx(float(desc141bang.get("arc_end", -1.0)), 6.284) and String(desc141bang.get("font", "")) == "bold 62px sans-serif" and String(desc141bang.get("text_align", "")) == "center" and String(desc141bang.get("text_baseline", "")) == "middle" and String(desc141bang.get("texture_color_space", "")) == "srgb" and bool(desc141bang.get("material_depth_test", true)) == false and bool(desc141bang.get("material_transparent", false)) == true and String(mat141bang.get("map_ch", "")) == "!" and cache141.has("!") and Dictionary(cache141["!"]).get("map_ch", "") == "!", "pal symbol bang created red canvas desc material cached")
	var sym141bang2: Dictionary = game._pal_symbol_v141(cache141, "!", make141cb)
	expect(String(sym141bang2.get("branch", "")) == "cached" and bool(sym141bang2.get("created", true)) == false and makes141.size() == 1 and String(Dictionary(sym141bang2.get("material", {})).get("map_ch", "")) == "!", "pal symbol bang cached hit makes no second material")
	var sym141q: Dictionary = game._pal_symbol_v141(cache141, "?", make141cb)
	expect(String(sym141q.get("branch", "")) == "created" and String(sym141q.get("color", "")) == "#ffd257" and makes141.size() == 2 and cache141.has("?"), "pal symbol question created yellow and cached")
	var sym141x: Dictionary = game._pal_symbol_v141(cache141, "x", make141cb)
	expect(String(sym141q.get("color", "")) == "#ffd257" and String(sym141x.get("color", "")) == "#ffd257" and makes141.size() == 3 and cache141.has("x"), "pal symbol other char uses yellow else color")
	var npc141: Dictionary = {"g": {"name": "guard-group"}}
	var res141create: Dictionary = game._pal_mark_v141(cache141, npc141, "!", 2.4, make141cb, add141cb)
	var spr141: Dictionary = npc141.get("palS", {})
	var scale141: Array = spr141.get("scale", [])
	expect(String(res141create.get("branch", "")) == "shown" and bool(res141create.get("created_sprite", false)) and bool(res141create.get("symbol_created", true)) == false and adds141.size() == 1 and makes141.size() == 3 and bool(spr141.get("visible", false)) and is_equal_approx(float(spr141.get("position_y", -1.0)), 2.75) and int(spr141.get("render_order", -1)) == 999 and scale141.size() == 3 and is_equal_approx(float(scale141[0]), 0.72) and is_equal_approx(float(scale141[1]), 0.72) and is_equal_approx(float(scale141[2]), 1.0) and String(Dictionary(spr141.get("material", {})).get("map_ch", "")) == "!" and is_equal_approx(float(npc141.get("palT", -1.0)), 2.4) and String(npc141.get("palCh", "")) == "!" and String(res141create.get("ch", "")) == "!", "pal mark creates sprite scale pos render order add and shows bang timer")
	var res141switch: Dictionary = game._pal_mark_v141(cache141, npc141, "?", 0, make141cb, add141cb)
	expect(String(res141switch.get("branch", "")) == "shown" and bool(res141switch.get("created_sprite", true)) == false and adds141.size() == 1 and makes141.size() == 3 and String(Dictionary(npc141["palS"].get("material", {})).get("map_ch", "")) == "?" and is_equal_approx(float(npc141.get("palT", -1.0)), 0.0) and String(npc141.get("palCh", "")) == "?" and bool(npc141["palS"].get("visible", false)), "pal mark switches existing sprite material to question with zero timer")
	var res141hide: Dictionary = game._pal_mark_v141(cache141, npc141, null, null, make141cb, add141cb)
	expect(String(res141hide.get("branch", "")) == "hidden" and bool(npc141["palS"].get("visible", true)) == false and is_equal_approx(float(npc141.get("palT", -1.0)), 0.0) and npc141.get("palCh", "x") == null and adds141.size() == 1 and makes141.size() == 3, "pal mark hides existing sprite and clears timer and char")
	var npc141none: Dictionary = {"g": {}}
	var res141none: Dictionary = game._pal_mark_v141(cache141, npc141none, null, null, make141cb, add141cb)
	expect(String(res141none.get("branch", "")) == "no_sprite_no_ch" and not npc141none.has("palS") and not npc141none.has("palT") and not npc141none.has("palCh") and adds141.size() == 1 and makes141.size() == 3, "pal mark without sprite and without char is a no-op branch")
	var cache141fresh: Dictionary = {}
	var npc141fresh: Dictionary = {"g": {}}
	var res141fresh: Dictionary = game._pal_mark_v141(cache141fresh, npc141fresh, "?", null, make141cb, add141cb)
	expect(String(res141fresh.get("branch", "")) == "shown" and bool(res141fresh.get("created_sprite", false)) and bool(res141fresh.get("symbol_created", false)) and makes141.size() == 4 and adds141.size() == 2 and is_equal_approx(float(npc141fresh.get("palT", -1.0)), 0.0) and String(npc141fresh.get("palCh", "")) == "?", "pal mark fresh cache creates symbol and sprite with null timer as zero")
	var res141emptyhide: Dictionary = game._pal_mark_v141(cache141fresh, npc141fresh, "", null, make141cb, add141cb)
	expect(String(res141emptyhide.get("branch", "")) == "hidden" and bool(npc141fresh["palS"].get("visible", true)) == false and npc141fresh.get("palCh", "x") == null and makes141.size() == 4 and adds141.size() == 2, "pal mark empty char hides like falsy source")
	var makes_before141bad: int = makes141.size()
	var adds_before141bad: int = adds141.size()
	var bad141a: Dictionary = game._pal_symbol_v141([], "!", make141cb)
	var bad141b: Dictionary = game._pal_symbol_v141(cache141, 5, make141cb)
	var bad141c: Dictionary = game._pal_symbol_v141(cache141, "", make141cb)
	var bad141d: Dictionary = game._pal_symbol_v141(cache141, "!", Callable())
	var bad141e: Dictionary = game._pal_symbol_v141({5: {}}, "!", make141cb)
	expect(bad141a.is_empty() and bad141b.is_empty() and bad141c.is_empty() and bad141d.is_empty() and bad141e.is_empty() and makes141.size() == makes_before141bad and adds141.size() == adds_before141bad, "pal symbol invalid cache char and callable inputs return empty")
	var bad141f: Dictionary = game._pal_mark_v141(cache141, [], "!", 1.0, make141cb, add141cb)
	var bad141g: Dictionary = game._pal_mark_v141(cache141, npc141, 5, 1.0, make141cb, add141cb)
	var bad141h: Dictionary = game._pal_mark_v141(cache141, npc141, "!", -1.0, make141cb, add141cb)
	var bad141i: Dictionary = game._pal_mark_v141(cache141, npc141, "!", INF, make141cb, add141cb)
	var bad141j: Dictionary = game._pal_mark_v141(cache141, npc141, "!", 1.0, make141cb, Callable())
	expect(bad141f.is_empty() and bad141g.is_empty() and bad141h.is_empty() and bad141i.is_empty() and bad141j.is_empty() and makes141.size() == makes_before141bad and adds141.size() == adds_before141bad and (npc141.has("palCh") and npc141["palCh"] == null), "pal mark invalid npc char timer and callable inputs return empty with no calls or writes")
	var npc141victim: Dictionary = {"palS": 5, "g": {}}
	var npc141nogroup: Dictionary = {}
	var bad141k: Dictionary = game._pal_mark_v141(cache141, npc141victim, "!", 1.0, make141cb, add141cb)
	var bad141l: Dictionary = game._pal_mark_v141(cache141, npc141nogroup, "!", 1.0, make141cb, add141cb)
	expect(bad141k.is_empty() and bad141l.is_empty() and int(npc141victim.get("palS", -1)) == 5 and not npc141nogroup.has("palS") and makes141.size() == makes_before141bad and adds141.size() == adds_before141bad, "pal mark invalid sprite shape and missing group return empty untouched")
	var make141badcb := func(desc141b):
		return 5
	var cache141badmake: Dictionary = {}
	var bad141m: Dictionary = game._pal_symbol_v141(cache141badmake, "!", make141badcb)
	expect(bad141m.is_empty() and not cache141badmake.has("!"), "pal symbol non-dictionary maker result returns empty and caches nothing")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var adds_before141on: int = adds141.size()
	var npc141on: Dictionary = {"g": {}}
	var res141on: Dictionary = game._pal_mark_v141(cache141, npc141on, "!", 1.5, make141cb, add141cb)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res141on.get("applied", false)) and String(res141on.get("branch", "")) == "shown" and adds141.size() == adds_before141on + 1 and bool(res141create.get("applied", false)) and bad141m.is_empty(), "pal mark applied on at preset_pop 0.35 then switches restored off at medium")

	# Batch 142 (#11 slice 34): source
	# part-001:3460-3467 PAL_AC/palHorn actual
	# consumption over caller holder/context
	# records with caller make/resume/graph/out
	# callables. palNotice/palAlarmOn/palCalm,
	# castleTick definition, WebAudio node
	# creation and production audio context
	# not migrated, no production caller,
	# no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "pal horn preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var makes142: Array = []
	var resumes142: Array = []
	var graphs142: Array = []
	var outs142: Array = []
	var resume142cb := func(ac142r):
		resumes142.append(String(ac142r.get("id", "")) if typeof(ac142r) == TYPE_DICTIONARY else "bad")
	var graph142cb := func(ac142g, desc142g, out142g):
		graphs142.append({"ac": String(ac142g.get("id", "")) if typeof(ac142g) == TYPE_DICTIONARY else "bad", "desc": desc142g, "out": out142g})
		return {"gain": true, "filter": true, "oscillators": 3}
	var out142cb := func(ac142o):
		outs142.append(String(ac142o.get("id", "")) if typeof(ac142o) == TYPE_DICTIONARY else "bad")
		return {"name": "g50out-dest", "for": String(ac142o.get("id", "")) if typeof(ac142o) == TYPE_DICTIONARY else ""}
	var make142cb := func():
		makes142.append("created-ac")
		return {"id": "created-ac", "state": "running", "current_time": 0.0, "destination": {"name": "dest-created"}}
	var make142suspcb := func():
		makes142.append("created-susp")
		return {"id": "created-susp", "state": "suspended", "current_time": 7.25, "destination": {"name": "dest-susp"}}
	var make142badcb := func():
		makes142.append("bad")
		return 5
	var graph142badcb := func(ac142g, desc142g, out142g):
		graphs142.append({"ac": "bad-graph"})
		return 5
	var out142badcb := func(ac142o):
		outs142.append("bad-out")
		return 5
	var holder142a: Dictionary = {"pal_ac": {"id": "cached-ac", "state": "suspended", "current_time": 10.0, "destination": {"name": "dest-cached"}}}
	var res142a: Dictionary = game._pal_horn_v142(holder142a, true, make142cb, resume142cb, graph142cb, Callable())
	var desc142a: Dictionary = res142a.get("desc", {}) if typeof(res142a.get("desc", {})) == TYPE_DICTIONARY else {}
	var gain142a: Array = desc142a.get("gain_steps", []) if typeof(desc142a.get("gain_steps", [])) == TYPE_ARRAY else []
	var osc142a: Array = desc142a.get("oscillators", []) if typeof(desc142a.get("oscillators", [])) == TYPE_ARRAY else []
	var g142a0: Dictionary = gain142a[0] if gain142a.size() == 4 and typeof(gain142a[0]) == TYPE_DICTIONARY else {}
	var g142a1: Dictionary = gain142a[1] if gain142a.size() == 4 and typeof(gain142a[1]) == TYPE_DICTIONARY else {}
	var g142a3: Dictionary = gain142a[3] if gain142a.size() == 4 and typeof(gain142a[3]) == TYPE_DICTIONARY else {}
	var o142a0: Dictionary = osc142a[0] if osc142a.size() == 3 and typeof(osc142a[0]) == TYPE_DICTIONARY else {}
	var o142a2: Dictionary = osc142a[2] if osc142a.size() == 3 and typeof(osc142a[2]) == TYPE_DICTIONARY else {}
	var graphcall142a: Dictionary = graphs142[0] if graphs142.size() >= 1 and typeof(graphs142[0]) == TYPE_DICTIONARY else {}
	expect(bool(res142a.get("applied", false)) and String(res142a.get("branch", "")) == "cached" and bool(res142a.get("created_ac", true)) == false and bool(res142a.get("resumed", false)) and is_equal_approx(float(res142a.get("t", -1.0)), 10.0) and makes142.size() == 0 and resumes142.size() == 1 and String(resumes142[0]) == "cached-ac" and graphs142.size() == 1 and String(graphcall142a.get("ac", "")) == "cached-ac" and String(desc142a.get("filter_type", "")) == "lowpass" and is_equal_approx(float(desc142a.get("filter_frequency", -1.0)), 950.0) and gain142a.size() == 4 and is_equal_approx(float(g142a0.get("value", -1.0)), 0.0001) and is_equal_approx(float(g142a0.get("time", -1.0)), 10.0) and is_equal_approx(float(g142a1.get("value", -1.0)), 0.2) and is_equal_approx(float(g142a1.get("time", -1.0)), 10.08) and String(g142a1.get("op", "")) == "exponential_ramp" and is_equal_approx(float(g142a3.get("value", -1.0)), 0.0001) and is_equal_approx(float(g142a3.get("time", -1.0)), 11.35) and osc142a.size() == 3 and is_equal_approx(float(o142a0.get("base_freq", -1.0)), 196.0) and is_equal_approx(float(o142a0.get("freq_set_value", -1.0)), 184.24) and is_equal_approx(float(o142a0.get("freq_ramp_time", -1.0)), 10.12) and is_equal_approx(float(o142a0.get("stop_time", -1.0)), 11.4) and String(o142a0.get("type", "")) == "sawtooth" and is_equal_approx(float(o142a2.get("base_freq", -1.0)), 392.0) and is_equal_approx(float(o142a2.get("offset", -1.0)), 0.38) and is_equal_approx(float(o142a2.get("start_time", -1.0)), 10.38) and is_equal_approx(float(o142a2.get("stop_time", -1.0)), 11.4) and String(desc142a.get("filter_connect", "")) == "gain" and String(desc142a.get("gain_connect", "")) == "output" and String(res142a.get("output_kind", "")) == "destination" and String(Dictionary(res142a.get("output", {})).get("name", "")) == "dest-cached" and String(Dictionary(res142a.get("ac", {})).get("id", "")) == "cached-ac" and String(Dictionary(holder142a["pal_ac"]).get("id", "")) == "cached-ac", "pal horn cached suspended resumes destination graph desc gain envelope oscillators exact")
	var holder142b: Dictionary = {"pal_ac": null, "g50ac": {"id": "g50-ac", "state": "running", "current_time": 3.5, "destination": {"name": "dest-g50"}}}
	var makes_before142b: int = makes142.size()
	var outs_before142b: int = outs142.size()
	var res142b: Dictionary = game._pal_horn_v142(holder142b, true, make142cb, resume142cb, graph142cb, out142cb)
	expect(String(res142b.get("branch", "")) == "g50ac" and bool(res142b.get("created_ac", true)) == false and bool(res142b.get("resumed", true)) == false and is_equal_approx(float(res142b.get("t", -1.0)), 3.5) and makes142.size() == makes_before142b and outs142.size() == outs_before142b + 1 and String(outs142[outs_before142b]) == "g50-ac" and String(res142b.get("output_kind", "")) == "g50out" and String(Dictionary(res142b.get("output", {})).get("name", "")) == "g50out-dest" and String(Dictionary(res142b.get("output", {})).get("for", "")) == "g50-ac" and String(Dictionary(holder142b.get("pal_ac", {})).get("id", "")) == "g50-ac", "pal horn g50ac fallback stored running no resume maker unused out callback")
	var holder142c: Dictionary = {}
	var makes_before142c: int = makes142.size()
	var res142c: Dictionary = game._pal_horn_v142(holder142c, true, make142cb, resume142cb, graph142cb, Callable())
	expect(String(res142c.get("branch", "")) == "created" and bool(res142c.get("created_ac", false)) and bool(res142c.get("resumed", true)) == false and makes142.size() == makes_before142c + 1 and String(Dictionary(holder142c.get("pal_ac", {})).get("id", "")) == "created-ac" and is_equal_approx(float(res142c.get("t", -1.0)), 0.0) and String(res142c.get("output_kind", "")) == "destination" and String(Dictionary(res142c.get("output", {})).get("name", "")) == "dest-created", "pal horn creates context via maker stores it destination at time zero")
	var makes_before142c2: int = makes142.size()
	var res142c2: Dictionary = game._pal_horn_v142(holder142c, true, make142cb, resume142cb, graph142cb, Callable())
	expect(String(res142c2.get("branch", "")) == "cached" and bool(res142c2.get("created_ac", true)) == false and makes142.size() == makes_before142c2 and String(Dictionary(holder142c.get("pal_ac", {})).get("id", "")) == "created-ac", "pal horn second call reuses created context as cached no second maker call")
	var holder142d: Dictionary = {}
	var makes_before142d: int = makes142.size()
	var resumes_before142d: int = resumes142.size()
	var res142d: Dictionary = game._pal_horn_v142(holder142d, true, make142suspcb, resume142cb, graph142cb, Callable())
	expect(String(res142d.get("branch", "")) == "created" and bool(res142d.get("resumed", false)) and makes142.size() == makes_before142d + 1 and resumes142.size() == resumes_before142d + 1 and String(resumes142[resumes_before142d]) == "created-susp" and is_equal_approx(float(res142d.get("t", -1.0)), 7.25) and String(Dictionary(holder142d.get("pal_ac", {})).get("id", "")) == "created-susp", "pal horn created suspended context resumes once at its current time")
	var holder142e: Dictionary = {"pal_ac": {"id": "pal-first", "state": "running", "current_time": 1.0, "destination": {"name": "dest-pal"}}, "g50ac": {"id": "g50-second", "state": "running", "current_time": 2.0, "destination": {"name": "dest-g50b"}}}
	var makes_before142e: int = makes142.size()
	var res142e: Dictionary = game._pal_horn_v142(holder142e, true, make142cb, resume142cb, graph142cb, Callable())
	expect(String(res142e.get("branch", "")) == "cached" and String(Dictionary(res142e.get("ac", {})).get("id", "")) == "pal-first" and is_equal_approx(float(res142e.get("t", -1.0)), 1.0) and makes142.size() == makes_before142e and String(Dictionary(holder142e.get("g50ac", {})).get("id", "")) == "g50-second", "pal horn cached pal_ac wins over g50ac fallback untouched")
	var makes_before142no: int = makes142.size()
	var resumes_before142no: int = resumes142.size()
	var graphs_before142no: int = graphs142.size()
	var outs_before142no: int = outs142.size()
	var res142no1: Dictionary = game._pal_horn_v142(holder142a, false, make142cb, resume142cb, graph142cb, out142cb)
	var holder142no2: Dictionary = {}
	var res142no2: Dictionary = game._pal_horn_v142(holder142no2, false, make142cb, resume142cb, graph142cb, out142cb)
	expect(bool(res142no1.get("applied", false)) and String(res142no1.get("branch", "")) == "no_ctor" and String(Dictionary(res142no1.get("ac", {})).get("id", "")) == "cached-ac" and String(res142no2.get("branch", "")) == "no_ctor" and not holder142no2.has("pal_ac") and makes142.size() == makes_before142no and resumes142.size() == resumes_before142no and graphs142.size() == graphs_before142no and outs142.size() == outs_before142no, "pal horn without audio constructor returns early no_ctor with no calls or writes even when cached")
	var makes_before142bad: int = makes142.size()
	var resumes_before142bad: int = resumes142.size()
	var graphs_before142bad: int = graphs142.size()
	var outs_before142bad: int = outs142.size()
	var bad142a: Dictionary = game._pal_horn_v142([], true, make142cb, resume142cb, graph142cb, Callable())
	var bad142b: Dictionary = game._pal_horn_v142({}, "yes", make142cb, resume142cb, graph142cb, Callable())
	var bad142c: Dictionary = game._pal_horn_v142({"pal_ac": 5}, true, make142cb, resume142cb, graph142cb, Callable())
	var bad142d: Dictionary = game._pal_horn_v142({"pal_ac": {"state": 5, "current_time": 1.0}}, true, make142cb, resume142cb, graph142cb, Callable())
	var bad142e: Dictionary = game._pal_horn_v142({"pal_ac": {"state": "running", "current_time": -1.0}}, true, make142cb, resume142cb, graph142cb, Callable())
	var bad142f: Dictionary = game._pal_horn_v142({"pal_ac": {"state": "running", "current_time": INF}}, true, make142cb, resume142cb, graph142cb, Callable())
	var bad142g: Dictionary = game._pal_horn_v142({"pal_ac": {"state": "running", "current_time": 1.0, "destination": 5}}, true, make142cb, resume142cb, graph142cb, Callable())
	expect(bad142a.is_empty() and bad142b.is_empty() and bad142c.is_empty() and bad142d.is_empty() and bad142e.is_empty() and bad142f.is_empty() and bad142g.is_empty() and makes142.size() == makes_before142bad and resumes142.size() == resumes_before142bad and graphs142.size() == graphs_before142bad and outs142.size() == outs_before142bad, "pal horn invalid holder ctor flag context state time destination inputs return empty")
	var holder142h: Dictionary = {"pal_ac": {"id": "susp-ac", "state": "suspended", "current_time": 4.0, "destination": {"name": "dest-susp"}}}
	var graphs_before142h: int = graphs142.size()
	var bad142h: Dictionary = game._pal_horn_v142(holder142h, true, make142cb, Callable(), graph142cb, Callable())
	expect(bad142h.is_empty() and graphs142.size() == graphs_before142h and String(Dictionary(holder142h["pal_ac"]).get("id", "")) == "susp-ac", "pal horn suspended context with invalid resume callable returns empty no graph call")
	var holder142i: Dictionary = {}
	var makes_before142i: int = makes142.size()
	var bad142i: Dictionary = game._pal_horn_v142(holder142i, true, make142cb, resume142cb, Callable(), Callable())
	expect(bad142i.is_empty() and makes142.size() == makes_before142i and not holder142i.has("pal_ac"), "pal horn invalid graph callable returns empty before maker call or write")
	var holder142j: Dictionary = {}
	var makes_before142j: int = makes142.size()
	var graphs_before142j: int = graphs142.size()
	var bad142j: Dictionary = game._pal_horn_v142(holder142j, true, make142badcb, resume142cb, graph142cb, Callable())
	expect(bad142j.is_empty() and makes142.size() == makes_before142j + 1 and graphs142.size() == graphs_before142j and not holder142j.has("pal_ac"), "pal horn non-dictionary maker result returns empty caches nothing no graph call")
	var holder142k: Dictionary = {"g50ac": {"id": "g50-graphbad", "state": "running", "current_time": 2.0, "destination": {"name": "dest-gb"}}}
	var bad142k: Dictionary = game._pal_horn_v142(holder142k, true, make142cb, resume142cb, graph142badcb, Callable())
	expect(bad142k.is_empty() and not holder142k.has("pal_ac") and String(Dictionary(holder142k["g50ac"]).get("id", "")) == "g50-graphbad", "pal horn non-dictionary graph result returns empty holder still without cached context")
	var holder142l: Dictionary = {"g50ac": {"id": "g50-outbad", "state": "running", "current_time": 2.0, "destination": {"name": "dest-ob"}}}
	var graphs_before142l: int = graphs142.size()
	var bad142l: Dictionary = game._pal_horn_v142(holder142l, true, make142cb, resume142cb, graph142cb, out142badcb)
	expect(bad142l.is_empty() and graphs142.size() == graphs_before142l and not holder142l.has("pal_ac"), "pal horn non-dictionary out result returns empty before graph call or holder write")
	var holder142m: Dictionary = {}
	var graphs_before142m: int = graphs142.size()
	var bad142m: Dictionary = game._pal_horn_v142(holder142m, true, Callable(), resume142cb, graph142cb, Callable())
	expect(bad142m.is_empty() and graphs142.size() == graphs_before142m and not holder142m.has("pal_ac"), "pal horn invalid maker callable on creation path returns empty no graph call or write")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var graphs_before142on: int = graphs142.size()
	var holder142on: Dictionary = {"pal_ac": {"id": "on-ac", "state": "running", "current_time": 5.0, "destination": {"name": "dest-on"}}}
	var res142on: Dictionary = game._pal_horn_v142(holder142on, true, make142cb, resume142cb, graph142cb, Callable())
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res142on.get("applied", false)) and String(res142on.get("branch", "")) == "cached" and graphs142.size() == graphs_before142on + 1 and bool(res142a.get("applied", false)) and bad142j.is_empty(), "pal horn applied on at preset_pop 0.35 during run restoration OFF pop 0.7 main cached still applied invalid still empty")
	# Batch 143 (#11 slice 35): source
	# part-001:3468-3474 palNotice actual
	# consumption over caller holder/element
	# records with caller get/make/add/clear/
	# schedule callables. palAlarmOn/palCalm,
	# castleTick definition, DOM element/timer
	# creation and production notice element
	# not migrated, no production caller,
	# no switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "pal notice preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var gets143: Array = []
	var makes143: Array = []
	var adds143: Array = []
	var clears143: Array = []
	var schedules143: Array = []
	var registry143: Array = []
	var get143cb := func(id143):
		gets143.append(String(id143))
		return registry143[0] if registry143.size() > 0 else null
	var get143nullcb := func(id143n):
		return null
	var make143cb := func(desc143):
		makes143.append(desc143.duplicate())
		return {"id": String(desc143.get("id", "")), "dir": String(desc143.get("dir", "")), "css_text": String(desc143.get("css_text", "")), "opacity": 0.0, "text": ""}
	var add143cb := func(el143a):
		adds143.append(el143a.duplicate() if typeof(el143a) == TYPE_DICTIONARY else el143a)
		registry143.append(el143a)
	var clear143cb := func(prev143):
		clears143.append(prev143)
	var schedule143cb := func(el143s, delay143):
		schedules143.append({"id": String(el143s.get("id", "")) if typeof(el143s) == TYPE_DICTIONARY else "bad", "delay": delay143})
		return {"timer": schedules143.size()}
	var schedule143intcb := func(el143si, delay143i):
		schedules143.append({"id": "int-timer", "delay": delay143i})
		return 77
	var schedule143strcb := func(el143ss, delay143s):
		schedules143.append({"id": "str-timer", "delay": delay143s})
		return "timer-str"
	var schedule143badcb := func(el143sb, delay143b):
		schedules143.append({"bad": true})
		return []
	var make143badcb := func(desc143b):
		return 5
	var wrongmade143: Dictionary = {"id": "other-el", "opacity": 0.0}
	var make143wrongcb := func(desc143w):
		return wrongmade143
	var holder143: Dictionary = {}
	var res143a: Dictionary = game._pal_notice_v143(holder143, "انكشفت! الحراس جايين", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var el143a: Dictionary = holder143.get("pal_el", {}) if typeof(holder143.get("pal_el", {})) == TYPE_DICTIONARY else {}
	var desc143a: Dictionary = res143a.get("desc", {}) if typeof(res143a.get("desc", {})) == TYPE_DICTIONARY else {}
	var css143a: String = String(desc143a.get("css_text", ""))
	var timer143a: Dictionary = holder143.get("notice_t", {}) if typeof(holder143.get("notice_t", {})) == TYPE_DICTIONARY else {}
	var sched143a: Dictionary = schedules143[0] if schedules143.size() > 0 and typeof(schedules143[0]) == TYPE_DICTIONARY else {}
	expect(bool(res143a.get("applied", false)) and String(res143a.get("branch", "")) == "created" and bool(res143a.get("created_el", false)) and gets143.size() == 1 and String(gets143[0]) == "palAlarm" and makes143.size() == 1 and adds143.size() == 1 and clears143.size() == 1 and clears143[0] == null and schedules143.size() == 1 and int(sched143a.get("delay", -1)) == 3200 and String(sched143a.get("id", "")) == "palAlarm" and String(desc143a.get("id", "")) == "palAlarm" and String(desc143a.get("dir", "")) == "rtl" and css143a.contains("position:fixed") and css143a.contains("left:50%") and css143a.contains("top:15%") and css143a.contains("translateX(-50%)") and css143a.contains("z-index:60") and css143a.contains("border:2px solid #c9483a") and css143a.contains("color:#ffe0d8") and css143a.contains("clamp(17px,4.6vw,25px)") and css143a.contains("opacity:0") and css143a.contains("white-space:nowrap") and String(el143a.get("id", "")) == "palAlarm" and String(el143a.get("dir", "")) == "rtl" and String(el143a.get("text", "")) == "انكشفت! الحراس جايين" and is_equal_approx(float(el143a.get("opacity", -1.0)), 1.0) and int(timer143a.get("timer", -1)) == 1 and int(Dictionary(res143a.get("timer", {})).get("timer", -1)) == 1 and int(res143a.get("delay_ms", -1)) == 3200 and res143a.get("prev_timer", "x") == null, "pal notice creates rtl element exact css sets arabic text opacity one and 3200 timer")
	var clears_before143b: int = clears143.size()
	var res143b: Dictionary = game._pal_notice_v143(holder143, "تنبيه ثان", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var el143b: Dictionary = holder143.get("pal_el", {}) if typeof(holder143.get("pal_el", {})) == TYPE_DICTIONARY else {}
	var prev143b: Dictionary = clears143[clears_before143b] if clears143.size() > clears_before143b and typeof(clears143[clears_before143b]) == TYPE_DICTIONARY else {}
	var timer143b: Dictionary = holder143.get("notice_t", {}) if typeof(holder143.get("notice_t", {})) == TYPE_DICTIONARY else {}
	expect(String(res143b.get("branch", "")) == "existing" and bool(res143b.get("created_el", true)) == false and makes143.size() == 1 and adds143.size() == 1 and gets143.size() == 2 and clears143.size() == clears_before143b + 1 and int(prev143b.get("timer", -1)) == 1 and schedules143.size() == 2 and String(el143b.get("text", "")) == "تنبيه ثان" and is_equal_approx(float(el143b.get("opacity", -1.0)), 1.0) and int(timer143b.get("timer", -1)) == 2 and int(Dictionary(res143b.get("prev_timer", {})).get("timer", -1)) == 1, "pal notice reuses existing element replaces text clears previous timer and reschedules")
	var res143c: Dictionary = game._pal_notice_v143(holder143, "", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var el143c: Dictionary = holder143.get("pal_el", {}) if typeof(holder143.get("pal_el", {})) == TYPE_DICTIONARY else {}
	expect(bool(res143c.get("applied", false)) and String(res143c.get("branch", "")) == "existing" and String(el143c.get("text", "x")) == "" and is_equal_approx(float(el143c.get("opacity", -1.0)), 1.0) and schedules143.size() == 3, "pal notice empty string text still shows and reschedules like source")
	var holder143fresh: Dictionary = {}
	var clears_before143fresh: int = clears143.size()
	var res143fresh: Dictionary = game._pal_notice_v143(holder143fresh, "جديد", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	expect(String(res143fresh.get("branch", "")) == "existing" and makes143.size() == 1 and adds143.size() == 1 and clears143.size() == clears_before143fresh + 1 and clears143[clears_before143fresh] == null and String(Dictionary(holder143fresh.get("pal_el", {})).get("text", "")) == "جديد" and holder143fresh.has("notice_t"), "pal notice fresh holder finds element by lookup clears null previous and registers holder slot")
	var gets_before143bad: int = gets143.size()
	var makes_before143bad: int = makes143.size()
	var adds_before143bad: int = adds143.size()
	var clears_before143bad: int = clears143.size()
	var schedules_before143bad: int = schedules143.size()
	var bad143a: Dictionary = game._pal_notice_v143([], "نص", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var bad143b: Dictionary = game._pal_notice_v143(holder143, 5, get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var bad143c: Dictionary = game._pal_notice_v143(holder143, null, get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var bad143d: Dictionary = game._pal_notice_v143(holder143, "نص", Callable(), make143cb, add143cb, clear143cb, schedule143cb)
	var bad143e: Dictionary = game._pal_notice_v143(holder143, "نص", get143cb, Callable(), add143cb, clear143cb, schedule143cb)
	var bad143f: Dictionary = game._pal_notice_v143(holder143, "نص", get143cb, make143cb, Callable(), clear143cb, schedule143cb)
	var bad143g: Dictionary = game._pal_notice_v143(holder143, "نص", get143cb, make143cb, add143cb, Callable(), schedule143cb)
	var bad143h: Dictionary = game._pal_notice_v143(holder143, "نص", get143cb, make143cb, add143cb, clear143cb, Callable())
	var bad143i: Dictionary = game._pal_notice_v143({"notice_t": -1}, "نص", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	var bad143j: Dictionary = game._pal_notice_v143({"notice_t": 1.5}, "نص", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	expect(bad143a.is_empty() and bad143b.is_empty() and bad143c.is_empty() and bad143d.is_empty() and bad143e.is_empty() and bad143f.is_empty() and bad143g.is_empty() and bad143h.is_empty() and bad143i.is_empty() and bad143j.is_empty() and gets143.size() == gets_before143bad and makes143.size() == makes_before143bad and adds143.size() == adds_before143bad and clears143.size() == clears_before143bad and schedules143.size() == schedules_before143bad, "pal notice invalid holder text timer and callable inputs return empty with no calls")
	var get143badcb := func(id143b):
		return 5
	var text_before143badget: String = String(Dictionary(holder143.get("pal_el", {})).get("text", ""))
	var bad143k: Dictionary = game._pal_notice_v143(holder143, "لن يطبق", get143badcb, make143cb, add143cb, clear143cb, schedule143cb)
	expect(bad143k.is_empty() and String(Dictionary(holder143.get("pal_el", {})).get("text", "")) == text_before143badget and makes143.size() == makes_before143bad and adds143.size() == adds_before143bad and clears143.size() == clears_before143bad and schedules143.size() == schedules_before143bad, "pal notice non-dictionary lookup result returns empty with element untouched and no calls")
	var wrongel143: Dictionary = {"id": "other-el", "text": "old", "opacity": 0.0}
	var opel143: Dictionary = {"id": "palAlarm", "text": "old", "opacity": 2.0}
	var str_opel143: Dictionary = {"id": "palAlarm", "text": "old", "opacity": "high"}
	var get143wrongcb := func(id143w):
		return wrongel143
	var get143opcb := func(id143o):
		return opel143
	var get143stropcb := func(id143so):
		return str_opel143
	var holder143bad1: Dictionary = {}
	var holder143bad2: Dictionary = {}
	var holder143bad3: Dictionary = {}
	var bad143l: Dictionary = game._pal_notice_v143(holder143bad1, "نص", get143wrongcb, make143cb, add143cb, clear143cb, schedule143cb)
	var bad143m: Dictionary = game._pal_notice_v143(holder143bad2, "نص", get143opcb, make143cb, add143cb, clear143cb, schedule143cb)
	var bad143n: Dictionary = game._pal_notice_v143(holder143bad3, "نص", get143stropcb, make143cb, add143cb, clear143cb, schedule143cb)
	expect(bad143l.is_empty() and bad143m.is_empty() and bad143n.is_empty() and not holder143bad1.has("pal_el") and not holder143bad2.has("pal_el") and not holder143bad3.has("pal_el") and String(wrongel143.get("text", "")) == "old" and String(opel143.get("text", "")) == "old" and is_equal_approx(float(opel143.get("opacity", -1.0)), 2.0) and String(str_opel143.get("text", "")) == "old" and makes143.size() == makes_before143bad and adds143.size() == adds_before143bad and clears143.size() == clears_before143bad and schedules143.size() == schedules_before143bad, "pal notice wrong id and invalid opacity existing elements return empty untouched")
	var holder143badmake: Dictionary = {}
	var bad143o: Dictionary = game._pal_notice_v143(holder143badmake, "نص", get143nullcb, make143badcb, add143cb, clear143cb, schedule143cb)
	expect(bad143o.is_empty() and not holder143badmake.has("pal_el") and not holder143badmake.has("notice_t") and adds143.size() == adds_before143bad and clears143.size() == clears_before143bad and schedules143.size() == schedules_before143bad, "pal notice non-dictionary maker result returns empty and registers nothing")
	var holder143wrongmake: Dictionary = {}
	var bad143p: Dictionary = game._pal_notice_v143(holder143wrongmake, "نص", get143nullcb, make143wrongcb, add143cb, clear143cb, schedule143cb)
	expect(bad143p.is_empty() and not holder143wrongmake.has("pal_el") and not wrongmade143.has("text") and adds143.size() == adds_before143bad and clears143.size() == clears_before143bad and schedules143.size() == schedules_before143bad, "pal notice maker element with wrong id returns empty before add and untouched")
	var text_before143badsched: String = String(Dictionary(holder143.get("pal_el", {})).get("text", ""))
	var timer_before143badsched = holder143.get("notice_t", null)
	var clears_before143badsched: int = clears143.size()
	var schedules_before143badsched: int = schedules143.size()
	var bad143q: Dictionary = game._pal_notice_v143(holder143, "لن يطبق", get143cb, make143cb, add143cb, clear143cb, schedule143badcb)
	expect(bad143q.is_empty() and String(Dictionary(holder143.get("pal_el", {})).get("text", "")) == text_before143badsched and holder143.get("notice_t", null) == timer_before143badsched and clears143.size() == clears_before143badsched + 1 and schedules143.size() == schedules_before143badsched + 1 and makes143.size() == makes_before143bad and adds143.size() == adds_before143bad, "pal notice invalid schedule result returns empty after clear with text and stored timer untouched")
	var holder143int: Dictionary = {}
	var res143int: Dictionary = game._pal_notice_v143(holder143int, "مؤقت رقمي", get143nullcb, make143cb, add143cb, clear143cb, schedule143intcb)
	expect(bool(res143int.get("applied", false)) and String(res143int.get("branch", "")) == "created" and int(holder143int.get("notice_t", -1)) == 77 and int(res143int.get("timer", -1)) == 77 and String(Dictionary(holder143int.get("pal_el", {})).get("text", "")) == "مؤقت رقمي", "pal notice integer timer counterpart result stored as holder timer")
	var holder143str: Dictionary = {}
	var res143str: Dictionary = game._pal_notice_v143(holder143str, "مؤقت نصي", get143nullcb, make143cb, add143cb, clear143cb, schedule143strcb)
	expect(bool(res143str.get("applied", false)) and String(res143str.get("branch", "")) == "created" and String(holder143str.get("notice_t", "")) == "timer-str" and String(res143str.get("timer", "")) == "timer-str" and String(Dictionary(holder143str.get("pal_el", {})).get("text", "")) == "مؤقت نصي", "pal notice string timer counterpart result stored as holder timer")
	var holder143prevstr: Dictionary = {"notice_t": "old-str"}
	var clears_before143prevstr: int = clears143.size()
	var res143prevstr: Dictionary = game._pal_notice_v143(holder143prevstr, "بعد مؤقت نصي", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	expect(bool(res143prevstr.get("applied", false)) and clears143.size() == clears_before143prevstr + 1 and String(clears143[clears_before143prevstr]) == "old-str" and String(res143prevstr.get("prev_timer", "")) == "old-str" and holder143prevstr.has("notice_t") and typeof(holder143prevstr.get("notice_t", null)) == TYPE_DICTIONARY, "pal notice string previous timer cleared once then replaced by scheduled timer")
	var stale143: Dictionary = {"id": "palAlarm", "text": "stale", "opacity": 0.0}
	var holder143stale: Dictionary = {"pal_el": stale143}
	var res143stale: Dictionary = game._pal_notice_v143(holder143stale, "يحل محل الحامل القديم", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	expect(bool(res143stale.get("applied", false)) and String(res143stale.get("branch", "")) == "existing" and String(stale143.get("text", "")) == "stale" and String(Dictionary(holder143stale.get("pal_el", {})).get("text", "")) == "يحل محل الحامل القديم" and String(Dictionary(holder143stale.get("pal_el", {})).get("id", "")) == "palAlarm", "pal notice lookup element wins over stale holder slot and stale record untouched")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var schedules_before143on: int = schedules143.size()
	var holder143on: Dictionary = {}
	var res143on: Dictionary = game._pal_notice_v143(holder143on, "على الهواء", get143cb, make143cb, add143cb, clear143cb, schedule143cb)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res143on.get("applied", false)) and String(res143on.get("branch", "")) == "existing" and schedules143.size() == schedules_before143on + 1 and bool(res143a.get("applied", false)) and bad143q.is_empty(), "pal notice applied on at preset_pop 0.35 then switches restored off at medium")

	# Batch 144 (#11 slice 36): source
	# part-001:3475-3484 palAlarmOn actual
	# consumption over caller L/C/sp/player
	# records with caller mark/horn/notice
	# callables. palCalm, castleTick
	# definition, production PL/PAL/L/C and
	# production mark/horn/notice not
	# migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "pal alarm preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var marks144: Array = []
	var horns144: Array = []
	var notices144: Array = []
	var mark144cb := func(rec144, ch144, dur144):
		marks144.append({"id": String(rec144.get("id", "")) if typeof(rec144) == TYPE_DICTIONARY else "bad", "ch": String(ch144), "dur": float(dur144)})
	var horn144cb := func():
		horns144.append(1)
	var notice144cb := func(txt144):
		notices144.append(String(txt144))
	var already144: Dictionary = {"id": "already", "x": 11.0, "z": 20.0, "guard": true, "dead": false, "castleG": false, "gsusp": 8.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var sp144t: Dictionary = {"id": "sp", "x": 10.0, "z": 20.0, "guard": true, "dead": false, "castleG": false, "gsusp": 9.0, "sleeping": true, "talking": true, "path": "old", "alertT": 2.0, "palR": false}
	var near144: Dictionary = {"id": "near", "x": 15.0, "z": 20.0, "guard": true, "dead": false, "castleG": false, "gsusp": 9.0, "sleeping": true, "talking": true, "path": "old", "alertT": 10.0, "palR": false}
	var castle144t: Dictionary = {"id": "castle", "x": 12.0, "z": 20.0, "guard": true, "dead": false, "castleG": true, "gsusp": 9.0, "sleeping": true, "talking": true, "path": "old", "alertT": 3.0, "palR": false}
	var far144: Dictionary = {"id": "far", "x": 100.0, "z": 20.0, "guard": true, "dead": false, "castleG": false, "gsusp": 7.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var dead144: Dictionary = {"id": "dead", "x": 11.0, "z": 20.0, "guard": true, "dead": true, "castleG": false, "gsusp": 7.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var nonguard144: Dictionary = {"id": "nonguard", "x": 11.0, "z": 20.0, "guard": false, "dead": false, "castleG": false, "gsusp": 7.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var edge144: Dictionary = {"id": "edge", "x": 48.0, "z": 20.0, "guard": true, "dead": false, "castleG": false, "gsusp": 9.0, "sleeping": true, "talking": true, "path": "old", "alertT": 0.0, "palR": false}
	var beyond144: Dictionary = {"id": "beyond", "x": 48.1, "z": 20.0, "guard": true, "dead": false, "castleG": false, "gsusp": 7.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var c144a: Dictionary = {"alarm": 0.0, "lost": 99, "threatT": 1, "alarms": 2, "said": 0, "resp": [already144]}
	var l144a: Dictionary = {"npcs": [already144, sp144t, near144, castle144t, far144, dead144, nonguard144, edge144, beyond144]}
	var res144a: Dictionary = game._pal_alarm_on_v144(l144a, c144a, sp144t, {"x": 999.0, "z": 999.0}, mark144cb, horn144cb, notice144cb)
	expect(bool(res144a.get("applied", false)) and String(res144a.get("branch", "")) == "first" and bool(res144a.get("first", false)) and is_equal_approx(float(res144a.get("alarm", -1.0)), 0.001) and is_equal_approx(float(c144a.get("alarm", -1.0)), 0.001) and int(c144a.get("lost", -1)) == 0 and int(c144a.get("threatT", -1)) == 4 and int(c144a.get("alarms", -1)) == 3 and int(c144a.get("said", -1)) == 3 and is_equal_approx(float(res144a.get("ox", -1.0)), 10.0) and is_equal_approx(float(res144a.get("oz", -1.0)), 20.0) and bool(res144a.get("sp_marked", false)) and bool(res144a.get("horn", false)) and bool(res144a.get("notice", false)) and horns144.size() == 1 and notices144.size() == 1 and String(notices144[0]) == "انكشفت! الحراس جايين", "pal alarm first sets minimum alarm counters said horn notice and spotted origin")
	expect(is_equal_approx(float(sp144t.get("gsusp", -1.0)), 0.0) and bool(sp144t.get("palR", false)) and bool(sp144t.get("sleeping", true)) == false and bool(sp144t.get("talking", true)) == false and sp144t.has("path") and sp144t.get("path", "x") == null and is_equal_approx(float(sp144t.get("alertT", -1.0)), 6.0) and is_equal_approx(float(near144.get("gsusp", -1.0)), 0.0) and bool(near144.get("palR", false)) and bool(near144.get("sleeping", true)) == false and bool(near144.get("talking", true)) == false and near144.get("path", "x") == null and is_equal_approx(float(near144.get("alertT", -1.0)), 10.0), "pal alarm first spotted and near guards reset reaction state and raise alert floor")
	expect(is_equal_approx(float(castle144t.get("gsusp", -1.0)), 0.0) and bool(castle144t.get("palR", true)) == false and bool(castle144t.get("sleeping", true)) == false and is_equal_approx(float(castle144t.get("alertT", -1.0)), 6.0) and is_equal_approx(float(edge144.get("gsusp", -1.0)), 0.0) and bool(edge144.get("palR", false)) and is_equal_approx(float(edge144.get("alertT", -1.0)), 6.0), "pal alarm castle guard keeps palR false and exact alarm radius guard still responds")
	expect(is_equal_approx(float(far144.get("gsusp", -1.0)), 7.0) and bool(far144.get("sleeping", false)) and is_equal_approx(float(far144.get("alertT", -1.0)), 1.0) and is_equal_approx(float(dead144.get("gsusp", -1.0)), 7.0) and bool(dead144.get("sleeping", false)) and is_equal_approx(float(nonguard144.get("gsusp", -1.0)), 7.0) and is_equal_approx(float(already144.get("gsusp", -1.0)), 8.0) and bool(already144.get("sleeping", false)) and is_equal_approx(float(beyond144.get("gsusp", -1.0)), 7.0) and bool(beyond144.get("sleeping", false)), "pal alarm skipped far dead nonguard already responding and beyond radius guards stay untouched")
	var resp144a: Array = c144a.get("resp", []) if typeof(c144a.get("resp", [])) == TYPE_ARRAY else []
	var m0_144: Dictionary = marks144[0] if marks144.size() > 0 and typeof(marks144[0]) == TYPE_DICTIONARY else {}
	var m1_144: Dictionary = marks144[1] if marks144.size() > 1 and typeof(marks144[1]) == TYPE_DICTIONARY else {}
	var m2_144: Dictionary = marks144[2] if marks144.size() > 2 and typeof(marks144[2]) == TYPE_DICTIONARY else {}
	var m3_144: Dictionary = marks144[3] if marks144.size() > 3 and typeof(marks144[3]) == TYPE_DICTIONARY else {}
	expect(resp144a.size() == 5 and resp144a.has(already144) and resp144a.has(sp144t) and resp144a.has(near144) and resp144a.has(castle144t) and resp144a.has(edge144) and int(res144a.get("responder_count", -1)) == 4 and int(res144a.get("marked_count", -1)) == 3 and marks144.size() == 4 and String(m0_144.get("id", "")) == "sp" and String(m0_144.get("ch", "")) == "!" and is_equal_approx(float(m0_144.get("dur", -1.0)), 2.4) and String(m1_144.get("id", "")) == "near" and String(m1_144.get("ch", "")) == "!" and is_equal_approx(float(m1_144.get("dur", -1.0)), 1.4) and String(m2_144.get("id", "")) == "castle" and is_equal_approx(float(m2_144.get("dur", -1.0)), 1.4) and String(m3_144.get("id", "")) == "edge" and is_equal_approx(float(m3_144.get("dur", -1.0)), 1.4), "pal alarm responders append in source order with spotted mark 2.4 and first marks 1.4")
	var marks_before144b: int = marks144.size()
	var horns_before144b: int = horns144.size()
	var notices_before144b: int = notices144.size()
	var near144b: Dictionary = {"id": "nearb", "x": 3.0, "z": 0.0, "guard": true, "dead": false, "castleG": false, "gsusp": 5.0, "sleeping": true, "talking": true, "path": "old", "alertT": 2.0, "palR": false}
	var castle144b: Dictionary = {"id": "castleb", "x": 4.0, "z": 0.0, "guard": true, "dead": false, "castleG": true, "gsusp": 5.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var far144b: Dictionary = {"id": "farb", "x": 100.0, "z": 0.0, "guard": true, "dead": false, "castleG": false, "gsusp": 5.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var c144b: Dictionary = {"alarm": 2.5, "lost": 8, "threatT": 9, "alarms": 4, "said": 7, "resp": []}
	var l144b: Dictionary = {"npcs": [near144b, castle144b, far144b]}
	var res144b: Dictionary = game._pal_alarm_on_v144(l144b, c144b, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	expect(bool(res144b.get("applied", false)) and String(res144b.get("branch", "")) == "repeat" and bool(res144b.get("first", true)) == false and is_equal_approx(float(c144b.get("alarm", -1.0)), 2.5) and int(c144b.get("alarms", -1)) == 4 and int(c144b.get("said", -1)) == 7 and int(c144b.get("lost", -1)) == 0 and int(c144b.get("threatT", -1)) == 4 and is_equal_approx(float(res144b.get("ox", -1.0)), 0.0) and bool(res144b.get("horn", true)) == false and bool(res144b.get("notice", true)) == false and bool(res144b.get("sp_marked", true)) == false and marks144.size() == marks_before144b and horns144.size() == horns_before144b and notices144.size() == notices_before144b, "pal alarm repeat with player origin keeps alarm counters and calls no horn notice or mark")
	expect(is_equal_approx(float(near144b.get("gsusp", -1.0)), 0.0) and bool(near144b.get("palR", false)) and bool(near144b.get("sleeping", true)) == false and is_equal_approx(float(near144b.get("alertT", -1.0)), 6.0) and is_equal_approx(float(castle144b.get("gsusp", -1.0)), 0.0) and bool(castle144b.get("palR", true)) == false and is_equal_approx(float(castle144b.get("alertT", -1.0)), 6.0) and is_equal_approx(float(far144b.get("gsusp", -1.0)), 5.0) and bool(far144b.get("sleeping", false)) and int(res144b.get("responder_count", -1)) == 2 and int(res144b.get("resp_size", -1)) == 2, "pal alarm repeat player origin near guards respond without first marks and far guard skipped")
	var marks_before144c: int = marks144.size()
	var horns_before144c: int = horns144.size()
	var notices_before144c: int = notices144.size()
	var sp144c: Dictionary = {"id": "spc", "x": 50.0, "z": 50.0, "guard": true, "dead": false, "castleG": false, "gsusp": 4.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var other144c: Dictionary = {"id": "otherc", "x": 52.0, "z": 50.0, "guard": true, "dead": false, "castleG": false, "gsusp": 4.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var c144c: Dictionary = {"alarm": 3.0, "lost": 2, "threatT": 3, "alarms": 2, "said": 5, "resp": []}
	var l144c: Dictionary = {"npcs": [sp144c, other144c]}
	var res144c: Dictionary = game._pal_alarm_on_v144(l144c, c144c, sp144c, [], mark144cb, horn144cb, notice144cb)
	var mc_144: Dictionary = marks144[marks_before144c] if marks144.size() > marks_before144c and typeof(marks144[marks_before144c]) == TYPE_DICTIONARY else {}
	expect(bool(res144c.get("applied", false)) and String(res144c.get("branch", "")) == "repeat" and is_equal_approx(float(c144c.get("alarm", -1.0)), 3.0) and int(c144c.get("alarms", -1)) == 2 and int(c144c.get("said", -1)) == 5 and is_equal_approx(float(res144c.get("ox", -1.0)), 50.0) and is_equal_approx(float(res144c.get("oz", -1.0)), 50.0) and marks144.size() == marks_before144c + 1 and String(mc_144.get("id", "")) == "spc" and String(mc_144.get("ch", "")) == "!" and is_equal_approx(float(mc_144.get("dur", -1.0)), 2.4) and horns144.size() == horns_before144c and notices144.size() == notices_before144c and is_equal_approx(float(sp144c.get("alertT", -1.0)), 6.0) and is_equal_approx(float(other144c.get("alertT", -1.0)), 6.0) and int(res144c.get("marked_count", -1)) == 0 and int(res144c.get("responder_count", -1)) == 2, "pal alarm repeat spotted guard marks 2.4 from spotted origin and ignores player input")
	var inv_npc144: Dictionary = {"id": "inv", "x": 1.0, "z": 1.0, "guard": true, "dead": false, "castleG": false, "gsusp": 6.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var inv_c144: Dictionary = {"alarm": 0.0, "lost": 5, "threatT": 6, "alarms": 1, "said": 0, "resp": []}
	var inv_l144: Dictionary = {"npcs": [inv_npc144]}
	var marks_before144inv: int = marks144.size()
	var horns_before144inv: int = horns144.size()
	var notices_before144inv: int = notices144.size()
	var bad144a: Dictionary = game._pal_alarm_on_v144([], inv_c144, inv_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144b: Dictionary = game._pal_alarm_on_v144(inv_l144, [], inv_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144c: Dictionary = game._pal_alarm_on_v144(inv_l144, inv_c144, 5, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144d: Dictionary = game._pal_alarm_on_v144(inv_l144, inv_c144, null, [], mark144cb, horn144cb, notice144cb)
	var bad144e: Dictionary = game._pal_alarm_on_v144(inv_l144, inv_c144, null, {"x": 1.0}, mark144cb, horn144cb, notice144cb)
	var bad144f: Dictionary = game._pal_alarm_on_v144(inv_l144, {"alarm": 0.0, "resp": {}}, inv_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144g: Dictionary = game._pal_alarm_on_v144(inv_l144, {"alarm": "x", "resp": []}, inv_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144h: Dictionary = game._pal_alarm_on_v144(inv_l144, {"alarm": 0.0, "resp": [5]}, inv_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144i: Dictionary = game._pal_alarm_on_v144({"npcs": [5]}, inv_c144, inv_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	expect(bad144a.is_empty() and bad144b.is_empty() and bad144c.is_empty() and bad144d.is_empty() and bad144e.is_empty() and bad144f.is_empty() and bad144g.is_empty() and bad144h.is_empty() and bad144i.is_empty() and is_equal_approx(float(inv_c144.get("alarm", -1.0)), 0.0) and int(inv_c144.get("lost", -1)) == 5 and int(inv_c144.get("threatT", -1)) == 6 and int(inv_c144.get("alarms", -1)) == 1 and is_equal_approx(float(inv_npc144.get("gsusp", -1.0)), 6.0) and bool(inv_npc144.get("sleeping", false)) and marks144.size() == marks_before144inv and horns144.size() == horns_before144inv and notices144.size() == notices_before144inv, "pal alarm invalid top level spotted player alarm resp and npc shapes return empty with no writes or calls")
	var badnpc144a: Dictionary = {"id": "badx", "z": 1.0, "guard": true, "gsusp": 6.0, "alertT": 1.0}
	var badnpc144b: Dictionary = {"id": "badx2", "x": "1", "z": 1.0, "guard": true, "gsusp": 6.0, "alertT": 1.0}
	var badnpc144c: Dictionary = {"id": "badx3", "x": INF, "z": 1.0, "guard": true, "gsusp": 6.0, "alertT": 1.0}
	var badnpc144d: Dictionary = {"id": "badalert", "x": 1.0, "z": 1.0, "guard": true, "gsusp": 6.0, "alertT": "soon"}
	var badnpc144e: Dictionary = {"id": "badguard", "x": 1.0, "z": 1.0, "guard": "yes", "gsusp": 6.0, "alertT": 1.0}
	var bad144j: Dictionary = game._pal_alarm_on_v144({"npcs": [badnpc144a]}, inv_c144, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144k: Dictionary = game._pal_alarm_on_v144({"npcs": [badnpc144b]}, inv_c144, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144l: Dictionary = game._pal_alarm_on_v144({"npcs": [badnpc144c]}, inv_c144, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144m: Dictionary = game._pal_alarm_on_v144({"npcs": [badnpc144d]}, inv_c144, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	var bad144n: Dictionary = game._pal_alarm_on_v144({"npcs": [badnpc144e]}, inv_c144, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	expect(bad144j.is_empty() and bad144k.is_empty() and bad144l.is_empty() and bad144m.is_empty() and bad144n.is_empty() and is_equal_approx(float(badnpc144a.get("gsusp", -1.0)), 6.0) and is_equal_approx(float(badnpc144d.get("gsusp", -1.0)), 6.0) and is_equal_approx(float(inv_c144.get("alarm", -1.0)), 0.0) and marks144.size() == marks_before144inv and horns144.size() == horns_before144inv and notices144.size() == notices_before144inv, "pal alarm invalid npc coordinate alert and guard fields return empty with no writes or calls")
	var cb_c144: Dictionary = {"alarm": 0.0, "lost": 5, "threatT": 6, "alarms": 1, "said": 0, "resp": []}
	var cb_npc144: Dictionary = {"id": "cb", "x": 1.0, "z": 0.0, "guard": true, "dead": false, "castleG": false, "gsusp": 6.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var cb_l144: Dictionary = {"npcs": [cb_npc144]}
	var bad144o: Dictionary = game._pal_alarm_on_v144(cb_l144, cb_c144, cb_npc144, {"x": 0.0, "z": 0.0}, Callable(), horn144cb, notice144cb)
	var bad144p: Dictionary = game._pal_alarm_on_v144(cb_l144, cb_c144, cb_npc144, {"x": 0.0, "z": 0.0}, mark144cb, Callable(), notice144cb)
	var bad144q: Dictionary = game._pal_alarm_on_v144(cb_l144, cb_c144, cb_npc144, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, Callable())
	expect(bad144o.is_empty() and bad144p.is_empty() and bad144q.is_empty() and is_equal_approx(float(cb_c144.get("alarm", -1.0)), 0.0) and int(cb_c144.get("lost", -1)) == 5 and is_equal_approx(float(cb_npc144.get("gsusp", -1.0)), 6.0) and bool(cb_npc144.get("sleeping", false)) and marks144.size() == marks_before144inv and horns144.size() == horns_before144inv and notices144.size() == notices_before144inv, "pal alarm invalid mark horn or notice callables return empty before writes or calls")
	var marks_before144empty: int = marks144.size()
	var horns_before144empty: int = horns144.size()
	var notices_before144empty: int = notices144.size()
	var c144empty: Dictionary = {"alarm": 0.0, "alarms": 2, "said": 0, "resp": []}
	var res144empty: Dictionary = game._pal_alarm_on_v144({"npcs": []}, c144empty, null, {"x": 2.0, "z": 3.0}, mark144cb, horn144cb, notice144cb)
	expect(bool(res144empty.get("applied", false)) and String(res144empty.get("branch", "")) == "first" and int(c144empty.get("alarms", -1)) == 3 and int(c144empty.get("said", -1)) == 3 and int(res144empty.get("responder_count", -1)) == 0 and int(res144empty.get("resp_size", -1)) == 0 and marks144.size() == marks_before144empty and horns144.size() == horns_before144empty + 1 and notices144.size() == notices_before144empty + 1, "pal alarm empty npc list still first alarm horn notice and counters with no marks")
	var min144: Dictionary = {"id": "min", "x": 1.0, "z": 1.0, "guard": true}
	var c144min: Dictionary = {"resp": []}
	var res144min: Dictionary = game._pal_alarm_on_v144({"npcs": [min144]}, c144min, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	expect(bool(res144min.get("applied", false)) and String(res144min.get("branch", "")) == "first" and is_equal_approx(float(c144min.get("alarm", -1.0)), 0.001) and int(c144min.get("alarms", -1)) == 1 and int(c144min.get("said", -1)) == 3 and is_equal_approx(float(min144.get("gsusp", -1.0)), 0.0) and bool(min144.get("palR", false)) and bool(min144.get("sleeping", true)) == false and bool(min144.get("talking", true)) == false and min144.get("path", "x") == null and is_equal_approx(float(min144.get("alertT", -1.0)), 6.0), "pal alarm absent alarm fields and minimal guard record use source defaults")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var marks_before144on: int = marks144.size()
	var horns_before144on: int = horns144.size()
	var notices_before144on: int = notices144.size()
	var app144: Dictionary = {"id": "app", "x": 1.0, "z": 0.0, "guard": true, "dead": false, "castleG": false, "gsusp": 3.0, "sleeping": true, "talking": true, "path": "old", "alertT": 1.0, "palR": false}
	var c144on: Dictionary = {"alarm": 1.0, "alarms": 1, "said": 2, "resp": []}
	var res144on: Dictionary = game._pal_alarm_on_v144({"npcs": [app144]}, c144on, null, {"x": 0.0, "z": 0.0}, mark144cb, horn144cb, notice144cb)
	expect(is_equal_approx(game.preset_pop, 0.35) and game.renderer_preset_apply_enabled == true and bool(res144on.get("applied", false)) and String(res144on.get("branch", "")) == "repeat" and int(res144on.get("responder_count", -1)) == 1 and is_equal_approx(float(app144.get("alertT", -1.0)), 6.0) and marks144.size() == marks_before144on and horns144.size() == horns_before144on and notices144.size() == notices_before144on and bool(res144a.get("applied", false)) and bad144a.is_empty(), "pal alarm applied on at preset_pop 0.35 during run")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res144on.get("applied", false)) and int(c144on.get("alarms", -1)) == 1 and int(c144on.get("said", -1)) == 2, "pal alarm run restoration OFF preset_pop 0.7 repeat exercise unchanged")
	# Batch 145 (#11 slice 37): source
	# part-001:3485-3488 palCalm actual
	# consumption over caller L/C records.
	# castleTick definition, production
	# L/C and production palCalm caller not
	# migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "pal calm preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var r1_145: Dictionary = {"id": "r1", "path": "old", "st": "chase", "palR": true, "alertT": 9.0, "guard": true, "castleG": false, "gsusp": 5.0, "angry": true, "lastSeen": "keep-r1", "searchT": 2.0}
	var castle145: Dictionary = {"id": "castle", "path": "old", "st": "chase", "palR": true, "alertT": 8.0, "guard": true, "castleG": true, "gsusp": 5.0, "angry": true, "lastSeen": "seen", "searchT": 7.0}
	var respOnly145: Dictionary = {"id": "responly", "path": "p", "st": "run", "palR": true, "alertT": 4.0}
	var near145: Dictionary = {"id": "near", "guard": true, "castleG": false, "gsusp": 4.0, "angry": true, "lastSeen": "keep", "searchT": 3.0}
	var guard2_145: Dictionary = {"id": "guard2", "guard": true, "castleG": false, "gsusp": 3.0, "path": "stay", "alertT": 2.0, "st": "patrol", "palR": false, "angry": true}
	var civ145: Dictionary = {"id": "civ", "guard": false, "castleG": true, "gsusp": 8.0, "angry": true, "alertT": 5.0, "path": "old2", "st": "walk", "lastSeen": "keep2", "searchT": 9.0}
	var c145a: Dictionary = {"alarm": 3.5, "lost": 12, "threatT": 4, "alarms": 2, "said": 3, "resp": [r1_145, castle145, respOnly145]}
	var l145a: Dictionary = {"npcs": [r1_145, castle145, near145, guard2_145, civ145]}
	var res145a: Dictionary = game._pal_calm_v145(l145a, c145a)
	var resp145a: Array = c145a.get("resp", []) if typeof(c145a.get("resp", [])) == TYPE_ARRAY else []
	expect(bool(res145a.get("applied", false)) and int(res145a.get("calmed_count", -1)) == 3 and int(res145a.get("resp_size", -1)) == 0 and resp145a.size() == 0 and int(res145a.get("alarm", -1)) == 0 and int(res145a.get("lost", -1)) == 0 and int(res145a.get("threatT", -1)) == 0 and int(c145a.get("alarm", -1)) == 0 and int(c145a.get("lost", -1)) == 0 and int(c145a.get("threatT", -1)) == 0 and int(c145a.get("alarms", -1)) == 2 and int(c145a.get("said", -1)) == 3 and int(res145a.get("guard_count", -1)) == 4 and int(res145a.get("castle_count", -1)) == 1, "pal calm clears resp and zeroes alarm lost threatT keeping alarms and said")
	expect(r1_145.get("path", "x") == null and String(r1_145.get("st", "")) == "idle" and bool(r1_145.get("palR", true)) == false and is_equal_approx(float(r1_145.get("alertT", -1.0)), 0.0) and castle145.get("path", "x") == null and String(castle145.get("st", "")) == "idle" and bool(castle145.get("palR", true)) == false and is_equal_approx(float(castle145.get("alertT", -1.0)), 0.0), "pal calm responders get path null st idle palR false alertT zero")
	expect(is_equal_approx(float(castle145.get("gsusp", -1.0)), 0.0) and bool(castle145.get("angry", true)) == false and castle145.has("lastSeen") and castle145.get("lastSeen", "x") == null and is_equal_approx(float(castle145.get("searchT", -1.0)), 0.0), "pal calm castle guard also angry false lastSeen null searchT zero")
	expect(is_equal_approx(float(near145.get("gsusp", -1.0)), 0.0) and bool(near145.get("angry", false)) and String(near145.get("lastSeen", "")) == "keep" and is_equal_approx(float(near145.get("searchT", -1.0)), 3.0) and is_equal_approx(float(guard2_145.get("gsusp", -1.0)), 0.0) and String(guard2_145.get("path", "")) == "stay" and is_equal_approx(float(guard2_145.get("alertT", -1.0)), 2.0) and String(guard2_145.get("st", "")) == "patrol", "pal calm noncastle and nonresponder guards only gsusp zeroed")
	expect(is_equal_approx(float(civ145.get("gsusp", -1.0)), 8.0) and bool(civ145.get("angry", false)) and is_equal_approx(float(civ145.get("alertT", -1.0)), 5.0) and String(civ145.get("path", "")) == "old2" and String(civ145.get("st", "")) == "walk" and String(civ145.get("lastSeen", "")) == "keep2" and is_equal_approx(float(civ145.get("searchT", -1.0)), 9.0), "pal calm nonguard record stays untouched even with castleG true")
	expect(respOnly145.get("path", "x") == null and String(respOnly145.get("st", "")) == "idle" and bool(respOnly145.get("palR", true)) == false and is_equal_approx(float(respOnly145.get("alertT", -1.0)), 0.0), "pal calm resp record outside npcs still calmed")
	var c145empty: Dictionary = {"alarm": 5.0, "lost": 7, "threatT": 4, "resp": []}
	var res145empty: Dictionary = game._pal_calm_v145({"npcs": []}, c145empty)
	expect(bool(res145empty.get("applied", false)) and int(res145empty.get("calmed_count", -1)) == 0 and int(res145empty.get("guard_count", -1)) == 0 and int(res145empty.get("castle_count", -1)) == 0 and int(c145empty.get("alarm", -1)) == 0 and int(c145empty.get("lost", -1)) == 0 and int(c145empty.get("threatT", -1)) == 0, "pal calm empty resp and npcs still zeroes alarm fields")
	var res145repeat: Dictionary = game._pal_calm_v145(l145a, c145a)
	expect(bool(res145repeat.get("applied", false)) and int(res145repeat.get("calmed_count", -1)) == 0 and int(res145repeat.get("resp_size", -1)) == 0 and int(c145a.get("alarm", -1)) == 0 and String(r1_145.get("st", "")) == "idle" and bool(castle145.get("angry", true)) == false and is_equal_approx(float(castle145.get("searchT", -1.0)), 0.0) and int(res145repeat.get("guard_count", -1)) == 4 and int(res145repeat.get("castle_count", -1)) == 1, "pal calm second call on cleared resp calms none and keeps guard resets")
	var minResp145: Dictionary = {}
	var minGuard145: Dictionary = {"guard": true, "castleG": true}
	var c145min: Dictionary = {"resp": [minResp145]}
	var res145min: Dictionary = game._pal_calm_v145({"npcs": [minGuard145]}, c145min)
	expect(bool(res145min.get("applied", false)) and int(res145min.get("calmed_count", -1)) == 1 and minResp145.get("path", "x") == null and String(minResp145.get("st", "")) == "idle" and bool(minResp145.get("palR", true)) == false and is_equal_approx(float(minResp145.get("alertT", -1.0)), 0.0) and int(c145min.get("alarm", -1)) == 0 and int(c145min.get("lost", -1)) == 0 and int(c145min.get("threatT", -1)) == 0 and is_equal_approx(float(minGuard145.get("gsusp", -1.0)), 0.0) and bool(minGuard145.get("angry", true)) == false and minGuard145.get("lastSeen", "x") == null and is_equal_approx(float(minGuard145.get("searchT", -1.0)), 0.0), "pal calm minimal resp and castle guard records use source defaults")
	var sentResp145: Dictionary = {"path": "old", "st": "chase", "palR": true, "alertT": 9.0}
	var sentNpc145: Dictionary = {"guard": true, "castleG": true, "gsusp": 6.0, "path": "old", "alertT": 9.0, "st": "chase", "angry": true, "searchT": 5.0, "lastSeen": "seen"}
	var sentC145: Dictionary = {"alarm": 3.0, "lost": 5, "threatT": 6, "resp": [sentResp145]}
	var sentL145: Dictionary = {"npcs": [sentNpc145]}
	var bad145a: Dictionary = game._pal_calm_v145([], sentC145)
	var bad145b: Dictionary = game._pal_calm_v145(sentL145, [])
	var bad145c: Dictionary = game._pal_calm_v145({}, sentC145)
	var bad145d: Dictionary = game._pal_calm_v145(sentL145, {})
	var bad145e: Dictionary = game._pal_calm_v145(sentL145, {"resp": {}})
	var bad145f: Dictionary = game._pal_calm_v145(sentL145, {"resp": [5]})
	var bad145g: Dictionary = game._pal_calm_v145({"npcs": [5]}, sentC145)
	var bad145h: Dictionary = game._pal_calm_v145({"npcs": 5}, sentC145)
	expect(bad145a.is_empty() and bad145b.is_empty() and bad145c.is_empty() and bad145d.is_empty() and bad145e.is_empty() and bad145f.is_empty() and bad145g.is_empty() and bad145h.is_empty(), "pal calm invalid top level L C resp and npc shapes return empty")
	var bad145i: Dictionary = game._pal_calm_v145({"npcs": [{"guard": "yes"}]}, sentC145)
	var bad145j: Dictionary = game._pal_calm_v145({"npcs": [{"guard": true, "castleG": "yes"}]}, sentC145)
	var bad145k: Dictionary = game._pal_calm_v145({"npcs": [{"guard": true, "gsusp": "x"}]}, sentC145)
	expect(bad145i.is_empty() and bad145j.is_empty() and bad145k.is_empty(), "pal calm invalid npc guard castleG and gsusp fields return empty")
	var bad145l: Dictionary = game._pal_calm_v145(sentL145, {"alarm": "x", "resp": []})
	var bad145m: Dictionary = game._pal_calm_v145(sentL145, {"lost": "x", "resp": []})
	var bad145n: Dictionary = game._pal_calm_v145(sentL145, {"threatT": INF, "resp": []})
	var bad145o: Dictionary = game._pal_calm_v145({"npcs": []}, {"resp": [{"alertT": "soon"}]})
	var bad145p: Dictionary = game._pal_calm_v145({"npcs": []}, {"resp": [{"palR": "yes"}]})
	var bad145q: Dictionary = game._pal_calm_v145({"npcs": [{"guard": true, "alertT": "soon"}]}, {"resp": []})
	expect(bad145l.is_empty() and bad145m.is_empty() and bad145n.is_empty() and bad145o.is_empty() and bad145p.is_empty() and bad145q.is_empty(), "pal calm invalid alarm lost threatT resp alertT palR and npc alertT fields return empty")
	var sentResp145arr: Array = sentC145.get("resp", []) if typeof(sentC145.get("resp", [])) == TYPE_ARRAY else []
	expect(is_equal_approx(float(sentC145.get("alarm", -1.0)), 3.0) and int(sentC145.get("lost", -1)) == 5 and int(sentC145.get("threatT", -1)) == 6 and sentResp145arr.size() == 1 and String(sentResp145.get("path", "")) == "old" and String(sentResp145.get("st", "")) == "chase" and bool(sentResp145.get("palR", false)) and is_equal_approx(float(sentResp145.get("alertT", -1.0)), 9.0) and is_equal_approx(float(sentNpc145.get("gsusp", -1.0)), 6.0) and bool(sentNpc145.get("angry", false)) and is_equal_approx(float(sentNpc145.get("searchT", -1.0)), 5.0), "pal calm invalid calls leave sentinel C resp and npc records untouched")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var onResp145: Dictionary = {"path": "old", "st": "chase", "palR": true, "alertT": 3.0}
	var onGuard145: Dictionary = {"guard": true, "castleG": true, "gsusp": 2.0, "angry": true, "lastSeen": "seen", "searchT": 4.0}
	var c145on: Dictionary = {"alarm": 2.0, "lost": 3, "threatT": 4, "resp": [onResp145]}
	var res145on: Dictionary = game._pal_calm_v145({"npcs": [onGuard145]}, c145on)
	expect(is_equal_approx(game.preset_pop, 0.35) and game.renderer_preset_apply_enabled == true and bool(res145on.get("applied", false)) and int(res145on.get("calmed_count", -1)) == 1 and int(res145on.get("castle_count", -1)) == 1 and int(c145on.get("alarm", -1)) == 0 and String(onResp145.get("st", "")) == "idle" and bool(onGuard145.get("angry", true)) == false and bool(res145a.get("applied", false)) and bad145a.is_empty(), "pal calm applied on at preset_pop 0.35 during run")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res145on.get("applied", false)) and int(c145on.get("alarm", -1)) == 0 and is_equal_approx(float(onGuard145.get("searchT", -1.0)), 0.0), "pal calm run restoration OFF preset_pop 0.7 calm exercise unchanged")
	# Batch 146 (#11 slice 38): source
	# part-001:3489-3521 castleTick actual
	# consumption over caller L/C/player
	# records with caller mark/alarm/calm/
	# toast/los counterparts. __palaceSec,
	# makeNPC onward, production ENV/PL/U/
	# ST/PAL/L/C and production tick wiring
	# not migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "castle tick preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var marks146: Array = []
	var toasts146: Array = []
	var alarms146: Array = []
	var calms146: Array = []
	var los146: Array = []
	var mark146cb := func(rec146, ch146, dur146):
		marks146.append({"id": String(rec146.get("id", "")) if typeof(rec146) == TYPE_DICTIONARY else "bad", "ch": ch146, "dur": float(dur146)})
		if typeof(rec146) == TYPE_DICTIONARY:
			rec146["palCh"] = ch146
	var alarm146cb := func(lx146, cx146, spx146):
		alarms146.append(String(spx146.get("id", "")) if typeof(spx146) == TYPE_DICTIONARY else "bad")
		if typeof(cx146) == TYPE_DICTIONARY:
			cx146["alarm"] = maxf(float(cx146.get("alarm", 0.0)), 0.001)
			cx146["lost"] = 0
			cx146["threatT"] = 4
	var calm146cb := func(lx146b, cx146b):
		calms146.append(1)
		if typeof(cx146b) == TYPE_DICTIONARY:
			cx146b["alarm"] = 0
			cx146b["lost"] = 0
			cx146b["threatT"] = 0
			cx146b["resp"] = []
	var toast146cb := func(txt146):
		toasts146.append(String(txt146))
	var los146cb := func(nx146, lx146):
		los146.append(String(nx146.get("id", "")) if typeof(nx146) == TYPE_DICTIONARY else "bad")
		return bool(nx146.get("los_answer", true)) if typeof(nx146) == TYPE_DICTIONARY else false
	var deadResp146: Dictionary = {"id": "deadresp", "dead": true}
	var aliveResp146: Dictionary = {"id": "aliveresp", "dead": false}
	var scan146: Dictionary = {"id": "scan", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "gface": 1.0, "ph": 0.0, "palT": 0.3, "gsusp": 0.0, "alertT": 0.5, "palCh": null, "losOK": true, "angry": false, "hitT": 0.0}
	var decay146: Dictionary = {"id": "decay", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 3.141592653589793, "g0": 2.0, "gface": 9.9, "ph": 0.0, "palT": 0.0, "gsusp": 0.3, "alertT": 0.0, "palCh": "?", "losOK": true, "angry": false, "hitT": 0.0}
	var far146: Dictionary = {"id": "far", "guard": true, "dead": false, "castleG": false, "x": 0.0, "z": 10.0, "face": 0.0, "gface": 7.7, "palT": 0.4, "gsusp": 0.8, "alertT": 2.0}
	var deadg146: Dictionary = {"id": "deadg", "guard": true, "dead": true, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "gface": 8.8, "palT": 5.0, "gsusp": 0.6}
	var civ146: Dictionary = {"id": "civ", "guard": false, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "gface": 6.6, "palT": 5.0, "gsusp": 0.6}
	var c146a: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": [deadResp146, aliveResp146], "warned": 5.0, "said": 5.0, "alarm": 0.0, "lost": 9.0, "threatT": 7.0, "clock": 0.0, "alarms": 2}
	var l146a: Dictionary = {"npcs": [scan146, decay146, far146, deadg146, civ146]}
	var res146a: Dictionary = game._castle_tick_v146(l146a, c146a, {"x": 0.0, "z": 0.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var resp146a: Array = c146a.get("resp", []) if typeof(c146a.get("resp", [])) == TYPE_ARRAY else []
	var m0_146: Dictionary = marks146[0] if marks146.size() > 0 and typeof(marks146[0]) == TYPE_DICTIONARY else {}
	var m1_146: Dictionary = marks146[1] if marks146.size() > 1 and typeof(marks146[1]) == TYPE_DICTIONARY else {}
	var m2_146: Dictionary = marks146[2] if marks146.size() > 2 and typeof(marks146[2]) == TYPE_DICTIONARY else {}
	expect(bool(res146a.get("applied", false)) and is_equal_approx(float(res146a.get("pd", -1.0)), 0.0) and bool(res146a.get("in_zone", false)) and bool(res146a.get("night", true)) == false and is_equal_approx(float(res146a.get("view_r", -1.0)), 22.0) and bool(res146a.get("seen", true)) == false and bool(res146a.get("spotter", true)) == false and bool(res146a.get("alarm_called", true)) == false and bool(res146a.get("calmed", true)) == false and bool(res146a.get("stop_toast", true)) == false and bool(res146a.get("warn_toast", true)) == false and int(res146a.get("mark_count", -1)) == 3 and int(res146a.get("toast_count", -1)) == 0 and int(res146a.get("resp_size", -1)) == 1 and resp146a.size() == 1 and resp146a.has(aliveResp146) and not resp146a.has(deadResp146) and is_equal_approx(float(res146a.get("alarm", -1.0)), 0.0) and is_equal_approx(float(res146a.get("lost", -1.0)), 0.0) and is_equal_approx(float(res146a.get("threatT", -1.0)), 0.0) and is_equal_approx(float(res146a.get("warned", -1.0)), 4.5) and is_equal_approx(float(res146a.get("said", -1.0)), 4.5) and is_equal_approx(float(res146a.get("clock", -1.0)), 0.5) and int(c146a.get("alarms", -1)) == 2 and alarms146.size() == 0 and calms146.size() == 0 and toasts146.size() == 0, "castle tick day inside zone timers decrement resp filters dead and no alarm calm or toast")
	expect(marks146.size() == 3 and String(m0_146.get("id", "")) == "scan" and m0_146.get("ch", "x") == null and is_equal_approx(float(m0_146.get("dur", -1.0)), 0.0) and String(m1_146.get("id", "")) == "scan" and String(m1_146.get("ch", "")) == "?" and is_equal_approx(float(m1_146.get("dur", -1.0)), 0.0) and String(m2_146.get("id", "")) == "far" and m2_146.get("ch", "x") == null and is_equal_approx(float(scan146.get("palT", -1.0)), 0.0) and is_equal_approx(float(scan146.get("g0", -1.0)), 1.0) and is_equal_approx(float(scan146.get("gface", -1.0)), 1.0 + 0.75 * sin(0.5 * 0.33)) and is_equal_approx(float(scan146.get("gsusp", -1.0)), 0.5) and is_equal_approx(float(scan146.get("alertT", -1.0)), 1.2) and scan146.has("heard") and scan146.get("heard", "x") == null and String(scan146.get("palCh", "")) == "?", "castle tick scan guard palT expiry clears mark then suspicion half marks question scans alert floor and heard null")
	expect(is_equal_approx(float(decay146.get("gface", -1.0)), 2.0 + 0.75 * sin(0.5 * 0.33)) and is_equal_approx(float(decay146.get("gsusp", -1.0)), 0.1) and String(decay146.get("palCh", "")) == "?" and is_equal_approx(float(far146.get("palT", -1.0)), -0.1) and is_equal_approx(float(far146.get("gsusp", -1.0)), 0.8) and is_equal_approx(float(far146.get("gface", -1.0)), 7.7) and is_equal_approx(float(deadg146.get("palT", -1.0)), 5.0) and is_equal_approx(float(deadg146.get("gsusp", -1.0)), 0.6) and is_equal_approx(float(deadg146.get("gface", -1.0)), 8.8) and is_equal_approx(float(civ146.get("palT", -1.0)), 5.0) and is_equal_approx(float(civ146.get("gsusp", -1.0)), 0.6), "castle tick away guard decays suspicion noncastle guard only palT expires dead and civilian guards untouched")
	var marks_before146b: int = marks146.size()
	var toasts_before146b: int = toasts146.size()
	var alarms_before146b: int = alarms146.size()
	var los_before146b: int = los146.size()
	var spot146: Dictionary = {"id": "spot", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 5.0, "face": 0.0, "g0": 0.5, "gface": 0.0, "ph": 0.0, "gsusp": 0.8, "palCh": "?", "alertT": 3.0, "angry": false, "hitT": 0.0}
	var c146b: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": [], "warned": 0.0, "said": 0.0, "alarm": 0.0, "lost": 4.0, "threatT": 8.0, "clock": 1.0, "alarms": 1}
	var res146b: Dictionary = game._castle_tick_v146({"npcs": [spot146]}, c146b, {"x": 0.0, "z": 0.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146b.get("applied", false)) and bool(res146b.get("spotter", false)) and bool(res146b.get("alarm_called", false)) and bool(res146b.get("calmed", true)) == false and bool(res146b.get("stop_toast", false)) and bool(res146b.get("seen", true)) == false and bool(res146b.get("in_zone", false)) and alarms146.size() == alarms_before146b + 1 and alarms146.has("spot") and los146.size() == los_before146b + 1 and los146.has("spot") and marks146.size() == marks_before146b and toasts146.size() == toasts_before146b + 1 and toasts146.has("حرس القصر: توقّف! الدخول إلى القصر ممنوع") and is_equal_approx(float(res146b.get("alarm", -1.0)), 0.501) and is_equal_approx(float(c146b.get("alarm", -1.0)), 0.501) and is_equal_approx(float(c146b.get("lost", -1.0)), 0.0) and int(c146b.get("threatT", -1)) == 4 and is_equal_approx(float(c146b.get("said", -1.0)), 20.0) and is_equal_approx(float(c146b.get("warned", -1.0)), -0.5) and is_equal_approx(float(c146b.get("clock", -1.0)), 1.5) and is_equal_approx(float(spot146.get("gsusp", -1.0)), 1.0) and String(spot146.get("palCh", "")) == "?" and is_equal_approx(float(spot146.get("gface", -1.0)), 0.5 + 0.75 * sin(1.5 * 0.33)), "castle tick near suspicion fills spotter alarm counterpart raises alarm and stop toast fires")
	var toasts_before146c: int = toasts146.size()
	var alarms_before146c: int = alarms146.size()
	var angry146: Dictionary = {"id": "angry", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 25.0, "face": 3.141592653589793, "g0": 1.0, "gface": 0.0, "ph": 0.0, "gsusp": 0.2, "palCh": null, "losOK": false, "angry": true, "hitT": 0.0}
	var c146c: Dictionary = {"x": 0.0, "z": 0.0, "R": 10.0, "warnR": 50.0, "chaseR": 40.0, "resp": [], "warned": 3.0, "said": 10.0, "alarm": 0.0, "lost": 6.0, "threatT": 2.0, "clock": 0.0}
	var res146c: Dictionary = game._castle_tick_v146({"npcs": [angry146]}, c146c, {"x": 0.0, "z": 15.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146c.get("applied", false)) and bool(res146c.get("spotter", false)) and bool(res146c.get("alarm_called", false)) and bool(res146c.get("in_zone", true)) == false and is_equal_approx(float(res146c.get("pd", -1.0)), 15.0) and alarms146.size() == alarms_before146c + 1 and alarms146.has("angry") and toasts146.size() == toasts_before146c and bool(res146c.get("warn_toast", true)) == false and is_equal_approx(float(c146c.get("alarm", -1.0)), 0.501) and is_equal_approx(float(c146c.get("lost", -1.0)), 0.5) and int(c146c.get("threatT", -1)) == 4 and is_equal_approx(float(c146c.get("said", -1.0)), 9.5) and is_equal_approx(float(c146c.get("warned", -1.0)), 2.5) and is_equal_approx(float(angry146.get("gface", -1.0)), 1.0 + 0.75 * sin(0.5 * 0.33)), "castle tick angry guard outside zone spots and lost starts counting from zero")
	var toasts_before146d: int = toasts146.size()
	var alarms_before146d: int = alarms146.size()
	var seen146g: Dictionary = {"id": "seeng", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 25.0, "face": 0.0, "g0": 4.0, "gface": 3.3, "ph": 0.0, "gsusp": 0.4, "palCh": "?", "losOK": true, "angry": false, "hitT": 0.0, "alertT": 1.0}
	var c146d: Dictionary = {"x": 0.0, "z": 0.0, "R": 10.0, "warnR": 50.0, "chaseR": 40.0, "resp": [], "warned": 0.0, "said": 0.0, "alarm": 2.0, "lost": 5.0, "threatT": 1.0, "clock": 2.0}
	var res146d: Dictionary = game._castle_tick_v146({"npcs": [seen146g]}, c146d, {"x": 0.0, "z": 15.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146d.get("applied", false)) and bool(res146d.get("seen", false)) and bool(res146d.get("spotter", true)) == false and bool(res146d.get("alarm_called", true)) == false and alarms146.size() == alarms_before146d and is_equal_approx(float(c146d.get("alarm", -1.0)), 2.5) and is_equal_approx(float(c146d.get("lost", -1.0)), 0.0) and is_equal_approx(float(c146d.get("said", -1.0)), 20.0) and toasts146.size() == toasts_before146d + 1 and toasts146.has("حرس القصر: توقّف! الدخول إلى القصر ممنوع") and is_equal_approx(float(seen146g.get("gface", -1.0)), 3.3) and is_equal_approx(float(seen146g.get("gsusp", -1.0)), 0.4), "castle tick active alarm seen guard freezes scan and resets lost with stop toast")
	var calms_before146e: int = calms146.size()
	var aliveResp146e: Dictionary = {"id": "aliverespe", "dead": false}
	var calm146g: Dictionary = {"id": "calmg", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 25.0, "face": 3.141592653589793, "g0": 0.0, "gface": 2.2, "ph": 0.0, "gsusp": 0.3, "losOK": false, "angry": false, "hitT": 0.0}
	var c146e: Dictionary = {"x": 0.0, "z": 0.0, "R": 10.0, "warnR": 50.0, "chaseR": 40.0, "resp": [aliveResp146e], "warned": 1.0, "said": 5.0, "alarm": 1.0, "lost": 16.8, "threatT": 3.0, "clock": 0.0}
	var res146e: Dictionary = game._castle_tick_v146({"npcs": [calm146g]}, c146e, {"x": 0.0, "z": 15.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146e.get("applied", false)) and bool(res146e.get("calmed", false)) and bool(res146e.get("seen", true)) == false and calms146.size() == calms_before146e + 1 and int(res146e.get("resp_size", -1)) == 0 and is_equal_approx(float(res146e.get("alarm", -1.0)), 0.0) and is_equal_approx(float(res146e.get("lost", -1.0)), 0.0) and is_equal_approx(float(res146e.get("threatT", -1.0)), 0.0) and is_equal_approx(float(c146e.get("said", -1.0)), 4.5) and is_equal_approx(float(c146e.get("warned", -1.0)), 0.5) and is_equal_approx(float(c146e.get("clock", -1.0)), 0.5) and is_equal_approx(float(calm146g.get("gface", -1.0)), 2.2), "castle tick unseen alarm reaching calm time calls calm counterpart and freezes scan")
	var toasts_before146f: int = toasts146.size()
	var warn146g: Dictionary = {"id": "warng", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 45.0, "face": 0.0, "g0": 1.0, "gface": 0.0, "ph": 0.0, "gsusp": 0.0, "losOK": true, "angry": false, "hitT": 0.0}
	var c146f: Dictionary = {"x": 0.0, "z": 0.0, "R": 10.0, "warnR": 50.0, "chaseR": 40.0, "resp": [], "warned": 0.0, "said": 2.0, "alarm": 0.0, "lost": 3.0, "threatT": 9.0, "clock": 0.0}
	var res146f: Dictionary = game._castle_tick_v146({"npcs": [warn146g]}, c146f, {"x": 0.0, "z": 15.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146f.get("applied", false)) and bool(res146f.get("warn_toast", false)) and bool(res146f.get("stop_toast", true)) == false and bool(res146f.get("spotter", true)) == false and toasts146.size() == toasts_before146f + 1 and toasts146.has("حارس القصر: منطقة القصر محظورة، ابتعد!") and is_equal_approx(float(c146f.get("warned", -1.0)), 15.0) and is_equal_approx(float(c146f.get("threatT", -1.0)), 0.0) and is_equal_approx(float(c146f.get("lost", -1.0)), 0.0) and is_equal_approx(float(warn146g.get("gface", -1.0)), 1.0 + 0.75 * sin(0.5 * 0.33)), "castle tick quiet band warns once resets threat and lost and far guard cannot see")
	var marks_before146g: int = marks146.size()
	var los_before146g: int = los146.size()
	var night146g: Dictionary = {"id": "nightg", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "g0": 0.0, "gface": 5.0, "ph": 0.0, "gsusp": 0.2, "palCh": "?", "los_answer": false, "alertT": 0.0, "angry": false, "hitT": 0.0}
	var c146g: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": [], "warned": 1.0, "said": 1.0, "alarm": 0.0, "lost": 0.0, "threatT": 0.0, "clock": 0.0}
	var res146g: Dictionary = game._castle_tick_v146({"npcs": [night146g]}, c146g, {"x": 0.0, "z": 0.0}, 0.5, 0.9, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var m146g_size_ok: bool = marks146.size() == marks_before146g + 1
	var m146g: Dictionary = marks146[marks_before146g] if m146g_size_ok and typeof(marks146[marks_before146g]) == TYPE_DICTIONARY else {}
	expect(bool(res146g.get("applied", false)) and bool(res146g.get("night", false)) and is_equal_approx(float(res146g.get("view_r", -1.0)), 12.0) and bool(res146g.get("in_zone", false)) and los146.size() == los_before146g + 1 and los146.has("nightg") and m146g_size_ok and String(m146g.get("id", "")) == "nightg" and m146g.get("ch", "x") == null and is_equal_approx(float(night146g.get("gsusp", -1.0)), 0.0) and is_equal_approx(float(night146g.get("gface", -1.0)), 0.75 * sin(0.5 * 0.33)), "castle tick night view radius and blocked line of sight decays suspicion to zero clearing question mark")
	var calms_before146h: int = calms146.size()
	var dead146g: Dictionary = {"id": "deadpg", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 5.0, "face": 0.0, "g0": 0.0, "gface": 4.4, "ph": 0.0, "gsusp": 0.3, "losOK": true, "angry": false, "hitT": 0.0}
	var c146h: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": [], "warned": 0.0, "said": 0.0, "alarm": 2.0, "lost": 1.0, "threatT": 0.0, "clock": 0.0}
	var res146h: Dictionary = game._castle_tick_v146({"npcs": [dead146g]}, c146h, {"x": 0.0, "z": 0.0}, 0.5, 0.0, true, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146h.get("applied", false)) and bool(res146h.get("calmed", false)) and bool(res146h.get("in_zone", true)) == false and bool(res146h.get("seen", false)) and calms146.size() == calms_before146h + 1 and is_equal_approx(float(res146h.get("alarm", -1.0)), 0.0) and is_equal_approx(float(dead146g.get("gface", -1.0)), 4.4), "castle tick dead player is outside zone and active alarm calms at once despite seen line")
	var los_before146i: int = los146.size()
	var min146g: Dictionary = {"id": "min", "guard": true, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "gface": 0.7}
	var c146i: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": []}
	var res146i: Dictionary = game._castle_tick_v146({"npcs": [min146g]}, c146i, {"x": 100.0, "z": 100.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bool(res146i.get("applied", false)) and int(res146i.get("resp_size", -1)) == 0 and los146.size() == los_before146i and is_equal_approx(float(res146i.get("pd", -1.0)), sqrt(20000.0)) and bool(res146i.get("in_zone", true)) == false and is_equal_approx(float(min146g.get("g0", -1.0)), 0.7) and is_equal_approx(float(min146g.get("gface", -1.0)), 0.7 + 0.75 * sin(0.5 * 0.33)) and is_equal_approx(float(c146i.get("warned", -1.0)), -0.5) and is_equal_approx(float(c146i.get("said", -1.0)), -0.5) and is_equal_approx(float(c146i.get("alarm", -1.0)), 0.0) and is_equal_approx(float(c146i.get("lost", -1.0)), 0.0) and is_equal_approx(float(c146i.get("threatT", -1.0)), 0.0) and is_equal_approx(float(c146i.get("clock", -1.0)), 0.5), "castle tick minimal castle and guard records use source defaults and far line of sight is not queried")
	var sentResp146: Dictionary = {"id": "sentresp", "dead": false}
	var sentG146: Dictionary = {"id": "sent", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "g0": 0.9, "gface": 1.1, "ph": 0.0, "palT": 0.4, "gsusp": 0.7, "palCh": "?", "losOK": true, "angry": false, "hitT": 0.0, "alertT": 2.0}
	var sentC146: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": [sentResp146], "warned": 1.0, "said": 2.0, "alarm": 3.0, "lost": 4.0, "threatT": 5.0, "clock": 6.0}
	var sentL146: Dictionary = {"npcs": [sentG146]}
	var sentPlayer146: Dictionary = {"x": 0.0, "z": 0.0}
	var marks_before146bad: int = marks146.size()
	var toasts_before146bad: int = toasts146.size()
	var alarms_before146bad: int = alarms146.size()
	var calms_before146bad: int = calms146.size()
	var los_before146bad: int = los146.size()
	var bad146a: Dictionary = game._castle_tick_v146([], sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146b: Dictionary = game._castle_tick_v146(sentL146, [], sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146c: Dictionary = game._castle_tick_v146(sentL146, null, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146d: Dictionary = game._castle_tick_v146({}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146e: Dictionary = game._castle_tick_v146({"npcs": 5}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146f: Dictionary = game._castle_tick_v146(sentL146, {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0}, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146g: Dictionary = game._castle_tick_v146(sentL146, {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": {}}, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146h: Dictionary = game._castle_tick_v146(sentL146, {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": [5]}, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146i: Dictionary = game._castle_tick_v146({"npcs": [5]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146j: Dictionary = game._castle_tick_v146(sentL146, sentC146, [], 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146k: Dictionary = game._castle_tick_v146(sentL146, sentC146, {"z": 0.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146l: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, -0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146m: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, "0.5", 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146n: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, INF, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146o: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, 0.0, 1, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146p: Dictionary = game._castle_tick_v146(sentL146, {"x": 0.0, "z": 0.0, "warnR": 30.0, "chaseR": 40.0, "resp": []}, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146q: Dictionary = game._castle_tick_v146(sentL146, {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": "40", "resp": []}, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(bad146a.is_empty() and bad146b.is_empty() and bad146c.is_empty() and bad146d.is_empty() and bad146e.is_empty() and bad146f.is_empty() and bad146g.is_empty() and bad146h.is_empty() and bad146i.is_empty() and bad146j.is_empty() and bad146k.is_empty() and bad146l.is_empty() and bad146m.is_empty() and bad146n.is_empty() and bad146o.is_empty() and bad146p.is_empty() and bad146q.is_empty(), "castle tick invalid top level castle player dt night dead and radii shapes return empty")
	var bad146r: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bg", "x": 0.0, "z": 10.0, "guard": "yes"}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146s: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bf", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "g0": 0.0, "gface": 0.0}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146t: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bgf", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146u: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bp", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "g0": 0.0, "gface": 0.0, "palT": "soon"}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146v: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bl", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "g0": 0.0, "gface": 0.0, "losOK": "yes"}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146w: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bc", "guard": true, "dead": false, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "g0": 0.0, "gface": 0.0, "palCh": 7}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146x: Dictionary = game._castle_tick_v146({"npcs": [{"id": "bx", "guard": true, "dead": false, "castleG": true, "x": INF, "z": 10.0, "face": 0.0, "g0": 0.0, "gface": 0.0}]}, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146y1: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, 0.0, false, Callable(), alarm146cb, calm146cb, toast146cb, los146cb)
	var bad146y2: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, Callable(), calm146cb, toast146cb, los146cb)
	var bad146y3: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, Callable(), toast146cb, los146cb)
	var bad146y4: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, Callable(), los146cb)
	var bad146y5: Dictionary = game._castle_tick_v146(sentL146, sentC146, sentPlayer146, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, Callable())
	var sentResp146arr: Array = sentC146.get("resp", []) if typeof(sentC146.get("resp", [])) == TYPE_ARRAY else []
	expect(bad146r.is_empty() and bad146s.is_empty() and bad146t.is_empty() and bad146u.is_empty() and bad146v.is_empty() and bad146w.is_empty() and bad146x.is_empty() and bad146y1.is_empty() and bad146y2.is_empty() and bad146y3.is_empty() and bad146y4.is_empty() and bad146y5.is_empty() and marks146.size() == marks_before146bad and toasts146.size() == toasts_before146bad and alarms146.size() == alarms_before146bad and calms146.size() == calms_before146bad and los146.size() == los_before146bad and is_equal_approx(float(sentC146.get("warned", -1.0)), 1.0) and is_equal_approx(float(sentC146.get("said", -1.0)), 2.0) and is_equal_approx(float(sentC146.get("alarm", -1.0)), 3.0) and is_equal_approx(float(sentC146.get("lost", -1.0)), 4.0) and is_equal_approx(float(sentC146.get("threatT", -1.0)), 5.0) and is_equal_approx(float(sentC146.get("clock", -1.0)), 6.0) and sentResp146arr.size() == 1 and sentResp146arr.has(sentResp146) and is_equal_approx(float(sentG146.get("palT", -1.0)), 0.4) and is_equal_approx(float(sentG146.get("gsusp", -1.0)), 0.7) and is_equal_approx(float(sentG146.get("gface", -1.0)), 1.1) and is_equal_approx(float(sentG146.get("g0", -1.0)), 0.9) and String(sentG146.get("palCh", "")) == "?" and is_equal_approx(float(sentG146.get("alertT", -1.0)), 2.0), "castle tick invalid guard fields and callables return empty with sentinel records and recorder calls untouched")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var onG146: Dictionary = {"id": "on", "guard": true, "castleG": true, "x": 0.0, "z": 10.0, "face": 0.0, "gface": 0.7}
	var c146on: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "resp": []}
	var res146on: Dictionary = game._castle_tick_v146({"npcs": [onG146]}, c146on, {"x": 100.0, "z": 100.0}, 0.5, 0.0, false, mark146cb, alarm146cb, calm146cb, toast146cb, los146cb)
	expect(is_equal_approx(game.preset_pop, 0.35) and game.renderer_preset_apply_enabled == true and bool(res146on.get("applied", false)) and is_equal_approx(float(c146on.get("clock", -1.0)), 0.5) and is_equal_approx(float(onG146.get("g0", -1.0)), 0.7) and bool(res146a.get("applied", false)) and bad146a.is_empty(), "castle tick applied on at preset_pop 0.35 during run")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(res146on.get("applied", false)) and is_equal_approx(float(c146on.get("clock", -1.0)), 0.5) and is_equal_approx(float(onG146.get("gface", -1.0)), 0.7 + 0.75 * sin(0.5 * 0.33)), "castle tick run restoration OFF preset_pop 0.7 tick exercise unchanged")
	# Batch 147 (#11 slice 39): source
	# part-001:3522-3531 __palaceSec facade
	# zone/alarm/calm/state/cfg over caller
	# CITYV/live/castle records with caller
	# palAlarmOn/palCalm counterparts.
	# makeNPC onward, production CITYV/PL/U/
	# PAL/grdRider and production wiring not
	# migrated, no production caller, no
	# switch lifted.
	game._apply_preset_values("ultra")
	expect(is_equal_approx(game.preset_pop, 1.0) and game._city_villager_count_v121(9, 3, game.preset_pop) == 9, "palace sec preset ultra pop 1.0 city villager count tot 9 residential 3 is 9")
	var calls147: Array = []
	var alarm147cb := func(lx147, cx147, spx147):
		calls147.append("null" if spx147 == null else (String(spx147.get("id", "")) if typeof(spx147) == TYPE_DICTIONARY else "bad"))
		if typeof(cx147) == TYPE_DICTIONARY:
			cx147["alarm"] = maxf(float(cx147.get("alarm", 0.0)), 0.001)
		return {"ok": true}
	var calm147cb := func(lx147b, cx147b):
		calls147.append("calm")
		if typeof(cx147b) == TYPE_DICTIONARY:
			cx147b["alarm"] = 0
			cx147b["lost"] = 0
			var rr147 = cx147b.get("resp", null)
			if typeof(rr147) == TYPE_ARRAY:
				rr147.clear()
		return {"ok": true}
	var cz147: Dictionary = {"x": 10, "z": -20, "R": 30, "warnR": 45, "chaseR": 60, "resp": []}
	var cv147: Dictionary = {"live": {"castle": cz147, "npcs": []}}
	var z147: Dictionary = game._palace_sec_zone_v147(cv147)
	var zd147: Dictionary = z147.get("zone", {})
	expect(bool(z147.get("applied", false)) and bool(z147.get("present", false)) and typeof(zd147) == TYPE_DICTIONARY and is_equal_approx(float(zd147.get("x", -1.0)), 10.0) and is_equal_approx(float(zd147.get("z", 1.0)), -20.0) and is_equal_approx(float(zd147.get("R", -1.0)), 30.0) and is_equal_approx(float(zd147.get("warnR", -1.0)), 45.0) and is_equal_approx(float(zd147.get("chaseR", -1.0)), 60.0) and int(cz147.get("x", -1)) == 10 and int(cz147.get("R", -1)) == 30, "palace sec zone present exact floats castle unmutated")
	var za147: Dictionary = game._palace_sec_zone_v147(null)
	var zb147: Dictionary = game._palace_sec_zone_v147({})
	var zc147: Dictionary = game._palace_sec_zone_v147({"live": null})
	var zd2_147: Dictionary = game._palace_sec_zone_v147({"live": {}})
	var ze147: Dictionary = game._palace_sec_zone_v147({"live": {"castle": null}})
	expect(bool(za147.get("applied", false)) and not bool(za147.get("present", true)) and za147.get("zone", "x") == null and bool(zb147.get("applied", false)) and not bool(zb147.get("present", true)) and zb147.get("zone", "x") == null and bool(zc147.get("applied", false)) and not bool(zc147.get("present", true)) and zc147.get("zone", "x") == null and bool(zd2_147.get("applied", false)) and not bool(zd2_147.get("present", true)) and zd2_147.get("zone", "x") == null and bool(ze147.get("applied", false)) and not bool(ze147.get("present", true)) and ze147.get("zone", "x") == null, "palace sec zone absent variants present false zone null")
	var sentz147: Dictionary = {"x": 1, "z": 2, "R": "bad", "warnR": 4, "chaseR": 5}
	var iz147a: Dictionary = game._palace_sec_zone_v147([])
	var iz147b: Dictionary = game._palace_sec_zone_v147({"live": 5})
	var iz147c: Dictionary = game._palace_sec_zone_v147({"live": {"castle": []}})
	var iz147d: Dictionary = game._palace_sec_zone_v147({"live": {"castle": sentz147}})
	var iz147e: Dictionary = game._palace_sec_zone_v147({"live": {"castle": {"x": 1, "z": 2, "warnR": 4, "chaseR": 5}}})
	var iz147f: Dictionary = game._palace_sec_zone_v147({"live": {"castle": {"x": INF, "z": 2, "R": 3, "warnR": 4, "chaseR": 5}}})
	expect(iz147a.is_empty() and iz147b.is_empty() and iz147c.is_empty() and iz147d.is_empty() and iz147e.is_empty() and iz147f.is_empty() and String(sentz147.get("R", "")) == "bad" and sentz147.size() == 5, "palace sec zone invalid shapes empty sentinel untouched")
	var ac147: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "alarm": 0.0, "alarms": 0, "resp": []}
	var al147: Dictionary = {"live": {"castle": ac147, "npcs": []}}
	calls147.clear()
	var ra147: Dictionary = game._palace_sec_alarm_v147(al147, alarm147cb)
	expect(bool(ra147.get("applied", false)) and bool(ra147.get("present", false)) and bool(ra147.get("alarm_called", false)) and bool(ra147.get("returned", false)) and calls147.size() == 1 and String(calls147[0]) == "null" and is_equal_approx(float(ac147.get("alarm", -1.0)), 0.001), "palace sec alarm present calls counterpart once with null spotter")
	calls147.clear()
	var ra147b: Dictionary = game._palace_sec_alarm_v147({"live": {}}, alarm147cb)
	expect(bool(ra147b.get("applied", false)) and not bool(ra147b.get("present", true)) and not bool(ra147b.get("alarm_called", true)) and not bool(ra147b.get("returned", true)) and calls147.is_empty(), "palace sec alarm absent returned false counterpart not called")
	var bc147a: Dictionary = {"x": 0.0, "z": 0.0, "R": 20.0, "warnR": 30.0, "chaseR": 40.0, "alarm": 0.0, "alarms": 0, "resp": []}
	calls147.clear()
	var ia147a: Dictionary = game._palace_sec_alarm_v147({"live": {"castle": {"resp": "no", "alarm": 0}, "npcs": []}}, alarm147cb)
	var ia147b: Dictionary = game._palace_sec_alarm_v147({"live": {"castle": bc147a, "npcs": []}}, Callable())
	var ia147c: Dictionary = game._palace_sec_alarm_v147({"live": {"castle": bc147a, "npcs": [{"guard": "yes"}]}}, alarm147cb)
	expect(ia147a.is_empty() and ia147b.is_empty() and ia147c.is_empty() and calls147.is_empty() and is_equal_approx(float(bc147a.get("alarm", -1.0)), 0.0) and (bc147a.get("resp", []) as Array).is_empty(), "palace sec alarm invalid preamble empty counterpart not called sentinel untouched")
	var empty147cb := func(lx147e, cx147e, spx147e):
		return {}
	var five147cb := func(lx147f, cx147f, spx147f):
		return 5
	var ra147e: Dictionary = game._palace_sec_alarm_v147(al147, empty147cb)
	var ra147f: Dictionary = game._palace_sec_alarm_v147(al147, five147cb)
	expect(ra147e.is_empty() and ra147f.is_empty(), "palace sec alarm counterpart empty or nondict result propagates empty")
	var cc147: Dictionary = {"alarm": 2.0, "lost": 1.0, "threatT": 4, "resp": [{"id": "r1"}]}
	var cl147: Dictionary = {"live": {"castle": cc147, "npcs": []}}
	calls147.clear()
	var rc147: Dictionary = game._palace_sec_calm_v147(cl147, calm147cb)
	expect(bool(rc147.get("applied", false)) and bool(rc147.get("present", false)) and bool(rc147.get("calm_called", false)) and calls147.size() == 1 and String(calls147[0]) == "calm" and int(cc147.get("alarm", -1)) == 0 and (cc147.get("resp", [1]) as Array).is_empty(), "palace sec calm present calls counterpart once clearing resp and alarm")
	calls147.clear()
	var rc147b: Dictionary = game._palace_sec_calm_v147({"live": {}}, calm147cb)
	expect(bool(rc147b.get("applied", false)) and not bool(rc147b.get("present", true)) and not bool(rc147b.get("calm_called", true)) and calls147.is_empty(), "palace sec calm absent calm_called false counterpart not called")
	var scc147: Dictionary = {"alarm": 1.0, "resp": [{"id": "x"}]}
	calls147.clear()
	var ic147a: Dictionary = game._palace_sec_calm_v147({"live": {"castle": scc147, "npcs": []}}, Callable())
	var ic147b: Dictionary = game._palace_sec_calm_v147({"live": {"castle": {"resp": [5]}, "npcs": []}}, calm147cb)
	var ic147c: Dictionary = game._palace_sec_calm_v147({"live": {"castle": scc147, "npcs": [{"alertT": "soon"}]}}, calm147cb)
	expect(ic147a.is_empty() and ic147b.is_empty() and ic147c.is_empty() and calls147.is_empty() and is_equal_approx(float(scc147.get("alarm", -1.0)), 1.0) and (scc147.get("resp", []) as Array).size() == 1, "palace sec calm invalid preamble empty counterpart not called sentinel untouched")
	var stc147: Dictionary = {"x": 10.0, "z": -20.0, "R": 30.0, "warnR": 45.0, "chaseR": 60.0, "alarm": 1.234, "lost": 2.346, "alarms": 3, "resp": [{}, {}]}
	var sg1src147: Dictionary = {"id": "g1", "guard": true, "castleG": true, "x": 10.26, "z": -5.24, "face": 1.234, "post": [1, 2], "gsusp": 0.456, "palCh": "!", "st": "idle", "dead": false, "gm": {"grd": true, "key": "guard_elite", "cur": "Idle"}}
	var sg2src147: Dictionary = {"id": "g2", "guard": true, "palR": true, "x": 20.04, "z": 30.06, "face": 3.14159, "dead": true, "st": "patrol", "palCh": "", "rb": {"rig": 1}}
	var sg3src147: Dictionary = {"id": "g3", "guard": true, "castleG": true, "x": -1.26, "z": 2.26, "face": -0.456, "dead": false}
	var scv147: Dictionary = {"live": {"castle": stc147, "npcs": [sg1src147, sg2src147, sg3src147, {"guard": false, "castleG": true, "x": 0.0, "z": 0.0, "face": 0.0}, {"guard": true, "x": 0.0, "z": 0.0, "face": 0.0}]}}
	var stenv147: Dictionary = game._palace_sec_state_v147(scv147, {"x": 12.0, "z": -16.0}, 0.2, 7)
	var st147: Dictionary = stenv147.get("state", {})
	var sguards147: Array = st147.get("guards", [])
	var sg1_147: Dictionary = sguards147[0] if sguards147.size() == 3 else {}
	var sg2_147: Dictionary = sguards147[1] if sguards147.size() == 3 else {}
	var sg3_147: Dictionary = sguards147[2] if sguards147.size() == 3 else {}
	var sg1post147 = sg1_147.get("post", null)
	expect(bool(stenv147.get("applied", false)) and bool(stenv147.get("present", false)) and int(st147.get("riders", -1)) == 7 and bool(st147.get("alarm", false)) and is_equal_approx(float(st147.get("alarm_t", -1.0)), 1.23) and is_equal_approx(float(st147.get("lost_t", -1.0)), 2.35) and int(st147.get("alarms", -1)) == 3 and int(st147.get("responders", -1)) == 2 and not bool(st147.get("night", true)) and is_equal_approx(float(st147.get("view_r", -1.0)), 22.0) and bool(st147.get("in_zone", false)) and sguards147.size() == 3 and is_equal_approx(float(sg1_147.get("x", 0.0)), 10.3) and is_equal_approx(float(sg1_147.get("z", 0.0)), -5.2) and is_equal_approx(float(sg1_147.get("face", 0.0)), 1.23) and typeof(sg1post147) == TYPE_ARRAY and sg1post147.size() == 2 and is_equal_approx(float(sg1post147[0]), 1.0) and is_equal_approx(float(sg1post147[1]), 2.0) and is_equal_approx(float(sg1_147.get("susp", -1.0)), 0.46) and String(sg1_147.get("mark", "")) == "!" and String(sg1_147.get("st", "")) == "idle" and String(sg1_147.get("model", "")) == "guard_elite" and String(sg1_147.get("clip", "")) == "Idle" and not bool(sg1_147.get("dead", true)) and is_equal_approx(float(sg2_147.get("x", 0.0)), 20.0) and is_equal_approx(float(sg2_147.get("z", 0.0)), 30.1) and is_equal_approx(float(sg2_147.get("face", 0.0)), 3.14) and is_equal_approx(float(sg2_147.get("susp", -1.0)), 0.0) and sg2_147.get("mark", "x") == null and sg2_147.get("post", "x") == null and String(sg2_147.get("st", "")) == "patrol" and String(sg2_147.get("model", "")) == "rig" and sg2_147.get("clip", "x") == null and bool(sg2_147.get("dead", false)) and is_equal_approx(float(sg3_147.get("x", 0.0)), -1.3) and is_equal_approx(float(sg3_147.get("z", 0.0)), 2.3) and is_equal_approx(float(sg3_147.get("face", 0.0)), -0.46) and is_equal_approx(float(sg3_147.get("susp", -1.0)), 0.0) and sg3_147.get("mark", "x") == null and sg3_147.get("st", "x") == null and String(sg3_147.get("model", "")) == "static" and sg3_147.get("clip", "x") == null and not bool(sg3_147.get("dead", true)), "palace sec state day rich guards alarm timers riders and zone exact")
	var ncv147: Dictionary = {"live": {"castle": {"x": 100.0, "z": 100.0, "R": 10.0, "resp": []}, "npcs": [{"guard": true, "castleG": true, "x": 1.0, "z": 2.0, "face": 0.5}]}}
	var nenv147: Dictionary = game._palace_sec_state_v147(ncv147, {"x": 0.0, "z": 0.0}, 0.9, null)
	var nst147: Dictionary = nenv147.get("state", {})
	var nguards147: Array = nst147.get("guards", [])
	var ng1_147: Dictionary = nguards147[0] if nguards147.size() == 1 else {}
	expect(bool(nenv147.get("applied", false)) and bool(nenv147.get("present", false)) and int(nst147.get("riders", -1)) == 0 and not bool(nst147.get("alarm", true)) and is_equal_approx(float(nst147.get("alarm_t", -1.0)), 0.0) and is_equal_approx(float(nst147.get("lost_t", -1.0)), 0.0) and int(nst147.get("alarms", -1)) == 0 and int(nst147.get("responders", -1)) == 0 and bool(nst147.get("night", false)) and is_equal_approx(float(nst147.get("view_r", -1.0)), 12.0) and not bool(nst147.get("in_zone", true)) and nguards147.size() == 1 and is_equal_approx(float(ng1_147.get("susp", -1.0)), 0.0) and ng1_147.get("mark", "x") == null and ng1_147.get("st", "x") == null and ng1_147.get("post", "x") == null and String(ng1_147.get("model", "")) == "static" and ng1_147.get("clip", "x") == null and not bool(ng1_147.get("dead", true)), "palace sec state night minimal defaults riders zero view radius 12 outside zone")
	var vcs147: Dictionary = {"x": 0.0, "z": 0.0, "R": 10.0, "resp": []}
	var vcv147: Dictionary = {"live": {"castle": vcs147, "npcs": []}}
	var vps147: Dictionary = {"x": 1.0, "z": 1.0}
	var sb147a: Dictionary = game._palace_sec_state_v147(vcv147, [], 0.0, 0)
	var sb147b: Dictionary = game._palace_sec_state_v147(vcv147, {"x": 1.0}, 0.0, 0)
	var sb147c: Dictionary = game._palace_sec_state_v147(vcv147, vps147, INF, 0)
	var sb147d: Dictionary = game._palace_sec_state_v147(vcv147, vps147, 0.0, "7")
	var sb147e: Dictionary = game._palace_sec_state_v147(vcv147, vps147, 0.0, -1)
	var sb147f: Dictionary = game._palace_sec_state_v147({"live": {"castle": {"x": 0.0, "z": 0.0, "resp": []}, "npcs": []}}, vps147, 0.0, 0)
	var sb147g: Dictionary = game._palace_sec_state_v147({"live": {"castle": {"x": 0.0, "z": 0.0, "R": 10.0}, "npcs": []}}, vps147, 0.0, 0)
	var sb147h: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147}}, vps147, 0.0, 0)
	var sb147i: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": "a", "z": 0.0, "face": 0.0}]}}, vps147, 0.0, 0)
	var sb147j: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": 0.0, "z": 0.0}]}}, vps147, 0.0, 0)
	var sb147k: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": 0.0, "z": 0.0, "face": 0.0, "gsusp": "hi"}]}}, vps147, 0.0, 0)
	var sb147l: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": 0.0, "z": 0.0, "face": 0.0, "palCh": 7}]}}, vps147, 0.0, 0)
	var sb147m: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": 0.0, "z": 0.0, "face": 0.0, "post": ["a", 1]}]}}, vps147, 0.0, 0)
	var sb147n: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": 0.0, "z": 0.0, "face": 0.0, "gm": {"grd": true, "cur": "Idle"}}]}}, vps147, 0.0, 0)
	var sb147o: Dictionary = game._palace_sec_state_v147({"live": {"castle": vcs147, "npcs": [{"guard": true, "castleG": true, "x": 0.0, "z": 0.0, "face": 0.0, "st": 5}]}}, vps147, 0.0, 0)
	expect(sb147a.is_empty() and sb147b.is_empty() and sb147c.is_empty() and sb147d.is_empty() and sb147e.is_empty() and sb147f.is_empty() and sb147g.is_empty() and sb147h.is_empty() and sb147i.is_empty() and sb147j.is_empty() and sb147k.is_empty() and sb147l.is_empty() and sb147m.is_empty() and sb147n.is_empty() and sb147o.is_empty() and is_equal_approx(float(vps147.get("x", -1.0)), 1.0) and is_equal_approx(float(vcs147.get("R", -1.0)), 10.0), "palace sec state invalid matrix empty inputs untouched")
	var cfg147: Dictionary = game._palace_sec_cfg_v147()
	var cfgd147: Dictionary = cfg147.get("cfg", {})
	expect(bool(cfg147.get("applied", false)) and is_equal_approx(float(cfgd147.get("FOV", -1.0)), cos(deg_to_rad(55.0))) and int(cfgd147.get("RD", -1)) == 22 and int(cfgd147.get("RN", -1)) == 12 and int(cfgd147.get("ALARM_R", -1)) == 38 and int(cfgd147.get("CALM_T", -1)) == 17 and is_equal_approx(float(cfgd147.get("SUSP_T", -1.0)), 1.0), "palace sec cfg exact PAL literals")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var onz147: Dictionary = game._palace_sec_zone_v147(cv147)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(onz147.get("applied", false)) and bool(onz147.get("present", false)), "palace sec run restoration OFF preset_pop 0.7 zone exercise unchanged")
	# Batch 148 (#11 slice 40): source
	# part-001:3532-3551 makeNPC over caller
	# v/L/r/o/catalog records with caller
	# model/root/piv/bub/rigNeutral counterparts.
	# astar onward, THREE/model creation internals
	# and production wiring not migrated, no
	# production caller, no switch lifted.
	var calls148: Array = []
	var rng_seq148: Array = []
	var rng_idx148: Array = [0]
	var rng_cb148 := func():
		var i148: int = int(rng_idx148[0])
		rng_idx148[0] = i148 + 1
		if i148 < rng_seq148.size():
			return rng_seq148[i148]
		return 0.0
	var guard_ret148: Array = [null]
	var shop_ret148: Array = [null]
	var npcglb_ret148: Array = [null]
	var rig_ret148: Array = [null]
	var char_ret148: Array = [null]
	var neutral_ret148: Array = [{"ok": true}]
	var bub_ret148: Array = [{"id": "bub148"}]
	var guard_cb148 := func(ox148):
		calls148.append("guard")
		return guard_ret148[0]
	var shop_cb148 := func(sx148):
		calls148.append("shop")
		return shop_ret148[0]
	var npcglb_cb148 := func(kx148):
		calls148.append("npcglb:" + String(kx148))
		return npcglb_ret148[0]
	var rig_cb148 := func(kx148b):
		calls148.append("rig:" + String(kx148b))
		return rig_ret148[0]
	var char_cb148 := func(kx148c):
		calls148.append("char:" + String(kx148c))
		return char_ret148[0]
	var neutral_cb148 := func(nx148):
		var nn148: String = "?"
		if typeof(nx148) == TYPE_DICTIONARY:
			nn148 = String((nx148 as Dictionary).get("name", "?"))
		calls148.append("neutral:" + nn148)
		return neutral_ret148[0]
	var root_cb148 := func():
		calls148.append("root")
		return {"id": "root148"}
	var piv_cb148 := func(ix148):
		calls148.append("piv:" + String(ix148))
		return {"id": "piv148", "inst": ix148}
	var bub_cb148 := func(ax148):
		calls148.append("bub:" + String(ax148))
		return bub_ret148[0]
	var fresh_l148 := func():
		return {"npcs": [], "g": [], "gatePos": [[10.0, 20.0], [30.0, 40.0]], "gateFace": [0.1, 0.2, 0.3], "ga": 0.7, "wood": [[111.0, 112.0], [113.0, 114.0]], "work": [[121.0, 122.0], [123.0, 124.0]]}
	var fresh_cat148 := func():
		return {"shops": {"smith": {"job": "حدّاد"}}, "female_names": ["fem0", "fem1", "fem2"], "male_names": ["male0", "male1", "male2"], "village_jobs": ["فلاح", "حطّاب", "نجّار"]}
	var fresh_o148 := func():
		return {"house": {"door": [1.0, 2.0]}}
	var v148: Dictionary = {"x": 100.0, "z": 200.0}
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.25, 0.0, 0.34, 0.99, 0.5, 0.5, 0.5, 0.25, 0.1, 0.2, 0.75, 0.125, 0.4])
	rng_idx148[0] = 0
	calls148.clear()
	guard_ret148[0] = null
	shop_ret148[0] = null
	npcglb_ret148[0] = null
	rig_ret148[0] = {"inst": "rinst1", "mat": "rmat1", "bones": {"hip": 1}, "hipY": 0.5}
	char_ret148[0] = null
	neutral_ret148[0] = {"ok": true}
	bub_ret148[0] = {"id": "bub148"}
	var lv1_148: Dictionary = fresh_l148.call()
	var glob1_148: Array = []
	var r1_148: Dictionary = game._make_npc_v148(v148, lv1_148, rng_cb148, fresh_o148.call(), glob1_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n1_148: Dictionary = r1_148.get("npc", {})
	var w1_148: Array = n1_148.get("work", [])
	var bub1_148: Dictionary = n1_148.get("bub", {})
	expect(bool(r1_148.get("applied", false)) and String(r1_148.get("kind", "")) == "male" and String(n1_148.get("name", "")) == "male1" and String(n1_148.get("job", "")) == "فلاح" and is_equal_approx(float(w1_148[0]), 123.0) and is_equal_approx(float(w1_148[1]), 124.0) and int(n1_148.get("si", -1)) == 1 and is_equal_approx(float((n1_148.get("off", []) as Array)[0]), cos(0.25 * 6.283) * 3.5) and is_equal_approx(float(n1_148.get("face", -1.0)), 3.14) and is_equal_approx(float(n1_148.get("stT", -1.0)), 1.0) and is_equal_approx(float(n1_148.get("chatCd", -1.0)), 2.0) and is_equal_approx(float(n1_148.get("at", -1.0)), 2.0) and is_equal_approx(float(n1_148.get("chkT", -1.0)), 1.0) and int(n1_148.get("sd", 0)) == 1 and int(n1_148.get("hp", -1)) == 50 and is_equal_approx(float(n1_148.get("x", -1.0)), 1.0) and is_equal_approx(float(n1_148.get("z", -1.0)), 2.0) and String(r1_148.get("model_source", "")) == "rig" and bool(r1_148.get("rig_used", false)) and (bub1_148.get("scale", []) == [0.62, 0.62, 1.0]) and is_equal_approx(float(bub1_148.get("position_y", -1.0)), 2.1) and bool(bub1_148.get("visible", true)) == false and glob1_148.size() == 1 and (lv1_148.get("npcs", []) as Array).size() == 1 and (lv1_148.get("g", []) as Array).size() == 1 and n1_148.has("_o42") and calls148.find("root") >= 0 and calls148.find("root") < calls148.find("piv:rinst1") and calls148.find("piv:rinst1") < calls148.find("bub:chat") and calls148.find("bub:chat") < calls148.find("neutral:male1") and calls148.count("neutral:male1") == 1 and calls148.find("char:male") == -1, "make npc civilian male rig path exact record order pushes")
	rng_seq148.clear()
	rng_seq148.append_array([0.39, 0.0, 0.5, 0.99, 0.0, 0.99, 0.25, 0.25, 0.5, 0.25, 0.25, 0.25, 0.25, 0.5])
	rng_idx148[0] = 0
	calls148.clear()
	npcglb_ret148[0] = {"inst": "gminst2", "mat": "gmmat2"}
	rig_ret148[0] = null
	char_ret148[0] = null
	var lv2_148: Dictionary = fresh_l148.call()
	var glob2_148: Array = []
	var r2_148: Dictionary = game._make_npc_v148(v148, lv2_148, rng_cb148, fresh_o148.call(), glob2_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n2_148: Dictionary = r2_148.get("npc", {})
	var w2_148: Array = n2_148.get("work", [])
	var off2_148: Array = n2_148.get("off", [])
	expect(bool(r2_148.get("applied", false)) and String(r2_148.get("kind", "")) == "female" and String(n2_148.get("name", "")) == "fem2" and String(n2_148.get("job", "")) == "حطّاب" and is_equal_approx(float(w2_148[0]), 111.0) and is_equal_approx(float(w2_148[1]), 112.0) and int(n2_148.get("si", -1)) == 2 and is_equal_approx(float(off2_148[0]), 3.5) and is_equal_approx(float(off2_148[1]), 0.0) and int(n2_148.get("sd", 0)) == -1 and int(n2_148.get("hp", -1)) == 50 and String(r2_148.get("model_source", "")) == "gm" and calls148.find("rig:female") == -1 and calls148.find("neutral:fem2") == -1, "make npc female woodcutter gm path sd boundary")
	rng_seq148.clear()
	rng_seq148.append_array([0.5, 0.0, 0.34, 0.5, 0.75, 0.5, 0.5, 0.5, 0.5, 0.5, 0.49])
	rng_idx148[0] = 0
	calls148.clear()
	guard_ret148[0] = {"inst": "ginst3", "mat": "gmat3"}
	npcglb_ret148[0] = {"inst": "bad3", "mat": "bad3"}
	var lv3_148: Dictionary = fresh_l148.call()
	var glob3_148: Array = []
	var o3_148: Dictionary = {"guard": true, "gate": true, "slot": 5, "house": {"door": [1.0, 2.0]}}
	var r3_148: Dictionary = game._make_npc_v148(v148, lv3_148, rng_cb148, o3_148, glob3_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n3_148: Dictionary = r3_148.get("npc", {})
	var w3_148: Array = n3_148.get("work", [])
	var bub3_148: Dictionary = n3_148.get("bub", {})
	expect(bool(r3_148.get("applied", false)) and String(r3_148.get("kind", "")) == "guard" and String(n3_148.get("name", "")) == "male0" and String(n3_148.get("job", "")) == "حارس" and int(n3_148.get("si", -1)) == 1 and is_equal_approx(float(n3_148.get("face", -1.0)), 0.75 * 6.28) and int(n3_148.get("sd", 0)) == 1 and is_equal_approx(float(n3_148.get("x", -1.0)), 30.0) and is_equal_approx(float(n3_148.get("z", -1.0)), 40.0) and is_equal_approx(float(n3_148.get("gface", -1.0)), 0.3) and int(n3_148.get("shift", -1)) == 1 and int(n3_148.get("hp", -1)) == 175 and is_equal_approx(float(bub3_148.get("position_y", -1.0)), 2.25) and is_equal_approx(float(w3_148[0]), 100.0) and is_equal_approx(float(w3_148[1]), 200.0) and String(r3_148.get("gm_via", "")) == "guard" and calls148.find("npcglb:guard") == -1 and calls148.find("rig:guard") == -1 and calls148.find("char:guard") == -1, "make npc guard gate gm path gatepos gateface")
	rng_seq148.clear()
	rng_seq148.append_array([0.5, 0.34, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.9])
	rng_idx148[0] = 0
	calls148.clear()
	guard_ret148[0] = null
	shop_ret148[0] = {"inst": "sinst4", "mat": "smat4"}
	npcglb_ret148[0] = {"inst": "bad4", "mat": "bad4"}
	var lv4_148: Dictionary = fresh_l148.call()
	var glob4_148: Array = []
	var o4_148: Dictionary = {"house": {"door": [1.0, 2.0]}, "shop": {"type": "smith", "keeper": [7.0, 8.0]}}
	var r4_148: Dictionary = game._make_npc_v148(v148, lv4_148, rng_cb148, o4_148, glob4_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n4_148: Dictionary = r4_148.get("npc", {})
	var w4_148: Array = n4_148.get("work", [])
	expect(bool(r4_148.get("applied", false)) and String(r4_148.get("kind", "")) == "male" and String(n4_148.get("job", "")) == "حدّاد" and int(n4_148.get("hp", -1)) == 70 and is_equal_approx(float(n4_148.get("x", -1.0)), 7.0) and is_equal_approx(float(n4_148.get("z", -1.0)), 8.0) and is_equal_approx(float(w4_148[0]), 121.0) and is_equal_approx(float(w4_148[1]), 122.0) and String(r4_148.get("gm_via", "")) == "shop20" and String(r4_148.get("model_source", "")) == "gm" and calls148.find("npcglb:male") == -1 and bool(r4_148.get("has_shop", false)), "make npc shop20 keeper path hp70 keeper start")
	rng_seq148.clear()
	rng_seq148.append_array([0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	shop_ret148[0] = {"inst": "bad5", "mat": "bad5"}
	npcglb_ret148[0] = {"inst": "nginst5", "mat": "ngmat5"}
	var lv5_148: Dictionary = fresh_l148.call()
	var glob5_148: Array = []
	var o5_148: Dictionary = {"house": {"door": [1.0, 2.0]}, "shop": {"type": "smith", "keeper": [7.0, 8.0]}}
	var r5_148: Dictionary = game._make_npc_v148(v148, lv5_148, rng_cb148, o5_148, glob5_148, fresh_cat148.call(), guard_cb148, Callable(), false, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n5_148: Dictionary = r5_148.get("npc", {})
	expect(bool(r5_148.get("applied", false)) and String(r5_148.get("gm_via", "")) == "npc_glb" and String(n5_148.get("job", "")) == "حدّاد" and String(n5_148.get("mat", "")) == "ngmat5" and calls148.find("shop") == -1, "make npc shop npcglb fallback without shop20")
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	npcglb_ret148[0] = null
	rig_ret148[0] = null
	char_ret148[0] = {"inst": "cinst6", "mat": "cmat6"}
	var lv6_148: Dictionary = fresh_l148.call()
	var glob6_148: Array = []
	var r6_148: Dictionary = game._make_npc_v148(v148, lv6_148, rng_cb148, fresh_o148.call(), glob6_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n6_148: Dictionary = r6_148.get("npc", {})
	expect(bool(r6_148.get("applied", false)) and String(r6_148.get("model_source", "")) == "char" and bool(r6_148.get("rig_used", true)) == false and n6_148.get("rb", "x") == null and is_equal_approx(float(n6_148.get("hipY", -1.0)), 0.0) and String(n6_148.get("mat", "")) == "cmat6" and n6_148.get("gm", "x") == null, "make npc char fallback rb null hipY zero")
	rng_seq148.clear()
	rng_seq148.append_array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	guard_ret148[0] = {"inst": "ginst7", "mat": "gmat7"}
	var lv7_148: Dictionary = {"npcs": [], "g": [], "ga": 0.7, "wood": [[111.0, 112.0]], "work": [[121.0, 122.0]]}
	var glob7_148: Array = []
	var o7_148: Dictionary = {"guard": true, "slot": 4, "house": {"door": [1.0, 2.0]}}
	var r7_148: Dictionary = game._make_npc_v148(v148, lv7_148, rng_cb148, o7_148, glob7_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n7_148: Dictionary = r7_148.get("npc", {})
	expect(bool(r7_148.get("applied", false)) and is_equal_approx(float(n7_148.get("gface", -99.0)), atan2(-cos(0.7), -sin(0.7))) and is_equal_approx(float(n7_148.get("x", -1.0)), 1.0) and is_equal_approx(float(n7_148.get("z", -1.0)), 2.0) and int(n7_148.get("shift", -1)) == 0, "make npc guard nongate atan2 gface door start")
	var ok148: bool = true
	guard_ret148[0] = null
	shop_ret148[0] = {"inst": "s8", "mat": "s8"}
	npcglb_ret148[0] = {"inst": "n8", "mat": "n8"}
	rig_ret148[0] = {"inst": "r8", "mat": "r8", "bones": {}, "hipY": 0.0}
	char_ret148[0] = {"inst": "c8", "mat": "c8"}
	neutral_ret148[0] = {"ok": true}
	bub_ret148[0] = {"id": "bub148"}
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var lv8_148: Dictionary = fresh_l148.call()
	var glob8_148: Array = ["sentGlo"]
	lv8_148["npcs"] = ["sentL"]
	lv8_148["g"] = ["sentG"]
	calls148.clear()
	rng_idx148[0] = 0
	var r8_148: Dictionary = game._make_npc_v148({"x": 100.0}, lv8_148, rng_cb148, fresh_o148.call(), glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1 and (lv8_148.get("npcs", []) as Array).size() == 1 and (lv8_148.get("g", []) as Array).size() == 1
	lv8_148 = fresh_l148.call()
	lv8_148["npcs"] = "x"
	lv8_148["g"] = ["sentG"]
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, fresh_o148.call(), glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	lv8_148 = fresh_l148.call()
	lv8_148.erase("g")
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, fresh_o148.call(), glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	lv8_148 = fresh_l148.call()
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"guard": "yes", "house": {"door": [1.0, 2.0]}}, glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"house": {}}, glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"house": {"door": [1.0, 2.0]}, "shop": {"type": "smith", "keeper": [7.0, "x"]}}, glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"slot": -1, "house": {"door": [1.0, 2.0]}}, glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"slot": "x", "house": {"door": [1.0, 2.0]}}, glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	var cat8_148: Dictionary = fresh_cat148.call()
	cat8_148["male_names"] = []
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, fresh_o148.call(), glob8_148, cat8_148, guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	var cat8b_148: Dictionary = fresh_cat148.call()
	cat8b_148["shops"] = {}
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"house": {"door": [1.0, 2.0]}, "shop": {"type": "smith", "keeper": [7.0, 8.0]}}, glob8_148, cat8b_148, guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, Callable(), fresh_o148.call(), glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, fresh_o148.call(), glob8_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, Callable(), char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	calls148.clear()
	rng_idx148[0] = 0
	r8_148 = game._make_npc_v148(v148, lv8_148, rng_cb148, {"house": {"door": [1.0, 2.0]}, "shop": {"type": "smith", "keeper": [7.0, 8.0]}}, glob8_148, fresh_cat148.call(), guard_cb148, Callable(), true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok148 = ok148 and r8_148.is_empty() and int(rng_idx148[0]) == 0 and calls148.is_empty() and glob8_148.size() == 1
	expect(ok148, "make npc invalid matrix empty no draws no calls untouched")
	var ok9_148: bool = true
	rng_seq148.clear()
	rng_seq148.append_array([1.0, 0.0, 0.0])
	var lv9_148: Dictionary = fresh_l148.call()
	var glob9_148: Array = []
	calls148.clear()
	rng_idx148[0] = 0
	var r9_148: Dictionary = game._make_npc_v148(v148, lv9_148, rng_cb148, fresh_o148.call(), glob9_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok9_148 = ok9_148 and r9_148.is_empty() and calls148.is_empty() and glob9_148.is_empty() and (lv9_148.get("g", []) as Array).is_empty()
	rng_seq148.clear()
	rng_seq148.append_array([-0.1, 0.0])
	calls148.clear()
	rng_idx148[0] = 0
	r9_148 = game._make_npc_v148(v148, lv9_148, rng_cb148, fresh_o148.call(), glob9_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok9_148 = ok9_148 and r9_148.is_empty() and calls148.is_empty() and glob9_148.is_empty()
	rng_seq148.clear()
	rng_seq148.append_array(["x", 0.0])
	calls148.clear()
	rng_idx148[0] = 0
	r9_148 = game._make_npc_v148(v148, lv9_148, rng_cb148, fresh_o148.call(), glob9_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok9_148 = ok9_148 and r9_148.is_empty() and calls148.is_empty() and glob9_148.is_empty()
	expect(ok9_148, "make npc invalid first draws empty no counterpart calls")
	var ok10_148: bool = true
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	npcglb_ret148[0] = {"inst": "n10", "mat": "n10"}
	bub_ret148[0] = 5
	var lv10_148: Dictionary = fresh_l148.call()
	var glob10_148: Array = []
	rng_idx148[0] = 0
	calls148.clear()
	var r10_148: Dictionary = game._make_npc_v148(v148, lv10_148, rng_cb148, fresh_o148.call(), glob10_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok10_148 = ok10_148 and r10_148.is_empty() and glob10_148.is_empty() and (lv10_148.get("npcs", []) as Array).is_empty()
	bub_ret148[0] = {"id": "bub148"}
	npcglb_ret148[0] = null
	rig_ret148[0] = null
	char_ret148[0] = null
	lv10_148 = fresh_l148.call()
	rng_idx148[0] = 0
	calls148.clear()
	r10_148 = game._make_npc_v148(v148, lv10_148, rng_cb148, fresh_o148.call(), glob10_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok10_148 = ok10_148 and r10_148.is_empty() and glob10_148.is_empty() and (lv10_148.get("npcs", []) as Array).is_empty()
	char_ret148[0] = {"inst": "c10", "mat": "c10"}
	rig_ret148[0] = {"inst": "r10", "mat": "r10", "bones": {}, "hipY": 0.0}
	neutral_ret148[0] = {}
	lv10_148 = fresh_l148.call()
	rng_idx148[0] = 0
	calls148.clear()
	r10_148 = game._make_npc_v148(v148, lv10_148, rng_cb148, fresh_o148.call(), glob10_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	ok10_148 = ok10_148 and r10_148.is_empty() and glob10_148.is_empty() and (lv10_148.get("npcs", []) as Array).is_empty()
	neutral_ret148[0] = {"ok": true}
	expect(ok10_148, "make npc bad counterpart results empty no pushes")
	rng_seq148.clear()
	rng_seq148.append_array([0.4, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	npcglb_ret148[0] = {"inst": "n11", "mat": "n11"}
	var lv11_148: Dictionary = fresh_l148.call()
	var glob11_148: Array = []
	var r11_148: Dictionary = game._make_npc_v148(v148, lv11_148, rng_cb148, fresh_o148.call(), glob11_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n11_148: Dictionary = r11_148.get("npc", {})
	expect(bool(r11_148.get("applied", false)) and String(r11_148.get("kind", "")) == "male" and String(n11_148.get("name", "")) == "male0" and bool(r11_148.get("fem", true)) == false, "make npc fem boundary 0.4 male")
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.99, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	var lv12_148: Dictionary = fresh_l148.call()
	var glob12_148: Array = []
	var r12_148: Dictionary = game._make_npc_v148(v148, lv12_148, rng_cb148, fresh_o148.call(), glob12_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n12_148: Dictionary = r12_148.get("npc", {})
	var w12_148: Array = n12_148.get("work", [])
	expect(bool(r12_148.get("applied", false)) and String(n12_148.get("job", "")) == "نجّار" and is_equal_approx(float(w12_148[0]), 111.0) and is_equal_approx(float(w12_148[1]), 112.0), "make npc carpenter job wood work")
	rng_seq148.clear()
	rng_seq148.append_array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	shop_ret148[0] = {"inst": "s13", "mat": "s13"}
	var cat13_148: Dictionary = fresh_cat148.call()
	cat13_148["shops"] = {"smith": {"job": "صيّاد"}}
	var lv13_148: Dictionary = fresh_l148.call()
	var glob13_148: Array = []
	var o13_148: Dictionary = {"house": {"door": [1.0, 2.0]}, "shop": {"type": "smith", "keeper": [7.0, 8.0]}}
	var r13_148: Dictionary = game._make_npc_v148(v148, lv13_148, rng_cb148, o13_148, glob13_148, cat13_148, guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n13_148: Dictionary = r13_148.get("npc", {})
	var w13_148: Array = n13_148.get("work", [])
	expect(bool(r13_148.get("applied", false)) and String(n13_148.get("job", "")) == "صيّاد" and is_equal_approx(float(w13_148[0]), 111.0) and is_equal_approx(float(w13_148[1]), 112.0) and String(r13_148.get("gm_via", "")) == "shop20", "make npc hunter shop job wood work")
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	npcglb_ret148[0] = {"inst": "n14", "mat": "n14"}
	var lv14_148: Dictionary = fresh_l148.call()
	var glob14_148: Array = []
	var r14a_148: Dictionary = game._make_npc_v148(v148, lv14_148, rng_cb148, fresh_o148.call(), glob14_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	rng_seq148.clear()
	rng_seq148.append_array([0.39, 0.0, 0.0, 0.99, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	var r14b_148: Dictionary = game._make_npc_v148(v148, lv14_148, rng_cb148, fresh_o148.call(), glob14_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var na14_148: Dictionary = r14a_148.get("npc", {})
	var nb14_148: Dictionary = r14b_148.get("npc", {})
	expect(bool(r14a_148.get("applied", false)) and bool(r14b_148.get("applied", false)) and glob14_148.size() == 2 and (lv14_148.get("npcs", []) as Array).size() == 2 and (lv14_148.get("g", []) as Array).size() == 2 and String(na14_148.get("name", "")) == "male0" and String(nb14_148.get("name", "")) == "fem2" and (glob14_148[0] as Dictionary).get("name", "") == "male0" and (glob14_148[1] as Dictionary).get("name", "") == "fem2", "make npc successive appends order preserved")
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.0, 0.34, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	calls148.clear()
	npcglb_ret148[0] = null
	rig_ret148[0] = {"bones": {"hip": 1}, "hipY": 0.87, "inst": "rinst15", "mat": "rmat15"}
	var lv15_148: Dictionary = fresh_l148.call()
	var glob15_148: Array = []
	var r15_148: Dictionary = game._make_npc_v148(v148, lv15_148, rng_cb148, fresh_o148.call(), glob15_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	var n15_148: Dictionary = r15_148.get("npc", {})
	expect(bool(r15_148.get("applied", false)) and (n15_148.get("rb", null) == {"hip": 1}) and is_equal_approx(float(n15_148.get("hipY", -1.0)), 0.87) and String(n15_148.get("mat", "")) == "rmat15" and calls148.has("neutral:" + String(n15_148.get("name", ""))), "make npc rig bones hipY neutral received")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	rng_seq148.clear()
	rng_seq148.append_array([0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	rng_idx148[0] = 0
	npcglb_ret148[0] = {"inst": "n16", "mat": "n16"}
	var lv16_148: Dictionary = fresh_l148.call()
	var glob16_148: Array = []
	var on148: Dictionary = game._make_npc_v148(v148, lv16_148, rng_cb148, fresh_o148.call(), glob16_148, fresh_cat148.call(), guard_cb148, shop_cb148, true, npcglb_cb148, rig_cb148, char_cb148, neutral_cb148, root_cb148, piv_cb148, bub_cb148)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(on148.get("applied", false)), "make npc run restoration OFF preset_pop 0.7 exercise unchanged")

	# Batch 23 (#11 slice 6): gated lowAuto on load. Switch default OFF;
	# ON runs the batch-3 decision once with collected/entered signals
	# (source part-000.txt:187-199) and saves markers. Headless entered
	# signals only; the collector GPU string is "" (no proven
	# Godot/Android counterpart for the WebGL UNMASKED_RENDERER string),
	# on-device behaviour is not tested. Prior state restored after.
	game.lowauto_auto_enabled = false
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var r_off: Dictionary = game._run_lowauto_once(true, false, 2.0, "Mali-G52", TMP_LOW)
	expect(String(r_off.get("reason", "")) == "off" and String(r_off.get("apply_preset", "x")) == "" and game.quality_preset == "medium" and is_equal_approx(game.preset_pr, 1.5) and game.lowauto_vlow_seen == false and game.lowauto_seen == false, "lowauto OFF ignores entered weak signals and changes no preset or markers")
	game.lowauto_auto_enabled = true
	var r_unavail: Dictionary = game._run_lowauto_once(true, false, -1.0, "", TMP_LOW)
	expect(String(r_unavail.get("reason", "")) == "signals_unavailable" and game.quality_preset == "medium" and game.lowauto_vlow_seen == false and game.lowauto_seen == false, "lowauto ON with unavailable signals is a no-op and burns no marker")
	var r_mem: Dictionary = game._run_lowauto_once(true, false, 2.0, "", TMP_LOW)
	expect(String(r_mem.get("apply_preset", "")) == "vlow" and game.quality_preset == "vlow" and is_equal_approx(game.preset_pr, 0.55) and game.preset_view == 3 and game.preset_shadow == 0 and is_equal_approx(game.preset_veg, 0.0) and game.lowauto_vlow_seen == true and game.lowauto_seen == true, "lowauto ON weak entered memory drops medium to vlow values and sets both markers")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	expect(game._load_progress(TMP_LOW), "load_progress of lowauto-once save succeeds")
	expect(game.quality_preset == "vlow" and game.lowauto_vlow_seen == true and game.lowauto_seen == true, "lowauto once save persisted vlow preset and both markers")
	var r_second: Dictionary = game._run_lowauto_once(true, false, 2.0, "", TMP_LOW)
	expect(String(r_second.get("apply_preset", "x")) == "" and r_second.get("set_vlow_marker", true) == false and r_second.get("set_low_marker", true) == false and game.quality_preset == "vlow", "lowauto ON second run respects saved markers and applies nothing")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var r_gpu: Dictionary = game._run_lowauto_once(true, false, 16.0, "Adreno 530", TMP_LOW)
	expect(String(r_gpu.get("apply_preset", "")) == "vlow" and game.quality_preset == "vlow", "lowauto ON entered weak GPU alone drops medium to vlow (entered-signal headless proof)")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var r_notweak: Dictionary = game._run_lowauto_once(true, false, 8.0, "Adreno 730", TMP_LOW)
	expect(String(r_notweak.get("apply_preset", "x")) == "" and game.quality_preset == "medium" and game.lowauto_vlow_seen == true and game.lowauto_seen == true, "lowauto ON non-weak entered signals apply nothing and set both markers once")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var r_opt: Dictionary = game._run_lowauto_once(true, true, 2.0, "", TMP_LOW)
	expect(String(r_opt.get("apply_preset", "x")) == "" and game.quality_preset == "medium" and game.lowauto_vlow_seen == false and game.lowauto_seen == true, "lowauto ON opt-out applies nothing, skips vlow marker, sets low marker")
	expect(game._lowauto_optout_from_user_args(["lowauto=0"]) == true and game._lowauto_optout_from_user_args(["--lowauto=0"]) == true and game._lowauto_optout_from_user_args(["lowauto=1"]) == false and game._lowauto_optout_from_user_args([]) == false, "lowauto opt-out parses user arg lowauto=0 forms only")
	game.quality_preset = "low"
	game.lowauto_vlow_seen = true
	game.lowauto_seen = true
	game.preset_pr = 9.9
	game.preset_view = 99
	var r_refresh: Dictionary = game._run_lowauto_once(true, false, 8.0, "", TMP_LOW)
	expect(r_refresh.get("refresh_preset", false) == true and String(r_refresh.get("apply_preset", "x")) == "" and is_equal_approx(game.preset_pr, 0.75) and game.preset_view == 4, "lowauto ON refresh restores low preset values (source :185)")
	var signals23: Dictionary = game._collect_lowauto_device_signals()
	expect(signals23.has("memory_gb") and signals23.has("gpu_renderer") and typeof(signals23.get("memory_gb")) == TYPE_FLOAT and float(signals23.get("memory_gb", -1.0)) > 0.0 and String(signals23.get("gpu_renderer", "x")) == "", "lowauto collector returns headless physical memory GB float and empty GPU string")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var r_load: Dictionary = game._lowauto_on_load_once(TMP_LOW)
	var load_mem: float = float(signals23.get("memory_gb", -1.0))
	expect(game.lowauto_vlow_seen == true and game.lowauto_seen == true and ((load_mem <= 4.0 and game.quality_preset == "vlow") or (load_mem > 4.0 and game.quality_preset == "medium")), "lowauto on-load ON applies the collected-signal decision exactly once")
	game.lowauto_auto_enabled = false
	var r_load_off: Dictionary = game._lowauto_on_load_once(TMP_LOW)
	expect(String(r_load_off.get("reason", "")) == "off", "lowauto on-load OFF returns reason off without deciding")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false

	# Batch 24 (#11 slice 7): gated production quality-tier wiring.
	# Switch default OFF and never read from the save; ON applies the
	# entered tier once through _apply_quality_tier (source
	# part-000.txt:203-213) and saves on transition (:212). The browser
	# autoTier signals (index.html:1149-1158) have no proven Godot
	# counterpart here, so entered-tier only; no device claim. Prior
	# state is reset explicitly at the end of this section.
	game.quality_tier_auto_enabled = false
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.show_fps = false
	game.settings_auto = false
	game.quality_tier_applied = "mobile"
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	var t_off: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t_off.get("applied", true) == false and String(t_off.get("reason", "")) == "off" and game.quality_preset == "low" and is_equal_approx(game.preset_pr, 0.75) and game.quality_tier_applied == "mobile" and game.quality_prev.is_empty(), "tier OFF ignores entered high and changes no preset values, tier or snapshot")
	game.quality_tier_auto_enabled = true
	var t_bad: Dictionary = game._run_quality_tier_once("bogus", TMP_TIER)
	expect(t_bad.get("applied", true) == false and String(t_bad.get("reason", "")) == "tier_unavailable" and game.quality_preset == "low" and game.quality_tier_applied == "mobile", "tier ON invalid entered tier is unavailable and changes nothing")
	var t_high: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t_high.get("applied", false) == true and String(t_high.get("reason", "")) == "applied" and game.quality_preset == "high" and is_equal_approx(game.preset_pr, 2.0) and game.preset_view == 9 and game.preset_shadow == 2048 and game.quality_tier_applied == "high", "tier ON entered high snapshots and applies PRESETS.high values, records tier")
	expect(game.quality_prev_has_snapshot == true and String(game.quality_prev.get("preset", "")) == "low" and game.quality_prev.get("fps", true) == false and game.quality_prev.get("auto", true) == false, "tier ON high stores present snapshot of low settings")
	var t_same: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t_same.get("applied", true) == false and String(t_same.get("reason", "")) == "same_tier" and String(game.quality_prev.get("preset", "")) == "low", "tier ON same tier returns early without overwriting snapshot (source :205)")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.show_fps = true
	game.settings_auto = true
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	expect(game._load_progress(TMP_TIER), "load_progress of tier-once save succeeds")
	expect(game.quality_preset == "high" and game.quality_tier_applied == "high" and game.quality_prev_has_snapshot == true and String(game.quality_prev.get("preset", "")) == "low", "tier ON save persisted high preset, recorded tier and snapshot")
	var t_leave: Dictionary = game._run_quality_tier_once("mobile", TMP_TIER)
	expect(t_leave.get("applied", false) == true and game.quality_preset == "low" and is_equal_approx(game.preset_pr, 0.75) and game.preset_shadow == 0 and game.quality_tier_applied == "mobile", "tier ON leaving high restores snapshot values and records mobile")
	expect(game.show_fps == false and game.settings_auto == false, "tier ON leaving high restores snapshot fps/auto")
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game.quality_preset = "high"
	game._apply_preset_values("high")
	game.quality_tier_applied = "high"
	var t_absent: Dictionary = game._run_quality_tier_once("mobile", TMP_TIER)
	expect(t_absent.get("applied", false) == true and game.quality_preset == "medium" and is_equal_approx(game.preset_pr, 1.5) and game.preset_view == 6, "tier ON leaving high with absent snapshot falls back to PRESETS.medium (batch-12 semantics)")
	game.quality_prev = {}
	game.quality_prev_has_snapshot = true
	game.quality_preset = "high"
	game._apply_preset_values("high")
	game.quality_tier_applied = "high"
	var t_present_empty: Dictionary = game._run_quality_tier_once("mobile", TMP_TIER)
	expect(t_present_empty.get("applied", false) == true and game.quality_preset == "high" and is_equal_approx(game.preset_pr, 2.0) and game.quality_tier_applied == "mobile", "tier ON leaving high with present-but-empty snapshot keeps current values (batch-12 semantics)")
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game.quality_tier_applied = ""
	var t_first_mobile: Dictionary = game._run_quality_tier_once("mobile", TMP_TIER)
	expect(t_first_mobile.get("applied", false) == true and game.quality_tier_applied == "mobile" and game.quality_preset == "low" and is_equal_approx(game.preset_pr, 0.75), "tier ON first mobile from null sentinel records tier without changing settings")
	expect(game._quality_tier_from_user_args(["quality_tier=high"]) == "high" and game._quality_tier_from_user_args(["--quality_tier=mobile"]) == "mobile" and game._quality_tier_from_user_args(["quality_tier=bogus"]) == "" and game._quality_tier_from_user_args([]) == "", "tier entered parser accepts only quality_tier=high/mobile forms (Godot spelling of source urlQ)")
	game.quality_tier_auto_enabled = false
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	var t_load_off: Dictionary = game._quality_tier_on_load_once(TMP_TIER)
	expect(t_load_off.get("applied", true) == false and String(t_load_off.get("reason", "")) == "off" and game.quality_preset == "medium" and game.quality_tier_applied == "", "tier on-load OFF returns reason off and changes nothing")
	game.quality_tier_auto_enabled = true
	var t_load_unavail: Dictionary = game._quality_tier_on_load_once(TMP_TIER)
	expect(t_load_unavail.get("applied", true) == false and String(t_load_unavail.get("reason", "")) == "tier_unavailable" and game.quality_preset == "medium" and game.quality_tier_applied == "", "tier on-load ON with no entered tier is unavailable no-op (no invented auto signal)")
	game.quality_tier_auto_enabled = false
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false

	# Batch 59 (#11 production wiring): the gated lowAuto and quality-tier
	# production entries now invoke the batch-9 render applicator on the
	# same transition that changes preset values (still behind the
	# separate default-OFF renderer_preset_apply_enabled, never on load
	# alone). Headless entered-tier/entered-signal proof through the
	# production entries only; no Galaxy A14 measurement is claimed.
	expect(game.renderer_preset_apply_enabled == false and game.lowauto_auto_enabled == false and game.quality_tier_auto_enabled == false, "batch59 production wiring: all three #11 switches default/restored OFF before section")
	var base_scale59: float = vp9.scaling_3d_scale
	var base_fog59: bool = env9.fog_enabled
	var base_fog_begin59: float = env9.fog_depth_begin
	var base_fog_end59: float = env9.fog_depth_end
	var base_shadow59: bool = game.sun_light_node.shadow_enabled
	var ps_size59: int = int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"))
	var ps_mobile59: int = int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size.mobile"))
	# Tier chain with renderer applicator OFF: values change, render untouched.
	game.quality_tier_auto_enabled = true
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.quality_tier_applied = "mobile"
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	var t59_off: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t59_off.get("applied", false) == true and game.quality_preset == "high" and is_equal_approx(vp9.scaling_3d_scale, base_scale59) and env9.fog_enabled == base_fog59 and is_equal_approx(env9.fog_depth_end, base_fog_end59) and game.sun_light_node.shadow_enabled == base_shadow59, "batch59 tier entry with renderer OFF changes preset values but leaves render scaling/fog/shadow untouched")
	# Tier chain with renderer applicator ON: same entry now applies render.
	game.renderer_preset_apply_enabled = true
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.quality_tier_applied = "mobile"
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	var t59_on: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t59_on.get("applied", false) == true and is_equal_approx(vp9.scaling_3d_scale, 2.0) and env9.fog_enabled and is_equal_approx(env9.fog_depth_end, 1094.4) and game.sun_light_node.shadow_enabled == true, "batch59 tier entry with renderer ON applies high pr2.0/view9 fog/shadow to render nodes")
	game.renderer_preset_apply_enabled = false
	game.quality_tier_auto_enabled = false
	# LowAuto chain with renderer OFF, then ON.
	game.lowauto_auto_enabled = true
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	var base_scale59b: float = vp9.scaling_3d_scale
	var base_fog_end59b: float = env9.fog_depth_end
	var r59_off: Dictionary = game._run_lowauto_once(true, false, 2.0, "", TMP_LOW)
	expect(String(r59_off.get("apply_preset", "")) == "vlow" and is_equal_approx(vp9.scaling_3d_scale, base_scale59b) and is_equal_approx(env9.fog_depth_end, base_fog_end59b), "batch59 lowauto entry with renderer OFF drops values to vlow but leaves render untouched")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	game.renderer_preset_apply_enabled = true
	var r59_on: Dictionary = game._run_lowauto_once(true, false, 2.0, "", TMP_LOW)
	expect(String(r59_on.get("apply_preset", "")) == "vlow" and is_equal_approx(vp9.scaling_3d_scale, 0.55) and env9.fog_enabled and is_equal_approx(env9.fog_depth_end, 364.8) and game.sun_light_node.shadow_enabled == false, "batch59 lowauto entry with renderer ON applies vlow pr0.55/view3 fog and shadow-off to render nodes")
	# Refresh branch also reaches render; marker-only branch does not.
	game.quality_preset = "low"
	game.lowauto_vlow_seen = true
	game.lowauto_seen = true
	game.preset_pr = 9.9
	game.preset_view = 99
	var r59_refresh: Dictionary = game._run_lowauto_once(true, false, 8.0, "", TMP_LOW)
	expect(r59_refresh.get("refresh_preset", false) == true and is_equal_approx(game.preset_pr, 0.75) and is_equal_approx(vp9.scaling_3d_scale, 0.75) and is_equal_approx(env9.fog_depth_end, 486.4), "batch59 lowauto refresh entry with renderer ON reapplies low values to render nodes")
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	vp9.scaling_3d_scale = 1.11
	var r59_markers: Dictionary = game._run_lowauto_once(true, false, 8.0, "", TMP_LOW)
	expect(String(r59_markers.get("apply_preset", "x")) == "" and r59_markers.get("refresh_preset", true) == false and game.lowauto_seen == true and is_equal_approx(vp9.scaling_3d_scale, 1.11), "batch59 lowauto marker-only decision does not invoke render applicator")
	# Restore: switches OFF, medium values, render/project settings baseline.
	game.renderer_preset_apply_enabled = false
	game.lowauto_auto_enabled = false
	game.quality_tier_auto_enabled = false
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	vp9.scaling_3d_scale = base_scale59
	env9.fog_enabled = base_fog59
	env9.fog_depth_begin = base_fog_begin59
	env9.fog_depth_end = base_fog_end59
	game.sun_light_node.shadow_enabled = base_shadow59
	ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", ps_size59)
	ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size.mobile", ps_mobile59)
	RenderingServer.directional_shadow_atlas_set_size(ps_size59, true)
	expect(game.renderer_preset_apply_enabled == false and game.lowauto_auto_enabled == false and game.quality_tier_auto_enabled == false, "batch59 switches restored OFF after production-wiring section")


	# Batch 69 (#11 renderer-apply activation-defect check): successful
	# entered transitions with the renderer applicator ON — leaving high,
	# first mobile, high with ultra preset, same-tier early return, and
	# the lowauto low branch — plus stream/detail/weather following the
	# same entered transition. Headless entered-signal proof only.
	var wt69 = load("res://scripts/stage2/weather_tab.gd").new()
	root.add_child(wt69)
	await physics_frame
	game.weather_tab = wt69
	wt69.attach(game.world_env_node, game.sun_light_node)
	var stream69 = load("res://scripts/source_chunk_stream_v84.gd").new()
	game._source_chunk_stream_v84 = stream69
	var detail69 = load("res://scripts/source_chunk_detail_v84.gd").new()
	game._source_chunk_detail_v84 = detail69
	game.renderer_preset_apply_enabled = true
	game.quality_tier_auto_enabled = true
	game.lowauto_auto_enabled = true
	# Leaving high restores snapshot render values through the tier entry.
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.show_fps = false
	game.settings_auto = false
	game.quality_prev = game._settings_snapshot()
	game.quality_prev_has_snapshot = true
	game.quality_preset = "high"
	game._apply_preset_values("high")
	game.quality_tier_applied = "high"
	var t69_leave: Dictionary = game._run_quality_tier_once("mobile", TMP_TIER)
	expect(t69_leave.get("applied", false) == true and game.quality_preset == "low" and is_equal_approx(vp9.scaling_3d_scale, 0.75) and env9.fog_enabled and is_equal_approx(env9.fog_depth_end, 486.4) and game.sun_light_node.shadow_enabled == false, "batch69 leaving high with renderer ON restores low render through tier entry")
	expect(stream69.radius_tiles == 4 and is_equal_approx(detail69.vegetation_density, 0.2) and wt69._rain_mesh.multimesh.visible_instance_count == 360, "batch69 stream/veg/weather follow restored low view/veg/fx on same transition")
	# First mobile from the empty sentinel records the tier and applies current values.
	game.quality_preset = "low"
	game._apply_preset_values("low")
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	vp9.scaling_3d_scale = 1.11
	var t69_first: Dictionary = game._run_quality_tier_once("mobile", TMP_TIER)
	expect(t69_first.get("applied", false) == true and game.quality_tier_applied == "mobile" and is_equal_approx(vp9.scaling_3d_scale, 0.75) and is_equal_approx(env9.fog_depth_end, 486.4), "batch69 first mobile from empty sentinel records tier and applies current low render")
	# High tier with ultra preset already selected keeps ultra values.
	game.quality_preset = "ultra"
	game._apply_preset_values("ultra")
	game.quality_tier_applied = "mobile"
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	var t69_ultra: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t69_ultra.get("applied", false) == true and game.quality_preset == "ultra" and game.quality_tier_applied == "high" and is_equal_approx(vp9.scaling_3d_scale, 2.0) and is_equal_approx(env9.fog_depth_end, 1580.8) and game.sun_light_node.shadow_enabled == true, "batch69 high tier with ultra preset keeps ultra render (Godot-clamped pr)")
	expect(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")) == 4096 and stream69.radius_tiles == 13 and is_equal_approx(detail69.vegetation_density, 1.5) and wt69._rain_mesh.multimesh.visible_instance_count == 1200, "batch69 ultra render drives atlas4096/radius13/veg1.5/weather fx1.0")
	# Same tier is the source early return: no render application.
	vp9.scaling_3d_scale = 1.11
	var t69_same: Dictionary = game._run_quality_tier_once("high", TMP_TIER)
	expect(t69_same.get("applied", true) == false and String(t69_same.get("reason", "")) == "same_tier" and is_equal_approx(vp9.scaling_3d_scale, 1.11), "batch69 same-tier entered transition returns early without touching render")
	# Weather fog snapshots the renderer-entered fog and restores it clear.
	wt69.fog_k = 0.22
	wt69.apply_frame(1.0, Vector3.ZERO, true)
	wt69.fog_k = 1.0
	wt69.apply_frame(1.0, Vector3.ZERO, true)
	expect(env9.fog_enabled and is_equal_approx(env9.fog_depth_begin, 748.8) and is_equal_approx(env9.fog_depth_end, 1580.8), "batch69 weather fog clear restores renderer-entered fog base")
	# Lowauto low branch (vlow marker seen, low unseen) applies low render.
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.lowauto_vlow_seen = true
	game.lowauto_seen = false
	var r69_low: Dictionary = game._run_lowauto_once(true, false, 2.0, "", TMP_LOW)
	expect(String(r69_low.get("apply_preset", "")) == "low" and game.quality_preset == "low" and is_equal_approx(vp9.scaling_3d_scale, 0.75) and is_equal_approx(env9.fog_depth_end, 486.4) and game.sun_light_node.shadow_enabled == false and game.lowauto_seen == true, "batch69 lowauto low branch applies low render and sets low marker")
	expect(stream69.radius_tiles == 4 and is_equal_approx(detail69.vegetation_density, 0.2) and wt69._rain_mesh.multimesh.visible_instance_count == 360, "batch69 stream/veg/weather follow low on lowauto entry")
	# Restore: switches OFF, nodes detached, render/project-settings baseline.
	game.renderer_preset_apply_enabled = false
	game.lowauto_auto_enabled = false
	game.quality_tier_auto_enabled = false
	game.weather_tab = null
	wt69.queue_free()
	game._source_chunk_stream_v84 = null
	stream69.free()
	game._source_chunk_detail_v84 = null
	game.quality_preset = "medium"
	game._apply_preset_values("medium")
	game.show_fps = true
	game.settings_auto = true
	game.quality_tier_applied = ""
	game.quality_prev = {}
	game.quality_prev_has_snapshot = false
	game.lowauto_vlow_seen = false
	game.lowauto_seen = false
	vp9.scaling_3d_scale = base_scale59
	env9.fog_enabled = base_fog59
	env9.fog_depth_begin = base_fog_begin59
	env9.fog_depth_end = base_fog_end59
	game.sun_light_node.shadow_enabled = base_shadow59
	ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", ps_size59)
	ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size.mobile", ps_mobile59)
	RenderingServer.directional_shadow_atlas_set_size(ps_size59, true)
	expect(game.renderer_preset_apply_enabled == false and game.lowauto_auto_enabled == false and game.quality_tier_auto_enabled == false, "batch69 switches restored OFF after renderer entered-transition section")

	# Batch 149 (#11 slice 41): source
	# part-001:3552-3574 astar over caller
	# obst/ctx with caller height/road/sdist/
	# NPCK.sd/upCost counterparts. navGoal
	# onward and production wiring not migrated,
	# no production caller, no switch lifted.
	var h_counts149: Dictionary = {}
	var h_ret149: Array = [1.0]
	var h_mode149: Array = [0]
	var height_cb149 := func(x149, z149):
		var kk149 := Vector2(float(x149), float(z149))
		h_counts149[kk149] = int(h_counts149.get(kk149, 0)) + 1
		var m149: int = int(h_mode149[0])
		if m149 == 1 and is_equal_approx(float(x149), 6.0) and is_equal_approx(float(z149), 0.0):
			return 0.0
		if m149 == 2 and is_equal_approx(float(x149), 9.0) and is_equal_approx(float(z149), 0.0):
			return 0.0
		if m149 == 3 and float(x149) >= 6.0 and float(x149) <= 12.0 and float(z149) >= -3.0 and float(z149) <= 3.0 and not (is_equal_approx(float(x149), 9.0) and is_equal_approx(float(z149), 0.0)):
			return 0.0
		if m149 == 4:
			if float(x149) >= 6.0:
				return 5.0
			return 1.0
		if m149 == 5 and is_equal_approx(float(x149), 3.0) and is_equal_approx(float(z149), 0.0):
			return 0.0
		if m149 == 6 and not (is_equal_approx(float(x149), 0.0) and (is_equal_approx(float(z149), 0.0) or is_equal_approx(float(z149), 3.0) or is_equal_approx(float(z149), 6.0) or is_equal_approx(float(z149), 9.0))):
			return 0.0
		if m149 == 7 and not (is_equal_approx(float(x149), 0.0) and (is_equal_approx(float(z149), 0.0) or is_equal_approx(float(z149), -3.0) or is_equal_approx(float(z149), -6.0) or is_equal_approx(float(z149), -9.0))):
			return 0.0
		return h_ret149[0]
	var rc_counts149: Dictionary = {}
	var road_ret149: Array = [1.0]
	var road_mode149: Array = [0]
	var road_cb149 := func(x149b, z149b):
		var kk149b := Vector2(float(x149b), float(z149b))
		rc_counts149[kk149b] = int(rc_counts149.get(kk149b, 0)) + 1
		if int(road_mode149[0]) == 1 and is_equal_approx(float(x149b), 6.0) and is_equal_approx(float(z149b), 0.0):
			return 10.0
		return road_ret149[0]
	var sd_counts149: Dictionary = {}
	var sd_ret149: Array = [10.0]
	var sd_mode149: Array = [0]
	var sd_cb149 := func(x149c, z149c):
		var kk149c := Vector2(float(x149c), float(z149c))
		sd_counts149[kk149c] = int(sd_counts149.get(kk149c, 0)) + 1
		if int(sd_mode149[0]) == 1 and is_equal_approx(float(x149c), 6.0) and is_equal_approx(float(z149c), 0.0):
			return 0.0
		return sd_ret149[0]
	var up_calls149: Array = []
	var up_ret149: Array = [1.0]
	var up_cb149 := func(x149d, z149d):
		up_calls149.append([float(x149d), float(z149d)])
		return up_ret149[0]
	var sdist_counts149: Dictionary = {}
	var sdist_ret149: Array = [5.0]
	var sdist_cb149 := func(o149, x149e, z149e):
		var kk149e := Vector2(float(x149e), float(z149e))
		sdist_counts149[kk149e] = int(sdist_counts149.get(kk149e, 0)) + 1
		return sdist_ret149[0]
	var path_has149 := func(pth149, px149, pz149):
		for q149 in pth149:
			if is_equal_approx(float(q149[0]), px149) and is_equal_approx(float(q149[1]), pz149):
				return true
		return false
	var reset149 := func():
		h_counts149.clear()
		rc_counts149.clear()
		sd_counts149.clear()
		sdist_counts149.clear()
		up_calls149.clear()
		h_mode149[0] = 0
		road_mode149[0] = 0
		sd_mode149[0] = 0
		h_ret149[0] = 1.0
		road_ret149[0] = 1.0
		sd_ret149[0] = 10.0
		up_ret149[0] = 1.0
		sdist_ret149[0] = 5.0
	reset149.call()
	var r1_149: Dictionary = game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p1_149: Array = r1_149.get("path", [])
	expect(bool(r1_149.get("applied", false)) and bool(r1_149.get("found", false)) and bool(r1_149.get("inside", false)) and int(r1_149.get("goal_i", -1)) == 18 and int(r1_149.get("goal_j", -1)) == 15 and p1_149 == [[3.0, 0.0], [6.0, 0.0], [9.0, 0.0]] and rc_counts149.is_empty() and sd_counts149.is_empty() and sdist_counts149.is_empty(), "astar straight inside exact path no road nk sdist calls")
	reset149.call()
	var r2_149: Dictionary = game._astar_v149(0.0, 0.0, 90.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p2_149: Array = r2_149.get("path", [])
	var l2_149: Array = p2_149[p2_149.size() - 1] if p2_149.size() > 0 else []
	expect(bool(r2_149.get("found", false)) and not bool(r2_149.get("inside", true)) and int(r2_149.get("goal_i", -1)) == 30 and int(r2_149.get("goal_j", -1)) == 15 and l2_149 == [45.0, 0.0], "astar outside goal clamped cell45 no final replacement")
	reset149.call()
	var r3_149: Dictionary = game._astar_v149(0.0, 0.0, 1.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p3_149: Array = r3_149.get("path", [])
	var htot3_149: int = 0
	for kk3_149 in h_counts149.keys():
		htot3_149 += int(h_counts149[kk3_149])
	expect(bool(r3_149.get("found", false)) and p3_149 == [[1.0, 0.0]] and htot3_149 == 1 and int(r3_149.get("goal_i", -1)) == 15 and int(r3_149.get("goal_j", -1)) == 15, "astar start equals goal cell empty path pushes target one height call")
	reset149.call()
	h_mode149[0] = 3
	var r4_149: Dictionary = game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	expect(bool(r4_149.get("applied", false)) and not bool(r4_149.get("found", true)) and (r4_149.get("path", []) as Array).is_empty(), "astar water ring unreachable found false empty path")
	reset149.call()
	h_mode149[0] = 1
	var r5_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p5_149: Array = r5_149.get("path", [])
	var l5_149: Array = p5_149[p5_149.size() - 1] if p5_149.size() > 0 else []
	var hc5_149: int = int(h_counts149.get(Vector2(6.0, 0.0), 0))
	reset149.call()
	h_mode149[0] = 2
	var r5b_149: Dictionary = game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p5b_149: Array = r5b_149.get("path", [])
	var l5b_149: Array = p5b_149[p5b_149.size() - 1] if p5b_149.size() > 0 else []
	expect(bool(r5_149.get("found", false)) and l5_149 == [12.0, 0.0] and not bool(path_has149.call(p5_149, 6.0, 0.0)) and hc5_149 >= 1 and bool(r5b_149.get("found", false)) and l5b_149 == [9.0, 0.0], "astar water cell blocks detour and blocked goal cell still entered")
	reset149.call()
	var r6_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [], [6.0, 0.0, 2.0], true, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p6_149: Array = r6_149.get("path", [])
	var l6_149: Array = p6_149[p6_149.size() - 1] if p6_149.size() > 0 else []
	expect(bool(r6_149.get("found", false)) and l6_149 == [12.0, 0.0] and not bool(path_has149.call(p6_149, 6.0, 0.0)) and sd_counts149.is_empty() and up_calls149.is_empty() and sdist_counts149.is_empty(), "astar ng zone blocks cell detour nk sdist never called")
	reset149.call()
	sd_mode149[0] = 1
	up_ret149[0] = 4.0
	var r7_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [], null, false, road_cb149, false, true, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p7_149: Array = r7_149.get("path", [])
	var sdc7_149: int = int(sd_counts149.get(Vector2(6.0, 0.0), 0))
	reset149.call()
	h_mode149[0] = 7
	up_ret149[0] = "bad"
	var r7b_149: Dictionary = game._astar_v149(0.0, 0.0, 0.0, -9.0, [], null, false, road_cb149, false, true, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	reset149.call()
	h_mode149[0] = 6
	up_ret149[0] = "bad"
	var r7c_149: Dictionary = game._astar_v149(0.0, 0.0, 0.0, 9.0, [], null, false, road_cb149, false, true, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p7c_149: Array = r7c_149.get("path", [])
	expect(bool(r7_149.get("found", false)) and not bool(path_has149.call(p7_149, 6.0, 0.0)) and sdc7_149 >= 1 and r7b_149.is_empty() and bool(r7c_149.get("found", false)) and p7c_149 == [[0.0, 3.0], [0.0, 6.0], [0.0, 9.0]] and up_calls149.is_empty(), "astar nk sd blocks cell and upCost only on dj negative corridor steps")
	reset149.call()
	sdist_ret149[0] = 5.0
	var r8_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [[6.0, 0.0, 2.0]], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p8_149: Array = r8_149.get("path", [])
	var sdc8_149: int = int(sdist_counts149.get(Vector2(6.0, 0.0), 0))
	expect(bool(r8_149.get("found", false)) and p8_149 == [[3.0, 0.0], [6.0, 0.0], [9.0, 0.0], [12.0, 0.0]] and sdc8_149 == 1, "astar obstacle sdist above threshold passes straight sdist once")
	reset149.call()
	sdist_ret149[0] = 0.0
	var r9_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [[6.0, 0.0, 2.0]], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p9_149: Array = r9_149.get("path", [])
	var l9_149: Array = p9_149[p9_149.size() - 1] if p9_149.size() > 0 else []
	var sdc9_149: int = int(sdist_counts149.get(Vector2(6.0, 0.0), 0))
	expect(bool(r9_149.get("found", false)) and l9_149 == [12.0, 0.0] and not bool(path_has149.call(p9_149, 6.0, 0.0)) and sdc9_149 == 1, "astar obstacle sdist below threshold blocks detour sdist cached once")
	reset149.call()
	h_mode149[0] = 5
	var r10_149: Dictionary = game._astar_v149(0.0, 0.0, 6.0, 3.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p10_149: Array = r10_149.get("path", [])
	expect(bool(r10_149.get("found", false)) and p10_149 == [[0.0, 3.0], [3.0, 3.0], [6.0, 3.0]], "astar diagonal corner cut prevented by blocked side cell")
	reset149.call()
	h_mode149[0] = 4
	var r11_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	expect(bool(r11_149.get("applied", false)) and not bool(r11_149.get("found", true)) and (r11_149.get("path", []) as Array).is_empty(), "astar height cliff above 2.4 unreachable")
	reset149.call()
	road_ret149[0] = 0.0
	var r12_149: Dictionary = game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, true, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p12_149: Array = r12_149.get("path", [])
	var rc12_149: int = int(rc_counts149.get(Vector2(3.0, 0.0), 0))
	reset149.call()
	road_mode149[0] = 1
	var r12b_149: Dictionary = game._astar_v149(0.0, 0.0, 12.0, 0.0, [], null, false, road_cb149, true, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var p12b_149: Array = r12b_149.get("path", [])
	var l12b_149: Array = p12b_149[p12b_149.size() - 1] if p12b_149.size() > 0 else []
	expect(bool(r12_149.get("found", false)) and p12_149 == [[3.0, 0.0], [6.0, 0.0], [9.0, 0.0]] and rc12_149 >= 1 and bool(r12b_149.get("found", false)) and l12b_149 == [12.0, 0.0] and not bool(path_has149.call(p12b_149, 6.0, 0.0)), "astar road zero falls back to one and costly road cell detoured")
	reset149.call()
	var bad149: Array = []
	bad149.append(game._astar_v149(INF, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, "bad", null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [[1.0, 2.0]], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [[1.0, 2.0, "x"]], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], [1.0, 2.0], true, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], [6.0, 0.0, -1.0], true, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, Callable(), sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, true, Callable(), up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, true, sd_cb149, Callable(), height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, Callable(), true, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	bad149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [[6.0, 0.0, 2.0]], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, Callable()))
	var bad_ok149: bool = true
	for b149 in bad149:
		if not (b149 is Dictionary) or not (b149 as Dictionary).is_empty():
			bad_ok149 = false
	expect(bad_ok149 and h_counts149.is_empty() and rc_counts149.is_empty() and sd_counts149.is_empty() and sdist_counts149.is_empty() and up_calls149.is_empty(), "astar invalid matrix all empty no counterpart calls")
	reset149.call()
	var bad2_149: Array = []
	h_ret149[0] = "bad"
	bad2_149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	reset149.call()
	road_ret149[0] = "bad"
	bad2_149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, true, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	reset149.call()
	sd_ret149[0] = "bad"
	bad2_149.append(game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, true, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	reset149.call()
	sdist_ret149[0] = null
	bad2_149.append(game._astar_v149(0.0, 0.0, 12.0, 0.0, [[6.0, 0.0, 2.0]], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	reset149.call()
	up_ret149[0] = "bad"
	bad2_149.append(game._astar_v149(0.0, 0.0, 0.0, -9.0, [], null, false, road_cb149, false, true, sd_cb149, up_cb149, height_cb149, sdist_cb149))
	var bad2_ok149: bool = true
	for b2_149 in bad2_149:
		if not (b2_149 is Dictionary) or not (b2_149 as Dictionary).is_empty():
			bad2_ok149 = false
	expect(bad2_ok149, "astar invalid counterpart results all empty")
	reset149.call()
	road_ret149[0] = 2.0
	var r15_149: Dictionary = game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, true, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	var hsum15_149: int = 0
	var hmax15_149: int = 0
	for kk15_149 in h_counts149.keys():
		var cv15_149: int = int(h_counts149[kk15_149])
		hsum15_149 += cv15_149
		if cv15_149 > hmax15_149:
			hmax15_149 = cv15_149
	var rsum15_149: int = 0
	var rmax15_149: int = 0
	for kk15b_149 in rc_counts149.keys():
		var cv15b_149: int = int(rc_counts149[kk15b_149])
		rsum15_149 += cv15b_149
		if cv15b_149 > rmax15_149:
			rmax15_149 = cv15b_149
	expect(bool(r15_149.get("found", false)) and hmax15_149 == 1 and rmax15_149 == 1 and hsum15_149 == rsum15_149 and hsum15_149 >= 4 and int(r15_149.get("evaluated", -1)) == hsum15_149, "astar cell height and road evaluated once cached")
	reset149.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var r16_149: Dictionary = game._astar_v149(0.0, 0.0, 9.0, 0.0, [], null, false, road_cb149, false, false, sd_cb149, up_cb149, height_cb149, sdist_cb149)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(r16_149.get("applied", false)) and bool(r16_149.get("found", false)), "astar run restoration OFF preset_pop 0.7 exercise unchanged")

	# Batch 150 (#11 slice 42): source
	# part-001:3575-3579 _FP/navGoal over caller
	# npc/L records with caller pushOut/keepOutZone
	# NPCK.must/out/goalOut counterparts. lineBlocked
	# onward and production wiring not migrated,
	# no production caller, no switch lifted.
	var nav_log150: Array = []
	var nav_must_mode150: Array = [0]
	var nav_push_bad150: Array = [false]
	var push_cb150 := func(fp150a, rad150, solid150a, it150):
		nav_log150.append(["push", float(rad150), (solid150a as Array).size(), int(it150), float(fp150a["x"]), float(fp150a["z"])])
		if bool(nav_push_bad150[0]):
			fp150a["x"] = INF
			return true
		fp150a["x"] = float(fp150a["x"]) + 1.0
		fp150a["z"] = float(fp150a["z"]) + 2.0
		return true
	var keep_cb150 := func(fp150b, castle150a, pad150):
		nav_log150.append(["keep", float(pad150), float((castle150a as Dictionary)["x"]), float((castle150a as Dictionary)["z"]), float(fp150b["x"]), float(fp150b["z"])])
		fp150b["x"] = float(fp150b["x"]) + 10.0
		return true
	var must_cb150 := func(npc150a):
		nav_log150.append(["must", float(npc150a.get("gRx", 0.0)), float(npc150a.get("gRz", 0.0))])
		if int(nav_must_mode150[0]) == 2:
			return "bad"
		return int(nav_must_mode150[0]) == 1
	var out_cb150 := func(fp150c, pad150b):
		nav_log150.append(["out", float(pad150b), float(fp150c["x"]), float(fp150c["z"])])
		fp150c["z"] = float(fp150c["z"]) + 100.0
		return true
	var goal_cb150 := func(fp150d):
		nav_log150.append(["goal", float(fp150d["x"]), float(fp150d["z"])])
		fp150d["x"] = float(fp150d["x"]) + 1000.0
		return true
	var reset150 := func():
		nav_log150.clear()
		nav_must_mode150[0] = 0
		nav_push_bad150[0] = false
	reset150.call()
	var fp1_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc1_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc1_150: Dictionary = {"solid": [[0.0, 0.0, 1.0]], "castle": null}
	var r1_150: Dictionary = game._nav_goal_v150(fp1_150, npc1_150, loc1_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	var lg1_150: Array = nav_log150.duplicate()
	var l10_150: Array = lg1_150[0] if lg1_150.size() > 0 else []
	var l11_150: Array = lg1_150[1] if lg1_150.size() > 1 else []
	expect(bool(r1_150.get("applied", false)) and not bool(r1_150.get("early", true)) and is_equal_approx(float(r1_150.get("gx", 0.0)), 6.0) and is_equal_approx(float(r1_150.get("gz", 0.0)), 9.0) and is_equal_approx(float(npc1_150["gRx"]), 5.0) and is_equal_approx(float(fp1_150["x"]), 6.0) and lg1_150.size() == 2 and str(l10_150[0]) == "push" and is_equal_approx(float(l10_150[1]), 0.6) and int(l10_150[2]) == 1 and int(l10_150[3]) == 3 and is_equal_approx(float(l10_150[4]), 5.0) and str(l11_150[0]) == "must" and not bool(r1_150.get("kept_out", true)) and not bool(r1_150.get("npc_out", true)) and not bool(r1_150.get("goal_out", true)), "navGoal civilian no castle must false push then must gx gz from pushed fp")
	reset150.call()
	var fp2_150: Dictionary = {"x": 1.0, "z": 2.0}
	var npc2_150: Dictionary = {"guard": false, "gRx": 5.0, "gRz": 7.0, "gx": 42.0, "gz": 43.0}
	var loc2_150: Dictionary = {"solid": [[0.0, 0.0, 1.0]], "castle": {"x": 100.0, "z": 200.0, "R": 10.0}}
	var r2_150: Dictionary = game._nav_goal_v150(fp2_150, npc2_150, loc2_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(bool(r2_150.get("early", false)) and is_equal_approx(float(r2_150.get("gx", 0.0)), 42.0) and is_equal_approx(float(npc2_150["gx"]), 42.0) and is_equal_approx(float(fp2_150["x"]), 1.0) and nav_log150.is_empty(), "navGoal early return same raw goal no calls fp and gx unchanged")
	reset150.call()
	var fp3_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc3_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc3_150: Dictionary = {"solid": [], "castle": {"x": 100.0, "z": 200.0, "R": 10.0}}
	var r3_150: Dictionary = game._nav_goal_v150(fp3_150, npc3_150, loc3_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	var lg3_150: Array = nav_log150.duplicate()
	var l31_150: Array = lg3_150[1] if lg3_150.size() > 1 else []
	expect(bool(r3_150.get("applied", false)) and bool(r3_150.get("kept_out", false)) and is_equal_approx(float(r3_150.get("gx", 0.0)), 16.0) and is_equal_approx(float(r3_150.get("gz", 0.0)), 9.0) and lg3_150.size() == 3 and str(l31_150[0]) == "keep" and is_equal_approx(float(l31_150[1]), 1.5) and is_equal_approx(float(l31_150[3]), 200.0), "navGoal civilian castle keepOut pad 1.5 after push before must")
	reset150.call()
	nav_must_mode150[0] = 1
	var fp4_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc4_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc4_150: Dictionary = {"solid": [], "castle": {"x": 100.0, "z": 200.0, "R": 10.0}}
	var r4_150: Dictionary = game._nav_goal_v150(fp4_150, npc4_150, loc4_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	var lg4_150: Array = nav_log150.duplicate()
	expect(bool(r4_150.get("applied", false)) and bool(r4_150.get("must", false)) and bool(r4_150.get("npc_out", false)) and bool(r4_150.get("goal_out", false)) and is_equal_approx(float(r4_150.get("gx", 0.0)), 1016.0) and is_equal_approx(float(r4_150.get("gz", 0.0)), 109.0) and lg4_150.size() == 5 and str((lg4_150[3] as Array)[0]) == "out" and str((lg4_150[4] as Array)[0]) == "goal", "navGoal civilian castle must true push keep must out goal in source order exact gx gz")
	reset150.call()
	nav_must_mode150[0] = 1
	var fp5_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc5_150: Dictionary = {"guard": true, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc5_150: Dictionary = {"solid": [], "castle": {"x": 100.0, "z": 200.0, "R": 10.0}}
	var r5_150: Dictionary = game._nav_goal_v150(fp5_150, npc5_150, loc5_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	var lg5_150: Array = nav_log150.duplicate()
	expect(bool(r5_150.get("applied", false)) and not bool(r5_150.get("kept_out", true)) and bool(r5_150.get("npc_out", false)) and not bool(r5_150.get("goal_out", true)) and is_equal_approx(float(r5_150.get("gx", 0.0)), 6.0) and is_equal_approx(float(r5_150.get("gz", 0.0)), 109.0) and lg5_150.size() == 3 and str((lg5_150[1] as Array)[0]) == "must" and str((lg5_150[2] as Array)[0]) == "out", "navGoal guard castle and goalOut skipped out still applied")
	reset150.call()
	var fp6_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc6_150: Dictionary = {"guard": true, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc6_150: Dictionary = {"solid": [], "castle": null}
	var r6_150: Dictionary = game._nav_goal_v150(fp6_150, npc6_150, loc6_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(bool(r6_150.get("applied", false)) and is_equal_approx(float(r6_150.get("gx", 0.0)), 6.0) and is_equal_approx(float(r6_150.get("gz", 0.0)), 9.0) and nav_log150.size() == 2 and not bool(r6_150.get("must", true)), "navGoal guard no castle must false push and must only")
	reset150.call()
	nav_must_mode150[0] = 1
	var fp7_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc7_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc7_150: Dictionary = {"solid": [], "castle": null}
	var r7_150: Dictionary = game._nav_goal_v150(fp7_150, npc7_150, loc7_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	var lg7_150: Array = nav_log150.duplicate()
	expect(bool(r7_150.get("applied", false)) and not bool(r7_150.get("kept_out", true)) and bool(r7_150.get("goal_out", false)) and is_equal_approx(float(r7_150.get("gx", 0.0)), 1006.0) and is_equal_approx(float(r7_150.get("gz", 0.0)), 109.0) and lg7_150.size() == 4 and str((lg7_150[3] as Array)[0]) == "goal", "navGoal civilian no castle must true out then goalOut no keep")
	reset150.call()
	var fp8_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc8_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc8_150: Dictionary = {"solid": [], "castle": null}
	var r8_150: Dictionary = game._nav_goal_v150(fp8_150, npc8_150, loc8_150, INF, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r8_150.is_empty() and nav_log150.is_empty() and is_equal_approx(float(npc8_150["gx"]), -1.0) and is_equal_approx(float(npc8_150["gRx"]), -99.0) and is_equal_approx(float(fp8_150["x"]), 0.0), "navGoal invalid infinite tx empty no calls no writes")
	reset150.call()
	var fp9_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc9_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc9_150: Dictionary = {"solid": "bad", "castle": null}
	var r9_150: Dictionary = game._nav_goal_v150(fp9_150, npc9_150, loc9_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r9_150.is_empty() and nav_log150.is_empty() and is_equal_approx(float(npc9_150["gx"]), -1.0), "navGoal invalid solid not array empty no calls")
	reset150.call()
	var fp10_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc10_150: Dictionary = {"guard": "yes", "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc10_150: Dictionary = {"solid": [], "castle": null}
	var r10_150: Dictionary = game._nav_goal_v150(fp10_150, npc10_150, loc10_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r10_150.is_empty() and nav_log150.is_empty() and is_equal_approx(float(fp10_150["x"]), 0.0), "navGoal invalid guard not bool empty no calls")
	reset150.call()
	var fp11_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc11_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc11_150: Dictionary = {"solid": [], "castle": null}
	var r11_150: Dictionary = game._nav_goal_v150(fp11_150, npc11_150, loc11_150, 5.0, 7.0, Callable(), keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r11_150.is_empty() and nav_log150.is_empty() and is_equal_approx(float(npc11_150["gx"]), -1.0), "navGoal invalid push callable empty no calls no writes")
	reset150.call()
	var fp12_150: Dictionary = {"x": 0.0}
	var npc12_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc12_150: Dictionary = {"solid": [], "castle": null}
	var r12_150: Dictionary = game._nav_goal_v150(fp12_150, npc12_150, loc12_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r12_150.is_empty() and nav_log150.is_empty() and is_equal_approx(float(npc12_150["gx"]), -1.0), "navGoal invalid fp missing z empty no calls")
	reset150.call()
	nav_must_mode150[0] = 2
	var fp13_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc13_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc13_150: Dictionary = {"solid": [], "castle": null}
	var r13_150: Dictionary = game._nav_goal_v150(fp13_150, npc13_150, loc13_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r13_150.is_empty() and nav_log150.size() == 2 and is_equal_approx(float(npc13_150["gRx"]), 5.0) and is_equal_approx(float(fp13_150["x"]), 6.0) and is_equal_approx(float(npc13_150["gx"]), -1.0), "navGoal must non-bool counterpart empty after push gx unwritten earlier writes persist")
	reset150.call()
	nav_push_bad150[0] = true
	var fp14_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc14_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc14_150: Dictionary = {"solid": [], "castle": null}
	var r14_150: Dictionary = game._nav_goal_v150(fp14_150, npc14_150, loc14_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(r14_150.is_empty() and nav_log150.size() == 1 and is_equal_approx(float(npc14_150["gRx"]), 5.0) and is_equal_approx(float(npc14_150["gx"]), -1.0), "navGoal push corrupts fp empty after push gx unwritten")
	reset150.call()
	var fp15_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc15_150: Dictionary = {"guard": false}
	var loc15_150: Dictionary = {"solid": [], "castle": null}
	var r15_150: Dictionary = game._nav_goal_v150(fp15_150, npc15_150, loc15_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	expect(bool(r15_150.get("applied", false)) and not bool(r15_150.get("early", true)) and is_equal_approx(float(r15_150.get("gx", 0.0)), 6.0) and is_equal_approx(float(npc15_150["gRx"]), 5.0) and nav_log150.size() == 2, "navGoal fresh npc without raw goal not early sets raw and gx")
	reset150.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var fp16_150: Dictionary = {"x": 0.0, "z": 0.0}
	var npc16_150: Dictionary = {"guard": false, "gRx": -99.0, "gRz": -99.0, "gx": -1.0, "gz": -1.0}
	var loc16_150: Dictionary = {"solid": [[0.0, 0.0, 1.0]], "castle": null}
	var r16_150: Dictionary = game._nav_goal_v150(fp16_150, npc16_150, loc16_150, 5.0, 7.0, push_cb150, keep_cb150, must_cb150, out_cb150, goal_cb150)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(r16_150.get("applied", false)) and is_equal_approx(float(r16_150.get("gx", 0.0)), 6.0), "navGoal run restoration OFF preset_pop 0.7 exercise unchanged")

	# Batch 151 (#11 slice 43): source
	# part-001:3580-3585 lineBlocked over caller
	# L record with caller sdist counterpart.
	# npcWalk onward and production wiring not
	# migrated, no production caller, no switch lifted.
	var line_log151: Array = []
	var line_ret151: Array = [5.0]
	var line_mode151: Array = [0]
	var sdist_cb151 := func(o151a, x151a, z151a):
		line_log151.append([float((o151a as Array)[0]), float((o151a as Array)[1]), float(x151a), float(z151a)])
		if int(line_mode151[0]) == 1:
			return 0.5 if float(x151a) > 4.0 else 5.0
		return line_ret151[0]
	var reset151 := func():
		line_log151.clear()
		line_ret151[0] = 5.0
		line_mode151[0] = 0
	reset151.call()
	var r1_151: Dictionary = game._line_blocked_v151({"solid": [[100.0, 100.0, 1.0]]}, 0.0, 0.0, 9.0, 0.0, sdist_cb151)
	expect(bool(r1_151.get("applied", false)) and not bool(r1_151.get("blocked", true)) and int(r1_151.get("steps", -1)) == 6 and int(r1_151.get("samples", -1)) == 5 and int(r1_151.get("sdist_calls", -1)) == 0 and is_equal_approx(float(r1_151.get("length", 0.0)), 9.0) and line_log151.is_empty(), "lineBlocked far solid box precheck no sdist calls clear steps6 samples5")
	reset151.call()
	line_ret151[0] = 0.5
	var r2_151: Dictionary = game._line_blocked_v151({"solid": [[4.5, 0.0, 2.0]]}, 0.0, 0.0, 9.0, 0.0, sdist_cb151)
	expect(bool(r2_151.get("blocked", false)) and int(r2_151.get("steps", -1)) == 6 and int(r2_151.get("samples", -1)) == 2 and int(r2_151.get("sdist_calls", -1)) == 1 and line_log151.size() == 1 and is_equal_approx(float((line_log151[0] as Array)[2]), 3.0) and is_equal_approx(float((line_log151[0] as Array)[3]), 0.0), "lineBlocked blocked at second sample strict box boundary first sample one call")
	reset151.call()
	line_ret151[0] = 0.6
	var r3_151: Dictionary = game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0]]}, 0.0, 0.0, 4.5, 0.0, sdist_cb151)
	expect(bool(r3_151.get("applied", false)) and not bool(r3_151.get("blocked", true)) and int(r3_151.get("steps", -1)) == 3 and int(r3_151.get("samples", -1)) == 2 and int(r3_151.get("sdist_calls", -1)) == 2, "lineBlocked sdist exactly 0.6 not blocked strict threshold")
	reset151.call()
	line_ret151[0] = -1.0
	var r4a_151: Dictionary = game._line_blocked_v151({"solid": [[4.5, 0.0, 2.0]]}, 0.0, 0.0, 3.0, 0.0, sdist_cb151)
	var r4b_151: Dictionary = game._line_blocked_v151({"solid": [[1.5, 3.0, 2.0]]}, 0.0, 0.0, 3.0, 0.0, sdist_cb151)
	expect(bool(r4a_151.get("applied", false)) and not bool(r4a_151.get("blocked", true)) and bool(r4b_151.get("applied", false)) and not bool(r4b_151.get("blocked", true)) and int(r4a_151.get("sdist_calls", -1)) == 0 and int(r4a_151.get("samples", -1)) == 1 and int(r4b_151.get("sdist_calls", -1)) == 0 and line_log151.is_empty(), "lineBlocked box boundary diff equals r+1 no sdist call on either axis")
	reset151.call()
	line_ret151[0] = -1.0
	var r5_151: Dictionary = game._line_blocked_v151({"solid": [[0.75, 0.0, 2.0]]}, 0.0, 0.0, 1.5, 0.0, sdist_cb151)
	expect(bool(r5_151.get("applied", false)) and not bool(r5_151.get("blocked", true)) and int(r5_151.get("steps", -1)) == 1 and int(r5_151.get("samples", -1)) == 0 and line_log151.is_empty(), "lineBlocked short line length 1.5 steps1 no samples never blocked")
	reset151.call()
	line_ret151[0] = -1.0
	var r6_151: Dictionary = game._line_blocked_v151({"solid": [[2.0, 2.0, 5.0]]}, 2.0, 2.0, 2.0, 2.0, sdist_cb151)
	expect(bool(r6_151.get("applied", false)) and not bool(r6_151.get("blocked", true)) and int(r6_151.get("steps", -1)) == 0 and int(r6_151.get("samples", -1)) == 0 and line_log151.is_empty(), "lineBlocked zero length steps0 no samples never blocked")
	reset151.call()
	var r7_151: Dictionary = game._line_blocked_v151({"solid": [[3.0, 4.0, 100.0]]}, 0.0, 0.0, 6.0, 8.0, sdist_cb151)
	expect(bool(r7_151.get("applied", false)) and not bool(r7_151.get("blocked", true)) and int(r7_151.get("steps", -1)) == 7 and int(r7_151.get("samples", -1)) == 6 and int(r7_151.get("sdist_calls", -1)) == 6 and is_equal_approx(float(r7_151.get("length", 0.0)), 10.0) and line_log151.size() == 6 and is_equal_approx(float((line_log151[0] as Array)[2]), 6.0 / 7.0) and is_equal_approx(float((line_log151[0] as Array)[3]), 8.0 / 7.0) and is_equal_approx(float((line_log151[5] as Array)[2]), 36.0 / 7.0) and is_equal_approx(float((line_log151[5] as Array)[3]), 48.0 / 7.0), "lineBlocked diagonal samples every 1.5m steps7 first and last sample positions exact")
	reset151.call()
	var r8_151: Dictionary = game._line_blocked_v151({"solid": [[0.0, 0.0, 100.0]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151)
	expect(bool(r8_151.get("applied", false)) and not bool(r8_151.get("blocked", true)) and int(r8_151.get("steps", -1)) == 4 and int(r8_151.get("samples", -1)) == 3 and int(r8_151.get("sdist_calls", -1)) == 3 and line_log151.size() == 3 and is_equal_approx(float((line_log151[0] as Array)[2]), 1.5) and is_equal_approx(float((line_log151[1] as Array)[2]), 3.0) and is_equal_approx(float((line_log151[2] as Array)[2]), 4.5), "lineBlocked both endpoints excluded samples at 1.5 3.0 4.5 only")
	reset151.call()
	var r9_151: Dictionary = game._line_blocked_v151({"solid": []}, 0.0, 0.0, 9.0, 0.0, Callable())
	expect(bool(r9_151.get("applied", false)) and not bool(r9_151.get("blocked", true)) and int(r9_151.get("steps", -1)) == 6 and int(r9_151.get("samples", -1)) == 5 and int(r9_151.get("sdist_calls", -1)) == 0 and line_log151.is_empty(), "lineBlocked empty solid no valid sdist needed clear")
	reset151.call()
	var bad151: Array = []
	bad151.append(game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0]]}, INF, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151("bad", 0.0, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151({"solid": "bad"}, 0.0, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151({}, 0.0, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151({"solid": [[3.0, 0.0]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151({"solid": [[3.0, 0.0, "bad"]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0, INF]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151))
	bad151.append(game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0]]}, 0.0, 0.0, 6.0, 0.0, Callable()))
	var bad_ok151: bool = true
	for b151 in bad151:
		if not (b151 is Dictionary) or not (b151 as Dictionary).is_empty():
			bad_ok151 = false
	expect(bad_ok151 and line_log151.is_empty(), "lineBlocked invalid matrix all empty no sdist calls")
	reset151.call()
	line_ret151[0] = "bad"
	var r11a_151: Dictionary = game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151)
	var blog1_151: int = line_log151.size()
	reset151.call()
	line_ret151[0] = null
	var r11b_151: Dictionary = game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151)
	expect(r11a_151.is_empty() and r11b_151.is_empty() and blog1_151 == 1 and line_log151.size() == 1, "lineBlocked invalid sdist results empty after first call earlier calls not rolled back")
	reset151.call()
	line_ret151[0] = 0.5
	var r12_151: Dictionary = game._line_blocked_v151({"solid": [[100.0, 0.0, 1.0], [3.0, 0.0, 2.0], [4.5, 0.0, 2.0]]}, 0.0, 0.0, 9.0, 0.0, sdist_cb151)
	expect(bool(r12_151.get("blocked", false)) and int(r12_151.get("samples", -1)) == 1 and int(r12_151.get("sdist_calls", -1)) == 1 and line_log151.size() == 1 and is_equal_approx(float((line_log151[0] as Array)[0]), 3.0) and is_equal_approx(float((line_log151[0] as Array)[2]), 1.5), "lineBlocked solids in source order immediate return at first blocking sdist")
	reset151.call()
	line_mode151[0] = 1
	var r13_151: Dictionary = game._line_blocked_v151({"solid": [[4.5, 0.0, 2.0]]}, 0.0, 0.0, 9.0, 0.0, sdist_cb151)
	expect(bool(r13_151.get("blocked", false)) and int(r13_151.get("samples", -1)) == 3 and int(r13_151.get("sdist_calls", -1)) == 2 and line_log151.size() == 2 and is_equal_approx(float((line_log151[0] as Array)[2]), 3.0) and is_equal_approx(float((line_log151[1] as Array)[2]), 4.5), "lineBlocked non-blocking sdist continues later sample blocks")
	reset151.call()
	line_ret151[0] = -2.0
	var r14_151: Dictionary = game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151)
	expect(bool(r14_151.get("blocked", false)) and int(r14_151.get("steps", -1)) == 4 and int(r14_151.get("samples", -1)) == 1 and int(r14_151.get("sdist_calls", -1)) == 1, "lineBlocked negative sdist inside solid blocks at first sample")
	reset151.call()
	var r15_151: Dictionary = game._line_blocked_v151({"solid": [[3.0, 0.0, 2.0, 99.0, 99.0, 99.0]]}, 0.0, 0.0, 6.0, 0.0, sdist_cb151)
	expect(bool(r15_151.get("applied", false)) and not bool(r15_151.get("blocked", true)) and int(r15_151.get("samples", -1)) == 3 and int(r15_151.get("sdist_calls", -1)) == 3, "lineBlocked solid entries beyond three tolerated when finite")
	reset151.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var r16_151: Dictionary = game._line_blocked_v151({"solid": [[100.0, 100.0, 1.0]]}, 0.0, 0.0, 9.0, 0.0, sdist_cb151)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(r16_151.get("applied", false)) and not bool(r16_151.get("blocked", true)), "lineBlocked run restoration OFF preset_pop 0.7 exercise unchanged")

	# Batch 152 (#11 slice 44): source
	# part-001:3586-3607 npcWalk over caller
	# npc and location records with caller
	# counterparts. pickPOI onward and production
	# wiring not migrated, no production caller,
	# no switch lifted.
	var walk_log152: Array = []
	var must_seq152: Array = []
	var exit_ret152: Array = [null]
	var line_ret152: Array = [false]
	var nav42_ret152: Array = [null]
	var astar_ret152: Array = [null]
	var astar_obst_cap152: Array = [null]
	var astar_ctx_cap152: Array = [null]
	var height_ret152: Array = [1.0]
	var sdist_ret152: Array = [5.0]
	var sdist_sdnx152: Array = [0.0]
	var sdist_sdnz152: Array = [0.0]
	var alerp_mode152: Array = ["ok"]
	var gather_add152: Array = []
	var nav_gx152: Array = [0.0]
	var nav_gz152: Array = [0.0]
	var push_dx152: Array = [0.0]
	var walk_gather_cb152 := func(gx152a, gz152a, grad152a, tree152a):
		walk_log152.append("gather")
		for ge152 in gather_add152:
			tree152a.append(ge152)
	var walk_nav_cb152 := func(nv152a, ntx152a, ntz152a):
		walk_log152.append("nav")
		nv152a["gx"] = float(nav_gx152[0])
		nv152a["gz"] = float(nav_gz152[0])
	var walk_must_cb152 := func(nm152a):
		walk_log152.append("must")
		if must_seq152.size() > 0:
			return must_seq152.pop_front()
		return false
	var walk_exit_cb152 := func(ne152a):
		walk_log152.append("exit")
		return exit_ret152[0]
	var walk_line_cb152 := func(ll152a, lx152a, lz152a, ltx152a, ltz152a):
		walk_log152.append("line")
		return line_ret152[0]
	var walk_nav42_cb152 := func(av152a, ax152a, az152a, atx152a, atz152a):
		walk_log152.append("nav42")
		return nav42_ret152[0]
	var walk_astar_cb152 := func(sx152a, sz152a, stx152a, stz152a, sob152a, sctx152a):
		walk_log152.append("astar")
		astar_obst_cap152[0] = sob152a
		astar_ctx_cap152[0] = sctx152a
		return astar_ret152[0]
	var walk_height_cb152 := func(hx152a, hz152a):
		walk_log152.append("height")
		return height_ret152[0]
	var walk_sdist_cb152 := func(oa152a, ax152a, az152a, sdn152a):
		walk_log152.append("sdist")
		sdn152a["x"] = float(sdist_sdnx152[0])
		sdn152a["z"] = float(sdist_sdnz152[0])
		return sdist_ret152[0]
	var walk_push_cb152 := func(np152a, rad152a, sol152a, it152a):
		walk_log152.append("push")
		if float(push_dx152[0]) != 0.0:
			np152a["x"] = float(np152a["x"]) + float(push_dx152[0])
	var walk_push2_cb152 := func(np2_152a, rad2_152a, sol2_152a, tree2_152a, it2_152a):
		walk_log152.append("push2")
		if float(push_dx152[0]) != 0.0:
			np2_152a["x"] = float(np2_152a["x"]) + float(push_dx152[0])
	var walk_keepzone_cb152 := func(kz152a, kcastle152a, krad152a):
		walk_log152.append("keepzone")
	var walk_unstick_cb152 := func(un152a, uloc152a):
		walk_log152.append("unstick")
	var walk_keep_cb152 := func(kp152a):
		walk_log152.append("keep")
	var walk_alerp_cb152 := func(aa152a, ab152a, at152a):
		walk_log152.append("alerp")
		if String(alerp_mode152[0]) == "bad":
			return "bad"
		return float(aa152a) + (float(ab152a) - float(aa152a)) * float(at152a)
	var walk_reset152 := func():
		walk_log152.clear()
		must_seq152.clear()
		exit_ret152[0] = null
		line_ret152[0] = false
		nav42_ret152[0] = null
		astar_ret152[0] = null
		astar_obst_cap152[0] = null
		astar_ctx_cap152[0] = null
		height_ret152[0] = 1.0
		sdist_ret152[0] = 5.0
		sdist_sdnx152[0] = 0.0
		sdist_sdnz152[0] = 0.0
		alerp_mode152[0] = "ok"
		gather_add152.clear()
		nav_gx152[0] = 0.0
		nav_gz152[0] = 0.0
		push_dx152[0] = 0.0
	walk_reset152.call()
	must_seq152.append(true)
	exit_ret152[0] = [5.0, 0.0]
	nav_gx152[0] = 0.0
	nav_gz152[0] = 0.0
	var n1_152: Dictionary = {"x": 4.0, "z": 0.0, "guard": false, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r1_152: Dictionary = game._npc_walk_v152(n1_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r1_152.get("applied", false)) and bool(r1_152.get("arrived", false)) and String(r1_152.get("branch", "")) == "arrived" and is_equal_approx(float(r1_152.get("tx", 0.0)), 5.0) and is_equal_approx(float(r1_152.get("dd", 0.0)), 1.0) and walk_log152 == ["gather", "nav", "must", "exit"], "npcWalk arrived via exitGoal override dd below 1.3 log gather nav must exit")
	walk_reset152.call()
	nav_gx152[0] = 3.0
	var n2_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[3.0, 0.0]], "pg": [3.0, 0.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r2_152: Dictionary = game._npc_walk_v152(n2_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 3.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r2_152.get("applied", false)) and String(r2_152.get("branch", "")) == "walk" and String(r2_152.get("path_source", "")) == "existing" and not bool(r2_152.get("path_recomputed", true)) and bool(r2_152.get("stepped", false)) and not bool(r2_152.get("hit", true)) and bool(r2_152.get("height_ok", false)) and is_equal_approx(float(n2_152["x"]), 1.0) and is_equal_approx(float(n2_152["face"]), atan2(-1.0, 0.0)) and bool(n2_152["mv"]) and walk_log152 == ["gather", "nav", "must", "height", "push", "must", "alerp"], "npcWalk existing path direct step x1 face atan2 mv set push log exact")
	walk_reset152.call()
	nav_gx152[0] = 5.0
	var n3_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[1.0, 0.0], [5.0, 0.0]], "pg": [5.0, 0.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r3_152: Dictionary = game._npc_walk_v152(n3_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 5.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r3_152.get("pi_advanced", false)) and int(r3_152.get("pi_after", -1)) == 1 and int(n3_152["pi"]) == 1 and not bool(r3_152.get("path_cleared", true)) and is_equal_approx(float(n3_152["x"]), 1.0), "npcWalk pi advance below pd 1.2 movement still toward first point")
	walk_reset152.call()
	nav_gx152[0] = 2.0
	var n4_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[1.0, 0.0]], "pg": [2.0, 0.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r4_152: Dictionary = game._npc_walk_v152(n4_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 2.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r4_152.get("path_cleared", false)) and n4_152["path"] == null and int(n4_152["pi"]) == 0 and is_equal_approx(float(n4_152["x"]), 1.0), "npcWalk last point path cleared below pd 1.2 movement still occurs pi stays")
	walk_reset152.call()
	nav_gx152[0] = 2.0
	var n5_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[9.0, 9.0]], "pg": [9.0, 9.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r5_152: Dictionary = game._npc_walk_v152(n5_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 2.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r5_152.get("line_called", false)) and not bool(r5_152.get("blocked", true)) and not bool(r5_152.get("nav42_tried", true)) and not bool(r5_152.get("astar_tried", true)) and String(r5_152.get("path_source", "")) == "direct" and n5_152["path"] == [[2.0, 0.0]] and walk_log152.has("line") and not walk_log152.has("astar") and not walk_log152.has("nav42"), "npcWalk pg stale recompute line false direct fallback no astar")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	nav42_ret152[0] = [[5.0, 0.0], [10.0, 0.0]]
	var n6_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r6_152: Dictionary = game._npc_walk_v152(n6_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, true, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(String(r6_152.get("path_source", "")) == "nav42" and not bool(r6_152.get("line_called", true)) and bool(r6_152.get("nav42_tried", false)) and not bool(r6_152.get("astar_tried", true)) and bool(r6_152.get("computed_path", false)) and n6_152["path"] == [[5.0, 0.0], [10.0, 0.0]], "npcWalk dd above 6 NAV42 path line skipped astar skipped")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	gather_add152.append([2.0, 0.0, 1.0])
	must_seq152.append(false)
	must_seq152.append(false)
	astar_ret152[0] = [[4.0, 0.0], [10.0, 0.0]]
	var n7_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r7_152: Dictionary = game._npc_walk_v152(n7_152, {"solid": [], "obst": [[0.0, 0.0, 1.0], [100.0, 0.0, 1.0]], "castle": {"x": 20.0, "z": 0.0, "R": 5.0}, "big": true, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, true, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	var ctx7_152: Dictionary = astar_ctx_cap152[0]
	expect(String(r7_152.get("path_source", "")) == "astar" and astar_obst_cap152[0] == [[0.0, 0.0, 1.0], [2.0, 0.0, 1.0]] and ctx7_152.get("ng", null) == [20.0, 0.0, 6.0] and not bool(ctx7_152.get("nk", true)) and ctx7_152.get("road", "bad") == null and walk_log152.has("nav42") and walk_log152.has("astar"), "npcWalk NAV42 null astar big filter ctx ng nk road exact")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	astar_ret152[0] = null
	var n8_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": {"x": 1.0}, "st": "wander", "mv": false, "atP": true, "spd": 0.0}
	var r8_152: Dictionary = game._npc_walk_v152(n8_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(String(r8_152.get("branch", "")) == "unreachable_clear" and bool(r8_152.get("poi_cleared", false)) and n8_152["poi"] == null and not bool(n8_152["atP"]) and n8_152["path"] == null and int(n8_152["pi"]) == 0 and not walk_log152.has("height") and not walk_log152.has("push") and not walk_log152.has("alerp"), "npcWalk unreachable astar null poi clear no movement calls pg pi unchanged")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	var n9_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": true, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": {"x": 1.0}, "st": "wander", "mv": false, "atP": true, "spd": 0.0}
	var r9_152: Dictionary = game._npc_walk_v152(n9_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(String(r9_152.get("path_source", "")) == "direct" and n9_152["poi"] == {"x": 1.0} and n9_152["path"] == [[10.0, 0.0]] and is_equal_approx(float(n9_152["x"]), 1.0), "npcWalk guard astar null direct fallback poi kept movement proceeds")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	var n10_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": {"x": 1.0}, "st": "flee", "mv": false, "atP": true, "spd": 0.0}
	var r10_152: Dictionary = game._npc_walk_v152(n10_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(String(r10_152.get("path_source", "")) == "direct" and n10_152["poi"] == {"x": 1.0} and n10_152["path"] == [[10.0, 0.0]] and String(r10_152.get("branch", "")) == "walk", "npcWalk flee astar null direct fallback poi kept")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	sdist_ret152[0] = 0.4
	sdist_sdnx152[0] = -1.0
	sdist_sdnz152[0] = 0.0
	var n11_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[10.0, 0.0]], "pg": [10.0, 0.0], "pi": 0, "face": 0.0, "sd": 2.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r11_152: Dictionary = game._npc_walk_v152(n11_152, {"solid": [[1.1, 0.0, 1.0]], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r11_152.get("hit", false)) and int(r11_152.get("sdist_calls", -1)) == 1 and is_equal_approx(float(n11_152["x"]), -0.1 / sqrt(3.25)) and is_equal_approx(float(n11_152["z"]), -1.8 / sqrt(3.25)), "npcWalk front deflect sd branch below ql 0.25 exact normalized step")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	must_seq152.append(true)
	must_seq152.append(true)
	gather_add152.append([1.1, 5.0, 1.0])
	sdist_ret152[0] = 0.4
	sdist_sdnx152[0] = 1.0
	sdist_sdnz152[0] = 0.0
	var n12_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[10.0, 0.0]], "pg": [10.0, 0.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r12_152: Dictionary = game._npc_walk_v152(n12_152, {"solid": [[1.1, 0.0, 1.0]], "obst": [], "castle": {"x": 20.0, "z": 0.0, "R": 5.0}, "big": false, "nav18": true}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, true, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(bool(r12_152.get("hit", false)) and int(r12_152.get("sdist_calls", -1)) == 1 and is_equal_approx(float(r12_152.get("ux", 0.0)), 1.0) and walk_log152.has("push2") and not walk_log152.has("push") and walk_log152.has("keepzone") and walk_log152.has("unstick") and walk_log152.has("keep"), "npcWalk ws5 lanes push2 keepzone unstick keep dot nonnegative no deflect")
	walk_reset152.call()
	nav_gx152[0] = 3.0
	height_ret152[0] = 0.2
	push_dx152[0] = 0.5
	var n13_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[3.0, 0.0]], "pg": [3.0, 0.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r13_152: Dictionary = game._npc_walk_v152(n13_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 3.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(not bool(r13_152.get("height_ok", true)) and is_equal_approx(float(n13_152["x"]), 0.5) and bool(n13_152["mv"]) and is_equal_approx(float(n13_152["spd"]), 2.0), "npcWalk height exactly 0.2 gate fails push still mutates mv spd set")
	walk_reset152.call()
	nav_gx152[0] = 10.0
	sdist_ret152[0] = "bad"
	var n14a_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[10.0, 0.0]], "pg": [10.0, 0.0], "pi": 0, "face": 0.3, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r14a_152: Dictionary = game._npc_walk_v152(n14a_152, {"solid": [[1.1, 0.0, 1.0]], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 10.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	walk_reset152.call()
	nav_gx152[0] = 3.0
	alerp_mode152[0] = "bad"
	var n14b_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[3.0, 0.0]], "pg": [3.0, 0.0], "pi": 0, "face": 0.3, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r14b_152: Dictionary = game._npc_walk_v152(n14b_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 3.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	expect(r14a_152.is_empty() and is_equal_approx(float(n14a_152["x"]), 0.0) and is_equal_approx(float(n14a_152["face"]), 0.3) and r14b_152.is_empty() and is_equal_approx(float(n14b_152["x"]), 1.0) and is_equal_approx(float(n14b_152["face"]), 0.3) and not bool(n14b_152["mv"]), "npcWalk invalid sdist and invalid alerp mid results empty earlier writes persist")
	walk_reset152.call()
	var base_n152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": null, "pg": null, "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var base_l152: Dictionary = {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}
	var base_s152: Dictionary = {"x": 0.0, "z": 0.0}
	var bad152: Array = []
	bad152.append(game._npc_walk_v152("bad", base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, "bad", base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, "bad", 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, {"z": 0.0}, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"obst": []}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"solid": "bad", "obst": []}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"solid": [[1.0, 2.0]], "obst": []}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"solid": ["bad"], "obst": []}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"solid": [], "obst": [[1.0, "bad", 1.0]]}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"solid": [], "obst": [], "castle": {"x": 0.0, "z": 0.0}}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, {"solid": [], "obst": [], "castle": "bad"}, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, INF, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, -1.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, INF, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, 1, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, "yes", walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152({"x": 0.0, "z": 0.0, "path": [[1.0, 0.0]], "pg": ["bad", 0.0], "pi": 0}, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152({"x": 0.0, "z": 0.0, "path": [[1.0, 0.0]], "pg": [1.0, 0.0], "pi": 0.5}, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152({"x": 0.0, "z": 0.0, "path": [[1.0, 0.0]], "pg": [1.0, 0.0], "pi": -1}, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152({"x": 0.0, "z": 0.0, "path": [["bad", 0.0]], "pg": [1.0, 0.0], "pi": 0}, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, Callable(), walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, Callable(), walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, Callable(), walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, Callable(), walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, Callable(), walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, Callable(), walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, Callable(), walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, Callable(), walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, Callable(), walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, Callable(), walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, Callable(), walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, Callable(), walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, Callable(), walk_keep_cb152, walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, Callable(), walk_alerp_cb152))
	bad152.append(game._npc_walk_v152(base_n152, base_l152, base_s152, 0.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, Callable()))
	var bad_ok152: bool = true
	for b152 in bad152:
		if not (b152 is Dictionary) or not (b152 as Dictionary).is_empty():
			bad_ok152 = false
	expect(bad_ok152 and walk_log152.is_empty(), "npcWalk invalid matrix all empty no counterpart calls")
	walk_reset152.call()
	nav_gx152[0] = 3.0
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var n16_152: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "path": [[3.0, 0.0]], "pg": [3.0, 0.0], "pi": 0, "face": 0.0, "sd": 1.0, "poi": null, "st": "wander", "mv": false, "atP": false, "spd": 0.0}
	var r16_152: Dictionary = game._npc_walk_v152(n16_152, {"solid": [], "obst": [], "castle": null, "big": false, "nav18": false}, {"x": 0.0, "z": 0.0}, 3.0, 0.0, 2.0, 0.5, false, false, walk_gather_cb152, walk_nav_cb152, walk_must_cb152, walk_exit_cb152, walk_line_cb152, walk_nav42_cb152, walk_astar_cb152, walk_height_cb152, walk_sdist_cb152, walk_push_cb152, walk_push2_cb152, walk_keepzone_cb152, walk_unstick_cb152, walk_keep_cb152, walk_alerp_cb152)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and bool(r16_152.get("applied", false)) and String(r16_152.get("branch", "")) == "walk", "npcWalk run restoration OFF preset_pop 0.7 exercise unchanged")

	# Batch 153 (#11 slice 45): source
	# part-001:3608-3624 pickPOI over caller
	# npc and location records with caller
	# badGoal and random counterparts. FK37 and
	# npcGoal onward and production wiring not
	# migrated, no production caller, no switch
	# lifted.
	var poi_rng_seq153: Array = []
	var poi_rng_log153: Array = []
	var poi_bad_log153: Array = []
	var poi_bad_set153: Array = []
	var poi_bad_mode153: Array = ["set"]
	var poi_rng_cb153 := func():
		if poi_rng_seq153.size() > 0:
			var pv153 = poi_rng_seq153.pop_front()
			poi_rng_log153.append(pv153)
			return pv153
		poi_rng_log153.append(0.0)
		return 0.0
	var poi_bad_cb153 := func(bx153, bz153):
		poi_bad_log153.append([bx153, bz153])
		if String(poi_bad_mode153[0]) == "bad":
			return "bad"
		return poi_bad_set153.has(bx153)
	var poi_reset153 := func():
		poi_rng_seq153.clear()
		poi_rng_log153.clear()
		poi_bad_log153.clear()
		poi_bad_set153.clear()
		poi_bad_mode153[0] = "set"
	poi_reset153.call()
	var n1_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 200.0, "z": 0.0}, "home": {"door": [11.0, 22.0]}, "farmer": true, "homeWork": false, "job": "مزارع"}
	var r1_153: Dictionary = game._pick_poi_v153(n1_153, {"big": true, "castle": null, "poi": {"field": [], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 18.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(bool(r1_153.get("applied", false)) and String(r1_153.get("branch", "")) == "farmer_evening_door" and r1_153.get("poi", {}) == {"x": 11.0, "z": 22.0, "type": "plaza"} and int(r1_153.get("rng_calls", -1)) == 0 and poi_rng_log153.is_empty(), "pickPOI big farmer evening far door plaza no random draw")
	poi_reset153.call()
	poi_rng_seq153.append(0.99)
	var n2_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 200.0, "z": 0.0}, "home": {"door": [11.0, 22.0]}, "farmer": true, "homeWork": false, "job": "مزارع"}
	var r2_153: Dictionary = game._pick_poi_v153(n2_153, {"big": true, "castle": null, "poi": {"field": [{"x": 10.0, "z": 0.0, "type": "field"}, {"x": 20.0, "z": 0.0, "type": "field"}, {"x": 30.0, "z": 0.0, "type": "field"}], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 9.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r2_153.get("branch", "")) == "farmer_field" and r2_153.get("poi", {}) == {"x": 30.0, "z": 0.0, "type": "field"} and int(r2_153.get("rng_calls", -1)) == 1 and poi_rng_log153.size() == 1, "pickPOI big farmer morning field index 2 one random draw")
	poi_reset153.call()
	poi_rng_seq153.append(0.75)
	poi_rng_seq153.append(0.25)
	var n3_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [10.0, 20.0]}, "farmer": false, "homeWork": true, "job": ""}
	var r3_153: Dictionary = game._pick_poi_v153(n3_153, {"big": true, "castle": null, "poi": {"field": [], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 9.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r3_153.get("branch", "")) == "home_work" and r3_153.get("poi", {}) == {"x": 12.0, "z": 18.0, "type": "wood"} and int(r3_153.get("rng_calls", -1)) == 2, "pickPOI big homeWork morning door offsets wood two draws x then z")
	poi_reset153.call()
	poi_rng_seq153.append(0.5)
	poi_rng_seq153.append(0.5)
	var n4_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": true, "homeWork": true, "job": "مزارع"}
	var r4_153: Dictionary = game._pick_poi_v153(n4_153, {"big": true, "castle": null, "poi": {"field": [], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 9.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r4_153.get("branch", "")) == "home_work" and r4_153.get("poi", {}) == {"x": 0.0, "z": 0.0, "type": "wood"} and int(r4_153.get("rng_calls", -1)) == 2, "pickPOI big farmer morning empty field falls through to homeWork")
	poi_reset153.call()
	poi_rng_seq153.append(0.1)
	var n5_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": "نجّار"}
	var r5_153: Dictionary = game._pick_poi_v153(n5_153, {"big": false, "castle": null, "poi": {"field": [{"x": 99.0, "z": 0.0, "type": "field"}], "plaza": [], "wood": [{"x": 20.0, "z": 0.0, "type": "wood"}], "well": [], "cross": [], "bench": [{"x": 30.0, "z": 0.0, "type": "bench"}], "stall": []}}, 10.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r5_153.get("branch", "")) == "weighted" and String(r5_153.get("band", "")) == "workday" and String(r5_153.get("work_key", "")) == "wood" and bool(r5_153.get("wood_job", false)) and is_equal_approx(float(r5_153.get("tot", 0.0)), 6.7) and r5_153.get("poi", {}) == {"x": 20.0, "z": 0.0, "type": "wood"} and int(r5_153.get("tries", -1)) == 1 and int(r5_153.get("w_size", -1)) == 2, "pickPOI nonbig wood job workday weighted picks wood tot 6.7")
	poi_reset153.call()
	poi_rng_seq153.append(0.1)
	poi_rng_seq153.append(0.9)
	var n6_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r6_153: Dictionary = game._pick_poi_v153(n6_153, {"big": false, "castle": null, "poi": {"field": [{"x": 2.0, "z": 0.0, "type": "field"}, {"x": 20.0, "z": 0.0, "type": "field"}], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 10.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r6_153.get("branch", "")) == "weighted" and int(r6_153.get("tries", -1)) == 2 and int(r6_153.get("rng_calls", -1)) == 2 and r6_153.get("poi", {}) == {"x": 20.0, "z": 0.0, "type": "field"}, "pickPOI sampling retry first pick within 5 then far pick tries 2")
	poi_reset153.call()
	poi_bad_set153.append(30.0)
	poi_rng_seq153.append(0.1)
	var n7_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r7_153: Dictionary = game._pick_poi_v153(n7_153, {"big": true, "castle": {"x": 50.0, "z": 0.0, "R": 10.0}, "poi": {"field": [], "plaza": [{"x": 10.0, "z": 0.0, "type": "plaza"}, {"x": 200.0, "z": 0.0, "type": "plaza"}, {"x": 50.0, "z": 0.0, "type": "plaza"}, {"x": 30.0, "z": 0.0, "type": "plaza"}, {"x": 20.0, "z": 0.0, "type": "plaza"}], "wood": [], "well": [], "cross": [], "bench": [{"x": 60.0, "z": 0.0, "type": "bench"}], "stall": []}}, 20.0, true, poi_bad_cb153, poi_rng_cb153)
	expect(String(r7_153.get("branch", "")) == "weighted" and String(r7_153.get("band", "")) == "late" and is_equal_approx(float(r7_153.get("tot", 0.0)), 3.0) and int(r7_153.get("w_size", -1)) == 2 and int(r7_153.get("badgoal_calls", -1)) == 3 and r7_153.get("poi", {}) == {"x": 10.0, "z": 0.0, "type": "plaza"} and poi_bad_log153 == [[10.0, 0.0], [30.0, 0.0], [20.0, 0.0]], "pickPOI big filter distance castle badgoal short circuit weight filtered length log exact")
	poi_reset153.call()
	poi_rng_seq153.append(0.9)
	var n8_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r8_153: Dictionary = game._pick_poi_v153(n8_153, {"big": false, "castle": null, "poi": {"field": [], "plaza": [{"x": 30.0, "z": 0.0, "type": "plaza"}], "wood": [], "well": [{"x": 40.0, "z": 0.0, "type": "well"}], "cross": [], "bench": [{"x": 20.0, "z": 0.0, "type": "bench"}], "stall": []}}, 12.5, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r8_153.get("band", "")) == "lunch" and r8_153.get("poi", {}) == {"x": 40.0, "z": 0.0, "type": "well"} and is_equal_approx(float(r8_153.get("tot", 0.0)), 8.0), "pickPOI lunch band weights bench plaza well picks well")
	poi_reset153.call()
	poi_rng_seq153.append(0.5)
	var n9_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r9_153: Dictionary = game._pick_poi_v153(n9_153, {"big": false, "castle": null, "poi": {"field": [], "plaza": [{"x": 20.0, "z": 0.0, "type": "plaza"}], "wood": [], "well": [{"x": 30.0, "z": 0.0, "type": "well"}], "cross": [{"x": 40.0, "z": 0.0, "type": "cross"}], "bench": [], "stall": []}}, 3.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r9_153.get("band", "")) == "night" and r9_153.get("poi", {}) == {"x": 30.0, "z": 0.0, "type": "well"} and is_equal_approx(float(r9_153.get("tot", 0.0)), 7.0), "pickPOI night band weights plaza well cross picks well")
	poi_reset153.call()
	poi_rng_seq153.append(0.9)
	var n10_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r10_153: Dictionary = game._pick_poi_v153(n10_153, {"big": false, "castle": null, "poi": {"field": [{"x": 30.0, "z": 0.0, "type": "field"}], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": [{"x": 20.0, "z": 0.0, "type": "stall"}]}}, 18.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r10_153.get("band", "")) == "evening" and String(r10_153.get("work_key", "")) == "field" and r10_153.get("poi", {}) == {"x": 30.0, "z": 0.0, "type": "field"} and is_equal_approx(float(r10_153.get("tot", 0.0)), 5.0) and int(r10_153.get("w_size", -1)) == 2, "pickPOI evening band stall then work picks field tot 5")
	poi_reset153.call()
	for fv153 in [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.5, 0.75]:
		poi_rng_seq153.append(fv153)
	var n11_153: Dictionary = {"x": 5.0, "z": 5.0, "v": {"x": 100.0, "z": 200.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r11_153: Dictionary = game._pick_poi_v153(n11_153, {"big": false, "castle": null, "poi": {"field": [], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 10.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r11_153.get("branch", "")) == "fallback" and r11_153.get("poi", {}) == {"x": 100.0, "z": 203.0, "type": "plaza"} and int(r11_153.get("rng_calls", -1)) == 8 and int(r11_153.get("tries", -1)) == 6 and int(r11_153.get("w_size", -1)) == 0, "pickPOI fallback nonbig empty weights six tries plus two draws centre v")
	poi_reset153.call()
	for fv153b in [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.5, 0.5]:
		poi_rng_seq153.append(fv153b)
	var n12_153: Dictionary = {"x": 7.0, "z": 8.0, "v": {"x": 100.0, "z": 200.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var r12_153: Dictionary = game._pick_poi_v153(n12_153, {"big": true, "castle": null, "poi": {"field": [], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}, 3.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(String(r12_153.get("branch", "")) == "fallback" and String(r12_153.get("band", "")) == "night" and r12_153.get("poi", {}) == {"x": 7.0, "z": 8.0, "type": "plaza"} and int(r12_153.get("rng_calls", -1)) == 8 and int(r12_153.get("tries", -1)) == 6, "pickPOI fallback big empty weights centre npc position not v")
	poi_reset153.call()
	var base_n153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": ""}
	var base_l153: Dictionary = {"big": false, "castle": null, "poi": {"field": [], "plaza": [], "wood": [], "well": [], "cross": [], "bench": [], "stall": []}}
	var bad153: Array = []
	bad153.append(game._pick_poi_v153("bad", base_l153, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, "bad", 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, base_l153, INF, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, base_l153, 10.0, "yes", poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, base_l153, 10.0, false, Callable(), poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, base_l153, 10.0, false, poi_bad_cb153, Callable()))
	bad153.append(game._pick_poi_v153({"x": 0.0, "z": 0.0, "home": {"door": [0.0, 0.0]}}, base_l153, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [INF, 0.0]}}, base_l153, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": 1}, base_l153, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "job": 5}, base_l153, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, {"big": false}, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, {"big": false, "poi": "bad"}, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, {"big": 1, "poi": {"field": []}}, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, {"big": false, "poi": {"field": "bad"}}, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, {"big": false, "poi": {"field": [{"x": "bad", "z": 0.0, "type": "field"}]}}, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	bad153.append(game._pick_poi_v153(base_n153, {"big": false, "castle": {"x": 0.0, "z": 0.0}, "poi": {"field": []}}, 10.0, false, poi_bad_cb153, poi_rng_cb153))
	var bad_ok153: bool = true
	for b153 in bad153:
		if not (b153 is Dictionary) or not (b153 as Dictionary).is_empty():
			bad_ok153 = false
	expect(bad_ok153 and poi_rng_log153.is_empty() and poi_bad_log153.is_empty(), "pickPOI invalid matrix all empty no counterpart calls")
	poi_reset153.call()
	poi_rng_seq153.append("bad")
	var r14a_153: Dictionary = game._pick_poi_v153({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": true}, {"big": true, "castle": null, "poi": {"field": [{"x": 10.0, "z": 0.0, "type": "field"}]}}, 9.0, false, poi_bad_cb153, poi_rng_cb153)
	var inv_rng_a153: bool = r14a_153.is_empty() and poi_rng_log153.size() == 1
	poi_reset153.call()
	poi_rng_seq153.append(2.0)
	var r14b_153: Dictionary = game._pick_poi_v153(base_n153, {"big": false, "castle": null, "poi": {"field": [{"x": 20.0, "z": 0.0, "type": "field"}]}}, 10.0, false, poi_bad_cb153, poi_rng_cb153)
	expect(inv_rng_a153 and r14b_153.is_empty() and poi_rng_log153.size() == 1 and is_equal_approx(float(poi_rng_log153[0]), 2.0), "pickPOI invalid random results string and out of range both empty after one call each")
	poi_reset153.call()
	poi_bad_mode153[0] = "bad"
	var r15_153: Dictionary = game._pick_poi_v153(base_n153, {"big": true, "castle": null, "poi": {"field": [], "plaza": [{"x": 10.0, "z": 0.0, "type": "plaza"}]}}, 20.0, true, poi_bad_cb153, poi_rng_cb153)
	expect(r15_153.is_empty() and poi_bad_log153.size() == 1 and poi_bad_log153[0] == [10.0, 0.0], "pickPOI invalid badgoal result empty after exactly one call")
	poi_reset153.call()
	poi_rng_seq153.append(0.1)
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var n16_153: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "farmer": false, "homeWork": false, "job": "نجّار"}
	var r16_153: Dictionary = game._pick_poi_v153(n16_153, {"big": false, "castle": null, "poi": {"field": [], "plaza": [], "wood": [{"x": 20.0, "z": 0.0, "type": "wood"}], "well": [], "cross": [], "bench": [], "stall": []}}, 10.0, false, poi_bad_cb153, poi_rng_cb153)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(game.preset_pop, 0.7) and game.renderer_preset_apply_enabled == false and String(r16_153.get("branch", "")) == "weighted" and r16_153.get("poi", {}) == {"x": 20.0, "z": 0.0, "type": "wood"}, "pickPOI run restoration OFF preset_pop 0.7 exercise unchanged")

	# Batch 154 (#11 slice 46): source part-001:3625-3653 FK37 and
	# npcGoal over caller npc/location/player records with caller
	# rng/pick/badGoal/repick/inEst/sd counterparts. animNPC onward
	# and production wiring not migrated, no production caller, no
	# switch lifted.
	var goal_rng_seq154: Array = []
	var goal_rng_log154: Array = []
	var goal_pick_log154: Array = []
	var goal_pick_ret154: Array = [{"x": 40.0, "z": 50.0, "type": "field"}]
	var goal_bad_log154: Array = []
	var goal_bad_set154: Array = []
	var goal_bad_mode154: Array = ["set"]
	var goal_repick_log154: Array = []
	var goal_inest_seq154: Array = []
	var goal_inest_log154: Array = []
	var goal_inest_mode154: Array = ["seq"]
	var goal_sd_seq154: Array = []
	var goal_sd_log154: Array = []
	var goal_sd_default154: Array = [10.0]
	var goal_rng_cb154 := func():
		if goal_rng_seq154.size() > 0:
			var gv154 = goal_rng_seq154.pop_front()
			goal_rng_log154.append(gv154)
			return gv154
		goal_rng_log154.append(0.0)
		return 0.0
	var goal_pick_cb154 := func(npc_arg154):
		goal_pick_log154.append("pick")
		return goal_pick_ret154[0]
	var goal_bad_cb154 := func(bx154, bz154):
		goal_bad_log154.append([bx154, bz154])
		if String(goal_bad_mode154[0]) == "bad":
			return "bad"
		return goal_bad_set154.has(bx154)
	var goal_repick_cb154 := func(npc_arg154, pick_arg154):
		goal_repick_log154.append([typeof(pick_arg154) == TYPE_CALLABLE, npc_arg154.get("x", null)])
		npc_arg154["poi"] = {"x": 500.0, "z": 500.0, "type": "field"}
		npc_arg154["tx"] = 501.0
		npc_arg154["tz"] = 502.0
		npc_arg154["atP"] = false
	var goal_inest_cb154 := func(ix154, iz154, ir154):
		goal_inest_log154.append([ix154, iz154, ir154])
		if String(goal_inest_mode154[0]) == "bad":
			return "bad"
		if goal_inest_seq154.size() > 0:
			return goal_inest_seq154.pop_front()
		return false
	var goal_sd_cb154 := func(sx154, sz154):
		goal_sd_log154.append([sx154, sz154])
		if goal_sd_seq154.size() > 0:
			return goal_sd_seq154.pop_front()
		return float(goal_sd_default154[0])
	var goal_reset154 := func():
		goal_rng_seq154.clear()
		goal_rng_log154.clear()
		goal_pick_log154.clear()
		goal_pick_ret154[0] = {"x": 40.0, "z": 50.0, "type": "field"}
		goal_bad_log154.clear()
		goal_bad_set154.clear()
		goal_bad_mode154[0] = "set"
		goal_repick_log154.clear()
		goal_inest_seq154.clear()
		goal_inest_log154.clear()
		goal_inest_mode154[0] = "seq"
		goal_sd_seq154.clear()
		goal_sd_log154.clear()
		goal_sd_default154[0] = 10.0
	goal_reset154.call()
	var base_loc154: Dictionary = {"big": false, "gatePos": [[100.0, 0.0]], "patrol": [10.0, 20.0], "gates": [{"x": 140.0, "z": 0.0, "a": 0.0}]}
	var base_player154: Dictionary = {"x": 0.0, "z": 0.0}
	var goal_base_call154 := func(n_arg154, l_arg154, p_arg154, t_arg154):
		return game._npc_goal_v154(n_arg154, l_arg154, p_arg154, t_arg154, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	goal_reset154.call()
	goal_rng_seq154.append(0.5)
	var gn1_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [1.0, 2.0]}, "guard": true, "castleG": true, "post": [10.0, 20.0], "gface": 0.7, "sd": 1.0, "stT": 0.0}
	var gr1_154: Dictionary = game._npc_goal_v154(gn1_154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	goal_reset154.call()
	var gn1b_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [1.0, 2.0]}, "guard": true, "castleG": true, "post": [10.0, 20.0], "gface": 0.7, "sd": -1.0, "stT": 2.0}
	var gr1b_154: Dictionary = game._npc_goal_v154(gn1b_154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(game._fk37_constants_v154() == {"R": 1.6, "V": 1.2, "W": 1.2} and String(gr1_154.get("branch", "")) == "guard_castle_post" and String(gr1_154.get("kind", "")) == "post" and is_equal_approx(float(gr1_154.get("tx", 0.0)), 8.4) and is_equal_approx(float(gr1_154.get("tz", 0.0)), 20.0) and is_equal_approx(float(gr1_154.get("face", -1.0)), 0.7) and is_equal_approx(float(gn1_154["sd"]), -1.0) and is_equal_approx(float(gn1_154["stT"]), 5.5) and int(gr1_154.get("rng_calls", -1)) == 1 and String(gr1b_154.get("branch", "")) == "guard_castle_post" and is_equal_approx(float(gr1b_154.get("tx", 0.0)), 8.4) and is_equal_approx(float(gn1b_154["sd"]), -1.0) and int(gr1b_154.get("rng_calls", -1)) == 0 and goal_rng_log154.is_empty(), "npcGoal FK37 constants and castle guard refresh flips sd stT 5.5 then post offset, no refresh keeps sd")
	goal_reset154.call()
	goal_rng_seq154.append(0.5)
	var gn2_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 110.0, "z": 0.0}, "home": {"door": [1.0, 2.0]}, "guard": true, "gate": true, "shift": 0, "slot": 0, "gface": 0.2, "sd": -1.0, "stT": 0.0}
	var gr2_154: Dictionary = game._npc_goal_v154(gn2_154, {"big": false, "gatePos": [[100.0, 0.0], [200.0, 0.0]]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr2_154.get("branch", "")) == "guard_gate_post" and is_equal_approx(float(gr2_154.get("tx", 0.0)), 100.0) and is_equal_approx(float(gr2_154.get("tz", 0.0)), 0.0) and is_equal_approx(float(gn2_154["sd"]), 1.0) and is_equal_approx(float(gn2_154["stT"]), 4.5) and int(gr2_154.get("rng_calls", -1)) == 1, "npcGoal gate guard on shift refresh flips to positive sd k zero at gatePos slot")
	goal_reset154.call()
	var gn3_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 110.0, "z": 0.0}, "home": {"door": [1.0, 2.0]}, "guard": true, "gate": true, "shift": 0, "slot": 0, "gface": 0.2, "sd": -2.0, "stT": 3.0}
	var gr3_154: Dictionary = game._npc_goal_v154(gn3_154, {"big": false, "gatePos": [[100.0, 0.0]]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr3_154.get("branch", "")) == "guard_gate_post" and is_equal_approx(float(gr3_154.get("tx", 0.0)), 103.6) and is_equal_approx(float(gr3_154.get("tz", 0.0)), 0.0) and int(gr3_154.get("rng_calls", -1)) == 0 and goal_rng_log154.is_empty(), "npcGoal gate guard negative sd no refresh offset 3.6 toward village normalized")
	goal_reset154.call()
	goal_inest_seq154.append(false)
	var gn4a_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0, "city": true}, "home": {"door": [1.0, 2.0]}, "guard": true, "slot": 0, "pa": 0.0, "stT": 0.0, "pt": [0.0, 0.0]}
	var gr4a_154: Dictionary = game._npc_goal_v154(gn4a_154, {"big": false, "patrol": [10.0, 20.0]}, base_player154, 10.0, 0.0, true, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn4a_pt154: Array = gn4a_154.get("pt", [])
	var p4a154: bool = String(gr4a_154.get("branch", "")) == "guard_patrol" and String(gr4a_154.get("kind", "")) == "wander" and is_equal_approx(float(gn4a_154["pa"]), 0.5) and gn4a_pt154.size() == 2 and is_equal_approx(float(gn4a_pt154[0]), cos(0.5) * 10.0) and is_equal_approx(float(gn4a_pt154[1]), sin(0.5) * 10.0) and is_equal_approx(float(gn4a_154["stT"]), 5.0) and int(gr4a_154.get("inest_calls", -1)) == 1 and int(gr4a_154.get("sd_calls", -1)) == 1 and int(gr4a_154.get("rng_calls", -1)) == 0
	goal_reset154.call()
	var gn4b_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0, "city": true}, "home": {"door": [1.0, 2.0]}, "guard": true, "slot": 0, "pa": 1.0, "stT": 3.0, "pt": [3.0, 4.0]}
	var gr4b_154: Dictionary = game._npc_goal_v154(gn4b_154, {"big": false, "patrol": [10.0, 20.0]}, base_player154, 10.0, 0.0, true, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn4c_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0, "city": true}, "home": {"door": [1.0, 2.0]}, "guard": true, "gate": true, "shift": 0, "slot": 0, "pa": 1.0, "stT": 3.0, "pt": [3.0, 4.0]}
	var gr4c_154: Dictionary = game._npc_goal_v154(gn4c_154, {"big": false, "patrol": [10.0, 20.0], "gatePos": [[100.0, 0.0]]}, base_player154, 20.0, 0.0, true, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(p4a154 and String(gr4b_154.get("branch", "")) == "guard_patrol" and is_equal_approx(float(gr4b_154.get("tx", 0.0)), 3.0) and is_equal_approx(float(gr4b_154.get("tz", 0.0)), 4.0) and int(gr4b_154.get("inest_calls", -1)) == 0 and String(gr4c_154.get("branch", "")) == "guard_patrol" and is_equal_approx(float(gr4c_154.get("tx", 0.0)), 3.0) and goal_inest_log154.is_empty() and goal_sd_log154.is_empty(), "npcGoal patrol refresh pa step pt stT5 with inEst then sd checks, no-refresh and off-shift gate guard return preset pt")
	goal_reset154.call()
	goal_inest_seq154.append(true)
	goal_inest_seq154.append(true)
	goal_inest_seq154.append(false)
	var gn5_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0, "city": true}, "home": {"door": [1.0, 2.0]}, "guard": true, "slot": 0, "pa": 0.0, "stT": 0.0, "pt": [0.0, 0.0]}
	var gr5_154: Dictionary = game._npc_goal_v154(gn5_154, {"big": false, "patrol": [10.0, 20.0]}, base_player154, 10.0, 0.0, true, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr5_154.get("branch", "")) == "guard_patrol" and is_equal_approx(float(gn5_154["pa"]), 0.9) and is_equal_approx(float(gr5_154.get("tx", 0.0)), cos(0.9) * 10.0) and is_equal_approx(float(gr5_154.get("tz", 0.0)), sin(0.9) * 10.0) and int(gr5_154.get("inest_calls", -1)) == 3 and int(gr5_154.get("sd_calls", -1)) == 0 and goal_sd_log154.is_empty() and is_equal_approx(float(gn5_154["stT"]), 5.0), "npcGoal patrol retry loop inEst true twice advances pa 0.2 each and sd skipped while inEst true and npck off")
	goal_reset154.call()
	var gn6_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "fruit", "keeper": [10.0, 0.0], "lat": [1.0, 0.0], "face": 0.3, "r37": [[20.0, 5.0]]}, "lock37": false, "rt37": null}
	var gr6_154: Dictionary = game._npc_goal_v154(gn6_154, base_loc154, {"x": 10.0, "z": 0.0}, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr6_154.get("branch", "")) == "fruit_entry_post" and String(gr6_154.get("kind", "")) == "post" and is_equal_approx(float(gr6_154.get("tx", 0.0)), 20.0) and is_equal_approx(float(gr6_154.get("tz", 0.0)), 5.0) and is_equal_approx(float(gr6_154.get("face", -1.0)), 0.3) and int(gn6_154.get("fk37", -1)) == 1 and int(gr6_154.get("fk37", -1)) == 1 and int(gr6_154.get("rng_calls", -1)) == 0, "npcGoal fruit keeper open near player unlocked returns r37 entry post fk37 1 face fallback")
	goal_reset154.call()
	var gn7a_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "fruit", "keeper": [10.0, 0.0], "lat": [1.0, 0.0], "face": 0.3}, "lock37": true, "rt37": [1.0, 2.0]}
	var gr7a_154: Dictionary = game._npc_goal_v154(gn7a_154, base_loc154, {"x": 1000.0, "z": 0.0}, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	goal_reset154.call()
	var gn7b_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "fruit", "keeper": [10.0, 0.0], "lat": [1.0, 0.0], "face": 0.3}, "lock37": false, "rt37": null}
	var gr7b_154: Dictionary = game._npc_goal_v154(gn7b_154, base_loc154, {"x": 10.0, "z": 0.0}, 20.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr7a_154.get("branch", "")) == "fruit_keeper_post" and is_equal_approx(float(gr7a_154.get("tx", 0.0)), 10.0) and int(gn7a_154.get("fk37", -1)) == 1 and bool(gn7a_154.get("lock37", true)) == false and gn7a_154.get("rt37", "x") == null and String(gr7b_154.get("branch", "")) == "fruit_home_sleep" and String(gr7b_154.get("kind", "")) == "sleep" and is_equal_approx(float(gr7b_154.get("tx", 0.0)), 7.0) and is_equal_approx(float(gr7b_154.get("tz", 0.0)), 8.0) and int(gn7b_154.get("fk37", -1)) == 2, "npcGoal fruit far player clears lock37 rt37 to keeper post, closed fruit home sleep fk37 2")
	goal_reset154.call()
	var gn8a_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}}
	var gr8a_154: Dictionary = game._npc_goal_v154(gn8a_154, base_loc154, base_player154, 23.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn8b_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}}
	var gr8b_154: Dictionary = game._npc_goal_v154(gn8b_154, base_loc154, base_player154, 10.0, 0.5, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr8a_154.get("branch", "")) == "night_sleep" and String(gr8a_154.get("kind", "")) == "sleep" and is_equal_approx(float(gr8a_154.get("tx", 0.0)), 7.0) and String(gr8b_154.get("branch", "")) == "rain_shelter" and String(gr8b_154.get("kind", "")) == "shelter" and is_equal_approx(float(gr8b_154.get("tz", 0.0)), 8.0) and int(gr8b_154.get("rng_calls", -1)) == 0, "npcGoal night returns home sleep and rain without shop returns home shelter")
	goal_reset154.call()
	goal_rng_seq154.append(0.5)
	var gn9a_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "general", "keeper": [10.0, 10.0], "lat": [0.0, 1.0], "nf": 1.1, "face": 9.0, "s20": false}, "sd": 1.0, "stT": 0.0}
	var gr9a_154: Dictionary = game._npc_goal_v154(gn9a_154, base_loc154, base_player154, 10.0, 0.9, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	goal_reset154.call()
	var gn9b_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "general", "keeper": [10.0, 10.0], "lat": [0.0, 1.0], "s20": true}, "sd": 1.0, "stT": 0.0}
	var gr9b_154: Dictionary = game._npc_goal_v154(gn9b_154, base_loc154, base_player154, 20.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn9c_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "general", "keeper": [10.0, 10.0], "lat": [0.0, 1.0], "s20": false}, "sd": 1.0, "stT": 0.0}
	var gr9c_154: Dictionary = game._npc_goal_v154(gn9c_154, base_loc154, base_player154, 20.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn9d_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "shop": {"type": "fruit", "keeper": [10.0, 0.0], "lat": [1.0, 0.0], "sway": 2.0, "face": 0.4}, "sd": 2.0, "stT": 5.0}
	var gr9d_154: Dictionary = game._npc_goal_v154(gn9d_154, base_loc154, {"x": 10.0, "z": 0.0}, 10.0, 0.0, false, false, true, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr9a_154.get("branch", "")) == "shop_sway_post" and is_equal_approx(float(gr9a_154.get("tx", 0.0)), 10.0) and is_equal_approx(float(gr9a_154.get("tz", 0.0)), 7.7) and is_equal_approx(float(gr9a_154.get("face", -1.0)), 1.1) and is_equal_approx(float(gn9a_154["sd"]), -1.0) and is_equal_approx(float(gn9a_154["stT"]), 4.5) and String(gr9b_154.get("branch", "")) == "shop_keeper_sleep" and is_equal_approx(float(gr9b_154.get("tx", 0.0)), 10.0) and int(gr9b_154.get("rng_calls", -1)) == 0 and String(gr9c_154.get("branch", "")) == "shop_home_sleep" and is_equal_approx(float(gr9c_154.get("tx", 0.0)), 7.0) and String(gr9d_154.get("branch", "")) == "shop_sway_post" and is_equal_approx(float(gr9d_154.get("tx", 0.0)), 14.0) and is_equal_approx(float(gr9d_154.get("face", -1.0)), 0.4) and not gn9d_154.has("fk37"), "npcGoal shop sway default 2.3 nf face despite rain, closed s20 keeper sleep, closed home sleep, fk37off fruit falls to generic sway")
	goal_reset154.call()
	goal_rng_seq154.append(0.75)
	goal_rng_seq154.append(0.25)
	var gn10_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}}
	var gr10_154: Dictionary = game._npc_goal_v154(gn10_154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr10_154.get("branch", "")) == "poi" and String(gr10_154.get("kind", "")) == "poi" and is_equal_approx(float(gr10_154.get("tx", 0.0)), 40.6) and is_equal_approx(float(gr10_154.get("tz", 0.0)), 49.4) and gn10_154.get("poi", {}) == {"x": 40.0, "z": 50.0, "type": "field"} and is_equal_approx(float(gn10_154["tx"]), 40.6) and is_equal_approx(float(gn10_154["tz"]), 49.4) and bool(gn10_154.get("atP", true)) == false and int(gr10_154.get("pick_calls", -1)) == 1 and int(gr10_154.get("rng_calls", -1)) == 2 and goal_pick_log154.size() == 1 and goal_bad_log154.is_empty(), "npcGoal absent poi assigns pickPOI copy jittered tx tz atP false and returns poi")
	goal_reset154.call()
	var gn11_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "poi": {"x": 7.0, "z": 8.0, "type": "field"}, "tx": 7.0, "tz": 8.0, "atP": true}
	var gr11_154: Dictionary = game._npc_goal_v154(gn11_154, base_loc154, base_player154, 10.0, 0.0, false, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr11_154.get("branch", "")) == "poi" and is_equal_approx(float(gr11_154.get("tx", 0.0)), 7.0) and is_equal_approx(float(gr11_154.get("tz", 0.0)), 8.0) and int(gr11_154.get("pick_calls", -1)) == 0 and int(gr11_154.get("rng_calls", -1)) == 0 and int(gr11_154.get("badgoal_calls", -1)) == 1 and goal_bad_log154 == [[7.0, 8.0]] and goal_repick_log154.is_empty() and bool(gn11_154.get("atP", false)) == true, "npcGoal present poi badGoal false keeps tx tz atP with one badgoal call")
	goal_reset154.call()
	goal_bad_set154.append(7.0)
	var gn12_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "poi": {"x": 7.0, "z": 8.0, "type": "field"}, "tx": 7.0, "tz": 8.0, "atP": true}
	var gr12_154: Dictionary = game._npc_goal_v154(gn12_154, base_loc154, base_player154, 10.0, 0.0, false, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr12_154.get("branch", "")) == "poi" and is_equal_approx(float(gr12_154.get("tx", 0.0)), 501.0) and is_equal_approx(float(gr12_154.get("tz", 0.0)), 502.0) and is_equal_approx(float(gn12_154["tx"]), 501.0) and (gn12_154.get("poi", {}) as Dictionary).get("x", 0.0) == 500.0 and int(gr12_154.get("repick_calls", -1)) == 1 and int(gr12_154.get("pick_calls", -1)) == 0 and goal_repick_log154.size() == 1 and bool((goal_repick_log154[0] as Array)[0]) == true, "npcGoal badGoal true repick with pick callable rewrites poi tx tz and final poi uses repicked target")
	goal_reset154.call()
	var gn13a_154: Dictionary = {"x": 140.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "farmer": true, "poi": {"x": 200.0, "z": 0.0, "type": "field"}, "tx": 200.0, "tz": 0.0}
	var gr13a_154: Dictionary = game._npc_goal_v154(gn13a_154, {"big": true, "gates": [{"x": 140.0, "z": 0.0, "a": 0.0}]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn13b_154: Dictionary = {"x": 160.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "farmer": true, "poi": {"x": 0.0, "z": 0.0, "type": "field"}, "tx": 0.0, "tz": 0.0}
	var gr13b_154: Dictionary = game._npc_goal_v154(gn13b_154, {"big": true, "gates": [{"x": 140.0, "z": 0.0, "a": 0.0}]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	goal_reset154.call()
	goal_sd_seq154.append(-1.0)
	goal_sd_seq154.append(5.0)
	var gn13c_154: Dictionary = {"x": 140.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "farmer": true, "poi": {"x": 200.0, "z": 0.0, "type": "field"}, "tx": 200.0, "tz": 0.0}
	var gr13c_154: Dictionary = game._npc_goal_v154(gn13c_154, {"big": true, "gates": [{"x": 140.0, "z": 0.0, "a": 180.0}, {"x": 0.0, "z": 140.0, "a": 90.0}]}, base_player154, 10.0, 0.0, false, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	expect(String(gr13a_154.get("branch", "")) == "farmer_gate_wander" and String(gr13a_154.get("gate_dir", "")) == "exit" and int(gr13a_154.get("gate_index", -1)) == 0 and is_equal_approx(float(gr13a_154.get("tx", 0.0)), 165.0) and is_equal_approx(float(gr13a_154.get("tz", 0.0)), 0.0) and int(gr13a_154.get("sd_calls", -1)) == 0 and String(gr13b_154.get("gate_dir", "")) == "enter" and is_equal_approx(float(gr13b_154.get("tx", 0.0)), 135.0) and String(gr13c_154.get("gate_dir", "")) == "exit" and int(gr13c_154.get("gate_index", -1)) == 1 and is_equal_approx(float(gr13c_154.get("tx", 0.0)), 0.0) and is_equal_approx(float(gr13c_154.get("tz", 0.0)), -140.0) and int(gr13c_154.get("sd_calls", -1)) == 2 and goal_sd_log154 == [[140.0, 0.0], [0.0, 140.0]], "npcGoal big farmer crossing exit out plus5, enter in minus5, and sd negative gate skipped choosing next gate")
	goal_reset154.call()
	var base_n154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "sd": 1.0, "stT": 5.0}
	var bad154: Array = []
	bad154.append(goal_base_call154.call("bad", base_loc154, base_player154, 10.0))
	bad154.append(goal_base_call154.call(base_n154, "bad", base_player154, 10.0))
	bad154.append(goal_base_call154.call(base_n154, base_loc154, base_player154, INF))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, "bad", 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, INF, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, "yes", false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, 1, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, "no", goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "home": {"door": [0.0, 0.0]}, "guard": false}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [INF, 0.0]}, "guard": false}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": 1}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": true, "castleG": true}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "slot": -1}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "shift": "0"}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "shop": {"type": "general", "keeper": "bad", "lat": [1.0, 0.0]}}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "shop": {"type": "general", "keeper": [1.0, 0.0]}}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, {"big": 1}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, {"gates": [{"x": 1.0, "z": 2.0}]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, {"patrol": [10.0]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, {"gatePos": ["bad"]}, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154({"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "poi": {"x": "bad", "z": 0.0}}, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, false, Callable(), goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, Callable(), goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, Callable(), goal_repick_cb154, goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, Callable(), goal_inest_cb154, goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, Callable(), goal_sd_cb154))
	bad154.append(game._npc_goal_v154(base_n154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, Callable()))
	var sent154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [0.0, 0.0]}, "guard": false, "sd": 3.0, "stT": 6.0}
	var sentr154: Dictionary = goal_base_call154.call(sent154, base_loc154, base_player154, INF)
	var bad_ok154: bool = true
	for bv154 in bad154:
		if typeof(bv154) != TYPE_DICTIONARY or not (bv154 as Dictionary).is_empty():
			bad_ok154 = false
	expect(bad_ok154 and sentr154.is_empty() and is_equal_approx(float(sent154["sd"]), 3.0) and is_equal_approx(float(sent154["stT"]), 6.0) and not sent154.has("poi") and not sent154.has("tx") and is_equal_approx(float(base_n154["sd"]), 1.0) and is_equal_approx(float(base_n154["stT"]), 5.0) and goal_rng_log154.is_empty() and goal_pick_log154.is_empty() and goal_bad_log154.is_empty() and goal_repick_log154.is_empty() and goal_inest_log154.is_empty() and goal_sd_log154.is_empty(), "npcGoal invalid matrix returns empty with no calls or writes and sentinel unchanged")
	goal_reset154.call()
	goal_rng_seq154.append("bad")
	var gn15a_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [1.0, 2.0]}, "guard": true, "castleG": true, "post": [10.0, 20.0], "gface": 0.7, "sd": 1.0, "stT": 0.0}
	var gr15a_154: Dictionary = game._npc_goal_v154(gn15a_154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var ok15a154: bool = gr15a_154.is_empty() and goal_rng_log154.size() == 1 and is_equal_approx(float(gn15a_154["sd"]), 1.0) and is_equal_approx(float(gn15a_154["stT"]), 0.0)
	goal_reset154.call()
	goal_rng_seq154.append(0.75)
	goal_rng_seq154.append(2.0)
	var gn15b_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}}
	var gr15b_154: Dictionary = game._npc_goal_v154(gn15b_154, base_loc154, base_player154, 10.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var ok15b154: bool = gr15b_154.is_empty() and goal_pick_log154.size() == 1 and goal_rng_log154.size() == 2 and gn15b_154.get("poi", {}) == {"x": 40.0, "z": 50.0, "type": "field"} and is_equal_approx(float(gn15b_154.get("tx", -1.0)), 40.6) and not gn15b_154.has("tz") and not gn15b_154.has("atP")
	goal_reset154.call()
	goal_bad_mode154[0] = "bad"
	var gn15c_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}, "poi": {"x": 7.0, "z": 8.0, "type": "field"}, "tx": 7.0, "tz": 8.0, "atP": true}
	var gr15c_154: Dictionary = game._npc_goal_v154(gn15c_154, base_loc154, base_player154, 10.0, 0.0, false, true, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var ok15c154: bool = gr15c_154.is_empty() and goal_bad_log154 == [[7.0, 8.0]] and goal_repick_log154.is_empty()
	goal_reset154.call()
	goal_inest_mode154[0] = "bad"
	var gn15d_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0, "city": true}, "home": {"door": [1.0, 2.0]}, "guard": true, "slot": 0, "pa": 0.0, "stT": 0.0, "pt": [0.0, 0.0]}
	var gr15d_154: Dictionary = game._npc_goal_v154(gn15d_154, {"big": false, "patrol": [10.0, 20.0]}, base_player154, 10.0, 0.0, true, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	var gn15d_pt154: Array = gn15d_154.get("pt", [])
	var ok15d154: bool = gr15d_154.is_empty() and goal_inest_log154.size() == 1 and goal_sd_log154.is_empty() and is_equal_approx(float(gn15d_154["pa"]), 0.5) and gn15d_pt154.size() == 2 and is_equal_approx(float(gn15d_154["stT"]), 0.0)
	expect(ok15a154 and ok15b154 and ok15c154 and ok15d154, "npcGoal invalid mid results rng badgoal inEst return empty with documented partial writes not rolled back")
	goal_reset154.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var gn16_154: Dictionary = {"x": 0.0, "z": 0.0, "v": {"x": 0.0, "z": 0.0}, "home": {"door": [7.0, 8.0]}}
	var gr16_154: Dictionary = game._npc_goal_v154(gn16_154, base_loc154, base_player154, 23.0, 0.0, false, false, false, goal_rng_cb154, goal_pick_cb154, goal_bad_cb154, goal_repick_cb154, goal_inest_cb154, goal_sd_cb154)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(gr16_154.get("branch", "")) == "night_sleep", "npcGoal exercised with preset_pop on and off restores renderer off and preset 0.7")

	# Batch 155 (#11 slice 47): source part-001:3654 animNPC dispatch
	# over caller npc record with caller glb/rig/npc animation
	# counterparts. NPC_GAIT and glbPlay/glbAnim onward and
	# production wiring not migrated, no production caller, no
	# switch lifted.
	var anim_glb_log155: Array = []
	var anim_rig_log155: Array = []
	var anim_npc_log155: Array = []
	var anim_mode155: Array = ["null"]
	var anim_glb_cb155 := func(n_arg155, dt_arg155, d_arg155):
		anim_glb_log155.append([n_arg155.get("x", null), dt_arg155, d_arg155])
		if String(anim_mode155[0]) == "mutate":
			n_arg155["anim_seen155"] = true
			return "ret155"
		return null
	var anim_rig_cb155 := func(n_arg155, dt_arg155, d_arg155):
		anim_rig_log155.append([n_arg155.get("x", null), dt_arg155, d_arg155])
		if String(anim_mode155[0]) == "dict":
			return {"r": 1}
		return null
	var anim_npc_cb155 := func(n_arg155, dt_arg155, d_arg155):
		anim_npc_log155.append([n_arg155.get("x", null), dt_arg155, d_arg155])
		if String(anim_mode155[0]) == "str":
			return "x"
		return null
	var anim_reset155 := func():
		anim_glb_log155.clear()
		anim_rig_log155.clear()
		anim_npc_log155.clear()
		anim_mode155[0] = "null"
	anim_reset155.call()
	var an1_155: Dictionary = {"x": 7.0, "gm": {"key": "g"}, "rb": {"Hips": {}}}
	var ar1_155: Dictionary = game._anim_npc_v155(an1_155, 0.25, 13.5, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar1_155.get("branch", "")) == "glb" and anim_glb_log155 == [[7.0, 0.25, 13.5]] and anim_rig_log155.is_empty() and anim_npc_log155.is_empty() and int(ar1_155.get("glb_calls", -1)) == 1 and int(ar1_155.get("rig_calls", -1)) == 0 and int(ar1_155.get("npc_calls", -1)) == 0 and bool(ar1_155.get("gm", false)) and bool(ar1_155.get("rb", false)), "animNPC gm dict wins over rb dict dispatching glb once with same npc dt d")
	anim_reset155.call()
	var an2_155: Dictionary = {"x": 8.0, "gm": null, "rb": {"Hips": {}}}
	var ar2_155: Dictionary = game._anim_npc_v155(an2_155, 0.5, 20.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar2_155.get("branch", "")) == "rig" and anim_rig_log155 == [[8.0, 0.5, 20.0]] and anim_glb_log155.is_empty() and anim_npc_log155.is_empty() and int(ar2_155.get("rig_calls", -1)) == 1, "animNPC gm null with rb dict dispatches rig")
	anim_reset155.call()
	var an3_155: Dictionary = {"x": 9.0}
	var ar3_155: Dictionary = game._anim_npc_v155(an3_155, 0.5, 3.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar3_155.get("branch", "")) == "npc" and anim_npc_log155 == [[9.0, 0.5, 3.0]] and anim_glb_log155.is_empty() and anim_rig_log155.is_empty() and int(ar3_155.get("npc_calls", -1)) == 1 and not bool(ar3_155.get("gm", true)) and not bool(ar3_155.get("rb", true)), "animNPC gm and rb absent dispatches npc default")
	anim_reset155.call()
	var an4_155: Dictionary = {"x": 10.0, "gm": {}}
	var ar4_155: Dictionary = game._anim_npc_v155(an4_155, 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar4_155.get("branch", "")) == "glb" and anim_glb_log155 == [[10.0, 0.25, 5.0]] and anim_rig_log155.is_empty() and anim_npc_log155.is_empty(), "animNPC empty gm dict is truthy object dispatching glb like source")
	anim_reset155.call()
	var an5_155: Dictionary = {"x": 11.0, "rb": {}}
	var ar5_155: Dictionary = game._anim_npc_v155(an5_155, 0.25, 6.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar5_155.get("branch", "")) == "rig" and anim_rig_log155 == [[11.0, 0.25, 6.0]] and anim_glb_log155.is_empty() and anim_npc_log155.is_empty(), "animNPC empty rb dict with gm absent dispatches rig")
	anim_reset155.call()
	var an6_155: Dictionary = {"x": 12.0, "gm": null, "rb": null}
	var ar6_155: Dictionary = game._anim_npc_v155(an6_155, 0.25, 7.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar6_155.get("branch", "")) == "npc" and anim_npc_log155 == [[12.0, 0.25, 7.0]] and anim_glb_log155.is_empty() and anim_rig_log155.is_empty(), "animNPC gm null and rb null dispatches npc")
	anim_reset155.call()
	var an7_155: Dictionary = {"x": 13.0}
	var ar7_155: Dictionary = game._anim_npc_v155(an7_155, 0.0, 0.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar7_155.get("branch", "")) == "npc" and anim_npc_log155 == [[13.0, 0.0, 0.0]], "animNPC zero dt and zero d accepted and threaded")
	anim_reset155.call()
	var an8_155: Dictionary = {"x": 14.0, "rb": {"Hips": {}}}
	var ar8_155: Dictionary = game._anim_npc_v155(an8_155, 1, 2, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar8_155.get("branch", "")) == "rig" and anim_rig_log155 == [[14.0, 1.0, 2.0]] and is_equal_approx(float(ar8_155.get("dt", -1.0)), 1.0) and is_equal_approx(float(ar8_155.get("d", -1.0)), 2.0), "animNPC int dt and d accepted converted to float for counterpart")
	anim_reset155.call()
	var an9_155: Dictionary = {"x": 15.0}
	var ar9_155: Dictionary = game._anim_npc_v155(an9_155, -0.5, -1.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar9_155.get("branch", "")) == "npc" and anim_npc_log155 == [[15.0, -0.5, -1.0]], "animNPC negative finite dt and d accepted with no range check like source pass-through")
	anim_reset155.call()
	var an10_155: Dictionary = {"x": 16.0, "gm": {"key": "g"}, "rb": "bad"}
	var ar10_155: Dictionary = game._anim_npc_v155(an10_155, 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(ar10_155.is_empty() and anim_glb_log155.is_empty() and anim_rig_log155.is_empty() and anim_npc_log155.is_empty(), "animNPC valid gm with invalid rb string returns empty before any call upfront strict")
	anim_reset155.call()
	var base_n155: Dictionary = {"x": 17.0, "gm": {"key": "g"}}
	var bad155: Array = []
	bad155.append(game._anim_npc_v155("bad", 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155(base_n155, INF, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155(base_n155, "bad", 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155(base_n155, 0.25, INF, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155(base_n155, 0.25, "bad", anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155({"x": 1.0, "gm": 1}, 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155({"x": 1.0, "rb": []}, 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	bad155.append(game._anim_npc_v155({"x": 1.0, "gm": "bad"}, 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155))
	var bad_ok155: bool = true
	for bv155 in bad155:
		if typeof(bv155) != TYPE_DICTIONARY or not (bv155 as Dictionary).is_empty():
			bad_ok155 = false
	expect(bad_ok155 and anim_glb_log155.is_empty() and anim_rig_log155.is_empty() and anim_npc_log155.is_empty(), "animNPC invalid matrix fields returns empty with no calls")
	anim_reset155.call()
	var sent155: Dictionary = {"x": 3.0, "gm": {"k": 1}}
	var sent_copy155: Dictionary = sent155.duplicate()
	var sentr155: Dictionary = game._anim_npc_v155(sent155, INF, 5.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(sentr155.is_empty() and sent155 == sent_copy155 and not sent155.has("anim_seen155") and anim_glb_log155.is_empty() and anim_rig_log155.is_empty() and anim_npc_log155.is_empty(), "animNPC invalid call leaves sentinel npc unchanged")
	anim_reset155.call()
	var badcb155: Array = []
	badcb155.append(game._anim_npc_v155(base_n155, 0.25, 5.0, Callable(), anim_rig_cb155, anim_npc_cb155))
	badcb155.append(game._anim_npc_v155(base_n155, 0.25, 5.0, anim_glb_cb155, Callable(), anim_npc_cb155))
	badcb155.append(game._anim_npc_v155(base_n155, 0.25, 5.0, anim_glb_cb155, anim_rig_cb155, Callable()))
	var badcb_ok155: bool = true
	for bcv155 in badcb155:
		if typeof(bcv155) != TYPE_DICTIONARY or not (bcv155 as Dictionary).is_empty():
			badcb_ok155 = false
	expect(badcb_ok155 and anim_glb_log155.is_empty() and anim_rig_log155.is_empty() and anim_npc_log155.is_empty(), "animNPC each invalid counterpart returns empty with no calls")
	anim_reset155.call()
	anim_mode155[0] = "mutate"
	var an14_155: Dictionary = {"x": 18.0, "gm": {"key": "g"}}
	var ar14_155: Dictionary = game._anim_npc_v155(an14_155, 0.25, 9.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar14_155.get("branch", "")) == "glb" and anim_glb_log155 == [[18.0, 0.25, 9.0]] and bool(an14_155.get("anim_seen155", false)), "animNPC glb counterpart return ignored and same npc record mutation persists")
	anim_reset155.call()
	anim_mode155[0] = "dict"
	var an15a_155: Dictionary = {"x": 19.0, "rb": {"Hips": {}}}
	var ar15a_155: Dictionary = game._anim_npc_v155(an15a_155, 0.25, 9.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	anim_reset155.call()
	anim_mode155[0] = "str"
	var an15b_155: Dictionary = {"x": 20.0}
	var ar15b_155: Dictionary = game._anim_npc_v155(an15b_155, 0.25, 9.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	expect(String(ar15a_155.get("branch", "")) == "rig" and int(ar15a_155.get("rig_calls", -1)) == 1 and String(ar15b_155.get("branch", "")) == "npc" and int(ar15b_155.get("npc_calls", -1)) == 1, "animNPC rig dict return and npc string return ignored still applied like void source functions")
	anim_reset155.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var an16_155: Dictionary = {"x": 21.0}
	var ar16_155: Dictionary = game._anim_npc_v155(an16_155, 0.25, 9.0, anim_glb_cb155, anim_rig_cb155, anim_npc_cb155)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(ar16_155.get("branch", "")) == "npc", "animNPC exercised with preset_pop on and off restores renderer off and preset 0.7")

	# Batch 156 (#11 slice 48): source part-001:3655-3661 NPC_GAIT
	# constants and glbPlay clip play over caller G record with caller
	# reset start crossfade and duration counterparts. glbAnim at
	# :3662 onward and production wiring not migrated, no production
	# caller, no switch lifted.
	var play_log156: Array = []
	var dur_box156: Array = [2.0]
	var mutate_box156: Array = [false]
	var play_reset_cb156 := func(a_arg156):
		play_log156.append(["reset", a_arg156.get("name", "?")])
		if bool(mutate_box156[0]):
			a_arg156["reset_seen156"] = true
			return "rst156"
		return null
	var play_start_cb156 := func(a_arg156):
		play_log156.append(["start", a_arg156.get("name", "?")])
		a_arg156["enabled"] = true
		a_arg156["weight"] = 1.0
		if bool(mutate_box156[0]):
			return 42
		return null
	var play_cross_cb156 := func(a_arg156, o_arg156, f_arg156):
		play_log156.append(["cross", a_arg156.get("name", "?"), o_arg156.get("name", "?"), f_arg156])
		if bool(mutate_box156[0]):
			return {"r": 1}
		return null
	var play_dur_cb156 := func(a_arg156):
		play_log156.append(["duration", a_arg156.get("name", "?")])
		return dur_box156[0]
	var play_reset156 := func():
		play_log156.clear()
		dur_box156[0] = 2.0
		mutate_box156[0] = false
	play_reset156.call()
	var pg1_156: Dictionary = {"cur": "Walk", "acts": {"Walk": {"name": "Walk", "enabled": true, "time": 0.5}, "Idle": {"name": "Idle", "enabled": true, "time": 0.0}}}
	var pr1_156: Dictionary = game._glb_play_v156(pg1_156, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr1_156.get("branch", "")) == "current" and play_log156.is_empty() and String(pg1_156.get("cur", "")) == "Walk" and int(pr1_156.get("reset_calls", -1)) == 0 and int(pr1_156.get("start_calls", -1)) == 0 and int(pr1_156.get("cross_calls", -1)) == 0 and int(pr1_156.get("duration_calls", -1)) == 0 and float(pg1_156["acts"]["Walk"]["time"]) == 0.5, "glbPlay current name returns existing action with no calls or writes")
	play_reset156.call()
	var pg2_156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}}}
	var pr2_156: Dictionary = game._glb_play_v156(pg2_156, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr2_156.get("branch", "")) == "missing" and play_log156.is_empty() and String(pg2_156.get("cur", "")) == "Idle" and int(pr2_156.get("reset_calls", -1)) == 0 and bool(pr2_156.get("action_present", true)) == false, "glbPlay missing action returns missing branch with cur unchanged and no calls")
	play_reset156.call()
	var pg3_156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}, "Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
	var pr3_156: Dictionary = game._glb_play_v156(pg3_156, "Walk", 0.22, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr3_156.get("branch", "")) == "play" and play_log156 == [["reset", "Walk"], ["start", "Walk"], ["cross", "Walk", "Idle", 0.22]] and String(pg3_156.get("cur", "")) == "Walk" and int(pr3_156.get("cross_calls", -1)) == 1 and int(pr3_156.get("duration_calls", -1)) == 0 and bool(pr3_156.get("had_prev", false)) and pr3_156.get("phase") == null and float(pg3_156["acts"]["Walk"]["time"]) == 9.0, "glbPlay with previous action resets starts then crossfades with fade and updates cur")
	play_reset156.call()
	var pg4_156: Dictionary = {"acts": {"Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
	var pr4_156: Dictionary = game._glb_play_v156(pg4_156, "Walk", 0.2, 0.25, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr4_156.get("branch", "")) == "play" and play_log156 == [["duration", "Walk"], ["reset", "Walk"], ["start", "Walk"]] and float(pg4_156["acts"]["Walk"]["time"]) == 0.5 and String(pg4_156.get("cur", "")) == "Walk" and bool(pr4_156.get("had_prev", true)) == false and is_equal_approx(float(pr4_156.get("phase", -1.0)), 0.5) and int(pr4_156.get("duration_calls", -1)) == 1 and int(pr4_156.get("cross_calls", -1)) == 0, "glbPlay without cur sets random phase rng times duration upfront and updates cur")
	play_reset156.call()
	dur_box156[0] = 3.0
	var pg5_156: Dictionary = {"cur": "Idle", "acts": {"Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
	var pr5_156: Dictionary = game._glb_play_v156(pg5_156, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr5_156.get("branch", "")) == "play" and bool(pr5_156.get("had_prev", true)) == false and float(pg5_156["acts"]["Walk"]["time"]) == 1.5 and String(pg5_156.get("cur", "")) == "Walk", "glbPlay prev name absent from acts reads no previous action and sets random phase")
	var gait156: Dictionary = game._npc_gait_constants_v156()
	expect(gait156.size() == 3 and is_equal_approx(float(gait156.get("Walk", -1.0)), 1.25) and is_equal_approx(float(gait156.get("WalkF", -1.0)), 1.15) and is_equal_approx(float(gait156.get("Run", -1.0)), 3.3), "NPC_GAIT constants are Walk 1.25 WalkF 1.15 Run 3.3 exactly")
	gait156["Walk"] = 99.0
	var gait2_156: Dictionary = game._npc_gait_constants_v156()
	expect(is_equal_approx(float(gait2_156.get("Walk", -1.0)), 1.25) and gait2_156.size() == 3, "NPC_GAIT constants helper returns a fresh dictionary on each call")
	play_reset156.call()
	var pg8_156: Dictionary = {"acts": {"Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
	var pr8_156: Dictionary = game._glb_play_v156(pg8_156, "Walk", 0.2, 0.0, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr8_156.get("branch", "")) == "play" and float(pg8_156["acts"]["Walk"]["time"]) == 0.0 and is_equal_approx(float(pr8_156.get("phase", -1.0)), 0.0), "glbPlay rng zero sets phase zero like Math.random lower bound")
	play_reset156.call()
	var pg9_156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}, "Run": {"name": "Run", "enabled": false, "time": 9.0}}}
	var pr9_156: Dictionary = game._glb_play_v156(pg9_156, "Run", 1, 0, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(String(pr9_156.get("branch", "")) == "play" and play_log156 == [["reset", "Run"], ["start", "Run"], ["cross", "Run", "Idle", 1.0]] and is_equal_approx(float(pr9_156.get("fade", -1.0)), 1.0), "glbPlay int fade and int rng zero accepted converted to float for cross counterpart")
	play_reset156.call()
	var base_g156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}, "Walk": {"name": "Walk", "enabled": false, "time": 1.0}}}
	var bad156: Array = []
	bad156.append(game._glb_play_v156("bad", "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156({"cur": null}, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156({"acts": "bad", "cur": null}, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156({"acts": {}, "cur": 1}, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), 1, 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", INF, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", "bad", 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, INF, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, -0.1, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, 1.0, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	bad156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, "bad", play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156))
	var bad_ok156: bool = true
	for bv156 in bad156:
		if typeof(bv156) != TYPE_DICTIONARY or not (bv156 as Dictionary).is_empty():
			bad_ok156 = false
	expect(bad_ok156 and play_log156.is_empty(), "glbPlay invalid matrix non-dict G missing or bad acts bad cur empty or non-string name bad fade and rng outside Math.random range all empty with no calls")
	play_reset156.call()
	var sent156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}, "Walk": {"name": "Walk", "enabled": false, "time": 1.0}}}
	var sent_copy156: Dictionary = sent156.duplicate(true)
	var sentr156: Dictionary = game._glb_play_v156(sent156, "Walk", 0.2, 1.0, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(sentr156.is_empty() and sent156 == sent_copy156 and play_log156.is_empty(), "glbPlay invalid rng call leaves sentinel G and action records unchanged")
	play_reset156.call()
	var badcb156: Array = []
	badcb156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, 0.5, Callable(), play_start_cb156, play_cross_cb156, play_dur_cb156))
	badcb156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, 0.5, play_reset_cb156, Callable(), play_cross_cb156, play_dur_cb156))
	badcb156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, Callable(), play_dur_cb156))
	badcb156.append(game._glb_play_v156(base_g156.duplicate(), "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, Callable()))
	var badcb_ok156: bool = true
	for bcv156 in badcb156:
		if typeof(bcv156) != TYPE_DICTIONARY or not (bcv156 as Dictionary).is_empty():
			badcb_ok156 = false
	expect(badcb_ok156 and play_log156.is_empty(), "glbPlay each invalid counterpart returns empty with no calls upfront strict")
	play_reset156.call()
	mutate_box156[0] = true
	var pg13_156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}, "Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
	var pr13_156: Dictionary = game._glb_play_v156(pg13_156, "Walk", 0.22, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	var act13_156: Dictionary = pg13_156["acts"]["Walk"]
	expect(String(pr13_156.get("branch", "")) == "play" and bool(act13_156.get("enabled", false)) and bool(act13_156.get("reset_seen156", false)) and String(pg13_156.get("cur", "")) == "Walk" and int(pr13_156.get("cross_calls", -1)) == 1, "glbPlay counterpart returns ignored and same action record mutations persist")
	var bad_dur_ok156: bool = true
	for dv156 in [INF, -1.0, "bad"]:
		play_reset156.call()
		dur_box156[0] = dv156
		var pg14_156: Dictionary = {"acts": {"Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
		var pr14_156: Dictionary = game._glb_play_v156(pg14_156, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
		if not pr14_156.is_empty() or not (play_log156 == [["duration", "Walk"]]) or String(pg14_156.get("cur", "none")) != "none" or float(pg14_156["acts"]["Walk"]["time"]) != 9.0:
			bad_dur_ok156 = false
	expect(bad_dur_ok156, "glbPlay invalid duration returns empty after upfront duration check with no reset start writes")
	play_reset156.call()
	var pg15a_156: Dictionary = {"acts": {"Walk": {"name": "Walk", "enabled": "bad", "time": 1.0}}}
	var pr15a_156: Dictionary = game._glb_play_v156(pg15a_156, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	var pg15b_156: Dictionary = {"cur": "Idle", "acts": {"Idle": "bad", "Walk": {"name": "Walk", "enabled": false, "time": 1.0}}}
	var pr15b_156: Dictionary = game._glb_play_v156(pg15b_156, "Walk", 0.2, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	expect(pr15a_156.is_empty() and pr15b_156.is_empty() and play_log156.is_empty(), "glbPlay target action bad enabled field and non-dict previous action return empty with no calls")
	play_reset156.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var pg16_156: Dictionary = {"cur": "Idle", "acts": {"Idle": {"name": "Idle", "enabled": true, "time": 0.0}, "Walk": {"name": "Walk", "enabled": false, "time": 9.0}}}
	var pr16_156: Dictionary = game._glb_play_v156(pg16_156, "Walk", 0.22, 0.5, play_reset_cb156, play_start_cb156, play_cross_cb156, play_dur_cb156)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(pr16_156.get("branch", "")) == "play", "glbPlay exercised with preset_pop on and off restores renderer off and preset 0.7")

	# Batch 157 (#11 slice 49): source
	# part-001:3662-3684 glbAnim over caller
	# npc/G/piv records with caller grd/play/
	# lod/mixer/emissive counterparts and
	# caller idle_nm/talk_nm callables.
	# makeNoise onward, rigAnim/npcAnim,
	# npcLod internals, THREE mixer/material
	# and production wiring not migrated,
	# no production caller, no switch lifted.
	var anim_log157: Array = []
	var idle_ret157: Array = ["Idle"]
	var talk_ret157: Array = ["Talk"]
	var play_mode157: Array = ["dict"]
	var play_last157: Array = [null]
	var lod_freeze157: Array = [false]
	var grd157cb := func(n157a, dt157a, d157a):
		anim_log157.append(["grd", float(dt157a), float(d157a)])
	var play157cb := func(g157a, nm157a, fade157a):
		anim_log157.append(["play", String(nm157a), float(fade157a)])
		if String(play_mode157[0]) == "null":
			return null
		if String(play_mode157[0]) == "other":
			return "other"
		var act157: Dictionary = {"name": String(nm157a)}
		play_last157[0] = act157
		return act157
	var lod157cb := func(g157a, d157a):
		anim_log157.append(["lod", float(d157a)])
		if bool(lod_freeze157[0]):
			g157a["freeze_far"] = true
	var mixer157cb := func(amt157a, n157a, g157a):
		anim_log157.append(["mixer", float(amt157a)])
	var emis157cb := func(r157a, g157a2, b157a, n157a):
		anim_log157.append(["emis", float(r157a), float(g157a2), float(b157a)])
	var idle157cb := func(n157a, dt157a):
		anim_log157.append(["idle", float(dt157a)])
		return idle_ret157[0]
	var talk157cb := func(dt157a):
		anim_log157.append(["talk", float(dt157a)])
		return talk_ret157[0]
	var anim_reset157 := func():
		anim_log157.clear()
		idle_ret157[0] = "Idle"
		talk_ret157[0] = "Talk"
		play_mode157[0] = "dict"
		play_last157[0] = null
		lod_freeze157[0] = false
	var mk157 := func():
		var mg157: Dictionary = {"grd": false, "acc": 0.0, "acts": {}}
		var mn157: Dictionary = {"gm": mg157, "kind": "male", "flash": 0.0, "dead": false, "deadA": 0.0, "mv": false, "spd": 0.0, "st": "", "chat": false, "greet": 0.0, "talking": false, "hitT": 0.0, "atkT": 0.0, "si": 0, "skel": false, "group_visible": true}
		var mp157: Dictionary = {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}
		return [mn157, mp157]
	anim_reset157.call()
	var c1_157: Array = mk157.call()
	var n1_157: Dictionary = c1_157[0]
	var p1_157: Dictionary = c1_157[1]
	var g1_157: Dictionary = n1_157["gm"]
	g1_157["grd"] = true
	n1_157["flash"] = 0.8
	n1_157["deadA"] = 0.3
	p1_157["rotation_x"] = 0.7
	p1_157["rotation_z"] = -0.2
	p1_157["position_y"] = 1.5
	var r1_157: Dictionary = game._glb_anim_v157(n1_157, p1_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r1_157.get("branch", "")) == "guard" and int(r1_157.get("grd_calls", -1)) == 1 and int(r1_157.get("play_calls", -1)) == 0 and anim_log157 == [["grd", 0.1, 10.0]] and is_equal_approx(float(n1_157.get("flash", -1.0)), 0.8) and is_equal_approx(float(n1_157.get("deadA", -1.0)), 0.3) and is_equal_approx(float(p1_157.get("rotation_x", -1.0)), 0.7) and is_equal_approx(float(p1_157.get("position_y", -1.0)), 1.5), "glbAnim grd delegate returns guard branch with one grd call and no writes")
	anim_reset157.call()
	var c2_157: Array = mk157.call()
	var n2_157: Dictionary = c2_157[0]
	var p2_157: Dictionary = c2_157[1]
	n2_157["dead"] = true
	n2_157["deadA"] = 0.5
	n2_157["flash"] = 0.8
	p2_157["rotation_x"] = 0.2
	var r2_157: Dictionary = game._glb_anim_v157(n2_157, p2_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r2_157.get("branch", "")) == "dead" and String(r2_157.get("nm", "")) == "Idle" and is_equal_approx(float(r2_157.get("flash", -1.0)), 0.4) and is_equal_approx(float(r2_157.get("dead_a", -1.0)), 0.74) and is_equal_approx(float(r2_157.get("rx", -1.0)), 1.49328448) and is_equal_approx(float(p2_157.get("rotation_x", -1.0)), 1.49328448) and is_equal_approx(float(p2_157.get("rotation_z", -1.0)), 0.0) and is_equal_approx(float(p2_157.get("position_y", -1.0)), 0.0491212) and int(r2_157.get("play_calls", -1)) == 1 and int(r2_157.get("mixer_calls", -1)) == 1 and is_equal_approx(float(r2_157.get("mixer_dt", -1.0)), 0.1) and anim_log157 == [["emis", 0.0, 0.0, 0.0], ["play", "Idle", 0.2], ["mixer", 0.1]], "glbAnim dead was under 1 falls with black emissive then Idle play and mixer dt")
	anim_reset157.call()
	var c3_157: Array = mk157.call()
	var n3_157: Dictionary = c3_157[0]
	var p3_157: Dictionary = c3_157[1]
	n3_157["dead"] = true
	n3_157["deadA"] = 1.0
	n3_157["flash"] = 0.4
	var r3_157: Dictionary = game._glb_anim_v157(n3_157, p3_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r3_157.get("branch", "")) == "dead" and String(r3_157.get("nm", "x")) == "" and is_equal_approx(float(r3_157.get("flash", -1.0)), 0.0) and is_equal_approx(float(r3_157.get("dead_a", -1.0)), 1.0) and is_equal_approx(float(p3_157.get("rotation_x", -1.0)), 1.52) and is_equal_approx(float(p3_157.get("position_y", -1.0)), 0.05) and int(r3_157.get("play_calls", -1)) == 0 and int(r3_157.get("mixer_calls", -1)) == 0 and anim_log157 == [["emis", 0.0, 0.0, 0.0]], "glbAnim dead was at 1 keeps full fall with only black emissive and no play or mixer")
	anim_reset157.call()
	var c4_157: Array = mk157.call()
	var n4_157: Dictionary = c4_157[0]
	var p4_157: Dictionary = c4_157[1]
	n4_157["flash"] = 0.8
	p4_157["rotation_x"] = 0.7
	p4_157["rotation_z"] = -0.2
	p4_157["position_y"] = 1.5
	var r4_157: Dictionary = game._glb_anim_v157(n4_157, p4_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var a4_157: Dictionary = play_last157[0]
	expect(String(r4_157.get("branch", "")) == "mixer" and String(r4_157.get("nm", "")) == "Idle" and is_equal_approx(float(r4_157.get("ts", -1.0)), 1.0) and is_equal_approx(float(a4_157.get("time_scale", -1.0)), 1.0) and is_equal_approx(float(p4_157.get("rotation_x", -1.0)), 0.0) and is_equal_approx(float(p4_157.get("rotation_z", -1.0)), 0.0) and is_equal_approx(float(p4_157.get("position_y", -1.0)), 0.0) and is_equal_approx(float(r4_157.get("emissive_r", -1.0)), 0.32) and is_equal_approx(float(r4_157.get("emissive_g", -1.0)), 0.024) and is_equal_approx(float(r4_157.get("emissive_b", -1.0)), 0.012) and is_equal_approx(float(r4_157.get("mixer_dt", -1.0)), 0.1) and is_equal_approx(float(r4_157.get("acc", -1.0)), 0.0) and bool(r4_157.get("idle_called", true)) == false and anim_log157.size() == 4 and String(anim_log157[0][0]) == "play" and String(anim_log157[0][1]) == "Idle" and is_equal_approx(float(anim_log157[0][2]), 0.35) and String(anim_log157[1][0]) == "emis" and String(anim_log157[2][0]) == "lod" and String(anim_log157[3][0]) == "mixer", "glbAnim alive default Idle lerps pivot to rest with flash emissive lod then mixer acc")
	anim_reset157.call()
	var c5_157: Array = mk157.call()
	var n5_157: Dictionary = c5_157[0]
	var p5_157: Dictionary = c5_157[1]
	n5_157["mv"] = true
	n5_157["spd"] = 2.5
	var r5_157: Dictionary = game._glb_anim_v157(n5_157, p5_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var a5_157: Dictionary = play_last157[0]
	expect(String(r5_157.get("nm", "")) == "Walk" and is_equal_approx(float(r5_157.get("ts", -1.0)), 1.6) and is_equal_approx(float(a5_157.get("time_scale", -1.0)), 1.6) and anim_log157.size() == 4 and String(anim_log157[0][0]) == "play" and String(anim_log157[0][1]) == "Walk" and is_equal_approx(float(anim_log157[0][2]), 0.22), "glbAnim moving male at spd 2.5 plays Walk fade 0.22 with timeScale capped 1.6 written on action")
	anim_reset157.call()
	var c6_157: Array = mk157.call()
	var n6_157: Dictionary = c6_157[0]
	var p6_157: Dictionary = c6_157[1]
	n6_157["mv"] = true
	n6_157["spd"] = 3.3
	var r6_157: Dictionary = game._glb_anim_v157(n6_157, p6_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var a6_157: Dictionary = play_last157[0]
	expect(String(r6_157.get("nm", "")) == "Run" and is_equal_approx(float(r6_157.get("ts", -1.0)), 1.0) and is_equal_approx(float(a6_157.get("time_scale", -1.0)), 1.0) and String(anim_log157[0][1]) == "Run", "glbAnim moving male above 2.8 plays Run with Run gait timeScale 1.0 at spd 3.3")
	anim_reset157.call()
	var c7a_157: Array = mk157.call()
	var n7a_157: Dictionary = c7a_157[0]
	var p7a_157: Dictionary = c7a_157[1]
	n7a_157["kind"] = "female"
	n7a_157["mv"] = true
	n7a_157["spd"] = 5.0
	var r7a_157: Dictionary = game._glb_anim_v157(n7a_157, p7a_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	anim_reset157.call()
	var c7b_157: Array = mk157.call()
	var n7b_157: Dictionary = c7b_157[0]
	var p7b_157: Dictionary = c7b_157[1]
	n7b_157["kind"] = "female"
	n7b_157["mv"] = true
	n7b_157["spd"] = 0.5
	var r7b_157: Dictionary = game._glb_anim_v157(n7b_157, p7b_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(bool(r7a_157.get("fem", false)) and String(r7a_157.get("nm", "")) == "Walk" and is_equal_approx(float(r7a_157.get("ts", -1.0)), 2.1) and String(r7b_157.get("nm", "")) == "Walk" and is_equal_approx(float(r7b_157.get("ts", -1.0)), 0.55), "glbAnim moving female never runs Walk with WalkF gait cap 2.1 above spd 4 and floor 0.55 at spd 0.5")
	var c8a_157: Array = mk157.call()
	var n8a_157: Dictionary = c8a_157[0]
	var p8a_157: Dictionary = c8a_157[1]
	var g8a_157: Dictionary = n8a_157["gm"]
	n8a_157["mv"] = true
	n8a_157["spd"] = 2.5
	g8a_157["gait"] = 2.0
	var r8a_157: Dictionary = game._glb_anim_v157(n8a_157, p8a_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var c8b_157: Array = mk157.call()
	var n8b_157: Dictionary = c8b_157[0]
	var p8b_157: Dictionary = c8b_157[1]
	var g8b_157: Dictionary = n8b_157["gm"]
	n8b_157["mv"] = true
	n8b_157["spd"] = 2.5
	g8b_157["gait"] = 0.5
	var r8b_157: Dictionary = game._glb_anim_v157(n8b_157, p8b_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var c8c_157: Array = mk157.call()
	var n8c_157: Dictionary = c8c_157[0]
	var p8c_157: Dictionary = c8c_157[1]
	var g8c_157: Dictionary = n8c_157["gm"]
	n8c_157["mv"] = true
	n8c_157["spd"] = 2.5
	g8c_157["gait"] = 0.0
	var r8c_157: Dictionary = game._glb_anim_v157(n8c_157, p8c_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r8a_157.get("nm", "")) == "Walk" and is_equal_approx(float(r8a_157.get("ts", -1.0)), 1.25) and is_equal_approx(float(r8b_157.get("ts", -1.0)), 2.6) and is_equal_approx(float(r8c_157.get("ts", -1.0)), 1.6), "glbAnim gait override on Walk clamps spd over gait to 0.3..2.6 and falsy gait 0 keeps normal capped timeScale")
	anim_reset157.call()
	idle_ret157[0] = "IdleCustom"
	talk_ret157[0] = "TalkCustom"
	var c9a_157: Array = mk157.call()
	var n9a_157: Dictionary = c9a_157[0]
	var p9a_157: Dictionary = c9a_157[1]
	var g9a_157: Dictionary = n9a_157["gm"]
	g9a_157["idle_nm"] = idle157cb
	g9a_157["talk_nm"] = talk157cb
	n9a_157["st"] = "talk"
	var r9a_157: Dictionary = game._glb_anim_v157(n9a_157, p9a_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var log9a_157: Array = anim_log157.duplicate()
	anim_reset157.call()
	var c9b_157: Array = mk157.call()
	var n9b_157: Dictionary = c9b_157[0]
	var p9b_157: Dictionary = c9b_157[1]
	n9b_157["chat"] = true
	var r9b_157: Dictionary = game._glb_anim_v157(n9b_157, p9b_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r9a_157.get("nm", "")) == "TalkCustom" and bool(r9a_157.get("idle_called", false)) and bool(r9a_157.get("talk_called", false)) and log9a_157.size() == 6 and String(log9a_157[0][0]) == "idle" and String(log9a_157[1][0]) == "talk" and String(log9a_157[2][0]) == "play" and anim_log157.size() == 4 and String(r9b_157.get("nm", "")) == "Talk" and bool(r9b_157.get("idle_called", true)) == false and bool(r9b_157.get("talk_called", true)) == false, "glbAnim talk state calls idle_nm then talk_nm overriding to its clip and chat truthy falls back to Talk without callables")
	anim_reset157.call()
	var c10_157: Array = mk157.call()
	var n10_157: Dictionary = c10_157[0]
	var p10_157: Dictionary = c10_157[1]
	n10_157["hitT"] = 0.2
	n10_157["atkT"] = 0.3
	p10_157["position_y"] = 1.0
	var r10_157: Dictionary = game._glb_anim_v157(n10_157, p10_157, 0.05, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(is_equal_approx(float(r10_157.get("rx", -1.0)), 0.3) and is_equal_approx(float(r10_157.get("rz", -1.0)), 0.0) and is_equal_approx(float(p10_157.get("rotation_x", -1.0)), 0.15) and is_equal_approx(float(p10_157.get("rotation_z", -1.0)), 0.0) and is_equal_approx(float(p10_157.get("position_y", -1.0)), 0.5), "glbAnim hitT branch wins over atkT with rx 0.3 sin peak lerped halfway at dt 0.05")
	anim_reset157.call()
	var c11_157: Array = mk157.call()
	var n11_157: Dictionary = c11_157[0]
	var p11_157: Dictionary = c11_157[1]
	n11_157["atkT"] = 0.3
	p11_157["rotation_x"] = 0.5
	p11_157["rotation_z"] = 0.5
	p11_157["position_y"] = 2.0
	var r11_157: Dictionary = game._glb_anim_v157(n11_157, p11_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(is_equal_approx(float(r11_157.get("rx", -1.0)), -0.35) and is_equal_approx(float(r11_157.get("rz", -1.0)), 0.12) and is_equal_approx(float(p11_157.get("rotation_x", -1.0)), -0.35) and is_equal_approx(float(p11_157.get("rotation_z", -1.0)), 0.12) and is_equal_approx(float(p11_157.get("position_y", -1.0)), 0.0), "glbAnim atkT branch at k 0.5 gives rx -0.35 rz 0.12 fully lerped at dt 0.1")
	anim_reset157.call()
	lod_freeze157[0] = true
	var c12a_157: Array = mk157.call()
	var n12a_157: Dictionary = c12a_157[0]
	var p12a_157: Dictionary = c12a_157[1]
	var g12a_157: Dictionary = n12a_157["gm"]
	g12a_157["acc"] = 0.5
	var r12a_157: Dictionary = game._glb_anim_v157(n12a_157, p12a_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	anim_reset157.call()
	var c12b_157: Array = mk157.call()
	var n12b_157: Dictionary = c12b_157[0]
	var p12b_157: Dictionary = c12b_157[1]
	var g12b_157: Dictionary = n12b_157["gm"]
	g12b_157["acc"] = 0.5
	var r12b_157: Dictionary = game._glb_anim_v157(n12b_157, p12b_157, 0.1, 80.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	anim_reset157.call()
	var c12c_157: Array = mk157.call()
	var n12c_157: Dictionary = c12c_157[0]
	var p12c_157: Dictionary = c12c_157[1]
	var g12c_157: Dictionary = n12c_157["gm"]
	g12c_157["acc"] = 0.5
	n12c_157["group_visible"] = false
	var r12c_157: Dictionary = game._glb_anim_v157(n12c_157, p12c_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r12a_157.get("branch", "")) == "far_hidden" and int(r12a_157.get("lod_calls", -1)) == 1 and int(r12a_157.get("mixer_calls", -1)) == 0 and is_equal_approx(float(g12a_157.get("acc", -1.0)), 0.0) and String(r12b_157.get("branch", "")) == "far_hidden" and is_equal_approx(float(g12b_157.get("acc", -1.0)), 0.0) and String(r12c_157.get("branch", "")) == "far_hidden" and is_equal_approx(float(g12c_157.get("acc", -1.0)), 0.0), "glbAnim far_hidden after lod on freezeFar set by lod and on d above 75 and on group hidden zeroes acc with no mixer")
	anim_reset157.call()
	var c13a_157: Array = mk157.call()
	var n13a_157: Dictionary = c13a_157[0]
	var p13a_157: Dictionary = c13a_157[1]
	var r13a_157: Dictionary = game._glb_anim_v157(n13a_157, p13a_157, 0.1, 40.0, 1, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	anim_reset157.call()
	var c13b_157: Array = mk157.call()
	var n13b_157: Dictionary = c13b_157[0]
	var p13b_157: Dictionary = c13b_157[1]
	var r13b_157: Dictionary = game._glb_anim_v157(n13b_157, p13b_157, 0.1, 40.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	anim_reset157.call()
	var c13c_157: Array = mk157.call()
	var n13c_157: Dictionary = c13c_157[0]
	var p13c_157: Dictionary = c13c_157[1]
	n13c_157["skel"] = true
	var r13c_157: Dictionary = game._glb_anim_v157(n13c_157, p13c_157, 0.1, 40.0, 1, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r13a_157.get("branch", "")) == "skel_throttle" and is_equal_approx(float(r13a_157.get("acc", -1.0)), 0.1) and int(r13a_157.get("mixer_calls", -1)) == 0 and String(r13b_157.get("branch", "")) == "mixer" and String(r13c_157.get("branch", "")) == "mixer", "glbAnim skel throttle at d 40 keeps acc when npcf plus si mod 3 nonzero and mixes when zero or skel true")
	anim_reset157.call()
	play_mode157[0] = "null"
	var c14a_157: Array = mk157.call()
	var n14a_157: Dictionary = c14a_157[0]
	var p14a_157: Dictionary = c14a_157[1]
	var g14a_157: Dictionary = n14a_157["gm"]
	g14a_157["acc"] = 0.25
	var r14a_157: Dictionary = game._glb_anim_v157(n14a_157, p14a_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	anim_reset157.call()
	play_mode157[0] = "other"
	var c14b_157: Array = mk157.call()
	var n14b_157: Dictionary = c14b_157[0]
	var p14b_157: Dictionary = c14b_157[1]
	var r14b_157: Dictionary = game._glb_anim_v157(n14b_157, p14b_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	expect(String(r14a_157.get("branch", "")) == "mixer" and is_equal_approx(float(r14a_157.get("mixer_dt", -1.0)), 0.35) and is_equal_approx(float(g14a_157.get("acc", -1.0)), 0.0) and int(r14a_157.get("play_calls", -1)) == 1 and String(r14b_157.get("branch", "")) == "mixer" and int(r14b_157.get("play_calls", -1)) == 1, "glbAnim final mixer uses accumulated acc 0.35 then zeroes it and null or other play returns are ignored")
	anim_reset157.call()
	var bcv_157: Array = mk157.call()
	var bn_157: Dictionary = bcv_157[0]
	var bp_157: Dictionary = bcv_157[1]
	var bnc2_157: Array = mk157.call()
	var bn2_157: Dictionary = bnc2_157[0]
	bn2_157["flash"] = "bad"
	var bnc3_157: Array = mk157.call()
	var bn3_157: Dictionary = bnc3_157[0]
	bn3_157["dead"] = "bad"
	var bnc4_157: Array = mk157.call()
	var bn4_157: Dictionary = bnc4_157[0]
	bn4_157["chat"] = "bad"
	var bnc5_157: Array = mk157.call()
	var bn5_157: Dictionary = bnc5_157[0]
	bn5_157["si"] = INF
	var bnc6_157: Array = mk157.call()
	var bn6_157: Dictionary = bnc6_157[0]
	var bg6_157: Dictionary = bn6_157["gm"]
	bg6_157["grd"] = "bad"
	var bnc7_157: Array = mk157.call()
	var bn7_157: Dictionary = bnc7_157[0]
	var bg7_157: Dictionary = bn7_157["gm"]
	bg7_157["acc"] = "bad"
	var bnc8_157: Array = mk157.call()
	var bn8_157: Dictionary = bnc8_157[0]
	var bg8_157: Dictionary = bn8_157["gm"]
	bg8_157["gait"] = "bad"
	var bnc9_157: Array = mk157.call()
	var bn9_157: Dictionary = bnc9_157[0]
	var bg9_157: Dictionary = bn9_157["gm"]
	bg9_157["idle_nm"] = "bad"
	var bad157: Array = []
	bad157.append(game._glb_anim_v157("bad", bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, "bad", 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157({}, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157({"gm": "bad"}, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, INF, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, -0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, -1.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, "bad", 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, -1, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, 0.5, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, 0, Callable(), play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, 0, grd157cb, Callable(), lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, Callable(), mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, Callable(), emis157cb))
	bad157.append(game._glb_anim_v157(bn_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, Callable()))
	bad157.append(game._glb_anim_v157(bn2_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn3_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn4_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn5_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn6_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn7_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn8_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	bad157.append(game._glb_anim_v157(bn9_157, bp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb))
	var bad_ok157: bool = true
	for bv157 in bad157:
		if typeof(bv157) != TYPE_DICTIONARY or not (bv157 as Dictionary).is_empty():
			bad_ok157 = false
	var sentc_157: Array = mk157.call()
	var sentn_157: Dictionary = sentc_157[0]
	var sentp_157: Dictionary = sentc_157[1]
	sentn_157["flash"] = 0.8
	sentn_157["deadA"] = 0.3
	sentp_157["rotation_x"] = 0.7
	var sentr_157: Dictionary = game._glb_anim_v157(sentn_157, sentp_157, -1.0, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var sent_ok157: bool = sentr_157.is_empty() and is_equal_approx(float(sentn_157.get("flash", -1.0)), 0.8) and is_equal_approx(float(sentn_157.get("deadA", -1.0)), 0.3) and is_equal_approx(float(sentp_157.get("rotation_x", -1.0)), 0.7) and anim_log157.is_empty()
	anim_reset157.call()
	idle_ret157[0] = 1
	var ibc_157: Array = mk157.call()
	var ibn_157: Dictionary = ibc_157[0]
	var ibp_157: Dictionary = ibc_157[1]
	var ibg_157: Dictionary = ibn_157["gm"]
	ibg_157["idle_nm"] = idle157cb
	ibn_157["flash"] = 0.8
	ibn_157["deadA"] = 0.3
	var ibr_157: Dictionary = game._glb_anim_v157(ibn_157, ibp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var idle_bad_ok157: bool = ibr_157.is_empty() and is_equal_approx(float(ibn_157.get("flash", -1.0)), 0.4) and is_equal_approx(float(ibn_157.get("deadA", -1.0)), 0.0) and anim_log157 == [["idle", 0.1]]
	anim_reset157.call()
	talk_ret157[0] = 1
	var tbc_157: Array = mk157.call()
	var tbn_157: Dictionary = tbc_157[0]
	var tbp_157: Dictionary = tbc_157[1]
	var tbg_157: Dictionary = tbn_157["gm"]
	tbg_157["talk_nm"] = talk157cb
	tbn_157["st"] = "talk"
	tbn_157["flash"] = 0.8
	var tbr_157: Dictionary = game._glb_anim_v157(tbn_157, tbp_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	var talk_bad_ok157: bool = tbr_157.is_empty() and is_equal_approx(float(tbn_157.get("flash", -1.0)), 0.4) and anim_log157 == [["talk", 0.1]]
	expect(bad_ok157 and sent_ok157 and idle_bad_ok157 and talk_bad_ok157, "glbAnim invalid matrix and sentinel return empty with no calls and invalid idle or talk returns return empty after flash decay at call point documented deviation")
	anim_reset157.call()
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var c16_157: Array = mk157.call()
	var n16_157: Dictionary = c16_157[0]
	var p16_157: Dictionary = c16_157[1]
	var r16_157: Dictionary = game._glb_anim_v157(n16_157, p16_157, 0.1, 10.0, 0, grd157cb, play157cb, lod157cb, mixer157cb, emis157cb)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_157.get("branch", "")) == "mixer", "glbAnim exercised with preset_pop on and off restores renderer off and preset 0.7")

	# Batch 158 (#11 slice 50): source
	# part-001:3685-3688 makeNoise over caller
	# NPCS records with caller player fallback.
	# shout onward, production NPCS and PL
	# reads and production wiring not migrated,
	# no production caller, no switch lifted.
	var mk158 := func():
		var a158: Dictionary = {"x": 1.0, "z": 1.0, "dead": false, "sleeping": false, "alertT": 1.0}
		var b158: Dictionary = {"x": 3.0, "z": 4.0, "dead": false, "sleeping": false, "alertT": 10.0}
		var c158: Dictionary = {"x": 0.0, "z": 0.0, "dead": true, "sleeping": false, "alertT": 1.0}
		var d158: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "sleeping": true, "alertT": 1.0}
		var e158: Dictionary = {"x": 100.0, "z": 0.0, "dead": false, "sleeping": false, "alertT": 2.0}
		return [a158, b158, c158, d158, e158]
	var arr1_158: Array = mk158.call()
	var r1_158: Dictionary = game._make_noise_v158(arr1_158, 5.0, 0.0, 0.0, "bad")
	var h1_158 = (arr1_158[0] as Dictionary).get("heard", null)
	expect(bool(r1_158.get("applied", false)) == true and int(r1_158.get("checked", -1)) == 3 and int(r1_158.get("skipped", -1)) == 2 and int(r1_158.get("alerted", -1)) == 1 and is_equal_approx(float(r1_158.get("ox", -1.0)), 0.0) and is_equal_approx(float(r1_158.get("oz", -1.0)), 0.0) and is_equal_approx(float(r1_158.get("r", -1.0)), 5.0) and is_equal_approx(float((arr1_158[0] as Dictionary).get("alertT", -1.0)), 4.0) and typeof(h1_158) == TYPE_ARRAY and (h1_158 as Array).size() == 2 and is_equal_approx(float((h1_158 as Array)[0]), 0.0) and is_equal_approx(float((h1_158 as Array)[1]), 0.0) and is_equal_approx(float((arr1_158[1] as Dictionary).get("alertT", -1.0)), 10.0) and not (arr1_158[1] as Dictionary).has("heard") and is_equal_approx(float((arr1_158[2] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr1_158[2] as Dictionary).has("heard") and is_equal_approx(float((arr1_158[3] as Dictionary).get("alertT", -1.0)), 1.0) and is_equal_approx(float((arr1_158[4] as Dictionary).get("alertT", -1.0)), 2.0), "makeNoise explicit origin alerts only the strictly inside alive awake npc and ignores the player record when both coordinates are supplied")
	var arr2_158: Array = [{"x": 5.0, "z": 0.0, "alertT": 1.0}, {"x": 4.9, "z": 0.0, "alertT": 1.0}, {"x": 0.0, "z": -5.0, "alertT": 1.0}, {"x": -3.0, "z": -4.0, "alertT": 1.0}]
	var r2_158: Dictionary = game._make_noise_v158(arr2_158, 5.0, 0.0, 0.0, null)
	expect(int(r2_158.get("checked", -1)) == 4 and int(r2_158.get("alerted", -1)) == 1 and is_equal_approx(float((arr2_158[0] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr2_158[0] as Dictionary).has("heard") and is_equal_approx(float((arr2_158[1] as Dictionary).get("alertT", -1.0)), 4.0) and is_equal_approx(float((arr2_158[2] as Dictionary).get("alertT", -1.0)), 1.0) and is_equal_approx(float((arr2_158[3] as Dictionary).get("alertT", -1.0)), 1.0), "makeNoise distance equal to the radius is not alerted while just inside is")
	var arr3_158: Array = [{"x": 0.0, "z": 0.0, "alertT": 10.0}, {"x": 1.0, "z": 0.0, "alertT": 1.5}, {"x": 0.0, "z": 1.0}]
	var r3_158: Dictionary = game._make_noise_v158(arr3_158, 2.0, 0.0, 0.0, null)
	expect(int(r3_158.get("alerted", -1)) == 3 and is_equal_approx(float((arr3_158[0] as Dictionary).get("alertT", -1.0)), 10.0) and is_equal_approx(float((arr3_158[1] as Dictionary).get("alertT", -1.0)), 4.0) and is_equal_approx(float((arr3_158[2] as Dictionary).get("alertT", -1.0)), 4.0), "makeNoise raises alertT to the floor of 4 keeps higher values and reads absent alertT as zero")
	var arr4_158: Array = [{"x": 2.0, "z": 3.0, "alertT": 1.0, "heard": "old"}, {"x": 10.0, "z": 10.0, "alertT": 1.0, "heard": [9.0, 9.0]}]
	var r4_158: Dictionary = game._make_noise_v158(arr4_158, 1.0, 2.0, 3.0, null)
	var h4_158 = (arr4_158[0] as Dictionary).get("heard", null)
	var h4b_158 = (arr4_158[1] as Dictionary).get("heard", null)
	expect(int(r4_158.get("alerted", -1)) == 1 and typeof(h4_158) == TYPE_ARRAY and (h4_158 as Array).size() == 2 and is_equal_approx(float((h4_158 as Array)[0]), 2.0) and is_equal_approx(float((h4_158 as Array)[1]), 3.0) and typeof(h4b_158) == TYPE_ARRAY and is_equal_approx(float((h4b_158 as Array)[0]), 9.0) and is_equal_approx(float((h4b_158 as Array)[1]), 9.0), "makeNoise overwrites heard with the noise origin on alert and leaves heard unchanged outside the radius")
	var arr5_158: Array = [{"x": 11.0, "z": -2.0, "alertT": 1.0}, {"x": 20.0, "z": 0.0, "alertT": 1.0}]
	var r5_158: Dictionary = game._make_noise_v158(arr5_158, 2.0, null, null, {"x": 10.0, "z": -2.0})
	var h5_158 = (arr5_158[0] as Dictionary).get("heard", null)
	expect(bool(r5_158.get("applied", false)) == true and is_equal_approx(float(r5_158.get("ox", -1.0)), 10.0) and is_equal_approx(float(r5_158.get("oz", -1.0)), -2.0) and int(r5_158.get("alerted", -1)) == 1 and typeof(h5_158) == TYPE_ARRAY and is_equal_approx(float((h5_158 as Array)[0]), 10.0) and is_equal_approx(float((h5_158 as Array)[1]), -2.0), "makeNoise with both coordinates absent falls back to the player record on both axes")
	var arr6_158: Array = [{"x": 7.0, "z": 6.0, "alertT": 1.0}, {"x": 999.0, "z": 5.0, "alertT": 1.0}]
	var r6_158: Dictionary = game._make_noise_v158(arr6_158, 2.0, null, 5.0, {"x": 7.0, "z": "bad"})
	var h6_158 = (arr6_158[0] as Dictionary).get("heard", null)
	expect(bool(r6_158.get("applied", false)) == true and is_equal_approx(float(r6_158.get("ox", -1.0)), 7.0) and is_equal_approx(float(r6_158.get("oz", -1.0)), 5.0) and int(r6_158.get("alerted", -1)) == 1 and typeof(h6_158) == TYPE_ARRAY and is_equal_approx(float((h6_158 as Array)[0]), 7.0) and is_equal_approx(float((h6_158 as Array)[1]), 5.0), "makeNoise with only x absent falls back on x only and does not read the player z field")
	var arr7_158: Array = [{"x": 4.0, "z": -4.0, "alertT": 1.0}, {"x": 3.0, "z": 10.0, "alertT": 1.0}]
	var r7_158: Dictionary = game._make_noise_v158(arr7_158, 2.0, 3.0, null, {"x": "bad", "z": -4.0})
	var h7_158 = (arr7_158[0] as Dictionary).get("heard", null)
	expect(bool(r7_158.get("applied", false)) == true and is_equal_approx(float(r7_158.get("ox", -1.0)), 3.0) and is_equal_approx(float(r7_158.get("oz", -1.0)), -4.0) and int(r7_158.get("alerted", -1)) == 1 and typeof(h7_158) == TYPE_ARRAY and is_equal_approx(float((h7_158 as Array)[0]), 3.0) and is_equal_approx(float((h7_158 as Array)[1]), -4.0), "makeNoise with only z absent falls back on z only and does not read the player x field")
	var arr8_158: Array = [{"x": 0.0, "z": 0.0, "dead": true, "alertT": 7.0}, {"x": 0.0, "z": 0.0, "sleeping": true, "alertT": 7.0}, {"x": 0.0, "z": 0.0, "alertT": 1.0}, {"x": 50.0, "z": 0.0, "dead": false, "sleeping": false, "alertT": 1.0}]
	var r8_158: Dictionary = game._make_noise_v158(arr8_158, 1.0, 0.0, 0.0, null)
	expect(int(r8_158.get("checked", -1)) == 2 and int(r8_158.get("skipped", -1)) == 2 and int(r8_158.get("alerted", -1)) == 1 and is_equal_approx(float((arr8_158[0] as Dictionary).get("alertT", -1.0)), 7.0) and not (arr8_158[0] as Dictionary).has("heard") and is_equal_approx(float((arr8_158[1] as Dictionary).get("alertT", -1.0)), 7.0) and not (arr8_158[1] as Dictionary).has("heard") and is_equal_approx(float((arr8_158[2] as Dictionary).get("alertT", -1.0)), 4.0), "makeNoise skips dead and sleeping records at the origin and treats absent dead and sleeping flags as alive and awake")
	var arr9a_158: Array = [{"x": 0.0, "z": 0.0, "alertT": 1.0}]
	var r9a_158: Dictionary = game._make_noise_v158(arr9a_158, 0.0, 0.0, 0.0, null)
	var arr9b_158: Array = [{"x": 0.0, "z": 0.0, "alertT": 1.0}]
	var r9b_158: Dictionary = game._make_noise_v158(arr9b_158, -2.0, 0.0, 0.0, null)
	expect(bool(r9a_158.get("applied", false)) == true and int(r9a_158.get("alerted", -1)) == 0 and is_equal_approx(float(r9a_158.get("r", -1.0)), 0.0) and is_equal_approx(float((arr9a_158[0] as Dictionary).get("alertT", -1.0)), 1.0) and bool(r9b_158.get("applied", false)) == true and int(r9b_158.get("alerted", -1)) == 0 and is_equal_approx(float(r9b_158.get("r", -1.0)), -2.0) and is_equal_approx(float((arr9b_158[0] as Dictionary).get("alertT", -1.0)), 1.0), "makeNoise zero and negative radii apply with no alerts including at the origin")
	var r10_158: Dictionary = game._make_noise_v158([], 5.0, 1.0, 2.0, null)
	expect(bool(r10_158.get("applied", false)) == true and int(r10_158.get("checked", -1)) == 0 and int(r10_158.get("skipped", -1)) == 0 and int(r10_158.get("alerted", -1)) == 0 and is_equal_approx(float(r10_158.get("ox", -1.0)), 1.0) and is_equal_approx(float(r10_158.get("oz", -1.0)), 2.0), "makeNoise over an empty npc array applies with zero counts")
	var arr11_158: Array = [{"x": 0, "z": 0, "alertT": 1}]
	var r11_158: Dictionary = game._make_noise_v158(arr11_158, 5, 0, 0, null)
	var h11_158 = (arr11_158[0] as Dictionary).get("heard", null)
	expect(bool(r11_158.get("applied", false)) == true and int(r11_158.get("alerted", -1)) == 1 and is_equal_approx(float((arr11_158[0] as Dictionary).get("alertT", -1.0)), 4.0) and typeof(h11_158) == TYPE_ARRAY and is_equal_approx(float((h11_158 as Array)[0]), 0.0), "makeNoise accepts integer radius origin coordinates and record fields")
	var arr12_158: Array = mk158.call()
	arr12_158.append({"dead": false, "sleeping": false, "z": 0.0, "alertT": 1.0})
	var r12_158: Dictionary = game._make_noise_v158(arr12_158, 5.0, 0.0, 0.0, null)
	expect(r12_158.is_empty() and is_equal_approx(float((arr12_158[0] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr12_158[0] as Dictionary).has("heard") and is_equal_approx(float((arr12_158[1] as Dictionary).get("alertT", -1.0)), 10.0), "makeNoise a later alive record missing x returns empty before any earlier record is written")
	var bad158: Array = []
	var sent158: Array = []
	var sb1_158: Array = mk158.call()
	sent158.append(sb1_158[0])
	bad158.append(game._make_noise_v158(sb1_158, INF, 0.0, 0.0, null))
	var sb2_158: Array = mk158.call()
	sent158.append(sb2_158[0])
	bad158.append(game._make_noise_v158(sb2_158, "bad", 0.0, 0.0, null))
	var sb3_158: Array = mk158.call()
	sent158.append(sb3_158[0])
	bad158.append(game._make_noise_v158(sb3_158, null, 0.0, 0.0, null))
	var sb4_158: Array = mk158.call()
	sent158.append(sb4_158[0])
	bad158.append(game._make_noise_v158(sb4_158, 5.0, "bad", 0.0, null))
	var sb5_158: Array = mk158.call()
	sent158.append(sb5_158[0])
	bad158.append(game._make_noise_v158(sb5_158, 5.0, INF, 0.0, null))
	var sb6_158: Array = mk158.call()
	sent158.append(sb6_158[0])
	bad158.append(game._make_noise_v158(sb6_158, 5.0, 0.0, "bad", null))
	var sb7_158: Array = mk158.call()
	sent158.append(sb7_158[0])
	bad158.append(game._make_noise_v158(sb7_158, 5.0, 0.0, INF, null))
	var sb8_158: Array = mk158.call()
	sent158.append(sb8_158[0])
	bad158.append(game._make_noise_v158(sb8_158, 5.0, null, 0.0, "bad"))
	var sb9_158: Array = mk158.call()
	sent158.append(sb9_158[0])
	bad158.append(game._make_noise_v158(sb9_158, 5.0, null, 0.0, null))
	var sb10_158: Array = mk158.call()
	sent158.append(sb10_158[0])
	bad158.append(game._make_noise_v158(sb10_158, 5.0, null, 0.0, {"z": 0.0}))
	var sb11_158: Array = mk158.call()
	sent158.append(sb11_158[0])
	bad158.append(game._make_noise_v158(sb11_158, 5.0, 0.0, null, {"x": 0.0}))
	var sb12_158: Array = mk158.call()
	sent158.append(sb12_158[0])
	bad158.append(game._make_noise_v158(sb12_158, 5.0, 0.0, null, {"x": 0.0, "z": "bad"}))
	bad158.append(game._make_noise_v158("bad", 5.0, 0.0, 0.0, null))
	bad158.append(game._make_noise_v158({}, 5.0, 0.0, 0.0, null))
	bad158.append(game._make_noise_v158(null, 5.0, 0.0, 0.0, null))
	var bad_ok158: bool = true
	for bv158 in bad158:
		if typeof(bv158) != TYPE_DICTIONARY or not (bv158 as Dictionary).is_empty():
			bad_ok158 = false
	var sent_ok158: bool = true
	for sv158 in sent158:
		var sd158: Dictionary = sv158
		if not is_equal_approx(float(sd158.get("alertT", -1.0)), 1.0) or sd158.has("heard"):
			sent_ok158 = false
	expect(bad_ok158 and sent_ok158, "makeNoise invalid radius origin and player fallback inputs return empty with no writes")
	var badrec158: Array = []
	var sentr158: Array = []
	var sc1_158: Array = mk158.call()
	sc1_158.append("bad")
	sentr158.append(sc1_158[0])
	badrec158.append(game._make_noise_v158(sc1_158, 5.0, 0.0, 0.0, null))
	var sc2_158: Array = mk158.call()
	sc2_158.append({"x": 0.0, "z": 0.0, "dead": "bad", "alertT": 1.0})
	sentr158.append(sc2_158[0])
	badrec158.append(game._make_noise_v158(sc2_158, 5.0, 0.0, 0.0, null))
	var sc3_158: Array = mk158.call()
	sc3_158.append({"x": 0.0, "z": 0.0, "sleeping": 1, "alertT": 1.0})
	sentr158.append(sc3_158[0])
	badrec158.append(game._make_noise_v158(sc3_158, 5.0, 0.0, 0.0, null))
	var sc4_158: Array = mk158.call()
	sc4_158.append({"x": "bad", "z": 0.0, "alertT": 1.0})
	sentr158.append(sc4_158[0])
	badrec158.append(game._make_noise_v158(sc4_158, 5.0, 0.0, 0.0, null))
	var sc5_158: Array = mk158.call()
	sc5_158.append({"x": 0.0, "z": INF, "alertT": 1.0})
	sentr158.append(sc5_158[0])
	badrec158.append(game._make_noise_v158(sc5_158, 5.0, 0.0, 0.0, null))
	var sc6_158: Array = mk158.call()
	sc6_158.append({"x": 0.0, "z": 0.0, "alertT": "bad"})
	sentr158.append(sc6_158[0])
	badrec158.append(game._make_noise_v158(sc6_158, 5.0, 0.0, 0.0, null))
	var sc7_158: Array = mk158.call()
	sc7_158.append({"x": "bad", "z": 0.0, "dead": true, "alertT": 1.0})
	sentr158.append(sc7_158[0])
	badrec158.append(game._make_noise_v158(sc7_158, 5.0, 0.0, 0.0, null))
	var sc8_158: Array = mk158.call()
	sc8_158.append({"z": 0.0, "alertT": 1.0})
	sentr158.append(sc8_158[0])
	badrec158.append(game._make_noise_v158(sc8_158, 5.0, 0.0, 0.0, null))
	var sc9_158: Array = mk158.call()
	sc9_158.append({"x": 0.0, "alertT": 1.0})
	sentr158.append(sc9_158[0])
	badrec158.append(game._make_noise_v158(sc9_158, 5.0, 0.0, 0.0, null))
	var badrec_ok158: bool = true
	for bv2_158 in badrec158:
		if typeof(bv2_158) != TYPE_DICTIONARY or not (bv2_158 as Dictionary).is_empty():
			badrec_ok158 = false
	var sentr_ok158: bool = true
	for sv2_158 in sentr158:
		var sd2_158: Dictionary = sv2_158
		if not is_equal_approx(float(sd2_158.get("alertT", -1.0)), 1.0) or sd2_158.has("heard"):
			sentr_ok158 = false
	expect(badrec_ok158 and sentr_ok158, "makeNoise invalid npc record fields return empty with no writes to earlier records")
	var arr15a_158: Array = [{"x": 6.0, "z": 8.0, "alertT": 1.0}, {"x": -5.0, "z": -7.0, "alertT": 1.0}]
	var r15a_158: Dictionary = game._make_noise_v158(arr15a_158, 10.0, 0.0, 0.0, null)
	var arr15b_158: Array = [{"x": -5.0, "z": -7.0, "alertT": 1.0}]
	var r15b_158: Dictionary = game._make_noise_v158(arr15b_158, 6.0, -2.0, -3.0, null)
	var arr15c_158: Array = [{"x": -5.0, "z": -7.0, "alertT": 1.0}]
	var r15c_158: Dictionary = game._make_noise_v158(arr15c_158, 5.0, -2.0, -3.0, null)
	var h15_158 = (arr15b_158[0] as Dictionary).get("heard", null)
	expect(int(r15a_158.get("alerted", -1)) == 1 and not (arr15a_158[0] as Dictionary).has("heard") and is_equal_approx(float((arr15b_158[0] as Dictionary).get("alertT", -1.0)), 4.0) and typeof(h15_158) == TYPE_ARRAY and is_equal_approx(float((h15_158 as Array)[0]), -2.0) and is_equal_approx(float((h15_158 as Array)[1]), -3.0) and int(r15c_158.get("alerted", -1)) == 0, "makeNoise diagonal distance equal to the radius is excluded and negative origins use the same radius rule")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var arr16_158: Array = mk158.call()
	var r16_158: Dictionary = game._make_noise_v158(arr16_158, 5.0, 0.0, 0.0, null)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and int(r16_158.get("alerted", -1)) == 1 and is_equal_approx(float((arr16_158[0] as Dictionary).get("alertT", -1.0)), 4.0), "makeNoise exercised with preset_pop on and off restores renderer off and preset 0.7")

	# Batch 159 (#11 slice 51): source
	# part-001:3689-3692 shout over caller
	# shouter L npcs records: alert
	# neighbors and summon guards.
	# hitNPC onward, production NPCS and L
	# reads and production wiring not migrated,
	# no production caller, no switch lifted.
	var mk159 := func():
		var s159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
		var a159: Dictionary = {"x": 3.0, "z": 4.0, "dead": false, "guard": false, "alertT": 1.0}
		var g159: Dictionary = {"x": 6.0, "z": 8.0, "dead": false, "guard": true, "alertT": 10.0}
		var f159: Dictionary = {"x": 100.0, "z": 0.0, "dead": false, "guard": true, "alertT": 1.0}
		var d159: Dictionary = {"x": 1.0, "z": 0.0, "dead": true, "guard": true, "alertT": 1.0}
		var arr159: Array = [s159, a159, g159, f159, d159]
		s159["L"] = {"npcs": arr159}
		return [s159, arr159]
	var c1_159: Array = mk159.call()
	var n1_159: Dictionary = c1_159[0]
	var arr1_159: Array = c1_159[1]
	var r1_159: Dictionary = game._shout_v159(n1_159, 7.0, -3.0, 0)
	var inv1_159 = (arr1_159[2] as Dictionary).get("inv", null)
	expect(bool(r1_159.get("applied", false)) == true and is_equal_approx(float(r1_159.get("tx", -1.0)), 7.0) and is_equal_approx(float(r1_159.get("tz", -1.0)), -3.0) and int(r1_159.get("checked", -1)) == 3 and int(r1_159.get("skipped", -1)) == 2 and int(r1_159.get("self_skipped", -1)) == 1 and int(r1_159.get("dead_skipped", -1)) == 1 and int(r1_159.get("alerted", -1)) == 2 and int(r1_159.get("invaded", -1)) == 1 and is_equal_approx(float((arr1_159[0] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr1_159[0] as Dictionary).has("inv") and is_equal_approx(float((arr1_159[1] as Dictionary).get("alertT", -1.0)), 6.0) and not (arr1_159[1] as Dictionary).has("inv") and is_equal_approx(float((arr1_159[2] as Dictionary).get("alertT", -1.0)), 10.0) and typeof(inv1_159) == TYPE_ARRAY and (inv1_159 as Array).size() == 3 and is_equal_approx(float((inv1_159 as Array)[0]), 7.0) and is_equal_approx(float((inv1_159 as Array)[1]), -3.0) and int((inv1_159 as Array)[2]) == 20 and is_equal_approx(float((arr1_159[3] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr1_159[3] as Dictionary).has("inv") and is_equal_approx(float((arr1_159[4] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr1_159[4] as Dictionary).has("inv"), "shout alerts neighbors strictly under 40 to floor 6 keeps higher alertT and sets inv target with timer 20 on the near guard while skipping self by index and the dead record")
	var bs159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var barr2_159: Array = [bs159, {"x": 40.0, "z": 0.0, "alertT": 1.0}, {"x": 39.0, "z": 0.0, "alertT": 1.0}, {"x": 90.0, "z": 0.0, "guard": true, "alertT": 1.0}, {"x": 0.0, "z": 89.0, "guard": true, "alertT": 1.0}]
	bs159["L"] = {"npcs": barr2_159}
	var r2_159: Dictionary = game._shout_v159(bs159, 7.0, -3.0, 0)
	var inv2_159 = (barr2_159[4] as Dictionary).get("inv", null)
	expect(int(r2_159.get("checked", -1)) == 4 and int(r2_159.get("alerted", -1)) == 1 and int(r2_159.get("invaded", -1)) == 1 and is_equal_approx(float((barr2_159[1] as Dictionary).get("alertT", -1.0)), 1.0) and is_equal_approx(float((barr2_159[2] as Dictionary).get("alertT", -1.0)), 6.0) and is_equal_approx(float((barr2_159[3] as Dictionary).get("alertT", -1.0)), 1.0) and not (barr2_159[3] as Dictionary).has("inv") and typeof(inv2_159) == TYPE_ARRAY and (inv2_159 as Array).size() == 3 and is_equal_approx(float((inv2_159 as Array)[0]), 7.0), "shout distance exactly 40 gets no alert and exactly 90 gets no inv while just inside each radius applies")
	var fs159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var farr3_159: Array = [fs159, {"x": 1.0, "z": 0.0, "alertT": 10.0}, {"x": 2.0, "z": 0.0, "alertT": 1.5}, {"x": 3.0, "z": 0.0}]
	fs159["L"] = {"npcs": farr3_159}
	var r3_159: Dictionary = game._shout_v159(fs159, 7.0, -3.0, 0)
	expect(int(r3_159.get("alerted", -1)) == 3 and int(r3_159.get("invaded", -1)) == 0 and is_equal_approx(float((farr3_159[1] as Dictionary).get("alertT", -1.0)), 10.0) and is_equal_approx(float((farr3_159[2] as Dictionary).get("alertT", -1.0)), 6.0) and is_equal_approx(float((farr3_159[3] as Dictionary).get("alertT", -1.0)), 6.0), "shout raises alertT to the floor of 6 keeps higher values and reads absent alertT as zero")
	var gs159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var garr4_159: Array = [gs159, {"x": 10.0, "z": 0.0, "guard": true, "alertT": 1.0}, {"x": 0.0, "z": 10.0, "alertT": 1.0}, {"x": 50.0, "z": 0.0, "guard": true, "alertT": 1.0}]
	gs159["L"] = {"npcs": garr4_159}
	var r4_159: Dictionary = game._shout_v159(gs159, 7.0, -3.0, 0)
	expect(int(r4_159.get("alerted", -1)) == 2 and int(r4_159.get("invaded", -1)) == 2 and is_equal_approx(float((garr4_159[1] as Dictionary).get("alertT", -1.0)), 6.0) and (garr4_159[1] as Dictionary).has("inv") and is_equal_approx(float((garr4_159[2] as Dictionary).get("alertT", -1.0)), 6.0) and not (garr4_159[2] as Dictionary).has("inv") and is_equal_approx(float((garr4_159[3] as Dictionary).get("alertT", -1.0)), 1.0) and (garr4_159[3] as Dictionary).has("inv"), "shout a near guard gets both alert and inv a near civilian gets alert only and a guard past 40 gets inv only")
	var ss159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var sarr5_159: Array = [ss159, {"x": 0.0, "z": 0.0, "dead": true, "guard": true, "alertT": 7.0}, {"x": 0.0, "z": 0.0, "alertT": 1.0}]
	ss159["L"] = {"npcs": sarr5_159}
	var r5_159: Dictionary = game._shout_v159(ss159, 7.0, -3.0, 0)
	expect(int(r5_159.get("checked", -1)) == 1 and int(r5_159.get("skipped", -1)) == 2 and int(r5_159.get("self_skipped", -1)) == 1 and int(r5_159.get("dead_skipped", -1)) == 1 and int(r5_159.get("alerted", -1)) == 1 and int(r5_159.get("invaded", -1)) == 0 and is_equal_approx(float((sarr5_159[1] as Dictionary).get("alertT", -1.0)), 7.0) and not (sarr5_159[1] as Dictionary).has("inv") and is_equal_approx(float((sarr5_159[2] as Dictionary).get("alertT", -1.0)), 6.0), "shout skips self and dead records at the origin and treats absent dead and guard flags as alive civilian")
	var n6_159: Dictionary = {"x": 0.0, "z": 0.0}
	var arr6_159: Array = [{"x": 3.0, "z": 4.0, "alertT": 1.0}, {"x": 0.0, "z": 0.0, "alertT": 1.0}]
	n6_159["L"] = {"npcs": arr6_159}
	var r6_159: Dictionary = game._shout_v159(n6_159, 7.0, -3.0, -1)
	expect(bool(r6_159.get("applied", false)) == true and int(r6_159.get("self_index", -9)) == -1 and int(r6_159.get("checked", -1)) == 2 and int(r6_159.get("self_skipped", -1)) == 0 and int(r6_159.get("alerted", -1)) == 2 and is_equal_approx(float((arr6_159[0] as Dictionary).get("alertT", -1.0)), 6.0) and is_equal_approx(float((arr6_159[1] as Dictionary).get("alertT", -1.0)), 6.0), "shout with self index minus one skips nobody including a record at the shouter position")
	var is159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var iarr7_159: Array = [is159, {"x": 5.0, "z": 0.0, "guard": true, "alertT": 1.0, "inv": "old"}, {"x": 100.0, "z": 0.0, "guard": true, "alertT": 1.0, "inv": [9.0, 9.0, 9]}, {"x": 0.0, "z": 5.0, "alertT": 1.0, "inv": "oldc"}]
	is159["L"] = {"npcs": iarr7_159}
	var r7_159: Dictionary = game._shout_v159(is159, 7.0, -3.0, 0)
	var inv7_159 = (iarr7_159[1] as Dictionary).get("inv", null)
	var inv7b_159 = (iarr7_159[2] as Dictionary).get("inv", null)
	expect(int(r7_159.get("invaded", -1)) == 1 and typeof(inv7_159) == TYPE_ARRAY and (inv7_159 as Array).size() == 3 and is_equal_approx(float((inv7_159 as Array)[0]), 7.0) and int((inv7_159 as Array)[2]) == 20 and typeof(inv7b_159) == TYPE_ARRAY and is_equal_approx(float((inv7b_159 as Array)[0]), 9.0) and String((iarr7_159[3] as Dictionary).get("inv", "")) == "oldc" and is_equal_approx(float((iarr7_159[3] as Dictionary).get("alertT", -1.0)), 6.0), "shout overwrites inv on the summoned guard only and leaves inv untouched on the far guard and the near civilian")
	var js159: Dictionary = {"x": 0, "z": 0, "dead": false, "guard": false, "alertT": 1}
	var jarr8_159: Array = [js159, {"x": 3, "z": 4, "guard": true, "alertT": 1}]
	js159["L"] = {"npcs": jarr8_159}
	var r8_159: Dictionary = game._shout_v159(js159, 7, -3, 0)
	var inv8_159 = (jarr8_159[1] as Dictionary).get("inv", null)
	expect(bool(r8_159.get("applied", false)) == true and int(r8_159.get("alerted", -1)) == 1 and int(r8_159.get("invaded", -1)) == 1 and is_equal_approx(float((jarr8_159[1] as Dictionary).get("alertT", -1.0)), 6.0) and typeof(inv8_159) == TYPE_ARRAY and is_equal_approx(float((inv8_159 as Array)[0]), 7.0) and is_equal_approx(float((inv8_159 as Array)[1]), -3.0), "shout accepts integer target coordinates record fields and self index")
	var c9_159: Array = mk159.call()
	var arr9_159: Array = c9_159[1]
	arr9_159.append({"z": 0.0, "alertT": 1.0})
	var r9_159: Dictionary = game._shout_v159(c9_159[0], 7.0, -3.0, 0)
	expect(r9_159.is_empty() and is_equal_approx(float((arr9_159[1] as Dictionary).get("alertT", -1.0)), 1.0) and not (arr9_159[1] as Dictionary).has("inv") and is_equal_approx(float((arr9_159[2] as Dictionary).get("alertT", -1.0)), 10.0) and not (arr9_159[2] as Dictionary).has("inv"), "shout a later alive record missing x returns empty before any earlier record is written")
	var ts159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var tarr10_159: Array = [ts159, {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}]
	ts159["L"] = {"npcs": tarr10_159}
	var r10_159: Dictionary = game._shout_v159(ts159, 7.0, -3.0, 0)
	expect(int(r10_159.get("checked", -1)) == 1 and int(r10_159.get("alerted", -1)) == 1 and is_equal_approx(float((tarr10_159[0] as Dictionary).get("alertT", -1.0)), 1.0) and is_equal_approx(float((tarr10_159[1] as Dictionary).get("alertT", -1.0)), 6.0), "shout a distinct record with equal fields at the shouter position is not skipped only the caller index is")
	var bad159: Array = []
	var sent159: Array = []
	var sb1_159: Array = mk159.call()
	sent159.append((sb1_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb1_159[0], INF, -3.0, 0))
	var sb2_159: Array = mk159.call()
	sent159.append((sb2_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb2_159[0], "bad", -3.0, 0))
	var sb3_159: Array = mk159.call()
	sent159.append((sb3_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb3_159[0], null, -3.0, 0))
	var sb4_159: Array = mk159.call()
	sent159.append((sb4_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb4_159[0], 7.0, INF, 0))
	var sb5_159: Array = mk159.call()
	sent159.append((sb5_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb5_159[0], 7.0, "bad", 0))
	var sb6_159: Array = mk159.call()
	sent159.append((sb6_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb6_159[0], 7.0, null, 0))
	var sb7_159: Array = mk159.call()
	sent159.append((sb7_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb7_159[0], 7.0, -3.0, "bad"))
	var sb8_159: Array = mk159.call()
	sent159.append((sb8_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb8_159[0], 7.0, -3.0, 1.5))
	var sb9_159: Array = mk159.call()
	sent159.append((sb9_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb9_159[0], 7.0, -3.0, -2))
	var sb10_159: Array = mk159.call()
	sent159.append((sb10_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb10_159[0], 7.0, -3.0, 99))
	var sb11_159: Array = mk159.call()
	sent159.append((sb11_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb11_159[0], 7.0, -3.0, null))
	var sb12_159: Array = mk159.call()
	sent159.append((sb12_159[1] as Array)[1])
	bad159.append(game._shout_v159(sb12_159[0], 7.0, -3.0, true))
	bad159.append(game._shout_v159("bad", 7.0, -3.0, 0))
	bad159.append(game._shout_v159(null, 7.0, -3.0, 0))
	bad159.append(game._shout_v159({}, 7.0, -3.0, 0))
	bad159.append(game._shout_v159({"x": 0.0}, 7.0, -3.0, 0))
	bad159.append(game._shout_v159({"x": "bad", "z": 0.0, "L": {"npcs": []}}, 7.0, -3.0, -1))
	bad159.append(game._shout_v159({"x": 0.0, "z": INF, "L": {"npcs": []}}, 7.0, -3.0, -1))
	bad159.append(game._shout_v159({"x": 0.0, "z": 0.0}, 7.0, -3.0, -1))
	bad159.append(game._shout_v159({"x": 0.0, "z": 0.0, "L": "bad"}, 7.0, -3.0, -1))
	bad159.append(game._shout_v159({"x": 0.0, "z": 0.0, "L": {}}, 7.0, -3.0, -1))
	bad159.append(game._shout_v159({"x": 0.0, "z": 0.0, "L": {"npcs": "bad"}}, 7.0, -3.0, -1))
	bad159.append(game._shout_v159({"x": 0.0, "z": 0.0, "L": {"npcs": {}}}, 7.0, -3.0, -1))
	var bad_ok159: bool = true
	for bv159 in bad159:
		if typeof(bv159) != TYPE_DICTIONARY or not (bv159 as Dictionary).is_empty():
			bad_ok159 = false
	var sent_ok159: bool = true
	for sv159 in sent159:
		var sd159: Dictionary = sv159
		if not is_equal_approx(float(sd159.get("alertT", -1.0)), 1.0) or sd159.has("inv"):
			sent_ok159 = false
	expect(bad_ok159 and sent_ok159, "shout invalid target self index shouter and location inputs return empty with no writes")
	var badrec159: Array = []
	var sentr159: Array = []
	var sc1_159: Array = mk159.call()
	(sc1_159[1] as Array).append("bad")
	sentr159.append((sc1_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc1_159[0], 7.0, -3.0, 0))
	var sc2_159: Array = mk159.call()
	(sc2_159[1] as Array).append({"x": 0.0, "z": 0.0, "dead": "bad", "alertT": 1.0})
	sentr159.append((sc2_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc2_159[0], 7.0, -3.0, 0))
	var sc3_159: Array = mk159.call()
	(sc3_159[1] as Array).append({"x": 0.0, "z": 0.0, "guard": 1, "alertT": 1.0})
	sentr159.append((sc3_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc3_159[0], 7.0, -3.0, 0))
	var sc4_159: Array = mk159.call()
	(sc4_159[1] as Array).append({"x": "bad", "z": 0.0, "alertT": 1.0})
	sentr159.append((sc4_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc4_159[0], 7.0, -3.0, 0))
	var sc5_159: Array = mk159.call()
	(sc5_159[1] as Array).append({"x": 0.0, "z": INF, "alertT": 1.0})
	sentr159.append((sc5_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc5_159[0], 7.0, -3.0, 0))
	var sc6_159: Array = mk159.call()
	(sc6_159[1] as Array).append({"x": 0.0, "z": 0.0, "alertT": "bad"})
	sentr159.append((sc6_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc6_159[0], 7.0, -3.0, 0))
	var sc7_159: Array = mk159.call()
	(sc7_159[1] as Array).append({"x": "bad", "z": 0.0, "dead": true, "alertT": 1.0})
	sentr159.append((sc7_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc7_159[0], 7.0, -3.0, 0))
	var sc8_159: Array = mk159.call()
	(sc8_159[1] as Array).append({"z": 0.0, "alertT": 1.0})
	sentr159.append((sc8_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc8_159[0], 7.0, -3.0, 0))
	var sc9_159: Array = mk159.call()
	(sc9_159[1] as Array).append({"x": 0.0, "alertT": 1.0})
	sentr159.append((sc9_159[1] as Array)[1])
	badrec159.append(game._shout_v159(sc9_159[0], 7.0, -3.0, 0))
	var badrec_ok159: bool = true
	for bv2_159 in badrec159:
		if typeof(bv2_159) != TYPE_DICTIONARY or not (bv2_159 as Dictionary).is_empty():
			badrec_ok159 = false
	var sentr_ok159: bool = true
	for sv2_159 in sentr159:
		var sd2_159: Dictionary = sv2_159
		if not is_equal_approx(float(sd2_159.get("alertT", -1.0)), 1.0) or sd2_159.has("inv"):
			sentr_ok159 = false
	expect(badrec_ok159 and sentr_ok159, "shout invalid npc record fields return empty with no writes to earlier records")
	var ds159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var darr13_159: Array = [ds159, {"x": 24.0, "z": 32.0, "alertT": 1.0}, {"x": 0.0, "z": -39.9, "alertT": 1.0}, {"x": 54.0, "z": 72.0, "guard": true, "alertT": 1.0}, {"x": 54.0, "z": 71.0, "guard": true, "alertT": 1.0}]
	ds159["L"] = {"npcs": darr13_159}
	var r13_159: Dictionary = game._shout_v159(ds159, 7.0, -3.0, 0)
	expect(int(r13_159.get("alerted", -1)) == 1 and int(r13_159.get("invaded", -1)) == 1 and is_equal_approx(float((darr13_159[1] as Dictionary).get("alertT", -1.0)), 1.0) and is_equal_approx(float((darr13_159[2] as Dictionary).get("alertT", -1.0)), 6.0) and not (darr13_159[3] as Dictionary).has("inv") and (darr13_159[4] as Dictionary).has("inv"), "shout diagonal distance exactly at a radius is excluded and just inside applies")
	var zs159: Dictionary = {"x": 0.0, "z": 0.0, "dead": false, "guard": false, "alertT": 1.0}
	var zarr14_159: Array = [zs159, {"x": 0.0, "z": 0.0, "dead": false, "guard": true, "alertT": 1.0}, {"x": 0.0, "z": 0.0, "alertT": 1.0}]
	zs159["L"] = {"npcs": zarr14_159}
	var r14_159: Dictionary = game._shout_v159(zs159, 4.0, 5.0, 0)
	var inv14_159 = (zarr14_159[1] as Dictionary).get("inv", null)
	expect(int(r14_159.get("checked", -1)) == 2 and int(r14_159.get("alerted", -1)) == 2 and int(r14_159.get("invaded", -1)) == 1 and is_equal_approx(float((zarr14_159[1] as Dictionary).get("alertT", -1.0)), 6.0) and typeof(inv14_159) == TYPE_ARRAY and is_equal_approx(float((inv14_159 as Array)[0]), 4.0) and is_equal_approx(float((zarr14_159[2] as Dictionary).get("alertT", -1.0)), 6.0) and not (zarr14_159[2] as Dictionary).has("inv"), "shout zero distance guard and civilian records are both alerted and only the guard is invaded")
	var es159: Dictionary = {"x": 1.0, "z": 2.0, "L": {"npcs": []}}
	var r15_159: Dictionary = game._shout_v159(es159, 3, 4, -1)
	var r15b_159: Dictionary = game._shout_v159(es159, 3, 4, 0)
	expect(bool(r15_159.get("applied", false)) == true and int(r15_159.get("checked", -1)) == 0 and int(r15_159.get("skipped", -1)) == 0 and int(r15_159.get("alerted", -1)) == 0 and int(r15_159.get("invaded", -1)) == 0 and int(r15_159.get("self_index", -9)) == -1 and r15b_159.is_empty(), "shout over an empty npc array applies with zero counts and a self index into the empty array is invalid")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var c16_159: Array = mk159.call()
	var r16_159: Dictionary = game._shout_v159(c16_159[0], 7.0, -3.0, 0)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and int(r16_159.get("alerted", -1)) == 2 and int(r16_159.get("invaded", -1)) == 1, "shout exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 160 (#11 slice 52): source
	# part-001:3693-3707 hitNPC over caller
	# victim records with caller sparks, say,
	# toast, closeDlg and witness counterparts.
	# npcHurt onward, production NPCS, DLG, REP
	# and PL reads and production wiring not
	# migrated, no production caller, no switch
	# lifted.
	var log160: Array = []
	var say160 := func(nn160, ch160):
		log160.append(["say", nn160.get("name", ""), ch160])
	var toast160 := func(msg160):
		log160.append(["toast", msg160])
	var close160 := func():
		log160.append(["close"])
	var wit160 := func(ll160, nn160):
		log160.append(["wit", ll160.has("npcs"), nn160.get("name", "")])
	var sparks160 := func(sx160, sz160):
		log160.append(["sparks", sx160, sz160])
	var mk160 := func():
		var nb160: Dictionary = {"x": 13.0, "z": 29.0, "dead": false, "guard": false, "alertT": 1.0, "mem": {}}
		var v160: Dictionary = {"x": 10.0, "z": 20.0, "hp": 100.0, "dead": false, "guard": false, "hitT": 0.0, "atkT": 0.0, "flash": 0.0, "talking": true, "name": "N1", "faction": "town", "mem": {"harmed": 2.0}}
		var arr160: Array = [v160, nb160]
		v160["L"] = {"npcs": arr160}
		var rep160: Dictionary = {"town": 10.0}
		var pl160: Dictionary = {"x": 1.0, "z": 2.0}
		return [v160, arr160, rep160, pl160]
	var c1_160: Array = mk160.call()
	var v1_160: Dictionary = c1_160[0]
	var arr1_160: Array = c1_160[1]
	log160.clear()
	var r1_160: Dictionary = game._hit_npc_v160(v1_160, 20.0, 3.0, -1.0, 0, "bad", c1_160[2], "bad", "bad", false, Callable(), say160, toast160, close160, wit160)
	expect(bool(r1_160.get("applied", false)) == true and String(r1_160.get("branch", "")) == "plain" and bool(r1_160.get("killed", true)) == false and bool(r1_160.get("castle_return", true)) == false and is_equal_approx(float(r1_160.get("dmg", -1.0)), 20.0) and is_equal_approx(float(r1_160.get("hp", -1.0)), 80.0) and is_equal_approx(float(v1_160.get("x", -1.0)), 13.0) and is_equal_approx(float(v1_160.get("z", -1.0)), 19.0) and is_equal_approx(float(v1_160.get("flash", -1.0)), 1.0) and is_equal_approx(float(v1_160.get("hitT", -1.0)), 0.4) and bool(v1_160.get("talking", true)) == false and is_equal_approx(float((v1_160["mem"] as Dictionary).get("harmed", -1.0)), 3.0) and is_equal_approx(float((c1_160[2] as Dictionary).get("town", 999.0)), -15.0) and is_equal_approx(float(r1_160.get("rep_delta", 999.0)), -25.0) and String(r1_160.get("faction", "")) == "town" and is_equal_approx(float((arr1_160[1] as Dictionary).get("alertT", -1.0)), 8.0) and bool(((arr1_160[1] as Dictionary)["mem"] as Dictionary).get("saw", false)) == true and not bool(v1_160.get("angry", false)) and log160 == [["wit", true, "N1"]], "hitNPC plain civilian hit applies full damage and knockback ignoring rng player and search inputs with witness only and neighbour alert floor 8 plus saw")
	var c2_160: Array = mk160.call()
	var v2_160: Dictionary = c2_160[0]
	v2_160["guard"] = true
	log160.clear()
	var r2_160: Dictionary = game._hit_npc_v160(v2_160, 20.0, 10.0, 10.0, 0, 0.2, c2_160[2], c2_160[3], 777, true, sparks160, say160, toast160, close160, wit160)
	expect(String(r2_160.get("branch", "")) == "shield" and int(r2_160.get("sparks_calls", -1)) == 1 and int(r2_160.get("say_calls", -1)) == 1 and int(r2_160.get("toast_calls", -1)) == 1 and int(r2_160.get("close_calls", -1)) == 1 and int(r2_160.get("witness_calls", -1)) == 1 and is_equal_approx(float(r2_160.get("dmg", -1.0)), 3.0) and is_equal_approx(float(r2_160.get("kx", -1.0)), 1.0) and is_equal_approx(float(v2_160.get("hp", -1.0)), 97.0) and is_equal_approx(float(v2_160.get("x", -1.0)), 11.0) and is_equal_approx(float(v2_160.get("blkT", -1.0)), 0.7) and bool(v2_160.get("angry", false)) == true and is_equal_approx(float(v2_160.get("searchT", -1.0)), 777.0) and log160 == [["sparks", 10.0, 20.0], ["say", "N1", "shield"], ["toast", "صدّ الحارس ضربتك بدرعه"], ["close"], ["wit", true, "N1"]], "hitNPC guard shield branch sparks at original position then say blkT and shield toast scale damage to 15 percent and knockback to 10 percent then close dialog and witness in source order")
	var c3_160: Array = mk160.call()
	var v3_160: Dictionary = c3_160[0]
	v3_160["guard"] = true
	log160.clear()
	var r3_160: Dictionary = game._hit_npc_v160(v3_160, 20.0, 10.0, 0.0, 0, 0.9, c3_160[2], c3_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	var c3b_160: Array = mk160.call()
	var v3b_160: Dictionary = c3b_160[0]
	v3b_160["guard"] = true
	log160.clear()
	var r3b_160: Dictionary = game._hit_npc_v160(v3b_160, 20.0, 10.0, 0.0, 0, 0.35, c3b_160[2], c3b_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(String(r3_160.get("branch", "")) == "guard_hit" and is_equal_approx(float(r3_160.get("dmg", -1.0)), 11.0) and is_equal_approx(float(r3_160.get("kx", -1.0)), 3.0) and is_equal_approx(float(v3_160.get("hp", -1.0)), 89.0) and not v3_160.has("blkT") and int(r3_160.get("say_calls", -1)) == 0 and int(r3_160.get("toast_calls", -1)) == 0 and String(r3b_160.get("branch", "")) == "guard_hit" and is_equal_approx(float(v3b_160.get("hp", -1.0)), 89.0) and not v3b_160.has("blkT"), "hitNPC guard without shield at rng 0.9 and at exactly 0.35 takes 55 percent damage and 30 percent knockback with no say blkT or toast")
	var c4_160: Array = mk160.call()
	var v4_160: Dictionary = c4_160[0]
	v4_160["guard"] = true
	v4_160["hitT"] = 0.1
	log160.clear()
	var r4_160: Dictionary = game._hit_npc_v160(v4_160, 20.0, 10.0, 0.0, 0, 0.2, c4_160[2], c4_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	var c4b_160: Array = mk160.call()
	var v4b_160: Dictionary = c4b_160[0]
	v4b_160["guard"] = true
	v4b_160["atkT"] = 0.5
	log160.clear()
	var r4b_160: Dictionary = game._hit_npc_v160(v4b_160, 20.0, 10.0, 0.0, 0, 0.2, c4b_160[2], c4b_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(String(r4_160.get("branch", "")) == "guard_hit" and is_equal_approx(float(v4_160.get("hp", -1.0)), 89.0) and not v4_160.has("blkT") and String(r4b_160.get("branch", "")) == "guard_hit" and is_equal_approx(float(v4b_160.get("hp", -1.0)), 89.0) and not v4b_160.has("blkT"), "hitNPC guard shield is blocked by positive hitT and separately by positive atkT even at rng 0.2")
	var c5_160: Array = mk160.call()
	var v5_160: Dictionary = c5_160[0]
	v5_160["hp"] = 10.0
	log160.clear()
	var r5_160: Dictionary = game._hit_npc_v160(v5_160, 20.0, 0.0, 0.0, 0, "bad", c5_160[2], c5_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(bool(r5_160.get("killed", false)) == true and is_equal_approx(float(v5_160.get("hp", 999.0)), -10.0) and bool(v5_160.get("dead", false)) == true and is_equal_approx(float(v5_160.get("deadT", -1.0)), 0.0) and is_equal_approx(float((c5_160[2] as Dictionary).get("town", 999.0)), -40.0) and is_equal_approx(float(r5_160.get("rep_delta", 999.0)), -50.0) and log160 == [["toast", "قتلتَ N1"], ["wit", true, "N1"]], "hitNPC lethal civilian hit sets dead and deadT toasts the kill name drops reputation by 50 then still calls witness")
	var c6_160: Array = mk160.call()
	var v6_160: Dictionary = c6_160[0]
	v6_160["guard"] = true
	v6_160["hp"] = 5.0
	log160.clear()
	var r6_160: Dictionary = game._hit_npc_v160(v6_160, 100.0, 10.0, 0.0, 0, 0.1, c6_160[2], c6_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(String(r6_160.get("branch", "")) == "shield" and bool(r6_160.get("killed", false)) == true and is_equal_approx(float(v6_160.get("hp", 999.0)), -10.0) and bool(v6_160.get("dead", false)) == true and bool(v6_160.get("angry", false)) == true and is_equal_approx(float((c6_160[2] as Dictionary).get("town", 999.0)), -40.0) and log160 == [["say", "N1", "shield"], ["toast", "صدّ الحارس ضربتك بدرعه"], ["toast", "قتلتَ N1"], ["wit", true, "N1"]], "hitNPC lethal shielded guard hit toasts shield then kill in order sets angry and drops reputation by 50")
	var c7_160: Array = mk160.call()
	var v7_160: Dictionary = c7_160[0]
	var arr7_160: Array = c7_160[1]
	v7_160["guard"] = true
	v7_160["castleG"] = true
	v7_160["faction"] = 123
	v7_160["L"] = {"npcs": arr7_160, "castle": {"threatT": 2.0}}
	log160.clear()
	var r7_160: Dictionary = game._hit_npc_v160(v7_160, 20.0, 10.0, 0.0, 0, 0.9, c7_160[2], c7_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(bool(r7_160.get("castle_return", false)) == true and bool(r7_160.get("killed", true)) == false and String(r7_160.get("branch", "")) == "guard_hit" and is_equal_approx(float(v7_160.get("hp", -1.0)), 89.0) and is_equal_approx(float(v7_160.get("flash", -1.0)), 1.0) and is_equal_approx(float((v7_160["mem"] as Dictionary).get("harmed", -1.0)), 3.0) and is_equal_approx(float((c7_160[2] as Dictionary).get("town", 999.0)), 10.0) and is_equal_approx(float(r7_160.get("rep_delta", 999.0)), 0.0) and String(r7_160.get("faction", "x")) == "" and int(r7_160.get("witness_calls", -1)) == 0 and is_equal_approx(float((arr7_160[1] as Dictionary).get("alertT", -1.0)), 1.0) and log160.is_empty(), "hitNPC castle guard hit inside active castle threat returns after damage writes with no reputation witness or neighbour effects and never reads faction")
	var c8_160: Array = mk160.call()
	var v8_160: Dictionary = c8_160[0]
	v8_160["guard"] = true
	v8_160["castleG"] = true
	v8_160["L"] = {"npcs": c8_160[1], "castle": {"threatT": 0.0}}
	log160.clear()
	var r8_160: Dictionary = game._hit_npc_v160(v8_160, 20.0, 10.0, 0.0, 0, 0.9, c8_160[2], c8_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(bool(r8_160.get("castle_return", true)) == false and is_equal_approx(float((c8_160[2] as Dictionary).get("town", 999.0)), -15.0) and int(r8_160.get("witness_calls", -1)) == 1 and bool(v8_160.get("angry", false)) == true, "hitNPC castle guard with zero castle threat proceeds to reputation guard aggro and witness")
	var c9_160: Array = mk160.call()
	var v9_160: Dictionary = c9_160[0]
	v9_160["guard"] = true
	v9_160["castleG"] = true
	v9_160["hp"] = 5.0
	v9_160["L"] = {"npcs": c9_160[1], "castle": {"threatT": 2.0}}
	log160.clear()
	var r9_160: Dictionary = game._hit_npc_v160(v9_160, 20.0, 0.0, 0.0, 0, 0.9, c9_160[2], c9_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	expect(bool(r9_160.get("castle_return", true)) == false and bool(r9_160.get("killed", false)) == true and bool(v9_160.get("dead", false)) == true and is_equal_approx(float((c9_160[2] as Dictionary).get("town", 999.0)), -40.0) and int(r9_160.get("witness_calls", -1)) == 1, "hitNPC killing a castle guard inside the castle threat proceeds past the castle return to reputation and witness")
	var v10_160: Dictionary = {"x": 0.0, "z": 0.0, "hp": 100.0, "dead": false, "guard": false, "name": "N10", "faction": "town", "mem": {"harmed": 0.0}}
	var arr10_160: Array = [v10_160, {"x": 40.0, "z": 0.0, "alertT": 1.0, "mem": {}}, {"x": 28.0, "z": 0.0, "alertT": 1.0, "mem": {}}, {"x": 27.9, "z": 0.0, "alertT": 20.0, "mem": {}}, {"x": 5.0, "z": 0.0, "guard": true, "alertT": 1.0, "mem": {}}, {"x": 5.0, "z": 0.0, "dead": true, "alertT": 1.0, "mem": {}}]
	v10_160["L"] = {"npcs": arr10_160}
	log160.clear()
	var r10_160: Dictionary = game._hit_npc_v160(v10_160, 10.0, 0.0, 0.0, 0, "bad", {"town": 0.0}, {"x": 1.0, "z": 2.0}, 55, false, Callable(), say160, toast160, close160, wit160)
	expect(int(r10_160.get("checked", -1)) == 3 and int(r10_160.get("skipped", -1)) == 3 and int(r10_160.get("self_skipped", -1)) == 1 and int(r10_160.get("dead_skipped", -1)) == 1 and int(r10_160.get("guard_skipped", -1)) == 1 and int(r10_160.get("alerted", -1)) == 2 and int(r10_160.get("saw", -1)) == 1 and is_equal_approx(float((arr10_160[1] as Dictionary).get("alertT", -1.0)), 1.0) and not bool(((arr10_160[1] as Dictionary)["mem"] as Dictionary).get("saw", false)) and is_equal_approx(float((arr10_160[2] as Dictionary).get("alertT", -1.0)), 8.0) and not bool(((arr10_160[2] as Dictionary)["mem"] as Dictionary).get("saw", false)) and is_equal_approx(float((arr10_160[3] as Dictionary).get("alertT", -1.0)), 20.0) and bool(((arr10_160[3] as Dictionary)["mem"] as Dictionary).get("saw", false)) == true and is_equal_approx(float((arr10_160[4] as Dictionary).get("alertT", -1.0)), 1.0) and is_equal_approx(float((arr10_160[5] as Dictionary).get("alertT", -1.0)), 1.0), "hitNPC neighbour loop skips self dead and guard excludes exactly 40 for alert and exactly 28 for saw keeps higher alertT and sets saw only inside 28")
	var v11_160: Dictionary = {"x": 0.0, "z": 0.0, "hp": 100.0, "dead": false, "guard": false, "name": "N11", "faction": "town", "mem": {"harmed": 0.0}}
	var arr11_160: Array = [v11_160, {"x": 110.0, "z": 0.0, "alertT": 1.0, "mem": {}}, {"x": 5.0, "z": 0.0, "alertT": 1.0, "mem": {}}]
	v11_160["L"] = {"npcs": arr11_160}
	log160.clear()
	var r11_160: Dictionary = game._hit_npc_v160(v11_160, 10.0, 100.0, 0.0, 0, "bad", {"town": 0.0}, {"x": 1.0, "z": 2.0}, 55, false, Callable(), say160, toast160, close160, wit160)
	expect(is_equal_approx(float(v11_160.get("x", -1.0)), 100.0) and int(r11_160.get("alerted", -1)) == 1 and int(r11_160.get("saw", -1)) == 1 and is_equal_approx(float((arr11_160[1] as Dictionary).get("alertT", -1.0)), 8.0) and bool(((arr11_160[1] as Dictionary)["mem"] as Dictionary).get("saw", false)) == true and is_equal_approx(float((arr11_160[2] as Dictionary).get("alertT", -1.0)), 1.0) and not bool(((arr11_160[2] as Dictionary)["mem"] as Dictionary).get("saw", false)), "hitNPC neighbour distances are measured from the victim position after knockback not the original position")
	var v12_160: Dictionary = {"x": 0, "z": 0, "hp": 50, "name": "NI", "faction": "town", "mem": {}}
	var arr12_160: Array = [v12_160, {"x": 3, "z": 4, "mem": {}}]
	v12_160["L"] = {"npcs": arr12_160}
	var rep12_160: Dictionary = {}
	log160.clear()
	var r12_160: Dictionary = game._hit_npc_v160(v12_160, 10, 1, 2, 0, null, rep12_160, null, null, false, Callable(), say160, toast160, close160, wit160)
	expect(bool(r12_160.get("applied", false)) == true and String(r12_160.get("branch", "")) == "plain" and is_equal_approx(float(v12_160.get("hp", -1.0)), 40.0) and is_equal_approx(float(v12_160.get("x", -1.0)), 1.0) and is_equal_approx(float(v12_160.get("z", -1.0)), 2.0) and is_equal_approx(float((v12_160["mem"] as Dictionary).get("harmed", -1.0)), 1.0) and bool(v12_160.get("talking", true)) == false and is_equal_approx(float(rep12_160.get("town", 999.0)), -25.0) and is_equal_approx(float((arr12_160[1] as Dictionary).get("alertT", -1.0)), 8.0) and bool(((arr12_160[1] as Dictionary)["mem"] as Dictionary).get("saw", false)) == true, "hitNPC accepts integer fields and absent harmed alertT and flags reading absent numerics as zero")
	var cs_160: Array = mk160.call()
	var vs_160: Dictionary = cs_160[0]
	var bad160: Array = []
	log160.clear()
	bad160.append(game._hit_npc_v160(vs_160, INF, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, "x", 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, null, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, INF, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, "bad", 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 1.5, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, -2, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 99, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, null, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, "bad", Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), Callable(), toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, Callable(), close160, wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, Callable(), wit160))
	bad160.append(game._hit_npc_v160(vs_160, 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, Callable()))
	bad160.append(game._hit_npc_v160("bad", 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160(null, 10.0, 0.0, 0.0, 0, 0.9, cs_160[2], cs_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "mem": {}, "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"z": 0.0, "hp": 10.0, "mem": {}, "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": "bad", "mem": {}, "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": 10.0, "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": 10.0, "mem": "bad", "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": 10.0, "mem": {"harmed": "bad"}, "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": 10.0, "guard": 1, "mem": {}, "L": {"npcs": []}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": 10.0, "mem": {}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	bad160.append(game._hit_npc_v160({"x": 0.0, "z": 0.0, "hp": 10.0, "mem": {}, "L": {"npcs": "bad"}}, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160))
	var bad_ok160: bool = true
	for bv160 in bad160:
		if typeof(bv160) != TYPE_DICTIONARY or not (bv160 as Dictionary).is_empty():
			bad_ok160 = false
	expect(bad_ok160 and is_equal_approx(float(vs_160.get("hp", -1.0)), 100.0) and is_equal_approx(float(vs_160.get("x", -1.0)), 10.0) and is_equal_approx(float(vs_160.get("flash", -1.0)), 0.0) and not vs_160.has("blkT") and log160.is_empty(), "hitNPC invalid damage knockback self index dialog flag required counterparts victim and location inputs return empty with no writes or calls")
	var badb160: Array = []
	var blog160: Array = []
	var cb1_160: Array = mk160.call()
	var vcb1_160: Dictionary = cb1_160[0]
	vcb1_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb1_160[0], 10.0, 0.0, 0.0, 0, "bad", cb1_160[2], cb1_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb2_160: Array = mk160.call()
	var vcb2_160: Dictionary = cb2_160[0]
	vcb2_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb2_160[0], 10.0, 0.0, 0.0, 0, INF, cb2_160[2], cb2_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb3_160: Array = mk160.call()
	var vcb3_160: Dictionary = cb3_160[0]
	vcb3_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb3_160[0], 10.0, 0.0, 0.0, 0, 1.0, cb3_160[2], cb3_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb4_160: Array = mk160.call()
	var vcb4_160: Dictionary = cb4_160[0]
	vcb4_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb4_160[0], 10.0, 0.0, 0.0, 0, -0.1, cb4_160[2], cb4_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb5_160: Array = mk160.call()
	var vcb5_160: Dictionary = cb5_160[0]
	vcb5_160["guard"] = true
	vcb5_160["hitT"] = "bad"
	log160.clear()
	badb160.append(game._hit_npc_v160(cb5_160[0], 10.0, 0.0, 0.0, 0, 0.2, cb5_160[2], cb5_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb6_160: Array = mk160.call()
	var vcb6_160: Dictionary = cb6_160[0]
	vcb6_160["guard"] = true
	vcb6_160["atkT"] = INF
	log160.clear()
	badb160.append(game._hit_npc_v160(cb6_160[0], 10.0, 0.0, 0.0, 0, 0.2, cb6_160[2], cb6_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb7_160: Array = mk160.call()
	var vcb7_160: Dictionary = cb7_160[0]
	log160.clear()
	badb160.append(game._hit_npc_v160(cb7_160[0], 10.0, 0.0, 0.0, 0, 0.9, "bad", cb7_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb8_160: Array = mk160.call()
	var vcb8_160: Dictionary = cb8_160[0]
	vcb8_160.erase("faction")
	log160.clear()
	badb160.append(game._hit_npc_v160(cb8_160[0], 10.0, 0.0, 0.0, 0, 0.9, {}, cb8_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb9_160: Array = mk160.call()
	var vcb9_160: Dictionary = cb9_160[0]
	vcb9_160["faction"] = 123
	log160.clear()
	badb160.append(game._hit_npc_v160(cb9_160[0], 10.0, 0.0, 0.0, 0, 0.9, {}, cb9_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb10_160: Array = mk160.call()
	log160.clear()
	badb160.append(game._hit_npc_v160(cb10_160[0], 10.0, 0.0, 0.0, 0, 0.9, {"town": "bad"}, cb10_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb11_160: Array = mk160.call()
	var vcb11_160: Dictionary = cb11_160[0]
	vcb11_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb11_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb11_160[2], "bad", 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb12_160: Array = mk160.call()
	var vcb12_160: Dictionary = cb12_160[0]
	vcb12_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb12_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb12_160[2], {"x": 1.0}, 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb13_160: Array = mk160.call()
	var vcb13_160: Dictionary = cb13_160[0]
	vcb13_160["guard"] = true
	log160.clear()
	badb160.append(game._hit_npc_v160(cb13_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb13_160[2], cb13_160[3], "bad", false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb14_160: Array = mk160.call()
	var vcb14_160: Dictionary = cb14_160[0]
	vcb14_160["hp"] = 5.0
	vcb14_160.erase("name")
	log160.clear()
	badb160.append(game._hit_npc_v160(cb14_160[0], 20.0, 0.0, 0.0, 0, 0.9, cb14_160[2], cb14_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb15_160: Array = mk160.call()
	var vcb15_160: Dictionary = cb15_160[0]
	vcb15_160["hp"] = 5.0
	vcb15_160["name"] = 123
	log160.clear()
	badb160.append(game._hit_npc_v160(cb15_160[0], 20.0, 0.0, 0.0, 0, 0.9, cb15_160[2], cb15_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb16_160: Array = mk160.call()
	var vcb16_160: Dictionary = cb16_160[0]
	vcb16_160["castleG"] = true
	vcb16_160["L"] = {"npcs": cb16_160[1], "castle": "bad"}
	log160.clear()
	badb160.append(game._hit_npc_v160(cb16_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb16_160[2], cb16_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb17_160: Array = mk160.call()
	var vcb17_160: Dictionary = cb17_160[0]
	vcb17_160["castleG"] = true
	vcb17_160["L"] = {"npcs": cb17_160[1], "castle": {"threatT": "bad"}}
	log160.clear()
	badb160.append(game._hit_npc_v160(cb17_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb17_160[2], cb17_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb18_160: Array = mk160.call()
	(cb18_160[1] as Array).append("bad")
	log160.clear()
	badb160.append(game._hit_npc_v160(cb18_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb18_160[2], cb18_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var sentinel18_160: Dictionary = cb18_160[0]
	var cb19_160: Array = mk160.call()
	var vcb19_160: Dictionary = cb19_160[0]
	(cb19_160[1] as Array).append({"x": 1.0, "z": 1.0, "guard": 1, "mem": {}})
	log160.clear()
	badb160.append(game._hit_npc_v160(cb19_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb19_160[2], cb19_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb20_160: Array = mk160.call()
	var vcb20_160: Dictionary = cb20_160[0]
	(cb20_160[1] as Array).append({"z": 0.0, "mem": {}})
	log160.clear()
	badb160.append(game._hit_npc_v160(cb20_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb20_160[2], cb20_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb21_160: Array = mk160.call()
	var vcb21_160: Dictionary = cb21_160[0]
	(cb21_160[1] as Array).append({"x": 12.0, "z": 20.0})
	log160.clear()
	badb160.append(game._hit_npc_v160(cb21_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb21_160[2], cb21_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var cb22_160: Array = mk160.call()
	var vcb22_160: Dictionary = cb22_160[0]
	(cb22_160[1] as Array).append({"x": 12.0, "z": 20.0, "mem": "bad"})
	log160.clear()
	badb160.append(game._hit_npc_v160(cb22_160[0], 10.0, 0.0, 0.0, 0, 0.9, cb22_160[2], cb22_160[3], 55, false, Callable(), say160, toast160, close160, wit160))
	blog160.append(log160.size())
	var badb_ok160: bool = true
	for bv2_160 in badb160:
		if typeof(bv2_160) != TYPE_DICTIONARY or not (bv2_160 as Dictionary).is_empty():
			badb_ok160 = false
	var blog_ok160: bool = true
	for bl160 in blog160:
		if int(bl160) != 0:
			blog_ok160 = false
	expect(badb_ok160 and blog_ok160 and is_equal_approx(float(sentinel18_160.get("hp", -1.0)), 100.0) and is_equal_approx(float(sentinel18_160.get("flash", -1.0)), 0.0), "hitNPC invalid guard rng and shield timers reputation faction player search kill name castle and neighbour records return empty with no writes or calls")
	var cd_160: Array = mk160.call()
	var vd_160: Dictionary = cd_160[0]
	vd_160["dead"] = true
	log160.clear()
	var rd_160: Dictionary = game._hit_npc_v160(vd_160, "bad", null, INF, "bad", "bad", "bad", "bad", "bad", "bad", Callable(), Callable(), Callable(), Callable(), Callable())
	var vd2_160: Dictionary = {"x": 0.0, "z": 0.0, "hp": 10.0, "dead": "bad", "mem": {}, "L": {"npcs": []}}
	var rd2_160: Dictionary = game._hit_npc_v160(vd2_160, 10.0, 0.0, 0.0, -1, 0.9, {}, {}, 55, false, Callable(), say160, toast160, close160, wit160)
	expect(String(rd_160.get("branch", "")) == "dead" and bool(rd_160.get("applied", true)) == false and int(rd_160.get("sparks_calls", -1)) == 0 and int(rd_160.get("witness_calls", -1)) == 0 and is_equal_approx(float(vd_160.get("hp", -1.0)), 100.0) and is_equal_approx(float(vd_160.get("flash", -1.0)), 0.0) and is_equal_approx(float(vd_160.get("x", -1.0)), 10.0) and not vd_160.has("blkT") and log160.is_empty() and rd2_160.is_empty(), "hitNPC already dead victim returns the dead branch before every other input with no writes or calls and a non boolean dead flag is invalid")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var c16_160: Array = mk160.call()
	log160.clear()
	var r16_160: Dictionary = game._hit_npc_v160(c16_160[0], 20.0, 3.0, -1.0, 0, "bad", c16_160[2], c16_160[3], 55, false, Callable(), say160, toast160, close160, wit160)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_160.get("branch", "")) == "plain" and is_equal_approx(float((c16_160[0] as Dictionary).get("hp", -1.0)), 80.0) and is_equal_approx(float((c16_160[2] as Dictionary).get("town", 999.0)), -15.0), "hitNPC exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 161 (#11 slice 53): source
	# part-001:3708-3710 npcHurt over caller
	# victim records with a caller shout
	# counterpart. npcSay onward, production
	# NPCS and WOLVES reads and production
	# wiring not migrated, no production
	# caller, no switch lifted.
	var log161: Array = []
	var shout161 := func(nn161, sx161, sz161):
		log161.append(["shout", nn161.get("name", ""), sx161, sz161])
	var mk161 := func():
		var v161: Dictionary = {"hp": 100.0, "guard": false, "dead": false, "flash": 0.0, "hitT": 0.0, "name": "N1", "x": 10.0, "z": 20.0, "mem": {"harmed": 0.0}}
		var s161: Dictionary = {"x": 3.0, "z": 4.0}
		return [v161, s161]
	var c1_161: Array = mk161.call()
	var v1_161: Dictionary = c1_161[0]
	log161.clear()
	var r1_161: Dictionary = game._npc_hurt_v161(v1_161, 20.0, c1_161[1], shout161)
	expect(bool(r1_161.get("applied", false)) == true and String(r1_161.get("branch", "")) == "plain" and bool(r1_161.get("killed", true)) == false and bool(r1_161.get("guard", true)) == false and is_equal_approx(float(r1_161.get("dmg", -1.0)), 20.0) and is_equal_approx(float(r1_161.get("hp", -1.0)), 80.0) and is_equal_approx(float(v1_161.get("hp", -1.0)), 80.0) and is_equal_approx(float(v1_161.get("flash", -1.0)), 1.0) and is_equal_approx(float(v1_161.get("hitT", -1.0)), 0.4) and is_equal_approx(float(r1_161.get("flash", -1.0)), 1.0) and is_equal_approx(float(r1_161.get("hitT", -1.0)), 0.4) and is_equal_approx(float(r1_161.get("src_x", -999.0)), 3.0) and is_equal_approx(float(r1_161.get("src_z", -999.0)), 4.0) and int(r1_161.get("shout_calls", -1)) == 1 and not v1_161.has("deadT") and is_equal_approx(float((v1_161["mem"] as Dictionary).get("harmed", -1.0)), 0.0) and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt plain civilian takes full damage sets flash and hitT and shouts at the source position last")
	var c2_161: Array = mk161.call()
	var v2_161: Dictionary = c2_161[0]
	var s2_161: Dictionary = c2_161[1]
	v2_161["guard"] = true
	s2_161["x"] = -2.0
	s2_161["z"] = 5.0
	log161.clear()
	var r2_161: Dictionary = game._npc_hurt_v161(v2_161, 20.0, s2_161, shout161)
	expect(String(r2_161.get("branch", "")) == "guard_hit" and bool(r2_161.get("guard", false)) == true and bool(r2_161.get("killed", true)) == false and is_equal_approx(float(r2_161.get("dmg", -1.0)), 11.0) and is_equal_approx(float(v2_161.get("hp", -1.0)), 89.0) and is_equal_approx(float(v2_161.get("flash", -1.0)), 1.0) and is_equal_approx(float(v2_161.get("hitT", -1.0)), 0.4) and int(r2_161.get("shout_calls", -1)) == 1 and not v2_161.has("deadT") and log161 == [["shout", "N1", -2.0, 5.0]], "npcHurt guard takes 55 percent damage branch guard_hit and shouts at the source position")
	var c3_161: Array = mk161.call()
	var v3_161: Dictionary = c3_161[0]
	v3_161["hp"] = 20.0
	log161.clear()
	var r3_161: Dictionary = game._npc_hurt_v161(v3_161, 20.0, c3_161[1], shout161)
	expect(bool(r3_161.get("killed", false)) == true and is_equal_approx(float(r3_161.get("hp", 999.0)), 0.0) and is_equal_approx(float(v3_161.get("hp", 999.0)), 0.0) and bool(v3_161.get("dead", false)) == true and is_equal_approx(float(v3_161.get("deadT", -1.0)), 0.0) and is_equal_approx(float(v3_161.get("flash", -1.0)), 1.0) and int(r3_161.get("shout_calls", -1)) == 1 and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt damage landing hp exactly on zero kills sets dead and deadT zero and still shouts")
	var c4_161: Array = mk161.call()
	var v4_161: Dictionary = c4_161[0]
	v4_161["guard"] = true
	v4_161["hp"] = 11.0
	log161.clear()
	var r4_161: Dictionary = game._npc_hurt_v161(v4_161, 100.0, c4_161[1], shout161)
	expect(String(r4_161.get("branch", "")) == "guard_hit" and bool(r4_161.get("killed", false)) == true and is_equal_approx(float(r4_161.get("dmg", -1.0)), 55.0) and is_equal_approx(float(v4_161.get("hp", 999.0)), -44.0) and bool(v4_161.get("dead", false)) == true and is_equal_approx(float(v4_161.get("deadT", -1.0)), 0.0) and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt lethal guard overkill applies the scaled 55 damage goes negative and sets dead before shouting")
	var c5_161: Array = mk161.call()
	var v5_161: Dictionary = c5_161[0]
	v5_161["dead"] = true
	v5_161["deadT"] = 99.0
	v5_161["hp"] = 10.0
	log161.clear()
	var r5_161: Dictionary = game._npc_hurt_v161(v5_161, 20.0, c5_161[1], shout161)
	expect(bool(r5_161.get("applied", false)) == true and String(r5_161.get("branch", "")) == "plain" and bool(r5_161.get("killed", false)) == true and is_equal_approx(float(v5_161.get("hp", 999.0)), -10.0) and bool(v5_161.get("dead", false)) == true and is_equal_approx(float(v5_161.get("deadT", -1.0)), 0.0) and is_equal_approx(float(v5_161.get("flash", -1.0)), 1.0) and int(r5_161.get("shout_calls", -1)) == 1 and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt already dead victim has no dead early return unlike hitNPC is hurt again deadT resets and shout still fires")
	var c6_161: Array = mk161.call()
	var v6_161: Dictionary = c6_161[0]
	v6_161["hp"] = 21.0
	log161.clear()
	var r6_161: Dictionary = game._npc_hurt_v161(v6_161, 20.0, c6_161[1], shout161)
	expect(bool(r6_161.get("killed", true)) == false and is_equal_approx(float(v6_161.get("hp", -1.0)), 1.0) and bool(v6_161.get("dead", true)) == false and not v6_161.has("deadT") and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt damage leaving hp at one does not kill and writes no deadT while still shouting")
	var v7_161: Dictionary = {"hp": 50, "name": "NI"}
	var s7_161: Dictionary = {"x": 1, "z": 2}
	log161.clear()
	var r7_161: Dictionary = game._npc_hurt_v161(v7_161, 10, s7_161, shout161)
	expect(bool(r7_161.get("applied", false)) == true and String(r7_161.get("branch", "")) == "plain" and bool(r7_161.get("guard", true)) == false and bool(r7_161.get("killed", true)) == false and is_equal_approx(float(v7_161.get("hp", -1.0)), 40.0) and is_equal_approx(float(v7_161.get("flash", -1.0)), 1.0) and is_equal_approx(float(v7_161.get("hitT", -1.0)), 0.4) and not v7_161.has("dead") and not v7_161.has("deadT") and log161 == [["shout", "NI", 1.0, 2.0]], "npcHurt accepts integer fields and reads absent guard and dead flags as false with no mem or position required")
	var c8_161: Array = mk161.call()
	var v8_161: Dictionary = c8_161[0]
	var s8_161: Dictionary = c8_161[1]
	log161.clear()
	var r8_161: Dictionary = game._npc_hurt_v161(v8_161, -20.0, s8_161, shout161)
	expect(bool(r8_161.get("applied", false)) == true and bool(r8_161.get("killed", true)) == false and is_equal_approx(float(r8_161.get("dmg", 999.0)), -20.0) and is_equal_approx(float(v8_161.get("hp", -1.0)), 120.0) and is_equal_approx(float(v8_161.get("flash", -1.0)), 1.0) and not v8_161.has("deadT") and int(s8_161.size()) == 2 and is_equal_approx(float(s8_161.get("x", -999.0)), 3.0) and is_equal_approx(float(s8_161.get("z", -999.0)), 4.0) and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt negative damage raises hp above the start does not kill still sets flash and shouts and leaves the source record untouched")
	var c9_161: Array = mk161.call()
	var v9_161: Dictionary = c9_161[0]
	log161.clear()
	var b9a_161: Dictionary = game._npc_hurt_v161(v9_161, INF, c9_161[1], shout161)
	var b9b_161: Dictionary = game._npc_hurt_v161(v9_161, "x", c9_161[1], shout161)
	var b9c_161: Dictionary = game._npc_hurt_v161(v9_161, null, c9_161[1], shout161)
	expect(b9a_161.is_empty() and b9b_161.is_empty() and b9c_161.is_empty() and is_equal_approx(float(v9_161.get("hp", -1.0)), 100.0) and is_equal_approx(float(v9_161.get("flash", -1.0)), 0.0) and is_equal_approx(float(v9_161.get("hitT", -1.0)), 0.0) and log161.is_empty(), "npcHurt invalid damage scalars infinite string and null return empty with sentinel hp flash and hitT unchanged and no shout")
	var c10_161: Array = mk161.call()
	var v10_161: Dictionary = c10_161[0]
	log161.clear()
	var b10a_161: Dictionary = game._npc_hurt_v161(v10_161, 10.0, null, shout161)
	var b10b_161: Dictionary = game._npc_hurt_v161(v10_161, 10.0, "bad", shout161)
	var b10c_161: Dictionary = game._npc_hurt_v161(v10_161, 10.0, {}, shout161)
	var b10d_161: Dictionary = game._npc_hurt_v161(v10_161, 10.0, {"x": 1.0}, shout161)
	var b10e_161: Dictionary = game._npc_hurt_v161(v10_161, 10.0, {"x": INF, "z": 1.0}, shout161)
	var b10f_161: Dictionary = game._npc_hurt_v161(v10_161, 10.0, {"x": 1.0, "z": "bad"}, shout161)
	expect(b10a_161.is_empty() and b10b_161.is_empty() and b10c_161.is_empty() and b10d_161.is_empty() and b10e_161.is_empty() and b10f_161.is_empty() and is_equal_approx(float(v10_161.get("hp", -1.0)), 100.0) and is_equal_approx(float(v10_161.get("flash", -1.0)), 0.0) and is_equal_approx(float(v10_161.get("hitT", -1.0)), 0.0) and log161.is_empty(), "npcHurt invalid source records null string missing axes infinite and string coordinates return empty with no writes or shout")
	var c11_161: Array = mk161.call()
	var v11_161: Dictionary = c11_161[0]
	log161.clear()
	var b11a_161: Dictionary = game._npc_hurt_v161(v11_161, 10.0, c11_161[1], Callable())
	var b11b_161: Dictionary = game._npc_hurt_v161(v11_161, 10.0, c11_161[1], null)
	var b11c_161: Dictionary = game._npc_hurt_v161(v11_161, 10.0, c11_161[1], "bad")
	expect(b11a_161.is_empty() and b11b_161.is_empty() and b11c_161.is_empty() and is_equal_approx(float(v11_161.get("hp", -1.0)), 100.0) and is_equal_approx(float(v11_161.get("flash", -1.0)), 0.0) and log161.is_empty(), "npcHurt missing or invalid shout counterparts return empty with no writes and no shout call")
	log161.clear()
	var b12a_161: Dictionary = game._npc_hurt_v161("bad", 10.0, {"x": 1.0, "z": 2.0}, shout161)
	var b12b_161: Dictionary = game._npc_hurt_v161(null, 10.0, {"x": 1.0, "z": 2.0}, shout161)
	var b12c_161: Dictionary = game._npc_hurt_v161({"flash": 0.0}, 10.0, {"x": 1.0, "z": 2.0}, shout161)
	var b12d_161: Dictionary = game._npc_hurt_v161({"hp": "bad"}, 10.0, {"x": 1.0, "z": 2.0}, shout161)
	var b12e_161: Dictionary = game._npc_hurt_v161({"hp": INF}, 10.0, {"x": 1.0, "z": 2.0}, shout161)
	var b12f_161: Dictionary = game._npc_hurt_v161({"hp": null}, 10.0, {"x": 1.0, "z": 2.0}, shout161)
	expect(b12a_161.is_empty() and b12b_161.is_empty() and b12c_161.is_empty() and b12d_161.is_empty() and b12e_161.is_empty() and b12f_161.is_empty() and log161.is_empty(), "npcHurt invalid victim records string null missing hp string hp infinite hp and null hp return empty with no shout")
	var v13a_161: Dictionary = {"hp": 10.0, "guard": "bad"}
	var v13b_161: Dictionary = {"hp": 10.0, "guard": 1}
	var v13c_161: Dictionary = {"hp": 10.0, "dead": "bad"}
	var v13d_161: Dictionary = {"hp": 10.0, "dead": 1}
	log161.clear()
	var b13a_161: Dictionary = game._npc_hurt_v161(v13a_161, 5.0, {"x": 1.0, "z": 2.0}, shout161)
	var b13b_161: Dictionary = game._npc_hurt_v161(v13b_161, 5.0, {"x": 1.0, "z": 2.0}, shout161)
	var b13c_161: Dictionary = game._npc_hurt_v161(v13c_161, 5.0, {"x": 1.0, "z": 2.0}, shout161)
	var b13d_161: Dictionary = game._npc_hurt_v161(v13d_161, 5.0, {"x": 1.0, "z": 2.0}, shout161)
	expect(b13a_161.is_empty() and b13b_161.is_empty() and b13c_161.is_empty() and b13d_161.is_empty() and is_equal_approx(float(v13a_161.get("hp", -1.0)), 10.0) and is_equal_approx(float(v13b_161.get("hp", -1.0)), 10.0) and is_equal_approx(float(v13c_161.get("hp", -1.0)), 10.0) and is_equal_approx(float(v13d_161.get("hp", -1.0)), 10.0) and not v13a_161.has("flash") and log161.is_empty(), "npcHurt present guard or dead flags with string or int values return empty with every victim hp unchanged and no flash or shout")
	var clog161: Array = []
	var probe161 := func(pn161, psx161, psz161):
		clog161.append([float(pn161.get("hp", -999.0)), float(pn161.get("flash", -999.0)), float(pn161.get("hitT", -999.0)), psx161, psz161])
	var c14_161: Array = mk161.call()
	var v14_161: Dictionary = c14_161[0]
	v14_161["guard"] = true
	log161.clear()
	var r14_161: Dictionary = game._npc_hurt_v161(v14_161, 20.0, c14_161[1], probe161)
	expect(String(r14_161.get("branch", "")) == "guard_hit" and clog161 == [[89.0, 1.0, 0.4, 3.0, 4.0]] and log161.is_empty(), "npcHurt shout counterpart is called only after flash hp and hitT writes with the scaled guard hp already visible")
	var c15_161: Array = mk161.call()
	var v15_161: Dictionary = c15_161[0]
	v15_161["hp"] = 5.0
	log161.clear()
	var r15_161: Dictionary = game._npc_hurt_v161(v15_161, 0.0, c15_161[1], shout161)
	var ok15_161: bool = bool(r15_161.get("applied", false)) == true and bool(r15_161.get("killed", true)) == false and is_equal_approx(float(v15_161.get("hp", -1.0)), 5.0) and not v15_161.has("deadT") and is_equal_approx(float(v15_161.get("flash", -1.0)), 1.0) and log161 == [["shout", "N1", 3.0, 4.0]]
	var v15b_161: Dictionary = {"hp": 0.0, "guard": false, "dead": false, "name": "NZ"}
	log161.clear()
	var r15b_161: Dictionary = game._npc_hurt_v161(v15b_161, 0.0, {"x": 7.0, "z": -1.0}, shout161)
	expect(ok15_161 and bool(r15b_161.get("killed", false)) == true and is_equal_approx(float(v15b_161.get("hp", 999.0)), 0.0) and bool(v15b_161.get("dead", false)) == true and is_equal_approx(float(v15b_161.get("deadT", -1.0)), 0.0) and log161 == [["shout", "NZ", 7.0, -1.0]], "npcHurt zero damage leaves a living victim alive yet still flashes and shouts and kills a victim already at zero hp")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var c16_161: Array = mk161.call()
	log161.clear()
	var r16_161: Dictionary = game._npc_hurt_v161(c16_161[0], 20.0, c16_161[1], shout161)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_161.get("branch", "")) == "plain" and is_equal_approx(float((c16_161[0] as Dictionary).get("hp", -1.0)), 80.0) and log161 == [["shout", "N1", 3.0, 4.0]], "npcHurt exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 162 (#11 slice 54): source
	# part-001:3711 npcSay over caller NPC
	# records with a caller symMat counterpart.
	# npcAnim onward, production NPCS reads
	# and production wiring not migrated, no
	# production caller, no switch lifted.
	var log162: Array = []
	var sym162 := func(sc162):
		log162.append(["sym", sc162])
		return {"map": sc162, "transparent": true}
	var mk162 := func():
		var v162: Dictionary = {"name": "N1", "bch": null, "bub": {"material": {"map": "old"}, "visible": false}}
		return v162
	var v1_162: Dictionary = mk162.call()
	log162.clear()
	var r1_162: Dictionary = game._npc_say_v162(v1_162, "sword", sym162)
	var b1_162: Dictionary = v1_162["bub"]
	expect(bool(r1_162.get("applied", false)) == true and String(r1_162.get("branch", "")) == "set" and r1_162.get("prev_bch", "x") == null and String(r1_162.get("ch", "")) == "sword" and bool(r1_162.get("bub_visible", false)) == true and bool(r1_162.get("material_set", false)) == true and int(r1_162.get("sym_calls", -1)) == 1 and String(v1_162.get("bch", "")) == "sword" and bool(b1_162.get("visible", false)) == true and (b1_162["material"] as Dictionary).get("map", "") == "sword" and log162 == [["sym", "sword"]], "npcSay new truthy ch sets bch and bubble material from symMat and shows the bubble")
	var v2_162: Dictionary = {"bch": "sword", "bub": {"material": {"map": "old"}, "visible": true}}
	log162.clear()
	var r2_162: Dictionary = game._npc_say_v162(v2_162, "sword", sym162)
	var b2_162: Dictionary = v2_162["bub"]
	expect(bool(r2_162.get("applied", false)) == true and String(r2_162.get("branch", "")) == "unchanged" and int(r2_162.get("sym_calls", -1)) == 0 and bool(r2_162.get("material_set", true)) == false and bool(r2_162.get("bub_visible", false)) == true and String(v2_162.get("bch", "")) == "sword" and (b2_162["material"] as Dictionary).get("map", "") == "old" and bool(b2_162.get("visible", false)) == true and log162.is_empty(), "npcSay same ch as current bch returns unchanged with no symMat call and the bubble untouched")
	var v3_162: Dictionary = {"bch": "chat", "bub": {"material": {"map": "old"}, "visible": true}}
	log162.clear()
	var r3_162: Dictionary = game._npc_say_v162(v3_162, null, sym162)
	var b3_162: Dictionary = v3_162["bub"]
	expect(String(r3_162.get("branch", "")) == "clear" and r3_162.get("prev_bch", "x") == "chat" and r3_162.get("ch", "x") == null and bool(r3_162.get("bub_visible", true)) == false and bool(r3_162.get("material_set", true)) == false and int(r3_162.get("sym_calls", -1)) == 0 and v3_162.get("bch", "x") == null and bool(b3_162.get("visible", true)) == false and (b3_162["material"] as Dictionary).get("map", "") == "old" and log162.is_empty(), "npcSay null ch clears bch hides the bubble and leaves its material untouched with no symMat call")
	var v4_162: Dictionary = {"bch": null, "bub": {"material": {"map": "old"}, "visible": true}}
	log162.clear()
	var r4_162: Dictionary = game._npc_say_v162(v4_162, "", sym162)
	var r4b_162: Dictionary = game._npc_say_v162(v4_162, "", sym162)
	var b4_162: Dictionary = v4_162["bub"]
	expect(String(r4_162.get("branch", "")) == "clear" and String(r4_162.get("ch", "x")) == "" and r4_162.get("prev_bch", "x") == null and String(r4b_162.get("branch", "")) == "unchanged" and typeof(v4_162.get("bch", null)) == TYPE_STRING and String(v4_162.get("bch", "x")) == "" and bool(b4_162.get("visible", true)) == false and (b4_162["material"] as Dictionary).get("map", "") == "old" and int(r4_162.get("sym_calls", -1)) == 0 and int(r4b_162.get("sym_calls", -1)) == 0 and log162.is_empty(), "npcSay empty string is a distinct falsy ch clearing null once then unchanged on repeat with no symMat call")
	var v5_162: Dictionary = {"bch": "chat"}
	var v5b_162: Dictionary = {"bch": "alert", "bub": {"material": 123, "visible": "bad"}}
	log162.clear()
	var r5_162: Dictionary = game._npc_say_v162(v5_162, "chat", sym162)
	var r5b_162: Dictionary = game._npc_say_v162(v5b_162, "alert", sym162)
	expect(String(r5_162.get("branch", "")) == "unchanged" and bool(r5_162.get("bub_visible", true)) == false and not v5_162.has("bub") and String(r5b_162.get("branch", "")) == "unchanged" and (v5b_162["bub"] as Dictionary).get("visible", "") == "bad" and int((v5b_162["bub"] as Dictionary).get("material", -1)) == 123 and log162.is_empty(), "npcSay unchanged branch returns before any bubble access even with a missing or corrupt bubble record")
	var v6_162: Dictionary = {"bch": "chat", "bub": {"material": {"map": "old"}, "visible": false}}
	log162.clear()
	var r6_162: Dictionary = game._npc_say_v162(v6_162, "alert", sym162)
	var b6_162: Dictionary = v6_162["bub"]
	expect(String(r6_162.get("branch", "")) == "set" and r6_162.get("prev_bch", "") == "chat" and String(v6_162.get("bch", "")) == "alert" and (b6_162["material"] as Dictionary).get("map", "") == "alert" and bool(b6_162["material"].get("transparent", false)) == true and bool(b6_162.get("visible", false)) == true and log162 == [["sym", "alert"]], "npcSay different truthy ch replaces bch and the bubble material and keeps the bubble visible")
	var v7_162: Dictionary = {"bub": {"material": {"map": "old"}, "visible": true}}
	log162.clear()
	var r7_162: Dictionary = game._npc_say_v162(v7_162, null, sym162)
	expect(String(r7_162.get("branch", "")) == "unchanged" and r7_162.get("prev_bch", "x") == null and not v7_162.has("bch") and bool((v7_162["bub"] as Dictionary).get("visible", false)) == true and (v7_162["bub"] as Dictionary)["material"].get("map", "") == "old" and int(r7_162.get("sym_calls", -1)) == 0 and log162.is_empty(), "npcSay absent bch reads as null so a null ch is unchanged writes no bch and leaves the bubble visible")
	var v8_162: Dictionary = {"bub": {"material": null, "visible": false}}
	log162.clear()
	var r8_162: Dictionary = game._npc_say_v162(v8_162, "chat", sym162)
	var b8_162: Dictionary = v8_162["bub"]
	expect(String(r8_162.get("branch", "")) == "set" and r8_162.get("prev_bch", "x") == null and String(v8_162.get("bch", "")) == "chat" and (b8_162["material"] as Dictionary).get("map", "") == "chat" and bool(b8_162.get("visible", false)) == true and log162 == [["sym", "chat"]], "npcSay absent bch with a truthy ch sets bch and a null bubble material from symMat")
	var v9_162: Dictionary = {"bch": null, "bub": {"material": {"map": "old"}, "visible": false}}
	log162.clear()
	var b9a_162: Dictionary = game._npc_say_v162(v9_162, 1, sym162)
	var b9b_162: Dictionary = game._npc_say_v162(v9_162, true, sym162)
	var b9c_162: Dictionary = game._npc_say_v162(v9_162, [], sym162)
	var b9d_162: Dictionary = game._npc_say_v162(v9_162, {}, sym162)
	expect(b9a_162.is_empty() and b9b_162.is_empty() and b9c_162.is_empty() and b9d_162.is_empty() and v9_162.get("bch", "x") == null and (v9_162["bub"] as Dictionary)["material"].get("map", "") == "old" and bool((v9_162["bub"] as Dictionary).get("visible", true)) == false and log162.is_empty(), "npcSay invalid ch scalars int bool array and dict return empty with bch and bubble unchanged and no symMat call")
	var v10a_162: Dictionary = {"bch": 1, "bub": {"material": {"map": "old"}, "visible": false}}
	var v10b_162: Dictionary = {"bch": true, "bub": {"material": {"map": "old"}, "visible": false}}
	var v10c_162: Dictionary = {"bch": [], "bub": {"material": {"map": "old"}, "visible": false}}
	var v10d_162: Dictionary = {"bch": {}, "bub": {"material": {"map": "old"}, "visible": false}}
	log162.clear()
	var b10a_162: Dictionary = game._npc_say_v162(v10a_162, "chat", sym162)
	var b10b_162: Dictionary = game._npc_say_v162(v10b_162, "chat", sym162)
	var b10c_162: Dictionary = game._npc_say_v162(v10c_162, "chat", sym162)
	var b10d_162: Dictionary = game._npc_say_v162(v10d_162, "chat", sym162)
	expect(b10a_162.is_empty() and b10b_162.is_empty() and b10c_162.is_empty() and b10d_162.is_empty() and int(v10a_162.get("bch", -1)) == 1 and bool(v10b_162.get("bch", false)) == true and (v10a_162["bub"] as Dictionary)["material"].get("map", "") == "old" and log162.is_empty(), "npcSay present bch with int bool array or dict values return empty with no writes and no symMat call")
	var v11a_162: Dictionary = {"bch": null}
	var v11b_162: Dictionary = {"bch": "chat"}
	var v11c_162: Dictionary = {"bch": null, "bub": "bad"}
	var v11d_162: Dictionary = {"bch": null, "bub": {"visible": "bad", "material": {"map": "old"}}}
	var v11e_162: Dictionary = {"bch": null, "bub": {"visible": false, "material": "bad"}}
	log162.clear()
	var b11a_162: Dictionary = game._npc_say_v162(v11a_162, "chat", sym162)
	var b11b_162: Dictionary = game._npc_say_v162(v11b_162, null, sym162)
	var b11c_162: Dictionary = game._npc_say_v162(v11c_162, "chat", sym162)
	var b11d_162: Dictionary = game._npc_say_v162(v11d_162, "chat", sym162)
	var b11e_162: Dictionary = game._npc_say_v162(v11e_162, "chat", sym162)
	expect(b11a_162.is_empty() and b11b_162.is_empty() and b11c_162.is_empty() and b11d_162.is_empty() and b11e_162.is_empty() and not v11a_162.has("bub") and String(v11b_162.get("bch", "")) == "chat" and (v11d_162["bub"] as Dictionary).get("visible", "") == "bad" and (v11e_162["bub"] as Dictionary).get("material", "") == "bad" and log162.is_empty(), "npcSay missing or invalid bubble records on a changed ch return empty before any symMat call with bch unchanged")
	var badret162 := func(sc162):
		log162.append(["sym", sc162])
		return "material-string"
	var nullret162 := func(sc162):
		log162.append(["sym", sc162])
		return null
	var intret162 := func(sc162):
		log162.append(["sym", sc162])
		return 5
	var v12_162: Dictionary = {"bch": null, "bub": {"material": {"map": "old"}, "visible": false}}
	log162.clear()
	var b12a_162: Dictionary = game._npc_say_v162(v12_162, "chat", badret162)
	var b12b_162: Dictionary = game._npc_say_v162(v12_162, "chat", nullret162)
	var b12c_162: Dictionary = game._npc_say_v162(v12_162, "chat", intret162)
	expect(b12a_162.is_empty() and b12b_162.is_empty() and b12c_162.is_empty() and v12_162.get("bch", "x") == null and (v12_162["bub"] as Dictionary)["material"].get("map", "") == "old" and bool((v12_162["bub"] as Dictionary).get("visible", true)) == false and log162 == [["sym", "chat"], ["sym", "chat"], ["sym", "chat"]], "npcSay symMat counterpart returning a string null or int returns empty with bch and bubble unchanged after the call")
	var v13_162: Dictionary = {"bch": "chat", "bub": {"material": {"map": "old"}, "visible": true}}
	var v13b_162: Dictionary = {"bch": null, "bub": {"material": {"map": "old"}, "visible": false}}
	log162.clear()
	var b13a_162: Dictionary = game._npc_say_v162(v13_162, "chat", Callable())
	var b13b_162: Dictionary = game._npc_say_v162(v13_162, "chat", null)
	var b13c_162: Dictionary = game._npc_say_v162(v13_162, "chat", "bad")
	var b13d_162: Dictionary = game._npc_say_v162(v13b_162, "sword", Callable())
	expect(b13a_162.is_empty() and b13b_162.is_empty() and b13c_162.is_empty() and b13d_162.is_empty() and String(v13_162.get("bch", "")) == "chat" and bool((v13_162["bub"] as Dictionary).get("visible", false)) == true and v13b_162.get("bch", "x") == null and log162.is_empty(), "npcSay missing or invalid symMat counterparts return empty upfront even on the unchanged branch with no writes")
	log162.clear()
	var b14a_162: Dictionary = game._npc_say_v162("bad", "chat", sym162)
	var b14b_162: Dictionary = game._npc_say_v162(null, "chat", sym162)
	var b14c_162: Dictionary = game._npc_say_v162([], "chat", sym162)
	expect(b14a_162.is_empty() and b14b_162.is_empty() and b14c_162.is_empty() and log162.is_empty(), "npcSay invalid npc records string null and array return empty with no symMat call")
	var v15_162: Dictionary = {"bch": "old", "bub": {"material": {"map": "old"}, "visible": false}}
	var probe162: Array = []
	var symprobe162 := func(sc162):
		probe162.append([sc162, v15_162.get("bch", "none")])
		return {"map": sc162}
	var r15_162: Dictionary = game._npc_say_v162(v15_162, "new", symprobe162)
	expect(String(r15_162.get("branch", "")) == "set" and probe162 == [["new", "old"]] and String(v15_162.get("bch", "")) == "new" and (v15_162["bub"] as Dictionary)["material"].get("map", "") == "new", "npcSay symMat counterpart is resolved before the bch write so it still observes the previous bch")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_162: Dictionary = mk162.call()
	log162.clear()
	var r16_162: Dictionary = game._npc_say_v162(v16_162, "shield", sym162)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_162.get("branch", "")) == "set" and String(v16_162.get("bch", "")) == "shield" and log162 == [["sym", "shield"]], "npcSay exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 163 (#11 slice 55): source
	# part-001:3712-3729 npcAnim over caller
	# NPC records with a caller emissive
	# counterpart. updateNPC onward,
	# production NPCS reads and production
	# wiring not migrated, no production
	# caller, no switch lifted.
	var log163: Array = []
	var em163 := func(r163, g163, b163, rec163):
		log163.append([r163, g163, b163, String((rec163 as Dictionary).get("name", ""))])
	var mk163 := func():
		var v163: Dictionary = {"name": "N1", "at": 0.0, "dead": false, "mv": false, "spd": 0.0, "hitT": 0.0, "atkT": 0.0, "flash": 0.0, "deadA": 0.0, "st": "idle", "chat": null, "piv": {"rotation_x": 0.0, "rotation_z": 0.0, "position_y": 0.0}, "mat": {"emissive": "caller"}}
		return v163
	var v1_163: Dictionary = mk163.call()
	v1_163["at"] = 1.5
	v1_163["flash"] = 0.7
	v1_163["deadA"] = 0.25
	(v1_163["piv"] as Dictionary)["rotation_x"] = 0.11
	(v1_163["piv"] as Dictionary)["rotation_z"] = 0.22
	(v1_163["piv"] as Dictionary)["position_y"] = 0.33
	log163.clear()
	var r1_163: Dictionary = game._npc_anim_v163(v1_163, 0.1, 71.0, em163)
	expect(bool(r1_163.get("applied", true)) == false and String(r1_163.get("branch", "")) == "far" and int(r1_163.get("emissive_calls", -1)) == 0 and is_equal_approx(float(r1_163.get("at", -1.0)), 1.5) and is_equal_approx(float(v1_163.get("at", -1.0)), 1.5) and is_equal_approx(float(v1_163.get("flash", -1.0)), 0.7) and is_equal_approx(float((v1_163["piv"] as Dictionary).get("rotation_x", -1.0)), 0.11) and is_equal_approx(float((v1_163["piv"] as Dictionary).get("rotation_z", -1.0)), 0.22) and is_equal_approx(float((v1_163["piv"] as Dictionary).get("position_y", -1.0)), 0.33) and log163.is_empty(), "npcAnim living victim beyond 70 returns far before any at piv flash write or emissive call")
	var v2_163: Dictionary = mk163.call()
	v2_163["at"] = 0.0
	log163.clear()
	var r2_163: Dictionary = game._npc_anim_v163(v2_163, 0.1, 70.0, em163)
	expect(bool(r2_163.get("applied", false)) == true and String(r2_163.get("branch", "")) == "idle" and is_equal_approx(float(r2_163.get("at", -1.0)), 0.1) and int(r2_163.get("emissive_calls", -1)) == 1 and log163.size() == 1, "npcAnim living victim at exactly 70 is not far and advances at then runs the living pose")
	var v3_163: Dictionary = mk163.call()
	v3_163["dead"] = true
	v3_163["deadA"] = 0.5
	v3_163["flash"] = 0.7
	v3_163["at"] = 0.0
	(v3_163["piv"] as Dictionary)["rotation_x"] = 9.0
	log163.clear()
	var r3_163: Dictionary = game._npc_anim_v163(v3_163, 0.25, 100.0, em163)
	expect(String(r3_163.get("branch", "")) == "dead" and is_equal_approx(float(r3_163.get("dead_a", -1.0)), 1.0) and is_equal_approx(float(r3_163.get("rotation_x", 0.0)), -1.52) and is_equal_approx(float(r3_163.get("rotation_z", 9.0)), 0.0) and is_equal_approx(float(r3_163.get("position_y", 9.0)), -0.1) and is_equal_approx(float(v3_163.get("flash", -1.0)), 0.7) and is_equal_approx(float(r3_163.get("flash", -1.0)), 0.7) and is_equal_approx(float(v3_163.get("at", -1.0)), 0.25) and log163 == [[0.0, 0.0, 0.0, "N1"]], "npcAnim dead victim beyond 70 still falls with deadA clamped to 1 rotation set directly flash untouched and black emissive")
	var v4_163: Dictionary = mk163.call()
	v4_163["dead"] = true
	v4_163["deadA"] = 0.0
	v4_163["at"] = 2.0
	log163.clear()
	var r4_163: Dictionary = game._npc_anim_v163(v4_163, 0.1, 10.0, em163)
	var k4_163: float = 1.0 - pow(1.0 - 0.24, 3.0)
	expect(String(r4_163.get("branch", "")) == "dead" and is_equal_approx(float(r4_163.get("dead_a", -1.0)), 0.24) and is_equal_approx(float(r4_163.get("rotation_x", 0.0)), -1.52 * k4_163) and is_equal_approx(float(r4_163.get("y", 9.0)), -0.1 * k4_163) and is_equal_approx(float(v4_163.get("at", -1.0)), 2.1) and log163.size() == 1, "npcAnim partial dead fall advances deadA by dt times 2.4 and applies the cubic fall pose")
	var v5_163: Dictionary = mk163.call()
	v5_163["hitT"] = 0.2
	v5_163["deadA"] = 0.5
	v5_163["flash"] = 1.0
	v5_163["at"] = 0.0
	log163.clear()
	var r5_163: Dictionary = game._npc_anim_v163(v5_163, 0.1, 10.0, em163)
	expect(String(r5_163.get("branch", "")) == "hit" and is_equal_approx(float(r5_163.get("rx", 9.0)), -0.3) and is_equal_approx(float(r5_163.get("rotation_x", 9.0)), -0.3) and is_equal_approx(float(v5_163.get("deadA", 9.0)), 0.0) and is_equal_approx(float(v5_163.get("flash", -1.0)), 0.6) and is_equal_approx(float(r5_163.get("emissive_r", -1.0)), 0.48) and is_equal_approx(float(r5_163.get("emissive_g", -1.0)), 0.036) and is_equal_approx(float(r5_163.get("emissive_b", -1.0)), 0.018) and log163.size() == 1, "npcAnim hit branch recoils rx by minus 0.3 at half hitT resets deadA decays flash and sets scaled emissive")
	var v6_163: Dictionary = mk163.call()
	v6_163["atkT"] = 0.3
	v6_163["hitT"] = 0.0
	log163.clear()
	var r6_163: Dictionary = game._npc_anim_v163(v6_163, 0.1, 10.0, em163)
	expect(String(r6_163.get("branch", "")) == "atk" and is_equal_approx(float(r6_163.get("rx", 0.0)), 0.6) and is_equal_approx(float(r6_163.get("rz", 0.0)), 0.18) and is_equal_approx(float(r6_163.get("y", 0.0)), 0.03) and is_equal_approx(float(r6_163.get("rotation_x", 0.0)), 0.6) and is_equal_approx(float(r6_163.get("rotation_z", 0.0)), 0.18), "npcAnim attack branch at half atkT gives full rx rz and y pose values")
	var v7_163: Dictionary = mk163.call()
	v7_163["mv"] = true
	v7_163["spd"] = 2.0
	v7_163["at"] = 0.0
	log163.clear()
	var r7_163: Dictionary = game._npc_anim_v163(v7_163, 0.1, 10.0, em163)
	var t7_163: float = 0.1 * (0.8 + 2.0 * 0.62)
	var f7_163: float = t7_163 * 5.4
	expect(String(r7_163.get("branch", "")) == "move_walk" and is_equal_approx(float(r7_163.get("at", -1.0)), t7_163) and is_equal_approx(float(r7_163.get("rx", 0.0)), 0.07) and is_equal_approx(float(r7_163.get("rz", 0.0)), sin(f7_163) * 0.03) and is_equal_approx(float(r7_163.get("y", 0.0)), absf(sin(f7_163)) * 0.045), "npcAnim walk branch advances at with the moving factor and uses walk frequency and amplitudes")
	var v8_163: Dictionary = mk163.call()
	v8_163["mv"] = true
	v8_163["spd"] = 5.0
	v8_163["at"] = 0.0
	log163.clear()
	var r8_163: Dictionary = game._npc_anim_v163(v8_163, 0.1, 10.0, em163)
	var t8_163: float = 0.1 * (0.8 + 5.0 * 0.62)
	var f8_163: float = t8_163 * 7.0
	expect(String(r8_163.get("branch", "")) == "move_run" and is_equal_approx(float(r8_163.get("at", -1.0)), t8_163) and is_equal_approx(float(r8_163.get("rx", 0.0)), 0.17) and is_equal_approx(float(r8_163.get("rz", 0.0)), sin(f8_163) * 0.055) and is_equal_approx(float(r8_163.get("y", 0.0)), absf(sin(f8_163)) * 0.08), "npcAnim run branch above speed 4 advances at with run factor and uses run frequency and amplitudes")
	var v9_163: Dictionary = mk163.call()
	v9_163["st"] = "work"
	v9_163["at"] = 0.0
	log163.clear()
	var r9_163: Dictionary = game._npc_anim_v163(v9_163, 0.1, 10.0, em163)
	expect(String(r9_163.get("branch", "")) == "work" and is_equal_approx(float(r9_163.get("rx", 0.0)), 0.3 + 0.24 * sin(0.1 * 3.1)) and is_equal_approx(float(r9_163.get("rz", 0.0)), 0.07 * sin(0.1 * 1.55)) and is_equal_approx(float(r9_163.get("y", 9.0)), 0.0), "npcAnim work branch uses the work pose around the 0.3 base rx")
	var v10_163: Dictionary = mk163.call()
	v10_163["st"] = "talk"
	v10_163["at"] = 0.0
	log163.clear()
	var r10_163: Dictionary = game._npc_anim_v163(v10_163, 0.1, 10.0, em163)
	expect(String(r10_163.get("branch", "")) == "talk" and is_equal_approx(float(r10_163.get("rx", 0.0)), 0.03 * sin(0.1 * 2.2)) and is_equal_approx(float(r10_163.get("rz", 0.0)), 0.035 * sin(0.1 * 1.1)) and is_equal_approx(float(r10_163.get("y", 0.0)), 0.01 * sin(0.1 * 2.2)), "npcAnim talk state branch uses the talk pose frequencies and amplitudes")
	var v11_163: Dictionary = mk163.call()
	v11_163["st"] = "idle"
	v11_163["chat"] = {}
	v11_163["at"] = 0.0
	log163.clear()
	var r11_163: Dictionary = game._npc_anim_v163(v11_163, 0.1, 10.0, em163)
	var v11b_163: Dictionary = mk163.call()
	v11b_163["st"] = "idle"
	v11b_163["chat"] = false
	v11b_163["at"] = 0.0
	log163.clear()
	var r11b_163: Dictionary = game._npc_anim_v163(v11b_163, 0.1, 10.0, em163)
	expect(String(r11_163.get("branch", "")) == "talk" and String(r11b_163.get("branch", "")) == "idle" and is_equal_approx(float(r11b_163.get("rx", 0.0)), 0.015 * sin(0.1 * 1.9)) and is_equal_approx(float(r11b_163.get("rz", 0.0)), 0.012 * sin(0.1 * 1.35)) and is_equal_approx(float(r11b_163.get("y", 0.0)), 0.009 * sin(0.1 * 1.9)), "npcAnim a present chat dict takes the talk branch while chat false falls through to the idle breathing pose")
	var v12_163: Dictionary = mk163.call()
	v12_163["st"] = "idle"
	v12_163["chat"] = null
	v12_163["at"] = 1.0
	log163.clear()
	var r12_163: Dictionary = game._npc_anim_v163(v12_163, 0.1, 10.0, em163)
	expect(String(r12_163.get("branch", "")) == "idle" and is_equal_approx(float(r12_163.get("at", -1.0)), 1.1) and is_equal_approx(float(r12_163.get("rx", 0.0)), 0.015 * sin(1.1 * 1.9)) and is_equal_approx(float(r12_163.get("rotation_x", 0.0)), 0.015 * sin(1.1 * 1.9)) and is_equal_approx(float(v12_163.get("deadA", 9.0)), 0.0), "npcAnim idle branch breathes from the advanced at time and resets deadA")
	var v13_163: Dictionary = mk163.call()
	v13_163["hitT"] = 0.2
	(v13_163["piv"] as Dictionary)["rotation_x"] = 1.0
	(v13_163["piv"] as Dictionary)["rotation_z"] = 1.0
	(v13_163["piv"] as Dictionary)["position_y"] = 1.0
	log163.clear()
	var r13_163: Dictionary = game._npc_anim_v163(v13_163, 0.01, 10.0, em163)
	expect(String(r13_163.get("branch", "")) == "hit" and is_equal_approx(float(r13_163.get("rotation_x", 0.0)), 0.87) and is_equal_approx(float(r13_163.get("rotation_z", 0.0)), 0.9) and is_equal_approx(float(r13_163.get("position_y", 0.0)), 0.9), "npcAnim living pose eases piv by min 1 dt times 10 from the current rotation toward the target pose")
	var v14_163: Dictionary = mk163.call()
	v14_163["flash"] = 0.1
	v14_163["deadA"] = 0.8
	v14_163["at"] = 0.0
	log163.clear()
	var r14_163: Dictionary = game._npc_anim_v163(v14_163, 0.1, 10.0, em163)
	expect(String(r14_163.get("branch", "")) == "idle" and is_equal_approx(float(r14_163.get("flash", 9.0)), 0.0) and is_equal_approx(float(r14_163.get("emissive_r", 9.0)), 0.0) and is_equal_approx(float(v14_163.get("flash", 9.0)), 0.0) and is_equal_approx(float(v14_163.get("deadA", 9.0)), 0.0) and log163 == [[0.0, 0.0, 0.0, "N1"]], "npcAnim flash decay clamps at zero with zero emissive and a living branch resets deadA to zero")
	var s1_163: Dictionary = mk163.call()
	s1_163["at"] = 3.0
	(s1_163["piv"] as Dictionary)["rotation_x"] = 0.4
	log163.clear()
	var bad1_163: Dictionary = game._npc_anim_v163(s1_163, -0.1, 10.0, em163)
	var bad2_163: Dictionary = game._npc_anim_v163(s1_163, 0.1, -1.0, em163)
	var bad3_163: Dictionary = game._npc_anim_v163(s1_163, "bad", 10.0, em163)
	var bad4_163: Dictionary = game._npc_anim_v163(s1_163, 0.1, INF, em163)
	var bad5_163: Dictionary = game._npc_anim_v163(s1_163, 0.1, 10.0, Callable())
	var bad6_163: Dictionary = game._npc_anim_v163(s1_163, 0.1, 10.0, null)
	var bad7_163: Dictionary = game._npc_anim_v163(s1_163, 0.1, 10.0, "bad")
	var bad8_163: Dictionary = game._npc_anim_v163("bad", 0.1, 10.0, em163)
	var bad9_163: Dictionary = game._npc_anim_v163(null, 0.1, 10.0, em163)
	var bad10_163: Dictionary = game._npc_anim_v163([], 0.1, 10.0, em163)
	var s2_163: Dictionary = mk163.call()
	s2_163.erase("piv")
	var bad11_163: Dictionary = game._npc_anim_v163(s2_163, 0.1, 10.0, em163)
	var s3_163: Dictionary = mk163.call()
	s3_163["piv"] = "bad"
	var bad12_163: Dictionary = game._npc_anim_v163(s3_163, 0.1, 10.0, em163)
	var s4_163: Dictionary = mk163.call()
	(s4_163["piv"] as Dictionary)["rotation_x"] = "bad"
	var bad13_163: Dictionary = game._npc_anim_v163(s4_163, 0.1, 10.0, em163)
	var s5_163: Dictionary = mk163.call()
	s5_163["mat"] = "bad"
	var bad14_163: Dictionary = game._npc_anim_v163(s5_163, 0.1, 10.0, em163)
	var s6_163: Dictionary = mk163.call()
	s6_163["at"] = "bad"
	var bad15_163: Dictionary = game._npc_anim_v163(s6_163, 0.1, 10.0, em163)
	var s7_163: Dictionary = mk163.call()
	s7_163["dead"] = "bad"
	var bad16_163: Dictionary = game._npc_anim_v163(s7_163, 0.1, 10.0, em163)
	var s8_163: Dictionary = mk163.call()
	s8_163["mv"] = 1
	var bad17_163: Dictionary = game._npc_anim_v163(s8_163, 0.1, 10.0, em163)
	var s9_163: Dictionary = mk163.call()
	s9_163["st"] = 5
	var bad18_163: Dictionary = game._npc_anim_v163(s9_163, 0.1, 10.0, em163)
	var s10_163: Dictionary = mk163.call()
	s10_163["chat"] = 5
	var bad19_163: Dictionary = game._npc_anim_v163(s10_163, 0.1, 10.0, em163)
	var s11_163: Dictionary = mk163.call()
	s11_163["spd"] = "bad"
	var bad20_163: Dictionary = game._npc_anim_v163(s11_163, 0.1, 10.0, em163)
	expect(bad1_163.is_empty() and bad2_163.is_empty() and bad3_163.is_empty() and bad4_163.is_empty() and bad5_163.is_empty() and bad6_163.is_empty() and bad7_163.is_empty() and bad8_163.is_empty() and bad9_163.is_empty() and bad10_163.is_empty() and bad11_163.is_empty() and bad12_163.is_empty() and bad13_163.is_empty() and bad14_163.is_empty() and bad15_163.is_empty() and bad16_163.is_empty() and bad17_163.is_empty() and bad18_163.is_empty() and bad19_163.is_empty() and bad20_163.is_empty() and is_equal_approx(float(s1_163.get("at", -1.0)), 3.0) and is_equal_approx(float((s1_163["piv"] as Dictionary).get("rotation_x", -1.0)), 0.4) and not s2_163.has("piv") and String((s4_163["piv"] as Dictionary).get("rotation_x", "")) == "bad" and log163.is_empty(), "npcAnim invalid dt d emissive npc piv mat numeric bool st chat inputs return empty before any write or emissive call")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_163: Dictionary = mk163.call()
	log163.clear()
	var r16_163: Dictionary = game._npc_anim_v163(v16_163, 0.1, 10.0, em163)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_163.get("branch", "")) == "idle" and is_equal_approx(float(v16_163.get("at", -1.0)), 0.1) and log163.size() == 1, "npcAnim exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 164 (#11 slice 56): source
	# part-001:3730-3743 updateNPC prologue
	# through far over caller records with
	# caller height say respawn anim goal push
	# keepout farmove unstick must final
	# counterparts. Perception from :3744
	# onward, production reads and wiring not
	# migrated, no production caller.
	var log164: Array = []
	var height164 := func(x164, z164):
		log164.append(["height", x164, z164])
		return 7.5
	var height_bad164 := func(x164b, z164b):
		log164.append(["height", x164b, z164b])
		return "bad"
	var say164 := func(rec164s, ch164s):
		log164.append(["say", ch164s])
	var respawn164 := func(rec164r):
		log164.append(["respawn"])
	var anim164 := func(rec164a, dt164a, d164a):
		log164.append(["anim", dt164a, d164a])
	var goal_near164 := func(rec164g):
		log164.append(["goal"])
		return [3.0, 4.0, "wander"]
	var goal_far164 := func(rec164g2):
		log164.append(["goal"])
		return [30.0, 40.0, "wander"]
	var goal_sleep164 := func(rec164g3):
		log164.append(["goal"])
		return [1.0, 0.0, "sleep"]
	var goal_bad164 := func(rec164g4):
		log164.append(["goal"])
		return "bad"
	var push164 := func(rec164p, rad164p, solid164p, pass164p):
		log164.append(["push", rad164p, pass164p, (solid164p as Array).size()])
	var keepout164 := func(rec164k, castle164k, rad164k):
		log164.append(["keepout", rad164k])
	var farmove164 := func(rec164f, l164f, gx164, gz164, s164):
		log164.append(["farmove", gx164, gz164, s164])
	var unstick164 := func(rec164u, l164u):
		log164.append(["unstick"])
	var must_true164 := func(rec164m):
		log164.append(["must"])
		return true
	var must_false164 := func(rec164m2):
		log164.append(["must"])
		return false
	var must_num164 := func(rec164m3):
		log164.append(["must"])
		return 2
	var final164 := func(rec164fn, dt164fn, flag164fn):
		log164.append(["final", dt164fn, flag164fn])
	var mk164 := func():
		var v164: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.5, "y": 0.0, "dead": false, "mv": true, "spd": 3.0, "sleeping": false, "talking": false, "guard": false, "st": "idle", "sd": 1.0, "cool": 0.05, "alertT": 0.5, "atkT": 0.2, "hitT": 0.1, "stT": 1.0, "helpT": 0.3, "greetT": 0.4, "chatCd": 0.6, "shoutT": 0.7, "warnT": 0.8, "deadT": 0.0, "stillT": 2.0, "inv": null, "v": {"x": 10.0, "z": 20.0}, "L": {"solid": [], "castle": null, "nav18": false}, "g": {"position": {"x": 0.0, "y": 0.0, "z": 0.0}, "rotation": {"y": 0.0}, "visible": true}}
		return v164
	var pl164: Dictionary = {"x": 3.0, "z": 4.0}
	var pl_far164: Dictionary = {"x": 200.0, "z": 0.0}
	var pl_150164: Dictionary = {"x": 150.0, "z": 0.0}
	var v1_164: Dictionary = mk164.call()
	log164.clear()
	var r1_164: Dictionary = game._update_npc_v164(v1_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(bool(r1_164.get("applied", false)) == true and String(r1_164.get("branch", "")) == "near" and is_equal_approx(float(r1_164.get("cool", -1.0)), 0.0) and is_equal_approx(float(r1_164.get("alert_t", -1.0)), 0.4) and is_equal_approx(float(r1_164.get("atk_t", -1.0)), 0.1) and is_equal_approx(float(r1_164.get("hit_t", -1.0)), 0.0) and is_equal_approx(float(v1_164.get("stT", -1.0)), 0.9) and is_equal_approx(float(v1_164.get("warnT", -1.0)), 0.7) and is_equal_approx(float(v1_164.get("y", -1.0)), 7.5) and is_equal_approx(float(((v1_164["g"] as Dictionary)["position"] as Dictionary).get("x", -1.0)), -10.0) and is_equal_approx(float(((v1_164["g"] as Dictionary)["position"] as Dictionary).get("y", -1.0)), 7.5) and is_equal_approx(float(((v1_164["g"] as Dictionary)["position"] as Dictionary).get("z", -1.0)), -20.0) and is_equal_approx(float(((v1_164["g"] as Dictionary)["rotation"] as Dictionary).get("y", -1.0)), 0.5) and is_equal_approx(float(r1_164.get("still_t", -1.0)), 0.0) and bool(r1_164.get("still_reset", true)) == false and bool(v1_164.get("mv", true)) == false and is_equal_approx(float(v1_164.get("spd", -1.0)), 0.0) and bool(r1_164.get("rest", true)) == false and int(r1_164.get("goal_calls", -1)) == 1 and int(r1_164.get("push_calls", -1)) == 0 and log164 == [["height", 0.0, 0.0], ["goal"]], "updateNPC living near decays clamped and unclamped timers writes height and group transform clears mv spd and calls goal once")
	var v2_164: Dictionary = mk164.call()
	v2_164["inv"] = [0.0, 0.0, 0.25]
	log164.clear()
	var r2_164: Dictionary = game._update_npc_v164(v2_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_false164, final164)
	expect(String(r2_164.get("branch", "")) == "near" and bool(r2_164.get("inv_cleared", true)) == false and is_equal_approx(float((v2_164["inv"] as Array)[2]), 0.15), "updateNPC living inv decrements by dt and survives above zero")
	var v3_164: Dictionary = mk164.call()
	v3_164["inv"] = [0.0, 0.0, 0.1]
	log164.clear()
	var r3_164: Dictionary = game._update_npc_v164(v3_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_false164, final164)
	expect(String(r3_164.get("branch", "")) == "near" and bool(r3_164.get("inv_cleared", false)) == true and v3_164.get("inv", "missing") == null, "updateNPC living inv reaching zero clears inv to null")
	var v4_164: Dictionary = mk164.call()
	v4_164["mv"] = false
	v4_164["stillT"] = 6.45
	v4_164["alertT"] = 0.0
	v4_164["chat"] = {"k": 1}
	v4_164["atP"] = true
	v4_164["poi"] = [1.0, 2.0]
	v4_164["path"] = [3.0]
	log164.clear()
	var r4_164: Dictionary = game._update_npc_v164(v4_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_false164, final164)
	expect(String(r4_164.get("branch", "")) == "near" and bool(r4_164.get("still_reset", false)) == true and is_equal_approx(float(r4_164.get("still_t", -1.0)), 0.0) and is_equal_approx(float(v4_164.get("stillT", -1.0)), 0.0) and is_equal_approx(float(v4_164.get("sd", 0.0)), -1.0) and v4_164.get("chat", "missing") == null and bool(v4_164.get("atP", true)) == false and v4_164.get("poi", "missing") == null and v4_164.get("path", "missing") == null and is_equal_approx(float(v4_164.get("stT", -1.0)), 0.0), "updateNPC still above 6.5 while awake and calm resets still chat atP poi stT sd and path")
	var v5_164: Dictionary = mk164.call()
	v5_164["mv"] = false
	v5_164["stillT"] = 6.45
	v5_164["alertT"] = 0.0
	v5_164["st"] = "fight"
	log164.clear()
	var r5_164: Dictionary = game._update_npc_v164(v5_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_false164, final164)
	expect(String(r5_164.get("branch", "")) == "near" and bool(r5_164.get("still_reset", true)) == false and is_equal_approx(float(r5_164.get("still_t", -1.0)), 6.55) and is_equal_approx(float(v5_164.get("sd", 0.0)), 1.0), "updateNPC still above 6.5 in fight state does not reset still or sd")
	var v6_164: Dictionary = mk164.call()
	v6_164["dead"] = true
	v6_164["deadT"] = 4.0
	log164.clear()
	var r6_164: Dictionary = game._update_npc_v164(v6_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(String(r6_164.get("branch", "")) == "dead" and is_equal_approx(float(r6_164.get("dead_t", -1.0)), 4.1) and is_equal_approx(float(v6_164.get("deadT", -1.0)), 4.1) and bool(r6_164.get("visible", false)) == true and bool((v6_164["g"] as Dictionary).get("visible", false)) == true and int(r6_164.get("say_calls", -1)) == 1 and int(r6_164.get("respawn_calls", -1)) == 0 and int(r6_164.get("anim_calls", -1)) == 1 and int(r6_164.get("goal_calls", -1)) == 0 and is_equal_approx(float(v6_164.get("cool", -1.0)), 0.05) and bool(v6_164.get("mv", true)) == false and log164 == [["height", 0.0, 0.0], ["say", null], ["anim", 0.1, 5.0]], "updateNPC dead advances deadT says null stays visible within corpse time animates once and leaves living timers untouched")
	var v7_164: Dictionary = mk164.call()
	v7_164["dead"] = true
	v7_164["deadT"] = 151.0
	log164.clear()
	var r7_164: Dictionary = game._update_npc_v164(v7_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(String(r7_164.get("branch", "")) == "dead" and is_equal_approx(float(r7_164.get("dead_t", -1.0)), 151.1) and bool(r7_164.get("visible", true)) == false and int(r7_164.get("respawn_calls", -1)) == 1 and int(r7_164.get("say_calls", -1)) == 1 and is_equal_approx(float(r7_164.get("alert_t", -1.0)), 0.5), "updateNPC dead past corpse time hides and past respawn time respawns once after say")
	var v8_164: Dictionary = mk164.call()
	v8_164["sleeping"] = true
	v8_164["path"] = [9.0]
	(v8_164["L"] as Dictionary)["castle"] = {"x": 0.0}
	log164.clear()
	var r8_164: Dictionary = game._update_npc_v164(v8_164, 0.1, pl_far164, height164, say164, respawn164, anim164, goal_far164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(String(r8_164.get("branch", "")) == "far" and String(r8_164.get("far_branch", "")) == "direct" and is_equal_approx(float(r8_164.get("gd", -1.0)), 50.0) and is_equal_approx(float(r8_164.get("step", -1.0)), 1.0) and is_equal_approx(float(v8_164.get("x", -1.0)), 0.6) and is_equal_approx(float(v8_164.get("z", -1.0)), 0.8) and bool(v8_164.get("sleeping", true)) == false and bool(r8_164.get("visible", true)) == false and String(v8_164.get("st", "")) == "idle" and v8_164.get("path", "missing") == null and int(r8_164.get("push_calls", -1)) == 1 and int(r8_164.get("keepout_calls", -1)) == 1 and int(r8_164.get("farmove_calls", -1)) == 0 and int(r8_164.get("unstick_calls", -1)) == 0 and int(r8_164.get("must_calls", -1)) == 1 and int(r8_164.get("final_calls", -1)) == 1 and log164.size() == 6, "updateNPC far direct moves by clamped step wakes pushes keepout for civilian with castle and finals when must is true")
	var v9_164: Dictionary = mk164.call()
	v9_164["sleeping"] = true
	(v9_164["L"] as Dictionary)["nav18"] = true
	log164.clear()
	var r9_164: Dictionary = game._update_npc_v164(v9_164, 0.1, pl_far164, height164, say164, respawn164, anim164, goal_far164, push164, keepout164, farmove164, unstick164, must_false164, final164)
	expect(String(r9_164.get("branch", "")) == "far" and String(r9_164.get("far_branch", "")) == "nav18" and is_equal_approx(float(r9_164.get("step", -1.0)), 1.0) and is_equal_approx(float(v9_164.get("x", -1.0)), 0.0) and is_equal_approx(float(v9_164.get("z", -1.0)), 0.0) and bool(v9_164.get("sleeping", true)) == false and int(r9_164.get("farmove_calls", -1)) == 1 and int(r9_164.get("unstick_calls", -1)) == 1 and int(r9_164.get("keepout_calls", -1)) == 0 and int(r9_164.get("final_calls", -1)) == 0, "updateNPC far nav18 delegates the move and unstick and does not final when must is false")
	var v10_164: Dictionary = mk164.call()
	log164.clear()
	var r10_164: Dictionary = game._update_npc_v164(v10_164, 0.1, pl_far164, height164, say164, respawn164, anim164, goal_sleep164, push164, keepout164, farmove164, unstick164, must_false164, final164)
	expect(String(r10_164.get("branch", "")) == "far" and String(r10_164.get("far_branch", "")) == "arrived" and is_equal_approx(float(r10_164.get("gd", -1.0)), 1.0) and is_equal_approx(float(r10_164.get("step", -1.0)), 0.0) and bool(r10_164.get("rest", false)) == true and bool(v10_164.get("sleeping", false)) == true and int(r10_164.get("push_calls", -1)) == 1 and int(r10_164.get("final_calls", -1)) == 0, "updateNPC far arrived within 1.3 sets sleeping from the sleep rest kind and still pushes")
	var v11_164: Dictionary = mk164.call()
	v11_164["guard"] = true
	(v11_164["L"] as Dictionary)["castle"] = {"x": 0.0}
	log164.clear()
	var r11_164: Dictionary = game._update_npc_v164(v11_164, 0.1, pl_far164, height164, say164, respawn164, anim164, goal_far164, push164, keepout164, farmove164, unstick164, must_num164, final164)
	expect(String(r11_164.get("branch", "")) == "far" and String(r11_164.get("far_branch", "")) == "direct" and int(r11_164.get("keepout_calls", -1)) == 0 and int(r11_164.get("push_calls", -1)) == 1 and int(r11_164.get("must_calls", -1)) == 1 and int(r11_164.get("final_calls", -1)) == 1, "updateNPC far guard skips keepout and a numeric must result finals")
	var v12_164: Dictionary = mk164.call()
	log164.clear()
	var r12_164: Dictionary = game._update_npc_v164(v12_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_bad164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(r12_164.is_empty() and is_equal_approx(float(v12_164.get("cool", -1.0)), 0.0) and is_equal_approx(float(v12_164.get("stT", -1.0)), 0.9) and is_equal_approx(float(v12_164.get("y", -1.0)), 7.5) and is_equal_approx(float(((v12_164["g"] as Dictionary)["position"] as Dictionary).get("x", -1.0)), -10.0) and log164 == [["height", 0.0, 0.0], ["goal"]], "updateNPC invalid goal return is empty at the goal call point after height and timer writes")
	var v13_164: Dictionary = mk164.call()
	log164.clear()
	var r13_164: Dictionary = game._update_npc_v164(v13_164, 0.1, pl164, height_bad164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(r13_164.is_empty() and is_equal_approx(float(v13_164.get("cool", -1.0)), 0.05) and is_equal_approx(float(v13_164.get("y", -1.0)), 0.0) and is_equal_approx(float(((v13_164["g"] as Dictionary)["position"] as Dictionary).get("x", -1.0)), 0.0) and log164 == [["height", 0.0, 0.0]], "updateNPC invalid height return is empty before any write")
	var s1_164: Dictionary = mk164.call()
	log164.clear()
	var bad1_164: Dictionary = game._update_npc_v164(s1_164, -0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var bad2_164: Dictionary = game._update_npc_v164(s1_164, "bad", pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var bad3_164: Dictionary = game._update_npc_v164(s1_164, 0.1, {"z": 4.0}, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s4_164: Dictionary = mk164.call()
	s4_164.erase("v")
	var bad4_164: Dictionary = game._update_npc_v164(s4_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s5_164: Dictionary = mk164.call()
	s5_164.erase("L")
	var bad5_164: Dictionary = game._update_npc_v164(s5_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s6_164: Dictionary = mk164.call()
	(s6_164["g"] as Dictionary).erase("position")
	var bad6_164: Dictionary = game._update_npc_v164(s6_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s7_164: Dictionary = mk164.call()
	var bad7_164: Dictionary = game._update_npc_v164(s7_164, 0.1, pl164, Callable(), say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s8_164: Dictionary = mk164.call()
	s8_164["cool"] = "bad"
	var bad8_164: Dictionary = game._update_npc_v164(s8_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s9_164: Dictionary = mk164.call()
	s9_164["inv"] = [1.0, 2.0]
	var bad9_164: Dictionary = game._update_npc_v164(s9_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	var s10_164: Dictionary = mk164.call()
	s10_164["st"] = 5
	var bad10_164: Dictionary = game._update_npc_v164(s10_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(bad1_164.is_empty() and bad2_164.is_empty() and bad3_164.is_empty() and bad4_164.is_empty() and bad5_164.is_empty() and bad6_164.is_empty() and bad7_164.is_empty() and bad8_164.is_empty() and bad9_164.is_empty() and bad10_164.is_empty() and is_equal_approx(float(s1_164.get("cool", -1.0)), 0.05) and is_equal_approx(float(s1_164.get("y", -1.0)), 0.0) and log164.is_empty(), "updateNPC invalid dt player v L g position callback timer inv and st inputs return empty before any write or call")
	var v15_164: Dictionary = mk164.call()
	log164.clear()
	var r15_164: Dictionary = game._update_npc_v164(v15_164, 0.1, pl_150164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	expect(String(r15_164.get("branch", "")) == "near" and is_equal_approx(float(r15_164.get("d", -1.0)), 150.0) and int(r15_164.get("goal_calls", -1)) == 1 and int(r15_164.get("push_calls", -1)) == 0 and log164.size() == 2, "updateNPC at exactly distance 150 stays near with goal called and no push")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_164: Dictionary = mk164.call()
	log164.clear()
	var r16_164: Dictionary = game._update_npc_v164(v16_164, 0.1, pl164, height164, say164, respawn164, anim164, goal_near164, push164, keepout164, farmove164, unstick164, must_true164, final164)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_164.get("branch", "")) == "near" and int(r16_164.get("goal_calls", -1)) == 1 and log164.size() == 2, "updateNPC exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 165 (#11 slice 57): source
	# part-001:3744-3762 updateNPC perception
	# prologue over caller records with
	# caller los counterpart. Branch chain
	# from :3763 onward, faceTo defined but
	# uncalled in slice, production reads
	# and wiring not migrated, no caller.
	var log165: Array = []
	var los_true165 := func(n165l, l165l):
		log165.append(["los"])
		return true
	var los_false165 := func(n165l2, l165l2):
		log165.append(["los"])
		return false
	var los_bad165 := func(n165l3, l165l3):
		log165.append(["los"])
		return "bad"
	var mk165 := func():
		var v165: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": false, "angry": false, "sleeping": false, "alertT": 0.0, "searchT": 0.0, "searchDone": false, "greetT": 0.0, "greet": 0.0, "losOK": false, "lastSeen": null, "heard": null, "inv": null, "chat": null, "mem": {"harmed": 0.0, "helped": 0.0, "saw": false}, "L": {"sus": null}}
		return v165
	var pl165: Dictionary = {"x": 0.0, "z": -3.0}
	var pl_far165: Dictionary = {"x": 0.0, "z": -100.0}
	var pl_side165: Dictionary = {"x": 10.0, "z": 0.0}
	var v1_165: Dictionary = mk165.call()
	v1_165["guard"] = true
	v1_165["angry"] = true
	v1_165["alertT"] = 2.0
	log165.clear()
	var r1_165: Dictionary = game._update_npc_perception_v165(v1_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	expect(bool(r1_165.get("applied", false)) == true and String(r1_165.get("branch", "")) == "perception" and is_equal_approx(float(r1_165.get("sight_d", -1.0)), 45.9) and is_equal_approx(float(r1_165.get("fx", 99.0)), 0.0) and is_equal_approx(float(r1_165.get("fz", 99.0)), -1.0) and bool(r1_165.get("los_refreshed", false)) == true and int(r1_165.get("los_calls", -1)) == 1 and is_equal_approx(float(r1_165.get("los_t", -1.0)), 0.25) and bool(r1_165.get("los_ok_stored", false)) == true and bool(r1_165.get("los_ok", false)) == true and bool(r1_165.get("sees", false)) == true and bool(r1_165.get("hostile", false)) == true and bool(r1_165.get("last_seen_set", false)) == true and is_equal_approx(float(v1_165.get("searchT", -1.0)), 60.0) and bool(v1_165.get("searchDone", true)) == false and (v1_165.get("lastSeen", null) as Array) == [0.0, -3.0] and bool(r1_165.get("sus_set", false)) == true and ((v1_165["L"] as Dictionary).get("sus", null) as Array) == [0.0, -3.0, 12.0] and log165 == [["los"]], "updateNPC perception guard angry refreshes los at source point sees sets lastSeen searchT and shared sus")
	var v2_165: Dictionary = mk165.call()
	v2_165["losT"] = 0.2
	v2_165["losOK"] = true
	log165.clear()
	var r2_165: Dictionary = game._update_npc_perception_v165(v2_165, 0.05, pl165, false, 0.0, 0.0, [], los_true165)
	expect(bool(r2_165.get("los_refreshed", true)) == false and int(r2_165.get("los_calls", -1)) == 0 and is_equal_approx(float(r2_165.get("los_t", -1.0)), 0.15) and is_equal_approx(float(v2_165.get("losT", -1.0)), 0.15) and bool(r2_165.get("los_ok", false)) == true and bool(r2_165.get("sees", false)) == true and bool(r2_165.get("hostile", true)) == false and v2_165.get("lastSeen", "missing") == null and log165.is_empty(), "updateNPC perception positive losT decays without a call and stored losOK drives sees")
	var v3_165: Dictionary = mk165.call()
	v3_165["guard"] = true
	v3_165["angry"] = true
	v3_165["losT"] = 0.2
	v3_165["losOK"] = true
	log165.clear()
	var r3_165: Dictionary = game._update_npc_perception_v165(v3_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	expect(int(r3_165.get("los_calls", -1)) == 0 and is_equal_approx(float(r3_165.get("los_t", -1.0)), 0.2) and is_equal_approx(float(v3_165.get("losT", -1.0)), 0.2) and bool(r3_165.get("sees", true)) == false and bool(r3_165.get("last_seen_set", true)) == false and bool(r3_165.get("sus_set", true)) == false and is_equal_approx(float(v3_165.get("searchT", -1.0)), 0.0) and log165.is_empty(), "updateNPC perception dead player blocks los and sees and leaves losT untouched")
	var v4_165: Dictionary = mk165.call()
	v4_165["losT"] = 0.2
	v4_165["losOK"] = true
	(v4_165["mem"] as Dictionary)["helped"] = 2.0
	log165.clear()
	var r4_165: Dictionary = game._update_npc_perception_v165(v4_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	expect(bool(r4_165.get("sees", false)) == true and bool(r4_165.get("hostile", true)) == false and bool(r4_165.get("greet_set", false)) == true and is_equal_approx(float(v4_165.get("greetT", -1.0)), 40.0) and is_equal_approx(float(v4_165.get("greet", -1.0)), 3.0), "updateNPC perception helped civilian who sees the player within eight greets")
	var v5_165: Dictionary = mk165.call()
	v5_165["losT"] = 0.2
	v5_165["losOK"] = true
	(v5_165["mem"] as Dictionary)["helped"] = 2.0
	log165.clear()
	var r5a_165: Dictionary = game._update_npc_perception_v165(v5_165, 0.1, pl165, false, 0.0, -50.0, [], los_true165)
	var v5b_165: Dictionary = mk165.call()
	v5b_165["losT"] = 0.2
	v5b_165["losOK"] = true
	(v5b_165["mem"] as Dictionary)["helped"] = 2.0
	(v5b_165["mem"] as Dictionary)["harmed"] = 1.0
	var r5b_165: Dictionary = game._update_npc_perception_v165(v5b_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	expect(bool(r5a_165.get("hostile", false)) == true and bool(r5a_165.get("greet_set", true)) == false and is_equal_approx(float(v5_165.get("greetT", -1.0)), 0.0) and bool(r5b_165.get("hostile", false)) == true and bool(r5b_165.get("greet_set", true)) == false and is_equal_approx(float(v5b_165.get("greet", -1.0)), 0.0), "updateNPC perception village reputation or harmed civilian is hostile and does not greet")
	var v6_165: Dictionary = mk165.call()
	v6_165["guard"] = true
	v6_165["angry"] = true
	v6_165["losT"] = 0.2
	v6_165["losOK"] = false
	(v6_165["L"] as Dictionary)["sus"] = [5.0, 6.0, 3.0]
	log165.clear()
	var r6_165: Dictionary = game._update_npc_perception_v165(v6_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	expect(bool(r6_165.get("sees", true)) == false and bool(r6_165.get("hostile", false)) == true and bool(r6_165.get("sus_from", false)) == true and bool(r6_165.get("sus_set", true)) == false and (v6_165.get("lastSeen", null) as Array) == [5.0, 6.0] and is_equal_approx(float(v6_165.get("searchT", -1.0)), 60.0), "updateNPC perception hostile guard who does not see copies shared sus into lastSeen and searchT")
	var v7_165: Dictionary = mk165.call()
	v7_165["guard"] = true
	v7_165["angry"] = true
	v7_165["losT"] = 0.2
	v7_165["losOK"] = false
	v7_165["lastSeen"] = [9.0, 9.0]
	(v7_165["L"] as Dictionary)["sus"] = [5.0, 6.0, 3.0]
	log165.clear()
	var r7_165: Dictionary = game._update_npc_perception_v165(v7_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	expect(bool(r7_165.get("sus_from", true)) == false and (v7_165.get("lastSeen", null) as Array) == [9.0, 9.0] and is_equal_approx(float(v7_165.get("searchT", -1.0)), 0.0), "updateNPC perception shared sus copy is blocked when lastSeen is already present")
	var v8_165: Dictionary = mk165.call()
	v8_165["losT"] = 0.0
	v8_165["losOK"] = false
	log165.clear()
	var r8_165: Dictionary = game._update_npc_perception_v165(v8_165, 0.1, pl165, false, 1.0, 0.0, [], los_true165)
	expect(bool(r8_165.get("los_refreshed", false)) == true and int(r8_165.get("los_calls", -1)) == 1 and is_equal_approx(float(r8_165.get("los_t", -1.0)), 0.25) and is_equal_approx(float(r8_165.get("sight_d", -1.0)), 18.2) and bool(r8_165.get("sees", false)) == true and log165 == [["los"]], "updateNPC perception losT at exactly zero refreshes and night shortens civilian sight distance")
	var v9_165: Dictionary = mk165.call()
	v9_165["losT"] = 0.2
	v9_165["losOK"] = true
	log165.clear()
	var r9_165: Dictionary = game._update_npc_perception_v165(v9_165, 0.1, pl_far165, false, 0.0, 0.0, [], los_true165)
	var v9b_165: Dictionary = mk165.call()
	v9b_165["losT"] = 0.2
	v9b_165["losOK"] = true
	var r9b_165: Dictionary = game._update_npc_perception_v165(v9b_165, 0.1, pl_side165, false, 0.0, 0.0, [], los_true165)
	expect(int(r9_165.get("los_calls", -1)) == 0 and is_equal_approx(float(r9_165.get("los_t", -1.0)), 0.2) and bool(r9_165.get("sees", true)) == false and bool(r9b_165.get("los_ok", false)) == true and bool(r9b_165.get("sees", true)) == false and is_equal_approx(float(r9b_165.get("d", -1.0)), 10.0) and log165.is_empty(), "updateNPC perception beyond forty-five skips los and a side player outside the cone is not seen despite los")
	var v10_165: Dictionary = mk165.call()
	log165.clear()
	var wolves165: Array = [{"x": 0.0, "z": -2.0, "dead": true}, {"x": 3.0, "z": -4.0, "dead": false}, {"x": 0.0, "z": -10.0}]
	var r10_165: Dictionary = game._update_npc_perception_v165(v10_165, 0.1, pl165, true, 0.0, 0.0, wolves165, los_true165)
	var v10b_165: Dictionary = mk165.call()
	var r10b_165: Dictionary = game._update_npc_perception_v165(v10b_165, 0.1, pl165, true, 0.0, 0.0, [{"x": 0.0, "z": -2.0, "dead": true}], los_true165)
	expect(bool(r10_165.get("wolf_found", false)) == true and int(r10_165.get("wolf_index", -1)) == 1 and is_equal_approx(float(r10_165.get("wolf_x", -1.0)), 3.0) and is_equal_approx(float(r10_165.get("wolf_z", -1.0)), -4.0) and is_equal_approx(float(r10_165.get("wolf_d", -1.0)), 5.0) and bool(r10b_165.get("wolf_found", true)) == false and int(r10b_165.get("wolf_index", -9)) == -1 and is_equal_approx(float(r10b_165.get("wolf_d", -1.0)), 1000000000.0), "updateNPC perception nearest living wolf wins over a nearer dead wolf and none living returns no wolf")
	var v11_165: Dictionary = mk165.call()
	var partner11_165: Dictionary = {"mem": {"saw": true, "helped": 0.0}}
	v11_165["chat"] = {"t": 0.0, "w": partner11_165}
	v11_165["poi"] = [1.0, 2.0]
	v11_165["atP"] = true
	v11_165["chatCd"] = 5.0
	log165.clear()
	var r11_165: Dictionary = game._update_npc_perception_v165(v11_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	expect(bool(r11_165.get("gossip_done", false)) == true and bool((v11_165["mem"] as Dictionary).get("saw", false)) == true and bool((partner11_165["mem"] as Dictionary).get("saw", false)) == true and v11_165.get("chat", "missing") == null and is_equal_approx(float(v11_165.get("chatCd", -1.0)), 30.0) and v11_165.get("poi", "missing") == null and bool(v11_165.get("atP", true)) == false, "updateNPC perception ended chat exchanges saw both ways then clears chat chatCd poi and atP")
	var v12_165: Dictionary = mk165.call()
	var partner12_165: Dictionary = {"mem": {"saw": false, "helped": 3.0}}
	v12_165["chat"] = {"t": -1.0, "w": partner12_165}
	log165.clear()
	var r12_165: Dictionary = game._update_npc_perception_v165(v12_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	var v12b_165: Dictionary = mk165.call()
	var partner12b_165: Dictionary = {"x": 1.0}
	v12b_165["chat"] = {"t": 0.0, "w": partner12b_165}
	var r12b_165: Dictionary = game._update_npc_perception_v165(v12b_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	expect(bool(r12_165.get("gossip_done", false)) == true and is_equal_approx(float((v12_165["mem"] as Dictionary).get("helped", -1.0)), 1.0) and is_equal_approx(float((partner12_165["mem"] as Dictionary).get("helped", -1.0)), 3.0) and bool(r12b_165.get("gossip_done", false)) == true and v12b_165.get("chat", "missing") == null and not partner12b_165.has("mem"), "updateNPC perception ended chat propagates helped and a partner without mem still clears chat fields")
	var v13_165: Dictionary = mk165.call()
	v13_165["guard"] = true
	v13_165["heard"] = [7.0, 8.0]
	log165.clear()
	var r13_165: Dictionary = game._update_npc_perception_v165(v13_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	expect(bool(r13_165.get("heard_inv_set", false)) == true and (v13_165.get("inv", null) as Array) == [7.0, 8.0, 10.0] and v13_165.get("heard", "missing") == null, "updateNPC perception calm guard converts heard noise into an investigation target")
	var v14_165: Dictionary = mk165.call()
	v14_165["guard"] = true
	v14_165["heard"] = [7.0, 8.0]
	v14_165["inv"] = [1.0, 2.0, 3.0]
	log165.clear()
	var r14a_165: Dictionary = game._update_npc_perception_v165(v14_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	var v14b_165: Dictionary = mk165.call()
	v14b_165["guard"] = true
	v14b_165["angry"] = true
	v14b_165["heard"] = [7.0, 8.0]
	var r14b_165: Dictionary = game._update_npc_perception_v165(v14b_165, 0.1, pl165, true, 0.0, 0.0, [], los_true165)
	expect(bool(r14a_165.get("heard_inv_set", true)) == false and (v14_165.get("inv", null) as Array) == [1.0, 2.0, 3.0] and (v14_165.get("heard", null) as Array) == [7.0, 8.0] and bool(r14b_165.get("heard_inv_set", true)) == false and v14b_165.get("inv", "missing") == null and (v14b_165.get("heard", null) as Array) == [7.0, 8.0], "updateNPC perception heard conversion is blocked by a present inv or by a hostile guard")
	var s1_165: Dictionary = mk165.call()
	s1_165["losT"] = 0.2
	s1_165["losOK"] = true
	log165.clear()
	var bad1_165: Dictionary = game._update_npc_perception_v165(s1_165, -0.1, pl165, false, 0.0, 0.0, [], los_true165)
	var bad2_165: Dictionary = game._update_npc_perception_v165(s1_165, 0.1, pl165, false, "bad", 0.0, [], los_true165)
	var bad3_165: Dictionary = game._update_npc_perception_v165(s1_165, 0.1, pl165, "bad", 0.0, 0.0, [], los_true165)
	var s4_165: Dictionary = mk165.call()
	s4_165.erase("mem")
	var bad4_165: Dictionary = game._update_npc_perception_v165(s4_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	var bad5_165: Dictionary = game._update_npc_perception_v165(s1_165, 0.1, pl165, false, 0.0, 0.0, [{"x": 1.0}], los_true165)
	var s6_165: Dictionary = mk165.call()
	s6_165["chat"] = {"t": 0.0, "w": 5}
	var bad6_165: Dictionary = game._update_npc_perception_v165(s6_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	var s7_165: Dictionary = mk165.call()
	(s7_165["L"] as Dictionary)["sus"] = [1.0, 2.0]
	var bad7_165: Dictionary = game._update_npc_perception_v165(s7_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	var s8_165: Dictionary = mk165.call()
	s8_165["heard"] = [1.0]
	var bad8_165: Dictionary = game._update_npc_perception_v165(s8_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	var s9_165: Dictionary = mk165.call()
	var bad9_165: Dictionary = game._update_npc_perception_v165(s9_165, 0.1, pl165, true, 0.0, 0.0, [], Callable())
	var nb165: Dictionary = mk165.call()
	nb165["losOK"] = false
	var rbad165: Dictionary = game._update_npc_perception_v165(nb165, 0.1, pl165, false, 0.0, 0.0, [], los_bad165)
	expect(bad1_165.is_empty() and bad2_165.is_empty() and bad3_165.is_empty() and bad4_165.is_empty() and bad5_165.is_empty() and bad6_165.is_empty() and bad7_165.is_empty() and bad8_165.is_empty() and bad9_165.is_empty() and is_equal_approx(float(s1_165.get("losT", -1.0)), 0.2) and bool(s1_165.get("losOK", false)) == true and bool((s1_165["mem"] as Dictionary).get("saw", true)) == false and s1_165.get("lastSeen", "missing") == null and rbad165.is_empty() and is_equal_approx(float(nb165.get("losT", -1.0)), 0.25) and bool(nb165.get("losOK", true)) == false, "updateNPC perception invalid dt night playerDead mem wolf chat sus heard and los inputs return empty before writes except losT at the los call point")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_165: Dictionary = mk165.call()
	v16_165["losT"] = 0.2
	v16_165["losOK"] = true
	log165.clear()
	var r16_165: Dictionary = game._update_npc_perception_v165(v16_165, 0.1, pl165, false, 0.0, 0.0, [], los_true165)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_165.get("branch", "")) == "perception" and bool(r16_165.get("sees", false)) == true and log165.is_empty(), "updateNPC perception exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 166 (#11 slice 58): source
	# part-001:3763-3769 CZ/inChase plus
	# talking and castle/pal responder
	# branches of updateNPC over caller
	# records with caller say/walk/strike
	# counterparts and injected rng01.
	# faceTo :3756 turns through the
	# proven _bandit_angle_lerp twin.
	# Hostile guard branch from :3770,
	# later branches, production reads
	# and wiring not migrated, no caller.
	var log166: Array = []
	var say166 := func(n166l, ch166l):
		log166.append(["say", ch166l])
	var walk166 := func(n166l, tx166l, tz166l, sp166l, dt166l):
		log166.append(["walk", tx166l, tz166l, sp166l, dt166l])
	var strike166 := func(n166l, dmg166l):
		log166.append(["strike", dmg166l])
	var rng_half166 := func():
		log166.append(["rng"])
		return 0.5
	var rng_quarter166 := func():
		log166.append(["rng"])
		return 0.25
	var rng_bad166 := func():
		log166.append(["rng"])
		return 1.5
	var mk166 := func():
		var v166: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "talking": false, "castleG": false, "palR": false, "royal16": false, "sleeping": true, "cool": 0.0, "st": null, "L": {"castle": null}}
		return v166
	var v1_166: Dictionary = mk166.call()
	v1_166["talking"] = true
	log166.clear()
	var r1_166: Dictionary = game._update_npc_branches_v166(v1_166, 0.1, {"x": 3.0, "z": 0.0}, -1, say166, walk166, strike166, rng_half166)
	expect(String(r1_166.get("branch", "")) == "talk" and String(r1_166.get("st", "")) == "talk" and is_equal_approx(float(r1_166.get("face", 99.0)), -1.2566370614359172) and int(r1_166.get("say_calls", -1)) == 1 and int(r1_166.get("walk_calls", -1)) == 0 and int(r1_166.get("strike_calls", -1)) == 0 and int(r1_166.get("rng_calls", -1)) == 0 and int(r1_166.get("face_to_calls", -1)) == 1 and bool(r1_166.get("has_castle", true)) == false and log166 == [["say", "chat"]], "updateNPC branches talking sets talk says chat and turns face toward the player")
	var v2_166: Dictionary = mk166.call()
	v2_166["talking"] = true
	v2_166["castleG"] = true
	(v2_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v2_166]}
	log166.clear()
	var r2_166: Dictionary = game._update_npc_branches_v166(v2_166, 0.1, {"x": 0.0, "z": -3.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r2_166.get("branch", "")) == "talk" and bool(r2_166.get("in_chase", false)) == true and int(r2_166.get("say_calls", -1)) == 1 and int(r2_166.get("walk_calls", -1)) == 0 and int(r2_166.get("strike_calls", -1)) == 0 and log166 == [["say", "chat"]], "updateNPC branches talking wins over the castle responder branch when both match")
	var v3_166: Dictionary = mk166.call()
	v3_166["castleG"] = true
	v3_166["face"] = 1.5707963267948966
	(v3_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [{"x": 9.0}, v3_166]}
	log166.clear()
	var r3_166: Dictionary = game._update_npc_branches_v166(v3_166, 0.1, {"x": 0.0, "z": -3.0}, 1, say166, walk166, strike166, rng_half166)
	var etx3_166: float = 0.0 + cos(float(r3_166.get("angle", 0.0))) * 1.7
	var etz3_166: float = -3.0 + sin(float(r3_166.get("angle", 0.0))) * 1.7
	expect(String(r3_166.get("branch", "")) == "castle_walk" and bool(r3_166.get("in_chase", false)) == true and int(r3_166.get("castle_index", -9)) == 1 and int(r3_166.get("resp_size", -1)) == 2 and is_equal_approx(float(r3_166.get("rr", -1.0)), 1.7) and is_equal_approx(float(r3_166.get("walk_x", 99.0)), etx3_166) and is_equal_approx(float(r3_166.get("walk_z", 99.0)), etz3_166) and is_equal_approx(float(r3_166.get("walk_speed", -1.0)), 6.2) and is_equal_approx(float(r3_166.get("face", 99.0)), 0.3141592653589793) and String(r3_166.get("st", "")) == "fight" and bool(r3_166.get("sleeping", true)) == false and int(r3_166.get("say_calls", -1)) == 1 and int(r3_166.get("walk_calls", -1)) == 0 + 1 and int(r3_166.get("strike_calls", -1)) == 0 and int(r3_166.get("rng_calls", -1)) == 0 and log166.size() == 2 and String(log166[0][1]) == "sword" and String(log166[1][0]) == "walk", "updateNPC branches castle responder beyond 2.2 walks to the formation point around the player and turns face")
	var v4_166: Dictionary = mk166.call()
	v4_166["castleG"] = true
	(v4_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v4_166]}
	log166.clear()
	var r4_166: Dictionary = game._update_npc_branches_v166(v4_166, 0.1, {"x": 0.0, "z": -2.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r4_166.get("branch", "")) == "castle_strike" and int(r4_166.get("strike_dmg", -1)) == 21 and is_equal_approx(float(r4_166.get("cool", -1.0)), 1.1) and is_equal_approx(float(v4_166.get("cool", -1.0)), 1.1) and int(r4_166.get("walk_calls", -1)) == 0 and int(r4_166.get("rng_calls", -1)) == 1 and int(r4_166.get("strike_calls", -1)) == 1 and log166 == [["say", "sword"], ["rng"], ["strike", 21]], "updateNPC branches castle guard within 2.2 with cool ready strikes for 21 after the injected random draw")
	var v5_166: Dictionary = mk166.call()
	v5_166["palR"] = true
	(v5_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v5_166]}
	log166.clear()
	var r5_166: Dictionary = game._update_npc_branches_v166(v5_166, 0.1, {"x": 0.0, "z": -2.0}, 0, say166, walk166, strike166, rng_quarter166)
	expect(String(r5_166.get("branch", "")) == "castle_strike" and int(r5_166.get("strike_dmg", -1)) == 14 and is_equal_approx(float(r5_166.get("cool", -1.0)), 1.0) and log166 == [["say", "sword"], ["rng"], ["strike", 14]], "updateNPC branches palace responder who is neither castle guard nor royal16 strikes for 14")
	var v6_166: Dictionary = mk166.call()
	v6_166["castleG"] = true
	v6_166["cool"] = 0.5
	(v6_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v6_166]}
	log166.clear()
	var r6_166: Dictionary = game._update_npc_branches_v166(v6_166, 0.1, {"x": 0.0, "z": -2.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r6_166.get("branch", "")) == "castle_hold" and String(r6_166.get("st", "")) == "fight" and bool(r6_166.get("sleeping", true)) == false and is_equal_approx(float(r6_166.get("cool", -1.0)), 0.5) and int(r6_166.get("walk_calls", -1)) == 0 and int(r6_166.get("strike_calls", -1)) == 0 and int(r6_166.get("rng_calls", -1)) == 0 and log166 == [["say", "sword"]], "updateNPC branches castle responder within 2.2 on cooldown holds fight stance with no walk strike or random draw")
	var v7_166: Dictionary = mk166.call()
	v7_166["castleG"] = true
	(v7_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v7_166]}
	log166.clear()
	var r7_166: Dictionary = game._update_npc_branches_v166(v7_166, 0.1, {"x": 0.0, "z": -3.0}, -1, say166, walk166, strike166, rng_half166)
	expect(bool(r7_166.get("applied", false)) == true and String(r7_166.get("branch", "")) == "none" and bool(r7_166.get("in_chase", false)) == true and int(r7_166.get("castle_index", 9)) == -1 and int(r7_166.get("say_calls", -1)) == 0 and v7_166.get("st", "missing") == null and bool(v7_166.get("sleeping", false)) == true and log166.is_empty(), "updateNPC branches castle guard outside resp takes no branch and writes nothing")
	var v8_166: Dictionary = mk166.call()
	v8_166["castleG"] = true
	(v8_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -100.0, "chaseR": 20.0, "resp": [v8_166]}
	log166.clear()
	var r8_166: Dictionary = game._update_npc_branches_v166(v8_166, 0.1, {"x": 0.0, "z": -3.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r8_166.get("branch", "")) == "none" and bool(r8_166.get("in_chase", true)) == false and int(r8_166.get("resp_size", -1)) == 1 and log166.is_empty() and v8_166.get("st", "missing") == null, "updateNPC branches castle responder with the player outside chaseR takes no branch")
	var v9_166: Dictionary = mk166.call()
	v9_166["castleG"] = true
	log166.clear()
	var r9_166: Dictionary = game._update_npc_branches_v166(v9_166, 0.1, {"x": 0.0, "z": -3.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r9_166.get("branch", "")) == "none" and bool(r9_166.get("has_castle", true)) == false and bool(r9_166.get("in_chase", true)) == false and int(r9_166.get("resp_size", -1)) == 0 and log166.is_empty(), "updateNPC branches castle guard with no castle record takes no branch")
	var v10_166: Dictionary = mk166.call()
	(v10_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v10_166]}
	log166.clear()
	var r10_166: Dictionary = game._update_npc_branches_v166(v10_166, 0.1, {"x": 0.0, "z": -3.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r10_166.get("branch", "")) == "none" and bool(r10_166.get("in_chase", false)) == true and int(r10_166.get("resp_size", -1)) == 1 and log166.is_empty() and v10_166.get("st", "missing") == null, "updateNPC branches a responder who is neither castleG nor palR takes no branch even in chase")
	var v11_166: Dictionary = mk166.call()
	v11_166["castleG"] = true
	(v11_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v11_166]}
	log166.clear()
	var r11_166: Dictionary = game._update_npc_branches_v166(v11_166, 0.1, {"x": 0.0, "z": -7.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r11_166.get("branch", "")) == "castle_walk" and is_equal_approx(float(r11_166.get("d", -1.0)), 7.0) and is_equal_approx(float(r11_166.get("angle", 99.0)), -1.5707963267948966) and is_equal_approx(float(r11_166.get("rr", -1.0)), 0.0) and is_equal_approx(float(r11_166.get("walk_x", 99.0)), 0.0) and is_equal_approx(float(r11_166.get("walk_z", 99.0)), -7.0), "updateNPC branches castle responder beyond six walks straight to the player because rr is zero")
	var v12_166: Dictionary = mk166.call()
	v12_166["castleG"] = true
	(v12_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v12_166]}
	log166.clear()
	var r12_166: Dictionary = game._update_npc_branches_v166(v12_166, 0.1, {"x": 0.0, "z": -3.0}, 0, say166, walk166, strike166, rng_half166)
	expect(String(r12_166.get("branch", "")) == "castle_walk" and int(r12_166.get("rng_calls", -1)) == 1 - 1 and int(r12_166.get("strike_calls", -1)) == 0 and is_equal_approx(float(r12_166.get("cool", -1.0)), 0.0) and int(r12_166.get("walk_calls", -1)) == 1, "updateNPC branches castle walk beyond 2.2 ignores a ready cool and draws no random number")
	var va13_166: Dictionary = mk166.call()
	va13_166["castleG"] = true
	(va13_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [va13_166]}
	var ra13_166: Dictionary = game._update_npc_branches_v166(va13_166, 0.1, {"x": 0.0, "z": -2.19}, 0, say166, walk166, strike166, rng_half166)
	var vb13_166: Dictionary = mk166.call()
	vb13_166["castleG"] = true
	(vb13_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [vb13_166]}
	var rb13_166: Dictionary = game._update_npc_branches_v166(vb13_166, 0.1, {"x": 0.0, "z": -2.21}, 0, say166, walk166, strike166, rng_half166)
	expect(String(ra13_166.get("branch", "")) == "castle_strike" and String(rb13_166.get("branch", "")) == "castle_walk", "updateNPC branches castle strike and walk split around the 2.2 distance boundary")
	var sbad166: Dictionary = mk166.call()
	sbad166["castleG"] = true
	(sbad166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [sbad166]}
	var plbad166: Dictionary = {"x": 0.0, "z": -3.0}
	log166.clear()
	var bad1_166: Dictionary = game._update_npc_branches_v166(sbad166, -0.1, plbad166, 0, say166, walk166, strike166, rng_half166)
	var n2_166: Dictionary = mk166.call()
	n2_166.erase("face")
	var bad2_166: Dictionary = game._update_npc_branches_v166(n2_166, 0.1, plbad166, -1, say166, walk166, strike166, rng_half166)
	var bad3_166: Dictionary = game._update_npc_branches_v166(sbad166, 0.1, {"x": 0.0}, 0, say166, walk166, strike166, rng_half166)
	sbad166["talking"] = "bad"
	var bad4_166: Dictionary = game._update_npc_branches_v166(sbad166, 0.1, plbad166, 0, say166, walk166, strike166, rng_half166)
	sbad166["talking"] = false
	var n5_166: Dictionary = mk166.call()
	n5_166["cool"] = "bad"
	var bad5_166: Dictionary = game._update_npc_branches_v166(n5_166, 0.1, plbad166, -1, say166, walk166, strike166, rng_half166)
	var n6_166: Dictionary = mk166.call()
	n6_166["castleG"] = true
	(n6_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "resp": [n6_166]}
	var bad6_166: Dictionary = game._update_npc_branches_v166(n6_166, 0.1, plbad166, 0, say166, walk166, strike166, rng_half166)
	var n7_166: Dictionary = mk166.call()
	n7_166["castleG"] = true
	(n7_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0}
	var bad7_166: Dictionary = game._update_npc_branches_v166(n7_166, 0.1, plbad166, 0, say166, walk166, strike166, rng_half166)
	var bad8_166: Dictionary = game._update_npc_branches_v166(sbad166, 0.1, plbad166, 5, say166, walk166, strike166, rng_half166)
	var bad9_166: Dictionary = game._update_npc_branches_v166(sbad166, 0.1, plbad166, 0, say166, Callable(), strike166, rng_half166)
	expect(bad1_166.is_empty() and bad2_166.is_empty() and bad3_166.is_empty() and bad4_166.is_empty() and bad5_166.is_empty() and bad6_166.is_empty() and bad7_166.is_empty() and bad8_166.is_empty() and bad9_166.is_empty() and sbad166.get("st", "missing") == null and bool(sbad166.get("sleeping", false)) == true and is_equal_approx(float(sbad166.get("cool", -1.0)), 0.0) and log166.is_empty(), "updateNPC branches invalid dt player talking cool chaseR resp self_index and walk callable return empty with no writes or calls")
	var v15_166: Dictionary = mk166.call()
	v15_166["castleG"] = true
	(v15_166["L"] as Dictionary)["castle"] = {"x": 0.0, "z": -10.0, "chaseR": 20.0, "resp": [v15_166]}
	log166.clear()
	var r15_166: Dictionary = game._update_npc_branches_v166(v15_166, 0.1, {"x": 0.0, "z": -2.0}, 0, say166, walk166, strike166, rng_bad166)
	expect(r15_166.is_empty() and String(v15_166.get("st", "")) == "fight" and bool(v15_166.get("sleeping", true)) == false and is_equal_approx(float(v15_166.get("cool", -1.0)), 0.0) and log166 == [["say", "sword"], ["rng"]], "updateNPC branches an out-of-range random draw returns empty at the strike call point after the say and facing writes")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_166: Dictionary = mk166.call()
	v16_166["talking"] = true
	log166.clear()
	var r16_166: Dictionary = game._update_npc_branches_v166(v16_166, 0.1, {"x": 3.0, "z": 0.0}, -1, say166, walk166, strike166, rng_half166)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_166.get("branch", "")) == "talk" and is_equal_approx(float(r16_166.get("face", 99.0)), -1.2566370614359172) and log166 == [["say", "chat"]], "updateNPC branches exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 167 (#11 slice 59): source
	# part-001:3770-3783 hostile guard
	# branch of updateNPC over caller
	# records with caller hostile/sees/los/
	# in_chase inputs, caller say/walk/strike
	# counterparts and injected rng01.
	# faceTo :3756 turns through the
	# proven _bandit_angle_lerp twin.
	# Wolf guard branch from :3784,
	# later branches, production reads
	# and wiring not migrated, no caller.
	var log167: Array = []
	var say167 := func(n167l, ch167l):
		log167.append(["say", ch167l])
	var walk167 := func(n167l, tx167l, tz167l, sp167l, dt167l):
		log167.append(["walk", tx167l, tz167l, sp167l, dt167l])
	var strike167 := func(n167l, dmg167l):
		log167.append(["strike", dmg167l])
	var rng_half167 := func():
		log167.append(["rng"])
		return 0.5
	var rng_quarter167 := func():
		log167.append(["rng"])
		return 0.25
	var rng_bad167 := func():
		log167.append(["rng"])
		return 1.5
	var seq167: Array = [0.5, 0.25]
	var seq_pos167: Array = [0]
	var rng_seq167 := func():
		log167.append(["rng"])
		var idx167: int = int(seq_pos167[0])
		seq_pos167[0] = idx167 + 1
		return seq167[idx167]
	var mk167 := func():
		var v167: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": true, "castleG": false, "royal16": false, "sleeping": true, "cool": 0.0, "hp": 100.0, "maxHp": 100.0, "fleeHp": false, "strafe": 5.0, "strafeD": 1.0, "slot": 0, "searchT": 0.0, "st": null, "v": {"x": 0.0, "z": 0.0, "R": 62.0}}
		return v167
	var v1_167: Dictionary = mk167.call()
	v1_167["hp"] = 20.0
	log167.clear()
	var r1_167: Dictionary = game._update_npc_hostile_guard_v167(v1_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r1_167.get("branch", "")) == "flee_walk" and bool(r1_167.get("flee_set", false)) == true and bool(r1_167.get("flee_hp", false)) == true and is_equal_approx(float(r1_167.get("hp", -1.0)), 20.8) and is_equal_approx(float(r1_167.get("walk_x", 99.0)), -7.0) and is_equal_approx(float(r1_167.get("walk_z", 99.0)), 0.0) and is_equal_approx(float(r1_167.get("walk_speed", -1.0)), 5.6) and int(r1_167.get("say_calls", -1)) == 2 and int(r1_167.get("walk_calls", -1)) == 1 and int(r1_167.get("rng_calls", -1)) == 0 and int(r1_167.get("face_to_calls", -1)) == 1 and is_equal_approx(float(r1_167.get("face", 99.0)), -1.2566370614359172) and is_equal_approx(float(r1_167.get("search_t", -1.0)), 60.0) and String(r1_167.get("st", "")) == "fight" and bool(r1_167.get("sleeping", true)) == false and log167 == [["say", "sword"], ["say", "shield"], ["walk", -7.0, 0.0, 5.6, 0.1]], "updateNPC hostile guard low hp sets fleeHp heals says shield and walks away from the player")
	var v2_167: Dictionary = mk167.call()
	v2_167["fleeHp"] = true
	v2_167["hp"] = 90.0
	log167.clear()
	var r2_167: Dictionary = game._update_npc_hostile_guard_v167(v2_167, 0.1, {"x": 20.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r2_167.get("branch", "")) == "flee_hold" and bool(r2_167.get("flee_cleared", false)) == true and bool(r2_167.get("flee_hp", true)) == false and bool(r2_167.get("flee_set", true)) == false and is_equal_approx(float(r2_167.get("hp", -1.0)), 90.8) and int(r2_167.get("walk_calls", -1)) == 0 and int(r2_167.get("say_calls", -1)) == 2 and log167 == [["say", "sword"], ["say", "shield"]], "updateNPC hostile guard fleeing above eighty percent clears fleeHp heals and holds when the player is far")
	var v3a_167: Dictionary = mk167.call()
	v3a_167["fleeHp"] = true
	v3a_167["hp"] = 80.0
	log167.clear()
	var r3a_167: Dictionary = game._update_npc_hostile_guard_v167(v3a_167, 0.1, {"x": 20.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var v3b_167: Dictionary = mk167.call()
	v3b_167["hp"] = 30.0
	log167.clear()
	var r3b_167: Dictionary = game._update_npc_hostile_guard_v167(v3b_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r3a_167.get("branch", "")) == "flee_hold" and bool(r3a_167.get("flee_cleared", true)) == false and bool(r3a_167.get("flee_hp", false)) == true and is_equal_approx(float(r3a_167.get("hp", -1.0)), 80.8) and String(r3b_167.get("branch", "")) == "combat_walk" and bool(r3b_167.get("flee_set", true)) == false and is_equal_approx(float(r3b_167.get("angle", 99.0)), 1.6) and is_equal_approx(float(r3b_167.get("rr", -1.0)), 1.5), "updateNPC hostile guard hp exactly eighty percent keeps flee and hp exactly thirty percent does not set flee")
	var v4_167: Dictionary = mk167.call()
	v4_167["strafe"] = 0.05
	v4_167["slot"] = 1
	log167.clear()
	var r4_167: Dictionary = game._update_npc_hostile_guard_v167(v4_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_seq167)
	var etx4_167: float = 3.0 + cos(float(r4_167.get("angle", 0.0))) * 2.4
	var etz4_167: float = 0.0 + sin(float(r4_167.get("angle", 0.0))) * 2.4
	expect(String(r4_167.get("branch", "")) == "combat_walk" and is_equal_approx(float(r4_167.get("strafe", -1.0)), 1.95) and is_equal_approx(float(r4_167.get("strafe_d", 99.0)), 1.0) and int(r4_167.get("rng_calls", -1)) == 2 and is_equal_approx(float(r4_167.get("angle", 99.0)), 3.17) and is_equal_approx(float(r4_167.get("rr", -1.0)), 2.4) and is_equal_approx(float(r4_167.get("walk_x", 99.0)), etx4_167) and is_equal_approx(float(r4_167.get("walk_z", 99.0)), etz4_167) and is_equal_approx(float(r4_167.get("walk_speed", -1.0)), 6.5) and log167.size() == 4 and String(log167[0][1]) == "sword" and String(log167[3][0]) == "walk", "updateNPC hostile guard expired strafe draws twice resets strafe and direction then walks the formation point")
	var v5_167: Dictionary = mk167.call()
	v5_167["strafeD"] = -1.0
	v5_167["slot"] = 2
	log167.clear()
	var r5_167: Dictionary = game._update_npc_hostile_guard_v167(v5_167, 0.1, {"x": 5.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r5_167.get("branch", "")) == "combat_walk" and is_equal_approx(float(r5_167.get("strafe", -1.0)), 4.9) and is_equal_approx(float(r5_167.get("strafe_d", 99.0)), -1.0) and int(r5_167.get("rng_calls", -1)) == 0 and is_equal_approx(float(r5_167.get("angle", 99.0)), 2.94) and is_equal_approx(float(r5_167.get("rr", -1.0)), 1.5) and is_equal_approx(float(r5_167.get("walk_speed", -1.0)), 6.5), "updateNPC hostile guard live strafe keeps the negative direction in the formation angle inside six")
	var v6_167: Dictionary = mk167.call()
	v6_167["strafeD"] = -1.0
	v6_167["slot"] = 1
	log167.clear()
	var r6_167: Dictionary = game._update_npc_hostile_guard_v167(v6_167, 0.1, {"x": 10.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r6_167.get("branch", "")) == "combat_walk" and is_equal_approx(float(r6_167.get("angle", 99.0)), 2.27) and is_equal_approx(float(r6_167.get("rr", -1.0)), 0.0) and is_equal_approx(float(r6_167.get("walk_x", 99.0)), 10.0) and is_equal_approx(float(r6_167.get("walk_z", 99.0)), 0.0), "updateNPC hostile guard beyond seven uses zero radius and walks straight to the player")
	var v7_167: Dictionary = mk167.call()
	v7_167["strafeD"] = -1.0
	v7_167["slot"] = 1
	log167.clear()
	var r7_167: Dictionary = game._update_npc_hostile_guard_v167(v7_167, 0.1, {"x": 7.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var etx7_167: float = 7.0 + cos(float(r7_167.get("angle", 0.0))) * 2.4
	var etz7_167: float = 0.0 + sin(float(r7_167.get("angle", 0.0))) * 2.4
	expect(String(r7_167.get("branch", "")) == "combat_walk" and is_equal_approx(float(r7_167.get("angle", 99.0)), 2.27) and is_equal_approx(float(r7_167.get("rr", -1.0)), 2.4) and is_equal_approx(float(r7_167.get("walk_x", 99.0)), etx7_167) and is_equal_approx(float(r7_167.get("walk_z", 99.0)), etz7_167), "updateNPC hostile guard at exactly seven keeps the slot radius and no strafe term")
	var v8_167: Dictionary = mk167.call()
	v8_167["castleG"] = true
	log167.clear()
	var r8_167: Dictionary = game._update_npc_hostile_guard_v167(v8_167, 0.1, {"x": 2.0, "z": 0.0}, true, true, false, true, say167, walk167, strike167, rng_half167)
	expect(String(r8_167.get("branch", "")) == "combat_strike" and int(r8_167.get("strike_dmg", -1)) == 21 and is_equal_approx(float(r8_167.get("cool", -1.0)), 1.0) and is_equal_approx(float(r8_167.get("angle", 99.0)), 1.6) and int(r8_167.get("rng_calls", -1)) == 1 and int(r8_167.get("walk_calls", -1)) == 0 and log167 == [["say", "sword"], ["rng"], ["strike", 21]], "updateNPC hostile castle guard in chase within reach strikes for 21 after the injected draw")
	var v9_167: Dictionary = mk167.call()
	log167.clear()
	var r9_167: Dictionary = game._update_npc_hostile_guard_v167(v9_167, 0.1, {"x": 2.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_quarter167)
	expect(String(r9_167.get("branch", "")) == "combat_strike" and int(r9_167.get("strike_dmg", -1)) == 14 and is_equal_approx(float(r9_167.get("cool", -1.0)), 0.9) and log167 == [["say", "sword"], ["rng"], ["strike", 14]], "updateNPC hostile plain guard within reach strikes for 14")
	var v10_167: Dictionary = mk167.call()
	v10_167["cool"] = 0.5
	log167.clear()
	var r10_167: Dictionary = game._update_npc_hostile_guard_v167(v10_167, 0.1, {"x": 2.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r10_167.get("branch", "")) == "combat_hold" and String(r10_167.get("st", "")) == "fight" and is_equal_approx(float(r10_167.get("cool", -1.0)), 0.5) and int(r10_167.get("strike_calls", -1)) == 0 and int(r10_167.get("rng_calls", -1)) == 0 and int(r10_167.get("walk_calls", -1)) == 0 and log167 == [["say", "sword"]], "updateNPC hostile guard within reach on cooldown holds with no walk strike or draw")
	var v11a_167: Dictionary = mk167.call()
	log167.clear()
	var r11a_167: Dictionary = game._update_npc_hostile_guard_v167(v11a_167, 0.1, {"x": 2.19, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var v11b_167: Dictionary = mk167.call()
	v11b_167["strafeD"] = -1.0
	log167.clear()
	var r11b_167: Dictionary = game._update_npc_hostile_guard_v167(v11b_167, 0.1, {"x": 6.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	expect(String(r11a_167.get("branch", "")) == "combat_strike" and String(r11b_167.get("branch", "")) == "combat_walk" and is_equal_approx(float(r11b_167.get("angle", 99.0)), 0.7) and is_equal_approx(float(r11b_167.get("rr", -1.0)), 1.5), "updateNPC hostile guard splits strike and walk around the 2.2 boundary and drops the strafe term at exactly six")
	var v12_167: Dictionary = mk167.call()
	log167.clear()
	var r12_167: Dictionary = game._update_npc_hostile_guard_v167(v12_167, 0.1, {"x": 3.0, "z": 0.0}, true, false, true, false, say167, walk167, strike167, rng_half167)
	expect(String(r12_167.get("branch", "")) == "combat_walk" and bool(r12_167.get("sees", true)) == false and bool(r12_167.get("los_ok", false)) == true and int(r12_167.get("walk_calls", -1)) == 1, "updateNPC hostile guard without seeing still fights through the line of sight path inside forty")
	var g1_167: Dictionary = mk167.call()
	g1_167["guard"] = false
	log167.clear()
	var gr1_167: Dictionary = game._update_npc_hostile_guard_v167(g1_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var g2_167: Dictionary = mk167.call()
	var gr2_167: Dictionary = game._update_npc_hostile_guard_v167(g2_167, 0.1, {"x": 3.0, "z": 0.0}, false, true, false, false, say167, walk167, strike167, rng_half167)
	var g3_167: Dictionary = mk167.call()
	g3_167["castleG"] = true
	var gr3_167: Dictionary = game._update_npc_hostile_guard_v167(g3_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var g4_167: Dictionary = mk167.call()
	var gr4_167: Dictionary = game._update_npc_hostile_guard_v167(g4_167, 0.1, {"x": 100.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var g5_167: Dictionary = mk167.call()
	(g5_167["v"] as Dictionary).erase("R")
	var gr5_167: Dictionary = game._update_npc_hostile_guard_v167(g5_167, 0.1, {"x": 80.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	var g6_167: Dictionary = mk167.call()
	var gr6_167: Dictionary = game._update_npc_hostile_guard_v167(g6_167, 0.1, {"x": 3.0, "z": 0.0}, true, false, false, false, say167, walk167, strike167, rng_half167)
	expect(bool(gr1_167.get("applied", false)) == true and String(gr1_167.get("branch", "")) == "none" and String(gr2_167.get("branch", "")) == "none" and String(gr3_167.get("branch", "")) == "none" and String(gr4_167.get("branch", "")) == "none" and is_equal_approx(float(gr4_167.get("village_r", -1.0)), 62.0) and String(gr5_167.get("branch", "")) == "none" and is_equal_approx(float(gr5_167.get("village_r", -1.0)), 62.0) and String(gr6_167.get("branch", "")) == "none" and g1_167.get("st", "missing") == null and bool(g1_167.get("sleeping", false)) == true and log167.is_empty(), "updateNPC hostile guard gate failures for guard hostile castle chase village radius and sight take no branch and write nothing")
	var sbad167: Dictionary = mk167.call()
	var plbad167: Dictionary = {"x": 3.0, "z": 0.0}
	log167.clear()
	var bad1_167: Dictionary = game._update_npc_hostile_guard_v167(sbad167, -0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var bad2_167: Dictionary = game._update_npc_hostile_guard_v167(sbad167, 0.1, plbad167, "bad", true, false, false, say167, walk167, strike167, rng_half167)
	var n3_167: Dictionary = mk167.call()
	n3_167.erase("hp")
	var bad3_167: Dictionary = game._update_npc_hostile_guard_v167(n3_167, 0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var n4_167: Dictionary = mk167.call()
	n4_167["hp"] = "bad"
	var bad4_167: Dictionary = game._update_npc_hostile_guard_v167(n4_167, 0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var n5_167: Dictionary = mk167.call()
	n5_167.erase("v")
	var bad5_167: Dictionary = game._update_npc_hostile_guard_v167(n5_167, 0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var n6_167: Dictionary = mk167.call()
	(n6_167["v"] as Dictionary)["R"] = "bad"
	var bad6_167: Dictionary = game._update_npc_hostile_guard_v167(n6_167, 0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var n7_167: Dictionary = mk167.call()
	n7_167["guard"] = "bad"
	var bad7_167: Dictionary = game._update_npc_hostile_guard_v167(n7_167, 0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var n8_167: Dictionary = mk167.call()
	n8_167["strafe"] = "bad"
	var bad8_167: Dictionary = game._update_npc_hostile_guard_v167(n8_167, 0.1, plbad167, true, true, false, false, say167, walk167, strike167, rng_half167)
	var bad9_167: Dictionary = game._update_npc_hostile_guard_v167(sbad167, 0.1, plbad167, true, true, false, false, Callable(), walk167, strike167, rng_half167)
	var bad10_167: Dictionary = game._update_npc_hostile_guard_v167(sbad167, 0.1, plbad167, true, "bad", false, false, say167, walk167, strike167, rng_half167)
	expect(bad1_167.is_empty() and bad2_167.is_empty() and bad3_167.is_empty() and bad4_167.is_empty() and bad5_167.is_empty() and bad6_167.is_empty() and bad7_167.is_empty() and bad8_167.is_empty() and bad9_167.is_empty() and bad10_167.is_empty() and sbad167.get("st", "missing") == null and bool(sbad167.get("sleeping", false)) == true and log167.is_empty(), "updateNPC hostile guard invalid dt hostile hp village guard strafe sees and say callable return empty with no writes or calls")
	var v15_167: Dictionary = mk167.call()
	v15_167["strafe"] = 0.05
	log167.clear()
	var r15_167: Dictionary = game._update_npc_hostile_guard_v167(v15_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_bad167)
	expect(r15_167.is_empty() and String(v15_167.get("st", "")) == "fight" and bool(v15_167.get("sleeping", true)) == false and is_equal_approx(float(v15_167.get("searchT", -1.0)), 60.0) and is_equal_approx(float(v15_167.get("strafe", 99.0)), -0.05) and is_equal_approx(float(v15_167.get("strafeD", 99.0)), 1.0) and log167 == [["say", "sword"], ["rng"]], "updateNPC hostile guard an out of range strafe draw returns empty at the reset call point after the fight and strafe writes")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_167: Dictionary = mk167.call()
	log167.clear()
	var r16_167: Dictionary = game._update_npc_hostile_guard_v167(v16_167, 0.1, {"x": 3.0, "z": 0.0}, true, true, false, false, say167, walk167, strike167, rng_half167)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_167.get("branch", "")) == "combat_walk" and is_equal_approx(float(r16_167.get("face", 99.0)), -1.2566370614359172) and log167.size() == 2 and String(log167[0][1]) == "sword" and String(log167[1][0]) == "walk", "updateNPC hostile guard exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 168 (#11 slice 60): source
	# part-001:3784-3786 wolf guard
	# branch of updateNPC over caller
	# records with caller wolf and wd
	# inputs, caller say/walk/shout/
	# hitWolf counterparts. faceTo
	# :3756 turns through the proven
	# _bandit_angle_lerp twin. Warning
	# branch from :3787, later branches,
	# production reads and wiring not
	# migrated, no caller.
	var log168: Array = []
	var say168 := func(n168l, ch168l):
		log168.append(["say", ch168l])
	var walk168 := func(n168l, tx168l, tz168l, sp168l, dt168l):
		log168.append(["walk", tx168l, tz168l, sp168l, dt168l])
	var shout168 := func(n168l, x168l, z168l):
		log168.append(["shout", x168l, z168l])
	var hitwolf168 := func(w168l, dmg168l, dx168l, dz168l):
		log168.append(["hitwolf", float(w168l.get("x", 99.0)), float(w168l.get("z", 99.0)), dmg168l, dx168l, dz168l])
	var mk168 := func():
		var v168: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": true, "sleeping": true, "shoutT": 0.0, "cool": 0.0, "atkT": 0.0, "st": null, "v": {"x": 0.0, "z": 0.0, "R": 62.0}}
		return v168
	var v1_168: Dictionary = mk168.call()
	log168.clear()
	var r1_168: Dictionary = game._update_npc_wolf_guard_v168(v1_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	expect(String(r1_168.get("branch", "")) == "wolf_walk" and bool(r1_168.get("has_wolf", false)) == true and String(r1_168.get("st", "")) == "fight" and bool(r1_168.get("sleeping", false)) == true and bool(r1_168.get("shout_fired", false)) == true and is_equal_approx(float(r1_168.get("shout_t", -1.0)), 9.0) and int(r1_168.get("say_calls", -1)) == 1 and int(r1_168.get("walk_calls", -1)) == 1 and int(r1_168.get("shout_calls", -1)) == 1 and int(r1_168.get("hit_calls", -1)) == 0 and int(r1_168.get("face_to_calls", -1)) == 1 and is_equal_approx(float(r1_168.get("face", 99.0)), -1.2566370614359172) and is_equal_approx(float(r1_168.get("walk_x", 99.0)), 5.0) and is_equal_approx(float(r1_168.get("walk_z", 99.0)), 0.0) and is_equal_approx(float(r1_168.get("walk_speed", -1.0)), 6.5) and log168 == [["say", "sword"], ["shout", 5.0, 0.0], ["walk", 5.0, 0.0, 6.5, 0.1]], "updateNPC wolf guard inside reach shouts once then walks to the wolf at 6.5 leaving sleeping untouched")
	var v2_168: Dictionary = mk168.call()
	v2_168["shoutT"] = 3.0
	log168.clear()
	var r2_168: Dictionary = game._update_npc_wolf_guard_v168(v2_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	expect(String(r2_168.get("branch", "")) == "wolf_walk" and bool(r2_168.get("shout_fired", true)) == false and is_equal_approx(float(r2_168.get("shout_t", -1.0)), 3.0) and int(r2_168.get("shout_calls", -1)) == 0 and int(r2_168.get("walk_calls", -1)) == 1 and log168.size() == 2 and String(log168[0][1]) == "sword" and String(log168[1][0]) == "walk", "updateNPC wolf guard with shout timer running walks without shouting")
	var v3_168: Dictionary = mk168.call()
	log168.clear()
	var r3_168: Dictionary = game._update_npc_wolf_guard_v168(v3_168, 0.1, {"x": 1.1, "z": 0.0}, 1.1, say168, walk168, shout168, hitwolf168)
	expect(String(r3_168.get("branch", "")) == "wolf_hit" and bool(r3_168.get("shout_fired", false)) == true and is_equal_approx(float(r3_168.get("cool", -1.0)), 0.9) and is_equal_approx(float(r3_168.get("atk_t", -1.0)), 0.6) and int(r3_168.get("hit_dmg", -1)) == 30 and is_equal_approx(float(r3_168.get("hit_dir_x", 99.0)), 1.0) and is_equal_approx(float(r3_168.get("hit_dir_z", 99.0)), 0.0) and int(r3_168.get("hit_calls", -1)) == 1 and int(r3_168.get("walk_calls", -1)) == 0 and log168 == [["say", "sword"], ["shout", 1.1, 0.0], ["hitwolf", 1.1, 0.0, 30, 1.0, 0.0]], "updateNPC wolf guard within reach shouts then hits the wolf for 30 along the unit direction")
	var v4_168: Dictionary = mk168.call()
	v4_168["cool"] = 0.5
	v4_168["shoutT"] = 5.0
	log168.clear()
	var r4_168: Dictionary = game._update_npc_wolf_guard_v168(v4_168, 0.1, {"x": 1.1, "z": 0.0}, 1.1, say168, walk168, shout168, hitwolf168)
	expect(String(r4_168.get("branch", "")) == "wolf_hold" and String(r4_168.get("st", "")) == "fight" and bool(r4_168.get("sleeping", false)) == true and is_equal_approx(float(r4_168.get("cool", -1.0)), 0.5) and is_equal_approx(float(r4_168.get("atk_t", -1.0)), 0.0) and int(r4_168.get("hit_calls", -1)) == 0 and int(r4_168.get("walk_calls", -1)) == 0 and log168 == [["say", "sword"]], "updateNPC wolf guard within reach on cooldown holds with no walk hit or shout")
	var v5a_168: Dictionary = mk168.call()
	log168.clear()
	var r5a_168: Dictionary = game._update_npc_wolf_guard_v168(v5a_168, 0.1, {"x": 2.19, "z": 0.0}, 2.19, say168, walk168, shout168, hitwolf168)
	var v5b_168: Dictionary = mk168.call()
	log168.clear()
	var r5b_168: Dictionary = game._update_npc_wolf_guard_v168(v5b_168, 0.1, {"x": 2.21, "z": 0.0}, 2.21, say168, walk168, shout168, hitwolf168)
	expect(String(r5a_168.get("branch", "")) == "wolf_hit" and int(r5a_168.get("hit_calls", -1)) == 1 and String(r5b_168.get("branch", "")) == "wolf_walk" and int(r5b_168.get("walk_calls", -1)) == 1 and int(r5b_168.get("hit_calls", -1)) == 0, "updateNPC wolf guard splits hit and walk around the 2.2 boundary")
	var v6_168: Dictionary = mk168.call()
	log168.clear()
	var r6_168: Dictionary = game._update_npc_wolf_guard_v168(v6_168, 0.1, {"x": 10.0, "z": 0.0}, 10.0, say168, walk168, shout168, hitwolf168)
	expect(String(r6_168.get("branch", "")) == "wolf_walk" and bool(r6_168.get("shout_fired", true)) == false and is_equal_approx(float(r6_168.get("shout_t", -1.0)), 0.0) and int(r6_168.get("shout_calls", -1)) == 0 and int(r6_168.get("walk_calls", -1)) == 1, "updateNPC wolf guard at exactly ten walks without shouting")
	var v7a_168: Dictionary = mk168.call()
	log168.clear()
	var r7a_168: Dictionary = game._update_npc_wolf_guard_v168(v7a_168, 0.1, {"x": 14.0, "z": 0.0}, 14.0, say168, walk168, shout168, hitwolf168)
	var v7b_168: Dictionary = mk168.call()
	log168.clear()
	var r7b_168: Dictionary = game._update_npc_wolf_guard_v168(v7b_168, 0.1, {"x": 13.99, "z": 0.0}, 13.99, say168, walk168, shout168, hitwolf168)
	expect(bool(r7a_168.get("applied", false)) == true and String(r7a_168.get("branch", "")) == "none" and is_equal_approx(float(r7a_168.get("shout_t", -1.0)), 0.0) and v7a_168.get("st", "missing") == null and String(r7b_168.get("branch", "")) == "wolf_walk" and int(r7b_168.get("walk_calls", -1)) == 1, "updateNPC wolf guard at exactly fourteen takes no branch and just inside fourteen walks")
	var v8_168: Dictionary = mk168.call()
	log168.clear()
	var r8_168: Dictionary = game._update_npc_wolf_guard_v168(v8_168, 0.1, {"x": 0.0, "z": 5.0}, 5.0, say168, walk168, shout168, hitwolf168)
	expect(String(r8_168.get("branch", "")) == "wolf_walk" and is_equal_approx(float(r8_168.get("face", 99.0)), -2.5132741228718345) and is_equal_approx(float(r8_168.get("walk_x", 99.0)), 0.0) and is_equal_approx(float(r8_168.get("walk_z", 99.0)), 5.0), "updateNPC wolf guard turns face toward the wolf through the angle lerp twin")
	var v9_168: Dictionary = mk168.call()
	log168.clear()
	var r9_168: Dictionary = game._update_npc_wolf_guard_v168(v9_168, 0.1, {"x": 0.0, "z": -2.2}, 2.2, say168, walk168, shout168, hitwolf168)
	expect(String(r9_168.get("branch", "")) == "wolf_hit" and is_equal_approx(float(r9_168.get("hit_dir_x", 99.0)), 0.0) and is_equal_approx(float(r9_168.get("hit_dir_z", 99.0)), -1.0) and is_equal_approx(float(r9_168.get("cool", -1.0)), 0.9) and log168.size() == 3 and String(log168[2][0]) == "hitwolf", "updateNPC wolf guard at exactly 2.2 hits downward with direction zero minus one")
	var v10_168: Dictionary = mk168.call()
	v10_168["x"] = 69.0
	log168.clear()
	var r10_168: Dictionary = game._update_npc_wolf_guard_v168(v10_168, 0.1, {"x": 70.0, "z": 0.0}, 1.0, say168, walk168, shout168, hitwolf168)
	expect(bool(r10_168.get("applied", false)) == true and String(r10_168.get("branch", "")) == "none" and is_equal_approx(float(r10_168.get("village_d", -1.0)), 70.0) and is_equal_approx(float(r10_168.get("village_r", -1.0)), 62.0) and v10_168.get("st", "missing") == null and log168.is_empty(), "updateNPC wolf guard with the wolf beyond the village radius plus four takes no branch")
	var v11_168: Dictionary = mk168.call()
	v11_168["x"] = 64.0
	(v11_168["v"] as Dictionary).erase("R")
	log168.clear()
	var r11_168: Dictionary = game._update_npc_wolf_guard_v168(v11_168, 0.1, {"x": 65.0, "z": 0.0}, 1.0, say168, walk168, shout168, hitwolf168)
	expect(String(r11_168.get("branch", "")) == "wolf_hit" and is_equal_approx(float(r11_168.get("village_r", -1.0)), 62.0) and is_equal_approx(float(r11_168.get("village_d", -1.0)), 65.0) and is_equal_approx(float(r11_168.get("hit_dir_x", 99.0)), 1.0), "updateNPC wolf guard with no village R uses the default 62 inside the gate")
	var v12a_168: Dictionary = mk168.call()
	v12a_168["x"] = 14.0
	(v12a_168["v"] as Dictionary)["R"] = 10.0
	log168.clear()
	var r12a_168: Dictionary = game._update_npc_wolf_guard_v168(v12a_168, 0.1, {"x": 15.0, "z": 0.0}, 1.0, say168, walk168, shout168, hitwolf168)
	var v12b_168: Dictionary = mk168.call()
	v12b_168["x"] = 12.0
	(v12b_168["v"] as Dictionary)["R"] = 10.0
	log168.clear()
	var r12b_168: Dictionary = game._update_npc_wolf_guard_v168(v12b_168, 0.1, {"x": 13.0, "z": 0.0}, 1.0, say168, walk168, shout168, hitwolf168)
	expect(String(r12a_168.get("branch", "")) == "none" and is_equal_approx(float(r12a_168.get("village_r", -1.0)), 10.0) and String(r12b_168.get("branch", "")) == "wolf_hit" and int(r12b_168.get("hit_calls", -1)) == 1, "updateNPC wolf guard splits around a custom village radius plus four")
	var g1_168: Dictionary = mk168.call()
	g1_168["guard"] = false
	log168.clear()
	var gr1_168: Dictionary = game._update_npc_wolf_guard_v168(g1_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	var g2_168: Dictionary = mk168.call()
	var gr2_168: Dictionary = game._update_npc_wolf_guard_v168(g2_168, 0.1, null, 5.0, say168, walk168, shout168, hitwolf168)
	var g3_168: Dictionary = mk168.call()
	var gr3_168: Dictionary = game._update_npc_wolf_guard_v168(g3_168, 0.1, {"x": 20.0, "z": 0.0}, 20.0, say168, walk168, shout168, hitwolf168)
	expect(String(gr1_168.get("branch", "")) == "none" and String(gr2_168.get("branch", "")) == "none" and bool(gr2_168.get("has_wolf", true)) == false and is_equal_approx(float(gr2_168.get("wolf_x", 99.0)), 0.0) and is_equal_approx(float(gr2_168.get("village_d", -1.0)), 0.0) and String(gr3_168.get("branch", "")) == "none" and g1_168.get("st", "missing") == null and bool(g1_168.get("sleeping", false)) == true and log168.is_empty(), "updateNPC wolf guard gate failures for guard missing wolf and far wolf take no branch and write nothing")
	var sbad168: Dictionary = mk168.call()
	log168.clear()
	var bad1_168: Dictionary = game._update_npc_wolf_guard_v168(sbad168, -0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	var bad2_168: Dictionary = game._update_npc_wolf_guard_v168(sbad168, 0.1, {"x": 5.0, "z": 0.0}, -1.0, say168, walk168, shout168, hitwolf168)
	var bad3_168: Dictionary = game._update_npc_wolf_guard_v168(sbad168, 0.1, {"z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	var bad4_168: Dictionary = game._update_npc_wolf_guard_v168(sbad168, 0.1, "bad", 5.0, say168, walk168, shout168, hitwolf168)
	var n5_168: Dictionary = mk168.call()
	n5_168.erase("face")
	var bad5_168: Dictionary = game._update_npc_wolf_guard_v168(n5_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	var n6_168: Dictionary = mk168.call()
	n6_168["guard"] = "bad"
	var bad6_168: Dictionary = game._update_npc_wolf_guard_v168(n6_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	var n7_168: Dictionary = mk168.call()
	n7_168["shoutT"] = "bad"
	var bad7_168: Dictionary = game._update_npc_wolf_guard_v168(n7_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	var bad8_168: Dictionary = game._update_npc_wolf_guard_v168(sbad168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, Callable(), hitwolf168)
	var bad9_168: Dictionary = game._update_npc_wolf_guard_v168(sbad168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, Callable())
	expect(bad1_168.is_empty() and bad2_168.is_empty() and bad3_168.is_empty() and bad4_168.is_empty() and bad5_168.is_empty() and bad6_168.is_empty() and bad7_168.is_empty() and bad8_168.is_empty() and bad9_168.is_empty() and sbad168.get("st", "missing") == null and bool(sbad168.get("sleeping", false)) == true and log168.is_empty(), "updateNPC wolf guard invalid dt wd wolf face guard shoutT and callables return empty with no writes or calls")
	var v15_168: Dictionary = mk168.call()
	v15_168["shoutT"] = -1.0
	log168.clear()
	var r15_168: Dictionary = game._update_npc_wolf_guard_v168(v15_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	expect(String(r15_168.get("branch", "")) == "wolf_walk" and bool(r15_168.get("shout_fired", false)) == true and is_equal_approx(float(r15_168.get("shout_t", -1.0)), 9.0) and log168 == [["say", "sword"], ["shout", 5.0, 0.0], ["walk", 5.0, 0.0, 6.5, 0.1]], "updateNPC wolf guard with a negative shout timer shouts and resets it to nine")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_168: Dictionary = mk168.call()
	log168.clear()
	var r16_168: Dictionary = game._update_npc_wolf_guard_v168(v16_168, 0.1, {"x": 5.0, "z": 0.0}, 5.0, say168, walk168, shout168, hitwolf168)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_168.get("branch", "")) == "wolf_walk" and is_equal_approx(float(r16_168.get("face", 99.0)), -1.2566370614359172) and log168.size() == 3 and String(log168[0][1]) == "sword" and String(log168[2][0]) == "walk", "updateNPC wolf guard exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 169 (#11 slice 61): source
	# part-001:3787-3791 warning branch
	# of updateNPC over caller records
	# with caller hostile/sees/draw_t
	# inputs, caller say/toast
	# counterparts. faceTo :3756 turns
	# through the proven _bandit_angle_lerp
	# twin. Inv branch from :3792, later
	# branches, production reads and
	# wiring not migrated, no caller.
	var log169: Array = []
	var say169 := func(n169l, ch169l):
		log169.append(["say", ch169l])
	var toast169 := func(txt169l):
		log169.append(["toast", txt169l])
	var mk169 := func():
		var v169: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": true, "angry": false, "sleeping": true, "susp": 0.0, "warnT": 0.0, "name": "حارس", "st": null}
		return v169
	var v1_169: Dictionary = mk169.call()
	v1_169["susp"] = 0.65
	log169.clear()
	var r1_169: Dictionary = game._update_npc_warn_v169(v1_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r1_169.get("branch", "")) == "warn_shield" and String(r1_169.get("st", "")) == "idle" and bool(r1_169.get("sleeping", false)) == true and is_equal_approx(float(r1_169.get("susp", -1.0)), 0.75) and is_equal_approx(float(r1_169.get("warn_t", -1.0)), 6.0) and bool(r1_169.get("warn_fired", false)) == true and bool(r1_169.get("angry", true)) == false and bool(r1_169.get("angry_set", true)) == false and int(r1_169.get("say_calls", -1)) == 1 and int(r1_169.get("toast_calls", -1)) == 1 and int(r1_169.get("face_to_calls", -1)) == 1 and is_equal_approx(float(r1_169.get("face", 99.0)), -1.2566370614359172) and log169 == [["say", "shield"], ["toast", "حارس: اخفض سلاحك فوراً!"]], "updateNPC warning guard past the suspicion threshold says shield and toasts the exact warning")
	var v2_169: Dictionary = mk169.call()
	log169.clear()
	var r2_169: Dictionary = game._update_npc_warn_v169(v2_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r2_169.get("branch", "")) == "warn_idle" and String(r2_169.get("st", "")) == "idle" and is_equal_approx(float(r2_169.get("susp", -1.0)), 0.1) and is_equal_approx(float(r2_169.get("warn_t", -1.0)), 0.0) and bool(r2_169.get("warn_fired", true)) == false and int(r2_169.get("say_calls", -1)) == 0 and int(r2_169.get("toast_calls", -1)) == 0 and int(r2_169.get("face_to_calls", -1)) == 1 and log169.is_empty(), "updateNPC warning guard under the threshold only turns idle and accumulates suspicion")
	var v3_169: Dictionary = mk169.call()
	v3_169["warnT"] = 2.0
	v3_169["susp"] = 1.0
	log169.clear()
	var r3_169: Dictionary = game._update_npc_warn_v169(v3_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r3_169.get("branch", "")) == "warn_idle" and is_equal_approx(float(r3_169.get("susp", -1.0)), 1.1) and is_equal_approx(float(r3_169.get("warn_t", -1.0)), 2.0) and bool(r3_169.get("warn_fired", true)) == false and log169.is_empty(), "updateNPC warning guard with the warn timer still running accumulates suspicion without warning")
	var v4_169: Dictionary = mk169.call()
	v4_169["susp"] = 5.5
	log169.clear()
	var r4_169: Dictionary = game._update_npc_warn_v169(v4_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r4_169.get("branch", "")) == "warn_angry" and bool(r4_169.get("angry", false)) == true and bool(r4_169.get("angry_set", false)) == true and bool(v4_169.get("angry", false)) == true and is_equal_approx(float(r4_169.get("susp", -1.0)), 5.6) and is_equal_approx(float(r4_169.get("warn_t", -1.0)), 6.0) and int(r4_169.get("say_calls", -1)) == 0 and int(r4_169.get("toast_calls", -1)) == 1 and log169 == [["toast", "فقد الحارس حارس صبره!"]], "updateNPC warning guard past five and a half suspicion turns angry and toasts the exact patience text with no say")
	var v5_169: Dictionary = mk169.call()
	v5_169["susp"] = 5.4
	log169.clear()
	var r5_169: Dictionary = game._update_npc_warn_v169(v5_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r5_169.get("branch", "")) == "warn_shield" and is_equal_approx(float(r5_169.get("susp", -1.0)), 5.5) and bool(r5_169.get("angry", true)) == false and bool(r5_169.get("angry_set", true)) == false and log169.size() == 2 and String(log169[0][1]) == "shield", "updateNPC warning guard at exactly five and a half suspicion still warns with shield")
	var v6_169: Dictionary = mk169.call()
	v6_169["susp"] = 0.7
	log169.clear()
	var r6_169: Dictionary = game._update_npc_warn_v169(v6_169, 0.0, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r6_169.get("branch", "")) == "warn_idle" and is_equal_approx(float(r6_169.get("susp", -1.0)), 0.7) and bool(r6_169.get("warn_fired", true)) == false and log169.is_empty(), "updateNPC warning guard at exactly the threshold suspicion does not warn yet")
	var v7_169: Dictionary = mk169.call()
	v7_169["susp"] = 0.7
	log169.clear()
	var r7_169: Dictionary = game._update_npc_warn_v169(v7_169, 0.1, {"x": 14.9, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r7_169.get("branch", "")) == "warn_shield" and is_equal_approx(float(r7_169.get("d", -1.0)), 14.9) and int(r7_169.get("toast_calls", -1)) == 1 and log169.size() == 2, "updateNPC warning guard just inside fifteen warns")
	var v8_169: Dictionary = mk169.call()
	v8_169["warnT"] = -1.0
	v8_169["susp"] = 0.7
	log169.clear()
	var r8_169: Dictionary = game._update_npc_warn_v169(v8_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r8_169.get("branch", "")) == "warn_shield" and is_equal_approx(float(r8_169.get("warn_t", -1.0)), 6.0) and log169.size() == 2 and String(log169[1][0]) == "toast", "updateNPC warning guard with a negative warn timer warns and resets it to six")
	var g1_169: Dictionary = mk169.call()
	g1_169["guard"] = false
	log169.clear()
	var gr1_169: Dictionary = game._update_npc_warn_v169(g1_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	var g2_169: Dictionary = mk169.call()
	var gr2_169: Dictionary = game._update_npc_warn_v169(g2_169, 0.1, {"x": 3.0, "z": 0.0}, true, true, 1.0, say169, toast169)
	var g3_169: Dictionary = mk169.call()
	var gr3_169: Dictionary = game._update_npc_warn_v169(g3_169, 0.1, {"x": 3.0, "z": 0.0}, false, false, 1.0, say169, toast169)
	var g4_169: Dictionary = mk169.call()
	var gr4_169: Dictionary = game._update_npc_warn_v169(g4_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 0.0, say169, toast169)
	var g5_169: Dictionary = mk169.call()
	var gr5_169: Dictionary = game._update_npc_warn_v169(g5_169, 0.1, {"x": 15.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(gr1_169.get("branch", "")) == "none" and String(gr2_169.get("branch", "")) == "none" and String(gr3_169.get("branch", "")) == "none" and String(gr4_169.get("branch", "")) == "none" and String(gr5_169.get("branch", "")) == "none" and is_equal_approx(float(gr5_169.get("d", -1.0)), 15.0) and g1_169.get("st", "missing") == null and is_equal_approx(float(g1_169.get("susp", -1.0)), 0.0) and log169.is_empty(), "updateNPC warning gate failures for guard hostile sight draw and distance fifteen take no branch and write nothing")
	var sbad169: Dictionary = mk169.call()
	var plbad169: Dictionary = {"x": 3.0, "z": 0.0}
	log169.clear()
	var bad1_169: Dictionary = game._update_npc_warn_v169(sbad169, -0.1, plbad169, false, true, 1.0, say169, toast169)
	var bad2_169: Dictionary = game._update_npc_warn_v169(sbad169, 0.1, plbad169, "bad", true, 1.0, say169, toast169)
	var bad3_169: Dictionary = game._update_npc_warn_v169(sbad169, 0.1, plbad169, false, "bad", 1.0, say169, toast169)
	var bad4_169: Dictionary = game._update_npc_warn_v169(sbad169, 0.1, plbad169, false, true, "bad", say169, toast169)
	var bad5_169: Dictionary = game._update_npc_warn_v169(sbad169, 0.1, {"x": 3.0}, false, true, 1.0, say169, toast169)
	var n6_169: Dictionary = mk169.call()
	n6_169.erase("face")
	var bad6_169: Dictionary = game._update_npc_warn_v169(n6_169, 0.1, plbad169, false, true, 1.0, say169, toast169)
	var n7_169: Dictionary = mk169.call()
	n7_169["guard"] = "bad"
	var bad7_169: Dictionary = game._update_npc_warn_v169(n7_169, 0.1, plbad169, false, true, 1.0, say169, toast169)
	var n8_169: Dictionary = mk169.call()
	n8_169["susp"] = "bad"
	var bad8_169: Dictionary = game._update_npc_warn_v169(n8_169, 0.1, plbad169, false, true, 1.0, say169, toast169)
	var bad9_169: Dictionary = game._update_npc_warn_v169(sbad169, 0.1, plbad169, false, true, 1.0, Callable(), toast169)
	var bad10_169: Dictionary = game._update_npc_warn_v169(sbad169, 0.1, plbad169, false, true, 1.0, say169, Callable())
	expect(bad1_169.is_empty() and bad2_169.is_empty() and bad3_169.is_empty() and bad4_169.is_empty() and bad5_169.is_empty() and bad6_169.is_empty() and bad7_169.is_empty() and bad8_169.is_empty() and bad9_169.is_empty() and bad10_169.is_empty() and sbad169.get("st", "missing") == null and bool(sbad169.get("sleeping", false)) == true and log169.is_empty(), "updateNPC warning invalid dt hostile sees draw player face guard susp and callables return empty with no writes or calls")
	var n11_169: Dictionary = mk169.call()
	n11_169.erase("name")
	n11_169["susp"] = 0.7
	log169.clear()
	var r11_169: Dictionary = game._update_npc_warn_v169(n11_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(r11_169.is_empty() and n11_169.get("st", "missing") == null and is_equal_approx(float(n11_169.get("susp", -1.0)), 0.7) and log169.is_empty(), "updateNPC warning trigger without a string name returns empty before any write")
	var v12_169: Dictionary = mk169.call()
	v12_169.erase("susp")
	v12_169.erase("warnT")
	log169.clear()
	var r12_169: Dictionary = game._update_npc_warn_v169(v12_169, 0.8, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r12_169.get("branch", "")) == "warn_shield" and is_equal_approx(float(r12_169.get("susp", -1.0)), 0.8) and is_equal_approx(float(r12_169.get("warn_t", -1.0)), 6.0) and log169.size() == 2, "updateNPC warning guard with absent suspicion and warn timer reads both as zero and warns")
	var v13_169: Dictionary = mk169.call()
	v13_169["angry"] = true
	v13_169["susp"] = 0.7
	log169.clear()
	var r13_169: Dictionary = game._update_npc_warn_v169(v13_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r13_169.get("branch", "")) == "warn_shield" and bool(r13_169.get("angry", false)) == true and bool(r13_169.get("angry_set", true)) == false and int(r13_169.get("say_calls", -1)) == 1 and log169.size() == 2, "updateNPC warning guard already angry stays angry through the shield warning without setting it again")
	var v14_169: Dictionary = mk169.call()
	v14_169["name"] = "ابو وائل"
	log169.clear()
	var r14a_169: Dictionary = game._update_npc_warn_v169(v14_169, 0.4, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	var r14b_169: Dictionary = game._update_npc_warn_v169(v14_169, 0.4, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	expect(String(r14a_169.get("branch", "")) == "warn_idle" and is_equal_approx(float(r14a_169.get("susp", -1.0)), 0.4) and String(r14b_169.get("branch", "")) == "warn_shield" and is_equal_approx(float(r14b_169.get("susp", -1.0)), 0.8) and log169 == [["say", "shield"], ["toast", "ابو وائل: اخفض سلاحك فوراً!"]], "updateNPC warning guard accumulates suspicion across calls and warns on the second with the caller name")
	var v15_169: Dictionary = mk169.call()
	log169.clear()
	var r15_169: Dictionary = game._update_npc_warn_v169(v15_169, 0.1, {"x": 0.0, "z": 5.0}, false, true, 1.0, say169, toast169)
	expect(String(r15_169.get("branch", "")) == "warn_idle" and is_equal_approx(float(r15_169.get("face", 99.0)), -2.5132741228718345) and int(r15_169.get("face_to_calls", -1)) == 1 and log169.is_empty(), "updateNPC warning guard turns toward the player below through the negative pi arc")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_169: Dictionary = mk169.call()
	v16_169["susp"] = 0.65
	log169.clear()
	var r16_169: Dictionary = game._update_npc_warn_v169(v16_169, 0.1, {"x": 3.0, "z": 0.0}, false, true, 1.0, say169, toast169)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_169.get("branch", "")) == "warn_shield" and is_equal_approx(float(r16_169.get("face", 99.0)), -1.2566370614359172) and log169.size() == 2 and String(log169[0][1]) == "shield" and String(log169[1][0]) == "toast", "updateNPC warning guard exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 170 (#11 slice 62): source
	# part-001:3792-3793 inv branch
	# of updateNPC over caller records
	# with caller say/walk counterparts.
	# Heard branch from :3794, later
	# branches, production reads and
	# wiring not migrated, no caller.
	var log170: Array = []
	var say170 := func(n170l, ch170l):
		log170.append(["say", ch170l])
	var walk170_false := func(n170l, tx170l, tz170l, sp170l, dt170l):
		log170.append(["walk", tx170l, tz170l, sp170l, dt170l])
		return false
	var walk170_true := func(n170l, tx170l, tz170l, sp170l, dt170l):
		log170.append(["walk", tx170l, tz170l, sp170l, dt170l])
		return true
	var walk170_bad := func(n170l, tx170l, tz170l, sp170l, dt170l):
		log170.append(["walk", tx170l, tz170l, sp170l, dt170l])
		return "bad"
	var walk_flag170: Array = [false]
	var walk170_flag := func(n170l, tx170l, tz170l, sp170l, dt170l):
		log170.append(["walk", tx170l, tz170l, sp170l, dt170l])
		return bool(walk_flag170[0])
	var mk170 := func():
		var v170: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": true, "st": null, "searchT": 0.0, "lastSeen": null, "inv": [10.0, -4.0, 20]}
		return v170
	var v1_170: Dictionary = mk170.call()
	log170.clear()
	var r1_170: Dictionary = game._update_npc_inv_v170(v1_170, 0.1, say170, walk170_true)
	expect(String(r1_170.get("branch", "")) == "inv_arrived" and String(r1_170.get("st", "")) == "wander" and bool(r1_170.get("has_inv", false)) == true and is_equal_approx(float(r1_170.get("inv_x", 99.0)), 10.0) and is_equal_approx(float(r1_170.get("inv_z", 99.0)), -4.0) and r1_170.get("inv", "missing") == null and bool(r1_170.get("arrived", false)) == true and is_equal_approx(float(r1_170.get("search_t", -1.0)), 6.0) and r1_170.get("last_seen", null) == [10.0, -4.0] and int(r1_170.get("say_calls", -1)) == 1 and int(r1_170.get("walk_calls", -1)) == 1 and is_equal_approx(float(r1_170.get("walk_speed", -1.0)), 6.0) and v1_170.get("inv", "missing") == null and v1_170.get("lastSeen", null) == [10.0, -4.0] and log170 == [["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.1]], "updateNPC inv guard arriving at the investigated point records lastSeen search six and clears inv")
	var v2_170: Dictionary = mk170.call()
	log170.clear()
	var r2_170: Dictionary = game._update_npc_inv_v170(v2_170, 0.1, say170, walk170_false)
	expect(String(r2_170.get("branch", "")) == "inv_walk" and String(r2_170.get("st", "")) == "wander" and bool(r2_170.get("arrived", true)) == false and r2_170.get("inv", null) == [10.0, -4.0, 20] and v2_170.get("inv", null) == [10.0, -4.0, 20] and v2_170.get("lastSeen", "missing") == null and is_equal_approx(float(r2_170.get("search_t", -1.0)), 0.0) and int(r2_170.get("say_calls", -1)) == 1 and int(r2_170.get("walk_calls", -1)) == 1 and log170 == [["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.1]], "updateNPC inv guard still walking keeps inv and says alert at speed six")
	var v3_170: Dictionary = mk170.call()
	v3_170["guard"] = false
	log170.clear()
	var r3_170: Dictionary = game._update_npc_inv_v170(v3_170, 0.1, say170, walk170_true)
	expect(String(r3_170.get("branch", "")) == "none" and v3_170.get("st", "missing") == null and v3_170.get("inv", null) == [10.0, -4.0, 20] and int(r3_170.get("say_calls", -1)) == 0 and int(r3_170.get("walk_calls", -1)) == 0 and is_equal_approx(float(r3_170.get("walk_speed", -1.0)), 0.0) and log170.is_empty(), "updateNPC inv non-guard takes no branch and writes nothing")
	var v4_170: Dictionary = mk170.call()
	v4_170["inv"] = null
	log170.clear()
	var r4_170: Dictionary = game._update_npc_inv_v170(v4_170, 0.1, say170, walk170_true)
	expect(String(r4_170.get("branch", "")) == "none" and bool(r4_170.get("has_inv", true)) == false and r4_170.get("inv_x", "missing") == null and r4_170.get("inv_z", "missing") == null and v4_170.get("st", "missing") == null and log170.is_empty(), "updateNPC inv guard with null inv takes no branch")
	var v5_170: Dictionary = mk170.call()
	v5_170.erase("inv")
	log170.clear()
	var r5_170: Dictionary = game._update_npc_inv_v170(v5_170, 0.1, say170, walk170_true)
	expect(String(r5_170.get("branch", "")) == "none" and bool(r5_170.get("has_inv", true)) == false and v5_170.get("st", "missing") == null and log170.is_empty(), "updateNPC inv guard with absent inv takes no branch")
	var v6_170: Dictionary = mk170.call()
	log170.clear()
	var r6_170: Dictionary = game._update_npc_inv_v170(v6_170, 0.1, say170, walk170_bad)
	expect(r6_170.is_empty() and String(v6_170.get("st", "")) == "wander" and v6_170.get("inv", null) == [10.0, -4.0, 20] and v6_170.get("lastSeen", "missing") == null and log170 == [["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.1]], "updateNPC inv non-boolean walk return returns empty at the call after wander and alert writes")
	var sbad170: Dictionary = mk170.call()
	log170.clear()
	var bad1_170: Dictionary = game._update_npc_inv_v170(sbad170, -0.1, say170, walk170_true)
	var bad2_170: Dictionary = game._update_npc_inv_v170(sbad170, 0.1, Callable(), walk170_true)
	var bad3_170: Dictionary = game._update_npc_inv_v170(sbad170, 0.1, say170, Callable())
	var n4_170: Dictionary = mk170.call()
	n4_170["guard"] = "bad"
	var bad4_170: Dictionary = game._update_npc_inv_v170(n4_170, 0.1, say170, walk170_true)
	var n5_170: Dictionary = mk170.call()
	n5_170["inv"] = "bad"
	var bad5_170: Dictionary = game._update_npc_inv_v170(n5_170, 0.1, say170, walk170_true)
	var n6_170: Dictionary = mk170.call()
	n6_170["inv"] = [10.0]
	var bad6_170: Dictionary = game._update_npc_inv_v170(n6_170, 0.1, say170, walk170_true)
	var n7_170: Dictionary = mk170.call()
	n7_170["inv"] = ["bad", 2.0]
	var bad7_170: Dictionary = game._update_npc_inv_v170(n7_170, 0.1, say170, walk170_true)
	var n8_170: Dictionary = mk170.call()
	n8_170["searchT"] = "bad"
	var bad8_170: Dictionary = game._update_npc_inv_v170(n8_170, 0.1, say170, walk170_true)
	var n9_170: Dictionary = mk170.call()
	n9_170["st"] = 5
	var bad9_170: Dictionary = game._update_npc_inv_v170(n9_170, 0.1, say170, walk170_true)
	expect(bad1_170.is_empty() and bad2_170.is_empty() and bad3_170.is_empty() and bad4_170.is_empty() and bad5_170.is_empty() and bad6_170.is_empty() and bad7_170.is_empty() and bad8_170.is_empty() and bad9_170.is_empty() and sbad170.get("st", "missing") == null and sbad170.get("inv", null) == [10.0, -4.0, 20] and log170.is_empty(), "updateNPC inv invalid dt say walk guard inv searchT and st return empty with no writes or calls")
	var v16_170: Dictionary = mk170.call()
	v16_170["lastSeen"] = "bad"
	var v17_170: Dictionary = mk170.call()
	v17_170["lastSeen"] = [1.0]
	log170.clear()
	var rb16_170: Dictionary = game._update_npc_inv_v170(v16_170, 0.1, say170, walk170_true)
	var rb17_170: Dictionary = game._update_npc_inv_v170(v17_170, 0.1, say170, walk170_true)
	expect(rb16_170.is_empty() and rb17_170.is_empty() and v16_170.get("st", "missing") == null and v16_170.get("inv", null) == [10.0, -4.0, 20] and v17_170.get("st", "missing") == null and log170.is_empty(), "updateNPC inv corrupt lastSeen returns empty with no writes or calls")
	var v8_170: Dictionary = mk170.call()
	v8_170.erase("guard")
	log170.clear()
	var r8_170: Dictionary = game._update_npc_inv_v170(v8_170, 0.1, say170, walk170_true)
	expect(String(r8_170.get("branch", "")) == "none" and bool(r8_170.get("guard", true)) == false and v8_170.get("st", "missing") == null and log170.is_empty(), "updateNPC inv absent guard reads false and takes no branch")
	var v9_170: Dictionary = mk170.call()
	v9_170.erase("searchT")
	v9_170.erase("lastSeen")
	v9_170.erase("st")
	log170.clear()
	var r9_170: Dictionary = game._update_npc_inv_v170(v9_170, 0.1, say170, walk170_true)
	expect(String(r9_170.get("branch", "")) == "inv_arrived" and is_equal_approx(float(r9_170.get("search_t", -1.0)), 6.0) and r9_170.get("last_seen", null) == [10.0, -4.0] and String(r9_170.get("st", "")) == "wander", "updateNPC inv guard with absent search lastSeen and st arrives and writes all three")
	var v10_170: Dictionary = mk170.call()
	v10_170["inv"] = [3, 7]
	log170.clear()
	var r10_170: Dictionary = game._update_npc_inv_v170(v10_170, 0.25, say170, walk170_false)
	expect(String(r10_170.get("branch", "")) == "inv_walk" and is_equal_approx(float(r10_170.get("walk_x", 99.0)), 3.0) and is_equal_approx(float(r10_170.get("walk_z", 99.0)), 7.0) and r10_170.get("inv", null) == [3, 7] and log170 == [["say", "alert"], ["walk", 3.0, 7.0, 6.0, 0.25]], "updateNPC inv guard with a two element integer inv walks to the exact point")
	var v11_170: Dictionary = mk170.call()
	log170.clear()
	var r11_170: Dictionary = game._update_npc_inv_v170(v11_170, 0.0, say170, walk170_true)
	expect(String(r11_170.get("branch", "")) == "inv_arrived" and is_equal_approx(float(r11_170.get("walk_x", 99.0)), 10.0) and log170 == [["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.0]], "updateNPC inv guard with zero dt still walks at speed six and can arrive")
	var v12_170: Dictionary = mk170.call()
	v12_170["lastSeen"] = [1.0, 2.0]
	v12_170["searchT"] = 3.0
	log170.clear()
	var r12_170: Dictionary = game._update_npc_inv_v170(v12_170, 0.1, say170, walk170_false)
	expect(String(r12_170.get("branch", "")) == "inv_walk" and v12_170.get("lastSeen", null) == [1.0, 2.0] and r12_170.get("last_seen", null) == [1.0, 2.0] and is_equal_approx(float(r12_170.get("search_t", -1.0)), 3.0), "updateNPC inv guard still walking preserves the previous lastSeen and search timer")
	var v13_170: Dictionary = mk170.call()
	v13_170["lastSeen"] = [1.0, 2.0]
	v13_170["searchT"] = 99.0
	log170.clear()
	var r13_170: Dictionary = game._update_npc_inv_v170(v13_170, 0.1, say170, walk170_true)
	expect(String(r13_170.get("branch", "")) == "inv_arrived" and v13_170.get("lastSeen", null) == [10.0, -4.0] and is_equal_approx(float(v13_170.get("searchT", -1.0)), 6.0), "updateNPC inv guard arriving overwrites lastSeen and search timer to six")
	var v14_170: Dictionary = mk170.call()
	walk_flag170[0] = false
	log170.clear()
	var r14a_170: Dictionary = game._update_npc_inv_v170(v14_170, 0.1, say170, walk170_flag)
	walk_flag170[0] = true
	var r14b_170: Dictionary = game._update_npc_inv_v170(v14_170, 0.1, say170, walk170_flag)
	expect(String(r14a_170.get("branch", "")) == "inv_walk" and String(r14b_170.get("branch", "")) == "inv_arrived" and v14_170.get("inv", "missing") == null and log170 == [["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.1], ["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.1]], "updateNPC inv guard walks first and arrives on the second call clearing inv")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v15_170: Dictionary = mk170.call()
	log170.clear()
	var r15_170: Dictionary = game._update_npc_inv_v170(v15_170, 0.1, say170, walk170_true)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r15_170.get("branch", "")) == "inv_arrived" and v15_170.get("lastSeen", null) == [10.0, -4.0] and log170 == [["say", "alert"], ["walk", 10.0, -4.0, 6.0, 0.1]], "updateNPC inv guard exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 171 (#11 slice 63): source
	# part-001:3794 heard branch
	# of updateNPC over caller records
	# with caller hostile and say counterpart.
	# LastSeen branch from :3795, later
	# branches, production reads and
	# wiring not migrated, no caller.
	var log171: Array = []
	var say171 := func(n171l, ch171l):
		log171.append(["say", ch171l])
	var mk171 := func():
		var v171: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": true, "sleeping": true, "st": null, "alertT": 2.0, "heard": [5.0, 0.0]}
		return v171
	var v1_171: Dictionary = mk171.call()
	log171.clear()
	var r1_171: Dictionary = game._update_npc_heard_v171(v1_171, 0.1, false, say171)
	expect(String(r1_171.get("branch", "")) == "heard" and String(r1_171.get("st", "")) == "idle" and bool(r1_171.get("guard", false)) == true and bool(r1_171.get("hostile", true)) == false and is_equal_approx(float(r1_171.get("alert_t", -1.0)), 2.0) and bool(r1_171.get("has_heard", false)) == true and is_equal_approx(float(r1_171.get("heard_x", 99.0)), 5.0) and is_equal_approx(float(r1_171.get("heard_z", 99.0)), 0.0) and r1_171.get("heard", "missing") == null and is_equal_approx(float(r1_171.get("face", 99.0)), -1.2566370614359172) and bool(r1_171.get("sleeping", false)) == true and int(r1_171.get("say_calls", -1)) == 1 and int(r1_171.get("face_to_calls", -1)) == 1 and v1_171.get("heard", "missing") == null and is_equal_approx(float(v1_171.get("face", 99.0)), -1.2566370614359172) and log171 == [["say", "alert"]], "updateNPC heard guard alerted by a heard point faces it says alert and clears heard leaving sleeping untouched")
	log171.clear()
	var r2_171: Dictionary = game._update_npc_heard_v171(v1_171, 0.1, false, say171)
	expect(String(r2_171.get("branch", "")) == "none" and bool(r2_171.get("has_heard", true)) == false and r2_171.get("heard_x", "missing") == null and String(r2_171.get("st", "")) == "idle" and is_equal_approx(float(r2_171.get("face", 99.0)), -1.2566370614359172) and int(r2_171.get("say_calls", -1)) == 0 and int(r2_171.get("face_to_calls", -1)) == 0 and log171.is_empty(), "updateNPC heard second call after clearing takes no branch and keeps the faced direction")
	var v3_171: Dictionary = mk171.call()
	log171.clear()
	var r3_171: Dictionary = game._update_npc_heard_v171(v3_171, 0.1, true, say171)
	expect(String(r3_171.get("branch", "")) == "none" and bool(r3_171.get("hostile", false)) == true and v3_171.get("heard", null) == [5.0, 0.0] and r3_171.get("heard", null) == [5.0, 0.0] and v3_171.get("st", "missing") == null and is_equal_approx(float(v3_171.get("face", 99.0)), 0.0) and log171.is_empty(), "updateNPC heard hostile guard takes no branch and preserves heard")
	var v4_171: Dictionary = mk171.call()
	v4_171["alertT"] = 0.0
	log171.clear()
	var r4_171: Dictionary = game._update_npc_heard_v171(v4_171, 0.1, false, say171)
	expect(String(r4_171.get("branch", "")) == "none" and is_equal_approx(float(r4_171.get("alert_t", -1.0)), 0.0) and v4_171.get("heard", null) == [5.0, 0.0] and v4_171.get("st", "missing") == null and log171.is_empty(), "updateNPC heard guard with alert timer exactly zero takes no branch")
	var v5_171: Dictionary = mk171.call()
	v5_171["heard"] = null
	log171.clear()
	var r5_171: Dictionary = game._update_npc_heard_v171(v5_171, 0.1, false, say171)
	expect(String(r5_171.get("branch", "")) == "none" and bool(r5_171.get("has_heard", true)) == false and r5_171.get("heard_x", "missing") == null and r5_171.get("heard_z", "missing") == null and r5_171.get("heard", "missing") == null and v5_171.get("st", "missing") == null and log171.is_empty(), "updateNPC heard guard with null heard takes no branch")
	var v6_171: Dictionary = mk171.call()
	v6_171.erase("heard")
	log171.clear()
	var r6_171: Dictionary = game._update_npc_heard_v171(v6_171, 0.1, false, say171)
	expect(String(r6_171.get("branch", "")) == "none" and bool(r6_171.get("has_heard", true)) == false and v6_171.get("st", "missing") == null and log171.is_empty(), "updateNPC heard guard with absent heard takes no branch")
	var v7_171: Dictionary = mk171.call()
	v7_171["guard"] = false
	log171.clear()
	var r7_171: Dictionary = game._update_npc_heard_v171(v7_171, 0.1, false, say171)
	expect(String(r7_171.get("branch", "")) == "none" and bool(r7_171.get("guard", true)) == false and v7_171.get("heard", null) == [5.0, 0.0] and v7_171.get("st", "missing") == null and int(r7_171.get("say_calls", -1)) == 0 and int(r7_171.get("face_to_calls", -1)) == 0 and log171.is_empty(), "updateNPC heard non-guard takes no branch and writes nothing")
	var sbad171: Dictionary = mk171.call()
	log171.clear()
	var bad1_171: Dictionary = game._update_npc_heard_v171(sbad171, -0.1, false, say171)
	var bad2_171: Dictionary = game._update_npc_heard_v171(sbad171, 0.1, "bad", say171)
	var bad3_171: Dictionary = game._update_npc_heard_v171(sbad171, 0.1, false, Callable())
	var n4_171: Dictionary = mk171.call()
	n4_171["guard"] = "bad"
	var bad4_171: Dictionary = game._update_npc_heard_v171(n4_171, 0.1, false, say171)
	var n5_171: Dictionary = mk171.call()
	n5_171["alertT"] = "bad"
	var bad5_171: Dictionary = game._update_npc_heard_v171(n5_171, 0.1, false, say171)
	var n6_171: Dictionary = mk171.call()
	n6_171["sleeping"] = "bad"
	var bad6_171: Dictionary = game._update_npc_heard_v171(n6_171, 0.1, false, say171)
	var n7_171: Dictionary = mk171.call()
	n7_171["st"] = 5
	var bad7_171: Dictionary = game._update_npc_heard_v171(n7_171, 0.1, false, say171)
	var n8_171: Dictionary = mk171.call()
	n8_171["heard"] = "bad"
	var bad8_171: Dictionary = game._update_npc_heard_v171(n8_171, 0.1, false, say171)
	var n9_171: Dictionary = mk171.call()
	n9_171["heard"] = [1.0]
	var bad9_171: Dictionary = game._update_npc_heard_v171(n9_171, 0.1, false, say171)
	var n10_171: Dictionary = mk171.call()
	n10_171["heard"] = ["bad", 2.0]
	var bad10_171: Dictionary = game._update_npc_heard_v171(n10_171, 0.1, false, say171)
	var n11_171: Dictionary = mk171.call()
	n11_171.erase("face")
	var bad11_171: Dictionary = game._update_npc_heard_v171(n11_171, 0.1, false, say171)
	var n12_171: Dictionary = mk171.call()
	n12_171["x"] = "bad"
	var bad12_171: Dictionary = game._update_npc_heard_v171(n12_171, 0.1, false, say171)
	expect(bad1_171.is_empty() and bad2_171.is_empty() and bad3_171.is_empty() and bad4_171.is_empty() and bad5_171.is_empty() and bad6_171.is_empty() and bad7_171.is_empty() and bad8_171.is_empty() and bad9_171.is_empty() and bad10_171.is_empty() and bad11_171.is_empty() and bad12_171.is_empty() and sbad171.get("st", "missing") == null and sbad171.get("heard", null) == [5.0, 0.0] and log171.is_empty(), "updateNPC heard invalid dt hostile say guard alert sleeping st heard face and x return empty with no writes or calls")
	var v9_171: Dictionary = mk171.call()
	v9_171.erase("guard")
	v9_171.erase("alertT")
	v9_171.erase("sleeping")
	v9_171.erase("heard")
	log171.clear()
	var r9_171: Dictionary = game._update_npc_heard_v171(v9_171, 0.1, false, say171)
	expect(String(r9_171.get("branch", "")) == "none" and bool(r9_171.get("guard", true)) == false and is_equal_approx(float(r9_171.get("alert_t", -1.0)), 0.0) and bool(r9_171.get("sleeping", true)) == false and bool(r9_171.get("has_heard", true)) == false and log171.is_empty(), "updateNPC heard absent guard alert sleeping and heard read false and zero and take no branch")
	var v10_171: Dictionary = mk171.call()
	v10_171.erase("st")
	v10_171.erase("sleeping")
	log171.clear()
	var r10_171: Dictionary = game._update_npc_heard_v171(v10_171, 0.1, false, say171)
	expect(String(r10_171.get("branch", "")) == "heard" and String(r10_171.get("st", "")) == "idle" and bool(r10_171.get("sleeping", true)) == false and v10_171.get("heard", "missing") == null and is_equal_approx(float(r10_171.get("face", 99.0)), -1.2566370614359172) and log171 == [["say", "alert"]], "updateNPC heard guard with absent st and sleeping writes idle and reads sleeping false")
	var v11_171: Dictionary = mk171.call()
	v11_171["heard"] = [3, 7]
	log171.clear()
	var r11_171: Dictionary = game._update_npc_heard_v171(v11_171, 0.25, false, say171)
	expect(String(r11_171.get("branch", "")) == "heard" and is_equal_approx(float(r11_171.get("heard_x", 99.0)), 3.0) and is_equal_approx(float(r11_171.get("heard_z", 99.0)), 7.0) and is_equal_approx(float(r11_171.get("face", 99.0)), -2.7367008673047097) and log171 == [["say", "alert"]], "updateNPC heard guard with a two element integer heard faces the exact point at full factor")
	var v12_171: Dictionary = mk171.call()
	log171.clear()
	var r12_171: Dictionary = game._update_npc_heard_v171(v12_171, 0.0, false, say171)
	expect(String(r12_171.get("branch", "")) == "heard" and is_equal_approx(float(r12_171.get("face", 99.0)), 0.0) and int(r12_171.get("say_calls", -1)) == 1 and int(r12_171.get("face_to_calls", -1)) == 1 and v12_171.get("heard", "missing") == null and log171 == [["say", "alert"]], "updateNPC heard guard with zero dt still says alert faces at zero factor and clears heard")
	var v13_171: Dictionary = mk171.call()
	v13_171["heard"] = [-5.0, 0.0]
	log171.clear()
	var r13_171: Dictionary = game._update_npc_heard_v171(v13_171, 0.1, false, say171)
	expect(String(r13_171.get("branch", "")) == "heard" and is_equal_approx(float(r13_171.get("face", 99.0)), 1.2566370614359172) and log171 == [["say", "alert"]], "updateNPC heard guard facing a heard point to the other side turns positive")
	var v14_171: Dictionary = mk171.call()
	v14_171["alertT"] = -1.0
	log171.clear()
	var r14_171: Dictionary = game._update_npc_heard_v171(v14_171, 0.1, false, say171)
	expect(String(r14_171.get("branch", "")) == "none" and is_equal_approx(float(r14_171.get("alert_t", 99.0)), -1.0) and v14_171.get("heard", null) == [5.0, 0.0] and v14_171.get("st", "missing") == null and log171.is_empty(), "updateNPC heard guard with negative alert timer takes no branch")
	var v15_171: Dictionary = mk171.call()
	v15_171["heard"] = [10.0, -4.0, 20]
	log171.clear()
	var r15_171: Dictionary = game._update_npc_heard_v171(v15_171, 0.1, true, say171)
	expect(String(r15_171.get("branch", "")) == "none" and v15_171.get("heard", null) == [10.0, -4.0, 20] and r15_171.get("heard", null) == [10.0, -4.0, 20] and is_equal_approx(float(r15_171.get("heard_x", 99.0)), 10.0) and is_equal_approx(float(r15_171.get("heard_z", 99.0)), -4.0) and log171.is_empty(), "updateNPC heard hostile guard preserves a three element heard exactly")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_171: Dictionary = mk171.call()
	log171.clear()
	var r16_171: Dictionary = game._update_npc_heard_v171(v16_171, 0.1, false, say171)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_171.get("branch", "")) == "heard" and v16_171.get("heard", "missing") == null and is_equal_approx(float(r16_171.get("face", 99.0)), -1.2566370614359172) and log171 == [["say", "alert"]], "updateNPC heard guard exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 172 (#11 slice 64): source
	# part-001:3795-3799 lastSeen search branch
	# of updateNPC over caller records
	# with caller say/walk/rng counterparts.
	# Civilian flee branch from :3800, later
	# branches, production reads and
	# wiring not migrated, no caller.
	var log172: Array = []
	var say172 := func(n172l, ch172l):
		log172.append(["say", ch172l])
	var walk172_true := func(n172l, tx172l, tz172l, sp172l, dt172l):
		log172.append(["walk", tx172l, tz172l, sp172l, dt172l])
		return true
	var walk172_false := func(n172l, tx172l, tz172l, sp172l, dt172l):
		log172.append(["walk", tx172l, tz172l, sp172l, dt172l])
		return false
	var walk172_bad := func(n172l, tx172l, tz172l, sp172l, dt172l):
		log172.append(["walk", tx172l, tz172l, sp172l, dt172l])
		return "bad"
	var rng_vals172: Array = [0.99]
	var rng_idx172: Array = [0]
	var rng172 := func():
		log172.append(["rng"])
		var idx172l: int = int(rng_idx172[0])
		rng_idx172[0] = idx172l + 1
		return rng_vals172[idx172l % rng_vals172.size()]
	var mk172 := func():
		var v172: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": true, "angry": true, "st": null, "searchT": 3.0, "searchDone": false, "pa": 0.9707963267948966, "lastSeen": [10.0, -4.0]}
		return v172
	var v1_172: Dictionary = mk172.call()
	rng_vals172.clear()
	rng_vals172.append(0.99)
	rng_idx172[0] = 0
	log172.clear()
	var r1_172: Dictionary = game._update_npc_last_seen_v172(v1_172, 0.25, say172, walk172_true, rng172)
	expect(String(r1_172.get("branch", "")) == "search_arrived" and bool(r1_172.get("arrived", false)) == true and bool(r1_172.get("timed_out", true)) == false and bool(r1_172.get("search_done", true)) == false and bool(r1_172.get("guard", false)) == true and bool(r1_172.get("angry", false)) == true and bool(r1_172.get("has_last_seen", false)) == true and is_equal_approx(float(r1_172.get("last_x", 99.0)), 10.0) and is_equal_approx(float(r1_172.get("last_z", 99.0)), -4.0) and r1_172.get("last_seen", null) == [10.0, -4.0] and is_equal_approx(float(r1_172.get("search_t", -1.0)), 2.75) and is_equal_approx(float(r1_172.get("pa", -1.0)), 1.5707963267948966) and is_equal_approx(float(r1_172.get("face", -1.0)), 0.8) and String(r1_172.get("st", "")) == "wander" and is_equal_approx(float(r1_172.get("walk_speed", -1.0)), 5.2) and int(r1_172.get("say_calls", -1)) == 1 and int(r1_172.get("walk_calls", -1)) == 1 and int(r1_172.get("rng_calls", -1)) == 1 and v1_172.get("lastSeen", null) == [10.0, -4.0] and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25], ["rng"]], "updateNPC lastSeen angry guard arriving at the last seen point turns pa and face says eye and keeps the point when the pattern draw fails")
	var v2_172: Dictionary = mk172.call()
	rng_vals172.clear()
	rng_vals172.append(0.0)
	rng_vals172.append(0.75)
	rng_vals172.append(0.25)
	rng_idx172[0] = 0
	log172.clear()
	var r2_172: Dictionary = game._update_npc_last_seen_v172(v2_172, 0.25, say172, walk172_true, rng172)
	expect(String(r2_172.get("branch", "")) == "search_arrived" and r2_172.get("last_seen", null) == [14.0, -8.0] and v2_172.get("lastSeen", null) == [14.0, -8.0] and is_equal_approx(float(r2_172.get("search_t", -1.0)), 2.75) and int(r2_172.get("rng_calls", -1)) == 3 and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25], ["rng"], ["rng"], ["rng"]], "updateNPC lastSeen arriving guard with a successful pattern draw moves the search point by the exact x then z offsets")
	var v3_172: Dictionary = mk172.call()
	v3_172["searchT"] = 0.1
	rng_vals172.clear()
	rng_vals172.append(0.0)
	rng_vals172.append(0.75)
	rng_vals172.append(0.25)
	rng_idx172[0] = 0
	log172.clear()
	var r3_172: Dictionary = game._update_npc_last_seen_v172(v3_172, 0.25, say172, walk172_true, rng172)
	expect(String(r3_172.get("branch", "")) == "search_arrived" and bool(r3_172.get("timed_out", false)) == true and bool(r3_172.get("search_done", false)) == true and r3_172.get("last_seen", "missing") == null and v3_172.get("lastSeen", "missing") == null and bool(v3_172.get("searchDone", false)) == true and is_equal_approx(float(r3_172.get("search_t", 99.0)), -0.15) and int(r3_172.get("rng_calls", -1)) == 3 and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25], ["rng"], ["rng"], ["rng"]], "updateNPC lastSeen arriving guard whose timer expires in the same call clears the moved point and marks the search done")
	var v4_172: Dictionary = mk172.call()
	v4_172["searchT"] = 0.1
	rng_idx172[0] = 0
	log172.clear()
	var r4_172: Dictionary = game._update_npc_last_seen_v172(v4_172, 0.25, say172, walk172_false, rng172)
	expect(String(r4_172.get("branch", "")) == "search_walk" and bool(r4_172.get("arrived", true)) == false and bool(r4_172.get("timed_out", false)) == true and bool(r4_172.get("search_done", false)) == true and r4_172.get("last_seen", "missing") == null and v4_172.get("lastSeen", "missing") == null and is_equal_approx(float(r4_172.get("pa", -1.0)), 0.9707963267948966) and is_equal_approx(float(r4_172.get("face", -1.0)), 0.0) and int(r4_172.get("rng_calls", -1)) == 0 and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25]], "updateNPC lastSeen still walking guard whose timer expires clears the point with no pattern draw and no turn")
	var v5_172: Dictionary = mk172.call()
	log172.clear()
	var r5_172: Dictionary = game._update_npc_last_seen_v172(v5_172, 0.25, say172, walk172_false, rng172)
	expect(String(r5_172.get("branch", "")) == "search_walk" and bool(r5_172.get("timed_out", true)) == false and r5_172.get("last_seen", null) == [10.0, -4.0] and v5_172.get("lastSeen", null) == [10.0, -4.0] and bool(v5_172.get("searchDone", true)) == false and is_equal_approx(float(r5_172.get("search_t", -1.0)), 2.75) and int(r5_172.get("say_calls", -1)) == 1 and int(r5_172.get("walk_calls", -1)) == 1 and int(r5_172.get("rng_calls", -1)) == 0 and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25]], "updateNPC lastSeen still walking guard keeps the point and timer decremented with eye at speed 5.2")
	var v6_172: Dictionary = mk172.call()
	v6_172["guard"] = false
	v6_172["lastSeen"] = [3, 7, 99]
	log172.clear()
	var r6_172: Dictionary = game._update_npc_last_seen_v172(v6_172, 0.25, say172, walk172_true, rng172)
	expect(String(r6_172.get("branch", "")) == "none" and bool(r6_172.get("guard", true)) == false and v6_172.get("lastSeen", null) == [3, 7, 99] and r6_172.get("last_seen", null) == [3, 7, 99] and v6_172.get("st", "missing") == null and is_equal_approx(float(r6_172.get("search_t", -1.0)), 3.0) and is_equal_approx(float(r6_172.get("walk_speed", -1.0)), 0.0) and int(r6_172.get("rng_calls", -1)) == 0 and log172.is_empty(), "updateNPC lastSeen non-guard takes no branch and preserves a three element integer point exactly")
	var v7_172: Dictionary = mk172.call()
	v7_172["angry"] = false
	log172.clear()
	var r7_172: Dictionary = game._update_npc_last_seen_v172(v7_172, 0.25, say172, walk172_true, rng172)
	expect(String(r7_172.get("branch", "")) == "none" and bool(r7_172.get("angry", true)) == false and v7_172.get("lastSeen", null) == [10.0, -4.0] and v7_172.get("st", "missing") == null and is_equal_approx(float(r7_172.get("search_t", -1.0)), 3.0) and log172.is_empty(), "updateNPC lastSeen calm guard takes no branch and writes nothing")
	var v8_172: Dictionary = mk172.call()
	v8_172["searchT"] = 0.0
	log172.clear()
	var r8a_172: Dictionary = game._update_npc_last_seen_v172(v8_172, 0.25, say172, walk172_true, rng172)
	var v8b_172: Dictionary = mk172.call()
	v8b_172["searchT"] = -2.0
	var r8b_172: Dictionary = game._update_npc_last_seen_v172(v8b_172, 0.25, say172, walk172_true, rng172)
	expect(String(r8a_172.get("branch", "")) == "none" and String(r8b_172.get("branch", "")) == "none" and is_equal_approx(float(r8a_172.get("search_t", -1.0)), 0.0) and is_equal_approx(float(r8b_172.get("search_t", 99.0)), -2.0) and v8_172.get("st", "missing") == null and v8b_172.get("st", "missing") == null and log172.is_empty(), "updateNPC lastSeen guard with zero or negative search timer takes no branch")
	var v9_172: Dictionary = mk172.call()
	v9_172["lastSeen"] = null
	log172.clear()
	var r9_172: Dictionary = game._update_npc_last_seen_v172(v9_172, 0.25, say172, walk172_true, rng172)
	expect(String(r9_172.get("branch", "")) == "none" and bool(r9_172.get("has_last_seen", true)) == false and r9_172.get("last_x", "missing") == null and r9_172.get("last_z", "missing") == null and r9_172.get("last_seen", "missing") == null and v9_172.get("st", "missing") == null and log172.is_empty(), "updateNPC lastSeen guard with null point takes no branch")
	var v10_172: Dictionary = mk172.call()
	v10_172.erase("guard")
	v10_172.erase("angry")
	v10_172.erase("searchT")
	v10_172.erase("searchDone")
	v10_172.erase("pa")
	v10_172.erase("face")
	v10_172.erase("st")
	v10_172.erase("lastSeen")
	log172.clear()
	var r10_172: Dictionary = game._update_npc_last_seen_v172(v10_172, 0.25, say172, walk172_true, rng172)
	expect(String(r10_172.get("branch", "")) == "none" and bool(r10_172.get("guard", true)) == false and bool(r10_172.get("angry", true)) == false and bool(r10_172.get("has_last_seen", true)) == false and bool(r10_172.get("search_done", true)) == false and is_equal_approx(float(r10_172.get("search_t", -1.0)), 0.0) and is_equal_approx(float(r10_172.get("pa", -1.0)), 0.0) and is_equal_approx(float(r10_172.get("face", -1.0)), 0.0) and log172.is_empty(), "updateNPC lastSeen absent guard angry timers pa face st and point read false and zero and take no branch")
	var v11_172: Dictionary = mk172.call()
	log172.clear()
	var r11a_172: Dictionary = game._update_npc_last_seen_v172(v11_172, 0.25, say172, walk172_bad, rng172)
	expect(r11a_172.is_empty() and String(v11_172.get("st", "")) == "wander" and is_equal_approx(float(v11_172.get("searchT", -1.0)), 2.75) and v11_172.get("lastSeen", null) == [10.0, -4.0] and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25]], "updateNPC lastSeen non-boolean walk return returns empty at the call after timer wander and eye writes")
	var sbad172: Dictionary = mk172.call()
	log172.clear()
	var bad1_172: Dictionary = game._update_npc_last_seen_v172(sbad172, -0.25, say172, walk172_true, rng172)
	var bad2_172: Dictionary = game._update_npc_last_seen_v172(sbad172, 0.25, Callable(), walk172_true, rng172)
	var bad3_172: Dictionary = game._update_npc_last_seen_v172(sbad172, 0.25, say172, Callable(), rng172)
	var bad4_172: Dictionary = game._update_npc_last_seen_v172(sbad172, 0.25, say172, walk172_true, Callable())
	var n5_172: Dictionary = mk172.call()
	n5_172["guard"] = "bad"
	var bad5_172: Dictionary = game._update_npc_last_seen_v172(n5_172, 0.25, say172, walk172_true, rng172)
	var n6_172: Dictionary = mk172.call()
	n6_172["angry"] = 1
	var bad6_172: Dictionary = game._update_npc_last_seen_v172(n6_172, 0.25, say172, walk172_true, rng172)
	var n7_172: Dictionary = mk172.call()
	n7_172["searchT"] = "bad"
	var bad7_172: Dictionary = game._update_npc_last_seen_v172(n7_172, 0.25, say172, walk172_true, rng172)
	var n8_172: Dictionary = mk172.call()
	n8_172["pa"] = "bad"
	var bad8_172: Dictionary = game._update_npc_last_seen_v172(n8_172, 0.25, say172, walk172_true, rng172)
	var n9_172: Dictionary = mk172.call()
	n9_172["face"] = "bad"
	var bad9_172: Dictionary = game._update_npc_last_seen_v172(n9_172, 0.25, say172, walk172_true, rng172)
	var n10_172: Dictionary = mk172.call()
	n10_172["searchDone"] = "bad"
	var bad10_172: Dictionary = game._update_npc_last_seen_v172(n10_172, 0.25, say172, walk172_true, rng172)
	var n11_172: Dictionary = mk172.call()
	n11_172["st"] = 5
	var bad11_172: Dictionary = game._update_npc_last_seen_v172(n11_172, 0.25, say172, walk172_true, rng172)
	var n12_172: Dictionary = mk172.call()
	n12_172["lastSeen"] = "bad"
	var bad12_172: Dictionary = game._update_npc_last_seen_v172(n12_172, 0.25, say172, walk172_true, rng172)
	var n13_172: Dictionary = mk172.call()
	n13_172["lastSeen"] = [10.0]
	var bad13_172: Dictionary = game._update_npc_last_seen_v172(n13_172, 0.25, say172, walk172_true, rng172)
	var n14_172: Dictionary = mk172.call()
	n14_172["lastSeen"] = ["bad", 2.0]
	var bad14_172: Dictionary = game._update_npc_last_seen_v172(n14_172, 0.25, say172, walk172_true, rng172)
	expect(bad1_172.is_empty() and bad2_172.is_empty() and bad3_172.is_empty() and bad4_172.is_empty() and bad5_172.is_empty() and bad6_172.is_empty() and bad7_172.is_empty() and bad8_172.is_empty() and bad9_172.is_empty() and bad10_172.is_empty() and bad11_172.is_empty() and bad12_172.is_empty() and bad13_172.is_empty() and bad14_172.is_empty() and sbad172.get("st", "missing") == null and sbad172.get("lastSeen", null) == [10.0, -4.0] and is_equal_approx(float(sbad172.get("searchT", -1.0)), 3.0) and log172.is_empty(), "updateNPC lastSeen invalid dt say walk rng guard angry searchT pa face searchDone st and point return empty with no writes or calls")
	var v13_172: Dictionary = mk172.call()
	rng_vals172.clear()
	rng_vals172.append("bad")
	rng_idx172[0] = 0
	log172.clear()
	var r13_172: Dictionary = game._update_npc_last_seen_v172(v13_172, 0.25, say172, walk172_true, rng172)
	expect(r13_172.is_empty() and is_equal_approx(float(v13_172.get("pa", -1.0)), 1.5707963267948966) and is_equal_approx(float(v13_172.get("face", -1.0)), 0.8) and v13_172.get("lastSeen", null) == [10.0, -4.0] and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25], ["rng"]], "updateNPC lastSeen invalid pattern draw returns empty at the call after the pa and face writes")
	var v14_172: Dictionary = mk172.call()
	rng_vals172.clear()
	rng_vals172.append(0.0)
	rng_vals172.append(0.75)
	rng_vals172.append("bad")
	rng_idx172[0] = 0
	log172.clear()
	var r14_172: Dictionary = game._update_npc_last_seen_v172(v14_172, 0.25, say172, walk172_true, rng172)
	expect(r14_172.is_empty() and is_equal_approx(float(v14_172.get("pa", -1.0)), 1.5707963267948966) and is_equal_approx(float(v14_172.get("face", -1.0)), 0.8) and v14_172.get("lastSeen", null) == [10.0, -4.0] and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25], ["rng"], ["rng"], ["rng"]], "updateNPC lastSeen invalid second offset draw returns empty at the call before the point assignment")
	var v15_172: Dictionary = mk172.call()
	v15_172.erase("pa")
	v15_172.erase("face")
	rng_vals172.clear()
	rng_vals172.append(0.0)
	rng_idx172[0] = 0
	log172.clear()
	var r15_172: Dictionary = game._update_npc_last_seen_v172(v15_172, 0.0, say172, walk172_true, rng172)
	expect(String(r15_172.get("branch", "")) == "search_arrived" and is_equal_approx(float(r15_172.get("search_t", -1.0)), 3.0) and is_equal_approx(float(r15_172.get("pa", -1.0)), 0.0) and is_equal_approx(float(r15_172.get("face", -1.0)), 0.0) and is_equal_approx(float(v15_172.get("pa", -1.0)), 0.0) and is_equal_approx(float(v15_172.get("face", -1.0)), 0.0) and r15_172.get("last_seen", null) == [10.0, -4.0] and int(r15_172.get("rng_calls", -1)) == 1 and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.0], ["rng"]], "updateNPC lastSeen guard with zero dt and absent pa and face still walks says eye draws once and writes zero pa and face")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_172: Dictionary = mk172.call()
	rng_vals172.clear()
	rng_vals172.append(0.99)
	rng_idx172[0] = 0
	log172.clear()
	var r16_172: Dictionary = game._update_npc_last_seen_v172(v16_172, 0.25, say172, walk172_true, rng172)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_172.get("branch", "")) == "search_arrived" and v16_172.get("lastSeen", null) == [10.0, -4.0] and log172 == [["say", "eye"], ["walk", 10.0, -4.0, 5.2, 0.25], ["rng"]], "updateNPC lastSeen guard exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 173 (#11 slice 65, slice 64 catch-up): source
	# part-001:3800-3810 civilian flee
	# branch of updateNPC over caller
	# records with caller say/walk/shout
	# counterparts. Guard-alert branch from
	# :3811, later branches, production
	# reads and wiring not migrated, no caller.
	var log173: Array = []
	var say173 := func(n173l, ch173l):
		log173.append(["say", ch173l])
	var walk173 := func(n173l, tx173l, tz173l, sp173l, dt173l):
		log173.append(["walk", tx173l, tz173l, sp173l, dt173l])
		return true
	var shout173 := func(n173l, sx173l, sz173l):
		log173.append(["shout", sx173l, sz173l])
	var mk173 := func():
		var v173: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "sleeping": true, "st": "idle", "shoutT": 0.0, "home": {"door": [20.0, 0.0]}, "L": {"npcs": [{"guard": true, "dead": false, "x": 30.0, "z": 0.0}, {"guard": true, "dead": true, "x": 3.0, "z": 0.0}, {"guard": false, "dead": false, "x": 2.0, "z": 0.0}]}}
		return v173
	var v1_173: Dictionary = mk173.call()
	log173.clear()
	var r1_173: Dictionary = game._update_npc_civilian_flee_v173(v1_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(String(r1_173.get("branch", "")) == "flee_home" and String(r1_173.get("st", "")) == "flee" and bool(r1_173.get("sleeping", true)) == false and bool(v1_173.get("sleeping", true)) == false and String(v1_173.get("st", "")) == "flee" and is_equal_approx(float(r1_173.get("shout_t", -1.0)), 8.0) and bool(r1_173.get("shout_fired", false)) == true and bool(r1_173.get("wolf_close", false)) == true and is_equal_approx(float(r1_173.get("td", -1.0)), 6.0) and is_equal_approx(float(r1_173.get("threat_x", 99.0)), -6.0) and is_equal_approx(float(r1_173.get("home_d", -1.0)), 20.0) and bool(r1_173.get("guard_found", false)) == true and int(r1_173.get("guard_index", -1)) == 0 and is_equal_approx(float(r1_173.get("guard_d", -1.0)), 30.0) and is_equal_approx(float(r1_173.get("walk_x", 99.0)), 20.0) and is_equal_approx(float(r1_173.get("walk_speed", -1.0)), 5.5) and int(r1_173.get("say_calls", -1)) == 1 and int(r1_173.get("walk_calls", -1)) == 1 and int(r1_173.get("shout_calls", -1)) == 1 and log173 == [["say", "fear"], ["shout", -6.0, 0.0], ["walk", 20.0, 0.0, 5.5, 0.25]], "updateNPC civilian flee wolf close shouts once and walks home past a farther living guard while dead and non-guard records are skipped")
	var v2_173: Dictionary = mk173.call()
	v2_173["shoutT"] = 5.0
	v2_173["L"] = {"npcs": [{"guard": true, "dead": false, "x": 10.0, "z": 0.0}]}
	log173.clear()
	var r2_173: Dictionary = game._update_npc_civilian_flee_v173(v2_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(String(r2_173.get("branch", "")) == "flee_guard" and is_equal_approx(float(r2_173.get("guard_d", -1.0)), 10.0) and is_equal_approx(float(r2_173.get("home_d", -1.0)), 20.0) and is_equal_approx(float(r2_173.get("walk_x", 99.0)), 10.0) and is_equal_approx(float(r2_173.get("walk_speed", -1.0)), 5.5) and bool(r2_173.get("shout_fired", true)) == false and is_equal_approx(float(r2_173.get("shout_t", -1.0)), 5.0) and bool(v2_173.get("sleeping", true)) == false and log173 == [["say", "fear"], ["walk", 10.0, 0.0, 5.5, 0.25]], "updateNPC civilian flee wolf close with a nearer living guard and positive shout timer walks to the guard with no shout")
	var v3_173: Dictionary = mk173.call()
	v3_173["shoutT"] = 5.0
	v3_173["L"] = {"npcs": [{"guard": true, "dead": false, "x": 54.0, "z": 0.0}]}
	v3_173["home"] = {"door": [41.0, 0.0]}
	log173.clear()
	var r3_173: Dictionary = game._update_npc_civilian_flee_v173(v3_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(String(r3_173.get("branch", "")) == "flee_guard" and bool(r3_173.get("guard_found", false)) == true and is_equal_approx(float(r3_173.get("guard_d", -1.0)), 54.0) and is_equal_approx(float(r3_173.get("home_d", -1.0)), 41.0) and is_equal_approx(float(r3_173.get("walk_x", 99.0)), 54.0) and int(r3_173.get("shout_calls", -1)) == 0 and log173 == [["say", "fear"], ["walk", 54.0, 0.0, 5.5, 0.25]], "updateNPC civilian flee wolf close walks to a guard at 54 when the door distance passes 40 even though the guard is farther than the door")
	var v4_173: Dictionary = mk173.call()
	v4_173["shoutT"] = 3.0
	v4_173["sleeping"] = false
	v4_173["L"] = {"npcs": [{"guard": true, "dead": false, "x": 100.0, "z": 0.0}]}
	v4_173["home"] = {"door": [1.0, 0.0]}
	log173.clear()
	var r4_173: Dictionary = game._update_npc_civilian_flee_v173(v4_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -5.0, "z": 0.0}, 5.0, say173, walk173, shout173)
	expect(String(r4_173.get("branch", "")) == "flee_hide" and bool(r4_173.get("sleeping", false)) == true and bool(v4_173.get("sleeping", false)) == true and bool(r4_173.get("guard_found", true)) == false and int(r4_173.get("guard_index", 0)) == -1 and is_equal_approx(float(r4_173.get("guard_d", -1.0)), 55.0) and is_equal_approx(float(r4_173.get("home_d", -1.0)), 1.0) and is_equal_approx(float(r4_173.get("td", -1.0)), 5.0) and int(r4_173.get("say_calls", -1)) == 2 and int(r4_173.get("walk_calls", -1)) == 0 and log173 == [["say", "fear"], ["say", null]], "updateNPC civilian flee wolf close at the door with no guard inside 55 hides asleep after fear with a null say and no walk")
	var v5_173: Dictionary = mk173.call()
	log173.clear()
	var r5_173: Dictionary = game._update_npc_civilian_flee_v173(v5_173, 0.25, {"x": 10.0, "z": 0.0}, true, true, null, 1000000000.0, say173, walk173, shout173)
	expect(String(r5_173.get("branch", "")) == "flee_player" and bool(r5_173.get("has_wolf", true)) == false and bool(r5_173.get("wolf_close", true)) == false and is_equal_approx(float(r5_173.get("td", -1.0)), 10.0) and is_equal_approx(float(r5_173.get("threat_x", 99.0)), 10.0) and is_equal_approx(float(r5_173.get("walk_x", 99.0)), -14.0) and is_equal_approx(float(r5_173.get("walk_speed", -1.0)), 6.0) and is_equal_approx(float(r5_173.get("guard_d", -1.0)), 30.0) and int(r5_173.get("shout_calls", -1)) == 0 and log173 == [["say", "fear"], ["walk", -14.0, 0.0, 6.0, 0.25]], "updateNPC civilian flee hostile seeing player with no wolf walks away from the player at speed 6 while the guard scan still reports the living guard")
	var v6_173: Dictionary = mk173.call()
	log173.clear()
	var r6_173: Dictionary = game._update_npc_civilian_flee_v173(v6_173, 0.25, {"x": 10.0, "z": 0.0}, true, true, {"x": 30.0, "z": 0.0}, 30.0, say173, walk173, shout173)
	expect(String(r6_173.get("branch", "")) == "flee_player" and bool(r6_173.get("has_wolf", false)) == true and bool(r6_173.get("wolf_close", true)) == false and is_equal_approx(float(r6_173.get("wolf_x", 99.0)), 30.0) and is_equal_approx(float(r6_173.get("threat_x", 99.0)), 10.0) and is_equal_approx(float(r6_173.get("td", -1.0)), 10.0) and is_equal_approx(float(r6_173.get("walk_x", 99.0)), -14.0) and int(r6_173.get("shout_calls", -1)) == 0 and log173 == [["say", "fear"], ["walk", -14.0, 0.0, 6.0, 0.25]], "updateNPC civilian flee hostile seeing player with a far wolf present uses the player as threat with no shout")
	var v7_173: Dictionary = mk173.call()
	log173.clear()
	var r7_173: Dictionary = game._update_npc_civilian_flee_v173(v7_173, 0.25, {"x": 10.0, "z": 0.0}, true, true, {"x": -16.0, "z": 0.0}, 16.0, say173, walk173, shout173)
	expect(String(r7_173.get("branch", "")) == "flee_player" and bool(r7_173.get("wolf_close", true)) == false and is_equal_approx(float(r7_173.get("wd", -1.0)), 16.0) and is_equal_approx(float(r7_173.get("td", -1.0)), 10.0) and int(r7_173.get("shout_calls", -1)) == 0 and log173 == [["say", "fear"], ["walk", -14.0, 0.0, 6.0, 0.25]], "updateNPC civilian flee at wolf distance exactly 16 is not wolf-close and flees the seeing hostile player with no shout")
	var v8_173: Dictionary = mk173.call()
	v8_173["guard"] = true
	log173.clear()
	var r8_173: Dictionary = game._update_npc_civilian_flee_v173(v8_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(String(r8_173.get("branch", "")) == "none" and bool(r8_173.get("guard", false)) == true and String(v8_173.get("st", "")) == "idle" and bool(v8_173.get("sleeping", false)) == true and is_equal_approx(float(r8_173.get("shout_t", -1.0)), 0.0) and is_equal_approx(float(r8_173.get("walk_speed", -1.0)), 0.0) and log173.is_empty(), "updateNPC civilian flee guard takes no branch even with a close wolf and writes nothing")
	var v9a_173: Dictionary = mk173.call()
	var v9b_173: Dictionary = mk173.call()
	var v9c_173: Dictionary = mk173.call()
	log173.clear()
	var r9a_173: Dictionary = game._update_npc_civilian_flee_v173(v9a_173, 0.25, {"x": 24.0, "z": 0.0}, true, true, null, 1000000000.0, say173, walk173, shout173)
	var r9b_173: Dictionary = game._update_npc_civilian_flee_v173(v9b_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -16.0, "z": 0.0}, 16.0, say173, walk173, shout173)
	var r9c_173: Dictionary = game._update_npc_civilian_flee_v173(v9c_173, 0.25, {"x": 10.0, "z": 0.0}, true, false, null, 1000000000.0, say173, walk173, shout173)
	expect(String(r9a_173.get("branch", "")) == "none" and String(r9b_173.get("branch", "")) == "none" and String(r9c_173.get("branch", "")) == "none" and is_equal_approx(float(r9a_173.get("d", -1.0)), 24.0) and String(v9a_173.get("st", "")) == "idle" and String(v9b_173.get("st", "")) == "idle" and String(v9c_173.get("st", "")) == "idle" and log173.is_empty(), "updateNPC civilian flee at player distance exactly 24 with a far wolf or without seeing takes no branch")
	var sbad173: Dictionary = mk173.call()
	log173.clear()
	var bad1_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, -0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var bad2_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, "bad", false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var bad3_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, 1, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var bad4_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, false, "bad", 6.0, say173, walk173, shout173)
	var bad5_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, -1.0, say173, walk173, shout173)
	var bad6_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0}, 6.0, say173, walk173, shout173)
	var bad7_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, Callable(), walk173, shout173)
	var bad8_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, Callable(), shout173)
	var bad9_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, Callable())
	var n10_173: Dictionary = mk173.call()
	n10_173["guard"] = "bad"
	var bad10_173: Dictionary = game._update_npc_civilian_flee_v173(n10_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var n11_173: Dictionary = mk173.call()
	n11_173["sleeping"] = 1
	var bad11_173: Dictionary = game._update_npc_civilian_flee_v173(n11_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var n12_173: Dictionary = mk173.call()
	n12_173["shoutT"] = "bad"
	var bad12_173: Dictionary = game._update_npc_civilian_flee_v173(n12_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var n13_173: Dictionary = mk173.call()
	n13_173["st"] = 5
	var bad13_173: Dictionary = game._update_npc_civilian_flee_v173(n13_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var n14_173: Dictionary = mk173.call()
	n14_173.erase("x")
	var bad14_173: Dictionary = game._update_npc_civilian_flee_v173(n14_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var bad15_173: Dictionary = game._update_npc_civilian_flee_v173(sbad173, 0.25, {"x": 10.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(bad1_173.is_empty() and bad2_173.is_empty() and bad3_173.is_empty() and bad4_173.is_empty() and bad5_173.is_empty() and bad6_173.is_empty() and bad7_173.is_empty() and bad8_173.is_empty() and bad9_173.is_empty() and bad10_173.is_empty() and bad11_173.is_empty() and bad12_173.is_empty() and bad13_173.is_empty() and bad14_173.is_empty() and bad15_173.is_empty() and String(sbad173.get("st", "")) == "idle" and bool(sbad173.get("sleeping", false)) == true and is_equal_approx(float(sbad173.get("shoutT", -1.0)), 0.0) and log173.is_empty(), "updateNPC civilian flee invalid dt hostile sees wolf wd missing wolf axis say walk shout guard sleeping shoutT st x and player z return empty with no writes or calls")
	var v11a_173: Dictionary = mk173.call()
	v11a_173.erase("L")
	var v11b_173: Dictionary = mk173.call()
	v11b_173["L"] = {"npcs": "bad"}
	var v11c_173: Dictionary = mk173.call()
	v11c_173["L"] = {"npcs": [{"guard": true, "dead": false, "z": 0.0}]}
	var v11d_173: Dictionary = mk173.call()
	v11d_173.erase("home")
	var v11e_173: Dictionary = mk173.call()
	v11e_173["home"] = {"door": [20.0]}
	var v11f_173: Dictionary = mk173.call()
	v11f_173["home"] = {"door": ["bad", 0.0]}
	log173.clear()
	var r11a_173: Dictionary = game._update_npc_civilian_flee_v173(v11a_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var r11b_173: Dictionary = game._update_npc_civilian_flee_v173(v11b_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var r11c_173: Dictionary = game._update_npc_civilian_flee_v173(v11c_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var r11d_173: Dictionary = game._update_npc_civilian_flee_v173(v11d_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var r11e_173: Dictionary = game._update_npc_civilian_flee_v173(v11e_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	var r11f_173: Dictionary = game._update_npc_civilian_flee_v173(v11f_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(r11a_173.is_empty() and r11b_173.is_empty() and r11c_173.is_empty() and r11d_173.is_empty() and r11e_173.is_empty() and r11f_173.is_empty() and String(v11a_173.get("st", "")) == "idle" and String(v11d_173.get("st", "")) == "idle" and bool(v11a_173.get("sleeping", false)) == true and bool(v11d_173.get("sleeping", false)) == true and log173.is_empty(), "updateNPC civilian flee on the gate with missing L bad npcs a living guard missing x missing home a short door or a bad door element returns empty before any write or call")
	var v12_173: Dictionary = {"x": 0.0, "z": 0.0}
	log173.clear()
	var r12_173: Dictionary = game._update_npc_civilian_flee_v173(v12_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, null, 1000000000.0, say173, walk173, shout173)
	expect(String(r12_173.get("branch", "")) == "none" and bool(r12_173.get("guard", true)) == false and bool(r12_173.get("has_wolf", true)) == false and bool(r12_173.get("wolf_close", true)) == false and is_equal_approx(float(r12_173.get("shout_t", -1.0)), 0.0) and bool(r12_173.get("sleeping", true)) == false and r12_173.get("st", "missing") == null and is_equal_approx(float(r12_173.get("td", -1.0)), 10.0) and is_equal_approx(float(r12_173.get("guard_d", -1.0)), 55.0) and v12_173.get("st", "missing") == "missing" and log173.is_empty(), "updateNPC civilian flee minimal record with absent guard sleeping shoutT and st reads false and zero and takes no branch")
	var v13_173: Dictionary = mk173.call()
	log173.clear()
	var r13_173: Dictionary = game._update_npc_civilian_flee_v173(v13_173, 0.25, {"x": 0.0, "z": 0.0}, true, true, null, 1000000000.0, say173, walk173, shout173)
	expect(String(r13_173.get("branch", "")) == "flee_player" and is_equal_approx(float(r13_173.get("d", -1.0)), 0.0) and is_equal_approx(float(r13_173.get("td", -1.0)), 1.0) and is_equal_approx(float(r13_173.get("walk_x", 99.0)), 0.0) and is_equal_approx(float(r13_173.get("walk_z", 99.0)), 0.0) and is_equal_approx(float(r13_173.get("walk_speed", -1.0)), 6.0) and log173 == [["say", "fear"], ["walk", 0.0, 0.0, 6.0, 0.25]], "updateNPC civilian flee hostile seeing player at zero distance uses threat distance one and walks to its own point at speed 6")
	var v14_173: Dictionary = mk173.call()
	v14_173["shoutT"] = 5.0
	v14_173["L"] = {"npcs": []}
	v14_173["home"] = {"door": [20, 0, 99]}
	log173.clear()
	var r14_173: Dictionary = game._update_npc_civilian_flee_v173(v14_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(String(r14_173.get("branch", "")) == "flee_home" and bool(r14_173.get("guard_found", true)) == false and is_equal_approx(float(r14_173.get("home_d", -1.0)), 20.0) and is_equal_approx(float(r14_173.get("walk_x", 99.0)), 20.0) and v14_173.get("home", null) == {"door": [20, 0, 99]} and log173 == [["say", "fear"], ["walk", 20.0, 0.0, 5.5, 0.25]], "updateNPC civilian flee wolf close with an empty npc list and a three element integer door walks home and preserves the door exactly")
	var v15_173: Dictionary = mk173.call()
	v15_173["shoutT"] = -2.0
	log173.clear()
	var r15_173: Dictionary = game._update_npc_civilian_flee_v173(v15_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	expect(String(r15_173.get("branch", "")) == "flee_home" and bool(r15_173.get("shout_fired", false)) == true and is_equal_approx(float(r15_173.get("shout_t", -1.0)), 8.0) and is_equal_approx(float(v15_173.get("shoutT", -1.0)), 8.0) and log173 == [["say", "fear"], ["shout", -6.0, 0.0], ["walk", 20.0, 0.0, 5.5, 0.25]], "updateNPC civilian flee wolf close with a negative shout timer still shouts once and resets it to 8")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_173: Dictionary = mk173.call()
	log173.clear()
	var r16_173: Dictionary = game._update_npc_civilian_flee_v173(v16_173, 0.25, {"x": 10.0, "z": 0.0}, false, false, {"x": -6.0, "z": 0.0}, 6.0, say173, walk173, shout173)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_173.get("branch", "")) == "flee_home" and is_equal_approx(float(v16_173.get("shoutT", -1.0)), 8.0) and log173 == [["say", "fear"], ["shout", -6.0, 0.0], ["walk", 20.0, 0.0, 5.5, 0.25]], "updateNPC civilian flee exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 174 (#11 slice 66): source
	# part-001:3811-3813 grouped
	# guard-alert, greet and active chat
	# branches of updateNPC over caller
	# records with caller say counterpart.
	# Default else from :3814, later
	# branches, production reads and wiring
	# not migrated, no caller.
	var log174: Array = []
	var say174 := func(n174l, ch174l):
		log174.append(["say", ch174l])
	var mk174 := func():
		var v174: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "guard": false, "sleeping": false, "st": "wander", "alertT": 0.0, "greet": 0.0, "heard": null, "chat": {"t": 1.0, "w": {"x": 0.0, "z": -5.0, "dead": false}}}
		return v174
	var v1_174: Dictionary = mk174.call()
	v1_174["guard"] = true
	v1_174["alertT"] = 2.0
	v1_174["greet"] = 3.0
	v1_174["heard"] = [0.0, 10.0]
	log174.clear()
	var r1_174: Dictionary = game._update_npc_alert_greet_chat_v174(v1_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r1_174.get("branch", "")) == "guard_alert" and String(r1_174.get("st", "")) == "idle" and String(v1_174.get("st", "")) == "idle" and is_equal_approx(float(r1_174.get("face", 99.0)), -3.14159265358979) and is_equal_approx(float(r1_174.get("face_x", 99.0)), 0.0) and is_equal_approx(float(r1_174.get("face_z", 99.0)), 10.0) and is_equal_approx(float(r1_174.get("alert_t", -1.0)), 2.0) and is_equal_approx(float(r1_174.get("greet", -1.0)), 3.0) and is_equal_approx(float(r1_174.get("chat_t", -1.0)), 1.0) and bool(r1_174.get("chat_cleared", true)) == false and v1_174.get("heard", null) == [0.0, 10.0] and int(r1_174.get("say_calls", -1)) == 1 and int(r1_174.get("face_to_calls", -1)) == 1 and log174 == [["say", "alert"]], "updateNPC guard alert with a heard point takes priority over greet and chat faces the heard point without clearing heard or decrementing any timer")
	var v2_174: Dictionary = mk174.call()
	v2_174["guard"] = true
	v2_174["alertT"] = 2.0
	log174.clear()
	var r2_174: Dictionary = game._update_npc_alert_greet_chat_v174(v2_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r2_174.get("branch", "")) == "guard_alert" and bool(r2_174.get("has_heard", true)) == false and r2_174.get("heard_x", "missing") == null and is_equal_approx(float(r2_174.get("face", 99.0)), -1.5707963267948966) and is_equal_approx(float(r2_174.get("face_x", 99.0)), 10.0) and is_equal_approx(float(r2_174.get("face_z", 99.0)), 0.0) and log174 == [["say", "alert"]], "updateNPC guard alert without a heard point faces the player")
	var v3_174: Dictionary = mk174.call()
	v3_174["greet"] = 1.0
	log174.clear()
	var r3_174: Dictionary = game._update_npc_alert_greet_chat_v174(v3_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r3_174.get("branch", "")) == "greet" and String(r3_174.get("st", "")) == "idle" and is_equal_approx(float(r3_174.get("greet", 99.0)), 0.75) and is_equal_approx(float(v3_174.get("greet", 99.0)), 0.75) and is_equal_approx(float(r3_174.get("chat_t", -1.0)), 1.0) and bool(r3_174.get("chat_cleared", true)) == false and is_equal_approx(float(r3_174.get("face", 99.0)), -1.5707963267948966) and log174 == [["say", "chat"]], "updateNPC greet decrements greet by dt faces the player and takes priority over an active chat")
	var v4_174: Dictionary = mk174.call()
	v4_174["face"] = 1.5707963267948966
	log174.clear()
	var r4_174: Dictionary = game._update_npc_alert_greet_chat_v174(v4_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r4_174.get("branch", "")) == "chat" and String(r4_174.get("st", "")) == "idle" and is_equal_approx(float(r4_174.get("chat_t", 99.0)), 0.75) and is_equal_approx(float(r4_174.get("face", 99.0)), 0.0) and is_equal_approx(float(r4_174.get("face_x", 99.0)), 0.0) and is_equal_approx(float(r4_174.get("face_z", 99.0)), -5.0) and bool(r4_174.get("chat_cleared", true)) == false and v4_174.get("chat", null) != null and log174 == [["say", "chat"]], "updateNPC active chat decrements chat t by dt faces the living partner and keeps the chat")
	var v5_174: Dictionary = mk174.call()
	v5_174["face"] = 1.5707963267948966
	v5_174["chat"] = {"t": 0.5, "w": {"x": 0.0, "z": -5.0, "dead": true}}
	log174.clear()
	var r5_174: Dictionary = game._update_npc_alert_greet_chat_v174(v5_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r5_174.get("branch", "")) == "chat" and is_equal_approx(float(r5_174.get("chat_t", 99.0)), 0.25) and bool(r5_174.get("has_chat", false)) == true and bool(r5_174.get("chat_w_dead", false)) == true and bool(r5_174.get("chat_cleared", false)) == true and is_equal_approx(float(r5_174.get("face", 99.0)), 0.0) and v5_174.has("chat") and v5_174["chat"] == null and log174 == [["say", "chat"]], "updateNPC active chat with a dead partner decrements and faces the partner then clears the chat")
	var v6_174: Dictionary = mk174.call()
	v6_174["guard"] = true
	v6_174["alertT"] = 2.0
	v6_174["greet"] = 3.0
	v6_174["sleeping"] = true
	v6_174["heard"] = [0.0, 10.0]
	log174.clear()
	var r6_174: Dictionary = game._update_npc_alert_greet_chat_v174(v6_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r6_174.get("branch", "")) == "none" and String(v6_174.get("st", "")) == "wander" and is_equal_approx(float(v6_174.get("greet", -1.0)), 3.0) and is_equal_approx(float(r6_174.get("chat_t", -1.0)), 1.0) and is_equal_approx(float(r6_174.get("face", 99.0)), 0.0) and int(r6_174.get("say_calls", -1)) == 0 and int(r6_174.get("face_to_calls", -1)) == 0 and log174.is_empty(), "updateNPC sleeping blocks guard alert greet and chat together with no writes or calls")
	var v7a_174: Dictionary = mk174.call()
	v7a_174["alertT"] = 2.0
	v7a_174["chat"] = null
	var v7b_174: Dictionary = mk174.call()
	v7b_174["guard"] = true
	v7b_174["chat"] = null
	var v7c_174: Dictionary = mk174.call()
	v7c_174["chat"] = {"t": 0.0, "w": {"x": 0.0, "z": -5.0, "dead": false}}
	var v7d_174: Dictionary = mk174.call()
	v7d_174.erase("chat")
	log174.clear()
	var r7a_174: Dictionary = game._update_npc_alert_greet_chat_v174(v7a_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var r7b_174: Dictionary = game._update_npc_alert_greet_chat_v174(v7b_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var r7c_174: Dictionary = game._update_npc_alert_greet_chat_v174(v7c_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var r7d_174: Dictionary = game._update_npc_alert_greet_chat_v174(v7d_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r7a_174.get("branch", "")) == "none" and String(r7b_174.get("branch", "")) == "none" and String(r7c_174.get("branch", "")) == "none" and String(r7d_174.get("branch", "")) == "none" and String(v7a_174.get("st", "")) == "wander" and String(v7b_174.get("st", "")) == "wander" and String(v7c_174.get("st", "")) == "wander" and String(v7d_174.get("st", "")) == "wander" and is_equal_approx(float(r7a_174.get("alert_t", -1.0)), 2.0) and log174.is_empty(), "updateNPC non guard alert guard with zero alert zero greet chat at zero and absent chat all take no branch")
	var sbad174: Dictionary = mk174.call()
	log174.clear()
	var bad1_174: Dictionary = game._update_npc_alert_greet_chat_v174(sbad174, -0.25, {"x": 10.0, "z": 0.0}, say174)
	var bad2_174: Dictionary = game._update_npc_alert_greet_chat_v174(sbad174, 0.25, {"x": 10.0, "z": 0.0}, Callable())
	var nbad3_174: Dictionary = mk174.call()
	nbad3_174.erase("face")
	var bad3_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad3_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad4_174: Dictionary = mk174.call()
	nbad4_174["alertT"] = "bad"
	var bad4_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad4_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad5_174: Dictionary = mk174.call()
	nbad5_174["greet"] = "bad"
	var bad5_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad5_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var bad6_174: Dictionary = game._update_npc_alert_greet_chat_v174(sbad174, 0.25, {"x": 10.0}, say174)
	expect(bad1_174.is_empty() and bad2_174.is_empty() and bad3_174.is_empty() and bad4_174.is_empty() and bad5_174.is_empty() and bad6_174.is_empty() and String(sbad174.get("st", "")) == "wander" and is_equal_approx(float(sbad174.get("alertT", 99.0)), 0.0) and log174.is_empty(), "updateNPC grouped invalid dt say missing face alertT greet and player z return empty with no writes or calls")
	var nbad7_174: Dictionary = mk174.call()
	nbad7_174["heard"] = "bad"
	var bad7_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad7_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad8_174: Dictionary = mk174.call()
	nbad8_174["heard"] = [1.0]
	var bad8_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad8_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad9_174: Dictionary = mk174.call()
	nbad9_174["heard"] = ["bad", 0.0]
	var bad9_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad9_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	log174.clear()
	expect(bad7_174.is_empty() and bad8_174.is_empty() and bad9_174.is_empty() and String(nbad7_174.get("st", "")) == "wander" and String(nbad8_174.get("st", "")) == "wander" and log174.is_empty(), "updateNPC grouped bad heard shape short heard and bad heard element return empty with no writes or calls")
	var nbad10_174: Dictionary = mk174.call()
	nbad10_174["chat"] = "bad"
	var bad10_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad10_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad11_174: Dictionary = mk174.call()
	nbad11_174["chat"] = {"t": "bad", "w": {"x": 0.0, "z": -5.0, "dead": false}}
	var bad11_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad11_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad12_174: Dictionary = mk174.call()
	nbad12_174["chat"] = {"t": 1.0}
	var bad12_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad12_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad13_174: Dictionary = mk174.call()
	nbad13_174["chat"] = {"t": 1.0, "w": {"z": -5.0, "dead": false}}
	var bad13_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad13_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad14_174: Dictionary = mk174.call()
	nbad14_174["chat"] = {"t": 1.0, "w": {"x": 0.0, "z": -5.0, "dead": "bad"}}
	var bad14_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad14_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	log174.clear()
	expect(bad10_174.is_empty() and bad11_174.is_empty() and bad12_174.is_empty() and bad13_174.is_empty() and bad14_174.is_empty() and String(nbad10_174.get("st", "")) == "wander" and log174.is_empty(), "updateNPC grouped bad chat bad chat t missing partner partner missing x and bad partner dead return empty with no writes or calls")
	var nbad15_174: Dictionary = mk174.call()
	nbad15_174["guard"] = "bad"
	var bad15_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad15_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad16_174: Dictionary = mk174.call()
	nbad16_174["sleeping"] = 1
	var bad16_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad16_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	var nbad17_174: Dictionary = mk174.call()
	nbad17_174["st"] = 5
	var bad17_174: Dictionary = game._update_npc_alert_greet_chat_v174(nbad17_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	log174.clear()
	expect(bad15_174.is_empty() and bad16_174.is_empty() and bad17_174.is_empty() and log174.is_empty(), "updateNPC grouped bad guard sleeping and st return empty with no writes or calls")
	var v12_174: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0}
	log174.clear()
	var r12_174: Dictionary = game._update_npc_alert_greet_chat_v174(v12_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r12_174.get("branch", "")) == "none" and bool(r12_174.get("guard", true)) == false and bool(r12_174.get("sleeping", true)) == false and is_equal_approx(float(r12_174.get("alert_t", 99.0)), 0.0) and is_equal_approx(float(r12_174.get("greet", 99.0)), 0.0) and bool(r12_174.get("has_heard", true)) == false and r12_174.get("heard_x", "missing") == null and bool(r12_174.get("has_chat", true)) == false and r12_174.get("chat_t", "missing") == null and bool(r12_174.get("chat_cleared", true)) == false and r12_174.get("st", "missing") == null and v12_174.get("st", "missing") == "missing" and is_equal_approx(float(r12_174.get("d", -1.0)), 10.0) and log174.is_empty(), "updateNPC grouped minimal record with absent guard sleeping timers heard chat and st reads defaults and takes no branch")
	var v13_174: Dictionary = mk174.call()
	v13_174["greet"] = 0.1
	v13_174["chat"] = null
	log174.clear()
	var r13_174: Dictionary = game._update_npc_alert_greet_chat_v174(v13_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r13_174.get("branch", "")) == "greet" and is_equal_approx(float(r13_174.get("greet", 99.0)), -0.15) and is_equal_approx(float(v13_174.get("greet", 99.0)), -0.15) and log174 == [["say", "chat"]], "updateNPC greet below dt still takes the branch and decrements past zero with no floor")
	var v14_174: Dictionary = mk174.call()
	v14_174["face"] = 1.5707963267948966
	v14_174["chat"] = {"t": 0.1, "w": {"x": 0.0, "z": -5.0, "dead": false}}
	log174.clear()
	var r14_174: Dictionary = game._update_npc_alert_greet_chat_v174(v14_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r14_174.get("branch", "")) == "chat" and is_equal_approx(float(r14_174.get("chat_t", 99.0)), -0.15) and bool(r14_174.get("chat_cleared", true)) == false and v14_174.get("chat", null) != null and log174 == [["say", "chat"]], "updateNPC active chat below dt still takes the branch decrements past zero and keeps a living partner chat")
	var v15_174: Dictionary = mk174.call()
	v15_174["guard"] = true
	v15_174["alertT"] = 2.0
	v15_174["face"] = 0.7
	v15_174["heard"] = [0.0, 10.0]
	log174.clear()
	var r15_174: Dictionary = game._update_npc_alert_greet_chat_v174(v15_174, 0.0, {"x": 10.0, "z": 0.0}, say174)
	expect(String(r15_174.get("branch", "")) == "guard_alert" and String(r15_174.get("st", "")) == "idle" and is_equal_approx(float(r15_174.get("face", 99.0)), 0.7) and is_equal_approx(float(v15_174.get("face", 99.0)), 0.7) and int(r15_174.get("face_to_calls", -1)) == 1 and log174 == [["say", "alert"]], "updateNPC guard alert at zero dt still says alert and sets idle with the face unchanged")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v16_174: Dictionary = mk174.call()
	v16_174["greet"] = 1.0
	log174.clear()
	var r16_174: Dictionary = game._update_npc_alert_greet_chat_v174(v16_174, 0.25, {"x": 10.0, "z": 0.0}, say174)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r16_174.get("branch", "")) == "greet" and is_equal_approx(float(v16_174.get("greet", 99.0)), 0.75) and log174 == [["say", "chat"]], "updateNPC grouped exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 175 (#11 slice 67): source
	# part-001:3814-3821 default else part A
	# sleeping reset, adjacent chat start,
	# speed and arrived computation and
	# rest arrival sleep over caller records
	# with caller walk and rng counterparts.
	# Poi dwell, facing, arrived work idle
	# wander and cart say from :3822, later
	# branches, production reads and wiring
	# not migrated, no caller.
	var log175: Array = []
	var rngq175: Array = []
	var walkret175: Array = [false]
	var walk175 := func(n175l, wx175l, wz175l, wsp175l, wdt175l):
		log175.append(["walk", wx175l, wz175l, wsp175l, wdt175l])
		return bool(walkret175[0])
	var walkbad175 := func(n175l, wx175l, wz175l, wsp175l, wdt175l):
		log175.append(["walk", wx175l, wz175l, wsp175l, wdt175l])
		return "bad"
	var rng175 := func():
		if rngq175.is_empty():
			return null
		return rngq175.pop_front()
	var rngbad175 := func():
		return 2.0
	var mk175 := func():
		var v175: Dictionary = {"x": 0.0, "z": 0.0, "guard": false, "sleeping": false, "fk37": 0, "chatCd": 0.0, "stillT": 0.0, "chat": null, "gm": null, "L": {"npcs": []}}
		return v175
	var partner175 := func(px175, pz175):
		var p175: Dictionary = {"x": px175, "z": pz175, "dead": false, "sleeping": false, "chat": null, "chatCd": 0.0, "talking": false, "fk37": 0}
		return p175
	var v1_175: Dictionary = mk175.call()
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var r1_175: Dictionary = game._update_npc_default_a_v175(v1_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	expect(String(r1_175.get("branch", "")) == "awake" and bool(r1_175.get("walked", false)) == true and bool(r1_175.get("arrived", true)) == false and is_equal_approx(float(r1_175.get("speed", -1.0)), 2.2) and is_equal_approx(float(r1_175.get("walk_x", -1.0)), 10.0) and is_equal_approx(float(r1_175.get("walk_z", -1.0)), 0.0) and int(r1_175.get("walk_calls", -1)) == 1 and int(r1_175.get("rng_calls", -1)) == 0 and bool(r1_175.get("chat_started", true)) == false and int(r1_175.get("chat_index", -9)) == -1 and r1_175.get("chat_t", "missing") == null and bool(r1_175.get("sleeping", true)) == false and bool(r1_175.get("sleeping_reset", true)) == false and log175 == [["walk", 10.0, 0.0, 2.2, 0.25]], "updateNPC default part A awake civilian walks at base speed 2.2 with no chat candidate and no rng draw")
	var v2_175: Dictionary = mk175.call()
	v2_175["sleeping"] = true
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var r2_175: Dictionary = game._update_npc_default_a_v175(v2_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	expect(String(r2_175.get("branch", "")) == "awake" and bool(r2_175.get("sleeping_reset", false)) == true and bool(r2_175.get("sleeping", true)) == false and bool(v2_175.get("sleeping", true)) == false and int(r2_175.get("walk_calls", -1)) == 1 and log175 == [["walk", 10.0, 0.0, 2.2, 0.25]], "updateNPC default part A sleeping without rest resets sleeping and then walks")
	var v3_175: Dictionary = mk175.call()
	v3_175["sleeping"] = true
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var r3_175: Dictionary = game._update_npc_default_a_v175(v3_175, 0.25, [10.0, 0.0, "sleep"], true, 0.0, 0.0, walk175, rng175)
	expect(String(r3_175.get("branch", "")) == "sleeping_held" and bool(r3_175.get("sleeping_reset", true)) == false and bool(r3_175.get("sleeping", false)) == true and bool(v3_175.get("sleeping", false)) == true and bool(r3_175.get("walked", true)) == false and int(r3_175.get("walk_calls", -1)) == 0 and int(r3_175.get("rng_calls", -1)) == 0 and is_equal_approx(float(r3_175.get("speed", -1.0)), 0.0) and log175.is_empty(), "updateNPC default part A sleeping with rest stays held with no walk and no rng")
	var v4_175: Dictionary = mk175.call()
	log175.clear()
	rngq175.clear()
	walkret175[0] = true
	var r4_175: Dictionary = game._update_npc_default_a_v175(v4_175, 0.25, [10.0, 0.0, "sleep"], true, 0.0, 0.0, walk175, rng175)
	expect(String(r4_175.get("branch", "")) == "awake" and bool(r4_175.get("arrived", false)) == true and bool(r4_175.get("sleeping", false)) == true and bool(v4_175.get("sleeping", false)) == true and int(r4_175.get("walk_calls", -1)) == 1, "updateNPC default part A rest with arrived walk sets sleeping after the walk")
	var v5_175: Dictionary = mk175.call()
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var r5_175: Dictionary = game._update_npc_default_a_v175(v5_175, 0.25, [10.0, 0.0, "sleep"], true, 0.0, 0.0, walk175, rng175)
	expect(bool(r5_175.get("arrived", true)) == false and bool(r5_175.get("sleeping", true)) == false and bool(v5_175.get("sleeping", true)) == false and int(r5_175.get("walk_calls", -1)) == 1, "updateNPC default part A rest without arrival keeps sleeping false")
	var s1_175: Dictionary = mk175.call()
	s1_175["guard"] = true
	s1_175["gm"] = {"grd": true}
	var s2_175: Dictionary = mk175.call()
	s2_175["guard"] = true
	var s3_175: Dictionary = mk175.call()
	var s4_175: Dictionary = mk175.call()
	var s5_175: Dictionary = mk175.call()
	var s6_175: Dictionary = mk175.call()
	s6_175["guard"] = true
	s6_175["gm"] = {"grd": false}
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var rs1_175: Dictionary = game._update_npc_default_a_v175(s1_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var rs2_175: Dictionary = game._update_npc_default_a_v175(s2_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var rs3_175: Dictionary = game._update_npc_default_a_v175(s3_175, 0.25, [10.0, 0.0, "wander"], false, 0.3, 0.0, walk175, rng175)
	var rs4_175: Dictionary = game._update_npc_default_a_v175(s4_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.9, walk175, rng175)
	var rs5_175: Dictionary = game._update_npc_default_a_v175(s5_175, 0.25, [10.0, 0.0, "wander"], false, 0.2, 0.5, walk175, rng175)
	var rs6_175: Dictionary = game._update_npc_default_a_v175(s6_175, 0.25, [10.0, 0.0, "wander"], false, 0.3, 0.9, walk175, rng175)
	expect(is_equal_approx(float(rs1_175.get("speed", -1.0)), 1.8) and is_equal_approx(float(rs2_175.get("speed", -1.0)), 2.8) and is_equal_approx(float(rs3_175.get("speed", -1.0)), 2.97) and is_equal_approx(float(rs4_175.get("speed", -1.0)), 2.024) and is_equal_approx(float(rs5_175.get("speed", -1.0)), 2.2) and is_equal_approx(float(rs6_175.get("speed", -1.0)), 3.4776), "updateNPC default part A speeds guard grd 1.8 guard plain 2.8 rain and night factors with exact 0.2 and 0.5 boundaries unscaled")
	var f1_175: Dictionary = mk175.call()
	f1_175["fk37"] = 2
	var f2_175: Dictionary = mk175.call()
	f2_175["fk37"] = 1
	var fp_175: Dictionary = partner175.call(3.0, 0.0)
	f2_175["L"] = {"npcs": [fp_175]}
	log175.clear()
	rngq175.assign([0.0, 0.0])
	walkret175[0] = false
	var rf1_175: Dictionary = game._update_npc_default_a_v175(f1_175, 0.25, [10.0, 0.0, "wander"], false, 1.0, 1.0, walk175, rng175)
	var rf2_175: Dictionary = game._update_npc_default_a_v175(f2_175, 0.25, [10.0, 0.0, "wander"], false, 1.0, 1.0, walk175, rng175)
	expect(is_equal_approx(float(rf1_175.get("speed", -1.0)), 1.2) and is_equal_approx(float(rf2_175.get("speed", -1.0)), 1.2) and int(rf2_175.get("rng_calls", -1)) == 0 and bool(rf2_175.get("chat_started", true)) == false, "updateNPC default part A fk37 truthy speed is unscaled 1.2 and fk37 one blocks the chat start scan")
	var v8_175: Dictionary = mk175.call()
	var p8_175: Dictionary = partner175.call(3.0, 0.0)
	v8_175["L"] = {"npcs": [v8_175, p8_175]}
	log175.clear()
	rngq175.assign([0.1, 0.4])
	walkret175[0] = false
	var r8_175: Dictionary = game._update_npc_default_a_v175(v8_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var chat8_175 = v8_175.get("chat", null)
	var pchat8_175 = p8_175.get("chat", null)
	expect(bool(r8_175.get("chat_started", false)) == true and int(r8_175.get("chat_index", -1)) == 1 and is_equal_approx(float(r8_175.get("chat_t", -1.0)), 4.0) and is_equal_approx(float(r8_175.get("partner_x", -1.0)), 3.0) and int(r8_175.get("rng_calls", -1)) == 2 and int(r8_175.get("walk_calls", -1)) == 1 and chat8_175 != null and is_equal_approx(float(chat8_175.get("t", -1.0)), 4.0) and chat8_175.get("w", null) == p8_175 and pchat8_175 != null and is_equal_approx(float(pchat8_175.get("t", -1.0)), 4.0) and pchat8_175.get("w", null) == v8_175, "updateNPC default part A adjacent partner chat starts with reciprocal chats at t 4.0 after skipping self then still walks")
	var v9_175: Dictionary = mk175.call()
	var pa9_175: Dictionary = partner175.call(3.0, 0.0)
	var pb9_175: Dictionary = partner175.call(4.0, 0.0)
	v9_175["L"] = {"npcs": [pa9_175, pb9_175]}
	log175.clear()
	rngq175.assign([0.9, 0.0, 0.5])
	walkret175[0] = false
	var r9_175: Dictionary = game._update_npc_default_a_v175(v9_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	expect(bool(r9_175.get("chat_started", false)) == true and int(r9_175.get("chat_index", -1)) == 1 and is_equal_approx(float(r9_175.get("chat_t", -1.0)), 4.25) and int(r9_175.get("rng_calls", -1)) == 3 and pa9_175.get("chat", null) == null and pb9_175.get("chat", null) != null, "updateNPC default part A failed pattern draw continues to the next partner and starts there at t 4.25")
	var ga_175: Dictionary = mk175.call()
	ga_175["chat"] = {"t": 1.0, "w": {"x": 1.0, "z": 0.0, "dead": false}}
	ga_175["L"] = {"npcs": [partner175.call(3.0, 0.0)]}
	var gb_175: Dictionary = mk175.call()
	gb_175["chatCd"] = 0.5
	gb_175["L"] = {"npcs": [partner175.call(3.0, 0.0)]}
	var gc_175: Dictionary = mk175.call()
	gc_175["stillT"] = 1.5
	gc_175["L"] = {"npcs": [partner175.call(3.0, 0.0)]}
	var gd_175: Dictionary = mk175.call()
	gd_175["L"] = {"npcs": [partner175.call(3.0, 0.0)]}
	var ge_175: Dictionary = mk175.call()
	ge_175["L"] = {"npcs": [partner175.call(3.0, 0.0)]}
	log175.clear()
	rngq175.assign([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	walkret175[0] = false
	var rga_175: Dictionary = game._update_npc_default_a_v175(ga_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var rgb_175: Dictionary = game._update_npc_default_a_v175(gb_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var rgc_175: Dictionary = game._update_npc_default_a_v175(gc_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var rgd_175: Dictionary = game._update_npc_default_a_v175(gd_175, 0.25, [10.0, 0.0, "sleep"], false, 0.0, 0.0, walk175, rng175)
	var rge_175: Dictionary = game._update_npc_default_a_v175(ge_175, 0.25, [10.0, 0.0, "work"], false, 0.0, 0.0, walk175, rng175)
	expect(bool(rga_175.get("chat_started", true)) == false and bool(rgb_175.get("chat_started", true)) == false and bool(rgc_175.get("chat_started", true)) == false and bool(rgd_175.get("chat_started", true)) == false and bool(rge_175.get("chat_started", true)) == false and int(rga_175.get("rng_calls", -1)) == 0 and int(rgb_175.get("rng_calls", -1)) == 0 and int(rgc_175.get("rng_calls", -1)) == 0 and int(rgd_175.get("rng_calls", -1)) == 0 and int(rge_175.get("rng_calls", -1)) == 0 and int(rga_175.get("walk_calls", -1)) == 1 and int(rge_175.get("walk_calls", -1)) == 1, "updateNPC default part A outer gates existing chat positive chatCd stillT 1.5 and non listed kinds block the scan while the walk still runs")
	var v11_175: Dictionary = mk175.call()
	v11_175["stillT"] = 1.49
	var p11_175: Dictionary = partner175.call(3.0, 0.0)
	v11_175["L"] = {"npcs": [p11_175]}
	log175.clear()
	rngq175.assign([0.0, 0.0])
	walkret175[0] = false
	var r11_175: Dictionary = game._update_npc_default_a_v175(v11_175, 0.25, [10.0, 0.0, "poi"], false, 0.0, 0.0, walk175, rng175)
	expect(bool(r11_175.get("chat_started", false)) == true and int(r11_175.get("chat_index", -1)) == 0 and is_equal_approx(float(r11_175.get("chat_t", -1.0)), 3.0) and int(r11_175.get("rng_calls", -1)) == 2, "updateNPC default part A stillT below 1.5 with poi kind starts the chat at t 3.0")
	var v12_175: Dictionary = mk175.call()
	var q0_175: Dictionary = partner175.call(3.0, 0.0)
	q0_175["dead"] = true
	var q1_175: Dictionary = partner175.call(3.0, 0.0)
	q1_175["sleeping"] = true
	var q2_175: Dictionary = partner175.call(3.0, 0.0)
	q2_175["chat"] = {"t": 1.0, "w": {"x": 0.0, "z": 0.0}}
	var q3_175: Dictionary = partner175.call(3.0, 0.0)
	q3_175["chatCd"] = 0.5
	var q4_175: Dictionary = partner175.call(3.0, 0.0)
	q4_175["talking"] = true
	var q5_175: Dictionary = partner175.call(3.0, 0.0)
	q5_175["fk37"] = 1
	var q6_175: Dictionary = partner175.call(5.0, 0.0)
	var q7_175: Dictionary = {"z": 0.0, "dead": false, "sleeping": false, "chat": null, "chatCd": 0.0, "talking": false, "fk37": 0}
	var q8_175: Dictionary = partner175.call(3.0, 0.0)
	v12_175["L"] = {"npcs": [q0_175, q1_175, q2_175, q3_175, q4_175, q5_175, q6_175, q7_175, q8_175]}
	log175.clear()
	rngq175.assign([0.0, 0.2])
	walkret175[0] = false
	var r12_175: Dictionary = game._update_npc_default_a_v175(v12_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	expect(bool(r12_175.get("chat_started", false)) == true and int(r12_175.get("chat_index", -1)) == 8 and is_equal_approx(float(r12_175.get("chat_t", -1.0)), 3.5) and int(r12_175.get("rng_calls", -1)) == 2 and q7_175.get("chat", null) == null, "updateNPC default part A partner filters dead sleeping chatting cooling talking fk37 one distance 5 and missing x skip with no draw until the valid partner")
	var v13_175: Dictionary = mk175.call()
	var p13_175: Dictionary = partner175.call(3.0, 0.0)
	v13_175["L"] = {"npcs": [p13_175]}
	log175.clear()
	rngq175.assign([0.0])
	walkret175[0] = false
	var r13_175: Dictionary = game._update_npc_default_a_v175(v13_175, 0.0, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	expect(bool(r13_175.get("chat_started", true)) == false and int(r13_175.get("rng_calls", -1)) == 1 and int(r13_175.get("walk_calls", -1)) == 1 and log175 == [["walk", 10.0, 0.0, 2.2, 0.0]], "updateNPC default part A zero dt still consumes the pattern draw for a nearby partner but never starts")
	var sbad175: Dictionary = mk175.call()
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var bad1_175: Dictionary = game._update_npc_default_a_v175(sbad175, -0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad2_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0], false, 0.0, 0.0, walk175, rng175)
	var bad3_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0, 5], false, 0.0, 0.0, walk175, rng175)
	var bad4_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0, "wander"], "bad", 0.0, 0.0, walk175, rng175)
	var bad5_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0, "wander"], false, "bad", 0.0, walk175, rng175)
	var bad6_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0, "wander"], false, 0.0, "bad", walk175, rng175)
	var bad7_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, Callable(), rng175)
	var bad8_175: Dictionary = game._update_npc_default_a_v175(sbad175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, Callable())
	expect(bad1_175.is_empty() and bad2_175.is_empty() and bad3_175.is_empty() and bad4_175.is_empty() and bad5_175.is_empty() and bad6_175.is_empty() and bad7_175.is_empty() and bad8_175.is_empty() and bool(sbad175.get("sleeping", true)) == false and log175.is_empty(), "updateNPC default part A invalid dt gl rest rain night walk and rng return empty with no writes or calls")
	var nb1_175: Dictionary = mk175.call()
	nb1_175["guard"] = "bad"
	var nb2_175: Dictionary = mk175.call()
	nb2_175["sleeping"] = 1
	var nb3_175: Dictionary = mk175.call()
	nb3_175["fk37"] = "bad"
	var nb4_175: Dictionary = mk175.call()
	nb4_175["chatCd"] = "bad"
	var nb5_175: Dictionary = mk175.call()
	nb5_175["stillT"] = "bad"
	var nb6_175: Dictionary = mk175.call()
	nb6_175["chat"] = "bad"
	var nb7_175: Dictionary = mk175.call()
	nb7_175["gm"] = "bad"
	var nb8_175: Dictionary = mk175.call()
	nb8_175["gm"] = {"grd": "bad"}
	var nb9_175: Dictionary = mk175.call()
	nb9_175["L"] = "bad"
	var nb10_175: Dictionary = mk175.call()
	nb10_175["L"] = {"npcs": "bad"}
	var nb11_175: Dictionary = mk175.call()
	nb11_175["L"] = {"npcs": ["bad"]}
	var nb12_175: Dictionary = mk175.call()
	var nq12_175: Dictionary = partner175.call(3.0, 0.0)
	nq12_175["dead"] = "bad"
	nb12_175["L"] = {"npcs": [nq12_175]}
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var bad9_175: Dictionary = game._update_npc_default_a_v175(nb1_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad10_175: Dictionary = game._update_npc_default_a_v175(nb2_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad11_175: Dictionary = game._update_npc_default_a_v175(nb3_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad12_175: Dictionary = game._update_npc_default_a_v175(nb4_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad13_175: Dictionary = game._update_npc_default_a_v175(nb5_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad14_175: Dictionary = game._update_npc_default_a_v175(nb6_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad15_175: Dictionary = game._update_npc_default_a_v175(nb7_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad16_175: Dictionary = game._update_npc_default_a_v175(nb8_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad17_175: Dictionary = game._update_npc_default_a_v175(nb9_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad18_175: Dictionary = game._update_npc_default_a_v175(nb10_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad19_175: Dictionary = game._update_npc_default_a_v175(nb11_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var bad20_175: Dictionary = game._update_npc_default_a_v175(nb12_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	expect(bad9_175.is_empty() and bad10_175.is_empty() and bad11_175.is_empty() and bad12_175.is_empty() and bad13_175.is_empty() and bad14_175.is_empty() and bad15_175.is_empty() and bad16_175.is_empty() and bad17_175.is_empty() and bad18_175.is_empty() and bad19_175.is_empty() and bad20_175.is_empty() and log175.is_empty(), "updateNPC default part A invalid record fields gm L npcs and partner fields return empty with no writes or calls")
	var v15a_175: Dictionary = mk175.call()
	v15a_175["sleeping"] = true
	log175.clear()
	rngq175.clear()
	var r15a_175: Dictionary = game._update_npc_default_a_v175(v15a_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walkbad175, rng175)
	var v15b_175: Dictionary = mk175.call()
	v15b_175["sleeping"] = true
	var p15b_175: Dictionary = partner175.call(3.0, 0.0)
	v15b_175["L"] = {"npcs": [p15b_175]}
	log175.clear()
	walkret175[0] = false
	var r15b_175: Dictionary = game._update_npc_default_a_v175(v15b_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rngbad175)
	expect(r15a_175.is_empty() and bool(v15a_175.get("sleeping", true)) == false and r15b_175.is_empty() and bool(v15b_175.get("sleeping", true)) == false and v15b_175.get("chat", null) == null and p15b_175.get("chat", null) == null, "updateNPC default part A non boolean walk return and out of range rng draw return empty at the call position after the sleeping reset write")
	var v16_175: Dictionary = {"x": 0.0, "z": 0.0}
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var r16_175: Dictionary = game._update_npc_default_a_v175(v16_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	var v16b_175: Dictionary = {"x": 0.0, "z": 0.0}
	walkret175[0] = true
	var r16b_175: Dictionary = game._update_npc_default_a_v175(v16b_175, 0.25, [10.0, 0.0, "sleep"], true, 0.0, 0.0, walk175, rng175)
	expect(String(r16_175.get("branch", "")) == "awake" and bool(r16_175.get("guard", true)) == false and is_equal_approx(float(r16_175.get("fk37", -1.0)), 0.0) and is_equal_approx(float(r16_175.get("chat_cd", -1.0)), 0.0) and is_equal_approx(float(r16_175.get("still_t", -1.0)), 0.0) and bool(r16_175.get("has_chat", true)) == false and is_equal_approx(float(r16_175.get("speed", -1.0)), 2.2) and v16_175.get("sleeping", "missing") == "missing" and v16_175.get("chat", "missing") == "missing" and bool(r16b_175.get("sleeping", false)) == true and bool(v16b_175.get("sleeping", false)) == true, "updateNPC default part A minimal record reads absent guard fk37 timers chat and gm as defaults and rest arrival writes sleeping")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v17_175: Dictionary = mk175.call()
	log175.clear()
	rngq175.clear()
	walkret175[0] = false
	var r17_175: Dictionary = game._update_npc_default_a_v175(v17_175, 0.25, [10.0, 0.0, "wander"], false, 0.0, 0.0, walk175, rng175)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r17_175.get("branch", "")) == "awake" and is_equal_approx(float(r17_175.get("speed", -1.0)), 2.2) and log175 == [["walk", 10.0, 0.0, 2.2, 0.25]], "updateNPC default part A exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 176 (#11 slice 68): source
	# part-001:3822-3824 default else part B
	# poi dwell, facing toward gl3 and
	# arrived work idle wander state with
	# cart say over caller records with
	# caller rng and say counterparts.
	# Stuck epilogue from :3827, later
	# branches, production reads and wiring
	# not migrated, no caller.
	var log176: Array = []
	var rngq176: Array = []
	var say176 := func(n176l, key176l):
		log176.append(["say", key176l])
	var rng176 := func():
		if rngq176.is_empty():
			return null
		return rngq176.pop_front()
	var mk176 := func():
		var v176: Dictionary = {"x": 0.0, "z": 0.0, "face": 0.0, "st": "wander", "atP": false, "dwell": 0.0, "poi": null}
		return v176
	var v1_176: Dictionary = mk176.call()
	v1_176["poi"] = {"type": "field"}
	log176.clear()
	rngq176.assign([0.5])
	var r1_176: Dictionary = game._update_npc_default_b_v176(v1_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(String(r1_176.get("branch", "")) == "default_b" and String(r1_176.get("gl_kind", "")) == "poi" and bool(r1_176.get("arrived", false)) == true and bool(r1_176.get("dwell_started", false)) == true and bool(r1_176.get("dwell_expired", true)) == false and is_equal_approx(float(r1_176.get("dwell_before", -1.0)), 0.0) and is_equal_approx(float(r1_176.get("dwell", -1.0)), 3.5) and is_equal_approx(float(v1_176.get("dwell", -1.0)), 3.5) and bool(r1_176.get("at_p", false)) == true and bool(v1_176.get("atP", false)) == true and bool(r1_176.get("poi_present", false)) == true and String(r1_176.get("poi_type", "")) == "field" and String(r1_176.get("st", "")) == "work" and String(v1_176.get("st", "")) == "work" and r1_176.get("say_key", "missing") == null and int(r1_176.get("rng_calls", -1)) == 1 and int(r1_176.get("say_calls", -1)) == 1 and bool(r1_176.get("has_face_target", true)) == false and r1_176.get("face_target", "missing") == null and bool(r1_176.get("face_changed", true)) == false and is_equal_approx(float(r1_176.get("face", 99.0)), 0.0) and log176 == [["say", null]], "updateNPC default part B arrived poi starts dwell at 2 plus draw times 3.5 decrements it works a field poi and says null with no face target")
	var v2_176: Dictionary = mk176.call()
	v2_176["poi"] = {"type": "wood"}
	v2_176["atP"] = true
	v2_176["dwell"] = 1.0
	log176.clear()
	rngq176.assign([])
	var r2_176: Dictionary = game._update_npc_default_b_v176(v2_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(bool(r2_176.get("dwell_started", true)) == false and bool(r2_176.get("dwell_expired", true)) == false and is_equal_approx(float(r2_176.get("dwell_before", -1.0)), 1.0) and is_equal_approx(float(r2_176.get("dwell", -1.0)), 0.75) and bool(v2_176.get("atP", false)) == true and String(r2_176.get("poi_type", "")) == "wood" and String(r2_176.get("st", "")) == "work" and int(r2_176.get("rng_calls", -1)) == 0 and log176 == [["say", null]], "updateNPC default part B arrived poi already at the point decrements dwell with no draw and stays work on wood")
	var v3_176: Dictionary = mk176.call()
	v3_176["poi"] = {"type": "field"}
	v3_176["atP"] = true
	v3_176["dwell"] = 0.25
	log176.clear()
	rngq176.assign([])
	var r3_176: Dictionary = game._update_npc_default_b_v176(v3_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(is_equal_approx(float(r3_176.get("dwell", -1.0)), 0.0) and bool(r3_176.get("dwell_expired", false)) == true and bool(r3_176.get("at_p", true)) == false and bool(v3_176.get("atP", true)) == false and bool(r3_176.get("poi_present", true)) == false and String(r3_176.get("poi_type", "missing")) == "" and v3_176.get("poi", null) == null and String(r3_176.get("st", "")) == "idle" and r3_176.get("say_key", "missing") == null and log176 == [["say", null]], "updateNPC default part B dwell reaching zero clears poi and atP before the state so a field poi ends idle not work")
	var v4_176: Dictionary = mk176.call()
	v4_176["poi"] = {"type": "stall"}
	log176.clear()
	rngq176.assign([0.0])
	var r4_176: Dictionary = game._update_npc_default_b_v176(v4_176, 2.5, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(bool(r4_176.get("dwell_started", false)) == true and is_equal_approx(float(r4_176.get("dwell", -1.0)), -0.5) and bool(r4_176.get("dwell_expired", false)) == true and bool(r4_176.get("poi_present", true)) == false and v4_176.get("poi", null) == null and String(r4_176.get("st", "")) == "idle" and r4_176.get("say_key", "missing") == null and int(r4_176.get("rng_calls", -1)) == 1 and log176 == [["say", null]], "updateNPC default part B a fresh dwell expiring in the same call clears the stall poi before the say so no cart is said")
	var v5_176: Dictionary = mk176.call()
	v5_176["poi"] = {"type": "field"}
	v5_176["atP"] = true
	v5_176["dwell"] = 2.0
	v5_176["face"] = 0.7
	log176.clear()
	rngq176.assign([0.5])
	var r5_176: Dictionary = game._update_npc_default_b_v176(v5_176, 0.25, [10.0, 0.0, "poi", 1.0], false, rng176, say176)
	expect(bool(r5_176.get("arrived", true)) == false and bool(r5_176.get("at_p", true)) == false and bool(v5_176.get("atP", true)) == false and is_equal_approx(float(r5_176.get("dwell", -1.0)), 2.0) and is_equal_approx(float(v5_176.get("dwell", -1.0)), 2.0) and bool(r5_176.get("poi_present", false)) == true and String(r5_176.get("poi_type", "")) == "field" and bool(r5_176.get("face_changed", true)) == false and is_equal_approx(float(r5_176.get("face", 99.0)), 0.7) and is_equal_approx(float(v5_176.get("face", 99.0)), 0.7) and String(r5_176.get("st", "")) == "wander" and int(r5_176.get("rng_calls", -1)) == 0 and log176 == [["say", null]], "updateNPC default part B poi without arrival clears atP only keeps dwell and poi does not face and wanders")
	var v6_176: Dictionary = mk176.call()
	v6_176["poi"] = {"type": "stall"}
	v6_176["atP"] = true
	v6_176["dwell"] = 1.0
	log176.clear()
	rngq176.assign([])
	var r6_176: Dictionary = game._update_npc_default_b_v176(v6_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(is_equal_approx(float(r6_176.get("dwell", -1.0)), 0.75) and bool(r6_176.get("poi_present", false)) == true and String(r6_176.get("poi_type", "")) == "stall" and String(r6_176.get("st", "")) == "idle" and String(r6_176.get("say_key", "")) == "cart" and log176 == [["say", "cart"]], "updateNPC default part B arrived stall poi still dwelling is idle and says cart")
	var v7_176: Dictionary = mk176.call()
	v7_176["poi"] = {"type": "field"}
	v7_176["atP"] = true
	v7_176["dwell"] = 9.0
	log176.clear()
	rngq176.assign([])
	var r7_176: Dictionary = game._update_npc_default_b_v176(v7_176, 0.1, [10.0, 0.0, "wander", 1.0], true, rng176, say176)
	expect(String(r7_176.get("gl_kind", "")) == "wander" and bool(r7_176.get("has_face_target", false)) == true and is_equal_approx(float(r7_176.get("face_target", -1.0)), 1.0) and is_equal_approx(float(r7_176.get("face_before", -1.0)), 0.0) and bool(r7_176.get("face_changed", false)) == true and is_equal_approx(float(r7_176.get("face", 99.0)), 0.5) and is_equal_approx(float(v7_176.get("face", 99.0)), 0.5) and String(r7_176.get("st", "")) == "idle" and r7_176.get("say_key", "missing") == null and is_equal_approx(float(r7_176.get("dwell", -1.0)), 9.0) and bool(v7_176.get("atP", false)) == true and String(r7_176.get("poi_type", "")) == "field" and int(r7_176.get("rng_calls", -1)) == 0 and log176 == [["say", null]], "updateNPC default part B non poi arrival faces gl3 at dt times 5 partial factor goes idle and leaves poi dwell untouched")
	var v8_176: Dictionary = mk176.call()
	v8_176["face"] = 0.7
	log176.clear()
	rngq176.assign([])
	var r8_176: Dictionary = game._update_npc_default_b_v176(v8_176, 0.25, [10.0, 0.0, "wander", 1.0], false, rng176, say176)
	expect(bool(r8_176.get("face_changed", true)) == false and is_equal_approx(float(r8_176.get("face", 99.0)), 0.7) and is_equal_approx(float(v8_176.get("face", 99.0)), 0.7) and String(r8_176.get("st", "")) == "wander" and r8_176.get("say_key", "missing") == null and log176 == [["say", null]], "updateNPC default part B non poi without arrival does not face gl3 and wanders")
	var v9_176: Dictionary = mk176.call()
	v9_176["face"] = 3.0
	log176.clear()
	rngq176.assign([])
	var r9_176: Dictionary = game._update_npc_default_b_v176(v9_176, 0.25, [10.0, 0.0, "wander", -3.0], true, rng176, say176)
	expect(bool(r9_176.get("face_changed", false)) == true and is_equal_approx(float(r9_176.get("face", 99.0)), 3.283185307179586) and is_equal_approx(float(v9_176.get("face", 99.0)), 3.283185307179586), "updateNPC default part B facing at full factor takes the shortest arc across the wrap through the angle lerp twin")
	var v10_176: Dictionary = mk176.call()
	v10_176["poi"] = {"type": "wood"}
	v10_176["face"] = 0.7
	log176.clear()
	rngq176.assign([0.25])
	var r10_176: Dictionary = game._update_npc_default_b_v176(v10_176, 0.0, [10.0, 0.0, "poi", 1.0], true, rng176, say176)
	expect(bool(r10_176.get("dwell_started", false)) == true and is_equal_approx(float(r10_176.get("dwell", -1.0)), 2.875) and bool(r10_176.get("dwell_expired", true)) == false and bool(r10_176.get("face_changed", false)) == true and is_equal_approx(float(r10_176.get("face", 99.0)), 0.7) and is_equal_approx(float(v10_176.get("face", 99.0)), 0.7) and String(r10_176.get("st", "")) == "work", "updateNPC default part B zero dt still starts the dwell and runs the facing step with the face value unchanged")
	var v11_176: Dictionary = mk176.call()
	log176.clear()
	rngq176.assign([0.5])
	var r11_176: Dictionary = game._update_npc_default_b_v176(v11_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(bool(r11_176.get("dwell_started", false)) == true and is_equal_approx(float(r11_176.get("dwell", -1.0)), 3.5) and bool(r11_176.get("poi_present", true)) == false and String(r11_176.get("poi_type", "missing")) == "" and v11_176.get("poi", null) == null and String(r11_176.get("st", "")) == "idle" and r11_176.get("say_key", "missing") == null and log176 == [["say", null]], "updateNPC default part B arrived poi with no poi record still starts and decrements dwell and ends idle saying null")
	var sbad176: Dictionary = mk176.call()
	sbad176["poi"] = {"type": "field"}
	log176.clear()
	rngq176.assign([0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5])
	var bad1_176: Dictionary = game._update_npc_default_b_v176(sbad176, -0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var bad2_176: Dictionary = game._update_npc_default_b_v176(sbad176, "bad", [10.0, 0.0, "poi"], true, rng176, say176)
	var bad3_176: Dictionary = game._update_npc_default_b_v176(sbad176, 0.25, [10.0, "poi"], true, rng176, say176)
	var bad4_176: Dictionary = game._update_npc_default_b_v176(sbad176, 0.25, [10.0, 0.0, 5], true, rng176, say176)
	var bad5_176: Dictionary = game._update_npc_default_b_v176(sbad176, 0.25, [10.0, 0.0, "poi", "bad"], true, rng176, say176)
	var bad6_176: Dictionary = game._update_npc_default_b_v176(sbad176, 0.25, [10.0, 0.0, "poi"], 1, rng176, say176)
	var bad7_176: Dictionary = game._update_npc_default_b_v176(sbad176, 0.25, [10.0, 0.0, "poi"], true, Callable(), say176)
	var bad8_176: Dictionary = game._update_npc_default_b_v176(sbad176, 0.25, [10.0, 0.0, "poi"], true, rng176, Callable())
	expect(bad1_176.is_empty() and bad2_176.is_empty() and bad3_176.is_empty() and bad4_176.is_empty() and bad5_176.is_empty() and bad6_176.is_empty() and bad7_176.is_empty() and bad8_176.is_empty() and String(sbad176.get("st", "")) == "wander" and bool(sbad176.get("atP", true)) == false and is_equal_approx(float(sbad176.get("dwell", -1.0)), 0.0) and log176.is_empty(), "updateNPC default part B invalid dt gl goal kind gl3 arrived rng and say return empty with no writes or calls")
	var nb1_176: Dictionary = mk176.call()
	nb1_176["face"] = "bad"
	var nb2_176: Dictionary = mk176.call()
	nb2_176["atP"] = 1
	var nb3_176: Dictionary = mk176.call()
	nb3_176["dwell"] = "bad"
	var nb4_176: Dictionary = mk176.call()
	nb4_176["poi"] = "bad"
	var nb5_176: Dictionary = mk176.call()
	nb5_176["poi"] = {"type": 5}
	var nb6_176: Dictionary = mk176.call()
	nb6_176["st"] = 5
	log176.clear()
	rngq176.assign([0.5, 0.5, 0.5, 0.5, 0.5, 0.5])
	var bad9_176: Dictionary = game._update_npc_default_b_v176(nb1_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var bad10_176: Dictionary = game._update_npc_default_b_v176(nb2_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var bad11_176: Dictionary = game._update_npc_default_b_v176(nb3_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var bad12_176: Dictionary = game._update_npc_default_b_v176(nb4_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var bad13_176: Dictionary = game._update_npc_default_b_v176(nb5_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var bad14_176: Dictionary = game._update_npc_default_b_v176(nb6_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(bad9_176.is_empty() and bad10_176.is_empty() and bad11_176.is_empty() and bad12_176.is_empty() and bad13_176.is_empty() and bad14_176.is_empty() and nb1_176.get("face", "") == "bad" and nb4_176.get("poi", "") == "bad" and log176.is_empty(), "updateNPC default part B invalid face atP dwell poi poi type and st return empty with no writes or calls")
	var v15a_176: Dictionary = mk176.call()
	v15a_176["poi"] = {"type": "field"}
	log176.clear()
	rngq176.assign([1.0])
	var r15a_176: Dictionary = game._update_npc_default_b_v176(v15a_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	var v15b_176: Dictionary = mk176.call()
	v15b_176["poi"] = {"type": "field"}
	log176.clear()
	rngq176.assign([-0.1])
	var r15b_176: Dictionary = game._update_npc_default_b_v176(v15b_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	expect(r15a_176.is_empty() and r15b_176.is_empty() and bool(v15a_176.get("atP", true)) == false and is_equal_approx(float(v15a_176.get("dwell", -1.0)), 0.0) and String(v15a_176.get("st", "")) == "wander" and bool(v15b_176.get("atP", true)) == false and is_equal_approx(float(v15b_176.get("dwell", -1.0)), 0.0) and String(v15b_176.get("st", "")) == "wander" and log176.is_empty(), "updateNPC default part B out of range rng draws return empty at the draw with atP dwell and st unwritten and no say call")
	var v16_176: Dictionary = {}
	log176.clear()
	rngq176.assign([])
	var r16_176: Dictionary = game._update_npc_default_b_v176(v16_176, 0.25, [10.0, 0.0, "wander"], false, rng176, say176)
	expect(String(r16_176.get("branch", "")) == "default_b" and is_equal_approx(float(r16_176.get("face_before", -1.0)), 0.0) and is_equal_approx(float(r16_176.get("dwell_before", -1.0)), 0.0) and is_equal_approx(float(r16_176.get("dwell", -1.0)), 0.0) and bool(r16_176.get("at_p", true)) == false and bool(r16_176.get("poi_present", true)) == false and String(r16_176.get("poi_type", "missing")) == "" and String(r16_176.get("st", "")) == "wander" and v16_176.get("atP", "missing") == "missing" and String(v16_176.get("st", "")) == "wander" and v16_176.get("face", "missing") == "missing" and v16_176.get("dwell", "missing") == "missing" and v16_176.get("poi", "missing") == "missing" and log176 == [["say", null]], "updateNPC default part B minimal empty record reads absent face dwell atP poi and st as defaults and writes only st on a non poi non arrival keeping face dwell atP and poi missing")
	var v17_176: Dictionary = {}
	log176.clear()
	rngq176.assign([])
	var r17_176: Dictionary = game._update_npc_default_b_v176(v17_176, 0.1, [10.0, 0.0, "wander", 1.0], true, rng176, say176)
	expect(is_equal_approx(float(r17_176.get("face_before", -1.0)), 0.0) and is_equal_approx(float(r17_176.get("face", -1.0)), 0.5) and is_equal_approx(float(v17_176.get("face", -1.0)), 0.5) and String(r17_176.get("st", "")) == "idle", "updateNPC default part B minimal record with absent face reads zero and writes the faced angle on arrival")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v18_176: Dictionary = mk176.call()
	v18_176["poi"] = {"type": "stall"}
	v18_176["atP"] = true
	v18_176["dwell"] = 1.0
	log176.clear()
	rngq176.assign([])
	var r18_176: Dictionary = game._update_npc_default_b_v176(v18_176, 0.25, [10.0, 0.0, "poi"], true, rng176, say176)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r18_176.get("say_key", "")) == "cart" and is_equal_approx(float(r18_176.get("dwell", -1.0)), 0.75) and log176 == [["say", "cart"]], "updateNPC default part B exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 177 (#11 slice 69): source
	# part-001:3827-3859 updateNPC closing:
	# stuck epilogue, lx and lz update, the
	# literal gap after lx and lz, NPCK must
	# and final, final visible and animNPC
	# over caller records with caller rng,
	# gather, push, keepout, npck and anim
	# counterparts. Later functions,
	# production reads and wiring not
	# migrated, no caller.
	var log177: Array = []
	var rngq177: Array = []
	var mustret177: Array = [false]
	var treearr177: Array = [[]]
	var rng177 := func():
		if rngq177.is_empty():
			return null
		return rngq177.pop_front()
	var gather177 := func(xl177, zl177, rl177):
		log177.append(["gather", xl177, zl177, rl177])
		return treearr177[0]
	var push177 := func(nl177, amt177, solidl177, stepsl177):
		log177.append(["push", amt177, (solidl177 as Array).size(), stepsl177])
	var keepout177 := func(nl177, castlel177, amtl177):
		log177.append(["keepout", amtl177])
	var must177 := func(nl177):
		return mustret177[0]
	var final177 := func(nl177, dtl177):
		log177.append(["final", dtl177])
	var anim177 := func(nl177, dtl177, dl177):
		log177.append(["anim", dtl177, dl177])
	var mk177 := func():
		var v177: Dictionary = {"x": 0.0, "z": 0.0, "lx": 0.0, "lz": 0.0, "mv": false, "stuckT": 0.0, "chkT": 0.0, "chkX": 0.0, "chkZ": 0.0, "face": 0.0, "st": "wander", "sleeping": false, "dead": false, "talking": false, "guard": false, "farmer": false, "lock37": false, "fk37": 0.0, "sd": 1.0, "greet": 0.0, "spd": 0.0, "stT": 0.0, "atP": false, "poi": null, "path": null, "chat": null, "g": {}, "shop": null, "L": {"npcs": []}}
		return v177
	var vil177: Dictionary = {"x": 0.0, "z": 0.0}
	var v1_177: Dictionary = mk177.call()
	v1_177["x"] = 5.0
	v1_177["z"] = 5.0
	v1_177["lx"] = 5.0
	v1_177["lz"] = 5.0
	v1_177["mv"] = true
	v1_177["stuckT"] = 0.5
	v1_177["poi"] = {"type": "field"}
	log177.clear()
	rngq177.assign([])
	mustret177[0] = 0
	treearr177[0] = []
	var r1_177: Dictionary = game._update_npc_closing_v177(v1_177, 0.25, 10.0, 5.0, 5.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(String(r1_177.get("branch", "")) == "closing" and is_equal_approx(float(r1_177.get("moved", -1.0)), 0.0) and is_equal_approx(float(r1_177.get("stuck_t", -1.0)), 0.75) and bool(r1_177.get("stuck_reset", true)) == false and is_equal_approx(float(v1_177.get("stuckT", -1.0)), 0.75) and is_equal_approx(float(r1_177.get("lx", -1.0)), 5.0) and is_equal_approx(float(r1_177.get("lz", -1.0)), 5.0) and (v1_177.get("poi", null) as Dictionary).get("type", "") == "field" and int(r1_177.get("rng_calls", -1)) == 0 and int(r1_177.get("gather_calls", -1)) == 1 and int(r1_177.get("push_calls", -1)) == 2 and int(r1_177.get("keepout_calls", -1)) == 0 and int(r1_177.get("must_calls", -1)) == 1 and bool(r1_177.get("must_truthy", true)) == false and int(r1_177.get("final_calls", -1)) == 0 and bool(r1_177.get("visible", false)) == true and bool((v1_177.get("g", {}) as Dictionary).get("visible", false)) == true and int(r1_177.get("anim_calls", -1)) == 1 and bool(v1_177.get("lock37", true)) == false and v1_177.get("rt37", "missing") == null and log177 == [["gather", 5.0, 5.0, 2], ["push", 0.35, 0, 2], ["push", 0.35, 0, 3], ["anim", 0.25, 10.0]], "updateNPC closing moving npc barely moved accumulates stuckT without reset then updates lx lz and finishes visible with anim and falsy numeric must")
	var v2_177: Dictionary = mk177.call()
	v2_177["x"] = 5.0
	v2_177["lx"] = 0.0
	v2_177["mv"] = true
	v2_177["stuckT"] = 0.9
	log177.clear()
	rngq177.assign([])
	mustret177[0] = false
	var r2_177: Dictionary = game._update_npc_closing_v177(v2_177, 0.25, 10.0, 5.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(is_equal_approx(float(r2_177.get("moved", -1.0)), 5.0) and is_equal_approx(float(r2_177.get("stuck_t", -1.0)), 0.0) and bool(r2_177.get("stuck_reset", true)) == false and int(r2_177.get("rng_calls", -1)) == 0, "updateNPC closing moving npc that moved resets stuckT with no jitter draws")
	var v3_177: Dictionary = mk177.call()
	v3_177["x"] = 5.0
	v3_177["z"] = 5.0
	v3_177["lx"] = 5.0
	v3_177["lz"] = 5.0
	v3_177["mv"] = true
	v3_177["stuckT"] = 1.0
	v3_177["poi"] = {"type": "field"}
	v3_177["path"] = [1.0]
	v3_177["atP"] = true
	v3_177["stT"] = 3.0
	log177.clear()
	rngq177.assign([0.75, 0.25])
	var r3_177: Dictionary = game._update_npc_closing_v177(v3_177, 0.25, 10.0, 5.0, 5.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r3_177.get("stuck_reset", false)) == true and is_equal_approx(float(r3_177.get("stuck_t", -1.0)), 0.0) and is_equal_approx(float(r3_177.get("x", -1.0)), 5.45) and is_equal_approx(float(r3_177.get("z", -1.0)), 4.55) and is_equal_approx(float(v3_177.get("x", -1.0)), 5.45) and v3_177.get("poi", "missing") == null and v3_177.get("path", "missing") == null and bool(v3_177.get("atP", true)) == false and is_equal_approx(float(v3_177.get("stT", -1.0)), 0.0) and int(r3_177.get("rng_calls", -1)) == 2, "updateNPC closing stuck beyond 1.1 seconds clears path poi atP and stT and jitters by the two draws times 1.8")
	var v4_177: Dictionary = mk177.call()
	v4_177["x"] = 1.0
	v4_177["z"] = 2.0
	v4_177["lx"] = 99.0
	v4_177["lz"] = 99.0
	v4_177["mv"] = false
	v4_177["stuckT"] = 0.9
	log177.clear()
	rngq177.assign([])
	var r4_177: Dictionary = game._update_npc_closing_v177(v4_177, 0.25, 10.0, 1.0, 2.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(r4_177.get("moved", "missing") == null and is_equal_approx(float(r4_177.get("stuck_t", -1.0)), 0.9) and is_equal_approx(float(v4_177.get("stuckT", -1.0)), 0.9) and is_equal_approx(float(r4_177.get("lx", -1.0)), 1.0) and is_equal_approx(float(r4_177.get("lz", -1.0)), 2.0), "updateNPC closing non moving npc leaves stuckT untouched reports no moved distance and still updates lx lz")
	var v5_177: Dictionary = mk177.call()
	var o5a_177: Dictionary = {"x": 0.5, "z": 0.0}
	var o5b_177: Dictionary = {"x": 0.2, "z": 0.0, "dead": true}
	var o5c_177: Dictionary = {"x": -0.2, "z": 0.0, "sleeping": true}
	var o5d_177: Dictionary = {"x": 5.0, "z": 0.0}
	v5_177["L"] = {"npcs": [v5_177, o5a_177, o5b_177, o5c_177, o5d_177]}
	log177.clear()
	rngq177.assign([])
	var r5_177: Dictionary = game._update_npc_closing_v177(v5_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(int(r5_177.get("sep_pushes", -1)) == 1 and is_equal_approx(float(r5_177.get("x", 99.0)), -0.3) and is_equal_approx(float(r5_177.get("z", 99.0)), 0.0), "updateNPC closing separation skips self dead and sleeping others and pushes away from the one close other by the capped share")
	var v6_177: Dictionary = mk177.call()
	v6_177["sd"] = 2.0
	var o6_177: Dictionary = {"x": 0.0, "z": 0.0}
	v6_177["L"] = {"npcs": [o6_177]}
	log177.clear()
	rngq177.assign([])
	var r6_177: Dictionary = game._update_npc_closing_v177(v6_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(int(r6_177.get("sep_pushes", -1)) == 1 and is_equal_approx(float(r6_177.get("x", 99.0)), 0.1) and is_equal_approx(float(r6_177.get("z", 99.0)), 0.0), "updateNPC closing coincident other separates along x only by sd times 0.05")
	var v7_177: Dictionary = mk177.call()
	log177.clear()
	rngq177.assign([])
	var r7_177: Dictionary = game._update_npc_closing_v177(v7_177, 0.25, 0.36, 0.36, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var v7b_177: Dictionary = mk177.call()
	log177.clear()
	var r7b_177: Dictionary = game._update_npc_closing_v177(v7b_177, 0.25, 0.36, 0.36, 0.0, vil177, 12.0, true, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r7_177.get("player_pushed", false)) == true and is_equal_approx(float(r7_177.get("x", 99.0)), -0.35) and bool(r7b_177.get("player_pushed", true)) == false and is_equal_approx(float(r7b_177.get("x", 99.0)), 0.0), "updateNPC closing player pushout moves the npc outside the combined radius unless the player is dead")
	var v8_177: Dictionary = mk177.call()
	v8_177["x"] = 1.0
	v8_177["z"] = 1.0
	v8_177["chkT"] = 7.9
	v8_177["chkX"] = 1.0
	v8_177["chkZ"] = 1.0
	v8_177["poi"] = {"type": "field"}
	v8_177["path"] = [1.0]
	v8_177["atP"] = true
	v8_177["stT"] = 2.0
	v8_177["chat"] = {"t": 1.0}
	log177.clear()
	rngq177.assign([0.5, 0.5])
	var r8_177: Dictionary = game._update_npc_closing_v177(v8_177, 0.25, 10.0, 1.0, 1.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r8_177.get("chk_fired", false)) == true and bool(r8_177.get("chk_jittered", false)) == true and is_equal_approx(float(r8_177.get("chk_t", -1.0)), 0.0) and is_equal_approx(float(r8_177.get("x", -1.0)), 1.0) and v8_177.get("poi", "missing") == null and v8_177.get("path", "missing") == null and bool(v8_177.get("atP", true)) == false and is_equal_approx(float(v8_177.get("stT", -1.0)), 0.0) and v8_177.get("chat", "missing") == null and is_equal_approx(float(r8_177.get("chk_x", -1.0)), 1.0) and int(r8_177.get("rng_calls", -1)) == 2, "updateNPC closing checkpoint after eight seconds without a metre of travel clears poi path atP stT and chat and jitters by the two draws times 2")
	var v9_177: Dictionary = mk177.call()
	v9_177["x"] = 1.0
	v9_177["z"] = 1.0
	v9_177["chkT"] = 7.9
	v9_177["chkX"] = 1.0
	v9_177["chkZ"] = 1.0
	v9_177["talking"] = true
	v9_177["poi"] = {"type": "field"}
	log177.clear()
	rngq177.assign([])
	var r9_177: Dictionary = game._update_npc_closing_v177(v9_177, 0.25, 10.0, 1.0, 1.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r9_177.get("chk_fired", false)) == true and bool(r9_177.get("chk_jittered", true)) == false and (v9_177.get("poi", null) as Dictionary).get("type", "") == "field" and is_equal_approx(float(r9_177.get("chk_x", -1.0)), 1.0) and is_equal_approx(float(r9_177.get("chk_t", -1.0)), 0.0) and int(r9_177.get("rng_calls", -1)) == 0, "updateNPC closing checkpoint firing while talking keeps poi and draws nothing but still restamps the checkpoint")
	var v10_177: Dictionary = mk177.call()
	v10_177["x"] = 100.0
	v10_177["poi"] = {"type": "field"}
	v10_177["path"] = [1.0]
	v10_177["atP"] = true
	log177.clear()
	rngq177.assign([])
	var r10_177: Dictionary = game._update_npc_closing_v177(v10_177, 0.25, 10.0, 100.0, 0.0, {"x": 0.0, "z": 0.0, "R": 62.0}, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r10_177.get("wall_clamped", false)) == true and is_equal_approx(float(r10_177.get("thr", -1.0)), 57.5) and is_equal_approx(float(r10_177.get("wall_r", -1.0)), 100.0) and is_equal_approx(float(r10_177.get("x", -1.0)), 57.0) and v10_177.get("poi", "missing") == null and v10_177.get("path", "missing") == null and bool(v10_177.get("atP", true)) == false, "updateNPC closing villagers outside the wall radius clamp to thr minus 0.5 clearing path poi and atP")
	var v11a_177: Dictionary = mk177.call()
	v11a_177["x"] = 100.0
	v11a_177["farmer"] = true
	v11a_177["poi"] = {"type": "field"}
	log177.clear()
	rngq177.assign([])
	var r11a_177: Dictionary = game._update_npc_closing_v177(v11a_177, 0.25, 10.0, 100.0, 0.0, {"x": 0.0, "z": 0.0, "R": 62.0}, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var v11b_177: Dictionary = mk177.call()
	v11b_177["x"] = 100.0
	v11b_177["farmer"] = true
	log177.clear()
	var r11b_177: Dictionary = game._update_npc_closing_v177(v11b_177, 0.25, 10.0, 100.0, 0.0, {"x": 0.0, "z": 0.0, "R": 62.0}, 20.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r11a_177.get("wall_clamped", true)) == false and is_equal_approx(float(r11a_177.get("x", -1.0)), 100.0) and (v11a_177.get("poi", null) as Dictionary).get("type", "") == "field" and bool(r11b_177.get("wall_clamped", false)) == true and is_equal_approx(float(r11b_177.get("x", -1.0)), 57.0), "updateNPC closing farmer inside the daytime window is exempt from the wall clamp and clamped outside it")
	var v12_177: Dictionary = mk177.call()
	v12_177["fk37"] = 1.0
	v12_177["shop"] = {"keeper": [0.3, 0.0]}
	log177.clear()
	rngq177.assign([])
	var r12_177: Dictionary = game._update_npc_closing_v177(v12_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bool(r12_177.get("fk37_active", false)) == true and String(r12_177.get("fk37_branch", "")) == "locked" and bool(r12_177.get("lock37", false)) == true and bool(v12_177.get("lock37", false)) == true and is_equal_approx(float(r12_177.get("x", -1.0)), 0.3) and bool(r12_177.get("mv", true)) == false and is_equal_approx(float(r12_177.get("spd", -1.0)), 0.0) and String(r12_177.get("st", "")) == "idle" and bool(r12_177.get("has_rt37", true)) == false and bool(r12_177.get("fk37_walked", true)) == false, "updateNPC closing fk37 counter keeper within 0.6 locks and snaps to the keeper point in the same call")
	var v13_177: Dictionary = mk177.call()
	v13_177["x"] = 1.0
	v13_177["fk37"] = 1.0
	v13_177["shop"] = {"keeper": [10.0, 0.0], "r37": [[2.0, 0.0], [6.0, 0.0]]}
	log177.clear()
	rngq177.assign([])
	var r13_177: Dictionary = game._update_npc_closing_v177(v13_177, 0.25, 10.0, 1.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var rt13_177: Dictionary = v13_177.get("rt37", {})
	expect(String(r13_177.get("fk37_branch", "")) == "counter_path" and bool(r13_177.get("fk37_walked", false)) == true and bool(r13_177.get("has_rt37", false)) == true and int(r13_177.get("rt_i", -1)) == 0 and ((rt13_177.get("pts", []) as Array).size()) == 2 and is_equal_approx(float(r13_177.get("x", -1.0)), 1.0) and is_equal_approx(float(r13_177.get("face", 99.0)), -1.125) and bool(r13_177.get("mv", false)) == true and is_equal_approx(float(r13_177.get("spd", -1.0)), 0.3) and String(r13_177.get("st", "")) == "wander" and is_equal_approx(float(r13_177.get("lx", -1.0)), 1.0) and bool(r13_177.get("lock37", true)) == false, "updateNPC closing fk37 counter builds the fixed path from the nearest segment and its first walk step only turns in place at the capped rate")
	var v14_177: Dictionary = mk177.call()
	v14_177["fk37"] = 2.0
	v14_177["lock37"] = true
	v14_177["face"] = -1.5707963267948966
	v14_177["shop"] = {"keeper": [0.0, 0.0], "r37": [[0.2, 0.0]]}
	log177.clear()
	rngq177.assign([])
	var r14_177: Dictionary = game._update_npc_closing_v177(v14_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(String(r14_177.get("fk37_branch", "")) == "home_path" and bool(r14_177.get("fk37_walked", false)) == true and is_equal_approx(float(r14_177.get("x", -1.0)), 0.2) and bool(r14_177.get("has_rt37", true)) == false and v14_177.get("rt37", "missing") == null and bool(r14_177.get("lock37", true)) == false and is_equal_approx(float(r14_177.get("spd", -1.0)), 0.8) and bool(r14_177.get("mv", false)) == true and is_equal_approx(float(r14_177.get("face", 99.0)), -1.5707963267948966) and is_equal_approx(float(r14_177.get("chk_x", -1.0)), 0.2), "updateNPC closing fk37 home path reversed walks to its only point arriving clears rt37 without locking and stamps checkpoint and speed")
	var v15_177: Dictionary = mk177.call()
	v15_177["shop"] = {"keeper": [3.0, 4.0], "bs38": true}
	log177.clear()
	rngq177.assign([])
	mustret177[0] = true
	var r15_177: Dictionary = game._update_npc_closing_v177(v15_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], {"k": 1}, rng177, gather177, push177, keepout177, must177, final177, anim177)
	mustret177[0] = false
	expect(bool(r15_177.get("bs38", false)) == true and bool(r15_177.get("bs38_applied", false)) == true and is_equal_approx(float(r15_177.get("x", -1.0)), 3.0) and is_equal_approx(float(r15_177.get("z", -1.0)), 4.0) and is_equal_approx(float(r15_177.get("lx", -1.0)), 3.0) and bool(r15_177.get("mv", true)) == false and bool(r15_177.get("visible", true)) == false and bool((v15_177.get("g", {}) as Dictionary).get("visible", true)) == false and int(r15_177.get("keepout_calls", -1)) == 1 and int(r15_177.get("final_calls", -1)) == 1 and int(r15_177.get("anim_calls", -1)) == 1 and log177 == [["gather", 0.0, 0.0, 2], ["push", 0.35, 0, 2], ["push", 0.35, 0, 3], ["keepout", 0.5], ["final", 0.25], ["anim", 0.25, 10.0]], "updateNPC closing bs38 logical shopkeeper snaps to the keeper hides the mesh still runs npck final and anim in source order with castle keepout")
	var sbad177: Dictionary = mk177.call()
	log177.clear()
	rngq177.assign([])
	var bad1_177: Dictionary = game._update_npc_closing_v177(sbad177, -0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad2_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, -1.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad3_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, "bad", 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad4_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, [], 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad5_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, "bad", false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad6_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, 1, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad7_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, {}, null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad8_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], 5, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad9_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, Callable(), gather177, push177, keepout177, must177, final177, anim177)
	var bad10_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, Callable(), push177, keepout177, must177, final177, anim177)
	var bad11_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, Callable(), keepout177, must177, final177, anim177)
	var bad12_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, Callable(), must177, final177, anim177)
	var bad13_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, Callable(), final177, anim177)
	var bad14_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, Callable(), anim177)
	var bad15_177: Dictionary = game._update_npc_closing_v177(sbad177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, Callable())
	expect(bad1_177.is_empty() and bad2_177.is_empty() and bad3_177.is_empty() and bad4_177.is_empty() and bad5_177.is_empty() and bad6_177.is_empty() and bad7_177.is_empty() and bad8_177.is_empty() and bad9_177.is_empty() and bad10_177.is_empty() and bad11_177.is_empty() and bad12_177.is_empty() and bad13_177.is_empty() and bad14_177.is_empty() and bad15_177.is_empty() and String(sbad177.get("st", "")) == "wander" and log177.is_empty(), "updateNPC closing invalid dt d dx village time player dead solid castle and every counterpart return empty with no writes or calls")
	var nb1_177: Dictionary = mk177.call()
	nb1_177["mv"] = 1
	var nb2_177: Dictionary = mk177.call()
	nb2_177["shop"] = {"keeper": [0.0]}
	var nb3_177: Dictionary = mk177.call()
	nb3_177["shop"] = {"bs38": 1}
	var nb4_177: Dictionary = mk177.call()
	nb4_177["rt37"] = {"pts": [], "i": 0}
	var nb5_177: Dictionary = mk177.call()
	nb5_177["g"] = 5
	var nb6_177: Dictionary = mk177.call()
	nb6_177["L"] = {"npcs": [5]}
	var nb7_177: Dictionary = mk177.call()
	nb7_177.erase("x")
	var nb8_177: Dictionary = mk177.call()
	nb8_177["fk37"] = "bad"
	log177.clear()
	rngq177.assign([])
	var bad16_177: Dictionary = game._update_npc_closing_v177(nb1_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad17_177: Dictionary = game._update_npc_closing_v177(nb2_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad18_177: Dictionary = game._update_npc_closing_v177(nb3_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad19_177: Dictionary = game._update_npc_closing_v177(nb4_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad20_177: Dictionary = game._update_npc_closing_v177(nb5_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad21_177: Dictionary = game._update_npc_closing_v177(nb6_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad22_177: Dictionary = game._update_npc_closing_v177(nb7_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var bad23_177: Dictionary = game._update_npc_closing_v177(nb8_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(bad16_177.is_empty() and bad17_177.is_empty() and bad18_177.is_empty() and bad19_177.is_empty() and bad20_177.is_empty() and bad21_177.is_empty() and bad22_177.is_empty() and bad23_177.is_empty() and int(nb1_177.get("mv", -1)) == 1 and log177.is_empty(), "updateNPC closing invalid record mv keeper bs38 rt37 g npcs x and fk37 return empty with no writes or calls")
	var v18a_177: Dictionary = mk177.call()
	v18a_177["x"] = 5.0
	v18a_177["z"] = 5.0
	v18a_177["lx"] = 5.0
	v18a_177["lz"] = 5.0
	v18a_177["mv"] = true
	v18a_177["stuckT"] = 1.0
	log177.clear()
	rngq177.assign([1.0, 0.5])
	var r18a_177: Dictionary = game._update_npc_closing_v177(v18a_177, 0.25, 10.0, 5.0, 5.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	var v18b_177: Dictionary = mk177.call()
	v18b_177["x"] = 5.0
	v18b_177["z"] = 5.0
	log177.clear()
	rngq177.assign([])
	treearr177[0] = "bad"
	var r18b_177: Dictionary = game._update_npc_closing_v177(v18b_177, 0.25, 10.0, 5.0, 5.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	treearr177[0] = []
	expect(r18a_177.is_empty() and is_equal_approx(float(v18a_177.get("stuckT", -1.0)), 1.25) and is_equal_approx(float(v18a_177.get("lx", -1.0)), 5.0) and r18b_177.is_empty() and is_equal_approx(float(v18b_177.get("lx", -1.0)), 5.0) and log177.size() == 1 and (log177[0] as Array)[0] == "gather", "updateNPC closing out of range stuck draw and non array gather return empty at their call positions after the writes already applied there")
	var v19_177: Dictionary = {"x": 1.0, "z": 2.0}
	log177.clear()
	rngq177.assign([])
	var r19_177: Dictionary = game._update_npc_closing_v177(v19_177, 0.25, 80.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	expect(String(r19_177.get("branch", "")) == "closing" and is_equal_approx(float(r19_177.get("x", -1.0)), 1.0) and is_equal_approx(float(r19_177.get("z", -1.0)), 2.0) and is_equal_approx(float(r19_177.get("lx", -1.0)), 1.0) and is_equal_approx(float(r19_177.get("lz", -1.0)), 2.0) and is_equal_approx(float(r19_177.get("chk_t", -1.0)), 0.25) and bool(v19_177.get("lock37", true)) == false and v19_177.get("rt37", "missing") == null and bool((v19_177.get("g", {}) as Dictionary).get("visible", true)) == false and bool(r19_177.get("visible", true)) == false and int(r19_177.get("anim_calls", -1)) == 1 and int(r19_177.get("push_calls", -1)) == 2, "updateNPC closing minimal record reads absent fields as defaults writes lx lz chkT lock37 rt37 and a created g with visible false at distance eighty")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var v20_177: Dictionary = mk177.call()
	log177.clear()
	rngq177.assign([])
	var r20_177: Dictionary = game._update_npc_closing_v177(v20_177, 0.25, 10.0, 0.0, 0.0, vil177, 12.0, false, [], null, rng177, gather177, push177, keepout177, must177, final177, anim177)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and String(r20_177.get("branch", "")) == "closing" and int(r20_177.get("anim_calls", -1)) == 1, "updateNPC closing exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 178 (#11 slice 70): source
	# part-001:5218-5236 guardsCrowd over
	# caller village records with caller
	# player coordinates: fighting or
	# searching angry guards stay active,
	# other angry guards calm, then each
	# active guard alerts nearby calm
	# guards within 60 with the 8 alert
	# floor, a copied lastSeen or the
	# player fallback, and at most the
	# remaining search time capped at
	# SEARCH_T 60 from :5198. Production
	# VILLAGES, CITYV and PL reads and
	# production wiring not migrated, no
	# caller.
	var mk178 := func():
		var g178: Dictionary = {"guard": true, "dead": false, "castleG": false, "angry": false, "searchDone": false, "st": "idle", "x": 0.0, "z": 0.0, "alertT": 0.0, "searchT": 0.0, "lastSeen": null}
		return g178
	var c1_178: Dictionary = mk178.call()
	c1_178["st"] = "fight"
	c1_178["angry"] = true
	c1_178["searchT"] = 12.0
	c1_178["lastSeen"] = [7.0, 9.0]
	c1_178["alertT"] = 3.0
	var m1_178: Dictionary = mk178.call()
	m1_178["x"] = 10.0
	m1_178["alertT"] = 2.0
	var far1_178: Dictionary = mk178.call()
	far1_178["x"] = 100.0
	var civ1_178: Dictionary = mk178.call()
	civ1_178["guard"] = false
	civ1_178["x"] = 5.0
	civ1_178["angry"] = true
	civ1_178["st"] = "fight"
	var r1_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [c1_178, m1_178, far1_178, civ1_178]}}], 100.0, 100.0)
	expect(String(r1_178.get("branch", "")) == "guards_crowd" and int(r1_178.get("active", -1)) == 1 and int(r1_178.get("calmed", -1)) == 0 and int(r1_178.get("spreads", -1)) == 1 and bool(m1_178.get("angry", false)) == true and is_equal_approx(float(m1_178.get("alertT", -1.0)), 8.0) and m1_178.get("lastSeen") == [7.0, 9.0] and is_equal_approx(float(m1_178.get("searchT", -1.0)), 60.0) and bool(m1_178.get("searchDone", true)) == false, "guardsCrowd fighting guard alerts a nearby calm guard with alert floor 8 copied lastSeen and full SEARCH_T 60")
	expect(bool(far1_178.get("angry", true)) == false and is_equal_approx(float(far1_178.get("searchT", -1.0)), 0.0) and bool(civ1_178.get("angry", false)) == true and is_equal_approx(float(civ1_178.get("searchT", -1.0)), 0.0) and is_equal_approx(float(c1_178.get("alertT", -1.0)), 3.0) and is_equal_approx(float(c1_178.get("searchT", -1.0)), 12.0), "guardsCrowd distant guard and non guard and the fighting source itself stay unchanged with the self skip by index")
	var c2_178: Dictionary = mk178.call()
	c2_178["st"] = "wander"
	c2_178["angry"] = true
	c2_178["searchT"] = 25.0
	var m2_178: Dictionary = mk178.call()
	m2_178["x"] = 30.0
	m2_178["alertT"] = 20.0
	var r2_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [c2_178, m2_178]}}], 40.0, 50.0)
	expect(int(r2_178.get("spreads", -1)) == 1 and is_equal_approx(float(m2_178.get("searchT", -1.0)), 25.0) and is_equal_approx(float(m2_178.get("alertT", -1.0)), 20.0) and m2_178.get("lastSeen") == [40.0, 50.0], "guardsCrowd searching guard passes only its remaining search time and the player fallback with a higher alertT kept")
	var c3_178: Dictionary = mk178.call()
	c3_178["st"] = "wander"
	c3_178["angry"] = true
	c3_178["searchT"] = 90.0
	c3_178["lastSeen"] = [1.0, 2.0]
	var m3_178: Dictionary = mk178.call()
	m3_178["x"] = 10.0
	var r3_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [c3_178, m3_178]}}], 0.0, 0.0)
	expect(is_equal_approx(float(m3_178.get("searchT", -1.0)), 60.0) and m3_178.get("lastSeen") == [1.0, 2.0], "guardsCrowd searching spread caps the remaining time at SEARCH_T 60 and copies the source lastSeen")
	var g4_178: Dictionary = mk178.call()
	g4_178["angry"] = true
	g4_178["alertT"] = 1.0
	g4_178["x"] = 0.0
	var c4_178: Dictionary = mk178.call()
	c4_178["st"] = "fight"
	c4_178["angry"] = true
	c4_178["searchT"] = 5.0
	c4_178["lastSeen"] = [3.0, 4.0]
	c4_178["x"] = 20.0
	var r4_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [g4_178, c4_178]}}], 0.0, 0.0)
	expect(int(r4_178.get("calmed", -1)) == 1 and int(r4_178.get("active", -1)) == 1 and int(r4_178.get("spreads", -1)) == 1 and bool(g4_178.get("angry", false)) == true and is_equal_approx(float(g4_178.get("alertT", -1.0)), 8.0) and is_equal_approx(float(g4_178.get("searchT", -1.0)), 60.0) and g4_178.get("lastSeen") == [3.0, 4.0], "guardsCrowd a guard calmed in the first pass is re alerted by a fighting colleague in the same call")
	var g5_178: Dictionary = mk178.call()
	g5_178["angry"] = true
	var r5_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [g5_178]}}], 0.0, 0.0)
	expect(bool(g5_178.get("angry", true)) == false and int(r5_178.get("calmed", -1)) == 1 and int(r5_178.get("active", -1)) == 0 and int(r5_178.get("spreads", -1)) == 0, "guardsCrowd an angry guard neither fighting nor searching calms with no spread")
	var c6_178: Dictionary = mk178.call()
	c6_178["st"] = "fight"
	c6_178["angry"] = true
	c6_178["searchT"] = 9.0
	c6_178["lastSeen"] = [8.0, 8.0]
	c6_178["alertT"] = 3.0
	var angry6_178: Dictionary = mk178.call()
	angry6_178["st"] = "fight"
	angry6_178["angry"] = true
	angry6_178["searchT"] = 44.0
	angry6_178["lastSeen"] = [6.0, 6.0]
	angry6_178["alertT"] = 4.0
	angry6_178["x"] = 10.0
	var done6_178: Dictionary = mk178.call()
	done6_178["searchDone"] = true
	done6_178["x"] = 10.0
	var dead6_178: Dictionary = mk178.call()
	dead6_178["dead"] = true
	dead6_178["angry"] = true
	dead6_178["st"] = "fight"
	dead6_178["x"] = 10.0
	var castle6_178: Dictionary = mk178.call()
	castle6_178["castleG"] = true
	castle6_178["angry"] = true
	castle6_178["st"] = "fight"
	castle6_178["x"] = 10.0
	var r6_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [c6_178, angry6_178, done6_178, dead6_178, castle6_178]}}], 0.0, 0.0)
	expect(int(r6_178.get("active", -1)) == 2 and int(r6_178.get("calmed", -1)) == 0 and int(r6_178.get("spreads", -1)) == 0 and bool(done6_178.get("searchDone", false)) == true and bool(done6_178.get("angry", true)) == false and bool(dead6_178.get("angry", false)) == true and bool(castle6_178.get("angry", false)) == true, "guardsCrowd searchDone dead and castle guards are skipped as sources and targets with dead and castle anger left untouched")
	expect(is_equal_approx(float(c6_178.get("alertT", -1.0)), 3.0) and is_equal_approx(float(c6_178.get("searchT", -1.0)), 9.0) and is_equal_approx(float(angry6_178.get("alertT", -1.0)), 4.0) and is_equal_approx(float(angry6_178.get("searchT", -1.0)), 44.0) and angry6_178.get("lastSeen") == [6.0, 6.0], "guardsCrowd the source and an already angry fighting colleague are not rewritten by a spread")
	var ca_178: Dictionary = mk178.call()
	ca_178["st"] = "fight"
	ca_178["angry"] = true
	ca_178["lastSeen"] = [2.0, 2.0]
	var cb_178: Dictionary = mk178.call()
	cb_178["x"] = 50.0
	var cf_178: Dictionary = mk178.call()
	cf_178["x"] = 100.0
	var ra_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [ca_178, cb_178, cf_178]}}], 0.0, 0.0)
	expect(int(ra_178.get("active", -1)) == 1 and int(ra_178.get("spreads", -1)) == 1 and bool(cb_178.get("angry", false)) == true and bool(cf_178.get("angry", true)) == false, "guardsCrowd a guard alerted by the spread does not chain to a farther guard in the same call")
	var c7_178: Dictionary = mk178.call()
	c7_178["st"] = "fight"
	c7_178["angry"] = true
	c7_178["lastSeen"] = [5.0, 5.0]
	var m7_178: Dictionary = mk178.call()
	m7_178["x"] = 10.0
	var c8_178: Dictionary = mk178.call()
	c8_178["st"] = "wander"
	c8_178["angry"] = true
	c8_178["searchT"] = 15.0
	var m8_178: Dictionary = mk178.call()
	m8_178["x"] = 10.0
	var r7_178: Dictionary = game._guards_crowd_v178([{"live": null}, {}, {"live": {"npcs": [c7_178, m7_178]}}, {"live": {"npcs": [c8_178, m8_178]}}], 30.0, 31.0)
	expect(int(r7_178.get("villages_total", -1)) == 4 and int(r7_178.get("villages_live", -1)) == 2 and int(r7_178.get("villages_skipped", -1)) == 2 and int(r7_178.get("active", -1)) == 2 and int(r7_178.get("spreads", -1)) == 2 and is_equal_approx(float(m8_178.get("searchT", -1.0)), 15.0) and m8_178.get("lastSeen") == [30.0, 31.0], "guardsCrowd villages without a live record are skipped and live villages spread independently")
	var c9_178: Dictionary = mk178.call()
	c9_178["st"] = "fight"
	c9_178["angry"] = true
	var edge9_178: Dictionary = mk178.call()
	edge9_178["x"] = 60.0
	var near9_178: Dictionary = mk178.call()
	near9_178["x"] = 59.0
	var r9_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [c9_178, edge9_178, near9_178]}}], 0.0, 0.0)
	expect(int(r9_178.get("spreads", -1)) == 1 and bool(edge9_178.get("angry", true)) == false and bool(near9_178.get("angry", false)) == true, "guardsCrowd the 60 metre reach is strict with exactly 60 untouched and 59 alerted")
	var g9_178: Dictionary = mk178.call()
	g9_178["angry"] = true
	g9_178["st"] = "fight"
	var bad1_178: Dictionary = game._guards_crowd_v178({}, 0.0, 0.0)
	var bad2_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [g9_178]}}], "bad", 0.0)
	var bad3_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [g9_178]}}], 0.0, null)
	expect(bad1_178.is_empty() and bad2_178.is_empty() and bad3_178.is_empty() and bool(g9_178.get("angry", false)) == true and is_equal_approx(float(g9_178.get("alertT", -1.0)), 0.0) and g9_178.get("lastSeen") == null, "guardsCrowd invalid villages or player coordinates return empty with no writes")
	var calm10_178: Dictionary = mk178.call()
	calm10_178["angry"] = true
	var nbad1_178: Dictionary = mk178.call()
	nbad1_178["guard"] = 1
	var nbad2_178: Dictionary = mk178.call()
	nbad2_178["x"] = "bad"
	var nbad3_178: Dictionary = mk178.call()
	nbad3_178["alertT"] = "bad"
	var nbad4_178: Dictionary = mk178.call()
	nbad4_178["st"] = 5
	var nbad5_178: Dictionary = mk178.call()
	nbad5_178["lastSeen"] = [1.0]
	var nbad6_178: Dictionary = mk178.call()
	nbad6_178["lastSeen"] = ["a", 2.0]
	var bad10_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [calm10_178, 5]}}], 0.0, 0.0)
	var bad11_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [nbad1_178]}}], 0.0, 0.0)
	var bad12_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [nbad2_178]}}], 0.0, 0.0)
	var bad13_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [nbad3_178]}}], 0.0, 0.0)
	var bad14_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [nbad4_178]}}], 0.0, 0.0)
	var bad15_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [nbad5_178]}}], 0.0, 0.0)
	var bad16_178: Dictionary = game._guards_crowd_v178([{"live": {"npcs": [nbad6_178]}}], 0.0, 0.0)
	var bad18_178: Dictionary = game._guards_crowd_v178([5], 0.0, 0.0)
	var bad19_178: Dictionary = game._guards_crowd_v178([{"live": 5}], 0.0, 0.0)
	expect(bad10_178.is_empty() and bad11_178.is_empty() and bad12_178.is_empty() and bad13_178.is_empty() and bad14_178.is_empty() and bad15_178.is_empty() and bad16_178.is_empty() and bad18_178.is_empty() and bad19_178.is_empty() and bool(calm10_178.get("angry", false)) == true, "guardsCrowd invalid npc village and live records return empty before any write including an earlier calmable guard")
	var r11_178: Dictionary = game._guards_crowd_v178([], 0.0, 0.0)
	var r12_178: Dictionary = game._guards_crowd_v178([{"live": {}}, {"live": {"npcs": []}}], 0.0, 0.0)
	expect(bool(r11_178.get("applied", false)) == true and int(r11_178.get("villages_total", -1)) == 0 and int(r11_178.get("spreads", -1)) == 0 and bool(r12_178.get("applied", false)) == true and int(r12_178.get("villages_live", -1)) == 2 and int(r12_178.get("spreads", -1)) == 0, "guardsCrowd empty villages and live records without npcs apply with zero counts")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var r13_178: Dictionary = game._guards_crowd_v178([], 1.0, 2.0)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and bool(r13_178.get("applied", false)) == true, "guardsCrowd exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 179 (#11 slice 71): source
	# part-001:5238-5282 gear constants
	# and initial ST gear fields over
	# caller records: ICONS additions,
	# GI path builder, the seven gear
	# tables, GEAR_SLOT, GEAR_DEF,
	# GEAR_NAME, GEAR_ICON, GEAR_START,
	# GEAR_OLD and the ST assign. The
	# literal reading runs to :5282
	# because GEAR_SLOT spans all seven
	# tables after SHIELDS. losClear,
	# gearSave32, gearSanitize, recalcDmg
	# and gearRed are following slices.
	# Production EQUIPMENT and shop UI
	# are not touched, no caller.
	var c179: Dictionary = game._gear_constants_v179()
	var weapons179: Dictionary = c179.get("weapons", {})
	var ranged179: Dictionary = c179.get("ranged", {})
	var quivers179: Dictionary = c179.get("quivers", {})
	var shields179: Dictionary = c179.get("shields", {})
	var helms179: Dictionary = c179.get("helms", {})
	var bodys179: Dictionary = c179.get("bodys", {})
	var sets179: Dictionary = c179.get("sets", {})
	var counts179: Dictionary = c179.get("counts", {})
	expect(bool(c179.get("applied", false)) == true and String(c179.get("branch", "")) == "gear_constants" and int(c179.get("total", -1)) == 37 and int(counts179.get("weapons", -1)) == 7 and int(counts179.get("ranged", -1)) == 4 and int(counts179.get("quivers", -1)) == 2 and int(counts179.get("shields", -1)) == 7 and int(counts179.get("helms", -1)) == 7 and int(counts179.get("bodys", -1)) == 5 and int(counts179.get("sets", -1)) == 5 and weapons179.size() == 7 and ranged179.size() == 4 and quivers179.size() == 2 and shields179.size() == 7 and helms179.size() == 7 and bodys179.size() == 5 and sets179.size() == 5, "gear constants applied with 37 pieces across the seven source tables")
	expect(String((weapons179.get("swLight", {}) as Dictionary).get("name", "")) == "سيف خفيف" and int((weapons179.get("swLight", {}) as Dictionary).get("dmg", -1)) == 26 and int((weapons179.get("swLight", {}) as Dictionary).get("r", -1)) == 1 and String((weapons179.get("swLight", {}) as Dictionary).get("f", "")) == "sword-light" and int((weapons179.get("swTwo", {}) as Dictionary).get("dmg", -1)) == 50 and bool((weapons179.get("swTwo", {}) as Dictionary).get("two", false)) == true and int((weapons179.get("swKnight", {}) as Dictionary).get("dmg", -1)) == 42 and String((weapons179.get("swCurved", {}) as Dictionary).get("f", "")) == "sword-curved", "gear constants weapons carry the source names damage tiers icon stems and the two handed flag")
	expect(int((ranged179.get("bowMedium", {}) as Dictionary).get("dmg", -1)) == 24 and is_equal_approx(float((ranged179.get("bowMedium", {}) as Dictionary).get("cd", -1.0)), 0.45) and String((ranged179.get("xbow", {}) as Dictionary).get("ammo", "")) == "bolt" and int((ranged179.get("xbow", {}) as Dictionary).get("dmg", -1)) == 42 and int((quivers179.get("quArrows", {}) as Dictionary).get("bonus", -1)) == 6 and String((quivers179.get("quArrows", {}) as Dictionary).get("ammo", "")) == "arrow" and int((quivers179.get("quBolts", {}) as Dictionary).get("bonus", -1)) == 8, "gear constants ranged and quivers carry damage cooldown ammo and bonus")
	expect(is_equal_approx(float((shields179.get("shRound", {}) as Dictionary).get("red", -1.0)), 0.12) and is_equal_approx(float((shields179.get("shLegend", {}) as Dictionary).get("red", -1.0)), 0.36) and String((shields179.get("shHeater", {}) as Dictionary).get("f", "")) == "shield-heater-lion" and is_equal_approx(float((shields179.get("shTower", {}) as Dictionary).get("red", -1.0)), 0.31), "gear constants shields carry the source reduction values and icon stems")
	expect(is_equal_approx(float((helms179.get("hmRoyal", {}) as Dictionary).get("red", -1.0)), 0.17) and String((helms179.get("hmRoyal", {}) as Dictionary).get("d", "")) == "armour" and is_equal_approx(float((bodys179.get("bdHeavy", {}) as Dictionary).get("red", -1.0)), 0.23) and String((bodys179.get("bdLight", {}) as Dictionary).get("f", "")) == "armour-light" and is_equal_approx(float((sets179.get("stRoyal", {}) as Dictionary).get("red", -1.0)), 0.40) and String((sets179.get("stDesert", {}) as Dictionary).get("f", "")) == "set-desert", "gear constants helms bodys and sets carry red values armour directory and icon stems")
	var slots179: Dictionary = c179.get("slots", {})
	expect(slots179.size() == 37 and String(slots179.get("swLight", "")) == "w" and String(slots179.get("bowMedium", "")) == "r" and String(slots179.get("quArrows", "")) == "q" and String(slots179.get("shRound", "")) == "s" and String(slots179.get("hmLight", "")) == "h" and String(slots179.get("bdLight", "")) == "b" and String(slots179.get("stRoyal", "")) == "set", "gear constants slots map every piece to its source slot letter")
	var names179: Dictionary = c179.get("names", {})
	var names_ok179: bool = names179.size() == 37
	for nk179 in names179:
		if String(names179[nk179]) != String(game._gear_def_v179(nk179).get("name", "")):
			names_ok179 = false
	expect(names_ok179 and String(names179.get("swTwo", "")) == "سيف مزدوج اليد" and String(names179.get("stRoyal", "")) == "طقم ملكي" and String(names179.get("hmHood", "")) == "خوذة بغطاء قماش", "gear constants names cover all 37 pieces with the source names")
	var old179: Dictionary = c179.get("old", {})
	expect(old179.size() == 16 and String(old179.get("sword", "")) == "swLight" and String(old179.get("katana", "")) == "swCurved" and String(old179.get("longspear", "")) == "swKnight" and String(old179.get("shGold", "")) == "shLegend" and String(old179.get("bdGold", "")) == "bdRoyal" and String(old179.get("helmet", "")) == "hmMedium" and String(c179.get("start", "")) == "swLight", "gear constants old id mapping and start weapon match the source")
	var icons179: Dictionary = c179.get("icons", {})
	var meat179: String = String(icons179.get("meat", ""))
	var water179: String = String(icons179.get("water", ""))
	var stew179: String = String(icons179.get("stew", ""))
	expect(icons179.size() == 3 and meat179.length() == 119 and water179.length() == 75 and stew179.length() == 93 and meat179.contains("M14.5 4.5a3.6") and water179.contains("M12 3.5s-5.5") and stew179.contains("M4 11h16") and stew179.contains("M8 7c0") and meat179.ends_with("/>") and stew179.ends_with("/>"), "gear constants icons additions keep the source paths at the source lengths")
	expect(game._gear_path_v179("sword-light", null) == "./weapons/icons/sword-light.webp" and game._gear_path_v179("helmet-royal", "armour") == "./armour/icons/helmet-royal.webp" and game._gear_path_v179("bow-medium", "") == "./weapons/icons/bow-medium.webp" and game._gear_path_v179("", null) == "" and game._gear_path_v179(5, null) == "" and game._gear_path_v179("sword-light", 5) == "", "gear path builder mirrors GI with weapons default and invalid inputs empty")
	var def_ok179: Dictionary = game._gear_def_v179("shLegend")
	expect(int(def_ok179.get("r", -1)) == 5 and is_equal_approx(float(def_ok179.get("red", -1.0)), 0.36) and game._gear_def_v179("nope").is_empty() and game._gear_def_v179("").is_empty() and game._gear_def_v179(null).is_empty() and game._gear_def_v179(5).is_empty() and game._gear_def_v179(["swLight"]).is_empty(), "gear def lookup returns the source entry and empty for missing or invalid ids")
	expect(game._gear_icon_v179("swLight") == "./weapons/icons/sword-light.webp" and game._gear_icon_v179("bdLight") == "./armour/icons/armour-light.webp" and game._gear_icon_v179("stRoyal") == "./armour/icons/set-royal.webp" and game._gear_icon_v179("nope") == "" and game._gear_icon_v179(null) == "", "gear icon lookup builds the GI path from the def with armour directory kept")
	var init179: Dictionary = game._gear_initial_state_v179()
	var owned179: Dictionary = init179.get("owned", {})
	var owned_ok179: bool = owned179.size() == 37
	for ok179 in owned179:
		if true == bool(owned179[ok179]):
			owned_ok179 = false
	expect(int(init179.get("blades", -1)) == 0 and String(init179.get("weapon", "")) == "swLight" and init179.get("ranged", "missing") == null and init179.get("quiver", "missing") == null and init179.get("shieldT", "missing") == null and init179.get("bodyT", "missing") == null and init179.get("helmT", "missing") == null and init179.get("setT", "missing") == null and owned_ok179, "gear initial state mirrors the ST assign with no piece owned and null slots")
	var st179: Dictionary = {"weapon": "swKnight", "blades": 9, "owned": {"swLight": true}, "keep": "yes"}
	var applied179: Dictionary = game._gear_apply_initial_v179(st179)
	var badst1_179: Dictionary = game._gear_apply_initial_v179(null)
	var badst2_179: Dictionary = game._gear_apply_initial_v179([])
	var badst3_179: Dictionary = game._gear_apply_initial_v179("x")
	expect(bool(applied179.get("applied", false)) == true and int(applied179.get("owned_count", -1)) == 37 and String(st179.get("weapon", "")) == "swLight" and int(st179.get("blades", -1)) == 0 and String(st179.get("keep", "")) == "yes" and (st179.get("owned", {}) as Dictionary).size() == 37 and bool((st179.get("owned", {}) as Dictionary).get("swLight", true)) == false and badst1_179.is_empty() and badst2_179.is_empty() and badst3_179.is_empty(), "gear apply initial assigns the source fields on the caller record and returns empty for invalid records")
	var fresh179: Dictionary = game._gear_constants_v179()
	(fresh179.get("weapons", {}) as Dictionary)["swLight"] = {"name": "x"}
	var fresh2_179: Dictionary = game._gear_constants_v179()
	expect(String(((fresh2_179.get("weapons", {}) as Dictionary).get("swLight", {}) as Dictionary).get("name", "")) == "سيف خفيف", "gear constants return fresh tables on every call")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var rfin179: Dictionary = game._gear_constants_v179()
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and bool(rfin179.get("applied", false)) == true, "gear constants exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 180 (#11 slice 72): source
	# GEAR32_K, gearSave32, its load try,
	# gearSanitize, recalcDmg, gearArm and
	# gearRed at :5284-5302 over caller
	# records. localStorage and GOLD20
	# persistence are not reproduced. losClear
	# and gearCur onward are following
	# slices. Production shop UI untouched.
	var st180: Dictionary = game._gear_initial_state_v179()
	var owned180: Dictionary = st180.get("owned", {})
	owned180["swTwo"] = true
	owned180["swLight"] = true
	owned180["bowMedium"] = true
	st180["weapon"] = "swTwo"
	st180["gold"] = 123.7
	var gold20_180: Dictionary = {"init": true}
	var saved180: Dictionary = game._gear_save32_v180(st180, gold20_180)
	var payload180: Dictionary = saved180.get("payload", {})
	var w_saved180: Array = payload180.get("w", [])
	expect(bool(saved180.get("applied", false)) == true and String(saved180.get("branch", "")) == "gear_save32" and String(saved180.get("key", "")) == "ow_gear_v32" and int(payload180.get("v", -1)) == 1 and w_saved180.size() == 2 and String(w_saved180[0]) == "swLight" and String(w_saved180[1]) == "swTwo" and String(payload180.get("cur", "")) == "swTwo" and String(saved180.get("gold_saved", "")) == "123" and is_equal_approx(float(saved180.get("gold_last", -1.0)), 123.7) and is_equal_approx(float(gold20_180.get("last", -1.0)), 123.7), "gear save32 payload lists owned weapons in source order with current weapon and the gold string a caller would write")
	var gold20_off180: Dictionary = {"init": false}
	var saved_off180: Dictionary = game._gear_save32_v180(st180, gold20_off180)
	var st_badgold180: Dictionary = game._gear_initial_state_v179()
	st_badgold180["gold"] = "x"
	var gold20_bad180: Dictionary = {"init": true}
	var saved_badgold180: Dictionary = game._gear_save32_v180(st_badgold180, gold20_bad180)
	var save_null180: Dictionary = game._gear_save32_v180(null, gold20_180)
	var payload_null180: Dictionary = game._gear_save_payload_v180(null)
	var payload_arr180: Dictionary = game._gear_save_payload_v180([])
	expect(saved_off180.get("gold_saved", "missing") == null and not gold20_off180.has("last") and saved_badgold180.get("gold_saved", "missing") == null and save_null180.is_empty() and payload_null180.is_empty() and payload_arr180.is_empty(), "gear save32 writes no gold when gold20 init is false or gold is not numeric and returns empty for invalid records")
	var lst180: Dictionary = game._gear_initial_state_v179()
	var lres180: Dictionary = game._gear_load32_v180(lst180, {"w": ["swKnight", "bogus", "swLight", 5], "cur": "swKnight"})
	var lowned180: Dictionary = lst180.get("owned", {})
	expect(bool(lres180.get("applied", false)) == true and int(lres180.get("loaded", -1)) == 2 and bool(lowned180.get("swKnight", false)) == true and bool(lowned180.get("swLight", false)) == true and String(lst180.get("weapon", "")) == "swKnight", "gear load32 applies owned weapons from the saved list and keeps a valid owned current weapon")
	var lst2_180: Dictionary = game._gear_initial_state_v179()
	var lres2_180: Dictionary = game._gear_load32_v180(lst2_180, {"w": ["swLong"], "cur": "swTwo"})
	expect(bool(lres2_180.get("applied", false)) == true and int(lres2_180.get("loaded", -1)) == 1 and String(lst2_180.get("weapon", "")) == "swLong", "gear load32 falls back to the first owned weapon when the saved current weapon is not owned")
	var lst3_180: Dictionary = game._gear_initial_state_v179()
	var lres3_180: Dictionary = game._gear_load32_v180(lst3_180, {"w": [], "cur": "swTwo"})
	var lnull180: Dictionary = game._gear_load32_v180(lst3_180, null)
	var lbad180: Dictionary = game._gear_load32_v180(lst3_180, {"w": "swLight"})
	var lnoown180: Dictionary = game._gear_load32_v180({"weapon": "swLight"}, {"w": ["swLight"], "cur": "swLight"})
	var lnullst180: Dictionary = game._gear_load32_v180(null, {"w": [], "cur": null})
	expect(bool(lres3_180.get("applied", false)) == true and int(lres3_180.get("loaded", -1)) == 0 and String(lst3_180.get("weapon", "")) == "swLight" and bool(lnull180.get("applied", true)) == false and bool(lbad180.get("applied", true)) == false and bool(lnoown180.get("applied", true)) == false and lnullst180.is_empty(), "gear load32 keeps the weapon with no owned weapons and refuses invalid saved data or records without owned")
	var sst180: Dictionary = game._gear_initial_state_v179()
	var sown180: Dictionary = sst180.get("owned", {})
	sown180["swCombat"] = true
	sown180["sword"] = true
	sown180["bdLeather"] = true
	sown180["bogus"] = true
	sst180["weapon"] = "sword"
	sst180["ranged"] = "bogus"
	sst180["shieldT"] = "shStrong"
	var sres180: Dictionary = game._gear_sanitize_v180(sst180)
	var snow180: Dictionary = sst180.get("owned", {})
	expect(bool(sres180.get("applied", false)) == true and int(sres180.get("owned_count", -1)) == 3 and bool(snow180.get("swLight", false)) == true and bool(snow180.get("swCombat", false)) == true and bool(snow180.get("bdLight", false)) == true and not snow180.has("sword") and not snow180.has("bogus") and String(sst180.get("weapon", "")) == "swLight" and sst180.get("ranged", "missing") == null and sst180.get("shieldT", "missing") == null, "gear sanitize rebuilds owned from the slot table maps legacy owned ids drops unknowns and fixes slots")
	var sst2_180: Dictionary = game._gear_initial_state_v179()
	var sown2_180: Dictionary = sst2_180.get("owned", {})
	sown2_180["hmMedium"] = true
	sown2_180["swTwo"] = true
	sown2_180["stHeavy"] = true
	sown2_180["bdLight"] = true
	sown2_180["shRound"] = true
	sst2_180["helmet"] = true
	sst2_180["weapon"] = "swTwo"
	sst2_180["shieldT"] = "shRound"
	sst2_180["bodyT"] = "bdLight"
	sst2_180["setT"] = "stHeavy"
	var sres2_180: Dictionary = game._gear_sanitize_v180(sst2_180)
	expect(bool(sres2_180.get("applied", false)) == true and sst2_180.get("helmet", "missing") == "missing" and sst2_180.get("helmT", "missing") == null and sst2_180.get("bodyT", "missing") == null and String(sst2_180.get("setT", "")) == "stHeavy" and sst2_180.get("shieldT", "missing") == null and String(sst2_180.get("weapon", "")) == "swTwo", "gear sanitize erases the legacy helmet flag clears helm and body under a set and drops the shield for a two handed weapon")
	var sst3_180: Dictionary = game._gear_initial_state_v179()
	var sown3_180: Dictionary = sst3_180.get("owned", {})
	sown3_180["swCurved"] = true
	sst3_180["weapon"] = "bogus"
	var sres3_180: Dictionary = game._gear_sanitize_v180(sst3_180)
	var sst4_180: Dictionary = {"weapon": "bogus"}
	var sres4_180: Dictionary = game._gear_sanitize_v180(sst4_180)
	expect(String(sst3_180.get("weapon", "")) == "swCurved" and String(sst4_180.get("weapon", "")) == "swLight" and (sst4_180.get("owned", {}) as Dictionary).size() == 37 and int(sres4_180.get("owned_count", -1)) == 0 and int(sres3_180.get("owned_count", -1)) == 1, "gear sanitize falls back to the first owned weapon or the start weapon when the equipped weapon is invalid")
	expect(game._gear_sanitize_v180(null).is_empty() and game._gear_sanitize_v180([]).is_empty() and game._gear_sanitize_v180("x").is_empty() and game._gear_recalc_dmg_v180(null).is_empty() and game._gear_recalc_dmg_v180([]).is_empty(), "gear sanitize and recalc return empty for invalid records")
	var rst180: Dictionary = game._gear_initial_state_v179()
	var rown180: Dictionary = rst180.get("owned", {})
	rown180["swKnight"] = true
	rst180["weapon"] = "swKnight"
	rst180["blades"] = 3
	rst180["ranged"] = "bogus"
	var rres180: Dictionary = game._gear_recalc_dmg_v180(rst180)
	expect(bool(rres180.get("applied", false)) == true and is_equal_approx(float(rres180.get("dmg", -1.0)), 66.0) and is_equal_approx(float(rst180.get("dmg", -1.0)), 66.0) and rst180.get("ranged", "missing") == null, "gear recalc runs sanitize then sets damage to weapon damage plus eight per blade")
	var rst2_180: Dictionary = game._gear_initial_state_v179()
	rst2_180["blades"] = "x"
	var rres2_180: Dictionary = game._gear_recalc_dmg_v180(rst2_180)
	expect(is_equal_approx(float(rres2_180.get("dmg", -1.0)), 26.0) and String(rst2_180.get("weapon", "")) == "swLight", "gear recalc treats a non numeric blades count as zero")
	var ast180: Dictionary = {"setT": "stHeavy", "bodyT": "bdHeavy", "helmT": "hmRoyal"}
	var a_set180: Array = game._gear_armor_v180(ast180)
	var bst180: Dictionary = {"bodyT": "bdHeavy", "helmT": "hmRoyal"}
	var a_pair180: Array = game._gear_armor_v180(bst180)
	var a_empty180: Array = game._gear_armor_v180({})
	var a_null180: Array = game._gear_armor_v180(null)
	expect(a_set180.size() == 2 and is_equal_approx(float(a_set180[0]), 0.34) and is_equal_approx(float(a_set180[1]), 0.0) and a_pair180.size() == 2 and is_equal_approx(float(a_pair180[0]), 0.23) and is_equal_approx(float(a_pair180[1]), 0.17) and is_equal_approx(float(a_empty180[0]), 0.0) and is_equal_approx(float(a_empty180[1]), 0.0) and is_equal_approx(float(a_null180[0]), 0.0) and is_equal_approx(float(a_null180[1]), 0.0), "gear armor returns the set reduction alone or body plus helm reductions and zeros for empty or invalid records")
	var red180: Dictionary = {"shieldT": "shLegend", "bodyT": "bdHeavy", "helmT": "hmRoyal"}
	var red_set180: Dictionary = {"setT": "stRoyal"}
	expect(is_equal_approx(game._gear_reduction_v180(red180), 0.409024) and is_equal_approx(game._gear_reduction_v180(red_set180), 0.6) and is_equal_approx(game._gear_reduction_v180({}), 1.0) and is_equal_approx(game._gear_reduction_v180(null), 1.0), "gear reduction multiplies one minus shield body and helm reductions with the set replacing body and helm")
	var freshw180: Array = game._gear_save_payload_v180(st180).get("w", [])
	freshw180.append("swKnight")
	var freshw2_180: Array = game._gear_save_payload_v180(st180).get("w", [])
	expect(freshw2_180.size() == 2 and not freshw2_180.has("swKnight"), "gear save payload returns a fresh weapon list on every call")
	expect(game._gear_truthy_v180(true) == true and game._gear_truthy_v180(false) == false and game._gear_truthy_v180(2) == true and game._gear_truthy_v180(0) == false and game._gear_truthy_v180(0.5) == true and game._gear_truthy_v180("") == false and game._gear_truthy_v180("x") == true and game._gear_truthy_v180(null) == false and game._gear_truthy_v180([]) == false and game._gear_truthy_v180([1]) == true and game._gear_truthy_v180({}) == false, "gear truthy mirrors javascript truthiness for the record values used here")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var rfin180: Dictionary = game._gear_recalc_dmg_v180(rst180)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and bool(rfin180.get("applied", false)) == true, "gear recalc exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 181 (#11 slice 73): source
	# gearCur, gearOn, arrowDmgOf,
	# arrowDmg and shootCdV at
	# :5303-5307 over caller records.
	# gearImg onward is DOM/toast coupled
	# and losClear stays excluded.
	# Production shop UI untouched.
	var cur181: Dictionary = {"weapon": "swKnight", "ranged": "bowLong", "quiver": "quArrows", "shieldT": "shRound", "helmT": "hmLight", "bodyT": "bdLight", "setT": "stLight", "hand": "sword", "owned": {"swKnight": true}}
	expect(String(game._gear_current_v181(cur181, "w")) == "swKnight" and String(game._gear_current_v181(cur181, "r")) == "bowLong" and String(game._gear_current_v181(cur181, "q")) == "quArrows" and String(game._gear_current_v181(cur181, "s")) == "shRound" and String(game._gear_current_v181(cur181, "h")) == "hmLight" and String(game._gear_current_v181(cur181, "b")) == "bdLight" and String(game._gear_current_v181(cur181, "set")) == "stLight", "gear current returns the equipped id for every source slot")
	expect(game._gear_current_v181(cur181, "bogus") == null and game._gear_current_v181(cur181, null) == null and game._gear_current_v181(cur181, 5) == null and game._gear_current_v181({}, "w") == null and game._gear_current_v181({}, "set") == null, "gear current returns null for unknown slots and missing fields")
	expect(game._gear_current_v181(null, "w") == null and game._gear_current_v181([], "w") == null and game._gear_current_v181("x", "w") == null, "gear current returns null for invalid records")
	expect(game._gear_on_v181(cur181, "swKnight") == true and game._gear_on_v181(cur181, "hmLight") == true and game._gear_on_v181(cur181, "bowLong") == true, "gear on is true for the equipped weapon and for equipped non weapon pieces")
	var fist181: Dictionary = {"weapon": "swKnight", "hand": "fist", "owned": {"swKnight": true}}
	expect(game._gear_on_v181(fist181, "swKnight") == false, "gear on is false for an equipped weapon while the hand is a fist")
	var unowned181: Dictionary = {"weapon": "swKnight", "hand": "sword", "owned": {}}
	expect(game._gear_on_v181(unowned181, "swKnight") == false and game._gear_on_v181({"weapon": "swKnight", "hand": "sword"}, "swKnight") == false, "gear on is false for a weapon that is not owned")
	expect(game._gear_on_v181(cur181, "swLight") == false and game._gear_on_v181(cur181, "bowMedium") == false and game._gear_on_v181(cur181, "bogus") == false and game._gear_on_v181(cur181, "") == false and game._gear_on_v181(cur181, null) == false and game._gear_on_v181(cur181, 5) == false, "gear on is false for mismatched unknown empty and non string ids")
	expect(game._gear_on_v181(null, "swKnight") == false and game._gear_on_v181([], "swKnight") == false and game._gear_on_v181("x", "swKnight") == false, "gear on is false for invalid records")
	expect(is_equal_approx(game._gear_arrow_damage_of_v181("bowMedium", "quArrows"), 30.0) and is_equal_approx(game._gear_arrow_damage_of_v181("xbow", "quBolts"), 50.0), "arrow damage of adds the quiver bonus when ranged and quiver ammo match")
	expect(is_equal_approx(game._gear_arrow_damage_of_v181("bowMedium", "quBolts"), 24.0) and is_equal_approx(game._gear_arrow_damage_of_v181("xbow", "quArrows"), 42.0), "arrow damage of adds no bonus when the ammo types differ")
	expect(is_equal_approx(game._gear_arrow_damage_of_v181(null, "quArrows"), 18.0) and is_equal_approx(game._gear_arrow_damage_of_v181("bogus", "quArrows"), 18.0) and is_equal_approx(game._gear_arrow_damage_of_v181("", null), 18.0), "arrow damage of falls back to eighteen with no known ranged weapon")
	expect(is_equal_approx(game._gear_arrow_damage_of_v181("bowLong", null), 30.0) and is_equal_approx(game._gear_arrow_damage_of_v181("bowLong", "bogus"), 30.0) and is_equal_approx(game._gear_arrow_damage_of_v181(5, "quArrows"), 18.0), "arrow damage of uses the ranged damage alone without a known quiver")
	expect(is_equal_approx(game._gear_arrow_damage_v181(cur181), 36.0) and is_equal_approx(game._gear_arrow_damage_v181({"ranged": "xbowLight", "quiver": "quBolts"}), 42.0), "arrow damage reads the equipped ranged weapon and quiver from the caller record")
	expect(is_equal_approx(game._gear_arrow_damage_v181({}), 18.0) and is_equal_approx(game._gear_arrow_damage_v181(null), 18.0) and is_equal_approx(game._gear_arrow_damage_v181([]), 18.0), "arrow damage falls back to eighteen for empty or invalid records")
	expect(is_equal_approx(game._gear_shoot_cd_v181(cur181), 0.55) and is_equal_approx(game._gear_shoot_cd_v181({"ranged": "xbow"}), 0.95) and is_equal_approx(game._gear_shoot_cd_v181({"ranged": "bowMedium"}), 0.45), "shoot cooldown returns the equipped ranged weapon cooldown")
	expect(is_equal_approx(game._gear_shoot_cd_v181({}), 0.45) and is_equal_approx(game._gear_shoot_cd_v181({"ranged": "bogus"}), 0.45) and is_equal_approx(game._gear_shoot_cd_v181({"ranged": 5}), 0.45) and is_equal_approx(game._gear_shoot_cd_v181(null), 0.45) and is_equal_approx(game._gear_shoot_cd_v181([]), 0.45), "shoot cooldown defaults to 0.45 for missing unknown or invalid ranged values")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var cdfin181: float = game._gear_shoot_cd_v181(cur181)
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(cdfin181, 0.55), "shoot cooldown exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 182 (#11 slice 74): source
	# gearImg, equipItem, GEAR_GROUPS
	# and renderEqList at :5308-5337
	# over caller records. Toast is
	# returned as data, no DOM wiring,
	# GV material and losClear excluded.
	var lt182: String = char(60)
	var grp182: Array = game._gear_groups_v182()
	expect(grp182.size() == 7 and String((grp182[0] as Array)[0]) == "w" and String((grp182[0] as Array)[1]) == "السيوف" and String((grp182[3] as Array)[0]) == "s" and String((grp182[3] as Array)[1]) == "الدروع اليدوية" and String((grp182[6] as Array)[0]) == "set" and String((grp182[6] as Array)[1]) == "الأطقم", "gear groups returns the seven source slot labels in source order")
	var eimg182: String = lt182 + "img src=\"./weapons/icons/sword-light.webp\" alt=\"\" draggable=\"false\" decoding=\"async\" onerror=\"this.style.visibility='hidden'\">"
	expect(game._gear_image_v182("swLight", null, "") == eimg182, "gear image returns the img tag without a class when no class is given")
	var eimgarm182: String = lt182 + "img class=\"eqTI\" src=\"./armour/icons/helmet-light.webp\" alt=\"\" draggable=\"false\" decoding=\"async\" onerror=\"this.style.visibility='hidden'\">"
	expect(game._gear_image_v182("hmLight", "eqTI", "") == eimgarm182, "gear image returns the img tag with the given class and armour icon path")
	var efb182: String = lt182 + "svg class=\"ic \" viewBox=\"0 0 24 24\">" + lt182 + "path d=\"M1\"/>" + lt182 + "/svg>"
	expect(game._gear_image_v182("bogus", "eqTI", lt182 + "path d=\"M1\"/>") == efb182, "gear image falls back to the caller supplied svg body and ignores the class in the fallback")
	var eempty182: String = lt182 + "svg class=\"ic \" viewBox=\"0 0 24 24\">" + lt182 + "/svg>"
	expect(game._gear_image_v182("", null, "") == eempty182 and game._gear_image_v182(null, null, null) == eempty182 and game._gear_image_v182(5, null, 5) == eempty182, "gear image returns an empty svg fallback for empty and invalid ids")
	expect(game._gear_image_v182("swLight", "", "") == eimg182 and game._gear_image_v182("swLight", 5, "") == eimg182, "gear image adds no class for an empty or non string class")
	var eqw182: Dictionary = {"weapon": "swLight", "shieldT": "shRound", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true, "shRound": true}}
	var rw182: Dictionary = game._gear_equip_item_v182(eqw182, "swKnight")
	expect(bool(rw182.get("applied", false)) == true and String(rw182.get("toast", "")) == "جهّزتَ سيف فارس" and String(eqw182.get("weapon", "")) == "swKnight" and String(eqw182.get("shieldT", "")) == "shRound" and bool(rw182.get("recalced", false)) == true and is_equal_approx(float(rw182.get("dmg", -1.0)), 42.0) and bool(rw182.get("render_inv", true)) == false and String((rw182.get("save", {}) as Dictionary).get("cur", "")) == "swKnight", "equip weapon sets the weapon returns its save payload and recalcs without dropping a one handed shield")
	var eq2182: Dictionary = {"weapon": "swLight", "shieldT": "shRound", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swTwo": true, "shRound": true}}
	var r2182: Dictionary = game._gear_equip_item_v182(eq2182, "swTwo")
	expect(bool(r2182.get("applied", false)) == true and String(r2182.get("toast", "")) == "جهّزتَ سيف مزدوج اليد — يحتاج اليدين فأنزلتَ الدرع اليدوي" and eq2182.get("shieldT", null) == null and is_equal_approx(float(r2182.get("dmg", -1.0)), 50.0) and String((r2182.get("save", {}) as Dictionary).get("cur", "")) == "swTwo", "equip two handed weapon drops the held shield and reports it")
	var eqr182: Dictionary = {"weapon": "swLight", "ranged": null, "blades": 0, "owned": {"swLight": true, "bowLong": true}}
	var rr182a: Dictionary = game._gear_equip_item_v182(eqr182, "bowLong")
	var rr182b: Dictionary = game._gear_equip_item_v182(eqr182, "bowLong")
	expect(bool(rr182a.get("applied", false)) == true and String(rr182a.get("toast", "")) == "حملتَ قوس طويل" and String(rr182b.get("toast", "")) == "أنزلتَ قوس طويل" and eqr182.get("ranged", null) == null, "equip ranged toggles the ranged weapon on and off")
	var eqq182: Dictionary = {"weapon": "swLight", "quiver": null, "blades": 0, "owned": {"swLight": true, "quArrows": true}}
	var rq182a: Dictionary = game._gear_equip_item_v182(eqq182, "quArrows")
	var rq182b: Dictionary = game._gear_equip_item_v182(eqq182, "quArrows")
	expect(bool(rq182a.get("applied", false)) == true and String(rq182a.get("toast", "")) == "علّقتَ سهام" and String(rq182b.get("toast", "")) == "أنزلتَ سهام" and eqq182.get("quiver", null) == null, "equip quiver toggles the quiver on and off")
	var eqs182: Dictionary = {"weapon": "swLight", "shieldT": null, "blades": 0, "owned": {"swLight": true, "shRound": true}}
	var rs182a: Dictionary = game._gear_equip_item_v182(eqs182, "shRound")
	var rs182b: Dictionary = game._gear_equip_item_v182(eqs182, "shRound")
	expect(bool(rs182a.get("applied", false)) == true and String(rs182a.get("toast", "")) == "حملتَ درع دائري" and String(rs182b.get("toast", "")) == "أنزلتَ الدرع" and eqs182.get("shieldT", null) == null, "equip shield toggles on and off behind a one handed weapon")
	var eqb182: Dictionary = {"weapon": "swTwo", "shieldT": null, "blades": 0, "dmg": 999, "owned": {"swTwo": true, "shRound": true}}
	var rb182: Dictionary = game._gear_equip_item_v182(eqb182, "shRound")
	expect(bool(rb182.get("applied", true)) == false and String(rb182.get("toast", "")) == "سيف مزدوج اليد يحتاج اليدين — جهّز سيفاً بيد واحدة لتحمل الدرع" and eqb182.get("shieldT", null) == null and bool(rb182.get("recalced", true)) == false and int(eqb182.get("dmg", 0)) == 999, "equip shield is blocked behind a two handed weapon without recalc")
	var eqh182: Dictionary = {"weapon": "swLight", "helmT": null, "setT": "stLight", "blades": 0, "owned": {"swLight": true, "hmLight": true, "stLight": true}}
	var rh182a: Dictionary = game._gear_equip_item_v182(eqh182, "hmLight")
	var rh182b: Dictionary = game._gear_equip_item_v182(eqh182, "hmLight")
	expect(bool(rh182a.get("applied", false)) == true and String(rh182a.get("toast", "")) == "ارتديتَ خوذة خفيفة" and eqh182.get("setT", null) == null and String(rh182b.get("toast", "")) == "خلعتَ الخوذة" and eqh182.get("helmT", null) == null, "equip helmet toggles and clears the set when worn")
	var eqbd182: Dictionary = {"weapon": "swLight", "bodyT": null, "setT": "stLight", "blades": 0, "owned": {"swLight": true, "bdLight": true, "stLight": true}}
	var rbd182a: Dictionary = game._gear_equip_item_v182(eqbd182, "bdLight")
	var rbd182b: Dictionary = game._gear_equip_item_v182(eqbd182, "bdLight")
	expect(bool(rbd182a.get("applied", false)) == true and String(rbd182a.get("toast", "")) == "ارتديتَ درع خفيف" and eqbd182.get("setT", null) == null and String(rbd182b.get("toast", "")) == "خلعتَ الدرع" and eqbd182.get("bodyT", null) == null, "equip body toggles and clears the set when worn")
	var eqset182: Dictionary = {"weapon": "swLight", "helmT": "hmLight", "bodyT": "bdLight", "setT": null, "blades": 0, "owned": {"swLight": true, "hmLight": true, "bdLight": true, "stLight": true}}
	var rset182a: Dictionary = game._gear_equip_item_v182(eqset182, "stLight")
	var rset182b: Dictionary = game._gear_equip_item_v182(eqset182, "stLight")
	expect(bool(rset182a.get("applied", false)) == true and String(rset182a.get("toast", "")) == "ارتديتَ طقم خفيف (خوذة ودرع)" and rset182a.get("slot", null) == "set" and eqset182.get("helmT", null) == null and eqset182.get("bodyT", null) == null and String(rset182b.get("toast", "")) == "خلعتَ الطقم" and eqset182.get("setT", null) == null, "equip set toggles and clears helmet and body when worn")
	var equ182: Dictionary = {"weapon": "swLight", "blades": 0, "owned": {}}
	var ru182: Dictionary = game._gear_equip_item_v182(equ182, "swKnight")
	expect(bool(ru182.get("applied", true)) == false and ru182.get("toast", null) == null and String(equ182.get("weapon", "")) == "swLight" and bool(ru182.get("recalced", true)) == false, "equip refuses a piece that is not owned")
	var ek182: Dictionary = {"weapon": "swLight", "owned": {"bogus": true}}
	var rk182: Dictionary = game._gear_equip_item_v182(ek182, "bogus")
	expect(bool(rk182.get("applied", true)) == false and rk182.get("slot", null) == null and rk182.get("toast", null) == null and bool(rk182.get("recalced", true)) == false, "equip refuses an owned id with no known slot")
	var eli182: Dictionary = {"weapon": "swLight", "owned": {"swLight": true}}
	var rli182: Dictionary = game._gear_equip_item_v182(eli182, 5)
	expect(game._gear_equip_item_v182(null, "swLight").is_empty() and game._gear_equip_item_v182([], "swLight").is_empty() and bool(rli182.get("applied", true)) == false and rli182.get("kind", null) == null and bool(game._gear_equip_item_v182(eli182, "").get("applied", true)) == false and bool(game._gear_equip_item_v182(eli182, null).get("applied", true)) == false, "equip returns empty for invalid records and refuses invalid kinds")
	var lst182: Dictionary = {"weapon": "swLight", "owned": {"swLight": true}}
	var lno182: Dictionary = game._gear_owned_list_v182(lst182, false)
	expect(bool(lno182.get("applied", true)) == false and String(lno182.get("html", "x")) == "" and (lno182.get("groups", [1]) as Array).size() == 0 and bool(lno182.get("handlers_bound", true)) == false, "owned list returns early with no html when the caller has no element")
	expect(game._gear_owned_list_v182(null, true).is_empty() and game._gear_owned_list_v182([], true).is_empty() and game._gear_owned_list_v182("x", true).is_empty(), "owned list returns empty for invalid records")
	var lempty182: Dictionary = game._gear_owned_list_v182({"weapon": "swLight", "owned": {}}, true)
	var ehint182: String = lt182 + "div class=\"hint\">لا توجد معدات مشتراة بعد، اشترِ من محل الحداد." + lt182 + "/div>"
	expect(bool(lempty182.get("applied", false)) == true and String(lempty182.get("html", "")) == ehint182 and (lempty182.get("groups", [1]) as Array).size() == 0, "owned list shows the hint html when nothing is owned")
	var lexst182: Dictionary = {"weapon": "swLight", "hand": "sword", "helmT": "hmLight", "owned": {"swLight": true, "swKnight": true, "hmLight": true}}
	var lex182: Dictionary = game._gear_owned_list_v182(lexst182, true)
	var lbna182: String = lt182 + "button class=\"chip eqb eqT on\" data-eq=\"swLight\" aria-pressed=\"true\" aria-label=\"مُجهَّز: سيف خفيف\">" + lt182 + "img class=\"eqTI\" src=\"./weapons/icons/sword-light.webp\" alt=\"\" draggable=\"false\" decoding=\"async\" onerror=\"this.style.visibility='hidden'\">" + lt182 + "span>سيف خفيف" + lt182 + "/span>" + lt182 + "i>✓" + lt182 + "/i>" + lt182 + "/button>"
	var lbnb182: String = lt182 + "button class=\"chip eqb eqT\" data-eq=\"swKnight\" aria-pressed=\"false\" aria-label=\"تجهيز: سيف فارس\">" + lt182 + "img class=\"eqTI\" src=\"./weapons/icons/sword-knight.webp\" alt=\"\" draggable=\"false\" decoding=\"async\" onerror=\"this.style.visibility='hidden'\">" + lt182 + "span>سيف فارس" + lt182 + "/span>" + lt182 + "/button>"
	var lbnc182: String = lt182 + "button class=\"chip eqb eqT on\" data-eq=\"hmLight\" aria-pressed=\"true\" aria-label=\"مُجهَّز: خوذة خفيفة\">" + eimgarm182 + lt182 + "span>خوذة خفيفة" + lt182 + "/span>" + lt182 + "i>✓" + lt182 + "/i>" + lt182 + "/button>"
	var lexp182: String = lt182 + "div class=\"eqGrp\">" + lt182 + "b class=\"eqGh\">السيوف" + lt182 + "/b>" + lt182 + "div class=\"eqTiles\">" + lbna182 + lbnb182 + lt182 + "/div>" + lt182 + "/div>" + lt182 + "div class=\"eqGrp\">" + lt182 + "b class=\"eqGh\">الخوذ" + lt182 + "/b>" + lt182 + "div class=\"eqTiles\">" + lbnc182 + lt182 + "/div>" + lt182 + "/div>"
	var lgroups182: Array = lex182.get("groups", [])
	expect(bool(lex182.get("applied", false)) == true and String(lex182.get("html", "")) == lexp182 and bool(lex182.get("handlers_bound", true)) == false and lgroups182.size() == 2 and String((lgroups182[0] as Dictionary).get("slot", "")) == "w" and String((lgroups182[1] as Dictionary).get("slot", "")) == "h" and (((lgroups182[0] as Dictionary).get("ids", []) as Array)[0] == "swLight") and (((lgroups182[0] as Dictionary).get("ids", []) as Array)[1] == "swKnight") and bool((((lgroups182[0] as Dictionary).get("tiles", []) as Array)[0] as Dictionary).get("on", false)) == true and bool((((lgroups182[0] as Dictionary).get("tiles", []) as Array)[1] as Dictionary).get("on", true)) == false, "owned list groups owned pieces by slot with exact html and on flags and no handlers bound")
	game.preset_pop = 0.35
	game._apply_preset_to_render_nodes()
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var finst182: Dictionary = {"weapon": "swLight", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true}}
	var fin182: Dictionary = game._gear_equip_item_v182(finst182, "swKnight")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(float(fin182.get("dmg", -1.0)), 42.0), "equip exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 183 (#11 slice 75): source
	# GV_OFF/GV/gearGlb/gvTpl/gvFrame/
	# gvApply at :5340-5390 over caller
	# records. No loader run, no node or
	# window wiring; gearVisSync and
	# losClear excluded.
	var off183: Dictionary = game._gear_visual_offsets_v183()
	expect(is_equal_approx(float(off183.get("grip", -1.0)), 0.0) and String((off183.get("shield", {}) as Dictionary).get("bone", "")) == "LeftForeArm" and (off183.get("shield", {}) as Dictionary).get("p", []) == [-6.231, 13.8217, -3.185] and (off183.get("shield", {}) as Dictionary).get("q", []) == [0.80473, -0.28267, -0.4974, 0.15843] and is_equal_approx(float((off183.get("shield", {}) as Dictionary).get("s", -1.0)), 100.00298) and String((off183.get("bowBack", {}) as Dictionary).get("bone", "")) == "Spine" and (off183.get("bowBack", {}) as Dictionary).get("p", []) == [-5.8279, -6.0634, -14.774], "gear visual offsets return the source grip and shield and bow back layouts")
	expect((off183.get("xbowBack", {}) as Dictionary).get("p", []) == [-6.7314, -11.7747, -15.5256] and (off183.get("xbowBack", {}) as Dictionary).get("q", []) == [-0.18246, 0.94933, -0.14769, -0.20894] and is_equal_approx(float((off183.get("xbowBack", {}) as Dictionary).get("s", -1.0)), 100.00011) and String((off183.get("quiver", {}) as Dictionary).get("bone", "")) == "Spine" and (off183.get("quiver", {}) as Dictionary).get("p", []) == [4.0306, -11.403, -15.3208] and (off183.get("quiver", {}) as Dictionary).get("q", []) == [0.22318, 0.94059, -0.22043, -0.12993], "gear visual offsets return the source crossbow back and quiver layouts")
	expect(game._gear_glb_url_v183("swLight") == "./weapons/sword-light.glb" and game._gear_glb_url_v183("bowLong") == "./weapons/bow-long.glb" and game._gear_glb_url_v183("xbow") == "./weapons/crossbow.glb" and game._gear_glb_url_v183("quArrows") == "./weapons/quiver-arrows.glb" and game._gear_glb_url_v183("shRound") == "./weapons/shield-round.glb" and game._gear_glb_url_v183("hmLight") == "" and game._gear_glb_url_v183("bdRoyal") == "" and game._gear_glb_url_v183("stLight") == "" and game._gear_glb_url_v183("bogus") == "" and game._gear_glb_url_v183("") == "" and game._gear_glb_url_v183(5) == "", "gear glb url returns the weapons path only for defs without a directory flag")
	var cache183a: Dictionary = game._gear_visual_cache_v183()
	var plan183a: Dictionary = game._gear_template_plan_v183(cache183a, "swLight")
	expect(bool(plan183a.get("applied", false)) == true and String(plan183a.get("state", "")) == "loading_started" and String(plan183a.get("url", "")) == "./weapons/sword-light.glb" and bool(plan183a.get("loader_needed", false)) == true and int(plan183a.get("ver", -1)) == 0 and (cache183a.get("tpl", {}) as Dictionary).get("swLight", -1) == 0 and bool((plan183a.get("mesh_ops", {}) as Dictionary).get("cast_shadow", false)) == true and bool((plan183a.get("mesh_ops", {}) as Dictionary).get("frustum_culled", true)) == false and is_equal_approx(float((plan183a.get("mesh_ops", {}) as Dictionary).get("env_map_intensity", -1.0)), 0.5), "gear template plan marks loading and reports the source mesh ops without running a loader")
	expect(String(game._gear_template_plan_v183(cache183a, "swLight").get("state", "")) == "loading" and bool(game._gear_template_plan_v183(cache183a, "swLight").get("loader_needed", true)) == false, "gear template plan returns loading while the caller owes the load")
	var loaded183: Dictionary = game._gear_template_loaded_v183(cache183a, "swLight", {"scene": "sword-light"})
	expect(bool(loaded183.get("applied", false)) == true and String(loaded183.get("state", "")) == "ready" and int(loaded183.get("ver", -1)) == 1 and int(cache183a.get("ver", -1)) == 1 and String(game._gear_template_plan_v183(cache183a, "swLight").get("state", "")) == "ready" and String(((loaded183.get("template", {}) as Dictionary).get("scene", ""))) == "sword-light", "gear template loaded stores the caller template and bumps the version")
	var cache183b: Dictionary = game._gear_visual_cache_v183()
	var plan183c: Dictionary = game._gear_template_plan_v183(cache183b, "swKnight")
	var failed183: Dictionary = game._gear_template_failed_v183(cache183b, "swKnight")
	var tpl183b: Dictionary = cache183b.get("tpl", {})
	expect(String(plan183c.get("state", "")) == "loading_started" and bool(failed183.get("applied", false)) == true and String(failed183.get("state", "")) == "failed" and int(failed183.get("ver", -1)) == 1 and bool(tpl183b.has("swKnight")) == true and tpl183b.get("swKnight", 7) == null and String(failed183.get("warn", "")) == "[gear] تعذّر تحميل ./weapons/sword-knight.glb — يبقى الشكل الافتراضي" and String(game._gear_template_plan_v183(cache183b, "swKnight").get("state", "")) == "failed", "gear template failed marks the failure clears the template and returns the source warning text")
	expect(game._gear_template_plan_v183(null, "swLight").is_empty() and String(game._gear_template_plan_v183(cache183a, "").get("state", "")) == "none" and String(game._gear_template_plan_v183(cache183a, "hmLight").get("state", "")) == "none" and game._gear_template_loaded_v183(cache183a, "swLight", null).is_empty() and game._gear_template_failed_v183(null, "swLight").is_empty(), "gear template helpers refuse invalid caches ids and templates")
	var pos183a: Array = [Vector3(4.0, 0.0, 0.0), Vector3(99.0, 0.0, 0.0), Vector3(-4.0, 0.0, 0.0), Vector3(0.0, 99.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 99.0), Vector3(0.0, -1.0, 0.0)]
	var math183a: Dictionary = game._gear_sword_frame_math_v183(pos183a, Vector3(0.0, 0.0, 5.0), 0.0, 8.0, 2.0)
	var bd183a: Vector3 = math183a.get("bd", Vector3.ZERO)
	var e183a: Vector3 = math183a.get("e", Vector3.ZERO)
	var x183a: Vector3 = math183a.get("x", Vector3.ZERO)
	expect(bool(math183a.get("has_q", false)) == true and bd183a == Vector3(0.0, 0.0, 1.0) and 0.000001 > e183a.distance_to(Vector3(1.0, 0.0, 0.0)) and 0.000001 > x183a.distance_to(Vector3(0.0, 1.0, 0.0)) and math183a.get("gp", Vector3(9.0, 9.0, 9.0)) == Vector3.ZERO and is_equal_approx(float(math183a.get("sc", -1.0)), 4.0) and (math183a.get("q", null) is Quaternion), "sword frame math takes the blade direction from the mesh position and derives the perpendicular frame every second vertex")
	var math183b: Dictionary = game._gear_sword_frame_math_v183([Vector3(1.0, 0.0, 0.0), Vector3(0.0, 3.0, 0.0)], Vector3(0.01, 0.0, 0.0), 2.5, 6.0, 0.0)
	expect(bool(math183b.get("has_q", false)) == true and math183b.get("bd", Vector3.ZERO) == Vector3(0.0, 1.0, 0.0) and math183b.get("gp", Vector3.ZERO) == Vector3(0.0, 2.5, 0.0) and math183b.get("x", Vector3.ZERO) == Vector3(0.0, 0.0, -1.0) and is_equal_approx(float(math183b.get("sc", -1.0)), 6.0), "sword frame math falls back to the farthest vertex when the mesh position is tiny and treats a zero sword scale as one")
	expect(game._gear_sword_frame_math_v183(null, Vector3(0.0, 0.0, 5.0), 0.0, 1.0, 1.0).is_empty() and bool(game._gear_sword_frame_math_v183([], Vector3.ZERO, 0.0, 1.0, 1.0).get("has_q", true)) == false, "sword frame math refuses invalid geometry and reports no quaternion for a degenerate result")
	var rec183a: Dictionary = {"sw": true, "sm": true, "fa": true, "sp": true, "has_geometry": true, "sword_position": Vector3(0.0, 0.0, 5.0), "positions": pos183a, "grip": 0.0, "root_scale_x": 8.0, "sword_scale_x": 2.0}
	var cache183d: Dictionary = game._gear_visual_cache_v183()
	var frame183a: Dictionary = game._gear_frame_plan_v183(cache183d, "root1", rec183a)
	var frame183b: Dictionary = game._gear_frame_plan_v183(cache183d, "root1", {})
	expect(String(frame183a.get("state", "")) == "computed" and bool(((frame183a.get("frame", {}) as Dictionary).get("q", null)) is Quaternion) == true and String(frame183b.get("state", "")) == "cached" and bool(((frame183b.get("frame", {}) as Dictionary).get("q", null)) is Quaternion) == true and game._gear_frame_plan_v183(null, "root1", rec183a).is_empty(), "gear frame plan computes once per caller root then returns the cached frame")
	var rec183b: Dictionary = {"sw": true, "sm": true, "fa": false, "sp": false, "has_geometry": false}
	var frame183c: Dictionary = game._gear_frame_plan_v183(cache183d, "root2", rec183b)
	var fr183c: Dictionary = frame183c.get("frame", {})
	expect(String(frame183c.get("state", "")) == "computed" and fr183c.get("q", 7) == null and bool(fr183c.has("gp")) == false and bool(fr183c.get("fa", true)) == false and bool(fr183c.get("sp", true)) == false, "gear frame plan without geometry caches the nodes with no quaternion or grip point")
	var cache183e: Dictionary = game._gear_visual_cache_v183()
	game._gear_template_loaded_v183(cache183e, "swKnight", {"scene": "sword-knight"})
	game._gear_template_loaded_v183(cache183e, "shRound", {"scene": "shield-round"})
	game._gear_template_loaded_v183(cache183e, "bowLong", {"scene": "bow-long"})
	game._gear_template_loaded_v183(cache183e, "quArrows", {"scene": "quiver-arrows"})
	var st183a: Dictionary = {"weapon": "swKnight", "shieldT": "shRound", "ranged": "bowLong", "quiver": "quArrows"}
	var app183a: Dictionary = game._gear_visual_apply_plan_v183(st183a, cache183e, "root1", rec183a, 2)
	var adds183a: Array = app183a.get("additions", [])
	expect(bool(app183a.get("applied", false)) == true and String(app183a.get("key", "")) == "swKnight|shRound|bowLong|quArrows|4" and adds183a.size() == 4 and String((adds183a[0] as Dictionary).get("kind", "")) == "weapon" and String((adds183a[0] as Dictionary).get("parent", "")) == "sw" and String((adds183a[0] as Dictionary).get("layout", "")) == "frame" and String((adds183a[1] as Dictionary).get("kind", "")) == "shield" and String((adds183a[1] as Dictionary).get("parent", "")) == "fa" and int((adds183a[1] as Dictionary).get("gvS", -1)) == 1 and String((adds183a[2] as Dictionary).get("layout", "")) == "bowBack" and String((adds183a[2] as Dictionary).get("gvR", "")) == "bowLong" and String((adds183a[3] as Dictionary).get("kind", "")) == "quiver" and bool(app183a.get("ok_weapon", false)) == true and bool(app183a.get("sword_mesh_visible", true)) == false and int(app183a.get("removed_old", -1)) == 0 and int(app183a.get("removed_stale", -1)) == 2, "gear visual apply plans weapon shield bow and quiver additions in source order with tags and hides the default sword")
	var app183b: Dictionary = game._gear_visual_apply_plan_v183(st183a, cache183e, "root1", {}, 5)
	expect(bool(app183b.get("applied", true)) == false and String(app183b.get("state", "")) == "cache_hit" and (app183b.get("additions", [1]) as Array).size() == 0 and String(app183b.get("key", "")) == "swKnight|shRound|bowLong|quArrows|4", "gear visual apply returns the cache hit early return for an unchanged key")
	var cache183f: Dictionary = {"tpl": {"shRound": {"scene": "shield-round"}}, "fail": {}, "ver": 0, "frames": {}, "states": {}, "loader_ready": false}
	var st183b: Dictionary = {"weapon": "swLight", "shieldT": "shRound", "ranged": "xbowLight", "quiver": null}
	var app183c: Dictionary = game._gear_visual_apply_plan_v183(st183b, cache183f, "root9", rec183a, 0)
	var adds183c: Array = app183c.get("additions", [])
	var lreq183c: Array = app183c.get("loader_requests", [])
	expect(bool(app183c.get("applied", false)) == true and String(app183c.get("key", "")) == "swLight|shRound|xbowLight||0" and adds183c.size() == 1 and String((adds183c[0] as Dictionary).get("kind", "")) == "shield" and lreq183c.size() == 2 and String((lreq183c[0] as Dictionary).get("kind", "")) == "weapon" and String((lreq183c[0] as Dictionary).get("url", "")) == "./weapons/sword-light.glb" and String((lreq183c[1] as Dictionary).get("kind", "")) == "ranged" and String((lreq183c[1] as Dictionary).get("url", "")) == "./weapons/crossbow-light.glb" and bool((lreq183c[0] as Dictionary).get("loader_needed", false)) == true and bool(app183c.get("ok_weapon", true)) == false and bool(app183c.get("sword_mesh_visible", false)) == true, "gear visual apply requests missing templates through the cache plan keeps the default sword visible and skips the absent quiver")
	var st183c: Dictionary = {"weapon": "swLight", "shieldT": null, "ranged": "bogus", "quiver": null}
	var app183d: Dictionary = game._gear_visual_apply_plan_v183(st183c, cache183f, "root10", rec183a, 0)
	expect(app183d.get("ranged", 7) == null and String(app183d.get("key", "")) == "swLight||||0" and (app183d.get("additions", [1]) as Array).size() == 0, "gear visual apply drops an unknown ranged piece from the key and adds nothing")
	expect(game._gear_visual_apply_plan_v183(null, cache183f, "root11", rec183a, 0).is_empty() and game._gear_visual_apply_plan_v183(st183b, null, "root11", rec183a, 0).is_empty() and game._gear_visual_apply_plan_v183(st183b, cache183f, "", rec183a, 0).is_empty(), "gear visual apply refuses invalid records caches and roots")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var finst183: Dictionary = {"weapon": "swLight", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true}}
	var fin183: Dictionary = game._gear_equip_item_v182(finst183, "swKnight")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(float(fin183.get("dmg", -1.0)), 42.0), "visual plans exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 184 (#11 slice 76): source
	# gearVisSync at :5391-5396 as a caller
	# target plan, SHOPQ/SHOPUI initial at
	# :5398-5399 and ICONS additions at
	# :5400-5406 as plain data. No node
	# chain walked, no window/INV read, no
	# shop-window DOM; SHOP_ART and part-002
	# shop window and losClear excluded.
	var cache184a: Dictionary = game._gear_visual_cache_v183()
	var sync184a: Dictionary = game._gear_vis_sync_plan_v184(cache184a, "mainRoot", false, "dollRoot")
	var tg184a: Array = sync184a.get("targets", [])
	expect(bool(sync184a.get("applied", false)) == true and String(sync184a.get("state", "")) == "planned" and tg184a.size() == 1 and String((tg184a[0] as Dictionary).get("kind", "")) == "main" and String((tg184a[0] as Dictionary).get("root", "")) == "mainRoot", "gear vis sync plans main target only when inventory closed")
	var sync184b: Dictionary = game._gear_vis_sync_plan_v184(cache184a, "mainRoot", true, "dollRoot")
	var tg184b: Array = sync184b.get("targets", [])
	expect(tg184b.size() == 2 and String((tg184b[0] as Dictionary).get("kind", "")) == "main" and String((tg184b[1] as Dictionary).get("kind", "")) == "doll" and String((tg184b[1] as Dictionary).get("root", "")) == "dollRoot", "gear vis sync plans main then doll when inventory open and doll present")
	expect((game._gear_vis_sync_plan_v184(game._gear_visual_cache_v183(), "mainRoot", true, null).get("targets", []) as Array).size() == 1 and (game._gear_vis_sync_plan_v184(game._gear_visual_cache_v183(), "mainRoot", false, "dollRoot").get("targets", []) as Array).size() == 1, "gear vis sync skips doll when doll missing or inventory closed")
	var cache184b: Dictionary = game._gear_visual_cache_v183()
	var err184a: Dictionary = game._gear_vis_sync_plan_v184(cache184b, "mainRoot", false, null, "boom")
	expect(bool(err184a.get("applied", true)) == false and String(err184a.get("state", "")) == "error" and (err184a.get("targets", [1]) as Array).size() == 0 and bool(err184a.get("warned", false)) == true and String(err184a.get("warn", "")) == "[gear] boom" and bool(cache184b.get("err", false)) == true, "gear vis sync warns once with source prefix on first error")
	var err184b: Dictionary = game._gear_vis_sync_plan_v184(cache184b, "mainRoot", false, null, "again")
	expect(bool(err184b.get("warned", true)) == false and err184b.get("warn", 7) == null and bool(err184b.get("err", false)) == true, "gear vis sync does not warn again on second error")
	var err184c: Dictionary = game._gear_vis_sync_plan_v184(game._gear_visual_cache_v183(), "mainRoot", false, null, {"message": "doll broke"})
	expect(String(err184c.get("warn", "")) == "[gear] doll broke", "gear vis sync extracts message from error dictionary")
	var err184d: Dictionary = game._gear_vis_sync_plan_v184({"err": true}, "mainRoot", false, null, "boom")
	expect(bool(err184d.get("warned", true)) == false and err184d.get("warn", 7) == null and bool(err184d.get("applied", true)) == false, "gear vis sync stays silent when cache already flagged err")
	expect(game._gear_vis_sync_plan_v184(null, "mainRoot", false, null).is_empty() and game._gear_vis_sync_plan_v184("x", "mainRoot", false, null).is_empty() and game._gear_vis_sync_plan_v184(game._gear_visual_cache_v183(), null, false, null).is_empty() and game._gear_vis_sync_plan_v184(game._gear_visual_cache_v183(), "", false, null).is_empty(), "gear vis sync refuses invalid cache and missing main root")
	var shop184: Dictionary = game._shop_window_initial_v184()
	var ui184: Dictionary = shop184.get("ui", {})
	expect(bool(shop184.get("applied", false)) == true and int(shop184.get("q", -1)) == 1 and String(ui184.get("tab", "")) == "buy" and int(ui184.get("flash", 0)) == -1 and int(ui184.get("fail", 0)) == -1, "shop window initial q and buy tab with flash and fail -1")
	expect(bool(ui184.get("bump", true)) == false and ui184.get("n", 7) == null and ui184.get("sel", 7) == null and bool(ui184.get("act", true)) == false, "shop window initial bump false and n sel null and act false")
	var icons184: Dictionary = game._shop_icon_paths_v184()
	var ic184: Dictionary = icons184.get("icons", {})
	expect(bool(icons184.get("applied", false)) == true and ic184.size() == 5 and String(ic184.get("helmet", "")) == "<path d=\"M4 15a8 8 0 0 1 16 0v2H4z\"/><path d=\"M12 7v4M8.5 17v3M15.5 17v3\"/>", "shop icon paths carry five additions with exact helmet path")
	expect(String(ic184.get("horse", "")) == "<path d=\"M7 21v-4c0-1.6-1.2-2.6-1.2-4.8C5.8 8 8.6 4.8 12.4 4.3L13.6 2l1.3 2.6c2.6 1 4.6 3.4 5 6.2l-1.6 1.6-2.6-.9-1.9 2.4V21\"/><path d=\"M12.4 4.3c-.6 2.4-.4 4.6.6 6.6\"/><circle cx=\"15.6\" cy=\"8.4\" r=\".6\" fill=\"currentColor\"/>", "shop icon paths carry exact horse path")
	expect(String(ic184.get("axe", "")) == "<path d=\"M5 20L15.5 9.5\"/><path d=\"M13 4.5a7 7 0 0 1 6.5 6.5l-4-1.5-1-1z\"/>" and String(ic184.get("spear", "")) == "<path d=\"M4 20L16 8\"/><path d=\"M15 4l5 0 0 5-3 2-4-4z\"/>" and String(ic184.get("whet", "")) == "<path d=\"M4 15l8-8 5 5-8 8z\"/><path d=\"M15 3l1.2 2.3L18.5 6l-2.3 1.2L15 9.5l-1.2-2.3L11.5 6l2.3-.7z\"/>", "shop icon paths carry exact axe spear whet paths")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var finst184: Dictionary = {"weapon": "swLight", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true}}
	var fin184: Dictionary = game._gear_equip_item_v182(finst184, "swKnight")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(float(fin184.get("dmg", -1.0)), 42.0), "vis sync and shop data exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 185 (#11 slice 77): source
	# part-002:1-69 shop title/cats/descs,
	# category, name/status, Arabic numbers,
	# coin image, icon/art/rare helpers. No
	# shopCard/DOM/window, no ITEMS/BAG/ST
	# production counterparts; SHOP_ART,
	# items and mount tables caller only.
	var title185: Dictionary = game._shop_title_v185()
	var cats185: Array = game._shop_cats_v185()
	expect(String(title185.get("smith", "")) == "متجر الحدّاد" and cats185.size() == 5 and String((cats185[0] as Array)[1]) == "أسلحة" and String((cats185[4] as Array)[2]) == "set-royal", "shop title and cats carry smith title and five rows ending set-royal")
	var desc185: Dictionary = game._shop_descriptions_v185()
	expect(desc185.size() == 38 and String(desc185.get("blade", "")) == "يصقل الحدّاد نصل سلاحك ويشحذه، فيزيد ضرر كل سيوفك ٨ نقاط. حتى ثلاث مرات." and String(desc185.get("stRoyal", "")) == "طقم الحرس الملكي الأزرق والذهبي، أعلى حماية.", "shop descriptions carry 38 exact entries from blade to stRoyal")
	var mountdesc185: Dictionary = game._shop_mount_descriptions_v185()
	expect(mountdesc185.size() == 3 and String(mountdesc185.get("hgrey", "")) == "حصان عربي أشهب مرقّط بسرج مزخرف، أسرع من الكميت." and String(mountdesc185.get("hblack", "")) == "حصان عربي أدهم أصيل، أسرع خيول الإسطبل وأغلاها.", "mount descriptions carry three exact horse entries")
	var slots185: Dictionary = game._gear_slots_v179()
	expect(game._shop_category_v185("swLight", slots185) == "w" and game._shop_category_v185("bowMedium", slots185) == "w" and game._shop_category_v185("quArrows", slots185) == "w" and game._shop_category_v185("shRound", slots185) == "s" and game._shop_category_v185("hmLight", slots185) == "h" and game._shop_category_v185("bdLight", slots185) == "b" and game._shop_category_v185("stLight", slots185) == "set" and game._shop_category_v185("blade", slots185) == "w" and game._shop_category_v185("swLight", null) == "w", "shop category maps ranged quiver and unknown to weapons and keeps gear slots")
	expect(game._shop_name_v185("سيف خفيف (سريع)") == "سيف خفيف" and game._shop_name_v185("سيف خفيف") == "سيف خفيف" and game._shop_name_v185("سيف (أ) (ب) ") == "سيف" and game._shop_name_v185("اسم (وصف) زائد") == "اسم (وصف) زائد", "shop name strips only a trailing parenthesised suffix greedily")
	expect(game._shop_status_v185("سيف (سريع)") == "سريع" and game._shop_status_v185("سيف") == "" and game._shop_status_v185("سيف (أ) (ب)") == "ب" and game._shop_status_v185("سيف (أ)ب)") == "", "shop status reads last trailing parenthesis contents only")
	expect(game._arabic_number_v185(123) == "١٢٣" and game._arabic_number_v185(1.5) == "١٫٥" and game._arabic_number_v185("A12") == "A١٢", "arabic numbers convert digits and decimal point")
	expect(game._ltr_text_v185("x") == char(0x2066) + "x" + char(0x2069) and game._signed_number_v185(8) == char(0x2066) + "+٨" + char(0x2069) and game._signed_number_v185(-3) == char(0x2066) + "−٣" + char(0x2069) and game._signed_number_v185(0) == char(0x2066) + "٠" + char(0x2069), "ltr isolation and signed arabic numbers carry source signs")
	expect(game._shop_coin_image_v185('big', {'coin': 'coin.webp'}) == '<img src="coin.webp" alt="" class="big">' and game._shop_coin_image_v185(null, {'coin': 'coin.webp'}) == '<img src="coin.webp" alt="" class="">', "coin image uses caller shop art value and class fallback")
	var shoptab185: Dictionary = {"items": {"potion": {"icon": "flask"}}, "mount_def": {"hbay": {"walk": 6}}}
	expect(game._shop_icon_v185("potion", shoptab185) == "flask" and game._shop_icon_v185("swLight", shoptab185) == "sword" and game._shop_icon_v185("hmLight", shoptab185) == "helmet" and game._shop_icon_v185("bdLight", shoptab185) == "body" and game._shop_icon_v185("stLight", shoptab185) == "body" and game._shop_icon_v185("hbay", shoptab185) == "horse", "shop icon resolves items gear defaults and mount tables")
	expect(game._shop_icon_v185("blade", {}) == "whet" and game._shop_icon_v185("axe", {}) == "axe" and game._shop_icon_v185("spear", {}) == "spear" and game._shop_icon_v185("longspear", {}) == "spear" and game._shop_icon_v185("helmet", {}) == "helmet" and game._shop_icon_v185("shRound", {}) == "shield" and game._shop_icon_v185("armor", {}) == "shield" and game._shop_icon_v185("unknownX", {}) == "sword", "shop icon resolves special ids shields armor and default sword")
	expect(game._shop_art_v185("swLight", {}, "GEARHTML", {"swLight": "art.webp"}, {}) == "GEARHTML" and game._shop_art_v185("coinArt", {}, "", {"coinArt": "art.webp"}, {}) == '<img src="art.webp" alt="" draggable="false">' and game._shop_art_v185("unknownX", {}, "", {}, {"sword": "SVGBODY"}) == "SVGBODY" and game._shop_art_v185("unknownX", {}, "", {}, {}) == "", "shop art prefers caller gear image then shop art value then caller ic body")
	expect(game._shop_rare_v185("potion", 500, shoptab185) == 0 and game._shop_rare_v185("hbay", 500, shoptab185) == 0 and game._shop_rare_v185("swLight", 500, shoptab185) == 1 and game._shop_rare_v185("swKnight", 10, shoptab185) == 4 and game._shop_rare_v185("shLegend", 10, {}) == 5, "shop rare reads items mounts zero and migrated gear rarity")
	expect(game._shop_rare_v185("unknownX", 200, {}) == 5 and game._shop_rare_v185("unknownX", 160, {}) == 4 and game._shop_rare_v185("unknownX", 120, {}) == 3 and game._shop_rare_v185("unknownX", 90, {}) == 2 and game._shop_rare_v185("unknownX", 89, {}) == 1, "shop rare falls back to source price tiers")
	var rarenames185: Array = game._shop_rare_names_v185()
	expect(rarenames185.size() == 6 and String(rarenames185[0]) == "مؤونة" and String(rarenames185[5]) == "أسطوري", "shop rare names carry six source labels")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var finst185: Dictionary = {"weapon": "swLight", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true}}
	var fin185: Dictionary = game._gear_equip_item_v182(finst185, "swKnight")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(float(fin185.get("dmg", -1.0)), 42.0), "shop helpers exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 186 (#11 slice 78): source
	# part-002:71-102 shopCard over caller
	# ITEMS/BAG/ST records and caller mount
	# lists. No window read, no shopCardHTML
	# yet; gear tables/slots/names are the
	# migrated v179 constants.
	var shoptab186: Dictionary = {"items": {"potion": {"heal": 15, "icon": "flask"}}, "mount_def": {"hbay": {"walk": 6, "run": 11}, "hgrey": {"walk": 7, "run": 13}}}
	var shopbag186: Dictionary = {"potion": 2}
	var shopst186: Dictionary = {"blades": 1, "dmg": 26, "weapon": "swLight", "ranged": "bowMedium", "quiver": "quArrows", "shieldT": "shRound", "bodyT": null, "helmT": null, "setT": null, "armor": 1, "gold": 1000, "hand": "sword", "owned": {"swLight": true, "swKnight": true, "swTwo": true, "bowMedium": true, "bowLong": true, "quArrows": true, "quBolts": true, "shRound": true, "shLegend": true, "stLight": true}}
	var card186a: Dictionary = game._shop_card_v186("potion", "جرعة (شفاء)", 30, 2, shoptab186, shopbag186, shopst186, [], [])
	var tag186a: Array = card186a.get("tags", [])
	expect(String(card186a.get("nm", "")) == "جرعة" and int(card186a.get("total", 0)) == 60 and int(card186a.get("r", -1)) == 0 and String(card186a.get("tier", "")) == "مؤونة" and String(card186a.get("st", "")) == "buy" and tag186a.size() == 2 and String((tag186a[0] as Array)[1]) == game._ltr_text_v185("+١٥") + " صحة" and String((tag186a[1] as Array)[1]) == "لديك ٢", "shop card item carries heal bag count total rarity and buy state")
	var card186b: Dictionary = game._shop_card_v186("swKnight", "سيف فارس", 500, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186b: Array = card186b.get("tags", [])
	expect(int(card186b.get("r", -1)) == 4 and String(card186b.get("tier", "")) == "ملحمي" and String(card186b.get("st", "")) == "own" and String(card186b.get("note", "")) == "اضغط للتجهيز" and tag186b.size() == 3 and String((tag186b[1] as Array)[1]) == "ضرر ٤٢" and String((tag186b[2] as Array)[0]) == "up" and String((tag186b[2] as Array)[1]) == game._signed_number_v185(24) + " عن سلاحك", "shop card weapon carries rarity damage signed upgrade and equip note")
	var card186c: Dictionary = game._shop_card_v186("swLight", "سيف خفيف", 100, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186c: Array = card186c.get("tags", [])
	expect(String(card186c.get("st", "")) == "eq" and String(card186c.get("note", "")) == "مُجهَّز" and String((tag186c[2] as Array)[0]) == "eqd" and String((tag186c[2] as Array)[1]) == "مُجهَّز", "shop card equipped weapon carries equipped tag and state")
	var card186d: Dictionary = game._shop_card_v186("swTwo", "سيف مزدوج اليد", 900, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186d: Array = card186d.get("tags", [])
	expect(int(card186d.get("r", -1)) == 5 and tag186d.size() == 4 and String((tag186d[2] as Array)[1]) == "باليدين" and String((tag186d[3] as Array)[1]) == game._signed_number_v185(32) + " عن سلاحك", "shop card two handed weapon carries two hand tag and signed upgrade")
	var card186e: Dictionary = game._shop_card_v186("bowLong", "قوس طويل", 300, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186e: Array = card186e.get("tags", [])
	expect(String(card186e.get("st", "")) == "own" and String(card186e.get("note", "")) == "اضغط للحمل" and String((tag186e[1] as Array)[1]) == "سهم ٣٠" and String((tag186e[2] as Array)[1]) == game._signed_number_v185(6) + " للرمي", "shop card ranged carries arrow damage signed gain and carry note")
	var card186f: Dictionary = game._shop_card_v186("quBolts", "سهام النبال", 120, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186f: Array = card186f.get("tags", [])
	expect(tag186f.size() == 3 and String((tag186f[1] as Array)[0]) == "up" and String((tag186f[1] as Array)[1]) == game._ltr_text_v185("+٨") + " ضرر" and String((tag186f[2] as Array)[1]) == "للنبال" and String(card186f.get("note", "")) == "اضغط للحمل", "shop card quiver carries bolt bonus ammo label and carry note")
	var shopst186q: Dictionary = shopst186.duplicate(true)
	shopst186q["quiver"] = "quBolts"
	var card186g: Dictionary = game._shop_card_v186("quBolts", "سهام النبال", 120, 1, shoptab186, shopbag186, shopst186q, [], [])
	var tag186g: Array = card186g.get("tags", [])
	expect(String(card186g.get("st", "")) == "eq" and String(card186g.get("note", "")) == "اضغط للخلع" and String((tag186g[3] as Array)[0]) == "eqd", "shop card equipped quiver carries equipped tag unequip state and note")
	var card186h: Dictionary = game._shop_card_v186("shLegend", "درع أسطوري", 800, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186h: Array = card186h.get("tags", [])
	expect(int(card186h.get("r", -1)) == 5 and String((tag186h[1] as Array)[1]) == "تخفيف ٣٦٪" and String((tag186h[2] as Array)[1]) == game._signed_number_v185(24) + "٪ عن الحالي", "shop card shield carries reduction tag and signed percent gain")
	var card186i: Dictionary = game._shop_card_v186("stLight", "طقم خفيف", 400, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186i: Array = card186i.get("tags", [])
	expect(String((tag186i[1] as Array)[1]) == "تخفيف ١٦٪" and String((tag186i[2] as Array)[1]) == "خوذة + درع" and String((tag186i[3] as Array)[1]) == game._signed_number_v185(16) + "٪ عن الحالي" and String(card186i.get("note", "")) == "اضغط للارتداء", "shop card set carries reduction set tag signed gain and wear note")
	var card186j: Dictionary = game._shop_card_v186("blade", "صقل النصل", 10, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186j: Array = card186j.get("tags", [])
	expect(tag186j.size() == 3 and String((tag186j[1] as Array)[1]) == game._ltr_text_v185("+٨") + " ضرر" and String((tag186j[2] as Array)[1]) == "صقل " + game._ltr_text_v185("١/٣"), "shop card blade upgrade carries damage and sharpening progress tags")
	var card186k: Dictionary = game._shop_card_v186("armor", "ترقية الدرع", 10, 1, shoptab186, shopbag186, shopst186, [], [])
	var tag186k: Array = card186k.get("tags", [])
	expect(tag186k.size() == 3 and String((tag186k[1] as Array)[1]) == game._ltr_text_v185("+٢٠") + "٪ تخفيف" and String((tag186k[2] as Array)[1]) == "مستوى " + game._ltr_text_v185("١/٣"), "shop card armor upgrade carries reduction and level progress tags")
	var card186l: Dictionary = game._shop_card_v186("hbay", "حصان عربي", 700, 1, shoptab186, shopbag186, shopst186, [], [{"kind": "hbay", "owned": true}])
	var tag186l: Array = card186l.get("tags", [])
	var card186m: Dictionary = game._shop_card_v186("hgrey", "حصان أشهب", 600, 1, shoptab186, shopbag186, shopst186, [{"kind": "hgrey", "owned": true}], [])
	expect(String(card186l.get("tier", "")) == "مطيّة" and String(card186l.get("st", "")) == "own" and String(card186l.get("note", "")) == "تملكه" and String((tag186l[0] as Array)[1]) == "مشي ٦" and String((tag186l[1] as Array)[1]) == "ركض ١١" and String(card186m.get("st", "")) == "own", "shop card mount carries walk run tier and ownership from either caller list")
	var shopst186p: Dictionary = shopst186.duplicate(true)
	shopst186p["gold"] = 10
	var card186n: Dictionary = game._shop_card_v186("toolX", "أداة (تلمع)", 100, 1, shoptab186, shopbag186, shopst186p, [], [])
	var tag186n: Array = card186n.get("tags", [])
	expect(tag186n.size() == 2 and String((tag186n[1] as Array)[1]) == "تلمع" and String(card186n.get("st", "")) == "poor" and String(card186n.get("note", "")) == "ينقصك 90", "shop card unknown carries status suffix and poor shortfall note")
	var shopst186max: Dictionary = shopst186.duplicate(true)
	shopst186max["blades"] = 3
	shopst186max["armor"] = 3
	var card186o: Dictionary = game._shop_card_v186("blade", "صقل النصل", 10, 1, shoptab186, shopbag186, shopst186max, [], [])
	var card186p: Dictionary = game._shop_card_v186("armor", "ترقية الدرع", 10, 1, shoptab186, shopbag186, shopst186max, [], [])
	expect(String(card186o.get("st", "")) == "max" and String(card186o.get("note", "")) == "أقصى صقل" and String(card186p.get("st", "")) == "max" and String(card186p.get("note", "")) == "أقصى مستوى", "shop card blade and armor upgrades carry max states at level three")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var finst186: Dictionary = {"weapon": "swLight", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true}}
	var fin186: Dictionary = game._gear_equip_item_v182(finst186, "swKnight")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(float(fin186.get("dmg", -1.0)), 42.0), "shop card exercised with preset_pop on and off restores renderer off and preset 0.7")
	# Batch 187: shopCardHTML, shopStats
	# and shopStatHTML over the v186 card
	# records plus caller qty/unit, ui,
	# tables, BAG, ST and ic bodies below.
	# No DOM, no window read and no click
	# wiring; shopDetailHTML is batch 188.
	var lt187t: String = char(60)
	var gt187t: String = char(62)
	var coin187t: String = lt187t + "COIN" + gt187t
	var art187t: String = lt187t + "ART" + gt187t
	var ui187none: Dictionary = {"sel": null, "flash": -1, "fail": -1}
	var mountdef187t: Dictionary = shoptab186.get("mount_def", {})
	var card187poor: Dictionary = game._shop_card_v186("toolX", "أداة (تلمع)", 100, 1, shoptab186, shopbag186, shopst186p, [], [])
	var html187poor: String = game._shop_card_html_v187(card187poor, 3, "buy", ui187none, mountdef187t, art187t, coin187t)
	expect(html187poor.find("class=\"sc r2 off\"") > -1 and html187poor.find("data-i=\"3\"") > -1 and html187poor.find("animation-delay:54ms") > -1 and html187poor.find("aria-pressed=\"false\"") > -1 and html187poor.find("scBadge") == -1 and html187poor.find(coin187t + "100") > -1 and html187poor.find(lt187t + "small" + gt187t + "ينقصك 90" + lt187t + "/small" + gt187t) > -1 and html187poor.find("aria-label=\"أداة، متقن، 100 ذهب، ينقصك 90\"") > -1, "shop card html poor buy card carries off class delay coin total note and label")
	var card187eq: Dictionary = game._shop_card_v186("swLight", "سيف خفيف", 100, 1, shoptab186, shopbag186, shopst186, [], [])
	var ui187sel: Dictionary = {"sel": "swLight", "flash": 0, "fail": -1}
	var html187eq: String = game._shop_card_html_v187(card187eq, 0, "buy", ui187sel, mountdef187t, art187t, coin187t)
	expect(html187eq.find("class=\"sc r1 sel own eq ok\"") > -1 and html187eq.find(lt187t + "i class=\"scBadge eqd\"" + gt187t + "مُجهَّز" + lt187t + "/i" + gt187t) > -1 and html187eq.find("aria-pressed=\"true\"") > -1 and html187eq.find(lt187t + "span class=\"scOwn\"" + gt187t + "✓ مُجهَّز" + lt187t + "/span" + gt187t) > -1 and html187eq.find(coin187t) == -1 and html187eq.find("ذهب") == -1, "shop card html equipped selected flash card carries sel own eq ok classes badge and equipped own text without gold")
	var ui187fail: Dictionary = {"sel": null, "flash": -1, "fail": 1}
	var html187fail: String = game._shop_card_html_v187(card187eq, 1, "buy", ui187fail, mountdef187t, art187t, coin187t)
	expect(html187fail.find("class=\"sc r1 own eq no\"") > -1 and html187fail.find("aria-pressed=\"false\"") > -1, "shop card html fail index carries no class without selection")
	var card187mount: Dictionary = game._shop_card_v186("hbay", "حصان عربي", 700, 1, shoptab186, shopbag186, shopst186, [], [{"kind": "hbay", "owned": true}])
	var html187mount: String = game._shop_card_html_v187(card187mount, 2, "buy", ui187none, mountdef187t, art187t, coin187t)
	expect(html187mount.find("class=\"sc r0 own\"") > -1 and html187mount.find("تملكه") > -1 and html187mount.find(lt187t + "span class=\"scOwn\"" + gt187t + "في إسطبلك" + lt187t + "/span" + gt187t) > -1 and html187mount.find("ذهب") == -1, "shop card html owned mount carries own badge and stable own text without gold")
	var card187sell: Dictionary = game._shop_card_v186("potion", "جرعة (شفاء)", 30, 2, shoptab186, shopbag186, shopst186, [], [])
	card187sell["qty"] = 3
	card187sell["unit"] = 15
	var html187sell: String = game._shop_card_html_v187(card187sell, 2, "sell", ui187none, mountdef187t, art187t, coin187t)
	expect(html187sell.find("aria-label=\"بيع جرعة ×3، مؤونة، 60 ذهب\"") > -1 and html187sell.find(lt187t + "b class=\"scN\"" + gt187t + "جرعة " + lt187t + "small" + gt187t + "×3" + lt187t + "/small" + gt187t) > -1 and html187sell.find(lt187t + "span class=\"scP\"" + gt187t + "+" + coin187t + "60" + lt187t + "/span" + gt187t) > -1, "shop card html sell mode with qty carries sell label qty small and plus coin total")
	var stats187sell: Dictionary = game._shop_stats_v187(card187sell, true, shoptab186, shopbag186, shopst186)
	var rows187sell: Array = stats187sell.get("rows", [])
	expect(String(stats187sell.get("head", "")) == "التاجر يشتري بنصف السعر" and rows187sell.size() == 2 and String((rows187sell[0] as Dictionary).get("icn", "")) == "coin" and float((rows187sell[0] as Dictionary).get("v", 0)) == 15.0 and (rows187sell[0] as Dictionary).get("cur", 0) == null and float((rows187sell[0] as Dictionary).get("max", 0)) == 15.0 and bool((rows187sell[0] as Dictionary).get("noCmp", false)) == true and String((rows187sell[1] as Dictionary).get("lb", "")) == "في حقيبتك" and float((rows187sell[1] as Dictionary).get("v", 0)) == 2.0 and float((rows187sell[1] as Dictionary).get("max", 0)) == 10.0, "shop stats sell carries coin unit and bag rows with half price head")
	var card187item: Dictionary = game._shop_card_v186("potion", "جرعة (شفاء)", 30, 9, shoptab186, shopbag186, shopst186, [], [])
	card187item["qty"] = 9
	var stats187item: Dictionary = game._shop_stats_v187(card187item, false, shoptab186, shopbag186, shopst186)
	var rows187item: Array = stats187item.get("rows", [])
	expect(String(stats187item.get("head", "")) == "يُستهلك من شريط المخزون" and rows187item.size() == 2 and String((rows187item[0] as Dictionary).get("icn", "")) == "heart" and float((rows187item[0] as Dictionary).get("v", 0)) == 15.0 and float((rows187item[0] as Dictionary).get("max", 0)) == 50.0 and float((rows187item[1] as Dictionary).get("v", 0)) == 2.0 and float((rows187item[1] as Dictionary).get("max", 0)) == 11.0, "shop stats item carries heal and bag quantity rows with stock head")
	var stats187weapon: Dictionary = game._shop_stats_v187(card186b, false, shoptab186, shopbag186, shopst186)
	var rows187weapon: Array = stats187weapon.get("rows", [])
	expect(String(stats187weapon.get("head", "")) == "مقارنة بـسيف خفيف" and rows187weapon.size() == 2 and float((rows187weapon[0] as Dictionary).get("v", 0)) == 50.0 and float((rows187weapon[0] as Dictionary).get("cur", 0)) == 26.0 and float((rows187weapon[0] as Dictionary).get("max", 0)) == 60.0 and String((rows187weapon[1] as Dictionary).get("icn", "")) == "zap" and float((rows187weapon[1] as Dictionary).get("v", 0)) == 1.0 and String((rows187weapon[1] as Dictionary).get("suf", "")) == "/٣" and bool((rows187weapon[1] as Dictionary).get("noCmp", false)) == true, "shop stats weapon carries damage versus equipped sword plus blades row")
	var stats187eqw: Dictionary = game._shop_stats_v187(card187eq, false, shoptab186, shopbag186, shopst186)
	var rows187eqw: Array = stats187eqw.get("rows", [])
	expect(String(stats187eqw.get("head", "")) == "سلاحك المُجهَّز" and float((rows187eqw[0] as Dictionary).get("v", 0)) == 34.0 and float((rows187eqw[0] as Dictionary).get("cur", 0)) == 26.0, "shop stats equipped weapon carries equipped head and sharpened damage")
	var shopst187fist: Dictionary = shopst186.duplicate(true)
	shopst187fist["weapon"] = null
	var stats187fist: Dictionary = game._shop_stats_v187(card186b, false, shoptab186, shopbag186, shopst187fist)
	expect(String(stats187fist.get("head", "")) == "مقارنة بالقبضة", "shop stats weapon versus fist carries fist head")
	var card187shield: Dictionary = game._shop_card_v186("shLegend", "درع أسطوري", 800, 1, shoptab186, shopbag186, shopst186, [], [])
	var stats187shield: Dictionary = game._shop_stats_v187(card187shield, false, shoptab186, shopbag186, shopst186)
	var rows187shield: Array = stats187shield.get("rows", [])
	expect(String(stats187shield.get("head", "")) == "مقارنة بـدرع دائري" and rows187shield.size() == 2 and float((rows187shield[0] as Dictionary).get("v", 0)) == 36.0 and float((rows187shield[0] as Dictionary).get("cur", 0)) == 12.0 and float((rows187shield[0] as Dictionary).get("max", 0)) == 40.0 and String((rows187shield[0] as Dictionary).get("suf", "")) == "٪" and float((rows187shield[1] as Dictionary).get("v", 0)) == 36.0 and float((rows187shield[1] as Dictionary).get("cur", 0)) == 12.0 and float((rows187shield[1] as Dictionary).get("max", 0)) == 75.0, "shop stats shield carries piece reduction and total protection versus current shield")
	var card187sheq: Dictionary = game._shop_card_v186("shRound", "درع دائري", 100, 1, shoptab186, shopbag186, shopst186, [], [])
	var stats187sheq: Dictionary = game._shop_stats_v187(card187sheq, false, shoptab186, shopbag186, shopst186)
	var rows187sheq: Array = stats187sheq.get("rows", [])
	var card187set: Dictionary = game._shop_card_v186("stLight", "طقم خفيف", 400, 1, shoptab186, shopbag186, shopst186, [], [])
	var stats187set: Dictionary = game._shop_stats_v187(card187set, false, shoptab186, shopbag186, shopst186)
	var rows187set: Array = stats187set.get("rows", [])
	expect(String(stats187sheq.get("head", "")) == "ترتديه الآن" and float((rows187sheq[0] as Dictionary).get("v", 0)) == 12.0 and float((rows187sheq[1] as Dictionary).get("v", 0)) == 12.0 and String(stats187set.get("head", "")) == "مقارنة بـبلا طقم" and float((rows187set[0] as Dictionary).get("v", 0)) == 16.0 and float((rows187set[0] as Dictionary).get("cur", 0)) == 0.0 and float((rows187set[1] as Dictionary).get("v", 0)) == 26.0 and float((rows187set[1] as Dictionary).get("cur", 0)) == 12.0, "shop stats equipped shield and unequipped set carry worn head and set protection adjustment")
	var stats187ranged: Dictionary = game._shop_stats_v187(card186e, false, shoptab186, shopbag186, shopst186)
	var rows187ranged: Array = stats187ranged.get("rows", [])
	expect(String(stats187ranged.get("head", "")) == "مقارنة بـقوس متوسط" and rows187ranged.size() == 2 and float((rows187ranged[0] as Dictionary).get("v", 0)) == 36.0 and float((rows187ranged[0] as Dictionary).get("cur", 0)) == 30.0 and is_equal_approx(float((rows187ranged[1] as Dictionary).get("v", 0)), 1.8) and is_equal_approx(float((rows187ranged[1] as Dictionary).get("cur", 0)), 2.2) and is_equal_approx(float((rows187ranged[1] as Dictionary).get("max", 0)), 2.5), "shop stats ranged carries arrow damage and shots per second versus equipped bow")
	var card187bow: Dictionary = game._shop_card_v186("bowMedium", "قوس متوسط", 100, 1, shoptab186, shopbag186, shopst186, [], [])
	var stats187bow: Dictionary = game._shop_stats_v187(card187bow, false, shoptab186, shopbag186, shopst186)
	var rows187bow: Array = stats187bow.get("rows", [])
	expect(String(stats187bow.get("head", "")) == "سلاح الرمي المُجهَّز" and float((rows187bow[0] as Dictionary).get("v", 0)) == 30.0 and is_equal_approx(float((rows187bow[1] as Dictionary).get("v", 0)), 2.2), "shop stats equipped ranged carries equipped head")
	var stats187quiver: Dictionary = game._shop_stats_v187(card186f, false, shoptab186, shopbag186, shopst186)
	var rows187quiver: Array = stats187quiver.get("rows", [])
	var card187quarrows: Dictionary = game._shop_card_v186("quArrows", "سهام", 100, 1, shoptab186, shopbag186, shopst186, [], [])
	var stats187quarrows: Dictionary = game._shop_stats_v187(card187quarrows, false, shoptab186, shopbag186, shopst186)
	expect(String(stats187quiver.get("head", "")) == "تعمل مع النبال" and rows187quiver.size() == 1 and float((rows187quiver[0] as Dictionary).get("v", 0)) == 8.0 and (rows187quiver[0] as Dictionary).get("cur", 0) == null and bool((rows187quiver[0] as Dictionary).get("noCmp", false)) == true and String(stats187quarrows.get("head", "")) == "تعمل مع الأقواس", "shop stats quivers carry bonus row and ammo heads")
	var stats187blade: Dictionary = game._shop_stats_v187(card186j, false, shoptab186, shopbag186, shopst186)
	var rows187blade: Array = stats187blade.get("rows", [])
	var stats187blademax: Dictionary = game._shop_stats_v187(card186o, false, shoptab186, shopbag186, shopst186max)
	var rows187blademax: Array = stats187blademax.get("rows", [])
	expect(String(stats187blade.get("head", "")) == "مقارنة بسلاحك الحالي" and float((rows187blade[0] as Dictionary).get("v", 0)) == 34.0 and float((rows187blade[0] as Dictionary).get("cur", 0)) == 26.0 and float((rows187blade[1] as Dictionary).get("v", 0)) == 2.0 and float((rows187blade[1] as Dictionary).get("cur", 0)) == 1.0 and float((rows187blademax[0] as Dictionary).get("v", 0)) == 26.0 and float((rows187blademax[1] as Dictionary).get("v", 0)) == 3.0 and float((rows187blademax[1] as Dictionary).get("cur", 0)) == 3.0, "shop stats blade carries sharpening rows including max level")
	var stats187armor: Dictionary = game._shop_stats_v187(card186k, false, shoptab186, shopbag186, shopst186)
	var rows187armor: Array = stats187armor.get("rows", [])
	var stats187armormax: Dictionary = game._shop_stats_v187(card186p, false, shoptab186, shopbag186, shopst186max)
	var rows187armormax: Array = stats187armormax.get("rows", [])
	expect(String(stats187armor.get("head", "")) == "مقارنة بدرعك الحالي" and float((rows187armor[0] as Dictionary).get("v", 0)) == 2.0 and float((rows187armor[0] as Dictionary).get("cur", 0)) == 1.0 and float((rows187armor[1] as Dictionary).get("v", 0)) == 40.0 and float((rows187armor[1] as Dictionary).get("cur", 0)) == 20.0 and float((rows187armormax[0] as Dictionary).get("v", 0)) == 3.0 and float((rows187armormax[1] as Dictionary).get("v", 0)) == 60.0 and float((rows187armormax[1] as Dictionary).get("cur", 0)) == 60.0, "shop stats armor upgrade carries level and reduction rows including max level")
	var stats187mount: Dictionary = game._shop_stats_v187(card187mount, false, shoptab186, shopbag186, shopst186)
	var rows187mount: Array = stats187mount.get("rows", [])
	expect(String(stats187mount.get("head", "")) == "السرعة (م/ث)" and rows187mount.size() == 2 and String((rows187mount[0] as Dictionary).get("icn", "")) == "activity" and float((rows187mount[0] as Dictionary).get("v", 0)) == 6.0 and float((rows187mount[0] as Dictionary).get("max", 0)) == 9.0 and String((rows187mount[1] as Dictionary).get("icn", "")) == "wind" and float((rows187mount[1] as Dictionary).get("v", 0)) == 11.0 and float((rows187mount[1] as Dictionary).get("max", 0)) == 14.0 and bool((rows187mount[0] as Dictionary).get("noCmp", false)) == true and bool((rows187mount[1] as Dictionary).get("noCmp", false)) == true, "shop stats mount carries walk and run speed rows")
	var icbodies187: Dictionary = {"sword": "SW", "zap": "ZAP", "heart": "H", "shield": "SH", "coin": "C", "bag": "B", "activity": "A", "wind": "W", "up": "U"}
	var html187stats: String = game._shop_stat_html_v187(stats187weapon, icbodies187)
	expect(html187stats.find(lt187t + "div class=\"sdCmp\"" + gt187t + lt187t + "div class=\"sdCh\"" + gt187t + "مقارنة بـسيف خفيف") > -1 and html187stats.find(lt187t + "svg class=\"ic \" viewBox=\"0 0 24 24\"" + gt187t + "SW" + lt187t + "/svg" + gt187t) > -1 and html187stats.find("sdRow up") > -1 and html187stats.find(lt187t + "em class=\"\"" + gt187t + "+24 ▲" + lt187t + "/em" + gt187t) > -1 and html187stats.find("width:83.3%") > -1 and html187stats.find("inset-inline-start:43.3%") > -1 and html187stats.find(lt187t + "span class=\"sdV\"" + gt187t + "1/3" + lt187t + "/span" + gt187t) > -1, "shop stat html weapon stats carry wrapper ic up delta bar current marker and replaced suffix")
	var stats187custom: Dictionary = {"head": "H", "rows": [{"icn": "sword", "lb": "UP", "v": 80, "cur": 50, "max": 100, "suf": "٪", "noCmp": false}, {"icn": "heart", "lb": "DN", "v": 40, "cur": 50, "max": 100, "suf": "/٣", "noCmp": false}, {"icn": "zap", "lb": "EQ", "v": 10, "cur": 10, "max": 10, "suf": "", "noCmp": false}, {"icn": "bag", "lb": "NC", "v": 10, "cur": null, "max": 10, "suf": "", "noCmp": true}, {"icn": "ghost", "lb": "GH", "v": 1, "cur": 1, "max": 1, "suf": "", "noCmp": false}]}
	var html187custom: String = game._shop_stat_html_v187(stats187custom, icbodies187)
	expect(html187custom.find("sdRow up") > -1 and html187custom.find("80%" + lt187t + "em class=\"\"" + gt187t + "+30 ▲") > -1 and html187custom.find("width:80.0%") > -1 and html187custom.find("sdRow dn") > -1 and html187custom.find("−10 ▼") > -1 and html187custom.find("40/3" + lt187t + "em class=\"\"" + gt187t) > -1 and html187custom.find("width:40.0%") > -1, "shop stat html custom rows carry up and down deltas replaced suffixes and bar widths")
	expect(html187custom.find(lt187t + "em class=\"z\"" + gt187t + "=" + lt187t + "/em" + gt187t) > -1 and html187custom.find("width:100.0%") > -1 and html187custom.find("inset-inline-start:99.0%") == -1 and html187custom.find(lt187t + "i style=\"width:100.0%\"" + gt187t + lt187t + "/i" + gt187t + lt187t + "/span" + gt187t + lt187t + "span class=\"sdV\"" + gt187t + "10" + lt187t + "/span" + gt187t) > -1 and html187custom.find(lt187t + "svg class=\"ic \" viewBox=\"0 0 24 24\"" + gt187t + lt187t + "/svg" + gt187t) > -1, "shop stat html custom rows carry equal zero delta no marker no compare row and missing ic body")
	game.renderer_preset_apply_enabled = true
	game._apply_preset_to_render_nodes()
	var finst187: Dictionary = {"weapon": "swLight", "blades": 0, "hand": "sword", "owned": {"swLight": true, "swKnight": true}}
	var fin187: Dictionary = game._gear_equip_item_v182(finst187, "swKnight")
	game.renderer_preset_apply_enabled = false
	game._apply_preset_values("medium")
	expect(is_equal_approx(float(game.preset_pop), 0.7) and bool(game.renderer_preset_apply_enabled) == false and is_equal_approx(float(fin187.get("dmg", -1.0)), 42.0), "shop card html and stats exercised with preset_pop on and off restores renderer off and preset_pop 0.7")
	# Restore any real save untouched.
	if had:
		var f := FileAccess.open(real, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	game.queue_free()
	for p in [TMP, TMP_BAD, TMP_FIELDS, TMP_FIELDS_BAD, TMP_MARKERS, TMP_MARKERS_BAD, TMP_LOW, TMP_TIER]:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

	print("SETTINGS_SMOKE failures=", failures)
	quit(0 if failures == 0 else 1)

extends SceneTree
## Settings persistence smoke (v50g3 ow_settings2 subset + ow_v40_steps).
## Run:
##   godot --headless --path godot --script res://tests/settings_persistence_smoke.gd
## NOTE: headless logic checks only — NOT a Galaxy A14 device test, and
## saving a quality preset does NOT apply renderer preset values.

var failures := 0
const TMP := "user://settings_smoke_save.cfg"
const TMP_BAD := "user://settings_smoke_bad.cfg"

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

	# Restore any real save untouched.
	if had:
		var f := FileAccess.open(real, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	game.queue_free()
	for p in [TMP, TMP_BAD]:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

	print("SETTINGS_SMOKE failures=", failures)
	quit(0 if failures == 0 else 1)

extends SceneTree
## Standalone headless smoke test for godot_ui_audio_kit.
## Run with: godot --headless --script res://godot_ui_audio_kit/tests/test_ui_audio_kit.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[FAIL] " + msg)
	else:
		print("[PASS] " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== godot_ui_audio_kit standalone verification ===")

	# 1. Theme & Arabic TTF fonts
	var theme_res := load("res://godot_ui_audio_kit/ui/arabic_theme.tres")
	_assert(theme_res is Theme, "arabic_theme.tres loads as Theme")
	for fname in ["Cairo-Regular.ttf", "Cairo-Bold.ttf", "ArefRuqaa-Bold.ttf", "NotoNaskhArabic-SemiBold.ttf"]:
		var fpath: String = "res://godot_ui_audio_kit/fonts/" + String(fname)
		_assert(ResourceLoader.exists(fpath), "Font exists: " + fname)

	# 2. GameHUD scene instantiation & RTL check
	var hud_scene := load("res://godot_ui_audio_kit/ui/game_hud.tscn") as PackedScene
	_assert(hud_scene != null, "game_hud.tscn loads as PackedScene")
	var hud := hud_scene.instantiate() as GameHUD
	hud.auto_demo_when_standalone = false
	root.add_child(hud)

	_assert(hud.root_control.layout_direction == Control.LAYOUT_DIRECTION_RTL, "HUD RootControl uses LAYOUT_DIRECTION_RTL")
	hud.set_hp(73.0, 100.0)
	_assert(hud.hp_value_label.text == "73 / 100", "set_hp updates label cleanly")
	hud.set_stamina(64.0, 100.0)
	_assert(hud.stamina_value_label.text == "64%", "set_stamina updates percentage cleanly")
	hud.set_gold(450)
	_assert(hud.gold_label.text == "الذهب: 450", "set_gold renders Arabic label")
	hud.show_toast("اختبار التفاف النص العربي الطويل في واجهة العالم المفتوح", 2.0)
	_assert(hud.toast_panel.visible, "show_toast shows toast panel")

	# 3. Signals check
	var got_attack := [false]
	var got_panel := [""]
	hud.attack_pressed.connect(func() -> void: got_attack[0] = true)
	hud.panel_requested.connect(func(p: String) -> void: got_panel[0] = p)
	hud.btn_attack.pressed.emit()
	hud.btn_shop.pressed.emit()
	_assert(got_attack[0], "attack_pressed signal fires on BtnAttack")
	_assert(got_panel[0] == "shop", "panel_requested('shop') fires on BtnShop")

	# 4. Minimap landmark math check (v50g3 exact coordinates)
	hud.update_minimap(Vector3(28.0, 0.0, -769.0), 0.0)
	var nearest := hud.minimap.get_nearest_landmark()
	_assert(String(nearest.get("id", "")) == "palace", "Minimap nearest landmark at (28, -769) is palace (القصر)")

	# 5. AudioManager + sfx_catalog.json check
	var am := OpenWorldAudioManager.new()
	root.add_child(am)
	var stats := am.get_stats()
	_assert(int(stats["catalog_events"]) == 7, "sfx_catalog.json defines all 7 core SFX events")
	_assert(am.has_event("sword_swing") and am.has_event("footstep_sand"), "AudioManager has sword_swing & footstep_sand")
	# Missing event must fail gracefully without crashing
	_assert(not am.play_sfx("nonexistent_event_xyz"), "Missing event returns false gracefully")

	hud.queue_free()
	am.queue_free()

	if _failures.is_empty():
		print("=== ALL CHECKS PASSED ===")
		quit(0)
	else:
		print("=== FAILED (%d) ===" % _failures.size())
		quit(1)

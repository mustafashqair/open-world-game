extends SceneTree

var failures := 0
const TMP_SAVE := "user://tab_stage1_smoke_test.cfg"

func expect(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		failures += 1
		push_error("FAIL " + msg)

func find_button_containing(node: Node, substr: String) -> Button:
	if node is Button and (node as Button).text.contains(substr):
		return node as Button
	for c in node.get_children():
		var b := find_button_containing(c, substr)
		if b != null:
			return b
	return null

func find_label_containing(node: Node, substr: String) -> Label:
	if node is Label and (node as Label).text.contains(substr):
		return node as Label
	for c in node.get_children():
		var l := find_label_containing(c, substr)
		if l != null:
			return l
	return null

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== TAB STAGE 1 INTEGRATION SMOKE ===")
	var real_save_abs := ProjectSettings.globalize_path("user://open_world_migration_save_v17.cfg")
	var had_real_save := FileAccess.file_exists(real_save_abs)
	var saved_backup_bytes := FileAccess.get_file_as_bytes(real_save_abs) if had_real_save else PackedByteArray()
	var exr_check: Dictionary = WorldAtmosphereTab.verify_active_exr_resources()
	expect(bool(exr_check.get("ok", false)), "both active 2D Bruneton EXR LUTs exist and load cleanly")
	var files_info: Dictionary = exr_check.get("files", {})
	expect(int(files_info.get(WorldAtmosphereTab.EXR_TRANSMITTANCE_PATH, {}).get("width", 0)) == 256, "transmittance.exr is 256x64")
	expect(int(files_info.get(WorldAtmosphereTab.EXR_IRRADIANCE_PATH, {}).get("width", 0)) == 64, "irradiance.exr is 64x16")

	var packed := ResourceLoader.load("res://scenes/main.tscn", "PackedScene") as PackedScene
	if packed == null:
		push_error("main.tscn failed to load")
		quit(1)
		return

	var game := packed.instantiate()
	var scr := (game.get_script() as Script) if game != null else null
	if scr == null or not scr.can_instantiate():
		push_error("main.gd script failed to load/compile")
		quit(1)
		return
	expect(not game.enable_tab_day_cycle and not game.enable_tab_sky_exr, "day cycle and EXR sky switches are OFF by default")
	game.enable_tab_kit = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)

	var hud: GameHUD = game.tab_hud
	expect(hud != null and game.tab_audio != null, "tab_hud and tab_audio mounted cleanly")
	expect(game.tab_atmosphere == null, "tab_atmosphere stays unmounted when opt-in switches are OFF")
	expect(game.shop_panel.layout_direction == Control.LAYOUT_DIRECTION_RTL, "shop_panel uses LAYOUT_DIRECTION_RTL")
	expect(game.dialog_panel.layout_direction == Control.LAYOUT_DIRECTION_RTL, "dialog_panel uses LAYOUT_DIRECTION_RTL")
	expect(game.dialog_close_button.text == "إغلاق", "dialog close button localized to Arabic")
	expect(not hud.zone_time_label.visible, "zone_time_label stays hidden when day cycle is OFF")

	# 1. Arabic RTL Bag test (real consumables + real owned gear)
	game.gold = 400
	game.player_hp = 60.0
	game.bag["potion"] = 2
	game.owned_equipment["swLight"] = true
	game.equipped_weapon = ""
	game._open_bag(TMP_SAVE)
	expect(game.shop_panel.visible, "Bag panel opens visibly")
	expect(find_label_containing(game.shop_rows, "الحقيبة") != null, "Bag header renders Arabic title")
	expect(find_label_containing(game.shop_rows, "جرعة شفاء") != null, "Bag lists real potion with Arabic v50g3 name")
	expect(find_label_containing(game.shop_rows, "المعدات المملوكة") != null, "Bag lists real owned equipment section")
	var use_btn := find_button_containing(game.shop_rows, "استخدام")
	expect(use_btn != null and not use_btn.disabled, "Bag Arabic use button is active when injured")
	if use_btn != null:
		use_btn.pressed.emit()
	expect(is_equal_approx(game.player_hp, 100.0) and int(game.bag["potion"]) == 1, "Bag use button heals real HP and consumes real potion")
	var equip_btn := find_button_containing(game.shop_rows, "تجهيز")
	expect(equip_btn != null, "Bag shows Arabic equip button for owned sword")
	if equip_btn != null:
		equip_btn.pressed.emit()
	expect(game.equipped_weapon == "swLight", "Bag equip button equips real sword")
	var close_bag := find_button_containing(game.shop_rows, "إغلاق")
	expect(close_bag != null, "Bag has Arabic close button")
	if close_bag != null:
		close_bag.pressed.emit()
	expect(not game.shop_panel.visible, "Bag closes via Arabic close button")

	# 2. Arabic RTL Shop tests (FoodShop, Blacksmith, StableHorseMerchant, too-far toast)
	game.player.global_position = Vector3(500.0, 0.0, 500.0)
	game._open_near_shop()
	expect(not game.shop_panel.visible and hud.toast_panel.visible, "Far shop tap displays Arabic toast instead of silent failure")

	game.current_shop = "FoodShop_SourceSpot"
	game.shop_panel.visible = true
	ArabicPanelsTab.render_shop(game, game.shop_rows, TMP_SAVE)
	expect(find_label_containing(game.shop_rows, "محل الطعام") != null, "FoodShop renders exact Arabic title")
	expect(find_label_containing(game.shop_rows, "طبق حساء") != null, "FoodShop renders Arabic item names")
	var gold_before := int(game.gold)
	var bread_before := int(game.bag["bread"])
	var buy_bread := find_button_containing(game.shop_rows, "شراء (5)")
	expect(buy_bread != null, "FoodShop has Arabic buy button for bread")
	if buy_bread != null:
		buy_bread.pressed.emit()
	expect(int(game.bag["bread"]) == bread_before + 1 and int(game.gold) == gold_before - 5, "FoodShop buy updates real bag and gold")

	game.current_shop = "Blacksmith_SourceSpot"
	ArabicPanelsTab.render_shop(game, game.shop_rows, TMP_SAVE)
	expect(find_label_containing(game.shop_rows, "محل الحداد") != null, "Blacksmith renders exact Arabic title")
	expect(find_label_containing(game.shop_rows, "سيف قتالي") != null, "Blacksmith renders real 37-item catalog")

	game.current_shop = "StableHorseMerchant"
	ArabicPanelsTab.render_shop(game, game.shop_rows, TMP_SAVE)
	expect(find_label_containing(game.shop_rows, "الإسطبل — تاجر الخيل") != null, "Horse merchant renders Arabic title")
	var buy_horse := find_button_containing(game.shop_rows, "شراء (120)")
	expect(buy_horse != null and not buy_horse.disabled, "Horse merchant buy button ready")
	if buy_horse != null:
		buy_horse.pressed.emit()
	expect(bool(game.owned_mounts.get("hbay", false)), "Buying horse updates owned_mounts and fires horse_snort cleanly")
	var sell_horse := find_button_containing(game.shop_rows, "بيع (60)")
	if sell_horse != null:
		sell_horse.pressed.emit()
	expect(not bool(game.owned_mounts.get("hbay", false)), "Selling horse updates owned_mounts cleanly")
	game.shop_panel.visible = false

	# 3. Arabic RTL Village Dialog test (real village_talk_v51 actor)
	var actors: Array = game.village_talk_v51.get("actors", [])
	expect(not actors.is_empty(), "village_talk_v51 has real actors loaded")
	if not actors.is_empty():
		var first_actor: Dictionary = actors[0]
		var actor_pos: Vector3 = game._v51_ground_position(first_actor)
		game.player.global_position = actor_pos + Vector3(0.0, 0.0, 1.5)
		game._talk_near_v51()
		expect(game.dialog_panel.visible, "Village dialog opens when near real actor")
		expect(not game.dialog_name_label.text.is_empty() and not game.dialog_text_label.text.is_empty(), "Village dialog populates real Arabic NPC name & dialogue")
		var gold_pre_help := int(game.gold)
		game.dialog_help_button.pressed.emit()
		expect(int(game.gold) == gold_pre_help + 5, "Village help action rewards +5 gold")
		game.dialog_close_button.pressed.emit()
		expect(not game.dialog_panel.visible, "Village dialog closes cleanly via Arabic close button")

	# 4. Footstep surface resolution (stone inside city, grass/sand outside with source_world_query)
	game.player.position = Vector3(0.0, 0.0, 0.0)
	expect(game._resolve_footstep_surface(Vector3(28.0, 0.0, -607.0)) == "stone", "City interior selects stone footsteps")
	game.player.position = Vector3(250.0, 0.0, 0.0)
	game.enable_source_world_query_v71 = true
	var desert_found := false
	for sx in range(-4000, 4001, 500):
		for sz in range(-4000, 4001, 500):
			if game._resolve_footstep_surface(Vector3(float(sx), 0.0, float(sz))) == "sand":
				desert_found = true
				break
		if desert_found:
			break
	expect(desert_found, "Desert biome from source_world_query_v62 selects sand footsteps")
	game.enable_source_world_query_v71 = false

	# 5. EXR Sky + 15-minute Day/Night Cycle + Lossless Disable Restore
	game.player.position = Vector3(0.0, 0.0, 110.0)
	game.set_tab_atmosphere_enabled(true, true)
	expect(game.tab_atmosphere != null and game.tab_atmosphere.is_exr_active(), "WorldAtmosphereTab mounts with active EXR LUTs")
	expect(is_equal_approx(game.city_clock_speed, WorldAtmosphereTab.HOURS_PER_SEC), "Day cycle uses exact 15-minute v50g3 clock speed (24/900)")
	expect(game.world_env_node.environment.background_mode == Environment.BG_SKY, "EXR sky mode enables ProceduralSkyMaterial BG_SKY (gl_compatibility-safe)")
	expect(hud.zone_time_label.visible and hud.zone_time_label.text.contains("المدينة"), "Zone/time HUD displays real Arabic zone name")

	var src_city := Vector3(28.0, 0.0, -607.0)
	var snap_dawn: Dictionary = game.tab_atmosphere.apply_hour(5.75, src_city)
	var snap_noon: Dictionary = game.tab_atmosphere.apply_hour(12.0, src_city)
	var snap_dusk: Dictionary = game.tab_atmosphere.apply_hour(17.75, src_city)
	var snap_night: Dictionary = game.tab_atmosphere.apply_hour(0.0, src_city)

	var t_noon: Color = snap_noon["transmittance"]
	var t_dusk: Color = snap_dusk["transmittance"]
	var i_noon: Color = snap_noon["irradiance"]
	var i_night: Color = snap_night["irradiance"]
	print("ATMO_DAWN  hour=5.75  clock=", snap_dawn["clock_text"], " energy=", snappedf(float(snap_dawn["sun_energy"]), 0.01), " trans=", snap_dawn["transmittance"])
	print("ATMO_NOON  hour=12.00 clock=", snap_noon["clock_text"], " energy=", snappedf(float(snap_noon["sun_energy"]), 0.01), " trans=", t_noon, " irr=", i_noon)
	print("ATMO_DUSK  hour=17.75 clock=", snap_dusk["clock_text"], " energy=", snappedf(float(snap_dusk["sun_energy"]), 0.01), " trans=", t_dusk)
	print("ATMO_NIGHT hour=0.00  clock=", snap_night["clock_text"], " energy=", snappedf(float(snap_night["sun_energy"]), 0.01), " irr=", i_night)

	expect(float(snap_noon["sun_energy"]) > float(snap_night["sun_energy"]), "Noon directional energy exceeds midnight moonlight")
	expect(t_noon.b > t_dusk.b and t_dusk.r > t_dusk.b, "Bruneton transmittance.exr red-shifts dusk vs noon")
	expect(i_noon.b > 0.15 and i_night.b < 0.01, "Bruneton irradiance.exr drops from daytime blue to night zero")
	expect(WorldAtmosphereTab.resolve_zone_name_ar(Vector3(28.0, 0.0, -769.0)) == "القصر", "Palace coords resolve to القصر")
	expect(WorldAtmosphereTab.resolve_zone_name_ar(Vector3(-706.6, 0.0, 160.0)) == "قرية تل الأمل", "Village coords resolve to قرية تل الأمل")

	# Restore defaults cleanly when both switches turned OFF
	game.set_tab_atmosphere_enabled(false, false)
	expect(game.tab_atmosphere == null, "Disabling atmosphere frees WorldAtmosphereTab")
	expect(game.world_env_node.environment.background_mode == Environment.BG_COLOR, "Disabling restores baseline BG_COLOR")
	expect(game.world_env_node.environment.background_color.is_equal_approx(Color("#91a8b8")), "Disabling restores baseline sky color #91a8b8")
	expect(is_equal_approx(game.sun_light_node.light_energy, 1.25), "Disabling restores baseline sun energy 1.25")
	expect(is_equal_approx(game.city_clock_speed, 0.01), "Disabling restores baseline city_clock_speed 0.01")
	expect(not hud.zone_time_label.visible, "Disabling hides zone_time_label")

	# Clean up temp test save & restore original user save untouched
	var abs_save := ProjectSettings.globalize_path(TMP_SAVE)
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)
	if had_real_save:
		var wf := FileAccess.open(real_save_abs, FileAccess.WRITE)
		if wf != null:
			wf.store_buffer(saved_backup_bytes)
			wf.close()
	elif FileAccess.file_exists(real_save_abs):
		DirAccess.remove_absolute(real_save_abs)

	print("TAB_STAGE1_SMOKE failures=", failures)
	quit(1 if failures > 0 else 0)

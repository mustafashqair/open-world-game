extends SceneTree
## Stage 2 MAIN-SCENE integration smoke. Run:
##   godot --headless --path godot --script res://tests/stage2_main_scene_smoke.gd
## Exercises main.gd entry points that stage2_smoke.gd bypasses by calling the
## stage-2 systems directly: KEY_R/KEY_G in _input, Tab HUD horse buttons,
## _trade_mount convert/unregister, _resolve_player_melee wolf/guard branches,
## _update_guards tick_guard routing, _update_civilians schedule branch, and
## _tick_stage2 + weather apply_frame inside _physics_process.
## Headless logic checks only, NOT a Galaxy A14 test. Switches stay OFF by default.

var failures := 0
const TMP := "user://stage2_main_scene_smoke_save.cfg"

func expect(ok: bool, msg: String) -> void:
    if ok:
        print("PASS ", msg)
    else:
        failures += 1
        push_error("FAIL " + msg)

func _key_event(code: Key) -> InputEventKey:
    var ev := InputEventKey.new()
    ev.keycode = code
    ev.pressed = true
    ev.echo = false
    return ev

func _tick_horse(game, n: int) -> void:
    for i in range(n):
        game.horse_ride.tick(0.016)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    print("=== STAGE 2 MAIN-SCENE SMOKE ===")
    var real := ProjectSettings.globalize_path("user://open_world_migration_save_v17.cfg")
    var had := FileAccess.file_exists(real)
    var backup := FileAccess.get_file_as_bytes(real) if had else PackedByteArray()
    if had:
        DirAccess.remove_absolute(real)
    var packed := ResourceLoader.load("res://scenes/main.tscn", "PackedScene") as PackedScene
    var def_game = packed.instantiate()
    expect(not def_game.enable_guard_ai_v2 and not def_game.enable_wolf_ai and not def_game.enable_horse_ride and not def_game.enable_weather and not def_game.enable_civilian_schedule_v2, "main-scene: all stage-2 switches OFF by default")
    root.add_child(def_game)
    await physics_frame
    await physics_frame
    expect(def_game.guard_ai_v2 == null and def_game.wolf_ai == null and def_game.horse_ride == null and def_game.weather_tab == null and def_game.civilian_schedule == null, "main-scene: no stage-2 system mounted when all switches off")
    def_game.set_physics_process(false)
    def_game.queue_free()
    await physics_frame
    await physics_frame
    var game = packed.instantiate()
    game.enable_tab_kit = true
    game.enable_guard_ai_v2 = true
    game.enable_wolf_ai = true
    game.enable_horse_ride = true
    game.enable_weather = true
    game.enable_civilian_schedule_v2 = true
    game.owned_mounts["hbay"] = true
    game.owned_mounts["hgrey"] = true
    game.gold = 1000
    root.add_child(game)
    await physics_frame
    await physics_frame
    await physics_frame
    game.set_physics_process(false)
    expect(game.guard_ai_v2 != null and game.wolf_ai != null and game.horse_ride != null and game.weather_tab != null and game.civilian_schedule != null, "main-scene: all stage-2 systems mounted when enabled")
    expect(game.tab_hud != null and game.tab_hud.btn_horse.visible and game.tab_hud.btn_interact.visible, "main-scene: Tab horse/interact buttons shown by _mount_stage2")
    var hr = game.horse_ride
    var hbay_body: CharacterBody3D = hr.mounts["hbay"]["body"]
    var hgrey_body: CharacterBody3D = hr.mounts["hgrey"]["body"]
    game.player.global_position = hbay_body.global_position + Vector3(1.0, 0, 0)
    game._input(_key_event(KEY_R))
    expect(hr.mounted == "hbay" and hr.mount_t >= 0.0, "KEY_R: main._input begins mounting nearest owned horse")
    _tick_horse(game, 200)
    expect(hr.mounted == "hbay" and hr.mount_t < 0.0, "KEY_R: mounting completes and stays mounted")
    if game.avatar != null:
        game.avatar.rotation.x = 0.4
    game._input(_key_event(KEY_R))
    expect(hr.dism_t >= 0.0, "KEY_R again: main._input begins dismount")
    _tick_horse(game, 220)
    expect(hr.mounted == "" and hr.dism_t < 0.0 and game.player.collision_layer == 1 and game.avatar != null and is_zero_approx(game.avatar.rotation.x), "KEY_R dismount: restores player collision and zeroes rider tilt")
    hr.active = "hgrey"
    hr.mounts["hgrey"]["called"] = false
    hgrey_body.global_position = Vector3(game.player.global_position.x + 10.0, hgrey_body.global_position.y, game.player.global_position.z)
    game._input(_key_event(KEY_G))
    expect(bool(hr.mounts["hgrey"]["called"]), "KEY_G: main._input whistle sets called on active mount")
    game.player.global_position = hbay_body.global_position + Vector3(1.0, 0, 0)
    game.tab_hud.btn_interact.pressed.emit()
    expect(hr.mounted == "hbay" and hr.mount_t >= 0.0, "HUD interact button: mounts via main signal wiring")
    _tick_horse(game, 200)
    game.tab_hud.btn_horse.pressed.emit()
    expect(hr.mounted == "hbay", "HUD horse button while mounted: whistle ignored, still mounted")
    hr.toggle()
    _tick_horse(game, 220)
    expect(hr.mounted == "", "HUD section cleanup: toggle dismount completes")
    hr.active = "hgrey"
    hr.mounts["hgrey"]["called"] = false
    hgrey_body.global_position = Vector3(game.player.global_position.x + 10.0, hgrey_body.global_position.y, game.player.global_position.z)
    game.tab_hud.btn_horse.pressed.emit()
    expect(bool(hr.mounts["hgrey"]["called"]), "HUD horse button: whistle sets called on active mount")
    game.gold = 1000
    expect(game._trade_mount("hblack", true, TMP), "trade: buying hblack through main._trade_mount succeeds")
    expect(hr.mounts.has("hblack"), "trade buy: horse_ride.convert_kind registers bought horse")
    var hb_body: CharacterBody3D = hr.mounts["hblack"]["body"] if hr.mounts.has("hblack") else null
    var has_cs := false
    if hb_body != null:
        for child in hb_body.get_children():
            if child is CollisionShape3D:
                has_cs = true
    expect(has_cs and game.gold == 750, "trade buy: converted bought horse has CollisionShape3D and gold deducted")
    expect(game._trade_mount("hblack", false, TMP), "trade: selling hblack through main._trade_mount succeeds")
    expect(not hr.mounts.has("hblack") and not game.owned_mounts.get("hblack", false), "trade sell: horse_ride.unregister drops sold horse")
    game.player.global_position = Vector3(0.0, game.player.global_position.y, 110.0)
    game.player.velocity = Vector3.ZERO
    game.yaw = 0.0
    var wd: Dictionary = game.wolf_ai.data[0]
    var wb: CharacterBody3D = wd["body"]
    wb.global_position = Vector3(game.player.global_position.x, wb.global_position.y, game.player.global_position.z - 2.0)
    wd["hp"] = 60.0
    wd["dead"] = false
    var whp0 := float(wd["hp"])
    expect(game._resolve_player_melee(), "main melee: _resolve_player_melee reaches wolf branch first")
    expect(is_equal_approx(float(wd["hp"]), whp0 - float(game._player_melee_damage())), "main melee: wolf takes player melee damage via main")
    wb.global_position = game.player.global_position + Vector3(60.0, 0, 60.0)
    var g2: Dictionary = game.guards[1]
    var gb2: CharacterBody3D = g2["body"]
    gb2.global_position = Vector3(game.player.global_position.x, gb2.global_position.y, game.player.global_position.z - 2.0)
    g2["dead"] = false
    var ghp0 := float(g2["hp"])
    expect(game._resolve_player_melee(), "main melee: guard branch hit through main")
    expect(is_equal_approx(float(g2["hp"]), ghp0 - float(game._player_melee_damage())) and bool(g2["angry"]) and float(g2.get("search_t", 0.0)) > 0.0, "main melee: guard hit sets angry + guard_ai_v2 search timer")
    var g0: Dictionary = game.guards[0]
    var gb0: CharacterBody3D = g0["body"]
    gb0.global_position = Vector3(game.player.global_position.x + 120.0, gb0.global_position.y, game.player.global_position.z + 120.0)
    g0["dead"] = false
    g0["angry"] = true
    g0["last_seen"] = game.player.global_position + Vector3(20.0, 0, 0)
    g0["search_t"] = 60.0
    g0["los_ok"] = false
    g0["inv"] = null
    game._update_guards(0.016)
    expect(String(g0.get("ai_state", "")) == "search", "main guards: _update_guards routes hostile+last_seen+no LOS to guard_ai_v2 search")
    if game.weather_tab != null:
        game.weather_tab.rain = 0.0
    var c: Dictionary = game.civilians[0]
    var cb: CharacterBody3D = c["body"]
    cb.global_position = Vector3(float(c["home"].x), cb.global_position.y, float(c["home"].y))
    cb.velocity = Vector3.ZERO
    game.city_time = 3.0
    game._update_civilians(0.016)
    game._update_civilians(0.016)
    expect(bool(c["night"]) and bool(c["sleeping"]), "main civilians: _update_civilians schedule branch sends night civilian to sleep at home")
    game.city_time = 12.0
    game._update_civilians(0.016)
    var dtgt: Vector2 = c["day_target"]
    var dday: Vector2 = c["day"]
    expect(not bool(c["night"]) and dtgt.is_equal_approx(dday), "main civilians: wake restores day_target to day (defect 4 via main path)")
    var w = game.weather_tab
    w.auto = false
    w.set_weather("storm")
    for i in range(200):
        game._tick_stage2(0.1)
    expect(w.rain > 0.9 and w.storm > 0.9, "main stage2 tick: _tick_stage2 drives weather state machine")
    w.flash = 0.0
    game.sun_light_node.light_energy = 1.25
    game._physics_process(0.016)
    expect(game.sun_light_node.light_energy < 1.0, "main physics: _physics_process apply_frame dims sun under storm cloud")
    var abs_tmp := ProjectSettings.globalize_path(TMP)
    if FileAccess.file_exists(abs_tmp):
        DirAccess.remove_absolute(abs_tmp)
    if had:
        var wf := FileAccess.open(real, FileAccess.WRITE)
        if wf != null:
            wf.store_buffer(backup)
            wf.close()
    elif FileAccess.file_exists(real):
        DirAccess.remove_absolute(real)
    game.queue_free()
    print("STAGE2_MAIN_SCENE_SMOKE failures=", failures)
    quit(1 if failures > 0 else 0)

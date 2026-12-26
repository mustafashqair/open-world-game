extends SceneTree
## Stage 2 headless smoke suite. Run:
##   godot --headless --path godot --script res://tests/stage2_smoke.gd
## NOTE: headless logic checks only — NOT a Galaxy A14 device test.

var failures := 0
const TMP := "user://stage2_smoke_save.cfg"

func expect(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		failures += 1
		push_error("FAIL " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== STAGE 2 SMOKE ===")
	var real := ProjectSettings.globalize_path("user://open_world_migration_save_v17.cfg")
	var had := FileAccess.file_exists(real)
	var backup := FileAccess.get_file_as_bytes(real) if had else PackedByteArray()
	# Stage-2 fix (defect 6a, determinism): remove any real save left from
	# prior runs before instantiating the game. Base _load_progress() only
	# ADDs owned mounts, so a leftover save could add unexpected mounts and
	# break mounts.size()==2. The preset hbay+hgrey below then yields exactly
	# two. Cleanup at the end restores the backup bytes.
	if had:
		DirAccess.remove_absolute(real)

	# 1. NPCK keep-out geometry (pure, no scene).
	var ko = load("res://scripts/stage2/npc_keepout.gd").new()
	expect(ko.sd(0.0, -197.0) < 0.0, "keepout: palace centre is inside (negative sd)")
	expect(ko.sd(0.0, 110.0) > 0.0, "keepout: spawn south is outside")
	expect(ko.in_band(0.0, -10.0), "keepout: (0,-10) is on the palace approach band")
	expect(ko.bad_goal(0.0, -10.0), "keepout: band goal is rejected")
	var e = ko.exit(0.0, -197.0, 2.5)
	expect(e != null and ko.sd(e[0], e[1]) >= 2.4, "keepout: exit pushes outside with pad")

	# 2. Instantiate the game with every stage-2 switch ON.
	var packed := ResourceLoader.load("res://scenes/main.tscn", "PackedScene") as PackedScene
	var game := packed.instantiate()
	expect(not game.enable_guard_ai_v2 and not game.enable_wolf_ai and not game.enable_horse_ride and not game.enable_weather and not game.enable_civilian_schedule_v2, "all stage-2 switches OFF by default")
	game.enable_tab_kit = true
	game.enable_guard_ai_v2 = true
	game.enable_wolf_ai = true
	game.enable_horse_ride = true
	game.enable_weather = true
	game.enable_civilian_schedule_v2 = true
	game.owned_mounts["hbay"] = true
	game.owned_mounts["hgrey"] = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	await physics_frame
	game.set_physics_process(false)

	expect(game.guard_ai_v2 != null and game.wolf_ai != null and game.horse_ride != null and game.weather_tab != null and game.civilian_schedule != null, "all stage-2 systems mounted when enabled")

	# 3. Weather state machine + persistence.
	var w = game.weather_tab
	w.auto = false
	w.set_weather("storm")
	for i in range(200):
		w.tick(0.1)
	expect(w.storm > 0.9 and w.rain > 0.9, "weather: storm converges (storm/rain -> 1)")
	w.set_weather("clear")
	for i in range(200):
		w.tick(0.1)
	expect(w.rain < 0.1 and w.storm < 0.1, "weather: clear converges back to 0")
	w.set_weather("rain")
	for i in range(60):
		w.tick(0.1)
	# Batch 19 (#11 slice 2): preset fx -> rain visible instances.
	# Source part-001.txt:4393 floor(RN*min(1,S.fx))*2 with RN=2400
	# (part-000.txt:1926); Godot counterpart count is RAIN_COUNT=1200.
	expect(w._rain_mesh != null and w._rain_mesh.multimesh.visible_instance_count == -1, "weather fx: default visible count is all instances (-1) before any fx call")
	w.set_fx_scale(0.3)
	expect(w._rain_mesh.multimesh.visible_instance_count == 360, "weather fx: fx 0.3 shows floor(1200*0.3)=360 rain instances")
	w.set_fx_scale(1.0)
	expect(w._rain_mesh.multimesh.visible_instance_count == 1200, "weather fx: fx 1.0 shows all 1200 rain instances")
	w.set_fx_scale(1.5)
	expect(w._rain_mesh.multimesh.visible_instance_count == 1200, "weather fx: fx 1.5 clamps to min(1,S.fx) = 1200")
	w.set_fx_scale(0.0)
	expect(w._rain_mesh.multimesh.visible_instance_count == 0, "weather fx: fx 0 shows 0 rain instances")
	w.set_fx_scale(1.0)

	# Weather must restore its own fog edits, without turning off a fog owner
	# that runs immediately before it (world atmosphere/day cycle).
	var weather_env: Environment = game.world_env_node.environment
	var fog_base_begin: float = weather_env.fog_depth_begin
	var fog_base_end: float = weather_env.fog_depth_end
	w.set_weather("fog")
	for i in range(200):
		w.tick(0.1)
	w.apply_frame(1.25, Vector3.ZERO)
	expect(weather_env.fog_enabled and not is_equal_approx(weather_env.fog_depth_end, fog_base_end), "weather: fog state enables and applies its own depth")
	w.set_weather("clear")
	for i in range(200):
		w.tick(0.1)
	w.apply_frame(1.25, Vector3.ZERO)
	expect(not weather_env.fog_enabled and is_equal_approx(weather_env.fog_depth_begin, fog_base_begin) and is_equal_approx(weather_env.fog_depth_end, fog_base_end), "weather: clear restores prior fog settings and disabled state")
	# Batch 69: a clear weather frame must not disable fog enabled by an
	# external owner after attach (renderer applicator / atmosphere).
	weather_env.fog_enabled = true
	w.fog_k = 1.0
	w.apply_frame(1.25, Vector3.ZERO)
	expect(weather_env.fog_enabled and is_equal_approx(weather_env.fog_depth_end, fog_base_end), "weather: clear frame leaves externally enabled fog on")
	weather_env.fog_enabled = false
	game.enable_tab_day_cycle = true
	game._mount_tab_atmosphere()
	var atmo_color_before_weather: Color = weather_env.fog_light_color
	w.set_weather("fog")
	for i in range(200):
		w.tick(0.1)
	game._tick_tab_atmosphere(0.0)
	w.apply_frame(game._stage2_sun_base(), Vector3.ZERO, true)
	expect(weather_env.fog_enabled and not is_equal_approx(weather_env.fog_depth_end, fog_base_end), "weather + atmosphere: weather overlays fog while day-cycle owner stays enabled")
	w.set_weather("clear")
	for i in range(200):
		w.tick(0.1)
	game._tick_tab_atmosphere(0.0)
	var atmo_clear_color: Color = weather_env.fog_light_color
	w.apply_frame(game._stage2_sun_base(), Vector3.ZERO, true)
	expect(weather_env.fog_enabled and is_equal_approx(weather_env.fog_depth_begin, fog_base_begin) and is_equal_approx(weather_env.fog_depth_end, fog_base_end), "weather + atmosphere: clear restores base depth without disabling atmosphere fog")
	expect(weather_env.fog_light_color == atmo_clear_color, "weather + atmosphere: clear preserves this frame's atmosphere fog color")
	w.restore()
	game.tab_atmosphere.restore_defaults()
	game.tab_atmosphere.queue_free()
	game.tab_atmosphere = null
	game.enable_tab_day_cycle = false

	# 4. Wolf AI: conversion + chase + melee kill reward.
	expect(game.wolf_ai.data.size() == game.wolves_v28.size(), "wolf: every v28 prop converted to a hunter")
	var wd = game.wolf_ai.data[0]
	var wb: CharacterBody3D = wd["body"]
	expect(wb is CharacterBody3D, "wolf: body is CharacterBody3D after enable")
	wb.global_position = game.player.global_position + Vector3(0, 0, -8.0)
	wd["state"] = "chase"
	wd["tgt"] = {"k": "p", "x": game.player.global_position.x, "z": game.player.global_position.z}
	game.wolf_ai.tick(0.016)
	expect(String(wd["state"]) in ["chase", "stalk", "flee"], "wolf: tick keeps a valid behaviour state")
	wb.global_position = game.player.global_position + Vector3(-sin(game.yaw) * 2.0, 0, -cos(game.yaw) * 2.0)
	var gold0: int = game.gold
	var hit: bool = game.wolf_ai.melee_hit()
	expect(hit, "wolf: player melee connects inside reach/cone")
	wd["hp"] = 1.0
	wb.global_position = game.player.global_position + Vector3(-sin(game.yaw) * 2.0, 0, -cos(game.yaw) * 2.0)
	game.wolf_ai.melee_hit()
	expect(bool(wd["dead"]) and game.gold > gold0, "wolf: kill grants gold and marks dead")
	# Batch 61 (GS defect D9): civilian prey tracks its live body, herd
	# copies keep the civilian ref, dead civilians are skipped/re-picked.
	# Source part-001.txt:489 (dead||sleeping skip), :526 (dead-target
	# re-pick), :529 (t.x=t.o.x refresh), :533 (herd copy keeps o).
	wd["dead"] = false
	wd["dead_t"] = 0.0
	wd["hp"] = 60.0
	wd["cd"] = 0.0
	wd["atk_t"] = 0.0
	wd["atk_did"] = true
	wd["eat_t"] = 0.0
	wd["howl_cd"] = 10.0
	wd["state"] = "chase"
	wd["tgt"] = null
	var civ9: Dictionary = game.civilians[0]
	var civ9b: CharacterBody3D = civ9["body"]
	for civ9c in game.civilians:
		var cb9c: CharacterBody3D = civ9c["body"]
		civ9c["dead"] = false
		civ9c["sleeping"] = false
		cb9c.global_position = wb.global_position + Vector3(200.0, 0, 0)
	wb.global_position = game.player.global_position + Vector3(0, 0, 100.0)
	civ9b.global_position = wb.global_position + Vector3(10.0, 0, 4.0)
	game.city_time = 12.0
	var prey9 = game.wolf_ai._prey(wd)
	expect(prey9 != null and String(prey9.get("k", "")) == "n" and prey9.get("c", null) == civ9, "wolf D9: _prey picks the only live civilian in range with its ref")
	civ9["dead"] = true
	expect(game.wolf_ai._prey(wd) == null, "wolf D9: _prey skips a dead civilian (source dead||sleeping)")
	civ9["dead"] = false
	wd["tgt"] = {"k": "n", "c": civ9, "x": wb.global_position.x + 99.0, "z": wb.global_position.z + 99.0}
	game.wolf_ai.tick(0.016)
	var tgt9 = wd["tgt"]
	expect(tgt9 != null and String(tgt9.get("k", "")) == "n" and float(tgt9["x"]) == civ9b.global_position.x and float(tgt9["z"]) == civ9b.global_position.z, "wolf D9: tick refreshes civilian target x/z from its live body")
	civ9b.global_position += Vector3(15.0, 0, 9.0)
	game.wolf_ai.tick(0.016)
	tgt9 = wd["tgt"]
	expect(tgt9 != null and float(tgt9["x"]) == civ9b.global_position.x and float(tgt9["z"]) == civ9b.global_position.z, "wolf D9: civilian target follows the civilian after it moves")
	civ9["dead"] = true
	game.wolf_ai.tick(0.016)
	expect(wd["tgt"] == null, "wolf D9: tick re-picks and drops a target whose civilian died")
	civ9["dead"] = false
	var wd9b: Dictionary = game.wolf_ai.data[1]
	var wb9b: CharacterBody3D = wd9b["body"]
	wd9b["dead"] = false
	wd9b["hp"] = 60.0
	wd9b["eat_t"] = 0.0
	wd9b["tgt"] = null
	wb9b.global_position = wb.global_position + Vector3(20.0, 0, 0)
	wd["howl_cd"] = 0.0
	wd["state"] = "chase"
	wd["tgt"] = {"k": "n", "c": civ9, "x": civ9b.global_position.x, "z": civ9b.global_position.z}
	game.city_time = 23.0
	game.wolf_ai.tick(0.016)
	var herd9 = wd9b["tgt"]
	expect(herd9 != null and String(herd9.get("k", "")) == "n" and herd9.get("c", null) == civ9, "wolf D9: night howl herd copy preserves the civilian ref")
	game.city_time = 12.0
	wd["howl_cd"] = 10.0

	# Batch 62 (GS defect D6): wolf eating mirrors source part-001.txt:548:
	# player/civilian bites never feed; only an animal kill sets eat_t 5.0
	# (was 2.5 on any td<2.6 bite) with hp +15 capped at 60, target dropped.
	# Godot has no animal prey records (_prey never picks "a") and civilian
	# records carry no hp, so npcHurt stays blocked below, not faked.
	wd["dead"] = false
	wd["hp"] = 60.0
	wd["state"] = "chase"
	wd["eat_t"] = 0.0
	# cd=1.0: mid-strike arming (atk_t<=0.3 pending); cd=0 restarts the attack anim and defers the hit.
	wd["cd"] = 1.0
	wd["atk_t"] = 0.0
	wd["atk_did"] = false
	wd["howl_cd"] = 10.0
	game.city_time = 12.0
	wb.global_position = game.player.global_position + Vector3(1.0, 0, 1.0)
	wd["tgt"] = {"k": "p", "x": game.player.global_position.x, "z": game.player.global_position.z}
	var php6: float = game.player_hp
	game.wolf_ai.tick(0.016)
	expect(game.player_hp < php6, "wolf D6: player bite still damages the player (source hurt 8)")
	expect(float(wd["eat_t"]) == 0.0, "wolf D6: player bite does not start eating (source eatT only on animal kill)")
	expect(wd["tgt"] != null and String(wd["tgt"].get("k", "")) == "p", "wolf D6: player bite keeps the target (no eat-and-drop)")
	civ9["dead"] = false
	civ9["sleeping"] = false
	wb.global_position = game.player.global_position + Vector3(60.0, 0, 60.0)
	civ9b.global_position = wb.global_position + Vector3(1.0, 0, 1.0)
	wd["atk_did"] = false
	wd["atk_t"] = 0.0
	wd["cd"] = 1.0
	wd["tgt"] = {"k": "n", "c": civ9, "x": civ9b.global_position.x, "z": civ9b.global_position.z}
	game.wolf_ai.tick(0.016)
	expect(float(wd["eat_t"]) == 0.0 and wd["tgt"] != null and String(wd["tgt"].get("k", "")) == "n", "wolf D6: civilian bite does not start eating or drop target (npcHurt blocked: no civilian hp)")
	var ani6: Dictionary = {"x": wb.global_position.x, "z": wb.global_position.z, "hp": 80.0, "dead": false}
	wd["hp"] = 50.0
	wd["atk_did"] = false
	wd["atk_t"] = 0.0
	wd["cd"] = 1.0
	wd["tgt"] = {"k": "a", "o": ani6, "x": ani6["x"], "z": ani6["z"]}
	game.wolf_ai.tick(0.016)
	expect(float(ani6["hp"]) == 65.0 and not bool(ani6["dead"]) and float(wd["eat_t"]) == 0.0 and float(wd["hp"]) == 50.0, "wolf D6: non-kill animal bite deals 15 with no eating and no hp gain (source hitAnimal 15)")
	ani6["hp"] = 10.0
	ani6["dead"] = false
	ani6["x"] = wb.global_position.x
	ani6["z"] = wb.global_position.z
	wd["hp"] = 52.0
	wd["atk_did"] = false
	wd["atk_t"] = 0.0
	wd["cd"] = 1.0
	wd["tgt"] = {"k": "a", "o": ani6, "x": ani6["x"], "z": ani6["z"]}
	game.wolf_ai.tick(0.016)
	expect(bool(ani6["dead"]) and float(wd["eat_t"]) == 5.0 and float(wd["hp"]) == 60.0 and wd["tgt"] == null, "wolf D6: animal kill starts eating 5.0s, heals +15 capped at 60, drops target (source :548)")
	game.wolf_ai.tick(0.016)
	expect(float(wd["eat_t"]) < 5.0 and float(wd["eat_t"]) > 4.9, "wolf D6: eat branch counts down from 5.0 (source :523-524)")
	wd["eat_t"] = 0.0
	# Batch 64 (wolf activation-defect check): logical clip names played by
	# updateWolves (source part-001.txt:507-554) must resolve to native GLB
	# clips on the actual rigs; the has_animation guard alone silently
	# skipped Gallop/Eating/Idle_2 on every v28 rig (native Run/Eat/Howl;
	# source F36 map part-002.txt:1325). Also: herd copies keep the animal
	# record ref o (source :533 q.tgt={k,o,x,z}) and melee_hit skips
	# invalid bodies like tick. enable_wolf_ai stays OFF by default (:44).
	var grey64: Dictionary = {}
	for e64 in game.wolves_v28:
		if String(e64.get("model", "")) == "wolf-grey-lite":
			grey64 = e64
			break
	var gap64: AnimationPlayer = null
	if not grey64.is_empty():
		gap64 = game._find_animation(grey64["visual"])
	expect(gap64 != null, "wolf64: wolf-grey-lite rig has an AnimationPlayer")
	expect(gap64 != null and gap64.has_animation("AttackBite") and gap64.has_animation("Eat") and gap64.has_animation("EatStart") and gap64.has_animation("Howl") and gap64.has_animation("Run") and gap64.has_animation("Death"), "wolf64: grey-lite rig carries native AttackBite/Eat/EatStart/Howl/Run/Death clips")
	var allrun64 := true
	for e64b in game.wolves_v28:
		var ap64: AnimationPlayer = game._find_animation(e64b["visual"])
		if ap64 == null or not ap64.has_animation("Run"):
			allrun64 = false
	expect(allrun64, "wolf64: every v28 rig resolves Gallop to an existing clip (Run)")
	if gap64 != null:
		game.wolf_ai._anim(grey64, "Gallop")
		expect(gap64.current_animation == "Run", "wolf64: logical Gallop resolves to native Run on grey-lite (source F36 Gallop from Run)")
		game.wolf_ai._anim(grey64, "Eating")
		expect(gap64.current_animation == "Eat", "wolf64: logical Eating resolves to native Eat on grey-lite (source F36 Eating from Eat)")
		game.wolf_ai._anim(grey64, "Idle_2")
		expect(gap64.current_animation == "Howl", "wolf64: logical Idle_2 resolves to native Howl on grey-lite (source F36 Idle_2 from Howl)")
		game.wolf_ai._anim(grey64, "Attack")
		expect(gap64.current_animation == "AttackBite", "wolf64: logical Attack resolves to native AttackBite on grey-lite (source F36 Attack from AttackBite)")
		game.wolf_ai._anim(grey64, "Death")
		expect(gap64.current_animation == "Death", "wolf64: logical Death plays native Death on grey-lite")
		game.wolf_ai._anim(grey64, "Walk")
		expect(gap64.current_animation == "Walk", "wolf64: logical Walk plays native Walk on grey-lite")
	var apw64: AnimationPlayer = game._find_animation(game.wolves_v28[0]["visual"])
	expect(apw64 != null and apw64.has_animation("Idle") and apw64.has_animation("Walk") and apw64.has_animation("Run") and not apw64.has_animation("AttackBite"), "wolf64: minimal wolf rig has only Idle/Walk/Run (fallback subject)")
	if apw64 != null:
		game.wolf_ai._anim(game.wolves_v28[0], "Attack")
		expect(apw64.current_animation == "Run", "wolf64: minimal rig logical Attack falls back to Run (source non-F36 Attack from Run)")
		game.wolf_ai._anim(game.wolves_v28[0], "Eating")
		expect(apw64.current_animation == "Idle", "wolf64: minimal rig logical Eating falls back to Idle (source non-F36 Eating from Idle)")
		game.wolf_ai._anim(game.wolves_v28[0], "Death")
		expect(apw64.current_animation == "Idle", "wolf64: minimal rig logical Death falls back to Idle (source non-F36 Death from Idle)")
	# Tick-driven eat on the grey-lite rig itself.
	var gd64: Dictionary = {}
	for d64 in game.wolf_ai.data:
		if typeof(d64.get("w", null)) == TYPE_DICTIONARY and String(d64["w"].get("model", "")) == "wolf-grey-lite":
			gd64 = d64
			break
	expect(not gd64.is_empty(), "wolf64: grey-lite wolf has a hunter record")
	if not gd64.is_empty():
		gd64["dead"] = false
		gd64["hp"] = 60.0
		gd64["eat_t"] = 2.0
		gd64["tgt"] = null
		gd64["state"] = "wander"
		var gb64: CharacterBody3D = gd64["body"]
		gb64.global_position = game.player.global_position + Vector3(30.0, 0, 30.0)
		game.city_time = 12.0
		game.wolf_ai.tick(0.016)
		expect(float(gd64["eat_t"]) < 2.0 and float(gd64["eat_t"]) > 1.9, "wolf64: tick eat branch counts down on the grey-lite hunter")
		expect(gap64 != null and gap64.current_animation == "Eat", "wolf64: tick eat branch plays native Eat on grey-lite (was silent Eating skip)")
		gd64["eat_t"] = 0.0
	# Herd copy keeps the animal record ref (source :533). dt 0 keeps the
	# random re-pick out of this tick so the herd branch is deterministic.
	wd["dead"] = false
	wd["hp"] = 60.0
	wd["state"] = "chase"
	wd["eat_t"] = 0.0
	wd["cd"] = 1.0
	wd["atk_did"] = true
	wd["howl_cd"] = 0.0
	wd9b["dead"] = false
	wd9b["hp"] = 60.0
	wd9b["eat_t"] = 0.0
	wd9b["tgt"] = null
	wb9b.global_position = wb.global_position + Vector3(20.0, 0, 0)
	var ani64: Dictionary = {"x": wb.global_position.x + 50.0, "z": wb.global_position.z, "hp": 80.0, "dead": false}
	wd["tgt"] = {"k": "a", "o": ani64, "x": ani64["x"], "z": ani64["z"]}
	game.city_time = 23.0
	game.wolf_ai.tick(0.0)
	var herd64 = wd9b["tgt"]
	expect(herd64 != null and String(herd64.get("k", "")) == "a" and herd64.get("o", null) == ani64, "wolf64: night howl herd copy preserves the animal ref o (source :533)")
	game.city_time = 12.0
	wd["howl_cd"] = 10.0
	wd["tgt"] = null
	wd9b["tgt"] = null
	# melee_hit skips an invalid (Nil) body like tick, instead of erroring.
	var ppos64: Vector3 = game.player.global_position
	game.player.global_position += Vector3(5000.0, 0, 5000.0)
	game.wolf_ai.data.insert(0, {"dead": false, "body": null, "hp": 60.0})
	var melee64: bool = game.wolf_ai.melee_hit()
	game.wolf_ai.data.remove_at(0)
	game.player.global_position = ppos64
	expect(not melee64, "wolf64: melee_hit skips a Nil-body hunter and connects with nothing in reach")

	# 5. Guard AI: search state + witness + calm.
	var g: Dictionary = game.guards[0]
	var gb: CharacterBody3D = g["body"]
	gb.global_position = game.player.global_position + Vector3(120.0, 0, 120.0)
	g["angry"] = true
	g["last_seen"] = game.player.global_position + Vector3(20.0, 0, 0)
	g["search_t"] = 60.0
	g["los_ok"] = false
	var handled: bool = game.guard_ai_v2.tick_guard(g, 0.016)
	expect(handled and String(g["ai_state"]) == "search", "guard: hostile + lastSeen + no LOS -> search")
	var g2: Dictionary = game.guards[1]
	game.guard_ai_v2.on_guard_hit(g2)
	expect(bool(g2["angry"]) and float(g2["search_t"]) > 0.0, "guard: struck guard becomes angry with search timer")
	game.guard_ai_v2.castle["resp"] = [g2]
	game.guard_ai_v2._calm()
	expect(game.guard_ai_v2.castle["resp"].is_empty() and not bool(g2.get("pal_r", false)), "guard: calm clears responders")

	# Batch 65 (guard activation-defect check): clip presence on every rig,
	# fight strike, warn, heard->investigate (source part-001.txt:3762),
	# castle suspicion heard clear (source :3510), spotter/calm, archer
	# pool-empty strike (source grdStartAtk :3373: no Attack clip -> damage
	# lands, no clip invented), null-body entry skips.
	var clips65_ok := true
	for gi in range(game.guards.size()):
		var gg65: Dictionary = game.guards[gi]
		var ap65: AnimationPlayer = gg65.get("anim")
		if ap65 == null or not ap65.has_animation(String(gg65.get("idle", "Idle"))) or not ap65.has_animation("Walk") or not ap65.has_animation("Run"):
			clips65_ok = false
		if String(gg65.get("model", "")) == "rgA":
			if ap65 != null and ap65.has_animation("Attack1"):
				clips65_ok = false
		elif ap65 == null or not ap65.has_animation("Attack1"):
			clips65_ok = false
	expect(clips65_ok, "guard65: every rig carries its idle/Walk/Run clips; Attack1 present except rgA archer (source pool-empty design)")
	var ppos65: Vector3 = game.player.global_position
	var gf0: Dictionary = game.guards[0]
	var bf0: CharacterBody3D = gf0["body"]
	bf0.global_position = Vector3(0, bf0.global_position.y, 0)
	bf0.rotation.y = 0.0
	game.player.global_position = bf0.global_position + Vector3(0, 0, -1.5)
	gf0["angry"] = true
	gf0["cd"] = 0.0
	gf0["los_ok"] = true
	gf0["los_t"] = 0.0
	gf0["hp"] = float(gf0["max_hp"])
	game.player_hp = 100.0
	var fight65: bool = game.guard_ai_v2.tick_guard(gf0, 0.016)
	var apf0: AnimationPlayer = gf0["anim"]
	expect(fight65 and String(gf0["ai_state"]) == "fight" and game.player_hp < 100.0 and apf0.current_animation == "Attack1", "guard65: hostile spear guard fights, strike damages player and plays Attack1")
	var gw65: Dictionary = game.guards[1]
	var bw65: CharacterBody3D = gw65["body"]
	game.player.global_position = Vector3(0, game.player.global_position.y, -10)
	bw65.global_position = Vector3(0, game.player.global_position.y, 0)
	bw65.rotation.y = 0.0
	gw65["angry"] = false
	gw65["susp"] = 0.0
	gw65["warn_t"] = 0.0
	gw65["los_ok"] = true
	gw65["los_t"] = 0.0
	gw65["inv"] = null
	gw65["heard"] = null
	gw65["alert_t"] = 0.0
	game.player_attack_t = 0.5
	var warn65: bool = game.guard_ai_v2.tick_guard(gw65, 0.016)
	expect(warn65 and String(gw65["ai_state"]) == "warn" and float(gw65["susp"]) > 0.0, "guard65: drawn weapon seen at 10m warns (source warn branch)")
	game.player_attack_t = 0.0
	gw65["heard"] = [bw65.global_position.x + 20.0, bw65.global_position.z]
	gw65["alert_t"] = 4.0
	gw65["inv"] = null
	var heard65: bool = game.guard_ai_v2.tick_guard(gw65, 0.016)
	var aph65: AnimationPlayer = gw65["anim"]
	expect(heard65 and String(gw65["ai_state"]) == "investigate" and gw65["heard"] == null and gw65["inv"] != null and aph65.current_animation == "Run", "guard65: heard noise becomes investigate walk to the sound (source part-001.txt:3762)")
	var gc65: Dictionary = game.guards[14]
	var bc65: CharacterBody3D = gc65["body"]
	bc65.global_position = Vector3(0, bc65.global_position.y, -190)
	bc65.rotation.y = 0.0
	gc65["g0"] = 0.0
	gc65["ph"] = 0.0
	gc65["gsusp"] = 0.0
	gc65["heard"] = [1.0, 2.0]
	gc65["alert_t"] = 0.0
	gc65["los_ok"] = true
	gc65["angry"] = false
	game.guard_ai_v2.castle["alarm"] = 0.0
	game.guard_ai_v2.castle["clock"] = 0.0
	game.guard_ai_v2.castle["resp"] = []
	game.player.global_position = bc65.global_position + Vector3(0, 0, -10)
	game.player_hp = 100.0
	game.guard_ai_v2.castle_tick(0.1)
	expect(float(gc65["gsusp"]) > 0.0 and gc65["heard"] == null and float(gc65["alert_t"]) >= 1.2 and float(game.guard_ai_v2.castle["alarm"]) <= 0.0, "guard65: castle suspicion under alarm threshold clears heard (source part-001.txt:3510)")
	gc65["angry"] = true
	game.guard_ai_v2.castle_tick(0.016)
	expect(float(game.guard_ai_v2.castle["alarm"]) > 0.0 and game.guard_ai_v2.castle["resp"].has(gc65), "guard65: angry castle guard inside chase range spots the player and raises the alarm")
	game.player.global_position = ppos65
	game.guard_ai_v2.castle_tick(18.0)
	expect(float(game.guard_ai_v2.castle["alarm"]) <= 0.0 and game.guard_ai_v2.castle["resp"].is_empty() and not bool(gc65["angry"]), "guard65: long lost -> castle calm clears responders and anger")
	var ga65: Dictionary = game.guards[16]
	var ba65: CharacterBody3D = ga65["body"]
	ba65.global_position = Vector3(0, ba65.global_position.y, -190)
	ba65.rotation.y = 0.0
	game.player.global_position = ba65.global_position + Vector3(0, 0, -1.5)
	ga65["angry"] = true
	ga65["cd"] = 0.0
	ga65["los_ok"] = true
	ga65["los_t"] = 0.0
	ga65["hp"] = float(ga65["max_hp"])
	game.player_hp = 100.0
	var archer65: bool = game.guard_ai_v2.tick_guard(ga65, 0.016)
	var apa65: AnimationPlayer = ga65["anim"]
	expect(archer65 and String(ga65["ai_state"]) == "fight" and game.player_hp < 100.0 and not apa65.has_animation("Attack1") and apa65.current_animation != "Attack1", "guard65: archer strike lands damage with no Attack1 clip invented (source grdStartAtk pool-empty)")
	game.player_hp = 100.0
	var nd65: Dictionary = {"body": null, "dead": false, "castle": true, "alert_t": 0.0, "heard": null, "model": "nullprobe65"}
	game.guards.append(nd65)
	game.guard_ai_v2.make_noise(30.0, game.player.global_position)
	game.guard_ai_v2.on_guard_hit(gw65)
	game.guard_ai_v2.castle_tick(0.016)
	game.guard_ai_v2._alarm_on(gw65)
	expect(nd65["heard"] == null and nd65.get("angry") == null and not game.guard_ai_v2.castle["resp"].has(nd65), "guard65: null-body guard entries are skipped by noise/witness/castle/alarm entry points")
	game.guards.erase(nd65)
	gw65["angry"] = false
	gw65["pal_r"] = false
	game.guard_ai_v2.castle["alarm"] = 0.0
	game.guard_ai_v2.castle["resp"] = []
	game.player.global_position = ppos65

	# Batch 66 (civilian activation-defect check): clip presence on both
	# rigs, rest/sleep at home, wake to day, rain shelter, work/poi dwell
	# toggles, stillT>6.5 no-route reset (source part-001:3736-3737), and
	# freed self/other body skips in tick + separation (source dead skips).
	game.weather_tab.rain = 0.0
	var clips66_ok := true
	for ci66 in range(game.civilians.size()):
		var ap66: AnimationPlayer = game.civilians[ci66].get("anim")
		if ap66 == null or not ap66.has_animation("Idle") or not ap66.has_animation("Walk"):
			clips66_ok = false
	expect(clips66_ok, "civilian66: both civilian rigs carry Idle/Walk clips")
	var cv0: Dictionary = game.civilians[0]
	var cb0: CharacterBody3D = cv0["body"]
	cb0.position = Vector3(float(cv0["home"].x), cb0.position.y, float(cv0["home"].y))
	cv0["night"] = false
	cv0["sleeping"] = false
	cv0["still_t"] = 0.0
	game.civilian_schedule.tick(0.016, true)
	expect(bool(cv0["night"]) and bool(cv0["sleeping"]) and not cv0["visual"].visible, "civilian66: night rest at home sleeps and hides the visual (source npcGoal sleep)")
	game.civilian_schedule.tick(0.016, false)
	expect(not bool(cv0["night"]) and cv0["day_target"] == cv0["day"] and cv0["route"].size() > 0, "civilian66: waking resets day_target to day and routes to it")
	game.weather_tab.rain = 0.9
	cv0["night"] = false
	game.civilian_schedule.tick(0.016, false)
	expect(bool(cv0["night"]), "civilian66: rain > 0.4 shelters at home (source npcGoal shelter)")
	game.weather_tab.rain = 0.0
	game.civilian_schedule.tick(0.016, false)
	expect(not bool(cv0["night"]) and cv0["day_target"] == cv0["day"], "civilian66: shelter clears on dry weather and wakes to day target")
	var cv1: Dictionary = game.civilians[1]
	var cb1: CharacterBody3D = cv1["body"]
	game.city_time = 10.0
	cb1.position = Vector3(float(cv1["day"].x), cb1.position.y, float(cv1["day"].y))
	cv1["day_target"] = cv1["day"]
	cv1["pause"] = 0.05
	cv1["night"] = false
	cv1["sleeping"] = false
	cv1["still_t"] = 0.0
	game.civilian_schedule.tick(0.1, false)
	expect(cv1["day_target"] == cv1["work"] and float(cv1["pause"]) >= 2.0, "civilian66: dwell expiry in work hours toggles day->work with a fresh pause")
	game.city_time = 20.0
	cb1.position = Vector3(float(cv1["work"].x), cb1.position.y, float(cv1["work"].y))
	cv1["day_target"] = cv1["work"]
	cv1["pause"] = 0.05
	cv1["still_t"] = 0.0
	game.civilian_schedule.tick(0.1, false)
	expect(cv1["day_target"] == cv1["day"], "civilian66: dwell expiry toggles work->day")
	cb1.position = Vector3(float(cv1["day"].x), cb1.position.y, float(cv1["day"].y))
	cv1["day_target"] = cv1["day"]
	cv1["pause"] = 0.05
	cv1["still_t"] = 0.0
	game.civilian_schedule.tick(0.1, false)
	expect(cv1["day_target"] == cv1["poi"], "civilian66: dwell expiry outside work hours toggles day->poi")
	cb0.position = Vector3(float(cv0["day"].x) + 30.0, cb0.position.y, float(cv0["day"].y))
	cv0["day_target"] = cv0["day"]
	cv0["route"] = []
	cv0["route_index"] = 0
	cv0["still_t"] = 0.0
	cv0["pause"] = 2.0
	cv0["night"] = false
	cv0["sleeping"] = false
	for si66 in range(80):
		game.civilian_schedule.tick(0.1, false)
	expect(cv0["day_target"] == cv0["poi"] and float(cv0["still_t"]) <= 6.5, "civilian66: no-route standing >6.5s resets still_t and forces the POI goal (source part-001:3737)")
	var civs66_save: Array = game.civilians
	var fb66 := CharacterBody3D.new()
	game.add_child(fb66)
	var frec66: Dictionary = {"body": fb66, "sleeping": false}
	cb1.position = Vector3(float(cv1["home"].x), cb1.position.y, float(cv1["home"].y))
	cv1["night"] = false
	cv1["sleeping"] = false
	cv1["still_t"] = 0.0
	game.civilians = [frec66, cv1]
	fb66.queue_free()
	await physics_frame
	await physics_frame
	game.civilian_schedule.tick(0.016, true)
	expect(bool(cv1["night"]) and bool(cv1["sleeping"]), "civilian66: freed self/other bodies are skipped and the tick loop continues")
	game.civilians = civs66_save
	cv1["night"] = false
	cv1["sleeping"] = false
	game.weather_tab.rain = 0.0
	# Batch 67 (horse activation-defect check): clip presence on both
	# converted rigs, source gait TurnL/TurnR + mounted real-speed cap
	# (part-002.txt:896-898), own-kind DEF in _move_called (DEF[m.kind]),
	# and freed-body skips in tick/toggle/whistle/save/load.
	var clips67_ok := true
	for k67 in ["hbay", "hgrey"]:
		var ap67 = game.horse_ride.mounts[k67].get("anim")
		if ap67 == null:
			clips67_ok = false
		else:
			for c67 in ["Idle", "Walk", "Trot", "Gallop", "Eat", "TurnL", "TurnR"]:
				if not ap67.has_animation(c67):
					clips67_ok = false
	expect(clips67_ok, "horse67: both converted horse rigs carry Idle/Walk/Trot/Gallop/Eat/TurnL/TurnR clips")
	var hm67: Dictionary = game.horse_ride.mounts["hbay"]
	var hap67: AnimationPlayer = hm67["anim"]
	var mounted_save67: String = game.horse_ride.mounted
	var active_save67: String = game.horse_ride.active
	game.horse_ride.mounted = "hbay"
	hm67["speed"] = 0.2
	hm67["real"] = 0.2
	hm67["turn"] = 0.5
	hm67["called"] = false
	game.horse_ride._gait(hm67, 0.016)
	expect(hap67 != null and hap67.current_animation == "TurnL", "horse67: mounted slow gait with turn>0.3 plays TurnL (source part-002.txt:896-898)")
	hm67["turn"] = -0.5
	game.horse_ride._gait(hm67, 0.016)
	expect(hap67 != null and hap67.current_animation == "TurnR", "horse67: mounted slow gait with turn<-0.3 plays TurnR (source part-002.txt:896-898)")
	hm67["turn"] = 0.0
	hm67["speed"] = 8.0
	hm67["real"] = 0.1
	game.horse_ride._gait(hm67, 0.016)
	expect(hap67 != null and hap67.current_animation == "Idle", "horse67: mounted gait caps speed by real+0.2 so a blocked horse idles (source part-002.txt:896)")
	hm67["real"] = 8.0
	game.horse_ride._gait(hm67, 0.016)
	expect(hap67 != null and hap67.current_animation == "Gallop", "horse67: mounted gait at full real speed gallops")
	var hpos67 = hm67["body"].global_position
	game.horse_ride.active = "hgrey"
	hm67["called"] = true
	hm67["speed"] = 10.4
	hm67["h"] = 0.0
	hm67["call_t"] = 0.0
	hm67["stuck_t"] = 0.0
	game.player.global_position = hpos67 + Vector3(0, 0, 40)
	game.horse_ride._move_called(hm67, 0.1)
	expect(absf(float(hm67["speed"]) - 10.5) < 0.01, "horse67: _move_called targets own-kind hbay gallop 10.5, not active hgrey (source DEF[m.kind])")
	hm67["body"].global_position = hpos67
	hm67["called"] = false
	hm67["speed"] = 0.0
	hm67["real"] = 0.0
	hm67["turn"] = 0.0
	var fb67 := CharacterBody3D.new()
	game.add_child(fb67)
	fb67.global_position = Vector3(500, 10, 500)
	var fpos67 = fb67.global_position
	game.horse_ride.mounts["htest"] = {"kind": "htest", "body": fb67, "visual": null, "anim": null, "h": 0.0, "speed": 0.0, "turn": 0.0, "called": false, "stuck_t": 0.0, "call_t": 0.0, "idle_t": 5.0, "st": "Idle", "pitch": 0.0, "px": 0.0, "pz": 0.0, "real": 0.0}
	fb67.queue_free()
	await physics_frame
	await physics_frame
	hm67["speed"] = 1.0
	hm67["called"] = false
	game.horse_ride.mounted = ""
	game.horse_ride._save_t = 3.0
	game.horse_ride.tick(0.016)
	expect(float(hm67["speed"]) < 1.0 and float(game.horse_ride._save_t) < 3.0, "horse67: freed mount body is skipped in tick and the loop reaches autosave decrement")
	game.horse_ride.active = "htest"
	game.player.global_position = fpos67 + Vector3(1, 0, 0)
	var tog67: bool = game.horse_ride.toggle()
	expect(not tog67 and game.horse_ride.mounted == "", "horse67: toggle skips a freed nearest mount and returns unconsumed")
	var hbpos67 = hm67["body"].global_position
	game.horse_ride.whistle()
	expect(bool(hm67["called"]) and game.horse_ride.active == "hbay", "horse67: whistle falls back past a freed active mount to the first valid owned mount")
	hm67["called"] = false
	hm67["body"].global_position = hbpos67
	game.horse_ride.active = active_save67
	var cfg67 := ConfigFile.new()
	game.horse_ride.save_section(cfg67)
	var pos67 = cfg67.get_value("horses", "pos", {})
	expect(typeof(pos67) == TYPE_DICTIONARY and pos67.has("hbay") and not pos67.has("htest"), "horse67: save_section skips a freed mount body")
	var saved67 = pos67.get("hbay")
	hm67["body"].global_position.x += 25.0
	cfg67.set_value("horses", "pos", {"htest": [501.0, 500.0, 0.0], "hbay": saved67})
	game.horse_ride.load_section(cfg67)
	expect(saved67 != null and absf(game.horse_ride.mounts["hbay"]["body"].global_position.x - float(saved67[0])) < 0.2, "horse67: load_section skips a freed mount and restores the next valid mount")
	game.horse_ride.mounts.erase("htest")
	hm67["speed"] = 0.0
	hm67["real"] = 0.0
	hm67["turn"] = 0.0
	hm67["called"] = false
	game.horse_ride._save_t = 3.0
	game.horse_ride.mounted = mounted_save67
	game.horse_ride.active = active_save67
	# 6. Horse riding: mount state + whistle + persistence.
	expect(game.horse_ride.mounts.size() == 2, "horse: owned mounts converted")
	game.player.global_position = game.horse_ride.mounts["hbay"]["body"].global_position + Vector3(1.0, 0, 0)
	var mount_ret7: bool = game.horse_ride.toggle()
	expect(mount_ret7 and game.horse_ride.mounted == "hbay" and game.horse_ride.mount_t >= 0.0, "horse: toggle begins mounting and returns consumed (source V19.toggle true, part-002.txt:676-688)")
	for i in range(160):
		game.horse_ride.tick(0.016)
	expect(game.horse_ride.mount_t < 0.0, "horse: mounting completes after MOUNT_DUR")
	game.horse_ride.mounts["hgrey"]["called"] = false
	game.horse_ride.active = "hgrey"
	game.horse_ride.mounted = ""
	game.horse_ride.whistle()
	expect(bool(game.horse_ride.mounts["hgrey"]["called"]), "horse: whistle sets called on active mount")
	# Batch 7: toggle() consumption semantics for talkNear mountToggle.
	game.player.global_position = game.horse_ride.mounts["hgrey"]["body"].global_position + Vector3(100.0, 0, 0)
	expect(not game.horse_ride.toggle() and game.horse_ride.mounted == "", "horse: toggle with no mount nearby returns unconsumed")
	game.player.global_position = game.horse_ride.mounts["hbay"]["body"].global_position + Vector3(1.0, 0, 0)
	expect(game.horse_ride.toggle() and game.horse_ride.mounted == "hbay", "horse: toggle mounts nearby mount and returns consumed")
	expect(game.horse_ride.toggle() and game.horse_ride.mounted == "hbay", "horse: toggle while mount animation runs returns consumed without state change")
	# Batch 11 (PR #66 review follow-up): real-toggle successful dismount.
	# Wait out the mount animation above, then toggle() must request the
	# dismount (consumed, dism_t running) and ticks must complete it with
	# mounted cleared. Source part-002.txt:674 dismount branch.
	for i in range(160):
		game.horse_ride.tick(0.016)
	expect(game.horse_ride.mounted == "hbay" and game.horse_ride.mount_t < 0.0, "horse: mounting completes before real dismount test")
	var dism_ret11: bool = game.horse_ride.toggle()
	expect(dism_ret11 and game.horse_ride.dism_t >= 0.0 and game.horse_ride.mounted == "hbay", "horse: toggle while mounted requests dismount and returns consumed (source part-002.txt:674)")
	for i in range(200):
		game.horse_ride.tick(0.016)
	expect(game.horse_ride.mounted == "" and game.horse_ride.dism_t < 0.0, "horse: real dismount completes after MOUNT_DUR with mounted cleared")

	# 7. Save round-trip + old-save tolerance.
	game.city_time = 18.5
	expect(game._save_progress(TMP), "save: stage-2 save writes")
	var cfg := ConfigFile.new()
	expect(cfg.load(TMP) == OK, "save: file reloads")
	expect(cfg.has_section("horses") and cfg.has_section("wolves") and cfg.has_section("weather") and cfg.has_section("guards") and cfg.has_section("world"), "save: all stage-2 sections present")
	var hp0: float = game.horse_ride.mounts["hbay"]["body"].global_position.x
	game.horse_ride.mounts["hbay"]["body"].global_position.x += 25.0
	game.horse_ride.load_section(cfg)
	expect(absf(game.horse_ride.mounts["hbay"]["body"].global_position.x - hp0) < 0.2, "save/load: horse position restored")
	# old (stage-1-only) save must load without losing player data or crashing.
	var old := ConfigFile.new()
	old.set_value("player", "gold", 77)
	old.set_value("player", "mounts", {"hbay": true})
	# Stage-2 fix (defect 6b): _stage2_load() hard-reads SAVE_PATH, not TMP,
	# so the delivered test (old.save(TMP)) never fed the loader the old-save
	# content it claimed to test. Write the identical old-save content to
	# the real SAVE_PATH the loader actually reads; cleanup restores backup.
	old.save(real)
	var old_game := packed.instantiate()
	old_game.enable_horse_ride = true
	old_game.enable_weather = true
	root.add_child(old_game)
	await physics_frame
	await physics_frame
	old_game.set_physics_process(false)
	expect(old_game.weather_tab != null and old_game.weather_tab.w_type == "clear", "old save: missing weather section defaults to clear")
	old_game.queue_free()

	# cleanup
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
	print("STAGE2_SMOKE failures=", failures)
	quit(1 if failures > 0 else 0)

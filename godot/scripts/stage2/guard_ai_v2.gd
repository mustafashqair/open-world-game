class_name GuardAIV2
extends RefCounted
## Stage 2 full guard AI port of v50g3 updateNPC guard branches + castleTick +
## witnessGuards + NPCK exemption. part-001:3489-3530,3685-3842,4870-4884,5197-5205.
## Operates on main.gd `guards` dictionaries. Movement uses direct steering +
## existing _move_guard_v2 (gravity/slide/palace push-out); the source A* npcWalk
## navigation is NOT ported (documented deviation). Opt-in: main.enable_guard_ai_v2.

const SEARCH_T := 60.0
const WITNESS_R := 22.0
const SIGHT := 34.0
const PAL_FOV := cos(55.0 * PI / 180.0)
const PAL_RD := 22.0
const PAL_RN := 12.0
const PAL_ALARM_R := 38.0
const PAL_CALM_T := 17.0
const PAL_SUSP_T := 1.0
const CASTLE := {"x": 0.0, "z": -197.0, "R": 34.0, "warnR": 40.0, "chaseR": 56.0}

var game
var keepout
var sus: Array = []
var castle := {"alarm": 0.0, "lost": 0.0, "clock": 0.0, "said": 0.0, "warned": 0.0, "alarms": 0, "resp": []}

func _init(g, ko) -> void:
	game = g
	keepout = ko

func _night() -> bool:
	var el := sin((float(game.city_time) - 6.0) * TAU / 24.0) / sqrt(1.09)
	return smoothstep(-0.08, 0.25, el) < 0.5

func _los(b: CharacterBody3D) -> bool:
	var origin := b.global_position + Vector3(0, 1.0, 0)
	var end: Vector3 = game.player.global_position + Vector3(0, 1.0, 0)
	var ray := PhysicsRayQueryParameters3D.create(origin, end)
	ray.exclude = [b.get_rid(), game.player.get_rid()]
	return game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _sees(g: Dictionary, b: CharacterBody3D, d: float, dvec: Vector3) -> bool:
	if game.player_hp <= 0.0 or d >= 45.0:
		return false
	var los_t := float(g.get("los_t", 0.0))
	if los_t <= 0.0:
		g["los_t"] = 0.25
		g["los_ok"] = _los(b)
	else:
		g["los_t"] = los_t - game.get_physics_process_delta_time()
	if not bool(g.get("los_ok", false)):
		return false
	if d < 5.0:
		return true
	var sight := SIGHT * (1.35 if float(g.get("alert_t", 0.0)) > 0.0 else 1.0) * (0.7 if _night() else 1.0)
	var fwd := Vector2(-sin(b.rotation.y), -cos(b.rotation.y))
	var flat := Vector2(dvec.x, dvec.z)
	return d < sight and fwd.dot(flat.normalized()) > 0.17

func _steer(g: Dictionary, b: CharacterBody3D, target: Vector3, speed: float, dt: float) -> bool:
	var to := target - b.global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 0.05:
		var dir := to.normalized()
		b.velocity.x = dir.x * speed
		b.velocity.z = dir.z * speed
		b.rotation.y = atan2(-dir.x, -dir.z)
	else:
		b.velocity.x = 0.0
		b.velocity.z = 0.0
	game._move_guard_v2(b, dt)
	var ap: AnimationPlayer = g.get("anim")
	var clip := "Run" if speed > 3.0 else "Walk"
	if ap and ap.has_animation(clip) and ap.current_animation != clip:
		ap.play(clip, 0.15)
	return dist < 0.6

func _idle_anim(g: Dictionary) -> void:
	var ap: AnimationPlayer = g.get("anim")
	var idle := String(g.get("idle", "Idle"))
	if ap and ap.has_animation(idle) and ap.current_animation != idle:
		ap.play(idle, 0.2)

func _strike(g: Dictionary, dmg: float) -> void:
	var incoming: float = game._incoming_damage(dmg)
	game.player_hp = maxf(0.0, game.player_hp - incoming)
	var ap: AnimationPlayer = g.get("anim")
	if ap and ap.has_animation("Attack1"):
		ap.play("Attack1", 0.08)
	if game.combat_log:
		game.combat_log.text = "Guard hit: -" + str(snappedf(incoming, 0.1)) + " HP"

## Returns true when this guard was fully handled by AI v2 (main skips legacy).
func tick_guard(g: Dictionary, dt: float) -> bool:
	var b: CharacterBody3D = g.get("body")
	if b == null or not is_instance_valid(b) or bool(g.get("dead", false)):
		return false
	if game.player == null:
		return false
	g["alert_t"] = maxf(0.0, float(g.get("alert_t", 0.0)) - dt)
	g["warn_t"] = maxf(0.0, float(g.get("warn_t", 0.0)) - dt)
	if g.get("inv") != null:
		var inv: Array = g["inv"]
		inv[2] = float(inv[2]) - dt
		if float(inv[2]) <= 0.0:
			g["inv"] = null
	var dvec: Vector3 = game.player.global_position - b.global_position
	dvec.y = 0.0
	var d: float = dvec.length()
	var sees := _sees(g, b, d, dvec)
	var hostile := bool(g.get("angry", false))
	if sees and hostile:
		g["last_seen"] = game.player.global_position
		g["search_t"] = SEARCH_T
		g["search_done"] = false
		sus = [game.player.global_position.x, game.player.global_position.z, 12.0]
	elif hostile and not sees and sus.size() == 3 and float(sus[2]) > 0.0 and g.get("last_seen") == null and not bool(g.get("search_done", false)):
		g["last_seen"] = Vector3(sus[0], b.global_position.y, sus[1])
		g["search_t"] = SEARCH_T
	if sus.size() == 3:
		sus[2] = float(sus[2]) - dt
	var in_chase := Vector2(game.player.global_position.x - CASTLE["x"], game.player.global_position.z - CASTLE["z"]).length() < CASTLE["chaseR"]
	var is_castle := bool(g.get("castle", false)) or bool(g.get("pal_r", false))
	if is_castle and in_chase and castle["resp"].has(g):
		g["ai_state"] = "fight"
		var ri: int = castle["resp"].find(g)
		var a := atan2(CASTLE["z"] - game.player.global_position.z, CASTLE["x"] - game.player.global_position.x) + (float(ri) - (float(castle["resp"].size()) - 1.0) / 2.0) * 1.5
		var rr := 0.0 if d > 6.0 else 1.7
		var goal: Vector3 = game.player.global_position + Vector3(cos(a) * rr, 0, sin(a) * rr)
		if d > 2.2:
			_steer(g, b, goal, 6.2, dt)
		else:
			b.velocity.x = 0.0
			b.velocity.z = 0.0
			game._move_guard_v2(b, dt)
			if float(g.get("cd", 0.0)) <= 0.0:
				g["cd"] = 0.9 + randf() * 0.4
				_strike(g, 21.0 if bool(g.get("castle", false)) else 14.0)
		return true
	if hostile and (not bool(g.get("castle", false)) or in_chase) and (sees or (d < 40.0 and bool(g.get("los_ok", false)))):
		g["ai_state"] = "fight"
		g["search_t"] = SEARCH_T
		var maxhp := float(g.get("max_hp", 175.0))
		if float(g.get("hp", maxhp)) < maxhp * 0.3:
			g["flee_hp"] = true
		if bool(g.get("flee_hp", false)):
			if float(g.get("hp", maxhp)) > maxhp * 0.8:
				g["flee_hp"] = false
			g["hp"] = minf(maxhp, float(g.get("hp", maxhp)) + 8.0 * dt)
			if d < 14.0 and d > 0.01:
				var away: Vector3 = b.global_position - dvec.normalized() * 7.0
				_steer(g, b, away, 5.6, dt)
			return true
		g["strafe"] = float(g.get("strafe", 0.0)) - dt
		if float(g.get("strafe", 0.0)) <= 0.0:
			g["strafe"] = 1.1 + randf() * 1.7
			g["strafe_d"] = 1.0 if randf() < 0.5 else -1.0
		var slot := int(g.get("slot", guards_slot(g)))
		var a := float(slot) * 1.57 + 0.7 + (float(g.get("strafe_d", 1.0)) * 0.9 if d < 6.0 else 0.0)
		var rr := 0.0 if d > 7.0 else 1.5 + float(slot % 2) * 0.9
		var goal: Vector3 = game.player.global_position + Vector3(cos(a) * rr, 0, sin(a) * rr)
		if d > 2.2:
			_steer(g, b, goal, 6.5, dt)
		else:
			b.velocity.x = 0.0
			b.velocity.z = 0.0
			game._move_guard_v2(b, dt)
			if float(g.get("cd", 0.0)) <= 0.0:
				g["cd"] = 0.8 + randf() * 0.4
				_strike(g, 21.0 if bool(g.get("castle", false)) else 14.0)
		return true
	if not hostile and sees and float(game.player_attack_t) > 0.0 and d < 15.0:
		g["ai_state"] = "warn"
		g["susp"] = float(g.get("susp", 0.0)) + dt
		b.rotation.y = atan2(-dvec.x, -dvec.z)
		b.velocity.x = 0.0
		b.velocity.z = 0.0
		game._move_guard_v2(b, dt)
		if float(g.get("warn_t", 0.0)) <= 0.0 and float(g.get("susp", 0.0)) > 0.7:
			g["warn_t"] = 6.0
			if float(g.get("susp", 0.0)) > 5.5:
				g["angry"] = true
				game._notify_tab_toast("فقد الحارس صبره!")
			else:
				game._notify_tab_toast("حارس: اخفض سلاحك فوراً!")
		return true
	if g.get("heard") != null and g.get("inv") == null and not hostile:
		var heard_pos: Array = g["heard"]
		g["inv"] = [heard_pos[0], heard_pos[1], 10.0]
		g["heard"] = null
	if g.get("inv") != null:
		g["ai_state"] = "investigate"
		var p: Array = g["inv"]
		var arrived := _steer(g, b, Vector3(p[0], b.global_position.y, p[1]), 6.0, dt)
		if arrived:
			g["last_seen"] = Vector3(p[0], b.global_position.y, p[1])
			g["search_t"] = 6.0
			g["inv"] = null
		return true
	if hostile and g.get("last_seen") != null and float(g.get("search_t", 0.0)) > 0.0:
		g["ai_state"] = "search"
		g["search_t"] = float(g.get("search_t", 0.0)) - dt
		var ls: Vector3 = g["last_seen"]
		var arrived := _steer(g, b, ls, 5.2, dt)
		if arrived:
			g["pa"] = float(g.get("pa", 0.0)) + dt * 2.4
			b.rotation.y += sin(float(g.get("pa", 0.0))) * dt * 3.2
			if randf() < dt * 0.45:
				g["last_seen"] = ls + Vector3((randf() - 0.5) * 16.0, 0, (randf() - 0.5) * 16.0)
		if float(g.get("search_t", 0.0)) <= 0.0:
			g["last_seen"] = null
			g["search_done"] = true
			g["angry"] = false
		return true
	if float(g.get("alert_t", 0.0)) > 0.0 and g.get("heard") != null:
		g["ai_state"] = "alert"
		var h: Array = g["heard"]
		b.rotation.y = atan2(-(h[0] - b.global_position.x), -(h[1] - b.global_position.z))
		b.velocity.x = 0.0
		b.velocity.z = 0.0
		game._move_guard_v2(b, dt)
		_idle_anim(g)
		g["heard"] = null
		return true
	g["ai_state"] = "post"
	return false

func guards_slot(g: Dictionary) -> int:
	return game.guards.find(g)

func make_noise(r: float, pos: Vector3) -> void:
	for g in game.guards:
		if bool(g.get("dead", false)):
			continue
		var b: CharacterBody3D = g.get("body")
		if b == null:
			continue
		if Vector2(b.global_position.x - pos.x, b.global_position.z - pos.z).length() < r:
			g["alert_t"] = maxf(float(g.get("alert_t", 0.0)), 4.0)
			g["heard"] = [pos.x, pos.z]

func on_guard_hit(victim: Dictionary) -> void:
	victim["angry"] = true
	victim["last_seen"] = game.player.global_position
	victim["search_t"] = SEARCH_T
	for g in game.guards:
		if g == victim or bool(g.get("dead", false)):
			continue
		var b: CharacterBody3D = g.get("body")
		if b == null:
			continue
		var dv: Vector3 = game.player.global_position - b.global_position
		dv.y = 0.0
		var d: float = dv.length()
		if d > WITNESS_R:
			continue
		var fwd := Vector2(-sin(b.rotation.y), -cos(b.rotation.y))
		if d > 5.0 and fwd.dot(Vector2(dv.x, dv.z).normalized()) < -0.2:
			continue
		g["angry"] = true
		g["alert_t"] = maxf(float(g.get("alert_t", 0.0)), 8.0)
		g["inv"] = null
		g["heard"] = null
		g["last_seen"] = game.player.global_position
		g["search_t"] = SEARCH_T

func castle_tick(dt: float) -> void:
	castle["clock"] = float(castle["clock"]) + dt
	castle["warned"] = float(castle["warned"]) - dt
	castle["said"] = float(castle["said"]) - dt
	var pd := Vector2(game.player.global_position.x - CASTLE["x"], game.player.global_position.z - CASTLE["z"]).length()
	var in_zone: bool = game.player_hp > 0.0 and pd < CASTLE["R"]
	var vr := PAL_RN if _night() else PAL_RD
	castle["resp"] = castle["resp"].filter(func(g): return not bool(g.get("dead", false)))
	var seen := false
	var spotter: Variant = null
	for g in game.guards:
		if bool(g.get("dead", false)) or not bool(g.get("castle", false)):
			continue
		var b: CharacterBody3D = g.get("body")
		if b == null:
			continue
		if not g.has("g0"):
			g["g0"] = b.rotation.y
			g["ph"] = randf() * TAU
		if float(castle["alarm"]) <= 0.0:
			b.rotation.y = float(g["g0"]) + 0.75 * sin(float(castle["clock"]) * 0.33 + float(g["ph"]))
		var dv: Vector3 = game.player.global_position - b.global_position
		dv.y = 0.0
		var d: float = dv.length()
		var cs := Vector2(dv.x, dv.z).dot(Vector2(-sin(b.rotation.y), -cos(b.rotation.y))) / maxf(d, 0.001)
		var los: bool = d < 45.0 and bool(g.get("los_ok", false))
		var sees: bool = game.player_hp > 0.0 and los and (d < 2.2 or (d < vr and cs > PAL_FOV))
		if float(castle["alarm"]) > 0.0:
			if sees or (los and d < 30.0):
				seen = true
			continue
		if (bool(g.get("angry", false)) or float(g.get("hit_t", 0.0)) > 0.0) and game.player_hp > 0.0 and pd < CASTLE["chaseR"]:
			spotter = g
			break
		if sees and in_zone:
			var near: bool = d < vr * 0.45 and cs > 0.85
			g["gsusp"] = minf(1.0, float(g.get("gsusp", 0.0)) + dt * (3.5 if near else 1.0 / PAL_SUSP_T))
			if float(g["gsusp"]) >= 1.0:
				spotter = g
				break
			else:
				g["alert_t"] = maxf(float(g.get("alert_t", 0.0)), 1.2)
				g["heard"] = null
		elif float(g.get("gsusp", 0.0)) > 0.0:
			g["gsusp"] = maxf(0.0, float(g["gsusp"]) - dt * 0.4)
	if spotter != null:
		_alarm_on(spotter)
	if float(castle["alarm"]) > 0.0:
		if (seen and pd < CASTLE["chaseR"]) or in_zone:
			castle["lost"] = 0.0
		else:
			castle["lost"] = float(castle["lost"]) + dt
		if float(castle["lost"]) >= PAL_CALM_T or game.player_hp <= 0.0:
			_calm()
		else:
			castle["alarm"] = float(castle["alarm"]) + dt
			if float(castle["said"]) <= 0.0 and pd < CASTLE["chaseR"]:
				castle["said"] = 20.0
				game._notify_tab_toast("حرس القصر: توقّف! الدخول إلى القصر ممنوع")
	else:
		castle["lost"] = 0.0
		if pd < CASTLE["warnR"] and pd >= CASTLE["R"] and float(castle["warned"]) <= 0.0:
			castle["warned"] = 15.0
			game._notify_tab_toast("حارس القصر: منطقة القصر محظورة، ابتعد!")

func _alarm_on(sp: Dictionary) -> void:
	var first := float(castle["alarm"]) <= 0.0
	castle["alarm"] = maxf(float(castle["alarm"]), 0.001)
	castle["lost"] = 0.0
	if first:
		castle["alarms"] = int(castle["alarms"]) + 1
		game._notify_tab_toast("انكشفت! الحراس جايين")
	var ox: float = game.player.global_position.x
	var oz: float = game.player.global_position.z
	for g in game.guards:
		if bool(g.get("dead", false)) or castle["resp"].has(g):
			continue
		var b: CharacterBody3D = g.get("body")
		if b == null:
			continue
		if g != sp and Vector2(b.global_position.x - ox, b.global_position.z - oz).length() > PAL_ALARM_R:
			continue
		if not bool(g.get("castle", false)):
			g["pal_r"] = true
		g["gsusp"] = 0.0
		castle["resp"].append(g)
		g["alert_t"] = maxf(float(g.get("alert_t", 0.0)), 6.0)

func _calm() -> void:
	for g in castle["resp"]:
		g["pal_r"] = false
		g["alert_t"] = 0.0
		g["ai_state"] = "post"
	castle["resp"] = []
	castle["alarm"] = 0.0
	castle["lost"] = 0.0
	for g in game.guards:
		g["gsusp"] = 0.0
		if bool(g.get("castle", false)):
			g["angry"] = false
			g["last_seen"] = null
			g["search_t"] = 0.0

func save_section(cfg: ConfigFile) -> void:
	var arr: Array = []
	for g in game.guards:
		var ls = g.get("last_seen")
		arr.append({"hp": float(g.get("hp", 0.0)), "dead": bool(g.get("dead", false)), "angry": bool(g.get("angry", false)), "search_t": float(g.get("search_t", 0.0)), "last_seen": [ls.x, ls.y, ls.z] if ls != null else null})
	cfg.set_value("guards", "list", arr)
	cfg.set_value("guards", "alarm", float(castle["alarm"]))
	cfg.set_value("guards", "alarms", int(castle["alarms"]))

func load_section(cfg: ConfigFile) -> void:
	var arr = cfg.get_value("guards", "list", [])
	if typeof(arr) == TYPE_ARRAY:
		for i in range(mini(arr.size(), game.guards.size())):
			var s = arr[i]
			if typeof(s) != TYPE_DICTIONARY:
				continue
			var g: Dictionary = game.guards[i]
			g["hp"] = clampf(float(s.get("hp", g.get("hp", 175.0))), 0.0, float(g.get("max_hp", 280.0)))
			g["dead"] = bool(s.get("dead", false))
			g["angry"] = bool(s.get("angry", false))
			g["search_t"] = maxf(0.0, float(s.get("search_t", 0.0)))
			var ls = s.get("last_seen", null)
			if typeof(ls) == TYPE_ARRAY and ls.size() == 3:
				g["last_seen"] = Vector3(ls[0], ls[1], ls[2])
	castle["alarm"] = maxf(0.0, float(cfg.get_value("guards", "alarm", 0.0)))
	castle["alarms"] = maxi(0, int(cfg.get_value("guards", "alarms", 0)))

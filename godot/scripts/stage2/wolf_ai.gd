class_name WolfAI
extends RefCounted
## Stage 2 port of v50g3 WOLVES pack AI (updateWolves/wolfPrey/hitWolf),
## part-001:432-559. Opt-in: main.enable_wolf_ai. Converts the static v28 wolf
## props into CharacterBody3D hunters. Source A* pushOut is approximated with
## Godot move_and_slide + NPCK keep-out; Godot has no animal prey records yet
## (_prey never picks "a") and civilian records carry no hp, so npcHurt is blocked.

const MAX_HP := 60.0
const PREY_PLAYER_R := 30.0
const PREY_NPC_R := 34.0
const LOSE_R := 70.0
const HOME_R := 45.0

var game
var keepout
var data: Array = []
var _vis_t := 0.0

func _init(g, ko) -> void:
	game = g
	keepout = ko

func enable() -> void:
	for w in game.wolves_v28:
		var old: Node3D = w.get("body")
		if old == null or not is_instance_valid(old):
			continue
		var body := CharacterBody3D.new()
		body.name = "WolfAI_" + String(w.get("model", "wolf"))
		body.collision_layer = 2
		body.collision_mask = 1
		body.position = old.position
		body.rotation.y = old.rotation.y
		game.add_child(body)
		for child in old.get_children():
			old.remove_child(child)
			body.add_child(child)
		old.queue_free()
		w["body"] = body
		var p := Vector2(body.position.x, body.position.z)
		data.append({"w": w, "body": body, "hp": MAX_HP, "state": "wander", "home": p, "face": body.rotation.y, "cd": 0.0, "atk_t": 0.0, "atk_did": true, "eat_t": 0.0, "howl_cd": 15.0 + randf() * 30.0, "wa": randf() * TAU, "dead": false, "dead_t": 0.0, "tgt": null, "vis": true})

func _anim(w: Dictionary, clip: String, fade: float = 0.2) -> void:
	var visual: Node3D = w.get("visual")
	if visual == null:
		return
	var ap: AnimationPlayer = game._find_animation(visual)
	if ap == null:
		return
	# Batch 64: resolve the logical clip names updateWolves plays (source
	# part-001.txt:507-554 skPlay names) to native GLB clips exactly like
	# the Three.js wolf template (part-002.txt:1325 F36 list): Gallop from
	# Run, Eating from Eat or Idle, Idle_2 from Howl or Idle, Attack from
	# AttackBite, Attack or Run. Without this the has_animation guard
	# silently skipped Gallop/Eating/Idle_2 on every v28 rig, whose native
	# names are Run/Eat/Howl (verified by the batch-64 probe). The first
	# existing candidate wins; an already-current clip is not restarted.
	var cands: Array = [clip]
	match clip:
		"Attack":
			cands = ["AttackBite", "Attack", "Run"]
		"Gallop":
			cands = ["Gallop", "Run", "Walk"]
		"Eating":
			cands = ["Eating", "Eat", "Idle"]
		"Idle_2":
			cands = ["Idle_2", "Howl", "Idle"]
		"Walk":
			cands = ["Walk", "Run"]
		"Death":
			cands = ["Death", "Idle"]
	for cand in cands:
		if ap.has_animation(cand):
			if ap.current_animation != cand:
				ap.play(cand, fade)
			return

func _prey(d: Dictionary) -> Variant:
	var b: CharacterBody3D = d["body"]
	var best: Variant = null
	var bs := 1e9
	var pp := Vector2(game.player.global_position.x, game.player.global_position.z)
	var wp := Vector2(b.global_position.x, b.global_position.z)
	if game.player_hp > 0.0:
		var q := wp.distance_to(pp)
		if q < PREY_PLAYER_R and q < bs:
			bs = q
			best = {"k": "p", "x": pp.x, "z": pp.y}
	for c in game.civilians:
		var cb: CharacterBody3D = c.get("body")
		# D9 (source part-001.txt:489): skip dead civilians too.
		if cb == null or bool(c.get("dead", false)) or bool(c.get("sleeping", false)):
			continue
		var q := wp.distance_to(Vector2(cb.global_position.x, cb.global_position.z))
		if q < PREY_NPC_R and q < bs:
			bs = q
			best = {"k": "n", "c": c, "x": cb.global_position.x, "z": cb.global_position.z}
	return best

func _move(d: Dictionary, nx: float, nz: float, dt: float) -> void:
	var b: CharacterBody3D = d["body"]
	b.velocity.x = nx
	b.velocity.z = nz
	b.velocity.y -= game.GRAV * dt
	b.move_and_slide()
	if keepout != null:
		var ko = keepout.out(Vector2(b.global_position.x, b.global_position.z), 0.05)
		if ko != null:
			b.global_position.x = ko.x
			b.global_position.z = ko.y

func tick(dt: float) -> void:
	if game.player == null:
		return
	_vis_t -= dt
	var do_vis := _vis_t <= 0.0
	if do_vis:
		_vis_t = 0.2
	var night := float(game.city_time) >= 22.0 or float(game.city_time) < 6.0
	var pp := Vector2(game.player.global_position.x, game.player.global_position.z)
	for d in data:
		var b: CharacterBody3D = d["body"]
		if b == null or not is_instance_valid(b):
			continue
		var wp := Vector2(b.global_position.x, b.global_position.z)
		var dist := wp.distance_to(pp)
		if do_vis:
			d["vis"] = dist < 200.0
			b.visible = bool(d["vis"])
		# Stage-2 fix: dead wolves respawn on their timer even when the player
		# is farther than 400m (previously the distance skip ran first and a
		# distant carcass never returned).
		if bool(d["dead"]):
			d["dead_t"] = float(d["dead_t"]) + dt
			_anim(d["w"], "Death")
			if float(d["dead_t"]) > 30.0:
				d["dead"] = false
				d["hp"] = MAX_HP
				d["state"] = "wander"
				b.global_position = Vector3(d["home"].x, game._terrain_height(d["home"].x, d["home"].y), d["home"].y)
			continue
		if dist > 400.0:
			continue
		d["cd"] = float(d["cd"]) - dt
		d["atk_t"] = float(d["atk_t"]) - dt
		d["howl_cd"] = float(d["howl_cd"]) - dt
		var guards := 0
		for g in game.guards:
			var gb: CharacterBody3D = g.get("body")
			if gb != null and not bool(g.get("dead", false)) and Vector2(gb.global_position.x, gb.global_position.z).distance_to(wp) < 18.0:
				guards += 1
		if (float(d["hp"]) < 20.0 and dist < 14.0) or guards >= 3:
			d["state"] = "flee"
			d["tgt"] = null
		if String(d["state"]) == "flee":
			var ax := 0.0
			var az := 0.0
			if guards > 0:
				for g in game.guards:
					var gb: CharacterBody3D = g.get("body")
					if gb == null or bool(g.get("dead", false)):
						continue
					var q := Vector2(gb.global_position.x, gb.global_position.z).distance_to(wp)
					if q < 30.0 and q > 0.001:
						ax += (wp.x - gb.global_position.x) / q
						az += (wp.y - gb.global_position.z) / q
			else:
				ax = wp.x - pp.x
				az = wp.y - pp.y
			var al := Vector2(ax, az).length()
			if al > 0.001:
				_move(d, ax / al * 7.0, az / al * 7.0, dt)
				d["face"] = lerp_angle(float(d["face"]), atan2(-ax, -az), minf(1.0, dt * 7.0))
			_anim(d["w"], "Gallop", 0.18)
			if float(d["hp"]) > 45.0 or (dist > 55.0 and guards == 0):
				d["state"] = "wander"
		elif float(d["eat_t"]) > 0.0:
			d["eat_t"] = float(d["eat_t"]) - dt
			_anim(d["w"], "Eating", 0.3)
		else:
			# D9 (source part-001.txt:526): a dead civilian target is re-picked.
			var stale9 := false
			var cur9 = d["tgt"]
			if typeof(cur9) == TYPE_DICTIONARY and String(cur9.get("k", "")) == "n" and typeof(cur9.get("c", null)) == TYPE_DICTIONARY:
				stale9 = bool(cur9["c"].get("dead", false))
			if d["tgt"] == null or stale9 or randf() < dt * 0.5:
				d["tgt"] = _prey(d)
				if d["tgt"] != null:
					d["state"] = "stalk" if night else "chase"
			var t = d["tgt"]
			if t != null:
				if t["k"] == "p":
					t["x"] = pp.x
					t["z"] = pp.y
				elif t["k"] == "n":
					# D9 (source part-001.txt:529): track the live civilian body.
					var cc9 = t.get("c", null)
					if typeof(cc9) == TYPE_DICTIONARY and cc9.get("body") != null and is_instance_valid(cc9["body"]):
						var cb9: CharacterBody3D = cc9["body"]
						t["x"] = cb9.global_position.x
						t["z"] = cb9.global_position.z
					elif t["k"] == "a":
						# D6 (source part-001.txt:529): track the animal record x/z.
						var aa6 = t.get("o", null)
						if typeof(aa6) == TYPE_DICTIONARY and aa6.has("x") and aa6.has("z"):
							t["x"] = aa6["x"]
							t["z"] = aa6["z"]
				var tx := float(t["x"]) - wp.x
				var tz := float(t["z"]) - wp.y
				var td := Vector2(tx, tz).length()
				if night and float(d["howl_cd"]) <= 0.0 and td > 8.0:
					d["howl_cd"] = 45.0
					_anim(d["w"], "Idle_2", 0.3)
					for o in data:
						if o != d and not bool(o["dead"]):
							var ob: CharacterBody3D = o["body"]
							if Vector2(ob.global_position.x, ob.global_position.z).distance_to(wp) < 130.0:
								# D9 + batch 64 (source part-001.txt:533): herd copy keeps
								# the civilian ref c and the animal record ref o alike.
								var herd_tgt: Dictionary = {"k": t["k"], "x": t["x"], "z": t["z"]}
								if t.has("c"):
									herd_tgt["c"] = t["c"]
								if t.has("o"):
									herd_tgt["o"] = t["o"]
								o["tgt"] = herd_tgt
								o["state"] = "chase"
				if String(d["state"]) == "stalk":
					if td > 0.001:
						_move(d, tx / td * 2.1, tz / td * 2.1, dt)
					d["face"] = lerp_angle(float(d["face"]), atan2(-tx, -tz), minf(1.0, dt * 6.0))
					_anim(d["w"], "Walk", 0.3)
					if td < 13.0 or (t["k"] == "p" and td < 16.0):
						d["state"] = "chase"
				else:
					if td > 1.9 and td > 0.001:
						_move(d, tx / td * 6.4, tz / td * 6.4, dt)
					_anim(d["w"], "Gallop", 0.15)
					d["face"] = lerp_angle(float(d["face"]), atan2(-tx, -tz), minf(1.0, dt * 8.0))
					if td <= 2.1 and float(d["cd"]) <= 0.0:
						d["cd"] = 1.35
						d["atk_t"] = 0.62
						d["atk_did"] = false
						_anim(d["w"], "Attack", 0.08)
					if td > LOSE_R:
						d["tgt"] = null
						d["state"] = "wander"
				if not bool(d["atk_did"]) and float(d["atk_t"]) <= 0.3:
					d["atk_did"] = true
					if td < 2.6 and t["k"] == "p" and game.player_hp > 0.0:
						var dmg: float = game._incoming_damage(8.0)
						game.player_hp = maxf(0.0, game.player_hp - dmg)
						if game.combat_log:
							game.combat_log.text = "Wolf bite: -" + str(snappedf(dmg, 0.1)) + " HP"
					# D6 (source part-001.txt:548): a landed strike hurts by prey
					# kind; eating starts only on an animal kill (eat branch
					# :523-524). Player/civilian bites never feed the wolf.
					elif td < 2.6 and t["k"] == "a":
						# Animal prey (source hitAnimal :569-571): 15 damage, and
						# only a kill feeds: eat_t 5.0 (was 2.5 on any bite),
						# hp +15 capped at MAX_HP, target dropped. No Godot
						# animal records exist yet, so _prey never picks "a" here;
						# npcHurt (source :3708-3709) stays blocked because the
						# production civilian record carries no hp (main.gd:8946).
						var prey_a = t.get("o", null)
						if typeof(prey_a) == TYPE_DICTIONARY and not bool(prey_a.get("dead", false)):
							prey_a["hp"] = float(prey_a.get("hp", 0.0)) - 15.0
							if float(prey_a["hp"]) <= 0.0:
								prey_a["dead"] = true
								d["eat_t"] = 5.0
								d["hp"] = minf(MAX_HP, float(d["hp"]) + 15.0)
								d["tgt"] = null
			else:
				d["wa"] = float(d["wa"]) + dt * 0.35
				var nx := sin(float(d["wa"])) * 1.1 * 3.0
				var nz := cos(float(d["wa"]) * 1.3) * 1.1 * 3.0
				var cx := wp.x + nx * dt
				var cz := wp.y + nz * dt
				if Vector2(cx - d["home"].x, cz - d["home"].y).length() < HOME_R:
					_move(d, nx, nz, dt)
				d["face"] = lerp_angle(float(d["face"]), atan2(-nx, -nz), minf(1.0, dt * 3.0))
				_anim(d["w"], "Walk", 0.35)
		b.rotation.y = float(d["face"])

func melee_hit() -> bool:
	var facing := Vector2(-sin(game.yaw), -cos(game.yaw))
	for d in data:
		if bool(d["dead"]):
			continue
		var b: CharacterBody3D = d["body"]
		# Batch 64: skip invalid bodies like tick; a Nil body errored here.
		if b == null or not is_instance_valid(b):
			continue
		var dv := Vector2(b.global_position.x - game.player.global_position.x, b.global_position.z - game.player.global_position.z)
		var dist := dv.length()
		if dist < 2.7 and (facing.dot(dv.normalized()) if dist > 0.001 else 1.0) > 0.25:
			var dmg: float = game._player_melee_damage()
			d["hp"] = float(d["hp"]) - dmg
			_move(d, dv.normalized().x * 1.2, dv.normalized().y * 1.2, 0.016)
			if float(d["hp"]) <= 0.0:
				d["dead"] = true
				d["dead_t"] = 0.0
				var g := 8 + randi() % 8
				game.gold += g
				game._notify_tab_toast("أسقطتَ ذئباً (+" + str(g) + " ذهب)")
				if game.tab_audio:
					game.tab_audio.play_sfx("sword_hit")
			return true
	return false

func save_section(cfg: ConfigFile) -> void:
	var arr: Array = []
	for d in data:
		var b: CharacterBody3D = d["body"]
		arr.append({"x": b.global_position.x, "z": b.global_position.z, "hp": float(d["hp"]), "state": String(d["state"]), "dead": bool(d["dead"]), "home": [d["home"].x, d["home"].y]})
	cfg.set_value("wolves", "list", arr)

func load_section(cfg: ConfigFile) -> void:
	var arr = cfg.get_value("wolves", "list", [])
	if typeof(arr) != TYPE_ARRAY:
		return
	for i in range(mini(arr.size(), data.size())):
		var s = arr[i]
		if typeof(s) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = data[i]
		var b: CharacterBody3D = d["body"]
		var x := float(s.get("x", b.global_position.x))
		var z := float(s.get("z", b.global_position.z))
		b.global_position = Vector3(x, game._terrain_height(x, z), z)
		d["hp"] = clampf(float(s.get("hp", MAX_HP)), 0.0, MAX_HP)
		d["state"] = String(s.get("state", "wander"))
		d["dead"] = bool(s.get("dead", false))
		var h = s.get("home", null)
		if typeof(h) == TYPE_ARRAY and h.size() == 2:
			d["home"] = Vector2(h[0], h[1])

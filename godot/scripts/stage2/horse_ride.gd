class_name HorseRide
extends RefCounted
## Stage 2 horse riding port of v50g3 V19 (part-002:456-913): buy/own already in
## main; this adds whistle/call, mount/dismount state machine, gait control and
## called-horse follow. Opt-in: main.enable_horse_ride.
## Deviations (documented): the procedural P22 rider IK / 2.3s climb keyframes are
## replaced by a timed seated attach (no bone IK); HFX A* detour is replaced by
## direct steering + Godot move_and_slide collision; camera zoom on mount is not
## applied (main._update_camera owns the fixed rig). Speeds/turn rates/gaits/
## call distances/dismount spot search/save format follow the source.

const DEF := {"hbay": {"walk": 2.0, "trot": 5.0, "gallop": 10.5}, "hgrey": {"walk": 2.0, "trot": 5.2, "gallop": 11.5}, "hblack": {"walk": 2.1, "trot": 5.4, "gallop": 12.5}}
const CLIP := {"Walk": 1.6, "Trot": 3.6, "Gallop": 7.5}
const MOUNT_DUR := 2.3
const SEAT := 1.15

var game
var mounts: Dictionary = {}
var active := ""
var mounted := ""
var mount_t := -1.0
var dism_t := -1.0
var _save_t := 3.0
var _riding := false
var _prev_body_pos := Vector3.ZERO
var _prev_player_pos := Vector3.ZERO

func _init(g) -> void:
	game = g

func enable() -> void:
	for kind in game.MOUNT_ORDER:
		if not game.owned_mounts.get(kind, false):
			continue
		_convert(kind)
		if active == "":
			active = kind

## Public entry used by main when a horse is bought while riding is enabled:
## the freshly spawned plain Node3D actor becomes a rideable body.
func convert_kind(kind: String) -> void:
	_convert(kind)
	if active == "" and mounts.has(kind):
		active = kind

## Public entry used by main when a horse is sold while riding is enabled:
## drop its ride record and, if it was under the player, end the ride cleanly.
func unregister(kind: String) -> void:
	if not mounts.has(kind):
		return
	if mounted == kind:
		mounted = ""
		mount_t = -1.0
		dism_t = -1.0
		_restore_player()
	if active == kind:
		active = ""
	mounts.erase(kind)
	_sync_ui()

func _restore_player() -> void:
	_riding = false
	if game.player != null:
		game.player.collision_layer = 1
		game.player.collision_mask = 3
	if game.avatar != null:
		game.avatar.rotation.x = 0.0

func _convert(kind: String) -> void:
	if mounts.has(kind):
		return
	var old_raw = game.mount_actors.get(kind)
	if old_raw == null or not is_instance_valid(old_raw):
		return
	var old: Node3D = old_raw
	var body := CharacterBody3D.new()
	body.name = "RideMount_" + kind
	body.collision_layer = 2
	body.collision_mask = 1
	body.position = old.position
	game.add_child(body)
	for child in old.get_children():
		old.remove_child(child)
		body.add_child(child)
	old.queue_free()
	# Stage-2 fix: the delivered conversion created a CharacterBody3D with no
	# CollisionShape3D at all, so the horse fell through / never collided.
	# Give the converted body a capsule; the visual is the first non-shape child.
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.2
	cs.shape = cap
	cs.position = Vector3(0, 1.1, 0)
	body.add_child(cs)
	game.mount_actors[kind] = body
	var visual: Node3D = null
	for child in body.get_children():
		if child is Node3D and not child is CollisionShape3D:
			visual = child
			break
	var ap: AnimationPlayer = game._find_animation(visual) if visual != null else null
	mounts[kind] = {"kind": kind, "body": body, "visual": visual, "anim": ap, "h": body.rotation.y, "speed": 0.0, "turn": 0.0, "called": false, "stuck_t": 0.0, "call_t": 0.0, "idle_t": 5.0, "st": "Idle", "pitch": 0.0, "px": body.position.x, "pz": body.position.z, "real": 0.0}

func _nearest_owned(r: float) -> String:
	var best := ""
	var bd := r
	for kind in mounts:
		if kind == mounted:
			continue
		var b_raw = mounts[kind].get("body")
		if b_raw == null or not is_instance_valid(b_raw):
			continue
		var b: CharacterBody3D = b_raw
		var d := Vector2(b.global_position.x - game.player.global_position.x, b.global_position.z - game.player.global_position.z).length()
		if d < bd:
			bd = d
			best = kind
	return best

func toggle() -> bool:
	if mounted != "":
		_dismount()
		return true
	if mount_t >= 0.0 or dism_t >= 0.0:
		return true # mount/dismount animation in progress; source toggle still consumes the press
	var kind := _nearest_owned(3.6)
	if kind == "":
		# Source (part-002.txt:676) then checks a sale horse within 3.2m:
		# toast + return true (consumes the press). Godot spawns no sale-
		# horse actors yet (only owned mounts are built), so that branch
		# stays deferred to the unified talkNear/sale-horse slice. Until
		# then this returns false exactly like the no-owned-horse case;
		# the caller (e.g. _talk_near_v51) decides what follows.
		return false
	if game.player_hp <= 0.0:
		game._notify_tab_toast("لا يمكن الركوب الآن")
		return true
	mounted = kind
	active = kind
	mount_t = 0.0
	var m: Dictionary = mounts[kind]
	m["speed"] = 0.0
	m["called"] = false
	m["h"] = game.yaw + PI
	game._notify_tab_toast("ركبتَ حصانك — اسحب العصا للمشي و«عدو» للركض")
	_sync_ui()
	return true

func _dismount() -> void:
	if dism_t >= 0.0 or mount_t >= 0.0:
		return
	if mounted == "" or not mounts.has(mounted):
		return
	dism_t = 0.0
	var m: Dictionary = mounts[mounted]
	m["speed"] = 0.0

func _free_at(x: float, z: float) -> bool:
	var y: float = game._terrain_height(x, z)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), Vector3(x, y + 0.9, z))
	var hits: Array = game.get_world_3d().direct_space_state.intersect_shape(q, 4)
	return hits.is_empty()

func _dismount_spot(m: Dictionary) -> Variant:
	var b_raw = m.get("body")
	if b_raw == null or not is_instance_valid(b_raw):
		return null
	var b: CharacterBody3D = b_raw
	var fx := sin(float(m["h"]))
	var fz := cos(float(m["h"]))
	for ab in [[1.5, 0.0], [-1.5, 0.0], [1.9, -0.8], [-1.9, -0.8], [0.0, -2.4], [2.4, 0.6], [-2.4, 0.6], [0.0, 2.6]]:
		var x: float = b.global_position.x + fz * ab[0] + fx * ab[1]
		var z: float = b.global_position.z - fx * ab[0] + fz * ab[1]
		if _free_at(x, z):
			return Vector2(x, z)
	return null

func whistle() -> void:
	if mounted != "":
		return
	var kind := ""
	var m: Dictionary = {}
	var b: CharacterBody3D = null
	var candidates: Array = []
	if mounts.has(active):
		candidates.append(active)
	for k67 in mounts.keys():
		if k67 != active:
			candidates.append(k67)
	for cand in candidates:
		var cand_m: Dictionary = mounts[cand]
		var b_raw = cand_m.get("body")
		if b_raw == null or not is_instance_valid(b_raw):
			continue
		kind = String(cand)
		m = cand_m
		b = b_raw
		break
	if kind == "":
		game._notify_tab_toast("ليس لديك حصان بعد — اشترِ واحداً من تاجر الخيل")
		return
	var d := Vector2(b.global_position.x - game.player.global_position.x, b.global_position.z - game.player.global_position.z).length()
	if d < 5.0:
		game._notify_tab_toast("حصانك بجانبك")
		return
	if d > 170.0:
		var bx := sin(game.yaw)
		var bz := cos(game.yaw)
		b.global_position = Vector3(game.player.global_position.x + bx * 16.0, game._terrain_height(game.player.global_position.x + bx * 16.0, game.player.global_position.z + bz * 16.0), game.player.global_position.z + bz * 16.0)
	m["called"] = true
	m["stuck_t"] = 0.0
	m["call_t"] = 0.0
	active = kind
	game._notify_tab_toast("صفّرتَ… حصانك قادم إليك")

func _ride_vel(m: Dictionary, dt: float) -> void:
	var b_raw = m.get("body")
	if b_raw == null or not is_instance_valid(b_raw):
		return
	var b: CharacterBody3D = b_raw
	var d: Dictionary = DEF.get(mounted, DEF["hbay"])
	var v := Vector2(float(game.held.right) - float(game.held.left), float(game.held.back) - float(game.held.forward))
	if game.tab_hud != null:
		v += game.tab_hud.get_move_vector()
	var mag := minf(1.0, v.length())
	var run: bool = game.held.run or (game.tab_hud != null and game.tab_hud.is_sprinting())
	if mount_t >= 0.0 or dism_t >= 0.0:
		mag = 0.0
		run = false
	var real := Vector2(b.global_position.x - float(m["px"]), b.global_position.z - float(m["pz"])).length() / maxf(dt, 0.001)
	if float(m["speed"]) > 1.5 and real < float(m["speed"]) * 0.45:
		m["speed"] = maxf(real + 0.3, float(m["speed"]) * 0.6)
	m["real"] = lerpf(float(m["real"]), real, minf(1.0, dt * 8.0))
	m["px"] = b.global_position.x
	m["pz"] = b.global_position.z
	var target := 0.0
	if mag > 0.08 and game.player_hp > 0.0:
		var dir := Vector3(v.x, 0, v.y).rotated(Vector3.UP, game.yaw)
		var want := atan2(dir.x, dir.z)
		var dd := atan2(sin(want - float(m["h"])), cos(want - float(m["h"])))
		var sp := float(m["speed"])
		var rate := 2.4 if sp < 0.8 else (2.1 if sp < 3.0 else (1.75 if sp < 7.0 else 1.35))
		m["turn"] = clampf(dd / (rate * 0.25), -1.0, 1.0)
		m["h"] = float(m["h"]) + clampf(dd, -rate * dt, rate * dt)
		target = float(d["gallop"]) if run else (float(d["walk"]) * clampf(mag / 0.55, 0.45, 1.0) if mag < 0.62 else float(d["trot"]))
		if absf(dd) > 1.7:
			target = minf(target, float(d["walk"]))
	else:
		m["turn"] = 0.0
	var acc := (3.6 if target > float(d["trot"]) else 3.0) if target > float(m["speed"]) else (5.5 if target < 0.1 else 4.0)
	m["speed"] = float(m["speed"]) + clampf(target - float(m["speed"]), -acc * dt, acc * dt)
	if float(m["speed"]) < 0.02:
		m["speed"] = 0.0
	var fx := sin(float(m["h"]))
	var fz := cos(float(m["h"]))
	b.velocity.x = fx * float(m["speed"])
	b.velocity.z = fz * float(m["speed"])
	b.velocity.y -= game.GRAV * dt
	b.move_and_slide()
	b.rotation.y = float(m["h"])
	for off in [1.05, -0.95]:
		var hx: float = b.global_position.x + fx * off
		var hz: float = b.global_position.z + fz * off
		if not _free_at(hx, hz):
			b.global_position.x -= fx * off * 0.5
			b.global_position.z -= fz * off * 0.5
			m["speed"] = float(m["speed"]) * 0.5

func _move_called(m: Dictionary, dt: float) -> void:
	var b_raw = m.get("body")
	if b_raw == null or not is_instance_valid(b_raw):
		return
	var b: CharacterBody3D = b_raw
	var dx: float = game.player.global_position.x - b.global_position.x
	var dz: float = game.player.global_position.z - b.global_position.z
	var d := Vector2(dx, dz).length()
	if d < 3.4 or game.player_hp <= 0.0:
		m["called"] = false
		m["speed"] = 0.0
		m["h"] = atan2(dx, dz)
		return
	var df: Dictionary = DEF.get(String(m.get("kind", "hbay")), DEF["hbay"]) # source moveCalled: DEF[m.kind]
	var tgt := float(df["gallop"]) if d > 30.0 else (float(df["trot"]) if d > 10.0 else float(df["walk"]))
	var want := atan2(dx, dz)
	var dd := atan2(sin(want - float(m["h"])), cos(want - float(m["h"])))
	m["h"] = float(m["h"]) + clampf(dd, -2.4 * dt, 2.4 * dt)
	m["speed"] = float(m["speed"]) + clampf((float(df["walk"]) if absf(dd) > 1.5 else tgt) - float(m["speed"]), -5.0 * dt, 3.5 * dt)
	var ox := b.global_position.x
	var oz := b.global_position.z
	b.velocity.x = sin(float(m["h"])) * float(m["speed"])
	b.velocity.z = cos(float(m["h"])) * float(m["speed"])
	b.velocity.y -= game.GRAV * dt
	b.move_and_slide()
	b.rotation.y = float(m["h"])
	var mv := Vector2(b.global_position.x - ox, b.global_position.z - oz).length()
	m["call_t"] = float(m["call_t"]) + dt
	if mv < float(m["speed"]) * dt * 0.3 and float(m["speed"]) > 1.0:
		m["stuck_t"] = float(m["stuck_t"]) + dt
	else:
		m["stuck_t"] = maxf(0.0, float(m["stuck_t"]) - dt)
	if float(m["stuck_t"]) > 1.6 or float(m["call_t"]) > 40.0:
		var bx := sin(game.yaw)
		var bz := cos(game.yaw)
		var nx: float = game.player.global_position.x + bx * 10.0
		var nz: float = game.player.global_position.z + bz * 10.0
		b.global_position = Vector3(nx, game._terrain_height(nx, nz), nz)
		m["stuck_t"] = 0.0
		m["call_t"] = 30.0

func _gait(m: Dictionary, dt: float) -> void:
	var ap_raw = m.get("anim")
	if ap_raw == null or not is_instance_valid(ap_raw):
		return
	var ap: AnimationPlayer = ap_raw
	var mk := String(m.get("kind", ""))
	var is_mounted := mounted != "" and (mk == "" or mk == mounted)
	var s_raw := float(m["speed"])
	var s := minf(s_raw, float(m["real"]) + 0.2) if is_mounted else s_raw # source tick gait: s=mounted?min(speed,real+0.2):speed
	var clip := "Idle"
	if is_mounted or bool(m["called"]) or s_raw > 0.05:
		var slow_thresh := 0.45 if is_mounted else 0.25
		if s < slow_thresh:
			clip = "Idle"
			if is_mounted and absf(float(m["turn"])) > 0.3:
				clip = "TurnL" if float(m["turn"]) > 0.0 else "TurnR"
		else:
			clip = "Walk" if s < 2.7 else ("Trot" if s < 6.2 else "Gallop")
		if ap.has_animation(clip):
			if ap.current_animation != clip:
				ap.play(clip, 0.35)
			if CLIP.has(clip):
				ap.speed_scale = clampf(s / float(CLIP[clip]), 0.55, 1.7)
	else:
		m["idle_t"] = float(m["idle_t"]) - dt
		if float(m["idle_t"]) <= 0.0:
			m["st"] = "Eat" if String(m["st"]) == "Idle" and randf() < 0.45 else "Idle"
			m["idle_t"] = 5.0 + randf() * 8.0
		clip = String(m["st"])
		if ap.has_animation(clip) and ap.current_animation != clip:
			ap.play(clip, 0.35)

func tick(dt: float) -> void:
	if game.player == null:
		return
	# Safety: if the ride was ended outside _dismount (sale, external clear),
	# put the player's collision and avatar tilt back.
	if mounted == "" and _riding:
		_restore_player()
	if mount_t >= 0.0:
		mount_t += dt
		if mount_t >= MOUNT_DUR:
			mount_t = -1.0
	if dism_t >= 0.0:
		dism_t += dt
		if dism_t >= MOUNT_DUR:
			dism_t = -1.0
			if not mounts.has(mounted):
				mounted = ""
				_restore_player()
			else:
				var m: Dictionary = mounts[mounted]
				var spot = _dismount_spot(m)
				if spot == null:
					game._notify_tab_toast("لا مكان آمن للنزول هنا — تقدّم قليلاً")
					dism_t = MOUNT_DUR - 0.5
				else:
					game.player.global_position = Vector3(spot.x, game._terrain_height(spot.x, spot.y) + 0.1, spot.y)
					game.player.velocity = Vector3.ZERO
					# Stage-2 fix: restore collision and zero the rider avatar tilt
					# (delivered code left avatar.rotation.x leaned after dismount).
					_restore_player()
					mounted = ""
					game._notify_tab_toast("نزلتَ عن حصانك — سيبقى هنا")
					_sync_ui()
	for kind in mounts:
		var m: Dictionary = mounts[kind]
		var b_raw = m.get("body")
		if b_raw == null or not is_instance_valid(b_raw):
			continue
		var b: CharacterBody3D = b_raw
		if kind == mounted:
			_ride_vel(m, dt)
			if mount_t < 0.0:
				# Stage-2 fix: follow the horse by its per-tick displacement
				# instead of teleporting the player body to the seat every
				# tick. The player body is collisionless while riding; its own
				# physics displacement is discarded and replaced by the horse
				# delta, so seat offset is preserved without fighting physics.
				if not _riding:
					_riding = true
					_prev_body_pos = b.global_position
					_prev_player_pos = Vector3(b.global_position.x, b.global_position.y + SEAT, b.global_position.z)
					game.player.global_position = _prev_player_pos
					game.player.collision_layer = 0
					game.player.collision_mask = 0
				else:
					var body_delta := b.global_position - _prev_body_pos
					_prev_body_pos = b.global_position
					_prev_player_pos += body_delta
					game.player.global_position = _prev_player_pos
					game.player.velocity = b.velocity
			if game.avatar != null:
				var k := clampf((float(m["speed"]) - 1.0) / 9.0, 0.0, 1.0)
				game.avatar.rotation.x = -deg_to_rad(6.0 + k * 36.0)
				game.avatar.rotation.y = PI
			if game.anim and game.anim.has_animation("Idle") and game.anim.current_animation != "Idle":
				game.anim.play("Idle", 0.2)
		elif bool(m["called"]):
			_move_called(m, dt)
		else:
			if float(m["speed"]) > 0.0:
				m["speed"] = maxf(0.0, float(m["speed"]) - 6.0 * dt)
		_gait(m, dt)
		var fx := sin(float(m["h"]))
		var fz := cos(float(m["h"]))
		var hf: float = game._terrain_height(b.global_position.x + fx, b.global_position.z + fz)
		var hb: float = game._terrain_height(b.global_position.x - fx, b.global_position.z - fz)
		var pt := clampf(atan2(hb - hf, 2.0), -0.3, 0.3)
		m["pitch"] = lerpf(float(m["pitch"]), pt, minf(1.0, dt * 6.0))
		b.rotation.x = float(m["pitch"])
	_save_t -= dt
	if _save_t <= 0.0:
		_save_t = 3.0
		if mounts.size() > 0:
			game._save_progress()

func _sync_ui() -> void:
	if game.tab_hud == null:
		return
	game.tab_hud.btn_interact.text = "انزل" if mounted != "" else "اركب"
	game.tab_hud.btn_horse.visible = mounted == "" and mounts.size() > 0

func save_section(cfg: ConfigFile) -> void:
	var pos := {}
	for kind in mounts:
		var b_raw = mounts[kind].get("body")
		if b_raw == null or not is_instance_valid(b_raw):
			continue
		var b: CharacterBody3D = b_raw
		pos[kind] = [snappedf(b.global_position.x, 0.1), snappedf(b.global_position.z, 0.1), snappedf(float(mounts[kind]["h"]), 0.01)]
	cfg.set_value("horses", "pos", pos)
	cfg.set_value("horses", "active", active)

func load_section(cfg: ConfigFile) -> void:
	active = String(cfg.get_value("horses", "active", active))
	if not mounts.has(active) and mounts.size() > 0:
		active = mounts.keys()[0]
	var pos = cfg.get_value("horses", "pos", {})
	if typeof(pos) != TYPE_DICTIONARY:
		return
	for kind in pos:
		if not mounts.has(kind):
			continue
		var p = pos[kind]
		if typeof(p) != TYPE_ARRAY or p.size() < 2:
			continue
		var b_raw = mounts[kind].get("body")
		if b_raw == null or not is_instance_valid(b_raw):
			continue
		var b: CharacterBody3D = b_raw
		var x := float(p[0])
		var z := float(p[1])
		b.global_position = Vector3(x, game._terrain_height(x, z), z)
		if p.size() >= 3:
			mounts[kind]["h"] = float(p[2])
			b.rotation.y = float(p[2])

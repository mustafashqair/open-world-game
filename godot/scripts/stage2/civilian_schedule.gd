class_name CivilianSchedule
extends RefCounted
## Stage 2 civilian schedule port of v50g3 npcGoal + updateNPC civilian branches
## (part-001:3626-3652,3730-3842). Adds rain shelter, POI dwell, stillness reset,
## separation and rain/night walk factors on top of the stage-1 local grid routes.
## Opt-in: main.enable_civilian_schedule_v2. The source A* npcWalk graph is still
## approximated by main's bounded AStarGrid2D (documented deviation).
## Stage-2 fix: game/keepout are intentionally untyped — typed Node3D/RefCounted
## would reject main-only members (civilians, _route_civilian, keepout.out, ...).

var game
var keepout

func _init(g, ko) -> void:
	game = g
	keepout = ko

func tick(dt: float, night: bool) -> void:
	var rain := 0.0
	if game.weather_tab != null:
		rain = float(game.weather_tab.rain)
	var shelter := rain > 0.4
	for c in game.civilians:
		var b_raw = c.get("body")
		if b_raw == null or not is_instance_valid(b_raw):
			continue
		var b: CharacterBody3D = b_raw
		var rest := night or shelter
		if rest != bool(c.get("night", false)):
			c["night"] = rest
			c["pause"] = 2.0
			# Stage-2 fix (defect 4): mirror the base wake reset at
			# main.gd _update_civilians ("if not night: c.day_target=c.day").
			# The delivered port routed to c["day"] on waking but left a
			# stale work/poi day_target in place, so a civilian could stall.
			if rest:
				game._route_civilian(c, c["home"])
			else:
				c["day_target"] = c["day"]
				game._route_civilian(c, c["day_target"])
		var goal: Vector2 = c["home"] if rest else c["day_target"]
		var offset := goal - Vector2(b.position.x, b.position.z)
		var arrived := offset.length() < 0.45
		# Source stillT (part-001:3736-3737): standing time accumulates whenever
		# the civilian is not moving (arrived at a goal, or no route left to
		# follow), and the >6.5s reset below forces a fresh POI goal.
		var has_route: bool = int(c.get("route_index", 0)) < c["route"].size()
		c["still_t"] = float(c.get("still_t", 0.0)) + dt if arrived or not has_route else 0.0
		if not rest and arrived:
			c["pause"] = maxf(0.0, float(c.get("pause", 0.0)) - dt)
			if float(c["pause"]) <= 0.0:
				var work_time := float(game.city_time) >= 7.0 and float(game.city_time) < 17.0
				c["day_target"] = (c["work"] if work_time else c["poi"]) if c["day_target"] == c["day"] else c["day"]
				c["pause"] = 2.0 + randf() * 3.5
				game._route_civilian(c, c["day_target"])
				goal = c["day_target"]
				offset = goal - Vector2(b.position.x, b.position.z)
				arrived = false
		if float(c.get("still_t", 0.0)) > 6.5 and not rest:
			c["still_t"] = 0.0
			c["day_target"] = c["poi"]
			c["pause"] = 0.0
			game._route_civilian(c, c["day_target"])
		c["sleeping"] = rest and arrived
		c["visual"].visible = not bool(c["sleeping"])
		var movement := Vector2.ZERO
		if not arrived and int(c.get("route_index", 0)) < c["route"].size():
			var waypoint: Vector2 = c["route"][int(c["route_index"])]
			var delta := waypoint - Vector2(b.position.x, b.position.z)
			if delta.length() < 0.18:
				c["route_index"] = int(c["route_index"]) + 1
			else:
				var sp := float(c["walk_speed"]) * (1.35 if rain > 0.2 else 1.0) * (0.92 if night else 1.0)
				movement = delta.normalized() * minf(sp, delta.length() / maxf(dt, 0.001))
		b.velocity.x = movement.x
		b.velocity.z = movement.y
		b.velocity.y -= game.GRAV * dt
		b.move_and_slide()
		if movement.length() > 0.1:
			b.rotation.y = atan2(-movement.x, -movement.y)
		for o in game.civilians:
			if o == c:
				continue
			var ob_raw = o.get("body")
			if ob_raw == null or not is_instance_valid(ob_raw) or bool(o.get("sleeping", false)):
				continue
			var ob: CharacterBody3D = ob_raw
			var sx := b.position.x - ob.position.x
			var sz := b.position.z - ob.position.z
			var sd := Vector2(sx, sz).length()
			if sd < 1.1 and sd > 0.001:
				var k := minf((1.1 - sd) * 0.5, dt * 3.5)
				b.position.x += sx / sd * k
				b.position.z += sz / sd * k
		if keepout != null:
			var ko = keepout.out(Vector2(b.position.x, b.position.z), 0.5)
			if ko != null:
				b.position.x = ko.x
				b.position.z = ko.y
		var ap: AnimationPlayer = c.get("anim")
		var desired := "Walk" if Vector2(b.velocity.x, b.velocity.z).length() > 0.1 else "Idle"
		if ap and ap.has_animation(desired) and ap.current_animation != desired:
			ap.play(desired, 0.22)
		game._update_civilian_far_lod(c)

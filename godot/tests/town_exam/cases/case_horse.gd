extends RefCounted
const Horse := preload("res://town_exam/horse.gd")
const Bus := preload("res://town_exam/command_bus.gd")
const Touch := preload("res://town_exam/touch_controls.gd")
const T := preload("res://tests/town_exam/t.gd")
const DT := 1.0 / 60.0
var tree: SceneTree

func _init(tr: SceneTree) -> void:
	tree = tr

static func h(x: float, z: float) -> float:
	return 4.0 * sin(x * 0.03) + 2.5 * cos(z * 0.045) + 0.02 * x

func _scenario(name: String, t, use_touch: bool, obstacle: bool, move_player: bool) -> Horse:
	var player := [Vector3(0, 0, 0)]
	var horse := Horse.new(Vector3(300, 0, 0), h)
	horse.target_ref = func(): return player[0]
	if obstacle:
		horse.obstacles = [[Vector2(150, 0), 12.0]]
	var bus := Bus.new()
	bus.command.connect(horse.on_command)
	var ui: Control = null
	if use_touch:
		ui = Touch.new(); tree.root.add_child(ui); ui.setup(bus)
		ui.whistle_btn.pressed.emit()
	else:
		var ev := InputEventKey.new(); ev.keycode = KEY_H; ev.pressed = true
		bus.handle_input_event(ev)
	var samples: Array = []
	for i in 60 * 70:
		if move_player and i == 60 * 10: player[0] = Vector3(-40, 0, 25)
		horse.step(DT)
		if i % 60 == 0: samples.append([snappedf(horse.t, 0.01), snappedf(horse.dist_to_target(), 0.01)])
		if horse.state == Horse.S.ARRIVED or horse.state == Horse.S.IDLE and horse.transitions.size() > 1: break
	var d := horse.dist_to_target()
	print("  %s transitions=%s" % [name, horse.transitions])
	print("  %s dist_samples(1Hz,first6)=%s ... last=%s" % [name, samples.slice(0, 6), samples[-1]])
	t.ok(horse.state == Horse.S.ARRIVED, name + "_arrived", "state=%s dist=%.2f t=%.2f" % [Horse.S.keys()[horse.state], d, horse.t])
	t.ok(d >= 2.5 and d <= 3.5, name + "_stop_dist", "dist=%.3f (2.5..3.5)" % d)
	t.ok(horse.max_step_h <= Horse.SPEED * DT + 1e-4, name + "_no_teleport", "max_step=%.4f limit=%.4f" % [horse.max_step_h, Horse.SPEED * DT])
	t.ok(horse.max_ground_err < 1e-4, name + "_on_ground", "max|y-h|=%.6f" % horse.max_ground_err)
	var seq := []
	for tr in horse.transitions: seq.append(tr[2])
	t.ok(seq == ["COMING", "MOVING", "ARRIVED"], name + "_state_order", str(seq))
	if ui: ui.queue_free()
	return horse

func run() -> int:
	var t := T.new("horse")
	_scenario("keyboard_flat_hills", t, false, false, false)
	_scenario("touch_path", t, true, false, false)
	_scenario("obstacle", t, false, true, false)
	_scenario("player_moves", t, false, false, true)
	# same command path: keyboard and touch produce identical bus entries
	var bus := Bus.new(); var ui := Touch.new(); tree.root.add_child(ui); ui.setup(bus)
	ui.whistle_btn.pressed.emit(); ui.mount_btn.pressed.emit()
	var e1 := InputEventKey.new(); e1.keycode = KEY_H; e1.pressed = true; bus.handle_input_event(e1)
	var e2 := InputEventKey.new(); e2.keycode = KEY_F; e2.pressed = true; bus.handle_input_event(e2)
	t.ok(bus.log[0][0] == bus.log[2][0] and bus.log[1][0] == bus.log[3][0], "touch_keyboard_same_path", str(bus.log))
	ui.queue_free()
	# cancel mid-run
	var p := [Vector3.ZERO]
	var hz := Horse.new(Vector3(300, 0, 0), h); hz.target_ref = func(): return p[0]
	hz.on_command(&"whistle", &"test")
	for i in 300: hz.step(DT)
	hz.on_command(&"cancel", &"test")
	var pos_c := hz.pos
	for i in 120: hz.step(DT)
	t.ok(hz.state == Horse.S.IDLE and hz.pos == pos_c, "cancel_not_stuck", "state=%s moved_after=%.3f" % [Horse.S.keys()[hz.state], hz.pos.distance_to(pos_c)])
	hz.on_command(&"whistle", &"test")
	t.ok(hz.state == Horse.S.COMING, "rewhistle_after_cancel", Horse.S.keys()[hz.state])
	# target lost mid-run
	var p2 = [Vector3.ZERO]
	var hl := Horse.new(Vector3(300, 0, 0), h); hl.target_ref = func(): return p2[0]
	hl.on_command(&"whistle", &"test")
	for i in 300: hl.step(DT)
	p2[0] = null
	for i in 10: hl.step(DT)
	t.ok(hl.state == Horse.S.IDLE and hl.transitions[-1][4] == "target_lost", "target_lost_not_stuck", str(hl.transitions[-1]))
	# fully walled in -> gives up, no teleport
	var hb := Horse.new(Vector3(300, 0, 0), h); var p3 := [Vector3.ZERO]; hb.target_ref = func(): return p3[0]
	for k in 24: hb.obstacles.append([Vector2(300, 0) + Vector2(6, 0).rotated(TAU * k / 24.0), 1.2])
	hb.on_command(&"whistle", &"test")
	for i in 60 * 8: hb.step(DT)
	t.ok(hb.state == Horse.S.IDLE and hb.transitions[-1][4] == "stuck_gave_up", "blocked_gives_up", str(hb.transitions[-1]))
	# mount
	var hm := _scenario("mount_after_arrive", T.new("horse_tmp"), false, false, false)
	hm.on_command(&"mount", &"test")
	t.ok(hm.state == Horse.S.MOUNTED, "mount_after_arrive", Horse.S.keys()[hm.state])
	return t.done()

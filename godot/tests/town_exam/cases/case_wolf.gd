extends RefCounted
const Wolf := preload("res://town_exam/wolf.gd")
const T := preload("res://tests/town_exam/t.gd")
const DT := 1.0 / 60.0
var tree: SceneTree
func _init(tr: SceneTree) -> void:
	tree = tr

func _count(world: Node) -> Dictionary:
	var vis := 0; var shapes := 0; var wolves := 0
	for n in world.find_children("*", "", true, false):
		if n is MeshInstance3D and n.is_visible_in_tree(): vis += 1
		if n is CollisionShape3D and not n.disabled and n.is_inside_tree(): shapes += 1
		if n.name == "Wolf": wolves += 1
	return {"wolf_nodes_in_tree": wolves, "visible_meshes": vis, "enabled_shapes": shapes,
		"group_active": tree.get_nodes_in_group(&"town_wolf_active").size()}

func run() -> int:
	var t := T.new("wolf")
	var world := Node3D.new(); world.name = "World"; tree.root.add_child(world)
	var player := Vector3.ZERO
	var wolf := Wolf.new(); wolf.setup(world, Vector3(20, 0, 0), func(): return player)
	var c0 := _count(world)
	t.ok(wolf.is_inside_tree() and wolf.shape.is_inside_tree() and c0.wolf_nodes_in_tree == 1 and c0.visible_meshes == 1 and c0.enabled_shapes == 1, "spawned_active", str(c0))
	var hit_done := false; var despawned_at := -1.0
	var steps_at_despawn := -1
	for i in 60 * 120:
		wolf.sim_step(DT)
		if not hit_done and wolf.state == Wolf.S.CHASE and wolf.position.distance_to(player) <= Wolf.BITE + 0.01:
			wolf.apply_damage(60.0); hit_done = true
		if wolf.state == Wolf.S.DESPAWNED and despawned_at < 0:
			despawned_at = wolf.t; steps_at_despawn = wolf.update_steps; break
	print("  wolf transitions=%s" % [wolf.transitions])
	t.ok(hit_done, "chased_and_hit", "hp=%.1f" % wolf.hp)
	var seq := []
	for tr in wolf.transitions: seq.append(tr[2])
	t.ok(seq == ["CHASE", "FLEE", "DESPAWNED"], "state_order", str(seq))
	t.ok(wolf.max_step <= Wolf.FLEE_SPEED * DT + 1e-5, "no_teleport", "max_step=%.5f" % wolf.max_step)
	var c1 := _count(world)
	t.ok(c1.wolf_nodes_in_tree == 0 and c1.visible_meshes == 0 and c1.enabled_shapes == 0 and c1.group_active == 0 and not wolf.is_inside_tree(), "despawned_not_drawn_no_collision", str(c1))
	var hp_before := wolf.hp
	var acc := wolf.apply_damage(25.0)
	t.ok(not acc and wolf.hp == hp_before and wolf.rejected_hits == 1, "damage_while_despawned_rejected", "accepted=%s hp=%.1f rejected=%d" % [acc, wolf.hp, wolf.rejected_hits])
	for i in int(60 * (Wolf.RESPAWN_DELAY - 1.0)): wolf.sim_step(DT)
	t.ok(wolf.state == Wolf.S.DESPAWNED and wolf.update_steps == steps_at_despawn, "frozen_while_despawned", "update_steps=%d at_despawn=%d" % [wolf.update_steps, steps_at_despawn])
	var guard_n := 0
	while wolf.state == Wolf.S.DESPAWNED and guard_n < 60 * 5:
		wolf.sim_step(DT); guard_n += 1
	var c2 := _count(world)
	t.ok(wolf.state == Wolf.S.IDLE and wolf.hp == Wolf.MAX_HP and wolf.position == wolf.spawn_point, "respawn_full_hp_at_spawn_initial_state", "state=%s hp=%.1f pos=%s" % [Wolf.S.keys()[wolf.state], wolf.hp, wolf.position])
	t.ok(c2.wolf_nodes_in_tree == 1 and c2.visible_meshes == 1 and c2.enabled_shapes == 1, "respawned_active", str(c2))
	t.ok(wolf.t - despawned_at >= Wolf.RESPAWN_DELAY, "respawn_after_delay", "elapsed=%.2f delay=%.1f" % [wolf.t - despawned_at, Wolf.RESPAWN_DELAY])
	world.queue_free()
	return t.done()

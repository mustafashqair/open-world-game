extends SceneTree
func _initialize() -> void:
	await process_frame
	print("root_inside_tree=%s" % root.is_inside_tree())
	var fails := 0
	fails += preload("res://tests/town_exam/cases/case_fixed_sim.gd").new().run()
	fails += preload("res://tests/town_exam/cases/case_horse.gd").new(self).run()
	fails += preload("res://tests/town_exam/cases/case_npc.gd").new().run()
	fails += preload("res://tests/town_exam/cases/case_wolf.gd").new(self).run()
	fails += preload("res://tests/town_exam/cases/case_save_daycycle.gd").new().run()
	fails += preload("res://tests/town_exam/cases/case_work_queue.gd").new().run()
	print("SUITE failed_cases=%d" % fails)
	quit(0 if fails == 0 else 1)

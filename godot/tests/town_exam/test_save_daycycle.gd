extends SceneTree
const Case := preload("res://tests/town_exam/cases/case_save_daycycle.gd")
func _initialize() -> void:
	await process_frame
	var code: int = Case.new().run()
	quit(code)

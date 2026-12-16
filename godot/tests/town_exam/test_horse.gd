extends SceneTree
const Case := preload("res://tests/town_exam/cases/case_horse.gd")
func _initialize() -> void:
	await process_frame
	var code: int = Case.new(self).run()
	quit(code)

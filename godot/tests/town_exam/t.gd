extends RefCounted
var suite := ""
var passed := 0
var failed := 0
func _init(name: String) -> void:
	suite = name
func ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1; print("PASS %s.%s %s" % [suite, name, detail])
	else:
		failed += 1; print("FAIL %s.%s %s" % [suite, name, detail])
func done() -> int:
	print("RESULT %s pass=%d fail=%d" % [suite, passed, failed])
	return 0 if failed == 0 else 1

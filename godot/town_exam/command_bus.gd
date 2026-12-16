## Single command path. Keyboard (InputEvent) and Android touch buttons both call dispatch().
extends RefCounted

signal command(name: StringName, source: StringName)

const KEY_MAP := {KEY_H: &"whistle", KEY_F: &"mount", KEY_X: &"cancel"}
var log: Array = [] # [name, source]

func dispatch(cmd: StringName, source: StringName) -> void:
	log.append([cmd, source])
	command.emit(cmd, source)

func handle_input_event(ev: InputEvent) -> bool:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = (ev as InputEventKey).keycode
		if KEY_MAP.has(k):
			dispatch(KEY_MAP[k], &"keyboard")
			return true
	return false

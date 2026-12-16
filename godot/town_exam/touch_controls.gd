## Android touch buttons. They do NOT talk to the horse; they only call CommandBus.dispatch().
extends Control

var bus: RefCounted
var whistle_btn: Button
var mount_btn: Button

func setup(command_bus: RefCounted) -> void:
	bus = command_bus
	whistle_btn = Button.new(); whistle_btn.name = "WhistleBtn"; whistle_btn.text = "صفارة"
	mount_btn = Button.new(); mount_btn.name = "MountBtn"; mount_btn.text = "اركب"
	add_child(whistle_btn); add_child(mount_btn)
	whistle_btn.pressed.connect(func(): bus.dispatch(&"whistle", &"touch"))
	mount_btn.pressed.connect(func(): bus.dispatch(&"mount", &"touch"))

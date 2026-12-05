class_name TabVirtualJoystick
extends Control
## Multi-touch virtual thumbstick for mobile controls (Galaxy A14 / Android).
## Tracks exact touch_index so camera drag & right-hand action buttons never interfere.

signal move_vector_changed(dir: Vector2)

@export_range(0.0, 0.5, 0.01) var deadzone: float = 0.12
@export var max_radius: float = 54.0
@export var knob_radius: float = 24.0
@export var allow_mouse_emulation: bool = true

@export var ring_fill_color: Color = Color(0.09, 0.07, 0.05, 0.48)
@export var ring_border_color: Color = Color(0.83, 0.68, 0.34, 0.72)
@export var knob_fill_color: Color = Color(0.83, 0.68, 0.34, 0.85)
@export var knob_active_color: Color = Color(0.98, 0.85, 0.48, 0.96)

var output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_active: bool = false
var _knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(148.0, 148.0)


func is_active() -> bool:
	return _touch_index != -1 or _mouse_active


func reset() -> void:
	_touch_index = -1
	_mouse_active = false
	_knob_offset = Vector2.ZERO
	_set_output(Vector2.ZERO)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _touch_index == -1:
				_touch_index = touch.index
				_update_from_local_pos(touch.position)
				accept_event()
		elif touch.index == _touch_index:
			reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_from_local_pos(drag.position)
			accept_event()
	elif allow_mouse_emulation and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_active = true
				_update_from_local_pos(mb.position)
				accept_event()
			elif _mouse_active:
				reset()
				accept_event()
	elif allow_mouse_emulation and event is InputEventMouseMotion:
		if _mouse_active:
			_update_from_local_pos((event as InputEventMouseMotion).position)
			accept_event()


func _update_from_local_pos(local_pos: Vector2) -> void:
	var center := size * 0.5
	var radius := minf(max_radius, minf(size.x, size.y) * 0.5 - knob_radius * 0.5)
	radius = maxf(radius, 16.0)
	var delta := local_pos - center
	var dist := delta.length()
	if dist > radius:
		delta = delta * (radius / dist)
		dist = radius
	_knob_offset = delta
	var norm := dist / radius
	if norm < deadzone:
		_set_output(Vector2.ZERO)
	else:
		var scaled := (norm - deadzone) / (1.0 - deadzone)
		_set_output(delta.normalized() * clampf(scaled, 0.0, 1.0))
	queue_redraw()


func _set_output(vec: Vector2) -> void:
	if vec.is_equal_approx(output):
		return
	output = vec
	move_vector_changed.emit(output)


func _draw() -> void:
	var center := size * 0.5
	var outer_r := minf(max_radius + knob_radius * 0.35, minf(size.x, size.y) * 0.48)
	draw_circle(center, outer_r, ring_fill_color)
	draw_arc(center, outer_r, 0.0, TAU, 48, ring_border_color, 2.0, true)
	draw_arc(center, outer_r * 0.45, 0.0, TAU, 32, Color(ring_border_color, 0.25), 1.0, true)

	var knob_pos := center + _knob_offset
	var k_col := knob_active_color if is_active() else knob_fill_color
	draw_circle(knob_pos, knob_radius, k_col)
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 32, Color(0.12, 0.09, 0.05, 0.85), 2.0, true)

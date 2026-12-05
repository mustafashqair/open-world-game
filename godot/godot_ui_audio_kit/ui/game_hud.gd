class_name GameHUD
extends CanvasLayer
## Standalone Drop-In Arabic RTL Mobile HUD for «العالم المفتوح».
## Zero dependency on main.gd / project.godot — communicates purely via signals and setter methods.
## Enable `demo_mode = true` (or run game_hud.tscn directly) for instant standalone QA.

signal move_vector_changed(dir: Vector2)
signal attack_pressed()
signal jump_pressed()
signal sprint_toggled(active: bool)
signal interact_pressed()
signal horse_whistle_pressed()
signal panel_requested(panel_name: String)

@export var demo_mode: bool = false
@export var auto_demo_when_standalone: bool = true

@onready var root_control: Control = $RootControl
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_value_label: Label = %HpValueLabel
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var stamina_value_label: Label = %StaminaValueLabel
@onready var gold_label: Label = %GoldLabel
@onready var zone_time_label: Label = %ZoneTimeLabel
@onready var minimap: MinimapHUD = %MinimapHUD
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var toast_label: Label = %ToastLabel
@onready var interact_hint_panel: PanelContainer = %InteractHintPanel
@onready var interact_hint_label: Label = %InteractHintLabel
@onready var joystick: TabVirtualJoystick = %VirtualJoystick

@onready var btn_attack: Button = %BtnAttack
@onready var btn_jump: Button = %BtnJump
@onready var btn_sprint: Button = %BtnSprint
@onready var btn_interact: Button = %BtnInteract
@onready var btn_horse: Button = %BtnHorse
@onready var btn_bag: Button = %BtnBag
@onready var btn_shop: Button = %BtnShop
@onready var btn_talk: Button = %BtnTalk
@onready var btn_map: Button = %BtnMap

var _toast_timer: float = 0.0
var _sprint_active: bool = false
var _demo_time: float = 0.0
var _demo_pos: Vector3 = Vector3(28.0, 0.0, -347.0)
var _demo_yaw: float = 0.0
var _demo_move: Vector2 = Vector2.ZERO
var _demo_audio: OpenWorldAudioManager = null


func _ready() -> void:
	if root_control != null:
		root_control.layout_direction = Control.LAYOUT_DIRECTION_RTL

	_style_stamina_bar()
	_wire_controls()
	toast_panel.visible = false
	interact_hint_panel.visible = false

	# Initialize sensible defaults
	set_hp(100.0, 100.0)
	set_stamina(100.0, 100.0)
	set_gold(125)
	set_zone_and_time("المدينة", 1, "08:30")
	update_minimap(_demo_pos, _demo_yaw)

	if auto_demo_when_standalone and get_tree() != null and get_tree().current_scene == self:
		demo_mode = true
	if demo_mode:
		_setup_demo_mode()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false

	if demo_mode:
		_tick_demo(delta)


func set_hp(current: float, maximum: float = 100.0) -> void:
	var max_v := maxf(1.0, maximum)
	var cur_v := clampf(current, 0.0, max_v)
	if hp_bar != null:
		hp_bar.max_value = max_v
		hp_bar.value = cur_v
	if hp_value_label != null:
		hp_value_label.text = "%d / %d" % [int(round(cur_v)), int(round(max_v))]


func set_stamina(current: float, maximum: float = 100.0) -> void:
	var max_v := maxf(1.0, maximum)
	var cur_v := clampf(current, 0.0, max_v)
	if stamina_bar != null:
		stamina_bar.max_value = max_v
		stamina_bar.value = cur_v
	if stamina_value_label != null:
		stamina_value_label.text = "%d%%" % int(round((cur_v / max_v) * 100.0))


func set_gold(amount: int) -> void:
	if gold_label != null:
		gold_label.text = "الذهب: %d" % maxi(0, amount)


func set_zone_and_time(zone_ar: String, day_number: int, time_hhmm: String) -> void:
	if zone_time_label != null:
		zone_time_label.text = "%s  ·  اليوم %d  ·  %s" % [zone_ar, maxi(1, day_number), time_hhmm]


func update_minimap(world_pos: Vector3, yaw_rad: float) -> void:
	if minimap != null:
		minimap.update_player(world_pos, yaw_rad)


func show_interact_hint(text_ar: String) -> void:
	if interact_hint_panel == null or interact_hint_label == null:
		return
	var trimmed := text_ar.strip_edges()
	interact_hint_panel.visible = not trimmed.is_empty()
	interact_hint_label.text = trimmed


func hide_interact_hint() -> void:
	if interact_hint_panel != null:
		interact_hint_panel.visible = false


func show_toast(text_ar: String, duration_sec: float = 2.6) -> void:
	if toast_panel == null or toast_label == null:
		return
	toast_label.text = text_ar
	toast_panel.visible = true
	_toast_timer = maxf(0.4, duration_sec)


func get_move_vector() -> Vector2:
	return joystick.output if joystick != null else Vector2.ZERO


func is_sprinting() -> bool:
	return _sprint_active


func _wire_controls() -> void:
	if joystick != null:
		joystick.move_vector_changed.connect(func(v: Vector2) -> void:
			_demo_move = v
			move_vector_changed.emit(v)
		)
	if btn_attack != null:
		btn_attack.pressed.connect(func() -> void:
			attack_pressed.emit()
			if demo_mode:
				show_toast("ضربة سيف!")
				if _demo_audio != null:
					_demo_audio.play_sfx("sword_swing")
		)
	if btn_jump != null:
		btn_jump.pressed.connect(func() -> void:
			jump_pressed.emit()
			if demo_mode:
				show_toast("قفز!")
		)
	if btn_sprint != null:
		btn_sprint.toggle_mode = true
		btn_sprint.toggled.connect(func(on: bool) -> void:
			_sprint_active = on
			btn_sprint.text = "ركض ✓" if on else "ركض"
			sprint_toggled.emit(on)
		)
	if btn_interact != null:
		btn_interact.pressed.connect(func() -> void:
			interact_pressed.emit()
			if demo_mode:
				show_toast("تفاعل مع العنصر القريب")
		)
	if btn_horse != null:
		btn_horse.pressed.connect(func() -> void:
			horse_whistle_pressed.emit()
			if demo_mode:
				show_toast("صفير استدعاء الحصان!")
				if _demo_audio != null:
					_demo_audio.play_sfx("horse_snort")
		)
	if btn_bag != null:
		btn_bag.pressed.connect(func() -> void: _emit_panel("bag", "فتح الحقيبة والمعدات"))
	if btn_shop != null:
		btn_shop.pressed.connect(func() -> void: _emit_panel("shop", "فتح قائمة المتجر"))
	if btn_talk != null:
		btn_talk.pressed.connect(func() -> void: _emit_panel("talk", "بدء الحوار"))
	if btn_map != null:
		btn_map.pressed.connect(func() -> void: _emit_panel("map", "فتح خريطة العالم"))


func _emit_panel(panel_id: String, demo_msg: String) -> void:
	panel_requested.emit(panel_id)
	if demo_mode:
		show_toast(demo_msg)


func _style_stamina_bar() -> void:
	if stamina_bar == null:
		return
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.24, 0.66, 0.40, 0.95)
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_right = 5
	fill.corner_radius_bottom_left = 5
	stamina_bar.add_theme_stylebox_override("fill", fill)


func _setup_demo_mode() -> void:
	_demo_audio = OpenWorldAudioManager.new()
	_demo_audio.name = "DemoAudioManager"
	add_child(_demo_audio)
	show_interact_hint("وضع العرض المستقل — جرّب عصا التحكم وأزرار اللمس")
	show_toast("مرحباً في واجهة العالم المفتوح (RTL)", 3.5)


func _tick_demo(delta: float) -> void:
	_demo_time += delta
	var speed := 9.5 if _sprint_active else 4.2
	if _demo_move.length() > 0.05:
		_demo_pos.x += _demo_move.x * speed * delta
		_demo_pos.z += _demo_move.y * speed * delta
		_demo_yaw = atan2(_demo_move.x, -_demo_move.y)
	else:
		# Gentle automated walk north toward the city when idle in demo mode
		_demo_pos.z -= 1.2 * delta
		_demo_yaw = 0.0
	update_minimap(_demo_pos, _demo_yaw)
	if minimap != null:
		var nearest := minimap.get_nearest_landmark(Vector2(_demo_pos.x, _demo_pos.z))
		var zname := String(nearest.get("label", "العالم المفتوح"))
		var minutes := int(8 * 60 + 30 + _demo_time * 2.0) % (24 * 60)
		set_zone_and_time(zname, 1, "%02d:%02d" % [minutes / 60, minutes % 60])
	if _demo_audio != null:
		_demo_audio.tick_movement_audio(delta, _demo_pos, false, false, "stone")

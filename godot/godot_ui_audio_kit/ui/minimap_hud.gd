class_name MinimapHUD
extends Control
## Circular Arabic Minimap matching v50g3 MAP20 world coordinates.
## Both Three.js and Godot 4 use right-handed Y-up (-Z = North, +X = East, 1 unit = 1 meter).

signal zoom_changed(view_radius_meters: float)

const DEFAULT_LANDMARKS: Array[Dictionary] = [
	{"id": "city", "label": "المدينة", "xz": Vector2(28.0, -607.0), "color": Color(0.95, 0.78, 0.32, 1.0), "radius": 4.5},
	{"id": "spawn", "label": "البداية", "xz": Vector2(28.0, -347.0), "color": Color(0.55, 0.86, 0.98, 1.0), "radius": 3.5},
	{"id": "market", "label": "السوق", "xz": Vector2(58.0, -632.0), "color": Color(0.98, 0.58, 0.24, 1.0), "radius": 4.0},
	{"id": "palace", "label": "القصر", "xz": Vector2(28.0, -769.0), "color": Color(0.96, 0.36, 0.44, 1.0), "radius": 5.0},
	{"id": "village_hope", "label": "تل الأمل", "xz": Vector2(-706.6, 160.0), "color": Color(0.45, 0.86, 0.52, 1.0), "radius": 4.5},
	{"id": "forest", "label": "الغابة", "xz": Vector2(288.0, -467.0), "color": Color(0.24, 0.72, 0.34, 1.0), "radius": 4.0},
]

const ZOOM_STEPS: Array[float] = [260.0, 520.0, 1100.0]

@export var view_radius_meters: float = 520.0
@export var rotate_with_player: bool = false
@export var label_font: Font

var player_xz: Vector2 = Vector2(28.0, -347.0)
var player_yaw: float = 0.0
var _zoom_index: int = 1
var _custom_markers: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(146.0, 146.0)
	if label_font == null:
		label_font = get_theme_default_font()


func update_player(pos: Vector3, yaw_rad: float) -> void:
	player_xz = Vector2(pos.x, pos.z)
	player_yaw = yaw_rad
	queue_redraw()


func set_zoom(meters_radius: float) -> void:
	view_radius_meters = maxf(60.0, meters_radius)
	zoom_changed.emit(view_radius_meters)
	queue_redraw()


func cycle_zoom() -> void:
	_zoom_index = (_zoom_index + 1) % ZOOM_STEPS.size()
	set_zoom(ZOOM_STEPS[_zoom_index])


func add_marker(id: String, label: String, world_xz: Vector2, color: Color = Color(0.95, 0.90, 0.45, 1.0)) -> void:
	_custom_markers[id] = {"id": id, "label": label, "xz": world_xz, "color": color, "radius": 3.5}
	queue_redraw()


func remove_marker(id: String) -> void:
	_custom_markers.erase(id)
	queue_redraw()


func clear_custom_markers() -> void:
	_custom_markers.clear()
	queue_redraw()


func get_nearest_landmark(world_xz: Vector2 = player_xz) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	for lm in DEFAULT_LANDMARKS:
		var d := world_xz.distance_to(lm["xz"])
		if d < best_d:
			best_d = d
			best = lm.duplicate()
			best["distance_m"] = d
	return best


func world_to_map(world_xz: Vector2) -> Vector2:
	var center := size * 0.5
	var map_r := minf(size.x, size.y) * 0.46
	var rel := world_xz - player_xz
	if rotate_with_player:
		rel = rel.rotated(-player_yaw)
	# +X -> right, -Z -> up (screen -Y matches world -Z directly!)
	var px := (rel / maxf(view_radius_meters, 1.0)) * map_r
	return center + px


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		cycle_zoom()
		accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			cycle_zoom()
			accept_event()


func _draw() -> void:
	var center := size * 0.5
	var map_r := minf(size.x, size.y) * 0.47
	var font := label_font if label_font != null else get_theme_default_font()

	# Base disc & subtle rings
	draw_circle(center, map_r, Color(0.08, 0.07, 0.05, 0.84))
	draw_arc(center, map_r * 0.5, 0.0, TAU, 36, Color(0.83, 0.68, 0.34, 0.16), 1.0, true)
	draw_line(center + Vector2(-map_r + 6.0, 0.0), center + Vector2(map_r - 6.0, 0.0), Color(0.83, 0.68, 0.34, 0.12), 1.0)
	draw_line(center + Vector2(0.0, -map_r + 6.0), center + Vector2(0.0, map_r - 6.0), Color(0.83, 0.68, 0.34, 0.12), 1.0)

	# Landmarks + custom markers
	var all_markers: Array[Dictionary] = []
	all_markers.append_array(DEFAULT_LANDMARKS)
	for k in _custom_markers.keys():
		all_markers.append(_custom_markers[k])

	for lm in all_markers:
		var pt := world_to_map(lm["xz"])
		var off := pt - center
		var clamped := false
		if off.length() > map_r - 7.0:
			off = off.normalized() * (map_r - 7.0)
			pt = center + off
			clamped = true
		var col: Color = lm["color"]
		var dot_r: float = 2.6 if clamped else float(lm.get("radius", 3.5))
		draw_circle(pt, dot_r, Color(col, 0.65 if clamped else 0.96))
		if not clamped and font != null:
			var txt := String(lm["label"])
			draw_string(font, pt + Vector2(-18.0, -6.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 10, Color(0.97, 0.94, 0.85, 0.92))

	# Player heading arrow (yaw=0 faces -Z / North on screen)
	var heading := 0.0 if rotate_with_player else player_yaw
	var fwd := Vector2(sin(heading), -cos(heading))
	var right := Vector2(cos(heading), sin(heading))
	var tri := PackedVector2Array([
		center + fwd * 8.0,
		center - fwd * 5.0 + right * 5.0,
		center - fwd * 2.5,
		center - fwd * 5.0 - right * 5.0,
	])
	draw_colored_polygon(tri, Color(1.0, 0.93, 0.55, 1.0))

	# Outer brass ring + Arabic North glyph
	draw_arc(center, map_r, 0.0, TAU, 56, Color(0.83, 0.68, 0.34, 0.88), 2.5, true)
	if font != null:
		draw_string(font, center + Vector2(-6.0, -map_r + 13.0), "ش", HORIZONTAL_ALIGNMENT_CENTER, 14.0, 11, Color(0.98, 0.82, 0.42, 0.95))

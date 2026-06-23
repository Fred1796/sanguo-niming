class_name CityMap
extends Control

signal city_selected(city_id: String)

const YELLOW_TURBAN_COLOR := Color("#C99A37")
const CONNECTION_COLOR := Color("#536174")
const MAP_BACKGROUND := Color("#111923")

var repository: DataRepository
var run_state: RunState
var city_buttons: Dictionary = {}
var selected_city_id := ""


func _ready() -> void:
	custom_minimum_size = Vector2(720, 410)
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(data_repository: DataRepository, state: RunState) -> void:
	repository = data_repository
	run_state = state
	for child in get_children():
		child.queue_free()
	city_buttons.clear()

	for city in repository.get_all("cities"):
		var city_id := str(city["id"])
		var button := Button.new()
		button.text = str(city["name"])
		button.custom_minimum_size = Vector2(62, 34)
		button.size = Vector2(62, 34)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = _city_tooltip(city)
		button.pressed.connect(_select_city.bind(city_id))
		_apply_city_style(button, city_id)
		add_child(button)
		city_buttons[city_id] = button

	call_deferred("_layout_buttons")
	queue_redraw()


func refresh() -> void:
	if repository == null or run_state == null:
		return
	for city_id in city_buttons:
		_apply_city_style(city_buttons[city_id], city_id)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_buttons()
		queue_redraw()


func _draw() -> void:
	var map_rect := Rect2(Vector2.ZERO, size)
	draw_rect(map_rect, MAP_BACKGROUND, true)
	draw_rect(map_rect.grow(-1.0), Color("#2D3948"), false, 1.0)

	if repository == null:
		return

	var drawn_connections := {}
	for city in repository.get_all("cities"):
		var city_id := str(city["id"])
		var from := _position_for_city(city)
		for connected_id_value in city["connections"]:
			var connected_id := str(connected_id_value)
			var connection_key := [city_id, connected_id]
			connection_key.sort()
			var key := "%s:%s" % connection_key
			if drawn_connections.has(key):
				continue
			drawn_connections[key] = true
			var connected_city := repository.get_item("cities", connected_id)
			var to := _position_for_city(connected_city)
			draw_line(from, to, CONNECTION_COLOR, 2.0, true)

	for city in repository.get_all("cities"):
		var city_id := str(city["id"])
		var center := _position_for_city(city)
		var glow_color := _city_color(city_id)
		draw_circle(center, 23.0 if city_id == selected_city_id else 19.0, Color(glow_color, 0.20))


func _layout_buttons() -> void:
	if repository == null:
		return
	for city in repository.get_all("cities"):
		var city_id := str(city["id"])
		var button: Button = city_buttons.get(city_id)
		if button == null:
			continue
		button.position = _position_for_city(city) - button.size * 0.5


func _position_for_city(city: Dictionary) -> Vector2:
	var normalized: Array = city.get("map_position", [0.5, 0.5])
	var padding := Vector2(44, 30)
	var usable := Vector2(maxf(1.0, size.x - padding.x * 2.0), maxf(1.0, size.y - padding.y * 2.0))
	return padding + Vector2(float(normalized[0]) * usable.x, float(normalized[1]) * usable.y)


func _select_city(city_id: String) -> void:
	selected_city_id = city_id
	queue_redraw()
	city_selected.emit(city_id)


func _apply_city_style(button: Button, city_id: String) -> void:
	var color := _city_color(city_id)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color.darkened(0.28)
	normal.border_color = color
	normal.set_border_width_all(2 if run_state.owned_city_ids.has(city_id) else 1)
	normal.corner_radius_top_left = 5
	normal.corner_radius_top_right = 5
	normal.corner_radius_bottom_left = 5
	normal.corner_radius_bottom_right = 5
	button.add_theme_stylebox_override("normal", normal)

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color.darkened(0.10)
	button.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = color.lightened(0.08)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("#FFF9EC"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_font_size_override("font_size", 15)


func _city_color(city_id: String) -> Color:
	if run_state != null and run_state.owned_city_ids.has(city_id):
		var leader := repository.get_item("leaders", run_state.leader_id)
		return Color(str(leader.get("color", "#5B84C4")))
	return YELLOW_TURBAN_COLOR


func _city_tooltip(city: Dictionary) -> String:
	var neighbor_names := []
	for connected_id_value in city["connections"]:
		var connected := repository.get_item("cities", str(connected_id_value))
		neighbor_names.append(str(connected.get("name", connected_id_value)))
	return "%s · %s\n归属：%s\n相邻：%s" % [
		city["name"],
		city["region"],
		"我方" if run_state.owned_city_ids.has(city["id"]) else "黄巾",
		"、".join(neighbor_names),
	]

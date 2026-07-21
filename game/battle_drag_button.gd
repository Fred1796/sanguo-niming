class_name BattleDragButton
extends Button

signal battle_drop(data: Dictionary, target_id: String)
signal drag_state_changed(active: bool, targets: Array)

enum DropFeedback {
	DEFAULT,
	LEGAL,
	ILLEGAL,
}

var drag_data: Dictionary = {}
var drop_target_id := ""
var drop_enabled := false
var drag_preview_text := ""
var drag_preview_color := Color("#3E5265")
var drop_feedback := DropFeedback.DEFAULT
var _drag_active := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _drag_active:
		_drag_active = false
		drag_state_changed.emit(false, [])


func _get_drag_data(_at_position: Vector2) -> Variant:
	if disabled or drag_data.is_empty():
		return null
	var targets: Array = drag_data.get("targets", [])
	if targets.is_empty():
		return null
	_drag_active = true
	drag_state_changed.emit(true, targets.duplicate())
	set_drag_preview(_make_drag_preview())
	return drag_data.duplicate(true)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not drop_enabled or drop_target_id.is_empty() or not data is Dictionary:
		return false
	var targets: Array = data.get("targets", [])
	return targets.has(drop_target_id)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not data is Dictionary:
		return
	battle_drop.emit(data, drop_target_id)


func set_drop_feedback(state: int) -> void:
	drop_feedback = clampi(state, DropFeedback.DEFAULT, DropFeedback.ILLEGAL)
	match drop_feedback:
		DropFeedback.LEGAL:
			self_modulate = Color("#F1C66F")
		DropFeedback.ILLEGAL:
			self_modulate = Color(0.42, 0.42, 0.42, 0.72)
		_:
			self_modulate = Color.WHITE


func _make_drag_preview() -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = drag_preview_color.darkened(0.08)
	style.border_color = drag_preview_color.lightened(0.25)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 12
	style.content_margin_top = 9
	style.content_margin_right = 12
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var label := Label.new()
	label.text = drag_preview_text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("#F1EBDD"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(190, 62)
	box.add_child(label)

	var hint := Label.new()
	hint.text = "拖到合法目标释放"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#D9CBAA"))
	box.add_child(hint)
	return panel

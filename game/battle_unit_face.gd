class_name BattleUnitFace
extends Control

const UISkinScript := preload("res://game/ui_skin.gd")

const ATTACK_DEFAULT := Color("#E2BC72")
const ATTACK_BUFFED := Color("#5B8B72")
const ATTACK_REDUCED := Color("#C95C50")
const HEALTH_NORMAL := Color("#F1E9D9")
const HEALTH_DAMAGED := Color("#D65B50")


func configure(
	unit: Dictionary,
	source: Dictionary,
	art_texture: Texture2D,
	zone: String,
	index: int,
	accent: Color
) -> void:
	name = "BattleUnitFace_%s_%d" % [zone, index]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

	var lacquer := ColorRect.new()
	lacquer.set_anchors_preset(Control.PRESET_FULL_RECT)
	lacquer.color = Color("#07090B")
	lacquer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lacquer)

	if art_texture != null:
		var backdrop := TextureRect.new()
		backdrop.name = "BattleUnitArtBackdrop_%s_%d" % [zone, index]
		backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		backdrop.offset_left = 2
		backdrop.offset_top = 2
		backdrop.offset_right = -2
		backdrop.offset_bottom = -2
		backdrop.texture = art_texture
		backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		backdrop.modulate = Color(0.72, 0.72, 0.72, 0.52)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)

	var art_frame := PanelContainer.new()
	art_frame.name = "BattleUnitArtFrame_%s_%d" % [zone, index]
	art_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	art_frame.offset_left = 2
	art_frame.offset_top = 2
	art_frame.offset_right = -2
	art_frame.offset_bottom = -2
	art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		Color(0.02, 0.025, 0.03, 0.10),
		accent.lightened(0.16),
		2,
		Vector2.ZERO,
		2
	))
	add_child(art_frame)
	if art_texture != null:
		var art := TextureRect.new()
		art.name = "BattleUnitArt_%s_%d" % [zone, index]
		art.texture = art_texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_frame.add_child(art)

	var top_band := PanelContainer.new()
	top_band.name = "UnitNamePlate_%s_%d" % [zone, index]
	top_band.offset_left = 5
	top_band.offset_top = 4
	top_band.offset_right = 112
	top_band.offset_bottom = 25
	top_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_band.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		Color(0.025, 0.03, 0.035, 0.91),
		Color(accent, 0.72),
		1,
		Vector2(4, 1),
		1
	))
	add_child(top_band)
	var title := Label.new()
	title.name = "UnitName_%s_%d" % [zone, index]
	title.text = str(unit.get("name", "单位"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", UISkinScript.TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_band.add_child(title)

	var state := Label.new()
	state.name = "UnitState_%s_%d" % [zone, index]
	state.anchor_left = 1.0
	state.anchor_right = 1.0
	state.offset_left = -66
	state.offset_top = 4
	state.offset_right = -5
	state.offset_bottom = 22
	state.text = _state_text(unit)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state.add_theme_font_size_override("font_size", 10)
	state.add_theme_color_override("font_color", _state_color(unit))
	state.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	state.add_theme_constant_override("shadow_offset_x", 1)
	state.add_theme_constant_override("shadow_offset_y", 1)
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(state)

	var attack := int(unit.get("attack", 0))
	var base_attack := int(source.get("attack", attack))
	var attack_color := ATTACK_DEFAULT
	if attack > base_attack:
		attack_color = ATTACK_BUFFED
	elif attack < base_attack:
		attack_color = ATTACK_REDUCED
	add_child(_make_stat_seal(
		"UnitAttack_%s_%d" % [zone, index],
		"attack",
		attack,
		attack_color,
		true
	))

	var health := int(unit.get("health", 0))
	var max_health := int(unit.get("max_health", health))
	add_child(_make_stat_seal(
		"UnitHealth_%s_%d" % [zone, index],
		"health",
		health,
		HEALTH_DAMAGED if health < max_health else HEALTH_NORMAL,
		false
	))


func _make_stat_seal(
	label_name: String,
	icon_name: String,
	value: int,
	color: Color,
	left_side: bool
) -> PanelContainer:
	var seal := PanelContainer.new()
	seal.name = "%sSeal" % label_name
	seal.anchor_top = 1.0
	seal.anchor_bottom = 1.0
	seal.offset_top = -31
	seal.offset_bottom = -4
	if left_side:
		seal.offset_left = 5
		seal.offset_right = 51
	else:
		seal.anchor_left = 1.0
		seal.anchor_right = 1.0
		seal.offset_left = -51
		seal.offset_right = -5
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		Color("#111519"),
		color,
		2,
		Vector2(4, 2),
		12
	))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(13, 13)
	icon.texture = UISkinScript.icon_texture(icon_name)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.name = label_name
	label.text = str(value)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return seal


func _state_text(unit: Dictionary) -> String:
	if bool(unit.get("stunned", false)):
		return "震慑"
	if bool(unit.get("sleeping", false)):
		return "沉睡"
	var attacks := int(unit.get("attacks_remaining", 0))
	if attacks > 1:
		return "可攻×%d" % attacks
	if attacks == 1:
		return "可攻"
	return "待命"


func _state_color(unit: Dictionary) -> Color:
	if bool(unit.get("stunned", false)):
		return UISkinScript.DANGER
	if bool(unit.get("sleeping", false)):
		return UISkinScript.MUTED
	if int(unit.get("attacks_remaining", 0)) > 0:
		return UISkinScript.JADE.lightened(0.22)
	return UISkinScript.MUTED.darkened(0.12)

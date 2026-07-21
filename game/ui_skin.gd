class_name UISkin
extends RefCounted

const BLACK_LACQUER := Color("#090B0D")
const INK := Color("#111519")
const IRON := Color("#1A1F24")
const IRON_RAISED := Color("#252B31")
const BRONZE_DARK := Color("#6F542B")
const BRONZE := Color("#B98A43")
const BRONZE_BRIGHT := Color("#E2BC72")
const SILK := Color("#171A1D")
const PARCHMENT := Color("#E5D9C2")
const TEXT := Color("#F1E9D9")
const MUTED := Color("#AAA394")
const WEI := Color("#467EA8")
const SHU := Color("#B95048")
const JADE := Color("#5B8B72")
const DANGER := Color("#C95C50")
const VOID := Color("#06080A")
const SILK_DARK := Color("#121416")
const EMBER := Color("#B64236")
const STORM := Color("#346D9B")

const ICON_PATHS := {
	"morale": "res://assets/ui/icons/morale.svg",
	"defense": "res://assets/ui/icons/defense.svg",
	"orders": "res://assets/ui/icons/orders.svg",
	"stored": "res://assets/ui/icons/stored.svg",
	"momentum": "res://assets/ui/icons/momentum.svg",
	"deck": "res://assets/ui/icons/deck.svg",
	"fallen": "res://assets/ui/icons/fallen.svg",
	"attack": "res://assets/ui/icons/attack.svg",
	"health": "res://assets/ui/icons/health.svg",
	"copper": "res://assets/ui/icons/copper.svg",
	"threat": "res://assets/ui/icons/threat.svg",
	"gaze": "res://assets/ui/icons/gaze.svg",
	"city": "res://assets/ui/icons/city.svg",
}
const COMMAND_PLAQUE_PATH := "res://assets/ui/frames/command-plaque.svg"
const COMMAND_SLIP_PATH := "res://assets/ui/frames/command-slip.svg"
const BATTLE_SLOT_PATH := "res://assets/ui/frames/battle-slot.svg"
const CITY_SEAL_PATH := "res://assets/ui/frames/city-seal.svg"
const CHOICE_FRAME_PATH := "res://assets/ui/frames/choice-scroll-frame.svg"

static var _heading_font: SystemFont
static var _body_font: SystemFont


static func heading_font() -> SystemFont:
	if _heading_font == null:
		_heading_font = SystemFont.new()
		_heading_font.font_names = PackedStringArray(["Songti SC", "STSong", "Hiragino Mincho ProN", "serif"])
		_heading_font.font_weight = 600
	return _heading_font


static func body_font() -> SystemFont:
	if _body_font == null:
		_body_font = SystemFont.new()
		_body_font.font_names = PackedStringArray(["STHeiti", "Hiragino Sans GB", "PingFang SC", "sans-serif"])
	return _body_font


static func panel_style(
	background: Color,
	border: Color = BRONZE_DARK,
	border_width: int = 1,
	margins: Vector2 = Vector2(12, 10),
	radius: int = 3
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margins.x
	style.content_margin_right = margins.x
	style.content_margin_top = margins.y
	style.content_margin_bottom = margins.y
	style.shadow_color = Color(0, 0, 0, 0.36)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)
	return style


static func band_style(
	background: Color,
	accent: Color,
	accent_width: int = 2,
	margins: Vector2 = Vector2(12, 8)
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = accent
	style.border_width_top = 1
	style.border_width_bottom = accent_width
	style.content_margin_left = margins.x
	style.content_margin_right = margins.x
	style.content_margin_top = margins.y
	style.content_margin_bottom = margins.y
	style.shadow_color = Color(0, 0, 0, 0.48)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	return style


static func rail_style(
	background: Color,
	accent: Color,
	rail_width: int = 3,
	margins: Vector2 = Vector2(12, 10)
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = accent
	style.border_width_left = rail_width
	style.border_width_bottom = 1
	style.content_margin_left = margins.x
	style.content_margin_right = margins.x
	style.content_margin_top = margins.y
	style.content_margin_bottom = margins.y
	style.shadow_color = Color(0, 0, 0, 0.44)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	return style


static func apply_battle_slot(button: Button, accent: Color, occupied: bool) -> void:
	var normal := _texture_style(BATTLE_SLOT_PATH, Vector2(18, 16), Vector2(10, 5))
	normal.modulate_color = Color(accent.lightened(0.22), 0.92 if occupied else 0.48)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxTexture
	hover.modulate_color = Color(accent.lightened(0.38), 0.98)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxTexture
	pressed.modulate_color = Color(accent.darkened(0.12), 0.88)
	pressed.content_margin_top = 7
	pressed.content_margin_bottom = 3
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.42, 0.42, 0.40, 0.54)
	button.add_theme_stylebox_override("disabled", disabled)


static func apply_button(button: Button, accent: Color, primary: bool = false) -> void:
	button.add_theme_font_override("font", body_font())
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color("#FFF5D7"))
	button.add_theme_color_override("font_pressed_color", TEXT.darkened(0.08))
	button.add_theme_color_override("font_disabled_color", Color("#777168"))
	button.add_theme_color_override("font_focus_color", Color("#FFF2C8"))
	var texture_path := COMMAND_PLAQUE_PATH if primary else COMMAND_SLIP_PATH
	var texture_margin := Vector2(22, 18) if primary else Vector2(14, 14)
	var normal := _texture_style(texture_path, texture_margin, Vector2(16, 9))
	normal.modulate_color = _material_tint(accent, 0.18 if primary else 0.26, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxTexture
	hover.modulate_color = _material_tint(accent, 0.34 if primary else 0.26, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxTexture
	pressed.modulate_color = _material_tint(accent.darkened(0.22), 0.16, 1.0)
	pressed.content_margin_top = 11
	pressed.content_margin_bottom = 7
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.48, 0.46, 0.42, 0.72)
	button.add_theme_stylebox_override("disabled", disabled)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color(BRONZE_BRIGHT, 0.9)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(2)
	focus.expand_margin_left = 2
	focus.expand_margin_top = 2
	focus.expand_margin_right = 2
	focus.expand_margin_bottom = 2
	button.add_theme_stylebox_override("focus", focus)


static func apply_city_marker(button: Button, accent: Color, selected: bool) -> void:
	button.add_theme_font_override("font", body_font())
	button.add_theme_color_override("font_color", Color("#FFF9EC"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("#F3EBD9"))
	var normal := _texture_style(CITY_SEAL_PATH, Vector2(16, 14), Vector2(7, 4))
	normal.modulate_color = accent.lightened(0.24 if selected else 0.04)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxTexture
	hover.modulate_color = accent.lightened(0.32)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxTexture
	pressed.modulate_color = accent.darkened(0.12)
	pressed.content_margin_top = 6
	pressed.content_margin_bottom = 2
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.42, 0.42, 0.40, 0.60)
	button.add_theme_stylebox_override("disabled", disabled)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color(accent.lightened(0.38), 0.95)
	focus.set_border_width_all(2)
	focus.expand_margin_left = 3
	focus.expand_margin_top = 3
	focus.expand_margin_right = 3
	focus.expand_margin_bottom = 3
	button.add_theme_stylebox_override("focus", focus)


static func choice_panel_style(
	accent: Color,
	margins: Vector2 = Vector2(16, 13)
) -> StyleBoxTexture:
	var style := _texture_style(CHOICE_FRAME_PATH, Vector2(34, 34), margins)
	style.modulate_color = _material_tint(accent, 0.07, 0.98)
	return style


static func _texture_style(
	path: String,
	texture_margins: Vector2,
	content_margins: Vector2
) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(path) as Texture2D
	style.texture_margin_left = texture_margins.x
	style.texture_margin_right = texture_margins.x
	style.texture_margin_top = texture_margins.y
	style.texture_margin_bottom = texture_margins.y
	style.content_margin_left = content_margins.x
	style.content_margin_right = content_margins.x
	style.content_margin_top = content_margins.y
	style.content_margin_bottom = content_margins.y
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return style


static func _material_tint(accent: Color, strength: float, alpha: float) -> Color:
	var base := Color("#F0DDBA")
	return Color(
		lerpf(base.r, accent.r, strength),
		lerpf(base.g, accent.g, strength),
		lerpf(base.b, accent.b, strength),
		alpha
	)


static func icon_texture(icon_name: String) -> Texture2D:
	var path := str(ICON_PATHS.get(icon_name, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

extends SceneTree

const UISkinScript := preload("res://game/ui_skin.gd")

var failed := false


func _init() -> void:
	var button := Button.new()
	UISkinScript.apply_button(button, UISkinScript.BRONZE, true)
	_expect(button.get_theme_stylebox("normal") is StyleBoxTexture, "普通按钮状态没有使用军令牌纹理。")
	_expect(button.get_theme_stylebox("hover") is StyleBoxTexture, "悬停按钮状态没有使用军令牌纹理。")
	_expect(button.get_theme_stylebox("pressed") is StyleBoxTexture, "按下按钮状态没有使用军令牌纹理。")
	_expect(button.get_theme_stylebox("disabled") is StyleBoxTexture, "禁用按钮状态没有使用军令牌纹理。")
	_expect(button.get_theme_stylebox("focus") != null, "按钮缺少清晰的键盘焦点状态。")
	var secondary_button := Button.new()
	UISkinScript.apply_button(secondary_button, UISkinScript.STORM, false)
	var primary_texture := (button.get_theme_stylebox("normal") as StyleBoxTexture).texture
	var secondary_texture := (secondary_button.get_theme_stylebox("normal") as StyleBoxTexture).texture
	_expect(primary_texture != secondary_texture, "主操作与普通操作仍然使用同一块军令牌材质。")
	var battle_slot := Button.new()
	UISkinScript.apply_battle_slot(battle_slot, UISkinScript.EMBER, false)
	var battle_texture := (battle_slot.get_theme_stylebox("normal") as StyleBoxTexture).texture
	_expect(battle_texture != primary_texture and battle_texture != secondary_texture, "战场槽位没有独立于操作按钮的材质。")
	var skin = UISkinScript.new()
	var choice = null
	_expect(skin.has_method("choice_panel_style"), "UISkin 缺少三选一候选框样式工厂。")
	if skin.has_method("choice_panel_style"):
		choice = skin.call("choice_panel_style", UISkinScript.STORM)
	_expect(choice is StyleBoxTexture, "三选一候选框没有使用漆木匣纹理。")
	if choice is StyleBoxTexture:
		_expect(choice.texture != null, "三选一候选框纹理没有加载。")
		_expect(choice.content_margin_left >= 16.0, "三选一候选框左侧留白不足。")
		_expect(choice.content_margin_top >= 13.0, "三选一候选框顶部留白不足。")
	button.queue_free()
	secondary_button.queue_free()
	battle_slot.queue_free()
	if failed:
		quit(1)
		return
	print("INTERACTION_SKIN_TEST_OK antique_button choice_frame=ok")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)

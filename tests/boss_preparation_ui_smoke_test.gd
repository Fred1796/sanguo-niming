extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://boss_preparation_ui_smoke_test_save.json"

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main_scene: PackedScene = load("res://game/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var test_save = SaveServiceScript.new(TEST_SAVE_PATH)
	test_save.delete_save()
	main.save_service = test_save
	main._start_new_run("cao_cao")
	await process_frame
	main.run_state.choice_count = 9
	main.run_state.morale = 20
	main.run_state.current_node_offer = [_rest_node()]
	main.run_state.pending_node = _rest_node()
	main.run_state.complete_rest("recover")
	test_save.save_state(main.run_state)
	main.show_map_screen()
	await process_frame

	_expect(_find_label_containing(main, "决战将至") != null, "第十次选择后没有进入Boss准备页。")
	_expect(_find_button(main, "休整军伍") != null, "Boss准备页缺少免费修整。")
	_expect(_find_button(main, "进入军市") != null, "Boss准备页缺少战前商店。")
	_expect(_find_button_containing(main, "挑战") != null, "Boss准备页缺少挑战入口。")
	var preparation_portrait := _find_texture_rect(main, "BossPortrait_bo_cai")
	_expect(preparation_portrait != null and preparation_portrait.texture != null, "Boss准备页没有显示波才立绘。")
	if preparation_portrait != null:
		_expect(preparation_portrait.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "Boss准备页裁切了首领立绘。")
	_expect(_visible_buttons_fit_viewport(main), "Boss准备页存在越界按钮。")

	var morale_before: int = main.run_state.morale
	main._use_boss_preparation_rest()
	await process_frame
	_expect(main.run_state.morale == morale_before + 20, "UI免费修整没有恢复20军心。")
	var completed_button := _find_button(main, "已完成")
	_expect(completed_button != null and completed_button.disabled, "免费修整没有显示已使用状态。")

	main._start_boss_preparation_shop()
	await process_frame
	_expect(str(main.run_state.pending_shop.get("source", "")) == "boss_preparation", "UI没有进入Boss准备商店。")
	_expect(_find_button(main, "返回战前准备") != null, "Boss商店缺少返回准备按钮。")
	_expect(_visible_buttons_fit_viewport(main), "Boss准备商店存在越界按钮。")
	var preserved_shop: Dictionary = main.run_state.pending_shop.duplicate(true)

	main.show_title_screen()
	main._continue_saved_run()
	await process_frame
	_expect(main.run_state.pending_shop == preserved_shop, "继续游戏后Boss准备商店被重抽。")
	main._leave_shop()
	await process_frame
	_expect(main.run_state.pending_shop.is_empty(), "离开Boss准备商店后状态没有清空。")
	var used_shop_button := _find_button(main, "已离店")
	_expect(used_shop_button != null and used_shop_button.disabled, "准备商店没有显示已使用状态。")
	_expect(main.run_state.choice_count == 10, "Boss准备流程错误增加了选择次数。")

	main.show_boss_briefing_screen()
	await process_frame
	_expect(_find_label(main, "大渠帅·波才") != null, "Boss战报没有显示波才。")
	_expect(_find_label_containing(main, "城防 64") != null, "Boss战报没有显示城防。")
	_expect(_find_button(main, "挑战Boss") != null, "Boss战报没有显示挑战入口。")
	_expect(_find_texture_rect(main, "BossPortrait_bo_cai") != null, "Boss战报没有显示波才立绘。")
	_expect(_visible_buttons_fit_viewport(main), "Boss战报页存在越界按钮。")
	main._start_boss_battle()
	await process_frame
	_expect(main.battle != null and main.battle.is_boss_battle(), "Boss挑战入口没有进入Boss战。")
	_expect(main.battle.enemy_defense == 64, "Boss战没有使用波才城防。")
	_expect(str(main.battle.boss_id) == "bo_cai", "Boss战没有记录Boss id。")
	_expect(_find_label_containing(main, "战斗情报") != null, "Boss战没有显示战斗情报面板。")
	_expect(_find_label_containing(main, "Boss · 大渠帅·波才") != null, "Boss战情报没有显示波才。")
	_expect(_find_label_containing(main, "军潮") != null, "Boss战情报没有显示核心机制。")
	_expect(_find_label_containing(main, "黄天战鼓") != null, "Boss战情报没有显示阵法。")
	_expect(_find_label_containing(main, "符火击") != null, "Boss战情报没有显示妖术。")
	_expect(_find_texture_rect(main, "BattleBossPortrait_bo_cai") != null, "Boss战指令条没有显示波才头像。")

	var restored = test_save.load_state(main.repository)
	_expect(restored != null, "Boss准备存档无法读取。")
	_expect(bool(restored.boss_preparation.get("heal_used", false)), "存档没有保存免费修整状态。")
	_expect(bool(restored.boss_preparation.get("shop_used", false)), "存档没有保存商店使用状态。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("BOSS_PREPARATION_UI_SMOKE_TEST_OK viewport=1280x720 rest shop resume briefing battle=ok")
	quit(0)


func _rest_node() -> Dictionary:
	return {
		"offer_id": "boss-preparation-ui-rest",
		"slot": "management",
		"slot_name": "经营",
		"node_id": "rest",
		"type": "rest",
		"quality": "common",
		"title": "修整",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "",
	}


func _find_texture_rect(root_node: Node, node_name: String) -> TextureRect:
	for node in _all_descendants(root_node):
		if node is TextureRect and node.name == node_name:
			return node as TextureRect
	return null


func _find_button(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			return node
	return null


func _find_button_containing(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and str((node as Button).text).contains(text):
			return node
	return null


func _find_label(root_node: Node, text: String) -> Label:
	for node in _all_descendants(root_node):
		if node is Label and (node as Label).text == text:
			return node
	return null


func _find_label_containing(root_node: Node, text: String) -> Label:
	for node in _all_descendants(root_node):
		if node is Label and str((node as Label).text).contains(text):
			return node
	return null


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if button.is_visible_in_tree() and not viewport_rect.encloses(Rect2(button.global_position, button.size)):
			print("BOSS_PREPARATION_UI_OUT_OF_BOUNDS text=%s rect=%s" % [
				button.text,
				Rect2(button.global_position, button.size),
			])
			return false
	return true


func _all_descendants(root_node: Node) -> Array:
	var result := []
	var pending: Array = root_node.get_children()
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		result.append(node)
		pending.append_array(node.get_children())
	return result


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)

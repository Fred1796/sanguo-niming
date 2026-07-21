extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://rest_ui_smoke_test_save.json"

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

	main.run_state.morale = 20
	main.run_state.current_node_offer = [_rest_node("rare")]
	main.run_state.pending_node = _rest_node("rare")
	main.show_node_entry_screen()
	await process_frame
	var enter_button := _find_button(main, "开始修整")
	_expect(enter_button != null and not enter_button.disabled, "稀有修整入口没有开放。")
	main.show_rest_screen()
	await process_frame
	_expect(_find_control(main, "RestChoiceMark_recover") != null, "休养生息缺少方案标记。")
	_expect(_find_control(main, "RestChoiceMark_prepare") != null, "整军备战缺少方案标记。")
	_expect(_find_button(main, "选择休养生息") != null, "修整页缺少休养生息。")
	_expect(_find_button(main, "选择整军备战") != null, "修整页缺少整军备战。")
	_expect(_visible_buttons_fit_viewport(main), "修整页存在越界按钮。")
	main._complete_rest("prepare")
	await process_frame
	_expect(main.run_state.choice_count == 1, "修整没有增加选择次数。")
	_expect(main.run_state.pending_card_reward_ids.size() == 3, "稀有整军没有生成卡牌三选一。")
	_expect(_count_buttons(main, "收入牌组") == 3, "稀有整军没有进入卡牌奖励页。")

	main.run_state.skip_card_reward()
	main.run_state.current_node_offer = [_rest_node("legendary")]
	main.run_state.pending_node = _rest_node("legendary")
	main._complete_rest("recover")
	await process_frame
	_expect(main.run_state.pending_equipment_reward_ids.size() == 3, "传奇修整没有生成装备三选一。")
	_expect(_count_buttons(main, "获得装备") == 3, "传奇修整没有进入装备奖励页。")
	var equipment_id := str(main.run_state.pending_equipment_reward_ids[0])
	main._claim_equipment_reward(equipment_id)
	await process_frame
	_expect(main.run_state.owned_equipment_ids.has(equipment_id), "装备领取后没有进入收藏。")
	main.show_equipment_screen()
	await process_frame
	_expect(_find_label_containing(main, main.repository.get_item("equipment", equipment_id)["name"]), "装备页没有显示已获装备。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("REST_UI_SMOKE_TEST_OK viewport=1280x720 rest card equipment inventory=ok")
	quit(0)


func _rest_node(quality: String) -> Dictionary:
	return {
		"offer_id": "rest-ui-%s" % quality,
		"slot": "management",
		"slot_name": "经营",
		"node_id": "rest",
		"type": "rest",
		"quality": quality,
		"title": "修整",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "",
	}


func _find_button(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			return node
	return null


func _find_control(root_node: Node, node_name: String) -> Control:
	for node in _all_descendants(root_node):
		if node is Control and node.name == node_name:
			return node as Control
	return null


func _count_buttons(root_node: Node, text: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			count += 1
	return count


func _find_label_containing(root_node: Node, text: String) -> bool:
	for node in _all_descendants(root_node):
		if node is Label and str((node as Label).text).contains(text):
			return true
	return false


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if button.is_visible_in_tree() and not viewport_rect.encloses(Rect2(button.global_position, button.size)):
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

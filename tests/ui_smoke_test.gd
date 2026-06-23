extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const CityMapScript := preload("res://game/city_map.gd")
const TEST_SAVE_PATH := "user://ui_smoke_test_save.json"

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

	_expect(main.repository.errors.is_empty(), "标题页启动时存在数据错误。")
	main.show_leader_select()
	await process_frame
	_expect(_visible_buttons_fit_viewport(main), "领袖选择页存在越界按钮。")

	main._start_new_run("cao_cao")
	await process_frame
	await process_frame
	_expect(main.run_state != null, "曹操新局没有创建 RunState。")
	_expect(main.run_state.deck_card_ids.size() == 12, "曹操新局牌组不是十二张。")
	_expect(test_save.has_save(), "曹操新局没有写入自动存档。")

	var city_maps := _find_city_maps(main)
	_expect(city_maps.size() == 1, "地图页没有且仅有一个 CityMap。")
	if city_maps.size() == 1:
		_expect(_city_buttons_fit(city_maps[0]), "存在越出地图边界的城市按钮。")
		_expect(_city_buttons_do_not_overlap(city_maps[0]), "存在互相遮挡的城市按钮。")
	_expect(_visible_buttons_fit_viewport(main), "地图页存在越界按钮。")

	main._open_or_generate_node_offer()
	await process_frame
	await process_frame
	_expect(main.run_state.current_node_offer.size() == 3, "继续逐鹿没有生成三个节点。")
	_expect(_visible_buttons_fit_viewport(main), "三选一页面存在越界按钮。")
	var preserved_offer = main.run_state.current_node_offer.duplicate(true)

	main.show_deck_screen()
	await process_frame
	_expect(main.run_state.deck_card_ids.size() == 12, "查看牌组改变了牌组内容。")

	main.show_map_screen()
	await process_frame
	main._open_or_generate_node_offer()
	await process_frame
	_expect(main.run_state.current_node_offer == preserved_offer, "返回地图后重新抽取了节点。")

	var first_offer_id := str(main.run_state.current_node_offer[0]["offer_id"])
	main.show_node_preview(first_offer_id)
	await process_frame
	main._confirm_node_selection(first_offer_id)
	await process_frame
	_expect(not main.run_state.pending_node.is_empty(), "确认节点后没有写入 pending_node。")
	_expect(_visible_buttons_fit_viewport(main), "节点准备页存在越界按钮。")
	main._cancel_pending_node()
	await process_frame
	_expect(main.run_state.pending_node.is_empty(), "返回三选一后没有清除 pending_node。")
	_expect(main.run_state.current_node_offer == preserved_offer, "取消确认后刷新了三选一。")

	main.show_map_screen()
	await process_frame
	main._return_to_title_from_run()
	await process_frame
	_expect(main.run_state == null, "返回标题后仍保留运行态对象。")
	_expect(test_save.has_save(), "返回标题后自动存档丢失。")

	main._continue_saved_run()
	await process_frame
	_expect(main.run_state != null, "标题页继续游戏没有恢复 RunState。")
	_expect(main.run_state.leader_id == "cao_cao", "继续游戏恢复了错误的领袖。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("UI_SMOKE_TEST_OK title leader_select map deck autosave layout=ok")
	quit(0)


func _find_city_maps(root_node: Node) -> Array:
	var result := []
	for node in _all_descendants(root_node):
		if node is CityMapScript:
			result.append(node)
	return result


func _city_buttons_fit(city_map: Control) -> bool:
	var bounds := Rect2(Vector2.ZERO, city_map.size)
	for button_value in city_map.city_buttons.values():
		var button: Button = button_value
		if not bounds.encloses(Rect2(button.position, button.size)):
			return false
	return true


func _city_buttons_do_not_overlap(city_map: Control) -> bool:
	var buttons: Array = city_map.city_buttons.values()
	for left_index in range(buttons.size()):
		var left: Button = buttons[left_index]
		var left_rect := Rect2(left.position, left.size).grow(-2.0)
		for right_index in range(left_index + 1, buttons.size()):
			var right: Button = buttons[right_index]
			var right_rect := Rect2(right.position, right.size).grow(-2.0)
			if left_rect.intersects(right_rect):
				return false
	return true


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if not button.is_visible_in_tree():
			continue
		var rect := Rect2(button.global_position, button.size)
		if not viewport_rect.encloses(rect):
			print("UI_OUT_OF_BOUNDS text=%s rect=%s viewport=%s" % [button.text, rect, viewport_rect])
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

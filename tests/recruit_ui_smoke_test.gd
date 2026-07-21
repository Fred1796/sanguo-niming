extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://recruit_ui_smoke_test_save.json"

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

	main.run_state.current_node_offer = [_recruit_node()]
	main.run_state.pending_node = _recruit_node()
	main.show_node_entry_screen()
	await process_frame
	var enter_button := _find_button(main, "开始招募")
	_expect(enter_button != null and not enter_button.disabled, "传奇招募入口没有开放。")
	main._start_recruit()
	await process_frame
	_expect(main.run_state.pending_recruit_options.size() == 3, "招募没有生成3名候选。")
	_expect(_count_buttons(main, "收归将魂") == 3, "传奇招募页没有显示3名将魂。")
	_expect(_count_controls_starting(main, "CardArt_") == 3, "三名招募候选没有各自显示将魂卡图。")
	_expect(_find_button(main, "放弃招募") != null, "招募页缺少放弃按钮。")
	_expect(_visible_buttons_fit_viewport(main), "招募页存在越界按钮。")

	var preserved_options: Array = main.run_state.pending_recruit_options.duplicate(true)
	main.show_title_screen()
	main._continue_saved_run()
	await process_frame
	_expect(main.run_state.pending_recruit_options == preserved_options, "继续游戏后招募候选被重抽。")
	_expect(_count_buttons(main, "收归将魂") == 3, "继续游戏没有返回待领取招募页。")

	var soul_id := str(main.run_state.pending_recruit_options[0]["id"])
	main._claim_recruit_option("soul", soul_id)
	await process_frame
	_expect(main.run_state.owned_soul_ids.has(soul_id), "领取的将魂没有进入收藏。")
	_expect(_find_button(main, "编入出战") != null, "将魂收藏页缺少编入按钮。")
	_expect(_count_controls_starting(main, "CardArt_") >= 1, "将魂收藏页没有显示对应将魂卡图。")
	main._assign_soul_first_empty(soul_id)
	await process_frame
	_expect(main.run_state.soul_loadout.has(soul_id), "将魂没有进入五槽编成。")
	_expect(_find_button(main, "已编入槽1") != null, "将魂收藏页没有显示编成状态。")
	_expect(_visible_buttons_fit_viewport(main), "将魂编成页存在越界按钮。")

	var restored = test_save.load_state(main.repository)
	_expect(restored != null, "将魂编成后的存档无法读取。")
	if restored != null:
		_expect(restored.owned_soul_ids.has(soul_id), "存档没有保存将魂收藏。")
		_expect(restored.soul_loadout.has(soul_id), "存档没有保存将魂编成。")

	main.run_state.owned_soul_ids = ["xiahou_dun"]
	main.run_state.soul_loadout = ["xiahou_dun", "", "", "", ""]
	_expect(test_save.save_state(main.run_state), "觉醒测试状态没有写入存档。")
	main.show_soul_screen()
	await process_frame
	_expect(_find_button(main, "神觉醒") != null, "夏侯惇收藏行缺少神觉醒按钮。")
	_expect(_find_button(main, "鬼觉醒") != null, "夏侯惇收藏行缺少鬼觉醒按钮。")
	main._request_soul_awakening("xiahou_dun", "god")
	main._confirm_soul_awakening()
	await process_frame
	_expect(main.run_state.owned_soul_ids.has("xiahou_dun"), "未完成任务时不应通过UI觉醒夏侯惇。")
	main.message_dialog.hide()
	main.run_state.record_xiahou_dun_damage_taken(12)
	main._request_soul_awakening("xiahou_dun", "god")
	main._confirm_soul_awakening()
	await process_frame
	_expect(main.run_state.owned_soul_ids.has("xiahou_dun_god"), "UI确认后没有获得神夏侯惇。")
	_expect(not main.run_state.owned_soul_ids.has("xiahou_dun"), "UI确认后原版夏侯惇没有被替换。")
	_expect(str(main.run_state.soul_loadout[3]) == "xiahou_dun_god", "UI确认后神夏侯惇没有进入觉醒槽。")
	restored = test_save.load_state(main.repository)
	_expect(restored != null and restored.owned_soul_ids.has("xiahou_dun_god"), "存档没有保存将魂觉醒。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("RECRUIT_UI_SMOKE_TEST_OK viewport=1280x720 recruit resume soul_loadout awakening=ok")
	quit(0)


func _recruit_node() -> Dictionary:
	return {
		"offer_id": "recruit-ui",
		"slot": "opportunity",
		"slot_name": "机遇",
		"node_id": "recruit",
		"type": "recruit",
		"quality": "legendary",
		"title": "访贤募勇",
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


func _count_buttons(root_node: Node, text: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			count += 1
	return count


func _count_controls_starting(root_node: Node, prefix: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Control and str(node.name).begins_with(prefix):
			count += 1
	return count


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if button.is_visible_in_tree() and not viewport_rect.encloses(Rect2(button.global_position, button.size)):
			print("RECRUIT_UI_OUT_OF_BOUNDS text=%s rect=%s" % [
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

extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://encounter_ui_smoke_test_save.json"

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

	main.run_state.current_node_offer = [_encounter_node("common")]
	main.run_state.pending_node = _encounter_node("common")
	main.show_node_entry_screen()
	await process_frame
	var enter_button := _find_button(main, "进入奇遇")
	_expect(enter_button != null and not enter_button.disabled, "奇遇入口没有开放。")
	main._start_encounter()
	await process_frame
	_expect(_find_control(main, "EncounterNarrativeHeader") != null, "奇遇页缺少叙事标题舞台。")
	_expect(_count_controls_starting(main, "EncounterOptionMark_") == 3, "奇遇三个选项缺少可辨识命运标记。")
	_expect(_count_controls_starting(main, "ChoiceFrame_Encounter_") == 3, "奇遇三选一没有使用统一古朴候选框。")
	_expect(
		str(main.run_state.pending_encounter.get("event_id", "")) == "refugees_join",
		"普通奇遇没有抽到对应品质样板。"
	)
	_expect(_find_label(main, "流民归附") != null, "奇遇页没有显示事件标题。")
	_expect(_count_buttons(main, "选择") == 3, "奇遇页没有三个可选项。")
	_expect(_visible_buttons_fit_viewport(main), "普通奇遇页存在越界按钮。")

	var preserved: Dictionary = main.run_state.pending_encounter.duplicate(true)
	main.show_title_screen()
	main._continue_saved_run()
	await process_frame
	_expect(main.run_state.pending_encounter == preserved, "继续游戏后奇遇事件被重抽。")

	main._choose_encounter_option("encounter_refugees_enlist")
	await process_frame
	_expect(
		str(main.run_state.pending_encounter.get("phase", "")) == "card_reward",
		"编入军中没有进入卡牌奖励。"
	)
	_expect(
		main.run_state.pending_encounter.get("reward_ids", []).size() == 3,
		"普通军团奖励没有三个候选。"
	)
	_expect(_count_controls_starting(main, "CardArt_") == 3, "奇遇卡牌奖励没有嵌入三张对应卡图。")
	var card_id := str(main.run_state.pending_encounter["reward_ids"][0])
	var deck_size: int = main.run_state.deck_card_ids.size()
	main._claim_encounter_reward("card", card_id)
	await process_frame
	_expect(main.run_state.deck_card_ids.size() == deck_size + 1, "领取奇遇卡牌失败。")
	_expect(main.run_state.pending_encounter.is_empty(), "普通奇遇领取后没有结束。")

	main.run_state.current_node_offer = [_encounter_node("destiny")]
	main.run_state.pending_node = _encounter_node("destiny")
	var morale_before: int = main.run_state.morale
	var gaze_before: int = main.run_state.gaze
	main._start_encounter()
	await process_frame
	main._choose_encounter_option("encounter_whisper_blood")
	await process_frame
	_expect(
		str(main.run_state.pending_encounter.get("phase", "")) == "delete",
		"以血问命没有进入删牌阶段。"
	)
	_expect(main.run_state.morale == morale_before - 8, "以血问命没有扣除8军心。")
	_expect(main.run_state.gaze == mini(100, gaze_before + 10), "以血问命没有增加10注视。")
	_expect(_find_button(main, "抹去此牌") != null, "以血问命删牌页缺少操作按钮。")
	_expect(_visible_buttons_fit_viewport(main), "以血问命删牌页存在越界按钮。")

	var delete_card_id := str(main.run_state.deck_card_ids[0])
	var deck_before_delete: int = main.run_state.deck_card_ids.size()
	main._request_encounter_delete(delete_card_id)
	main._confirm_encounter_delete()
	await process_frame
	_expect(main.run_state.deck_card_ids.size() == deck_before_delete - 1, "天命奇遇删牌失败。")
	_expect(
		str(main.run_state.pending_encounter.get("phase", "")) == "equipment_reward",
		"删牌后没有进入装备奖励。"
	)
	var equipment_id := str(main.run_state.pending_encounter["reward_ids"][0])
	main._claim_encounter_reward("equipment", equipment_id)
	await process_frame
	_expect(main.run_state.owned_equipment_ids.has(equipment_id), "天命装备没有加入收藏。")
	_expect(main.run_state.pending_encounter.is_empty(), "天命奇遇领取后没有结束。")
	_expect(main.run_state.choice_count == 2, "两次奇遇应消耗两次选择。")

	var restored = test_save.load_state(main.repository)
	_expect(restored != null and restored.pending_encounter.is_empty(), "奇遇完成后的存档状态错误。")
	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("ENCOUNTER_UI_SMOKE_TEST_OK viewport=1280x720 common destiny resume rewards=ok")
	quit(0)


func _encounter_node(quality: String) -> Dictionary:
	return {
		"offer_id": "encounter-ui-%s" % quality,
		"slot": "opportunity",
		"slot_name": "机缘",
		"node_id": "encounter",
		"type": "encounter",
		"quality": quality,
		"title": "乱世奇遇",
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


func _count_controls_starting(root_node: Node, prefix: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Control and str(node.name).begins_with(prefix):
			count += 1
	return count


func _find_label(root_node: Node, text: String) -> Label:
	for node in _all_descendants(root_node):
		if node is Label and (node as Label).text == text:
			return node
	return null


func _count_buttons(root_node: Node, text: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			count += 1
	return count


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if button.is_visible_in_tree() and not viewport_rect.encloses(Rect2(button.global_position, button.size)):
			print("ENCOUNTER_UI_OUT_OF_BOUNDS text=%s rect=%s" % [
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

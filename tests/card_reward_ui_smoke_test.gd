extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://card_reward_ui_smoke_test_save.json"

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

	var node := {
		"offer_id": "reward-ui-test",
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "攻取官渡",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "guandu",
	}
	main.run_state.current_node_offer = [node, node.duplicate(true), node.duplicate(true)]
	main.run_state.pending_node = node.duplicate(true)
	main._start_pending_common_siege()
	await process_frame
	main.battle.result = "victory"
	main._show_battle_result()
	await process_frame

	_expect(main.run_state.pending_card_reward_ids.size() == 3, "胜利结算没有生成3张卡牌奖励。")
	_expect(test_save.has_save(), "奖励候选没有写入自动存档。")
	main._leave_battle_result()
	await process_frame
	await process_frame

	_expect(_count_buttons(main, "收入牌组") == 3, "奖励页没有显示3个领取按钮。")
	_expect(_count_controls_starting(main, "RewardCardFace_") == 3, "卡牌奖励没有使用正式卡面结构展示。")
	_expect(_count_controls_starting(main, "CardArt_") == 3, "三张奖励牌没有各自嵌入正式卡图。")
	_expect(_count_controls_starting(main, "ChoiceFrame_CardReward_") == 3, "卡牌奖励没有使用统一古朴候选框。")
	var claim_button := _find_button(main, "收入牌组")
	var skip_button := _find_button(main, "跳过奖励")
	_expect(skip_button != null, "奖励页缺少跳过按钮。")
	if claim_button != null and skip_button != null:
		var claim_style := claim_button.get_theme_stylebox("normal") as StyleBoxTexture
		var skip_style := skip_button.get_theme_stylebox("normal") as StyleBoxTexture
		_expect(claim_style.texture != skip_style.texture, "领取奖励与跳过奖励缺少主次层级。")
	_expect(_visible_buttons_fit_viewport(main), "奖励页存在越界按钮。")

	var preserved_rewards: Array = main.run_state.pending_card_reward_ids.duplicate()
	main.show_title_screen()
	main._continue_saved_run()
	await process_frame
	_expect(main.run_state.pending_card_reward_ids == preserved_rewards, "继续游戏后卡牌奖励被重新抽取。")
	_expect(_count_buttons(main, "收入牌组") == 3, "继续游戏没有返回待领取奖励页。")

	var chosen_id := str(main.run_state.pending_card_reward_ids[0])
	main._claim_card_reward(chosen_id)
	await process_frame
	_expect(main.run_state.deck_card_ids.size() == 13, "领取奖励后牌组数量不是13。")
	_expect(main.run_state.deck_card_ids.has(chosen_id), "领取的卡牌没有加入牌组。")
	_expect(main.run_state.pending_card_reward_ids.is_empty(), "领取后奖励状态没有清空。")

	var restored = test_save.load_state(main.repository)
	_expect(restored != null, "领取奖励后的存档无法读取。")
	if restored != null:
		_expect(restored.deck_card_ids.size() == 13, "存档中的牌组没有包含新奖励。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("CARD_REWARD_UI_SMOKE_TEST_OK viewport=1280x720 result reward claim save=ok")
	quit(0)


func _find_button(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			return node
	return null


func _count_controls_starting(root_node: Node, prefix: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Control and str(node.name).begins_with(prefix):
			count += 1
	return count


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
		if not button.is_visible_in_tree():
			continue
		if not viewport_rect.encloses(Rect2(button.global_position, button.size)):
			print("CARD_REWARD_UI_OUT_OF_BOUNDS text=%s rect=%s" % [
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
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

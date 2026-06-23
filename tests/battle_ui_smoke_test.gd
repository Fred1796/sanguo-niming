extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://battle_ui_smoke_test_save.json"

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
		"offer_id": "ui-test-1",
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
	await process_frame

	_expect(main.battle != null, "战斗界面没有创建 BattleState。")
	_expect(main.battle.hand.size() == 5, "战斗界面起手牌不是5张。")
	_expect(_visible_buttons_fit_viewport(main), "战斗界面存在越界按钮。")
	_expect(_find_button(main, "结束回合") != null, "战斗界面缺少结束回合按钮。")
	_expect(_find_button(main, "敌方城防 24") != null, "战斗界面缺少城防目标按钮。")
	_expect(_find_label_contains(main, "战斗情报") != null, "战斗界面缺少战斗情报面板。")
	_expect(_find_label_contains(main, "普通攻城") != null, "战斗情报没有显示战斗类型。")
	_expect(_find_label_contains(main, "黄巾小寨") != null, "战斗情报没有显示敌人模板。")
	_expect(_find_label_contains(main, "敌方行动") != null, "战斗情报没有显示敌方行动。")
	_expect(_find_label_contains(main, "行动原因") != null, "战斗情报没有显示行动原因。")
	_expect(_find_label_contains(main, "黄天战鼓") != null, "战斗情报没有显示阵法信息。")
	_expect(_find_label_contains(main, "符火击") != null, "战斗情报没有显示妖术信息。")
	_expect(_find_label_contains(main, "战斗说明") != null, "战斗界面缺少详情说明面板。")
	_expect(_find_label_contains(main, "本轮战况") != null, "战斗界面缺少本轮战况状态。")
	_expect(_find_button_contains(main, "空阵法槽") != null, "战斗界面缺少显性阵法槽。")

	main.battle.pending_choice = "foresight"
	main.battle.foresight_card_id = "duan_bing_ling"
	main.show_battle_screen()
	await process_frame
	_expect(_find_label_contains(main, "预见：牌堆顶") != null, "预见界面缺少标题提示。")
	_expect(_find_button_contains(main, "1令  短兵令") != null, "预见卡牌块没有显示费用和牌名。")
	_expect(_find_button_contains(main, "计策牌 · 普通") != null, "预见卡牌块没有显示类型和品质。")
	_expect(_find_button_contains(main, "对一个敌方单位造成3点伤害。") != null, "预见卡牌块没有显示完整描述。")
	_expect(_find_button_contains(main, "留在牌顶") != null, "预见界面缺少留在牌顶按钮。")
	_expect(_find_button_contains(main, "置于牌底") != null, "预见界面缺少置于牌底按钮。")
	main._resolve_foresight(true)
	await process_frame

	main.battle.hand = ["jun_bing"]
	main.battle.orders = 10
	main.show_battle_screen()
	await process_frame
	var hand_card := _find_drag_source(main, "郡兵")
	var front_slot := _find_drop_target(main, "player_front:0")
	_expect(hand_card != null, "手牌没有生成可拖拽卡牌。")
	_expect(front_slot != null, "前军槽没有生成可投放目标。")
	if hand_card != null and front_slot != null:
		var play_data: Dictionary = hand_card.drag_data
		_expect(play_data.get("kind", "") == "play", "手牌拖拽数据类型不正确。")
		_expect(front_slot._can_drop_data(Vector2.ZERO, play_data), "前军槽不接受合法手牌拖拽。")
		front_slot._drop_data(Vector2.ZERO, play_data)
		await process_frame
		_expect(main.battle.player_front[0] != null, "拖拽出牌没有把军团放入前军位。")

	var crossbow: Dictionary = main.battle._make_player_unit(
		main.repository.get_item("cards", "qiang_nu_shou")
	)
	crossbow["sleeping"] = false
	crossbow["attacks_remaining"] = 1
	main.battle.player_rear[0] = crossbow
	main.battle.enemy_front[0] = _enemy_unit("试阵军", 2, 6)
	main.show_battle_screen()
	await process_frame
	var rear_source := _find_drop_target(main, "player_rear:0")
	var enemy_target := _find_drop_target(main, "enemy_front:0")
	_expect(rear_source != null, "后援槽没有生成拖拽源。")
	_expect(enemy_target != null, "敌方前军没有生成拖拽目标。")
	if rear_source != null and enemy_target != null:
		var attack_data: Dictionary = rear_source.drag_data
		_expect(attack_data.get("kind", "") == "attack", "后援单位拖拽数据类型不正确。")
		_expect(enemy_target._can_drop_data(Vector2.ZERO, attack_data), "敌方前军不接受合法远射拖拽。")
		var dragged_health_before := int(main.battle.enemy_front[0]["health"])
		enemy_target._drop_data(Vector2.ZERO, attack_data)
		await process_frame
		_expect(
			int(main.battle.enemy_front[0]["health"]) < dragged_health_before,
			"拖拽远射没有造成伤害。"
		)

	main.battle.player_rear[0] = crossbow
	main.battle.player_rear[0]["sleeping"] = false
	main.battle.player_rear[0]["attacks_remaining"] = 1
	main.battle.enemy_front[0] = _enemy_unit("试阵军", 2, 6)
	main.show_battle_screen()
	await process_frame
	main._on_battle_slot_pressed("player_rear", 0)
	_expect(
		main.battle_selection.get("attacker_zone", "") == "player_rear",
		"点击远射后援没有进入后援攻击选择。"
	)
	var enemy_health_before := int(main.battle.enemy_front[0]["health"])
	main._on_battle_slot_pressed("enemy_front", 0)
	_expect(
		int(main.battle.enemy_front[0]["health"]) < enemy_health_before,
		"后援远射没有通过界面造成伤害。"
	)

	main.battle.player_rear[0] = main.battle._make_player_unit(
		main.repository.get_item("souls", "guo_jia")
	)
	main.show_battle_screen()
	await process_frame
	_expect(
		_find_button(main, "郭嘉：自损2，抽1并获1军令") != null,
		"郭嘉在后援时没有显示主动技能按钮。"
	)

	main._end_battle_turn()
	await process_frame
	_expect(main.battle.enemy_turn == 1, "结束回合没有执行敌方第一回合。")
	_expect(_visible_buttons_fit_viewport(main), "敌方回合后战斗界面存在越界按钮。")

	main.battle.result = "victory"
	main.battle_reward_summary = {
		"city_id": "guandu",
		"quality": "common",
		"copper_reward": 12,
		"income": 16,
	}
	main._show_battle_result()
	await process_frame
	_expect(_find_label_contains(main, "战斗复盘") != null, "战斗结算页缺少战斗复盘。")
	_expect(_find_label_contains(main, "用时") != null, "战斗复盘缺少核心统计文本。")
	_expect(_visible_buttons_fit_viewport(main), "战斗结算页存在越界按钮。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("BATTLE_UI_SMOKE_TEST_OK viewport=1280x720 battle_flow=ok")
	quit(0)


func _find_button(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			return node
	return null


func _find_button_contains(root_node: Node, text_fragment: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text.contains(text_fragment):
			return node
	return null


func _find_label_contains(root_node: Node, text_fragment: String) -> Label:
	for node in _all_descendants(root_node):
		if node is Label and (node as Label).text.contains(text_fragment):
			return node
	return null


func _find_drag_source(root_node: Node, text_fragment: String) -> BattleDragButton:
	for node in _all_descendants(root_node):
		if not node is BattleDragButton:
			continue
		var button := node as BattleDragButton
		if not button.drag_data.is_empty() and button.text.contains(text_fragment):
			return button
	return null


func _find_drop_target(root_node: Node, target_id: String) -> BattleDragButton:
	for node in _all_descendants(root_node):
		if not node is BattleDragButton:
			continue
		var button := node as BattleDragButton
		if button.drop_target_id == target_id:
			return button
	return null


func _enemy_unit(unit_name: String, attack: int, health: int) -> Dictionary:
	return {
		"id": "ui_test_enemy",
		"card_id": "",
		"name": unit_name,
		"attack": attack,
		"health": health,
		"max_health": health,
		"keywords": [],
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 1,
		"breach": 0,
		"stunned": false,
	}


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if not button.is_visible_in_tree():
			continue
		if _has_scroll_container_ancestor(button):
			continue
		if not viewport_rect.encloses(Rect2(button.global_position, button.size)):
			print("BATTLE_UI_OUT_OF_BOUNDS text=%s rect=%s" % [button.text, Rect2(button.global_position, button.size)])
			return false
	return true


func _has_scroll_container_ancestor(node: Node) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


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

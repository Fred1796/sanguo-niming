extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://shop_ui_smoke_test_save.json"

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
	main.run_state.copper = 500
	main.run_state.current_node_offer = [_shop_node()]
	main.run_state.pending_node = _shop_node()
	main.show_node_entry_screen()
	await process_frame
	var enter_button := _find_button(main, "进入商店")
	_expect(enter_button != null and not enter_button.disabled, "商店入口没有开放。")

	main._start_shop()
	await process_frame
	_expect(_find_control(main, "OutgamePageHeader") != null, "商店页缺少统一局外标题条。")
	_expect(_find_control(main, "ShopCopperSeal") != null, "商店页缺少醒目的铜钱印章。")
	_expect(_count_controls_starting(main, "ShopProductMark_") == 5, "商店商品缺少类型纹章。")
	_expect(_count_controls_starting(main, "CardArt_") == 3, "商店中的卡牌与将魂商品没有嵌入卡图。")
	_expect(main.run_state.pending_shop.get("items", []).size() == 5, "商店没有生成5件商品。")
	_expect(_find_button(main, "离开商店") != null, "商店页缺少离店按钮。")
	_expect(_find_button_starting(main, "删牌服务") != null, "商店页缺少删牌服务。")
	_expect(_count_buttons_containing(main, "购买") + _count_buttons_containing(main, "七折") == 5, "商店页商品按钮数量错误。")
	_expect(_visible_buttons_fit_viewport(main), "商店页存在越界按钮。")

	var preserved_shop: Dictionary = main.run_state.pending_shop.duplicate(true)
	main.show_title_screen()
	main._continue_saved_run()
	await process_frame
	_expect(main.run_state.pending_shop == preserved_shop, "继续游戏后商店商品或折扣被重抽。")

	var product: Dictionary = main.run_state.pending_shop["items"][0]
	var kind := str(product["kind"])
	var item_id := str(product["id"])
	main._purchase_shop_item(str(product["slot_id"]))
	await process_frame
	_expect(bool(main.run_state.pending_shop["items"][0]["sold"]), "购买后商品没有显示售罄。")
	_expect(_find_button(main, "售罄") != null, "商店页没有售罄状态。")
	if kind == "card":
		_expect(main.run_state.deck_card_ids.has(item_id), "UI购买卡牌没有进入牌组。")
	elif kind == "soul":
		_expect(main.run_state.owned_soul_ids.has(item_id), "UI购买将魂没有进入收藏。")
	else:
		_expect(main.run_state.owned_equipment_ids.has(item_id), "UI购买装备没有进入收藏。")

	var card_id := str(main.run_state.deck_card_ids[0])
	var deck_size_before: int = main.run_state.deck_card_ids.size()
	main.show_shop_delete_screen()
	await process_frame
	_expect(_find_button(main, "删除此牌") != null, "删牌页没有删除按钮。")
	_expect(_visible_buttons_fit_viewport(main), "删牌页存在越界按钮。")
	main._request_shop_delete(card_id)
	main._confirm_shop_delete()
	await process_frame
	_expect(main.run_state.deck_card_ids.size() == deck_size_before - 1, "UI删牌没有减少牌组。")
	_expect(bool(main.run_state.pending_shop["delete_used"]), "UI删牌后服务没有标记已使用。")

	main._leave_shop()
	await process_frame
	_expect(main.run_state.pending_shop.is_empty(), "离店后商店状态没有清空。")
	_expect(main.run_state.choice_count == 1, "商店应只消耗一次选择。")
	var restored = test_save.load_state(main.repository)
	_expect(restored != null and restored.pending_shop.is_empty(), "离店后的存档状态错误。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("SHOP_UI_SMOKE_TEST_OK viewport=1280x720 purchase delete resume leave=ok")
	quit(0)


func _shop_node() -> Dictionary:
	return {
		"offer_id": "shop-ui",
		"slot": "management",
		"slot_name": "经营",
		"node_id": "shop",
		"type": "shop",
		"quality": "legendary",
		"title": "行商军市",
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


func _find_button_starting(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and str((node as Button).text).begins_with(text):
			return node
	return null


func _count_buttons_containing(root_node: Node, text: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Button and str((node as Button).text).contains(text):
			count += 1
	return count


func _visible_buttons_fit_viewport(root_node: Node) -> bool:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		var button := node as Button
		if button.is_visible_in_tree() and not viewport_rect.encloses(Rect2(button.global_position, button.size)):
			print("SHOP_UI_OUT_OF_BOUNDS text=%s rect=%s" % [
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

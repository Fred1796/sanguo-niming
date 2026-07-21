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
	var outgame_backdrop := _find_control(main, "OutgameBackdrop") as TextureRect
	var outgame_veil := _find_control(main, "OutgameBackdropVeil") as ColorRect
	_expect(outgame_backdrop != null, "局外页面缺少统一军帐背景。")
	_expect(outgame_veil != null, "局外页面缺少可切换明暗的背景遮罩。")
	_expect(_find_control(main, "TitleCommandColumn") != null, "标题页缺少全屏军令式主操作区。")
	var title_action := _find_button_contains(main, "开始新局")
	var title_utility := _find_button_contains(main, "卡牌图鉴")
	_expect(
		title_action != null and title_action.get_theme_stylebox("normal") is StyleBoxTexture,
		"标题页主按钮没有使用古朴军令牌材质。"
	)
	if title_action != null and title_utility != null:
		var action_style := title_action.get_theme_stylebox("normal") as StyleBoxTexture
		var utility_style := title_utility.get_theme_stylebox("normal") as StyleBoxTexture
		_expect(action_style.texture != utility_style.texture, "标题页主操作与图鉴入口缺少视觉层级。")
	_expect(
		main.overwrite_dialog.get_ok_button().get_theme_stylebox("normal") is StyleBoxTexture,
		"确认弹窗按钮没有使用古朴军令牌材质。"
	)
	_expect(_count_labels_exact(main, "逆命") == 0, "标题页仍显示容易误读的独立逆命水印。")
	_expect(_title_buttons_centered(main), "标题页三个主按钮没有在1280宽度下水平居中。")
	if outgame_backdrop != null:
		_expect(outgame_backdrop.modulate.r >= 0.70, "标题页军帐背景没有明显提亮。")
	if outgame_veil != null:
		_expect(outgame_veil.color.a <= 0.40, "标题页背景遮罩仍然过暗。")
	root.size = Vector2i(1600, 900)
	await process_frame
	await process_frame
	_expect(_title_buttons_centered(main), "标题页三个主按钮没有在1600宽度下水平居中。")
	_expect(_visible_buttons_fit_viewport(main), "标题页在1600x900下存在越界按钮。")
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame

	var test_save = SaveServiceScript.new(TEST_SAVE_PATH)
	test_save.delete_save()
	main.save_service = test_save

	_expect(main.repository.errors.is_empty(), "标题页启动时存在数据错误。")
	_expect(_find_button_contains(main, "卡牌图鉴") != null, "标题页缺少局外卡牌图鉴入口。")
	main.show_card_codex_screen()
	await process_frame
	if outgame_backdrop != null:
		_expect(is_equal_approx(outgame_backdrop.modulate.r, 0.48), "离开标题页后背景亮度没有恢复。")
	if outgame_veil != null:
		_expect(is_equal_approx(outgame_veil.color.a, 0.66), "离开标题页后背景遮罩没有恢复。")
	_expect(_find_label_contains(main, "卡牌图鉴") != null, "图鉴页缺少标题。")
	_expect(_find_label_contains(main, "卡牌 60") != null, "图鉴页没有显示全量卡牌数量。")
	_expect(_find_label_contains(main, "将魂 14") != null, "图鉴页没有显示全量将魂数量。")
	_expect(_find_label_contains(main, "ID: xin_mu_bu_zu") != null, "图鉴页没有显示 cards.json 卡牌 ID。")
	_expect(_find_label_contains(main, "effect_id: none") != null, "图鉴页没有显示卡牌 effect_id。")
	_expect(_find_label_contains(main, "collectible: false") != null, "图鉴页没有显示 collectible 字段。")
	_expect(_find_label_contains(main, "规则文本：无。") != null, "图鉴页没有显示完整规则文本。")
	_expect(_find_label_contains(main, "ID: xiahou_dun") != null, "图鉴页没有显示 souls.json 将魂。")
	_expect(_find_texture_rect(main, "CardArt_xin_mu_bu_zu") != null, "图鉴页卡牌条目没有显示正式卡图。")
	_expect(_find_texture_rect(main, "CardArt_xiahou_dun") != null, "图鉴页将魂条目没有显示正式卡图。")
	_expect(_visible_buttons_fit_viewport(main), "图鉴页存在越界按钮。")
	var soul_filter := _find_button_contains(main, "将魂")
	_expect(soul_filter != null, "图鉴页缺少将魂筛选。")
	if soul_filter != null:
		soul_filter.pressed.emit()
		await process_frame
		_expect(_find_label_contains(main, "夏侯惇") != null, "将魂筛选没有显示夏侯惇。")
	var all_filter := _find_button_contains(main, "全部")
	if all_filter != null:
		all_filter.pressed.emit()
		await process_frame
	var destiny_filter := _find_button_contains(main, "天命")
	_expect(destiny_filter != null, "图鉴页缺少天命筛选。")
	if destiny_filter != null:
		destiny_filter.pressed.emit()
		await process_frame
		_expect(_find_label_contains(main, "魏武令·神") != null, "天命筛选没有显示觉醒领袖牌。")
	if all_filter != null:
		all_filter.pressed.emit()
		await process_frame
		_expect(_find_label_contains(main, "新募步卒") != null, "全部筛选没有恢复卡牌总览。")
	var title_back := _find_button_contains(main, "返回标题")
	_expect(title_back != null, "图鉴页缺少返回标题按钮。")
	if title_back != null:
		title_back.pressed.emit()
		await process_frame
		_expect(_find_button_contains(main, "开始新局") != null, "图鉴页返回标题失败。")

	main.show_leader_select()
	await process_frame
	_expect(_find_texture_rect(main, "LeaderPortrait_cao_cao") != null, "领袖选择页缺少曹操立绘。")
	_expect(_find_texture_rect(main, "LeaderPortrait_liu_bei") != null, "领袖选择页缺少刘备立绘。")
	_expect(_find_control(main, "LeaderSelectBackdrop") != null, "领袖选择页缺少军帐背景。")
	_expect(_find_control(main, "LeaderWarBanner_cao_cao") != null, "领袖选择页缺少曹操战旗卡。")
	_expect(_find_control(main, "LeaderWarBanner_liu_bei") != null, "领袖选择页缺少刘备战旗卡。")
	_expect(_find_control(main, "LeaderFactionSeal_cao_cao") != null, "曹操战旗卡缺少大型魏阵营印记。")
	_expect(_find_control(main, "LeaderFactionSeal_liu_bei") != null, "刘备战旗卡缺少大型蜀阵营印记。")
	_expect(_find_control(main, "LeaderSkillPlate_cao_cao") != null, "曹操战旗卡缺少叠压式军令铭牌。")
	_expect(_find_control(main, "LeaderSkillPlate_liu_bei") != null, "刘备战旗卡缺少叠压式军令铭牌。")
	_expect(_find_control(main, "LeaderStats_cao_cao") != null, "曹操战旗卡缺少图标化状态行。")
	_expect(_find_control(main, "LeaderStats_liu_bei") != null, "刘备战旗卡缺少图标化状态行。")
	for leader_id in ["cao_cao", "liu_bei"]:
		var banner := _find_control(main, "LeaderWarBanner_%s" % leader_id)
		var outline := _find_control(main, "LeaderBannerOutline_%s" % leader_id)
		_expect(outline != null, "%s 战旗卡缺少最上层完整描边。" % leader_id)
		if banner != null and outline != null:
			_expect(outline.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s 战旗卡描边不应拦截操作。" % leader_id)
			_expect(outline.global_position.distance_to(banner.global_position) <= 1.0, "%s 战旗卡描边没有覆盖卡片左上角。" % leader_id)
			_expect(outline.size.distance_to(banner.size) <= 1.0, "%s 战旗卡描边尺寸与卡片不一致。" % leader_id)
			var outline_style := outline.get_theme_stylebox("panel") as StyleBoxFlat
			_expect(
				outline_style != null
				and outline_style.border_width_left == outline_style.border_width_top
				and outline_style.border_width_top == outline_style.border_width_right
				and outline_style.border_width_right == outline_style.border_width_bottom
				and outline_style.border_width_left >= 2,
				"%s 战旗卡描边没有完整闭合四边。" % leader_id
			)
	_expect(_visible_buttons_fit_viewport(main), "领袖选择页存在越界按钮。")

	main._start_new_run("cao_cao")
	await process_frame
	await process_frame
	_expect(main.run_state != null, "曹操新局没有创建 RunState。")
	_expect(main.run_state.deck_card_ids.size() == 12, "曹操新局牌组不是十二张。")
	_expect(test_save.has_save(), "曹操新局没有写入自动存档。")
	var run_portrait := _find_texture_rect(main, "RunLeaderPortrait_cao_cao")
	_expect(run_portrait != null, "地图状态栏缺少曹操头像。")
	if run_portrait != null:
		_expect(run_portrait.size.x <= 64.0, "地图状态栏领袖头像被拉伸成横幅。")

	var city_maps := _find_city_maps(main)
	_expect(city_maps.size() == 1, "地图页没有且仅有一个 CityMap。")
	if city_maps.size() == 1:
		_expect(_city_buttons_fit(city_maps[0]), "存在越出地图边界的城市按钮。")
		_expect(_city_buttons_do_not_overlap(city_maps[0]), "存在互相遮挡的城市按钮。")
		for city_button_value in city_maps[0].city_buttons.values():
			var city_button := city_button_value as Button
			var city_style := city_button.get_theme_stylebox("normal") as StyleBoxTexture
			_expect(
				city_style != null and city_style.texture.resource_path.contains("city-seal"),
				"城市交互标记没有使用古朴军令牌材质。"
			)
		var owned_city_id := str(main.run_state.owned_city_ids[0])
		var enemy_city_id := ""
		for city_id_value in city_maps[0].city_buttons.keys():
			if not main.run_state.owned_city_ids.has(str(city_id_value)):
				enemy_city_id = str(city_id_value)
				break
		var owned_style := city_maps[0].city_buttons[owned_city_id].get_theme_stylebox("normal") as StyleBoxTexture
		var enemy_style := city_maps[0].city_buttons[enemy_city_id].get_theme_stylebox("normal") as StyleBoxTexture
		_expect(
			Vector3(owned_style.modulate_color.r, owned_style.modulate_color.g, owned_style.modulate_color.b).distance_to(
				Vector3(enemy_style.modulate_color.r, enemy_style.modulate_color.g, enemy_style.modulate_color.b)
			) >= 0.35,
			"玩家城市与黄巾城市的主体颜色区分不足。"
		)
	_expect(_visible_buttons_fit_viewport(main), "地图页存在越界按钮。")

	main._show_leader_awakening_screen()
	await process_frame
	_expect(_find_texture_rect(main, "AwakeningLeaderPortrait_cao_cao") != null, "领袖觉醒页缺少曹操立绘。")
	_expect(_visible_buttons_fit_viewport(main), "领袖觉醒页存在越界按钮。")

	main._show_ending_screen()
	await process_frame
	_expect(_find_texture_rect(main, "EndingLeaderPortrait_cao_cao") != null, "结局页缺少曹操立绘。")
	_expect(_visible_buttons_fit_viewport(main), "结局页存在越界按钮。")

	main.show_map_screen()
	await process_frame
	_expect(_find_control(main, "RunStatusBar") != null, "地图页缺少统一行军资源栏。")
	_expect(_find_control(main, "MapWarTable") != null, "地图页缺少版图战台。")
	_expect(_find_control(main, "CampaignIntelRail") != null, "地图页缺少战役情报侧栏。")

	main._open_or_generate_node_offer()
	await process_frame
	await process_frame
	_expect(main.run_state.current_node_offer.size() == 3, "继续逐鹿没有生成三个节点。")
	_expect(_count_controls_starting(main, "ChoiceFrame_Node_") == 3, "节点三选一没有使用统一古朴候选框。")
	_expect(_visible_buttons_fit_viewport(main), "三选一页面存在越界按钮。")
	var preserved_offer = main.run_state.current_node_offer.duplicate(true)

	main.show_deck_screen()
	await process_frame
	_expect(main.run_state.deck_card_ids.size() == 12, "查看牌组改变了牌组内容。")
	var unique_deck_ids := {}
	for card_id_value in main.run_state.deck_card_ids:
		unique_deck_ids[str(card_id_value)] = true
	_expect(
		_count_controls_starting(main, "CardArt_") == unique_deck_ids.size(),
		"牌组列表没有为每种卡牌显示对应缩略卡图。"
	)

	main.show_map_screen()
	await process_frame
	main._open_or_generate_node_offer()
	await process_frame
	_expect(main.run_state.current_node_offer == preserved_offer, "返回地图后重新抽取了节点。")

	var first_offer_id := str(main.run_state.current_node_offer[0]["offer_id"])
	main.show_node_preview(first_offer_id)
	await process_frame
	var confirm_node_button := _find_button_contains(main, "选择此节点")
	var back_to_choices_button := _find_button_contains(main, "返回三选一")
	if confirm_node_button != null and back_to_choices_button != null:
		var confirm_style := confirm_node_button.get_theme_stylebox("normal") as StyleBoxTexture
		var back_style := back_to_choices_button.get_theme_stylebox("normal") as StyleBoxTexture
		_expect(confirm_style.texture != back_style.texture, "节点确认与返回操作缺少主次层级。")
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


func _find_texture_rect(root_node: Node, node_name: String) -> TextureRect:
	for node in _all_descendants(root_node):
		if node is TextureRect and node.name == node_name:
			return node as TextureRect
	return null


func _find_control(root_node: Node, node_name: String) -> Control:
	for node in _all_descendants(root_node):
		if node is Control and node.name == node_name:
			return node as Control
	return null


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


func _find_button_contains(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text.contains(text):
			return node
	return null


func _find_label_contains(root_node: Node, text: String) -> Label:
	for node in _all_descendants(root_node):
		if node is Label and (node as Label).text.contains(text):
			return node
	return null


func _count_labels_exact(root_node: Node, text: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Label and (node as Label).text == text:
			count += 1
	return count


func _count_controls_starting(root_node: Node, prefix: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Control and str(node.name).begins_with(prefix):
			count += 1
	return count


func _title_buttons_centered(root_node: Node) -> bool:
	var viewport_center_x := float(root.size.x) * 0.5
	if root_node is Control:
		var root_control := root_node as Control
		viewport_center_x = root_control.global_position.x + root_control.size.x * 0.5
	for button_text in ["继续征途", "开始新局", "卡牌图鉴"]:
		var button := _find_button_contains(root_node, button_text)
		if button == null:
			return false
		var button_center_x := button.global_position.x + button.size.x * 0.5
		if absf(button_center_x - viewport_center_x) > 2.0:
			return false
	return true


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)

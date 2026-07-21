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
	var battle_portrait := _find_texture_rect(main, "BattleLeaderPortrait_cao_cao")
	_expect(battle_portrait != null, "战斗行动区缺少曹操头像。")
	if battle_portrait != null:
		_expect(battle_portrait.size.x <= 64.0, "战斗行动区领袖头像被拉伸成横幅。")
	_expect(_visible_buttons_fit_viewport(main), "战斗界面存在越界按钮。")
	_expect(_find_button(main, "结束回合") != null, "战斗界面缺少结束回合按钮。")
	var enemy_core_status := _find_control(main, "EnemyDefenseCoreStatus")
	var player_core_status := _find_control(main, "PlayerMoraleCoreStatus")
	_expect(_find_button(main, "敌方城防 24/24") != null, "战斗界面缺少敌方城防主状态。")
	_expect(_find_button(main, "我方军心 70/70") != null, "战斗界面缺少我方军心主状态。")
	_expect(enemy_core_status != null, "敌方城防主状态缺少稳定节点名。")
	_expect(player_core_status != null, "我方军心主状态缺少稳定节点名。")
	if enemy_core_status != null and player_core_status != null:
		var enemy_core_style := enemy_core_status.get_theme_stylebox("normal") as StyleBoxTexture
		var player_core_style := player_core_status.get_theme_stylebox("normal") as StyleBoxTexture
		_expect(enemy_core_style.texture.resource_path.contains("battle-slot"), "敌方城防仍然使用主操作军令牌。")
		_expect(player_core_style.texture.resource_path.contains("battle-slot"), "我方军心仍然使用主操作军令牌。")
	if enemy_core_status != null and player_core_status != null:
		var viewport_center_x: float = float(main.get_viewport_rect().size.x) * 0.5
		var enemy_center_x := enemy_core_status.global_position.x + enemy_core_status.size.x * 0.5
		var player_center_x := player_core_status.global_position.x + player_core_status.size.x * 0.5
		_expect(enemy_core_status.size.distance_to(player_core_status.size) <= 1.0, "敌方城防与我方军心主状态尺寸不一致。")
		_expect(absf(enemy_center_x - viewport_center_x) <= 1.0, "敌方城防主状态没有位于水平中轴。")
		_expect(absf(player_center_x - viewport_center_x) <= 1.0, "我方军心主状态没有位于水平中轴。")
		_expect(absf(enemy_center_x - player_center_x) <= 1.0, "双方核心状态没有沿同一垂直轴对齐。")
		var field_layer := _find_control(main, "BattleFieldLayer")
		if field_layer != null:
			_expect(enemy_core_status.global_position.y + enemy_core_status.size.y <= field_layer.global_position.y, "敌方城防主状态没有位于战场上方。")
			var player_center_y := player_core_status.global_position.y + player_core_status.size.y * 0.5
			_expect(player_center_y >= field_layer.global_position.y + field_layer.size.y, "我方军心主状态没有悬挂在战场下沿。")
		var topmost_card_y := _topmost_hand_card_y(main)
		_expect(topmost_card_y == INF or player_core_status.global_position.y + player_core_status.size.y <= topmost_card_y + 1.0, "我方军心主状态遮挡了手牌。")
	_expect(_find_drop_target(main, "enemy_defense") == enemy_core_status, "敌方城防主状态不再是合法落点。")
	_expect(_find_drop_target(main, "player_morale") == null, "我方军心不应注册为战斗落点。")
	_expect(_find_label_contains(main, "战斗情报") != null, "战斗界面缺少战斗情报面板。")
	_expect(_find_label_contains(main, "普通攻城") != null, "战斗情报没有显示战斗类型。")
	_expect(_find_label_contains(main, "黄巾小寨") != null, "战斗情报没有显示敌人模板。")
	_expect(_find_label_contains(main, "敌方行动") != null, "战斗情报没有显示敌方行动。")
	_expect(_find_label_contains(main, "行动原因") != null, "战斗情报没有显示行动原因。")
	_expect(_find_label_contains(main, "黄天战鼓") != null, "战斗情报没有显示阵法信息。")
	_expect(_find_label_contains(main, "符火击") != null, "战斗情报没有显示妖术信息。")
	var formation_art := _find_texture_rect(main, "EnemyFormationArt_huangtian_war_drum")
	var spell_art := _find_texture_rect(main, "EnemySpellArt_talisman_fire")
	_expect(formation_art != null and formation_art.texture != null, "敌方指令条没有显示当前阵法插画。")
	_expect(spell_art != null and spell_art.texture != null, "敌方指令条没有显示当前妖术插画。")
	if formation_art != null:
		_expect(formation_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "敌方阵法插画发生裁切。")
	if spell_art != null:
		_expect(spell_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "敌方妖术插画发生裁切。")
	main.battle.enemy_formation = main.repository.get_item("enemies", "huangtian_war_drum").duplicate(true)
	main.show_battle_screen()
	await process_frame
	var enemy_formation_row_art := _find_texture_rect(main, "BattleFormationArt_enemy_huangtian_war_drum")
	_expect(enemy_formation_row_art != null and enemy_formation_row_art.texture != null, "敌方阵法槽没有显示阵法插画。")
	main.battle.player_formation = main.repository.get_item("cards", "ba_men_jin_suo_zhen").duplicate(true)
	main.battle.player_formation["card_id"] = "ba_men_jin_suo_zhen"
	main.show_battle_screen()
	await process_frame
	var player_formation_row_art := _find_texture_rect(main, "BattleFormationArt_player_ba_men_jin_suo_zhen")
	_expect(player_formation_row_art != null and player_formation_row_art.texture != null, "我方阵法槽没有显示阵法插画。")
	main.battle.player_formation = {}
	main.battle.enemy_formation = {}
	main.show_battle_screen()
	await process_frame
	_expect(_find_label_contains(main, "战斗说明") != null, "战斗界面缺少详情说明面板。")
	_expect(_find_label_contains(main, "本轮战况") != null, "战斗界面缺少本轮战况状态。")
	_expect(_find_button_contains(main, "空阵法槽") != null, "战斗界面缺少显性阵法槽。")
	var empty_battle_slot := _find_button(main, "空位")
	_expect(
		empty_battle_slot != null and empty_battle_slot.get_theme_stylebox("normal") is StyleBoxTexture,
		"战场可交互槽位没有使用古朴器物材质。"
	)
	if empty_battle_slot != null:
		var empty_slot_style := empty_battle_slot.get_theme_stylebox("normal") as StyleBoxTexture
		_expect(
			empty_slot_style.texture.resource_path.contains("battle-slot"),
			"战场槽位仍然复用了操作按钮的军令牌材质。"
		)
	_expect(_find_control(main, "BattleScreen") != null, "战斗界面缺少独立战斗壳。")
	_expect(_find_control(main, "EnemyCommandStrip") != null, "战斗界面缺少敌军指挥条。")
	_expect(_find_control(main, "BattleTable") != null, "战斗界面缺少军帐战台。")
	_expect(_find_control(main, "BattleIntelScroll") != null, "战斗界面缺少固定情报卷轴。")
	_expect(_find_control(main, "PlayerCommandDeck") != null, "战斗界面缺少玩家指挥区。")
	_expect(_find_control(main, "BattleHandFan") != null, "战斗界面缺少竖卡叠排手牌。")
	_expect(_find_control(main, "BattleMomentumSpine") != null, "战斗界面缺少战势视觉脊线。")
	_expect(_find_control(main, "BattleMomentumTrack") != null, "战斗界面缺少-3至+3七段战势轨。")
	_expect(_find_control(main, "BattleFieldLayer") != null, "战斗界面缺少无框战场层。")
	_expect(_find_control(main, "BattleActionFrame") != null, "战斗界面缺少独立行动区。")
	_expect(_find_control(main, "PlayerOrderSeal") != null, "玩家指挥区缺少军令主视觉。")
	var app_header := _find_control(main, "AppHeader")
	var app_footer := _find_control(main, "AppFooter")
	_expect(app_header != null and not app_header.visible, "进入战斗后通用页眉没有隐藏。")
	_expect(app_footer != null and not app_footer.visible, "进入战斗后通用页脚没有隐藏。")
	_expect(ResourceLoader.exists("res://game/battle_hand_view.gd"), "缺少 BattleHandView 手牌容器。")
	var end_turn_button := _find_button(main, "结束回合")
	if end_turn_button != null:
		var end_turn_style := end_turn_button.get_theme_stylebox("normal")
		var has_metal_edge := (
			end_turn_style is StyleBoxFlat
			and (end_turn_style as StyleBoxFlat).border_width_bottom >= 2
		) or (
			end_turn_style is StyleBoxTexture
			and (end_turn_style as StyleBoxTexture).texture != null
			and (end_turn_style as StyleBoxTexture).texture_margin_bottom >= 2
		)
		_expect(has_metal_edge, "主操作按钮缺少清晰的金属边界。")
		_expect(end_turn_button.global_position.x > 1040.0, "结束回合按钮没有固定在右侧指挥区。")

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

	main.battle.hand = ["fen_zhai_huo_ling"]
	main.battle.orders = 10
	main.show_battle_screen()
	await process_frame
	var long_text_card := _find_button_contains(main, "焚寨火令")
	_expect(long_text_card != null, "长描述手牌没有生成卡牌按钮。")
	if long_text_card != null:
		_expect(
			_find_label_contains(long_text_card, "效果｜对所有敌方前军造成3点伤害") != null,
			"手牌小卡没有显示真实规则文本摘要。"
		)
		_expect(
			_find_label_contains(long_text_card, "...") != null,
			"手牌小卡长描述没有显示截断标记。"
		)
	main._show_battle_detail(main._card_detail(main.repository.get_item("cards", "fen_zhai_huo_ling"), 3))
	await process_frame
	_expect(
		_find_label_contains(main.battle_detail_host, "效果｜对所有敌方前军造成3点伤害；若命中至少2个敌方单位，获得1军令；若造成任意单位阵亡，抽1。") != null,
		"详情大卡没有完整显示长规则文本。"
	)

	main.battle.hand = ["jun_bing"]
	main.battle.orders = 10
	main.show_battle_screen()
	await process_frame
	var hand_card := _find_drag_source(main, "郡兵")
	var front_slot := _find_drop_target(main, "player_front:0")
	_expect(hand_card != null, "手牌没有生成可拖拽卡牌。")
	_expect(_find_label_contains(hand_card, "军") != null, "手牌没有显示军团类型纹章。")
	_expect(_find_label_contains(hand_card, "普通 · 军团牌") != null, "手牌没有显示品质和类型栏。")
	_expect(_find_label_contains(hand_card, "效果｜") != null, "手牌没有显示效果区标识。")
	_expect(_find_label_contains(hand_card, "攻击") != null, "单位手牌没有显示攻击信息。")
	_expect(_find_label_contains(hand_card, "生命") != null, "单位手牌没有显示生命信息。")
	var card_face := _find_control(hand_card, "CardFace_jun_bing")
	var card_art := _find_control(hand_card, "CardArtWindow_jun_bing")
	var card_art_texture := _find_texture_rect(hand_card, "CardArt_jun_bing")
	var card_cost := _find_control(hand_card, "CardCostSeal_jun_bing")
	_expect(card_face != null, "手牌缺少统一卡牌外框。")
	_expect(card_art != null and card_art.custom_minimum_size.y >= 60.0, "手牌卡图窗口不够突出。")
	_expect(card_art_texture != null and card_art_texture.texture != null, "手牌没有嵌入对应的正式卡图。")
	if card_art_texture != null:
		_expect(
			card_art_texture.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
			"手牌卡图使用了会裁掉人物的铺满模式。"
		)
	_expect(card_cost != null, "手牌缺少独立军令印章。")
	if card_face != null:
		var card_style := card_face.get_theme_stylebox("panel") as StyleBoxFlat
		_expect(card_style != null and card_style.bg_color.get_luminance() < 0.2, "卡牌外框没有采用深色金属底。")
		_expect(card_style != null and card_style.border_width_left >= 2, "卡牌外框缺少品质边线。")
	_expect(front_slot != null, "前军槽没有生成可投放目标。")
	if hand_card != null and front_slot != null:
		_expect(hand_card.size.x >= 118.0 and hand_card.size.y >= 168.0, "手牌没有采用完整竖版卡牌尺寸。")
		_expect(hand_card.has_signal("drag_state_changed"), "拖拽卡牌缺少开始/结束状态信号。")
		_expect(front_slot.has_method("set_drop_feedback"), "战场目标缺少合法/非法反馈接口。")
		if front_slot.has_method("set_drop_feedback"):
			front_slot.set_drop_feedback(1)
			_expect(int(front_slot.get("drop_feedback")) == 1, "合法目标反馈状态没有生效。")
			front_slot.set_drop_feedback(0)
		var play_data: Dictionary = hand_card.drag_data
		_expect(play_data.get("kind", "") == "play", "手牌拖拽数据类型不正确。")
		_expect(front_slot._can_drop_data(Vector2.ZERO, play_data), "前军槽不接受合法手牌拖拽。")
		front_slot._drop_data(Vector2.ZERO, play_data)
		await process_frame
		_expect(main.battle.player_front[0] != null, "拖拽出牌没有把军团放入前军位。")
		var unit_face := _find_control(main, "BattleUnitFace_player_front_0")
		var unit_art := _find_texture_rect(main, "BattleUnitArt_player_front_0")
		var attack_value := _find_label(main, "UnitAttack_player_front_0")
		var health_value := _find_label(main, "UnitHealth_player_front_0")
		var state_value := _find_label(main, "UnitState_player_front_0")
		var art_frame := _find_control(main, "BattleUnitArtFrame_player_front_0")
		var name_plate := _find_control(main, "UnitNamePlate_player_front_0")
		var attack_seal := _find_control(main, "UnitAttack_player_front_0Seal")
		var health_seal := _find_control(main, "UnitHealth_player_front_0Seal")
		_expect(unit_face != null, "我方军团入场后没有生成横向军阵牌。")
		var player_slot := _find_drop_target(main, "player_front:0")
		_expect(player_slot != null and player_slot.custom_minimum_size.y == 58.0, "我方军阵牌没有统一为58像素高。")
		_expect(unit_art != null and unit_art.texture != null, "横向军阵牌没有显示对应正式卡图。")
		_expect(name_plate != null, "军阵牌名称没有放入独立侧栏。")
		if unit_art != null:
			_expect(
				unit_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				"战场卡图使用了会裁掉人物的铺满模式。"
			)
			_expect(unit_art.mouse_filter == Control.MOUSE_FILTER_IGNORE, "战场卡图拦截了单位交互。")
		_expect(attack_value != null and attack_value.text == "2", "军阵牌左下角没有显示2点攻击。")
		_expect(health_value != null and health_value.text == "3", "军阵牌右下角没有显示3点生命。")
		if attack_value != null and health_value != null:
			_expect(
				attack_value.global_position.x < health_value.global_position.x,
				"军阵牌没有采用左攻右血布局。"
			)
		_expect(state_value != null and state_value.text.contains("沉睡"), "刚入场军团没有显示沉睡状态。")
		if art_frame != null and player_slot != null:
			_expect(
				art_frame.size.x >= player_slot.size.x - 12.0,
				"军阵牌没有把插画扩展到完整牌框。"
			)

	main._show_battle_detail(main._card_detail(main.repository.get_item("cards", "jun_bing"), 2))
	await process_frame
	_expect(_find_label_contains(main.battle_detail_host, "军") != null, "详情面板没有显示军团类型纹章。")
	_expect(_find_label_contains(main.battle_detail_host, "普通 · 军团牌") != null, "详情卡面没有显示品质和类型栏。")
	var detail_art := _find_texture_rect(main.battle_detail_host, "CardArt_jun_bing")
	_expect(detail_art != null and detail_art.texture != null, "战斗详情大卡没有显示对应正式卡图。")
	if detail_art != null:
		_expect(detail_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "战斗详情卡图发生裁切。")

	main.battle.hand = ["jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing"]
	main.battle.orders = 20
	main.show_battle_screen()
	await process_frame
	await process_frame
	var fan := _find_control(main, "BattleHandFan")
	_expect(fan != null and fan.get_child_count() == 10, "十张手牌没有全部进入叠排容器。")
	if fan != null and fan.get_child_count() >= 2:
		var first_card := fan.get_child(0) as Control
		var second_card := fan.get_child(1) as Control
		_expect(second_card.position.x - first_card.position.x < first_card.size.x, "十张手牌没有动态重叠。")
		_expect(first_card.position.x >= 0.0, "最左手牌越出手牌容器。")
		_expect(second_card.position.x + second_card.size.x <= fan.size.x + 1.0, "手牌叠排越出容器。")
		var base_position := first_card.position
		var base_rotation := first_card.rotation
		_expect(absf(base_rotation) > 0.01, "叠排手牌缺少轻微扇形角度。")
		fan.call("focus_card", first_card)
		await create_timer(0.2).timeout
		_expect(first_card.scale.x >= 1.29, "悬停手牌没有放大至约1.3倍。")
		_expect(first_card.position.y <= base_position.y - 65.0, "悬停手牌没有上移约70像素。")
		_expect(first_card.z_index >= 1000, "悬停手牌没有提升到最上层。")
		_expect(absf(first_card.rotation) < 0.01, "悬停手牌没有自动摆正。")
		fan.call("release_card", first_card)
		await create_timer(0.2).timeout
		_expect(first_card.scale.is_equal_approx(Vector2.ONE), "离开悬停后手牌没有恢复原尺寸。")
		_expect(is_equal_approx(first_card.rotation, base_rotation), "离开悬停后手牌没有恢复扇形角度。")

	root.size = Vector2i(1600, 900)
	main.show_battle_screen()
	await process_frame
	await process_frame
	_expect(_visible_buttons_fit_viewport(main), "1600x900 战斗界面存在越界按钮。")
	root.size = Vector2i(1280, 720)
	main.battle.hand = ["jun_bing"]
	main.show_battle_screen()
	await process_frame

	var crossbow: Dictionary = main.battle._make_player_unit(
		main.repository.get_item("cards", "qiang_nu_shou")
	)
	crossbow["sleeping"] = false
	crossbow["attacks_remaining"] = 1
	crossbow["attack"] = 3
	crossbow["health"] = 2
	main.battle.player_rear[0] = crossbow
	main.battle.enemy_front[0] = _enemy_unit("黄巾刀盾", 2, 6, "huangjin_shield")
	main.show_battle_screen()
	await process_frame
	var rear_source := _find_drop_target(main, "player_rear:0")
	var enemy_target := _find_drop_target(main, "enemy_front:0")
	var rear_art := _find_texture_rect(main, "BattleUnitArt_player_rear_0")
	var rear_attack := _find_label(main, "UnitAttack_player_rear_0")
	var rear_health := _find_label(main, "UnitHealth_player_rear_0")
	var rear_state := _find_label(main, "UnitState_player_rear_0")
	_expect(rear_source != null, "后援槽没有生成拖拽源。")
	_expect(enemy_target != null, "敌方前军没有生成拖拽目标。")
	_expect(rear_art != null and rear_art.texture != null, "我方后援没有显示正式卡图。")
	_expect(rear_attack != null and rear_attack.text == "3", "攻击增益没有刷新到军阵牌。")
	_expect(rear_health != null and rear_health.text == "2", "受伤生命没有刷新到军阵牌。")
	_expect(rear_state != null and rear_state.text.contains("可攻"), "可攻击后援没有显示可攻状态。")
	if rear_attack != null:
		var buffed_attack_color := rear_attack.get_theme_color("font_color")
		_expect(buffed_attack_color.g > buffed_attack_color.r, "攻击提高后没有使用玉绿色反馈。")
	if rear_health != null:
		var damaged_health_color := rear_health.get_theme_color("font_color")
		_expect(damaged_health_color.r > damaged_health_color.g, "单位受伤后生命没有变为赤红色。")
	var enemy_face := _find_control(main, "BattleUnitFace_enemy_front_0")
	var enemy_art := _find_texture_rect(main, "BattleUnitArt_enemy_front_0")
	_expect(enemy_face != null, "正式敌军没有生成横向军阵牌。")
	_expect(enemy_art != null and enemy_art.texture != null, "正式敌军没有显示对应插画。")
	_expect(enemy_target != null and enemy_target.custom_minimum_size.y == 58.0, "敌方军阵牌没有统一为58像素高。")
	if enemy_art != null:
		_expect(enemy_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "敌军插画发生裁切。")
		_expect(enemy_art.mouse_filter == Control.MOUSE_FILTER_IGNORE, "敌军插画拦截了战场交互。")
	var enemy_art_backdrop := _find_texture_rect(main, "BattleUnitArtBackdrop_enemy_front_0")
	_expect(enemy_art_backdrop != null and enemy_art_backdrop.texture != null, "敌军军阵牌没有使用满框插画底图。")
	if enemy_art_backdrop != null:
		_expect(enemy_art_backdrop.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "敌军军阵牌底图没有填满边框。")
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

	main.battle.player_rear[0]["attack"] = 1
	main.battle.player_rear[0]["stunned"] = true
	main.battle.player_rear[0]["sleeping"] = false
	main.show_battle_screen()
	await process_frame
	var reduced_attack := _find_label(main, "UnitAttack_player_rear_0")
	var stunned_state := _find_label(main, "UnitState_player_rear_0")
	_expect(reduced_attack != null and reduced_attack.text == "1", "攻击降低没有刷新到军阵牌。")
	if reduced_attack != null:
		var reduced_attack_color := reduced_attack.get_theme_color("font_color")
		_expect(reduced_attack_color.r > reduced_attack_color.g, "攻击降低后没有使用暗红色反馈。")
	_expect(stunned_state != null and stunned_state.text == "震慑", "震慑单位没有显示震慑状态。")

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
	_expect(_find_texture_rect(main, "BattleUnitArt_player_rear_0") != null, "将魂入场后没有显示正式卡图。")
	_expect(
		_find_button(main, "郭嘉：自损2，抽1并获1军令") != null,
		"郭嘉在后援时没有显示主动技能按钮。"
	)

	main.battle.player_front[1] = main.battle._make_token_unit("临时义勇", 1, 2, "test_token")
	main.show_battle_screen()
	await process_frame
	_expect(_find_control(main, "BattleUnitFace_player_front_1") == null, "无正式卡图的Token不应生成空白军阵牌。")
	var token_slot := _find_drop_target(main, "player_front:1")
	_expect(token_slot != null and token_slot.text.contains("临时义勇"), "Token没有回退到可读的文字槽位。")

	for front_index in range(3):
		var front_unit: Dictionary = main.battle._make_player_unit(
			main.repository.get_item("cards", "jun_bing")
		)
		front_unit["sleeping"] = false
		front_unit["attacks_remaining"] = 2 if front_index == 0 else 1
		main.battle.player_front[front_index] = front_unit
	for rear_index in range(2):
		var rear_unit: Dictionary = main.battle._make_player_unit(
			main.repository.get_item("cards", "qiang_nu_shou")
		)
		rear_unit["sleeping"] = false
		rear_unit["attacks_remaining"] = 1
		main.battle.player_rear[rear_index] = rear_unit
	main.battle.hand = ["duan_bing_ling", "zheng_bei", "jun_bing", "qiang_nu_shou", "wei_wu_ling"]
	main.show_battle_screen()
	await process_frame
	await process_frame
	_expect(_count_controls_starting(main, "BattleUnitFace_player_") == 5, "我方满场时没有显示五张军阵牌。")
	var multi_state := _find_label(main, "UnitState_player_front_0")
	_expect(multi_state != null and multi_state.text == "可攻×2", "连战单位没有显示可攻击两次状态。")
	var rear_bottom := 0.0
	for rear_index in range(2):
		var occupied_rear := _find_drop_target(main, "player_rear:%d" % rear_index)
		if occupied_rear != null:
			rear_bottom = maxf(rear_bottom, occupied_rear.global_position.y + occupied_rear.size.y)
	var hand_top := _topmost_hand_card_y(main)
	_expect(hand_top == INF or rear_bottom <= hand_top + 1.0, "满场军阵牌与手牌发生重叠。")
	_expect(_visible_buttons_fit_viewport(main), "我方满场后战斗界面存在越界按钮。")
	root.size = Vector2i(1600, 900)
	main.show_battle_screen()
	await process_frame
	await process_frame
	_expect(_count_controls_starting(main, "BattleUnitFace_player_") == 5, "1600×900满场军阵牌数量错误。")
	_expect(_visible_buttons_fit_viewport(main), "1600×900满场军阵牌存在越界按钮。")
	root.size = Vector2i(1280, 720)
	main.show_battle_screen()
	await process_frame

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


func _find_label(root_node: Node, node_name: String) -> Label:
	for node in _all_descendants(root_node):
		if node is Label and node.name == node_name:
			return node as Label
	return null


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


func _count_controls_starting(root_node: Node, prefix: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Control and str(node.name).begins_with(prefix):
			count += 1
	return count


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


func _topmost_hand_card_y(root_node: Node) -> float:
	var top_y := INF
	for node in _all_descendants(root_node):
		if not node is Button:
			continue
		for child in node.get_children():
			if child is Control and str(child.name).begins_with("CardFace_"):
				top_y = minf(top_y, (node as Button).global_position.y)
				break
	return top_y


func _enemy_unit(unit_name: String, attack: int, health: int, unit_id: String = "ui_test_enemy") -> Dictionary:
	return {
		"id": unit_id,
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

extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const BattleStateScript := preload("res://game/battle_state.gd")
const CardRewardGeneratorScript := preload("res://game/card_reward_generator.gd")
const EquipmentRewardGeneratorScript := preload("res://game/equipment_reward_generator.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return
	_test_rest_resolution(repository)
	_test_equipment_rewards(repository)
	_test_equipment_battle_effects(repository)
	if failed:
		quit(1)
		return
	print("REST_EQUIPMENT_TEST_OK rest=all_qualities equipment=12 rewards=1000 battle_effects=ok")
	quit(0)


func _test_rest_resolution(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.morale = 20
	state.choice_count = 2
	state.owned_equipment_ids = ["supply_cart"]
	state.current_node_offer = [_rest_node("common")]
	state.pending_node = _rest_node("common")
	var summary := state.complete_rest("recover")
	_expect(state.morale == 34, "普通休养应恢复12军心，粮草车额外恢复2。")
	_expect(state.choice_count == 3, "修整应消耗一次选择。")
	_expect(int(summary["income"]) == 8, "第三次选择应按初始一城结算8铜钱。")
	_expect(state.current_node_offer.is_empty() and state.pending_node.is_empty(), "修整后没有清空本轮节点。")

	for quality in ["rare", "epic", "legendary"]:
		var option_state = RunStateScript.new()
		option_state.start_new(repository.get_item("leaders", "liu_bei"))
		option_state.morale = 10
		option_state.current_node_offer = [_rest_node(quality)]
		option_state.pending_node = _rest_node(quality)
		var option_summary := option_state.complete_rest("prepare")
		var expected_type := "equipment" if quality == "legendary" else "card"
		_expect(str(option_summary["reward_type"]) == expected_type, "%s整军的后续奖励类型错误。" % quality)

	var card_generator = CardRewardGeneratorScript.new(repository, 55)
	var rare_cards := card_generator.generate_from_rarities("cao_cao", ["common", "rare"])
	_expect(rare_cards.size() == 3, "稀有修整没有生成3张卡牌。")
	for card_id in rare_cards:
		_expect(
			["common", "rare"].has(str(repository.get_item("cards", str(card_id))["rarity"])),
			"稀有修整出现了普通/稀有之外的卡牌。"
		)


func _test_equipment_rewards(repository: DataRepository) -> void:
	_expect(repository.get_all("equipment").size() == 12, "装备数量必须为12。")
	var rarity_counts := {"common": 0, "rare": 0, "epic": 0, "legendary": 0}
	var generator = EquipmentRewardGeneratorScript.new(repository, 199)
	for sample in range(1000):
		var offer := generator.generate(["old_war_banner"])
		_expect(offer.size() == 3, "装备奖励没有生成3个候选。")
		var unique := {}
		for equipment_id_value in offer:
			var equipment_id := str(equipment_id_value)
			_expect(equipment_id != "old_war_banner", "装备奖励出现已拥有装备。")
			unique[equipment_id] = true
			var rarity := str(repository.get_item("equipment", equipment_id)["rarity"])
			rarity_counts[rarity] = int(rarity_counts[rarity]) + 1
		_expect(unique.size() == offer.size(), "同一次装备奖励出现重复ID。")
	_expect(int(rarity_counts["epic"]) > int(rarity_counts["common"]), "传奇装备池应更偏向史诗装备。")
	_expect(int(rarity_counts["legendary"]) > 0, "传奇修整必须有机会出现传奇装备。")

	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.set_pending_equipment_reward(["red_hare", "seven_star_sword", "dilu"])
	var restored = RunStateScript.new()
	_expect(restored.load_from_dict(state.to_dict(), repository), "装备奖励无法通过存档恢复。")
	_expect(restored.claim_equipment_reward("dilu"), "无法领取装备奖励。")
	_expect(restored.owned_equipment_ids == ["dilu"], "装备领取后没有进入收藏。")


func _test_equipment_battle_effects(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.owned_equipment_ids = [
		"old_war_banner",
		"iron_scale_armor",
		"red_hare",
		"seven_star_sword",
		"baggage_seal",
		"heaven_reliant_sword",
		"black_iron_armor",
		"dilu",
		"mengde_new_book",
		"taiping_talisman",
	]
	var battle = BattleStateScript.new(repository, 301)
	battle.start_common_siege(state, _siege_node())
	_expect(battle.momentum == 1, "旧军旗没有在战斗开始时令战势+1。")
	_expect(battle.orders == 6, "赤兔马、曹操被动与倚天剑开局军令联动不正确。")
	_expect(battle.hand.size() == 6, "倚天剑没有在首次战势提高时抽1。")

	battle.hand = ["jun_bing", "duan_bing_ling"]
	battle.orders = 10
	_expect(battle.play_card(0, "player_front:0"), "装备测试军团无法打出。")
	_expect(int(battle.player_front[0]["health"]) == 4, "铁札甲没有强化第一名前军。")
	battle.enemy_front[0] = _enemy_unit("测试军", 1, 4)
	var tactic_index: int = battle.hand.find("duan_bing_ling")
	_expect(battle.play_card(tactic_index, "enemy_front:0"), "装备测试计策无法打出。")
	_expect(battle.enemy_front[0] == null, "七星剑没有让短兵令造成4点伤害。")
	_expect(battle.pending_choice == "foresight", "孟德新书没有在首次计策后触发预见。")

	battle.resolve_foresight(true)
	battle.enemy_front[0] = _enemy_unit("试锋军", 1, 3)
	battle.player_front[0]["sleeping"] = false
	battle.player_front[0]["attacks_remaining"] = 1
	battle.player_attack(0, "enemy_front:0")
	_expect(battle.player_front[0]["keywords"].has("guard"), "玄铁重甲没有在首次受伤时赋予护卫。")

	battle.orders = 1
	battle.planned_enemy_action = {"action": "wait", "text": "整备"}
	battle.end_player_turn(state)
	_expect(battle.first_store_cycle_triggered, "辎重印没有在首次蓄势时登记下回合额外抽1。")
	if battle.pending_choice == "press":
		battle.resolve_press_choice("order")
	_expect(battle.can_retreat(), "持有未使用的卢时不能撤退。")

	battle.player_morale = 0
	battle._check_result()
	_expect(battle.result.is_empty() and battle.player_morale == 10, "太平符没有阻止第一次失败。")
	_expect(battle.taiping_talisman_consumed, "太平符触发状态没有记录。")
	_expect(battle.retreat(), "的卢撤退没有成功。")
	var retreat_summary := state.complete_retreat(battle.player_morale)
	_expect(state.used_equipment_state.get("dilu", false), "撤退后没有永久记录的卢已使用。")
	_expect(int(retreat_summary["income"]) == 0, "第一次选择撤退不应结算城市收入。")


func _rest_node(quality: String) -> Dictionary:
	return {
		"offer_id": "rest-%s" % quality,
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


func _siege_node() -> Dictionary:
	return {
		"offer_id": "equipment-siege",
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "装备测试",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "guandu",
	}


func _enemy_unit(unit_name: String, attack: int, health: int) -> Dictionary:
	return {
		"id": "test",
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
	}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const BattleStateScript := preload("res://game/battle_state.gd")
const CardRewardGeneratorScript := preload("res://game/card_reward_generator.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return

	_test_reward_generation(repository)
	_test_reward_state(repository)
	_test_reward_card_effects(repository)

	if failed:
		quit(1)
		return
	print("CARD_REWARD_TEST_OK offers=1200 unique=faction_locked persistence=ok effects=ok")
	quit(0)


func _test_reward_generation(repository: DataRepository) -> void:
	var rarity_counts := {"common": 0, "rare": 0, "epic": 0}
	var offer_count := 0
	for leader_id in ["cao_cao", "liu_bei"]:
		var leader := repository.get_item("leaders", leader_id)
		var generator = CardRewardGeneratorScript.new(repository, 700 if leader_id == "cao_cao" else 701)
		for sample in range(600):
			var offer := generator.generate(1, "common", leader_id)
			offer_count += 1
			_expect(offer.size() == 3, "%s 的卡牌奖励没有生成3个候选。" % leader_id)
			var unique := {}
			for card_id_value in offer:
				var card_id := str(card_id_value)
				unique[card_id] = true
				var card := repository.get_item("cards", card_id)
				_expect(bool(card.get("collectible", false)), "奖励池出现不可收集卡牌：%s。" % card_id)
				_expect(
					["neutral", str(leader["faction"])].has(str(card["faction"])),
					"奖励池出现其他阵营卡牌：%s。" % card_id
				)
				var rarity := str(card["rarity"])
				rarity_counts[rarity] = int(rarity_counts.get(rarity, 0)) + 1
			_expect(unique.size() == offer.size(), "同一次卡牌奖励出现重复ID。")
	_expect(offer_count == 1200, "奖励抽样次数不正确。")
	_expect(int(rarity_counts["common"]) > int(rarity_counts["rare"]), "普通节点的普通卡占比应高于稀有卡。")
	_expect(int(rarity_counts["rare"]) > int(rarity_counts["epic"]), "普通节点的稀有卡占比应高于史诗卡。")
	_expect(int(rarity_counts["epic"]) > 0, "普通节点应保留极低概率的高品质结果。")
	var destiny_generator = CardRewardGeneratorScript.new(repository, 99)
	_expect(destiny_generator.generate(1, "destiny", "cao_cao").is_empty(), "天命节点不应使用常规卡牌池。")


func _test_reward_state(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.set_pending_card_reward(["jun_bing", "qing_zhou_bing", "po_zhen_chui"])
	var restored = RunStateScript.new()
	_expect(restored.load_from_dict(state.to_dict(), repository), "待领取奖励无法通过存档恢复。")
	_expect(restored.pending_card_reward_ids == state.pending_card_reward_ids, "恢复后奖励候选发生变化。")
	var deck_size: int = restored.deck_card_ids.size()
	_expect(restored.claim_card_reward("qing_zhou_bing"), "无法领取合法候选。")
	_expect(restored.deck_card_ids.size() == deck_size + 1, "领取后卡牌没有强制进入牌组。")
	_expect(restored.deck_card_ids.back() == "qing_zhou_bing", "领取后加入了错误卡牌。")
	_expect(restored.pending_card_reward_ids.is_empty(), "领取后没有清空待处理奖励。")
	restored.set_pending_card_reward(["jun_bing", "po_zhen_chui", "fen_zhai_huo_ling"])
	_expect(restored.skip_card_reward(), "无法跳过卡牌奖励。")
	_expect(restored.deck_card_ids.size() == deck_size + 1, "跳过奖励不应改变牌组。")


func _test_reward_card_effects(repository: DataRepository) -> void:
	var run_state = RunStateScript.new()
	run_state.start_new(repository.get_item("leaders", "cao_cao"))
	var battle = BattleStateScript.new(repository, 81)
	battle.start_common_siege(run_state, _common_siege_node())
	battle.hand = ["qing_zhou_bing", "yan_zhou_qing_qi", "po_zhen_chui", "fen_zhai_huo_ling"]
	battle.orders = 10
	battle.momentum = 1

	_expect(battle.play_card(0, "player_front:0"), "青州兵无法打出。")
	_expect(int(battle.player_front[0]["health"]) == 4, "青州兵在胜势登场时没有获得+0/+1。")
	_expect(battle.play_card(0, "player_front:1"), "兖州轻骑无法打出。")
	battle.player_front[1]["sleeping"] = false
	battle.player_front[1]["attacks_remaining"] = 1
	battle.enemy_front[0] = _enemy_unit("测试守军", 0, 2)
	var defense_before: int = battle.enemy_defense
	_expect(battle.player_attack(1, "enemy_front:0"), "兖州轻骑无法攻击。")
	_expect(battle.enemy_defense == defense_before - 1, "兖州轻骑击杀前军后没有触发破阵1。")

	battle.enemy_front[0] = _enemy_unit("测试甲", 0, 4)
	defense_before = battle.enemy_defense
	var hammer_index: int = battle.hand.find("po_zhen_chui")
	_expect(battle.play_card(hammer_index, "enemy_front:0"), "破阵槌无法打出。")
	_expect(battle.enemy_defense == defense_before - 2, "破阵槌击杀后没有冲击2点城防。")

	battle.enemy_front[0] = _enemy_unit("测试乙", 0, 3)
	battle.enemy_front[1] = _enemy_unit("测试丙", 0, 3)
	var fire_index: int = battle.hand.find("fen_zhai_huo_ling")
	var orders_before: int = battle.orders
	_expect(battle.play_card(fire_index, "none"), "焚寨火令无法打出。")
	_expect(battle.enemy_front[0] == null and battle.enemy_front[1] == null, "焚寨火令没有清除3血前军。")
	_expect(battle.orders == orders_before - 2, "焚寨火令应消耗3军令并因击杀返还1军令。")

	var shu_state = RunStateScript.new()
	shu_state.start_new(repository.get_item("leaders", "liu_bei"))
	var shu_battle = BattleStateScript.new(repository, 82)
	shu_battle.start_common_siege(shu_state, _common_siege_node())
	shu_battle.hand = ["zhuo_jun_xiang_yong", "bai_er_bing", "han_shi_yi_jun"]
	shu_battle.orders = 10
	shu_battle.momentum = -1
	shu_battle.player_front[0] = _friendly_unit("民兵", 1, 1)
	_expect(shu_battle.play_card(0, "player_front:1"), "涿郡乡勇无法打出。")
	_expect(shu_battle.player_front[1]["keywords"].has("guard"), "涿郡乡勇有同袍时没有获得护卫。")
	_expect(shu_battle.play_card(0, "player_front:2"), "白毦兵无法打出。")
	_expect(_unit_count(shu_battle.player_front) == 3, "前军已满时白毦兵不应额外覆盖单位。")
	shu_battle.player_front[0] = null
	_expect(shu_battle.play_card(0, "player_front:0"), "汉室义军无法打出。")
	shu_battle.player_morale = 10
	shu_battle.player_front[0]["health"] = 0
	shu_battle._collect_dead_units()
	_expect(shu_battle.player_morale == 14, "汉室义军阵亡时没有恢复4军心。")


func _common_siege_node() -> Dictionary:
	return {
		"offer_id": "reward-test",
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "奖励测试",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "guandu",
	}


func _enemy_unit(unit_name: String, attack: int, health: int) -> Dictionary:
	return {
		"id": "test_enemy",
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


func _friendly_unit(unit_name: String, attack: int, health: int) -> Dictionary:
	var unit := _enemy_unit(unit_name, attack, health)
	unit["id"] = "test_friendly"
	return unit


func _unit_count(slots: Array) -> int:
	var count := 0
	for unit in slots:
		if unit != null:
			count += 1
	return count


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

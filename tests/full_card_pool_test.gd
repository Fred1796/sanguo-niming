extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const BattleStateScript := preload("res://game/battle_state.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return

	_test_catalog(repository)
	_test_formations_and_rear_units(repository)
	_test_faction_engines(repository)
	_test_soul_signatures(repository)

	if failed:
		quit(1)
		return
	print("FULL_CARD_POOL_TEST_OK cards=60 effects=covered formations=ok rear=ok souls=ok")
	quit(0)


func _test_catalog(repository: DataRepository) -> void:
	var cards := repository.get_all("cards")
	_expect(cards.size() == 60, "完整卡池应为60张，含8张觉醒领袖天命牌。")
	var collectible_count := 0
	var ids := {}
	var battle_source := FileAccess.get_file_as_string("res://game/battle_state.gd")
	for card in cards:
		var card_id := str(card["id"])
		_expect(not ids.has(card_id), "卡牌ID重复：%s。" % card_id)
		ids[card_id] = true
		if bool(card["collectible"]):
			collectible_count += 1
		var effect_id := str(card["effect_id"])
		if not ["none", "unit_guard"].has(effect_id):
			_expect(
				battle_source.contains("\"%s\"" % effect_id),
				"卡牌效果尚未接入战斗脚本：%s / %s。" % [card_id, effect_id]
			)
	for soul in repository.get_all("souls"):
		var effect_id := str(soul["effect_id"])
		_expect(
			battle_source.contains("\"%s\"" % effect_id),
			"将魂效果尚未接入战斗脚本：%s / %s。" % [soul["id"], effect_id]
		)
	_expect(collectible_count == 44, "可收集非觉醒卡牌应为44张。")


func _test_formations_and_rear_units(repository: DataRepository) -> void:
	var battle = _make_battle(repository, "cao_cao")
	battle.hand = ["ba_men_jin_suo_zhen", "tao_yuan_tong_xin_zhen"]
	battle.orders = 10
	_expect(battle.play_card(0, "none"), "八门金锁阵无法打出。")
	_expect(str(battle.player_formation.get("id", "")) == "ba_men_jin_suo_zhen", "阵法没有进入阵法槽。")
	_expect(battle.play_card(0, "none"), "桃园同心阵无法替换阵法。")
	_expect(str(battle.player_formation.get("id", "")) == "tao_yuan_tong_xin_zhen", "新阵法没有替换旧阵法。")
	_expect(battle.discard_pile.has("ba_men_jin_suo_zhen"), "被替换阵法没有进入弃牌堆。")

	battle = _make_battle(repository, "cao_cao")
	battle.hand = ["qiang_nu_shou"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("试阵军", 4, 8)
	_expect(battle.play_card(0, "player_rear:0"), "强弩手无法进入后援位。")
	battle.player_rear[0]["sleeping"] = false
	battle.player_rear[0]["attacks_remaining"] = 1
	var health_before := int(battle.player_rear[0]["health"])
	_expect(
		battle.get_unit_attack_targets("player_rear", 0).has("enemy_front:0"),
		"远射后援不能选择敌方前军。"
	)
	_expect(battle.player_unit_attack("player_rear", 0, "enemy_front:0"), "远射攻击执行失败。")
	_expect(int(battle.player_rear[0]["health"]) == health_before, "远射攻击不应受到反击。")

	battle = _make_battle(repository, "cao_cao")
	battle.hand = ["xiao_shi_chi_hou"]
	battle.orders = 10
	_expect(battle.play_card(0, "player_front:0"), "后援牌不能放到前军挡伤害。")
	battle.player_front[0]["sleeping"] = false
	battle.player_front[0]["attacks_remaining"] = 1
	_expect(
		battle.get_unit_attack_targets("player_front", 0).is_empty(),
		"放在前军的后援牌不应能够攻击。"
	)


func _test_faction_engines(repository: DataRepository) -> void:
	var cao = _make_battle(repository, "cao_cao")
	cao.hand = ["jun_tun_gong_bing"]
	cao.orders = 10
	_expect(cao.play_card(0, "player_front:0"), "军屯工兵无法打出。")
	_expect(cao.momentum == 1, "军屯工兵登场没有令战势+1。")

	cao.hand = ["bing_gui_shen_su", "jun_bing"]
	cao.orders = 10
	_expect(cao.play_card(0, "none"), "兵贵神速无法打出。")
	_expect(cao.get_card_cost(0) == 0, "兵贵神速没有使下一张单位牌费用变为0。")
	_expect(cao.play_card(0, "player_front:1"), "零费军团无法打出。")
	_expect(not bool(cao.player_front[1]["sleeping"]), "兵贵神速没有赋予突击。")

	cao.hand = ["bing_gui_shen_su", "xiahou_dun", "jun_bing"]
	cao.orders = 10
	_expect(cao.play_card(0, "none"), "兵贵神速无法再次打出。")
	_expect(cao.get_card_cost(0) == 0, "兵贵神速没有使下一张将魂费用变为0。")
	_expect(cao.play_card(0, "player_front:2"), "零费将魂无法打出。")
	_expect(not bool(cao.player_front[2]["sleeping"]), "兵贵神速没有赋予将魂突击。")
	_expect(cao.get_card_cost(0) == 1, "将魂打出后没有消耗兵贵神速的下一张单位牌减费。")

	cao.hand = ["xie_tian_zi_ling", "xiahou_dun"]
	cao.orders = 10
	_expect(cao.play_card(0, "none"), "挟天子令无法打出。")
	_expect(cao.get_card_cost(0) == 3, "挟天子令没有使本回合将魂费用-1。")

	var liu = _make_battle(repository, "liu_bei")
	liu.hand = ["zhuge_liang", "ju_yi"]
	liu.orders = 10
	_expect(liu.play_card(0, "player_rear:0"), "诸葛亮无法进入后援。")
	_expect(liu.play_card(0, "none"), "举义无法打出。")
	_expect(
		liu.player_front[0] != null
		and int(liu.player_front[0]["attack"]) == 2
		and int(liu.player_front[0]["health"]) == 2,
		"诸葛亮没有强化本回合首名民兵。"
	)

	liu = _make_battle(repository, "liu_bei")
	liu.momentum = -3
	liu.hand = ["han_shi_bu_jue"]
	liu.orders = 10
	_expect(liu.play_card(0, "none"), "汉室不绝无法打出。")
	_expect(_unit_count(liu.player_front) == 3, "汉室不绝没有填满前军。")
	_expect(int(liu.player_front[0]["attack"]) == 2, "死局下汉室不绝应召唤2/2民兵。")


func _test_soul_signatures(repository: DataRepository) -> void:
	var battle = _make_battle(repository, "cao_cao")
	battle.player_front[0] = _player_soul(repository, "xiahou_dun")
	battle._apply_player_unit_damage(battle.player_front[0], 5)
	_expect(battle.momentum == 1, "夏侯惇首次受伤没有令战势+1。")
	_expect(int(battle.player_front[0]["attack"]) == 7, "夏侯惇降至半血没有获得+2攻击。")

	battle = _make_battle(repository, "cao_cao")
	battle.player_front[0] = _player_soul(repository, "dian_wei")
	battle.enemy_front[0] = _enemy_unit("黄巾力士", 3, 5)
	battle.player_front[0]["health"] = 0
	battle._collect_dead_units()
	_expect(int(battle.enemy_front[0]["health"]) == 2, "典韦阵亡没有对敌方前军造成3点伤害。")
	_expect(battle.extra_next_orders == 1, "典韦阵亡没有蓄势1。")

	battle = _make_battle(repository, "liu_bei")
	battle.hand = ["zhao_yun"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("试阵军", 0, 1)
	_expect(battle.play_card(0, "player_front:0"), "赵云无法打出。")
	battle.player_front[0]["sleeping"] = false
	battle.player_front[0]["attacks_remaining"] = 1
	_expect(battle.player_attack(0, "enemy_front:0"), "赵云无法完成击杀。")
	_expect(battle.hand.has("zhao_yun"), "赵云首次击杀后没有返回手牌。")
	var zhao_index: int = battle.hand.find("zhao_yun")
	_expect(battle.get_card_cost(zhao_index) == 2, "返回手牌的赵云费用没有-2。")

	battle = _make_battle(repository, "cao_cao")
	battle.player_rear[0] = _player_soul(repository, "guo_jia")
	var orders_before: int = battle.orders
	var hand_before: int = battle.hand.size()
	_expect(battle.use_guo_jia_active(0), "郭嘉主动效果无法使用。")
	_expect(battle.orders == orders_before + 1, "郭嘉主动没有获得1军令。")
	_expect(battle.hand.size() == hand_before + 1, "郭嘉主动没有抽1。")
	_expect(not battle.use_guo_jia_active(0), "郭嘉主动同回合不应重复使用。")


func _make_battle(repository: DataRepository, leader_id: String) -> BattleState:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", leader_id))
	var battle = BattleStateScript.new(repository, 404)
	battle.start_common_siege(state, _siege_node())
	return battle


func _player_soul(repository: DataRepository, soul_id: String) -> Dictionary:
	var soul := repository.get_item("souls", soul_id)
	return {
		"id": soul_id,
		"card_id": soul_id,
		"card_type": "soul",
		"name": soul["name"],
		"attack": int(soul["attack"]),
		"health": int(soul["health"]),
		"max_health": int(soul["health"]),
		"keywords": soul.get("keywords", []).duplicate(true),
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 1,
		"breach": 0,
		"effect_id": soul["effect_id"],
		"rush_locked": false,
		"rear_disabled": false,
		"extra_attacks": 0,
		"temporary_breach": 0,
		"shield_once": false,
		"stunned": false,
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
		"stunned": false,
	}


func _unit_count(slots: Array) -> int:
	var count := 0
	for unit in slots:
		if unit != null:
			count += 1
	return count


func _siege_node() -> Dictionary:
	return {
		"offer_id": "full-card-pool-test",
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "黄巾围寨",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "guandu",
	}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

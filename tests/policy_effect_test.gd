extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const BattleStateScript := preload("res://game/battle_state.gd")
const ShopGeneratorScript := preload("res://game/shop_generator.gd")
const EquipmentRewardGeneratorScript := preload("res://game/equipment_reward_generator.gd")
const RecruitGeneratorScript := preload("res://game/recruit_generator.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return

	_test_policy_data_and_economy(repository)
	_test_policy_generators(repository)
	_test_policy_battle_hooks(repository)

	if failed:
		quit(1)
		return
	print("POLICY_EFFECT_TEST_OK economy generators battle_hooks=ok")
	quit(0)


func _test_policy_data_and_economy(repository: DataRepository) -> void:
	_expect(repository.get_all("policies").size() == 10, "第一版应有10个国策。")
	var run_state := _new_run(repository)
	run_state.owned_policy_ids = ["tuntian_system", "command_emperor"]
	run_state.owned_city_ids = _first_city_ids(repository, 6)
	run_state.choice_count = 2
	run_state.pending_node = _rest_node()
	var copper_before := run_state.copper
	var result := run_state.complete_rest("prepare")
	_expect(int(result.get("income", 0)) == 84, "屯田制应让6城收入从48提高到84。")
	_expect(run_state.copper == copper_before + 10 + 84, "屯田制收入没有进入铜钱。")
	run_state.delete_count = 1
	_expect(run_state.shop_delete_price() == 64, "挟天子应降低删牌价格。")


func _test_policy_generators(repository: DataRepository) -> void:
	var shop_generator = ShopGeneratorScript.new(repository, 20)
	var shop := shop_generator.generate("legendary", "cao_cao", [], [], ["command_emperor"])
	_expect(shop.get("items", []).size() >= 6, "挟天子商店应额外展示商品。")
	for item in shop.get("items", []):
		_expect(int(item.get("price", 0)) <= int(item.get("base_price", 0)), "挟天子商品价格不应高于原价。")

	var equipment_generator = EquipmentRewardGeneratorScript.new(repository, 21)
	var equipment_ids := equipment_generator.generate([], 3, ["open_armory"])
	_expect(equipment_ids.size() == 4, "武库开府应让装备奖励额外展示1件。")

	var recruit_generator = RecruitGeneratorScript.new(repository, 22)
	var seen_legendary := false
	for sample_index in range(120):
		for option in recruit_generator.generate("common", "cao_cao", [], 3, ["talent_hall"]):
			if str(option.get("kind", "")) == "soul":
				seen_legendary = true
				break
		if seen_legendary:
			break
	_expect(seen_legendary, "招贤馆应提高普通招募中出现传奇将魂的机会。")


func _test_policy_battle_hooks(repository: DataRepository) -> void:
	_test_vanguard_and_prefecture(repository)
	_test_gaze_reverse_banner_and_formation(repository)


func _test_vanguard_and_prefecture(repository: DataRepository) -> void:
	var run_state := _new_run(repository)
	run_state.owned_policy_ids = ["vanguard_order", "prefecture_defense"]
	run_state.owned_city_ids = _first_city_ids(repository, 8)
	run_state.morale = 50
	var battle = BattleStateScript.new(repository, 30)
	battle.start_common_siege(run_state, _siege_node())
	_expect(battle.player_morale == 56, "州郡联防应按8城恢复6军心。")
	battle.hand = ["xin_mu_bu_zu"]
	battle.orders = 3
	_expect(battle.get_card_cost(0) == 0, "先登军令应使第一张单位牌费用-1。")
	_expect(battle.play_card(0, "player_front:0"), "无法打出测试军团。")
	_expect(battle.orders == 3, "先登军令减费后不应消耗军令。")
	_expect(not bool(battle.player_front[0].get("sleeping", true)), "先登军令应赋予突击。")
	_expect(int(battle.player_front[0].get("health", 0)) == 4, "州郡联防应让本场第一名前军+0/+2。")

	battle = BattleStateScript.new(repository, 30)
	battle.start_common_siege(run_state, _siege_node())
	battle.hand = ["xiahou_dun"]
	battle.orders = 3
	_expect(battle.get_card_cost(0) == 3, "先登军令应使第一张将魂费用-1。")
	_expect(battle.play_card(0, "player_front:0"), "先登军令减费后无法打出将魂。")
	_expect(battle.orders == 0, "将魂应按先登军令减费后消耗3军令。")
	_expect(not bool(battle.player_front[0].get("sleeping", true)), "先登军令应赋予将魂突击。")


func _test_gaze_reverse_banner_and_formation(repository: DataRepository) -> void:
	var run_state := _new_run(repository)
	run_state.owned_policy_ids = [
		"investiture_altar",
		"reverse_fate_edict",
		"myriad_soul_banner",
		"break_yellow_heaven",
	]
	run_state.gaze = 50
	run_state.morale = 50
	var battle = BattleStateScript.new(repository, 31)
	battle.start_common_siege(run_state, _siege_node())
	_expect(battle.battle_gaze == 25, "封神台应让注视压力档位降低1档。")

	battle.momentum = -3
	battle.orders = 0
	var morale_before: int = battle.player_morale
	battle._change_momentum(1)
	_expect(battle.momentum == -2, "测试战势没有从死局回升。")
	_expect(battle.orders >= 2, "逆命诏应在基础逆命外额外获得1军令。")
	_expect(battle.player_morale >= morale_before + 3, "逆命诏应恢复军心。")

	battle.player_front[0] = _player_soul_unit()
	battle.player_front[0]["health"] = 0
	var orders_before: int = battle.orders
	battle._collect_dead_units()
	_expect(battle.fallen_souls.has("xiahou_dun"), "阵亡将魂应进入战殁区。")
	_expect(battle.orders == orders_before + 1, "万魂幡应在将魂阵亡时获得1军令。")

	var formation_battle = BattleStateScript.new(repository, 32)
	formation_battle.start_common_siege(run_state, _siege_node())
	formation_battle.player_front[0] = _fat_front_unit()
	formation_battle.end_player_turn(run_state)
	formation_battle.end_player_turn(run_state)
	_expect(formation_battle.enemy_formation.is_empty(), "破黄天令应摧毁第一次敌方阵法。")
	_expect(formation_battle.blocked_enemy_formations.has("huangtian_war_drum"), "破黄天令应封锁同名阵法。")
	_expect(formation_battle.orders >= 6, "破黄天令应让下一我方回合获得临时军令。")


func _new_run(repository: DataRepository) -> RunState:
	var run_state = RunStateScript.new()
	run_state.start_new(repository.get_item("leaders", "cao_cao"))
	return run_state


func _first_city_ids(repository: DataRepository, count: int) -> Array:
	var result := []
	for city in repository.get_all("cities"):
		if result.size() >= count:
			break
		result.append(str(city.get("id", "")))
	return result


func _rest_node() -> Dictionary:
	return {
		"offer_id": "policy-rest",
		"slot": "management",
		"node_id": "rest",
		"type": "rest",
		"quality": "common",
		"target_city_id": "",
	}


func _siege_node() -> Dictionary:
	return {
		"offer_id": "policy-siege",
		"slot": "advance",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "测试攻城",
		"target_city_id": "guandu",
	}


func _player_soul_unit() -> Dictionary:
	return {
		"id": "xiahou_dun",
		"card_id": "xiahou_dun",
		"card_type": "soul",
		"name": "夏侯惇",
		"attack": 5,
		"health": 9,
		"max_health": 9,
		"keywords": [],
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 1,
		"breach": 0,
		"effect_id": "soul_xiahou_dun",
	}


func _fat_front_unit() -> Dictionary:
	return {
		"id": "test_front",
		"card_id": "",
		"card_type": "token",
		"name": "试阵军",
		"attack": 0,
		"health": 30,
		"max_health": 30,
		"keywords": [],
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 1,
		"breach": 0,
		"effect_id": "",
	}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

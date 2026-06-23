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

	_test_cao_god(repository)
	_test_cao_ghost(repository)
	_test_liu_god(repository)
	_test_liu_ghost(repository)
	_test_leader_card_replacement(repository)
	_test_awakened_leader_cards(repository)

	if failed:
		quit(1)
		return
	print("LEADER_AWAKENING_EFFECT_TEST_OK cao=god/ghost liu=god/ghost")
	quit(0)


func _test_cao_god(repository: DataRepository) -> void:
	var run_state := _new_run(repository, "cao_cao", "god")
	var battle := _battle(repository, run_state)
	_expect(battle.use_leader_active("momentum"), "曹操神觉醒主动战势分支无法使用。")
	_expect(battle.momentum == 1, "魏武应龙主动应使战势+1。")
	_expect(battle.orders == 4, "魏武应龙首次战势提高应获得1军令。")
	_expect(battle.extra_next_orders == 1, "魏武应龙主动应蓄势1。")
	_expect(battle.pending_choice == "foresight", "魏武应龙首次战势提高应预见1。")

	var pressure_battle := _battle(repository, run_state)
	pressure_battle.momentum = 3
	pressure_battle._start_player_turn()
	_expect(pressure_battle.next_corps_discount >= 1, "魏武应龙压阵应使本回合第一张单位牌费用-1。")


func _test_cao_ghost(repository: DataRepository) -> void:
	var run_state := _new_run(repository, "cao_cao", "ghost")
	var battle := _battle(repository, run_state)
	_expect(battle.use_leader_active("momentum"), "曹操鬼觉醒主动战势分支无法使用。")
	_expect(battle.momentum == 2, "吞天黑龙主动应使战势+2。")
	_expect(battle.orders == 5, "吞天黑龙首次战势提高应总计获得2军令。")
	_expect(run_state.gaze == 4, "吞天黑龙主动与首次提高战势应累计注视+4。")

	var pressure_battle := _battle(repository, run_state)
	pressure_battle.player_front[0] = _front_unit()
	pressure_battle.momentum = 3
	pressure_battle._start_player_turn()
	_expect(int(pressure_battle.player_front[0].get("breach", 0)) >= 1, "吞天黑龙压阵应给我方前军破阵1。")


func _test_liu_god(repository: DataRepository) -> void:
	var run_state := _new_run(repository, "liu_bei", "god")
	var battle := _battle(repository, run_state)
	_expect(battle.use_leader_active("support", 0), "刘备神觉醒主动无法使用。")
	_expect(battle.player_front[0] != null, "昭烈仁麟主动没有召唤义勇。")
	_expect(int(battle.player_front[0].get("attack", 0)) == 2, "昭烈仁麟主动应召唤2攻义勇。")
	_expect(int(battle.player_front[0].get("health", 0)) == 5, "昭烈仁麟主动应受到首名民兵和全体民兵生命加成。")

	var death_battle := _battle(repository, run_state)
	death_battle.player_front[0] = _front_unit()
	death_battle.player_front[0]["health"] = 0
	death_battle._collect_dead_units()
	_expect(death_battle.player_front[0] != null, "昭烈仁麟首次前军阵亡没有补民兵。")
	_expect(int(death_battle.player_front[0].get("attack", 0)) == 2, "昭烈仁麟被动应召唤2攻民兵。")


func _test_liu_ghost(repository: DataRepository) -> void:
	var run_state := _new_run(repository, "liu_bei", "ghost")
	var battle := _battle(repository, run_state)
	battle.momentum = -3
	var morale_before: int = battle.player_morale
	var orders_before: int = battle.orders
	_expect(battle.use_leader_active("support", 0), "刘备鬼觉醒主动无法使用。")
	_expect(_count_units(battle.player_front) == 2, "血誓怨麟主动应召唤两个血誓民兵。")
	_expect(battle.player_morale == morale_before - 3, "血誓怨麟主动应失去3军心。")
	_expect(battle.orders == orders_before + 1, "血誓怨麟主动在死局应额外获得1军令。")

	var death_battle := _battle(repository, run_state)
	death_battle.momentum = -3
	death_battle.player_front[0] = _militia_unit()
	death_battle.player_front[0]["health"] = 0
	var gaze_before: int = run_state.gaze
	death_battle._collect_dead_units()
	_expect(death_battle.orders == 4, "血誓怨麟死局民兵阵亡应获得1军令。")
	_expect(run_state.gaze == gaze_before + 1, "血誓怨麟死局民兵阵亡应使注视+1。")


func _test_leader_card_replacement(repository: DataRepository) -> void:
	var cao = RunStateScript.new()
	cao.start_new(repository.get_item("leaders", "cao_cao"))
	cao.deck_card_ids.erase("guan_cang_hai")
	cao.pending_boss_reward = {"phase": "awakening"}
	_expect(cao.choose_leader_awakening("god"), "曹操无法选择神觉醒。")
	_expect(cao.deck_card_ids.has("wei_wu_ling_god"), "魏武令没有替换为神觉醒版本。")
	_expect(not cao.deck_card_ids.has("wei_wu_ling"), "原版魏武令没有移除。")
	_expect(not cao.deck_card_ids.has("guan_cang_hai_god"), "已删除观沧海不应重新生成。")

	var liu = RunStateScript.new()
	liu.start_new(repository.get_item("leaders", "liu_bei"))
	liu.pending_boss_reward = {"phase": "awakening"}
	_expect(liu.choose_leader_awakening("ghost"), "刘备无法选择鬼觉醒。")
	_expect(liu.deck_card_ids.has("ren_de_ling_ghost"), "仁德令没有替换为鬼觉醒版本。")
	_expect(liu.deck_card_ids.has("tao_yuan_zhi_ghost"), "桃园志没有替换为鬼觉醒版本。")


func _test_awakened_leader_cards(repository: DataRepository) -> void:
	var cao = _battle(repository, _new_run(repository, "cao_cao", "god"))
	cao.hand = ["wei_wu_ling_god"]
	cao.orders = 10
	cao.momentum = 2
	_expect(cao.play_card(0, "none"), "魏武令·神无法打出。")
	_expect(cao.momentum == 3, "魏武令·神应使战势进入压阵。")
	_expect(cao.pending_choice == "foresight", "魏武令·神应触发预见。")

	cao = _battle(repository, _new_run(repository, "cao_cao", "ghost"))
	cao.hand = ["guan_cang_hai_ghost"]
	cao.orders = 10
	cao.momentum = 1
	var morale_before: int = cao.player_morale
	_expect(cao.play_card(0, "none"), "观沧海·鬼无法打出。")
	_expect(cao.hand.size() >= 2, "观沧海·鬼应抽2。")
	_expect(cao.player_morale == morale_before - 2, "观沧海·鬼应失去2军心。")
	_expect(cao.next_corps_discount >= 2, "观沧海·鬼胜势下应使下一张单位牌费用-2。")

	var liu = _battle(repository, _new_run(repository, "liu_bei", "god"))
	liu.hand = ["ren_de_ling_god"]
	liu.orders = 10
	liu.player_morale = 10
	_expect(liu.play_card(0, "none"), "仁德令·神无法打出。")
	_expect(liu.player_morale == 15, "仁德令·神应恢复5军心。")
	_expect(liu.player_front[0] != null and int(liu.player_front[0]["attack"]) == 2, "仁德令·神应召唤2/2民兵。")

	liu = _battle(repository, _new_run(repository, "liu_bei", "ghost"))
	liu.player_front[0] = _militia_unit()
	liu.hand = ["tao_yuan_zhi_ghost"]
	liu.orders = 10
	var hand_before: int = liu.hand.size()
	var gaze_before: int = liu.run_state_ref.gaze
	_expect(liu.play_card(0, "player_front:0"), "桃园志·鬼无法打出。")
	_expect(int(liu.player_front[0]["attack"]) == 3, "桃园志·鬼应使目标攻击+2。")
	_expect(liu.run_state_ref.gaze == gaze_before + 1, "桃园志·鬼应使天道注视+1。")
	liu.player_front[0]["health"] = 0
	liu._collect_dead_units()
	_expect(liu.hand.size() >= hand_before + 1, "桃园志·鬼标记单位阵亡后应抽2。")


func _new_run(repository: DataRepository, leader_id: String, awakening: String) -> RunState:
	var run_state = RunStateScript.new()
	run_state.start_new(repository.get_item("leaders", leader_id))
	run_state.leader_awakening = awakening
	return run_state


func _battle(repository: DataRepository, run_state: RunState) -> BattleState:
	var battle = BattleStateScript.new(repository, 880)
	battle.start_common_siege(run_state, _siege_node())
	return battle


func _siege_node() -> Dictionary:
	return {
		"offer_id": "awakening-test",
		"slot": "advance",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "测试攻城",
		"target_city_id": "guandu",
	}


func _front_unit() -> Dictionary:
	return {
		"id": "test_front",
		"card_id": "",
		"card_type": "token",
		"name": "试阵军",
		"attack": 1,
		"health": 3,
		"max_health": 3,
		"keywords": [],
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 1,
		"breach": 0,
		"effect_id": "",
		"temporary_breach": 0,
	}


func _militia_unit() -> Dictionary:
	var unit := _front_unit()
	unit["name"] = "民兵"
	unit["token_kind"] = "militia"
	return unit


func _count_units(slots: Array) -> int:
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

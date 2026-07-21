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

	_test_core_rules(repository)
	_test_automated_battles(repository)

	if failed:
		quit(1)
		return
	print("BATTLE_TEST_OK rules=ok automated_battles=20 resolution=ok")
	quit(0)


func _test_core_rules(repository: DataRepository) -> void:
	var run_state = RunStateScript.new()
	run_state.start_new(repository.get_item("leaders", "cao_cao"))
	var node := _common_siege_node("guandu")
	var battle = BattleStateScript.new(repository, 17)
	battle.start_common_siege(run_state, node)

	_expect(battle.hand.size() == 5, "起手牌必须为5张。")
	_expect(battle.orders == 3, "首回合基础军令必须为3。")
	_expect(battle.enemy_defense == 24, "第一阶段普通攻城城防必须为24。")
	_expect(battle.enemy_front == [null, null, null], "普通攻城不应有初始单位。")
	var initial_stats := battle.battle_summary()
	_expect(int(initial_stats.get("starting_morale", 0)) == run_state.max_morale, "战斗统计初始军心不正确。")
	_expect(int(initial_stats.get("lowest_morale", -1)) == run_state.max_morale, "战斗统计最低军心初始值不正确。")
	_expect(int(initial_stats.get("min_momentum", 99)) == 0, "战斗统计最低战势初始值不正确。")
	_expect(int(initial_stats.get("max_momentum", -99)) == 0, "战斗统计最高战势初始值不正确。")

	battle.hand = ["xin_mu_bu_zu", "chi_dun_xiang_yong", "duan_bing_ling", "zheng_bei", "wei_wu_ling"]
	battle.draw_pile = ["jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing"]
	battle.discard_pile = []
	var unit_index := _find_card_index(battle, ["xin_mu_bu_zu", "chi_dun_xiang_yong"])
	_expect(unit_index >= 0, "测试起手没有可用军团。")
	if unit_index >= 0:
		var unit_card_id := str(battle.hand[unit_index])
		var end_turn_hand_size: int = battle.hand.size() - 1
		_expect(battle.play_card(unit_index, "player_front:0"), "无法将军团打入前军位。")
		_expect(int(battle.battle_summary().get("cards_played", 0)) == 1, "战斗统计没有记录出牌数。")
		_expect(bool(battle.player_front[0]["sleeping"]), "新打出的单位必须沉睡。")
		_expect(battle.get_attack_targets(0).is_empty(), "沉睡单位不应能攻击。")
		battle.end_player_turn(run_state)
		_expect(battle.enemy_turn == 1, "敌方第一回合没有执行。")
		_expect(battle.enemy_front[0] != null, "敌方第一回合应召唤黄巾信众。")
		_expect(int(battle.battle_summary().get("enemy_summons", 0)) >= 1, "战斗统计没有记录敌方召唤。")
		_expect(not bool(battle.player_front[0]["sleeping"]), "单位到下一我方回合应解除沉睡。")
		_expect(battle.discard_pile.size() >= end_turn_hand_size, "回合结束没有弃置剩余手牌。")
		_expect(int(battle.battle_summary().get("end_turn_discards", 0)) >= end_turn_hand_size, "战斗统计没有记录回合结束弃牌。")
		_expect(not battle.discard_pile.has(unit_card_id), "已打出的军团不应因清手牌进入弃牌堆。")
		_expect(battle.hand.size() == 5, "第二个玩家回合应自然抽5张。")
		_expect(battle.hand.size() <= 10, "手牌不能超过10张。")

		var targets := battle.get_attack_targets(0)
		_expect(targets.has("enemy_front:0"), "敌方有前军时必须能够攻击前军。")
		_expect(not targets.has("enemy_defense"), "敌方有前军时不能直击城防。")
		var health_before := int(battle.player_front[0]["health"])
		battle.player_attack(0, "enemy_front:0")
		_expect(battle.enemy_front[0] == null, "2攻军团应能击杀1/2黄巾信众。")
		_expect(int(battle.battle_summary().get("enemy_units_killed", 0)) >= 1, "战斗统计没有记录击杀敌军。")
		_expect(battle.momentum == 0, "自然击杀不应立刻改变战势。")
		_expect(battle.round_situation_score > 0, "自然击杀应记录本轮战况。")
		_expect(int(battle.player_front[0]["health"]) == health_before - 1, "近战攻击应受到反击。")
		battle.end_player_turn(run_state)
		_expect(battle.momentum == 1, "敌方回合结束后的战况结算应使战势+1。")
		_expect(battle.round_situation_score == 0, "战况结算后应清空本轮战况。")

	battle.hand = ["jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing"]
	battle.draw_pile = ["jun_bing", "jun_bing"]
	var overdrawn := battle._draw_cards(2)
	_expect(overdrawn.is_empty(), "手牌已满10张时不应继续抽入手牌。")
	_expect(battle.hand.size() == 10, "手牌上限必须为10张。")
	_expect(int(battle.battle_summary().get("overdraw_discards", 0)) >= 2, "战斗统计没有记录抽牌溢出。")

	var soul_cleanup_battle = BattleStateScript.new(repository, 27)
	soul_cleanup_battle.start_common_siege(run_state, node)
	soul_cleanup_battle.hand = ["xiahou_dun"]
	soul_cleanup_battle.draw_pile = ["jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing"]
	soul_cleanup_battle.discard_pile = []
	soul_cleanup_battle.planned_enemy_action = {"action": "wait", "text": "整备"}
	soul_cleanup_battle.end_player_turn(run_state)
	_expect(soul_cleanup_battle.discard_pile.has("xiahou_dun"), "手牌中的将魂回合结束弃置后应进入弃牌堆。")
	_expect(not soul_cleanup_battle.fallen_souls.has("xiahou_dun"), "手牌弃置将魂不应进入战殁区。")

	var guard_battle = BattleStateScript.new(repository, 3)
	guard_battle.start_common_siege(run_state, node)
	guard_battle.player_front[0] = {
		"id": "guard_test",
		"card_id": "chi_dun_xiang_yong",
		"name": "持盾乡勇",
		"attack": 1,
		"health": 3,
		"max_health": 3,
		"keywords": ["guard"],
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 0,
		"breach": 0,
	}
	guard_battle.enemy_front[0] = _enemy_test_unit("黄巾信众", 1, 2)
	guard_battle.planned_enemy_action = {"action": "wait", "text": "整备"}
	guard_battle.end_player_turn(run_state)
	_expect(
		guard_battle.player_front[0] != null and int(guard_battle.player_front[0]["health"]) == 2,
		"护卫应使回合内第一次伤害-1，但正伤害最低为1。"
	)

	var defensive_breach_battle = BattleStateScript.new(repository, 4)
	defensive_breach_battle.start_common_siege(run_state, node)
	defensive_breach_battle.player_front[0] = _enemy_test_unit("我方破阵守军", 3, 3)
	defensive_breach_battle.player_front[0]["breach"] = 3
	defensive_breach_battle.enemy_front[0] = _enemy_test_unit("敌方试探军", 1, 1)
	var enemy_defense_before: int = defensive_breach_battle.enemy_defense
	defensive_breach_battle._enemy_units_attack()
	_expect(
		defensive_breach_battle.enemy_defense == enemy_defense_before,
		"防守方反击击杀敌军时不应触发我方破阵。"
	)

	var mutual_death_breach_battle = BattleStateScript.new(repository, 45)
	mutual_death_breach_battle.start_common_siege(run_state, node)
	mutual_death_breach_battle.player_front[0] = _enemy_test_unit("同归破阵军", 1, 1)
	mutual_death_breach_battle.player_front[0]["breach"] = 3
	mutual_death_breach_battle.enemy_front[0] = _enemy_test_unit("同归敌军", 1, 1)
	enemy_defense_before = mutual_death_breach_battle.enemy_defense
	mutual_death_breach_battle.player_attack(0, "enemy_front:0")
	_expect(
		mutual_death_breach_battle.enemy_defense == enemy_defense_before,
		"主动攻击者同归于尽时不应触发破阵。"
	)

	var power_battle = BattleStateScript.new(repository, 5)
	power_battle.start_common_siege(run_state, node)
	power_battle.player_front[0] = _enemy_test_unit("我方强将", 6, 8)
	power_battle.enemy_front[0] = _enemy_test_unit("敌方弱卒", 1, 1)
	power_battle.enemy_front[1] = _enemy_test_unit("敌方弱卒", 1, 1)
	power_battle.enemy_front[2] = _enemy_test_unit("敌方弱卒", 1, 1)
	power_battle._resolve_round_situation()
	_expect(power_battle.momentum == 1, "我方前军战力明显占优时，轮末应战势+1。")
	_expect(power_battle.round_situation_score == 0, "前军战力结算后应清空战况。")

	var even_battle = BattleStateScript.new(repository, 6)
	even_battle.start_common_siege(run_state, node)
	even_battle.player_front[0] = _enemy_test_unit("我方均势军", 2, 2)
	even_battle.enemy_front[0] = _enemy_test_unit("敌方均势军", 2, 2)
	even_battle._resolve_round_situation()
	_expect(even_battle.momentum == 0, "前军战力差低于阈值时战势不应变化。")

	var cao_passive_battle = BattleStateScript.new(repository, 7)
	cao_passive_battle.start_common_siege(run_state, node)
	cao_passive_battle.orders = 3
	cao_passive_battle.round_situation_score = 1
	cao_passive_battle._resolve_round_situation()
	_expect(cao_passive_battle.momentum == 1, "正战况结算应提高战势。")
	_expect(cao_passive_battle.orders == 4, "自然战况结算触发曹操首次战势提高时，应保留获得的军令。")

	var advantage_damage_battle = BattleStateScript.new(repository, 8)
	advantage_damage_battle.start_common_siege(run_state, node)
	advantage_damage_battle.momentum = 1
	advantage_damage_battle.player_front[0] = _enemy_test_unit("胜势甲", 2, 5)
	advantage_damage_battle.player_front[1] = _enemy_test_unit("胜势乙", 2, 5)
	advantage_damage_battle.enemy_front[0] = _enemy_test_unit("敌甲", 0, 6)
	advantage_damage_battle.enemy_front[1] = _enemy_test_unit("敌乙", 0, 6)
	_expect(advantage_damage_battle.player_attack(0, "enemy_front:0"), "胜势首次攻击无法执行。")
	_expect(int(advantage_damage_battle.enemy_front[0]["health"]) == 3, "胜势首次前军攻击应伤害+1。")
	_expect(advantage_damage_battle.player_attack(1, "enemy_front:1"), "胜势第二次攻击无法执行。")
	_expect(int(advantage_damage_battle.enemy_front[1]["health"]) == 4, "胜势同回合第二次前军攻击不应继续+1。")
	advantage_damage_battle._start_player_turn()
	advantage_damage_battle.enemy_front[2] = _enemy_test_unit("敌丙", 0, 6)
	_expect(advantage_damage_battle.player_attack(0, "enemy_front:2"), "胜势下回合攻击无法执行。")
	_expect(int(advantage_damage_battle.enemy_front[2]["health"]) == 3, "胜势前军攻击加伤应在下个我方回合重置。")

	var disadvantage_damage_battle = BattleStateScript.new(repository, 18)
	disadvantage_damage_battle.start_common_siege(run_state, node)
	disadvantage_damage_battle.momentum = -1
	disadvantage_damage_battle.player_front[0] = _enemy_test_unit("败势甲", 2, 5)
	disadvantage_damage_battle.player_front[1] = _enemy_test_unit("败势乙", 2, 5)
	disadvantage_damage_battle.enemy_front[0] = _enemy_test_unit("敌甲", 0, 6)
	disadvantage_damage_battle.enemy_front[1] = _enemy_test_unit("敌乙", 0, 6)
	_expect(disadvantage_damage_battle.player_attack(0, "enemy_front:0"), "败势首次攻击无法执行。")
	_expect(int(disadvantage_damage_battle.enemy_front[0]["health"]) == 5, "败势首次前军攻击应伤害-1。")
	_expect(disadvantage_damage_battle.player_attack(1, "enemy_front:1"), "败势第二次攻击无法执行。")
	_expect(int(disadvantage_damage_battle.enemy_front[1]["health"]) == 4, "败势同回合第二次前军攻击不应继续-1。")
	disadvantage_damage_battle.player_front[2] = _enemy_test_unit("败势低攻", 1, 5)
	disadvantage_damage_battle.player_front[2]["attacks_remaining"] = 1
	disadvantage_damage_battle.enemy_front[2] = _enemy_test_unit("敌丙", 0, 6)
	disadvantage_damage_battle._reset_momentum_damage_triggers()
	_expect(disadvantage_damage_battle.player_attack(2, "enemy_front:2"), "败势最低伤害测试攻击无法执行。")
	_expect(int(disadvantage_damage_battle.enemy_front[2]["health"]) == 5, "败势减伤后最低仍应造成1点伤害。")

	var disadvantage_tactic_battle = BattleStateScript.new(repository, 19)
	disadvantage_tactic_battle.start_common_siege(run_state, node)
	disadvantage_tactic_battle.momentum = -1
	disadvantage_tactic_battle.hand = ["duan_bing_ling", "duan_bing_ling"]
	disadvantage_tactic_battle.orders = 10
	disadvantage_tactic_battle.enemy_front[0] = _enemy_test_unit("计策敌甲", 0, 6)
	disadvantage_tactic_battle.enemy_front[1] = _enemy_test_unit("计策敌乙", 0, 6)
	_expect(disadvantage_tactic_battle.play_card(0, "enemy_front:0"), "败势首次计策无法打出。")
	_expect(int(disadvantage_tactic_battle.enemy_front[0]["health"]) == 2, "败势首次计策伤害应+1。")
	_expect(disadvantage_tactic_battle.play_card(0, "enemy_front:1"), "败势第二张计策无法打出。")
	_expect(int(disadvantage_tactic_battle.enemy_front[1]["health"]) == 3, "败势同回合第二次计策伤害不应继续+1。")

	var script_battle = BattleStateScript.new(repository, 9)
	script_battle.start_common_siege(run_state, node)
	script_battle.player_front[0] = {
		"id": "script_test",
		"card_id": "",
		"name": "试阵军",
		"attack": 0,
		"health": 20,
		"max_health": 20,
		"keywords": [],
		"sleeping": false,
		"attacks_remaining": 1,
		"guard_used": false,
		"age": 0,
		"breach": 0,
	}
	script_battle.end_player_turn(run_state)
	_expect(_unit_count(script_battle.enemy_front) == 1, "敌方第一回合应召唤一名黄巾信众。")
	_resolve_pending_choice(script_battle)
	script_battle.end_player_turn(run_state)
	_expect(
		str(script_battle.enemy_formation.get("id", "")) == "huangtian_war_drum",
		"敌方第二回合应布置黄天战鼓。"
	)
	var health_before_spell := int(script_battle.player_front[0]["health"])
	_resolve_pending_choice(script_battle)
	script_battle.end_player_turn(run_state)
	_expect(
		int(script_battle.player_front[0]["health"]) < health_before_spell,
		"敌方第三回合应攻击并施放符火。"
	)
	_expect(int(script_battle.battle_summary().get("enemy_spells", 0)) >= 1, "战斗统计没有记录敌方妖术。")
	_resolve_pending_choice(script_battle)
	script_battle.end_player_turn(run_state)
	_expect(_unit_count(script_battle.enemy_front) >= 2, "敌方第四回合应召唤两名竹枪队。")

	var target_battle = BattleStateScript.new(repository, 11)
	target_battle.start_common_siege(run_state, node)
	target_battle.player_front[0] = _enemy_test_unit("我方测试军", 2, 3)
	target_battle.enemy_rear[0] = _enemy_test_unit("敌方后援", 1, 2)
	var open_targets := target_battle.get_attack_targets(0)
	_expect(open_targets.has("enemy_rear:0"), "敌方前军为空时应能攻击其后援。")
	_expect(open_targets.has("enemy_defense"), "敌方前军为空时应能直击城防。")

	var ranged_battle = BattleStateScript.new(repository, 12)
	ranged_battle.start_common_siege(run_state, node)
	ranged_battle.player_rear[0] = _player_test_unit("强弩手", 2, 3, "corps", "qiang_nu_shou")
	ranged_battle.player_rear[0]["keywords"] = ["ranged"]
	ranged_battle.enemy_front[0] = _enemy_test_unit("敌方前军", 1, 2)
	ranged_battle.enemy_rear[0] = _enemy_test_unit("敌方后援", 1, 2)
	var ranged_targets := ranged_battle.get_unit_attack_targets("player_rear", 0)
	_expect(ranged_targets.has("enemy_front:0"), "后援远射应能攻击敌方前军。")
	_expect(not ranged_targets.has("enemy_defense"), "敌方前军存在时，后援远射不能直击城防。")
	_expect(not ranged_targets.has("enemy_rear:0"), "后援远射不能攻击敌方后援。")
	ranged_battle.enemy_front[0] = null
	ranged_targets = ranged_battle.get_unit_attack_targets("player_rear", 0)
	_expect(ranged_targets.has("enemy_defense"), "敌方前军为空时，后援远射应能直击城防。")
	_expect(not ranged_targets.has("enemy_rear:0"), "敌方前军为空时，后援远射仍不能攻击后援。")
	var ranged_defense_before: int = ranged_battle.enemy_defense
	_expect(ranged_battle.player_unit_attack("player_rear", 0, "enemy_defense"), "后援远射无法直击城防。")
	_expect(ranged_battle.enemy_defense == ranged_defense_before - 2, "后援远射直击城防没有造成正确伤害。")

	var store_draw_battle = BattleStateScript.new(repository, 13)
	store_draw_battle.start_common_siege(run_state, node)
	store_draw_battle.player_rear[0] = _player_test_unit("军府参军", 1, 4, "corps", "jun_fu_can_jun")
	store_draw_battle.player_rear[0]["effect_id"] = "unit_junfu_store_draw"
	store_draw_battle.stored_orders = 1
	store_draw_battle.hand = []
	store_draw_battle.draw_pile = ["jun_bing"]
	store_draw_battle._trigger_player_end_turn_effects()
	_expect(store_draw_battle.hand.is_empty(), "蓄势抽牌不应在回合结束阶段立刻进入手牌。")
	_expect(store_draw_battle.extra_next_draws == 1, "蓄势抽牌没有延迟到下个我方回合。")

	var store_turn_battle = BattleStateScript.new(repository, 14)
	store_turn_battle.start_common_siege(run_state, node)
	store_turn_battle.player_rear[0] = _player_test_unit("辎重兵", 1, 2, "corps", "zi_zhong_bing")
	store_turn_battle.player_rear[0]["effect_id"] = "unit_baggage_cycle"
	store_turn_battle.hand = []
	store_turn_battle.discard_pile = []
	store_turn_battle.draw_pile = ["jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing", "jun_bing"]
	store_turn_battle.orders = 1
	store_turn_battle.planned_enemy_action = {"action": "wait", "text": "整备"}
	store_turn_battle.end_player_turn(run_state)
	_expect(store_turn_battle.hand.size() == 6, "蓄势奖励应在下个我方回合自然抽5后额外抽1。")
	_expect(store_turn_battle.extra_next_draws == 0, "蓄势奖励抽牌后没有清空。")

	var soul_entry_battle = BattleStateScript.new(repository, 15)
	soul_entry_battle.start_common_siege(run_state, node)
	soul_entry_battle.hand = ["xiahou_dun"]
	soul_entry_battle.orders = 10
	_expect(soul_entry_battle.play_card(0, "player_front:0"), "普通将魂无法打出。")
	_expect(soul_entry_battle.round_situation_score == 2, "普通将魂登场应使本轮战况+2。")

	var destiny_soul_battle = BattleStateScript.new(repository, 16)
	destiny_soul_battle.start_common_siege(run_state, node)
	destiny_soul_battle.hand = ["xiahou_dun_god"]
	destiny_soul_battle.orders = 10
	_expect(destiny_soul_battle.play_card(0, "player_front:0"), "天命将魂无法打出。")
	_expect(destiny_soul_battle.round_situation_score == 3, "天命将魂登场应使本轮战况+3。")

	var replace_battle = BattleStateScript.new(repository, 20)
	replace_battle.start_common_siege(run_state, node)
	replace_battle.player_front[0] = _player_test_unit("旧郡兵", 1, 3, "corps", "jun_bing")
	replace_battle.player_front[1] = replace_battle._make_token_unit("民兵", 1, 1, "militia")
	replace_battle.player_front[2] = replace_battle._make_player_unit(repository.get_item("souls", "xiahou_dun"))
	replace_battle.hand = ["jun_bing", "jun_bing"]
	replace_battle.orders = 10
	var replace_targets := replace_battle.get_play_targets(0)
	_expect(replace_targets.has("player_front:0"), "新军团应能选择替换已有军团的槽位。")
	_expect(replace_targets.has("player_front:1"), "新军团应能选择替换Token的槽位。")
	_expect(not replace_targets.has("player_front:2"), "已有将魂的槽位不应允许被替换。")
	_expect(replace_battle.play_card(0, "player_front:0"), "替换已有军团失败。")
	_expect(replace_battle.discard_pile.has("jun_bing"), "被换防撤下的军团应进入弃牌堆。")
	_expect(int(replace_battle.battle_summary().get("player_units_dead", 0)) == 0, "换防不应计入我方阵亡。")
	var discard_before_token_replace: int = replace_battle.discard_pile.size()
	_expect(replace_battle.play_card(0, "player_front:1"), "替换Token失败。")
	_expect(replace_battle.discard_pile.size() == discard_before_token_replace, "被换防撤下的Token不应进入弃牌堆。")

	var fire_oil_single_battle = BattleStateScript.new(repository, 21)
	fire_oil_single_battle.start_common_siege(run_state, node)
	fire_oil_single_battle.hand = ["huo_you_guan"]
	fire_oil_single_battle.draw_pile = ["jun_bing"]
	fire_oil_single_battle.orders = 10
	fire_oil_single_battle.enemy_front[0] = _enemy_test_unit("单个敌军", 1, 3)
	_expect(fire_oil_single_battle.play_card(0, "none"), "火油罐无法打出。")
	_expect(fire_oil_single_battle.hand.is_empty(), "火油罐命中1个敌军时不应抽牌。")

	var fire_oil_multi_battle = BattleStateScript.new(repository, 22)
	fire_oil_multi_battle.start_common_siege(run_state, node)
	fire_oil_multi_battle.hand = ["huo_you_guan"]
	fire_oil_multi_battle.draw_pile = ["jun_bing"]
	fire_oil_multi_battle.orders = 10
	fire_oil_multi_battle.enemy_front[0] = _enemy_test_unit("敌甲", 1, 3)
	fire_oil_multi_battle.enemy_front[1] = _enemy_test_unit("敌乙", 1, 3)
	_expect(fire_oil_multi_battle.play_card(0, "none"), "火油罐多目标测试无法打出。")
	_expect(fire_oil_multi_battle.hand == ["jun_bing"], "火油罐命中至少2个敌军时应抽1。")

	var fire_order_battle = BattleStateScript.new(repository, 23)
	fire_order_battle.start_common_siege(run_state, node)
	fire_order_battle.hand = ["fen_zhai_huo_ling"]
	fire_order_battle.draw_pile = ["jun_bing"]
	fire_order_battle.orders = 3
	fire_order_battle.enemy_front[0] = _enemy_test_unit("残兵", 1, 2)
	fire_order_battle.enemy_front[1] = _enemy_test_unit("强兵", 1, 5)
	_expect(fire_order_battle.play_card(0, "none"), "焚寨火令无法打出。")
	_expect(fire_order_battle.orders == 1, "焚寨火令命中至少2个敌军时应获得1军令。")
	_expect(fire_order_battle.hand == ["jun_bing"], "焚寨火令造成阵亡时应抽1。")
	_expect(int(fire_order_battle.battle_summary().get("enemy_units_killed", 0)) >= 1, "焚寨火令击杀没有进入战斗统计。")

	var income_run = RunStateScript.new()
	income_run.start_new(repository.get_item("leaders", "cao_cao"))
	income_run.choice_count = 2
	income_run.pending_node = _common_siege_node("guandu")
	var copper_before: int = income_run.copper
	var income_summary := income_run.complete_siege(income_run.morale)
	_expect(int(income_summary["income"]) == 16, "第三次选择应按两座城结算16铜钱收入。")
	_expect(income_run.copper == copper_before + 28, "普通攻城奖励与城市收入合计应为28铜钱。")

	battle.enemy_defense = 0
	battle._check_result()
	var final_summary := battle.battle_summary()
	_expect(str(final_summary.get("result", "")) == "victory", "战斗统计没有记录胜利结果。")
	_expect(battle.battle_summary_text().contains("用时"), "战斗统计摘要文本缺少用时。")


func _test_automated_battles(repository: DataRepository) -> void:
	var victory_count := 0
	for leader_id in ["cao_cao", "liu_bei"]:
		for seed_value in range(10):
			var run_state = RunStateScript.new()
			run_state.start_new(repository.get_item("leaders", leader_id))
			var node := _common_siege_node("guandu" if leader_id == "cao_cao" else "xuzhou")
			run_state.current_node_offer = [node, node.duplicate(true), node.duplicate(true)]
			run_state.pending_node = node.duplicate(true)
			var battle = BattleStateScript.new(repository, 1000 + seed_value)
			battle.start_common_siege(run_state, node)
			_auto_play_battle(battle, run_state)
			_expect(battle.result != "", "%s 的自动战斗没有在回合上限内结束。" % leader_id)
			if battle.result == "victory":
				victory_count += 1
				var before_cities := run_state.player_city_count()
				var summary := run_state.complete_siege(battle.player_morale)
				_expect(run_state.player_city_count() == before_cities + 1, "胜利后没有占领城市。")
				_expect(run_state.choice_count == 1, "胜利后选择次数没有+1。")
				_expect(int(summary["copper_reward"]) == 12, "普通攻城铜钱奖励不正确。")
				_expect(run_state.threat == (4 if leader_id == "cao_cao" else 3), "普通攻城威胁奖励不正确。")
	_expect(victory_count >= 16, "自动玩家普通攻城胜率过低：%d/20。" % victory_count)


func _auto_play_battle(battle: BattleState, run_state: RunState) -> void:
	var safety_turns := 0
	while battle.result == "" and safety_turns < 30:
		safety_turns += 1
		_resolve_pending_choice(battle)
		if not battle.leader_active_used:
			if battle.leader_id == "cao_cao":
				battle.use_leader_active("momentum")
			else:
				var empty_index := _first_empty(battle.player_front)
				if empty_index >= 0:
					battle.use_leader_active("support", empty_index)

		var action_safety := 0
		var played_card := true
		while played_card and battle.result == "" and action_safety < 40:
			action_safety += 1
			played_card = false
			_resolve_pending_choice(battle)
			for hand_index in range(battle.hand.size()):
				var targets := battle.get_play_targets(hand_index)
				if targets.is_empty():
					continue
				var target := str(targets[0])
				if battle.play_card(hand_index, target):
					played_card = true
					break

		_resolve_pending_choice(battle)
		for attacker_index in range(battle.player_front.size()):
			var attack_safety := 0
			while battle.result == "" and attack_safety < 2:
				attack_safety += 1
				var targets := battle.get_attack_targets(attacker_index)
				if targets.is_empty():
					break
				battle.player_attack(attacker_index, str(targets[0]))

		if battle.result == "":
			battle.end_player_turn(run_state)


func _resolve_pending_choice(battle: BattleState) -> void:
	var safety := 0
	while not battle.pending_choice.is_empty() and safety < 10:
		safety += 1
		match battle.pending_choice:
			"foresight":
				battle.resolve_foresight(true)
			"press":
				battle.resolve_press_choice("order")
			"discard":
				battle.discard_pending_card(battle.hand.size() - 1)
			_:
				return


func _find_card_index(battle: BattleState, card_ids: Array) -> int:
	for index in range(battle.hand.size()):
		if card_ids.has(str(battle.hand[index])):
			return index
	return -1


func _first_empty(slots: Array) -> int:
	for index in range(slots.size()):
		if slots[index] == null:
			return index
	return -1


func _unit_count(slots: Array) -> int:
	var count := 0
	for unit in slots:
		if unit != null:
			count += 1
	return count


func _common_siege_node(target_city_id: String) -> Dictionary:
	return {
		"offer_id": "test-advance-1",
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "攻取测试城",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": target_city_id,
	}


func _enemy_test_unit(unit_name: String, attack: int, health: int) -> Dictionary:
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


func _player_test_unit(unit_name: String, attack: int, health: int, card_type: String, card_id: String) -> Dictionary:
	return {
		"id": card_id,
		"card_id": card_id,
		"card_type": card_type,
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
		"effect_id": "",
		"rush_locked": false,
		"rear_disabled": false,
		"extra_attacks": 0,
		"temporary_breach": 0,
		"shield_once": false,
		"stunned": false,
	}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

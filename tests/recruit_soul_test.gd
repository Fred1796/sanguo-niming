extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const RecruitGeneratorScript := preload("res://game/recruit_generator.gd")
const BattleStateScript := preload("res://game/battle_state.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return
	_test_recruit_generation(repository)
	_test_recruit_state_and_loadout(repository)
	_test_soul_awakening_state(repository)
	_test_souls_in_battle(repository)
	_test_awakened_souls_in_battle(repository)
	if failed:
		quit(1)
		return
	print("RECRUIT_SOUL_TEST_OK souls=14 recruit=1000 loadout=5 awakening battle=ok")
	quit(0)


func _test_recruit_generation(repository: DataRepository) -> void:
	_expect(repository.get_all("souls").size() == 14, "第一版将魂必须为10名原版和4名天命。")
	var original_count := 0
	for soul in repository.get_all("souls"):
		if not bool(soul.get("awakened", false)):
			original_count += 1
	_expect(original_count == 10, "第一版原版将魂必须为10名。")
	var generator = RecruitGeneratorScript.new(repository, 813)
	_expect(generator.cost_for_quality("common") == 10, "普通招募费用错误。")
	_expect(generator.cost_for_quality("rare") == 20, "稀有招募费用错误。")
	_expect(generator.cost_for_quality("epic") == 40, "史诗招募费用错误。")
	_expect(generator.cost_for_quality("legendary") == 60, "传奇招募费用错误。")

	var legendary_offer := generator.generate("legendary", "cao_cao", [])
	_expect(legendary_offer.size() == 3, "传奇招募没有生成3名候选。")
	for option in legendary_offer:
		_expect(str(option["kind"]) == "soul", "曹操传奇招募应优先出现魏将魂。")
		_expect(
			str(repository.get_item("souls", str(option["id"]))["faction"]) == "wei",
			"曹操招募出现了非魏阵营将魂。"
		)

	var legendary_seen := 0
	for sample in range(1000):
		var offer := generator.generate("common", "liu_bei", [])
		_expect(offer.size() == 3, "普通招募没有生成3名候选。")
		var ids := {}
		for option in offer:
			var item_id := str(option["id"])
			ids[item_id] = true
			if str(option["kind"]) == "soul":
				legendary_seen += 1
				_expect(
					str(repository.get_item("souls", item_id)["faction"]) == "shu",
					"刘备招募出现了非蜀阵营将魂。"
				)
			else:
				var card := repository.get_item("cards", item_id)
				_expect(str(card["type"]) == "corps", "招募节点出现了非军团普通卡。")
				_expect(
					["neutral", "shu"].has(str(card["faction"])),
					"刘备招募出现了不可用阵营军团。"
				)
		_expect(ids.size() == 3, "同一次招募出现重复候选。")
	_expect(legendary_seen > 0, "普通招募在1000次采样中从未出现低概率传奇将魂。")


func _test_recruit_state_and_loadout(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.current_node_offer = [_recruit_node("legendary")]
	state.pending_node = _recruit_node("legendary")
	state.choice_count = 2
	var options := [
		{"kind": "soul", "id": "xiahou_dun"},
		{"kind": "soul", "id": "zhang_liao"},
		{"kind": "soul", "id": "dian_wei"},
	]
	var summary := state.begin_recruit(options, 60)
	_expect(not summary.is_empty(), "无法开始合法招募。")
	_expect(state.choice_count == 3, "招募没有消耗一次选择。")
	_expect(state.copper == 48, "招募费用与第三次选择城市收入结算错误。")
	_expect(state.pending_recruit_options == options, "招募候选没有持久化到运行态。")

	var restored = RunStateScript.new()
	_expect(restored.load_from_dict(state.to_dict(), repository), "待领取招募无法通过存档恢复。")
	_expect(restored.claim_recruit_option("soul", "zhang_liao"), "无法领取将魂候选。")
	_expect(restored.owned_soul_ids == ["zhang_liao"], "领取的将魂没有进入收藏。")
	_expect(restored.assign_soul_to_loadout("zhang_liao", 0), "无法将原版将魂编入普通槽。")
	_expect(str(restored.soul_loadout[0]) == "zhang_liao", "将魂编成没有写入槽位。")
	_expect(restored.assign_soul_to_loadout("zhang_liao", 4), "原版将魂应可调整到其他出战槽。")
	_expect(str(restored.soul_loadout[0]).is_empty(), "调整槽位后原位置没有清空。")
	_expect(str(restored.soul_loadout[4]) == "zhang_liao", "将魂没有移动到目标槽。")
	_expect(restored.clear_soul_loadout_slot(4), "无法清空将魂槽。")


func _test_soul_awakening_state(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.owned_soul_ids = ["xiahou_dun"]
	state.soul_loadout = ["xiahou_dun", "", "", "", ""]
	_expect(not state.awaken_soul("xiahou_dun", "god", repository), "未完成觉醒任务时不应允许夏侯惇神觉醒。")
	state.record_xiahou_dun_damage_taken(12)
	_expect(state.awaken_soul("xiahou_dun", "god", repository), "无法将夏侯惇神觉醒。")
	_expect(state.owned_soul_ids == ["xiahou_dun_god"], "觉醒后没有替换收藏中的原版夏侯惇。")
	_expect(str(state.soul_loadout[0]).is_empty(), "原普通槽没有在觉醒后清空。")
	_expect(str(state.soul_loadout[3]) == "xiahou_dun_god", "神夏侯惇没有进入第一个觉醒槽。")
	_expect(not state.assign_soul_to_loadout("xiahou_dun_god", 0, true), "觉醒将魂不应进入普通槽。")

	var blocked = RunStateScript.new()
	blocked.start_new(repository.get_item("leaders", "liu_bei"))
	blocked.owned_soul_ids = ["guan_yu", "guan_yu_god"]
	blocked.soul_loadout = ["guan_yu", "", "", "guan_yu_god", ""]
	_expect(not blocked.load_from_dict(blocked.to_dict(), repository), "存档不应允许同一武将原版与觉醒版共存。")

	var full_slots = RunStateScript.new()
	full_slots.start_new(repository.get_item("leaders", "liu_bei"))
	full_slots.owned_soul_ids = ["guan_yu", "zhao_yun", "huang_zhong"]
	full_slots.soul_loadout = ["guan_yu", "", "", "zhao_yun", "huang_zhong"]
	full_slots.record_guan_yu_deadlock_execute_victory()
	_expect(not full_slots.awaken_soul("guan_yu", "ghost", repository), "觉醒槽满时不应允许觉醒已在普通槽的将魂。")


func _test_souls_in_battle(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.owned_soul_ids = ["zhang_liao", "huang_zhong"]
	state.soul_loadout = ["zhang_liao", "huang_zhong", "", "", ""]
	var battle = BattleStateScript.new(repository, 912)
	battle.start_common_siege(state, _siege_node())
	var all_cards: Array = battle.hand.duplicate()
	all_cards.append_array(battle.draw_pile)
	_expect(all_cards.count("zhang_liao") == 1, "出战张辽没有唯一地混入战斗牌堆。")
	_expect(all_cards.count("huang_zhong") == 1, "出战黄忠没有唯一地混入战斗牌堆。")

	battle.hand = ["zhang_liao"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("黄巾刀盾", 2, 5)
	battle.enemy_rear[0] = _enemy_unit("黄巾术士", 1, 5)
	_expect(battle.play_card(0, "player_front:0"), "张辽无法作为将魂打入前军。")
	var rush_targets := battle.get_attack_targets(0)
	_expect(rush_targets.has("enemy_front:0"), "突击将魂不能在登场回合攻击敌方单位。")
	_expect(rush_targets.has("enemy_rear:0"), "奇袭将魂不能越过前军攻击后援。")
	_expect(not rush_targets.has("enemy_defense"), "突击登场回合不应直接攻击城防。")
	_expect(battle.player_attack(0, "enemy_rear:0"), "张辽无法奇袭敌方后援。")
	_expect(battle.enemy_rear[0] == null, "张辽奇袭没有击杀测试后援。")
	if battle.pending_choice == "foresight":
		battle.resolve_foresight(true)

	battle.player_front[0]["health"] = 0
	battle._collect_dead_units()
	_expect(battle.fallen_souls.has("zhang_liao"), "阵亡将魂没有进入战殁区。")
	_expect(not battle.discard_pile.has("zhang_liao"), "阵亡将魂错误进入弃牌堆。")

	battle.hand = ["huang_zhong"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("黄巾力士", 4, 8)
	_expect(battle.play_card(0, "player_front:0"), "黄忠无法作为将魂打入前军。")
	battle.player_front[0]["sleeping"] = false
	battle.player_front[0]["attacks_remaining"] = 1
	var health_before := int(battle.player_front[0]["health"])
	_expect(battle.player_attack(0, "enemy_front:0"), "黄忠无法远射敌方前军。")
	_expect(int(battle.player_front[0]["health"]) == health_before, "远射攻击不应受到反击伤害。")


func _test_awakened_souls_in_battle(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.owned_soul_ids = ["xiahou_dun_god"]
	state.soul_loadout = ["", "", "", "xiahou_dun_god", ""]
	var battle = BattleStateScript.new(repository, 913)
	battle.start_common_siege(state, _siege_node())
	battle.hand = ["xiahou_dun_god"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("黄巾力士", 5, 9)
	_expect(battle.play_card(0, "player_front:0"), "神夏侯惇无法打出。")
	_expect(bool(battle.enemy_front[0].get("stunned", false)), "神夏侯惇登场没有震慑最高攻击敌军。")
	battle._apply_player_unit_damage(battle.player_front[0], 7)
	_expect(battle.momentum == 1, "神夏侯惇受伤没有令战势+1。")
	_expect(int(battle.player_front[0]["attack"]) == 8, "神夏侯惇半血没有获得+2攻击。")
	_expect(int(battle.player_front[0].get("breach", 0)) == 1, "神夏侯惇半血没有获得破阵1。")

	var task_state = RunStateScript.new()
	task_state.start_new(repository.get_item("leaders", "cao_cao"))
	task_state.owned_soul_ids = ["xiahou_dun"]
	task_state.soul_loadout = ["xiahou_dun", "", "", "", ""]
	battle = BattleStateScript.new(repository, 917)
	battle.start_common_siege(task_state, _siege_node())
	battle.hand = ["xiahou_dun"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("黄巾力士", 1, 3)
	_expect(battle.play_card(0, "player_front:0"), "夏侯惇无法打出。")
	battle._apply_player_unit_damage(battle.player_front[0], 6)
	_expect(
		int(task_state.soul_awakening_progress.get("xiahou_dun_damage_taken", 0)) >= 5,
		"夏侯惇承伤没有记录神觉醒任务进度。"
	)
	battle.player_front[0]["sleeping"] = false
	battle.player_front[0]["attacks_remaining"] = 1
	_expect(battle.player_attack(0, "enemy_front:0"), "夏侯惇无法击杀敌军。")
	_expect(
		int(task_state.soul_awakening_progress.get("xiahou_dun_half_kills", 0)) >= 1,
		"夏侯惇半血击杀没有记录鬼觉醒任务进度。"
	)

	var ghost_state = RunStateScript.new()
	ghost_state.start_new(repository.get_item("leaders", "cao_cao"))
	ghost_state.owned_soul_ids = ["xiahou_dun_ghost"]
	ghost_state.soul_loadout = ["", "", "", "xiahou_dun_ghost", ""]
	battle = BattleStateScript.new(repository, 914)
	battle.start_common_siege(ghost_state, _siege_node())
	battle.hand = ["xiahou_dun_ghost"]
	battle.orders = 10
	battle.enemy_front[0] = _enemy_unit("黄巾力士", 4, 12)
	_expect(battle.play_card(0, "player_front:0"), "鬼夏侯惇无法打出。")
	_expect(battle.battle_gaze >= 1, "鬼夏侯惇登场自伤刚烈没有提高注视。")
	var enemy_health_before := int(battle.enemy_front[0]["health"])
	battle.enemy_turn += 1
	battle._apply_player_unit_damage(battle.player_front[0], 4)
	_expect(int(battle.player_front[0]["attack"]) == 11, "鬼夏侯惇半血没有获得+3攻击。")
	_expect(int(battle.player_front[0].get("breach", 0)) == 2, "鬼夏侯惇半血没有获得破阵2。")
	_expect(int(battle.enemy_front[0]["health"]) < enemy_health_before, "鬼夏侯惇半血没有立即反扑。")

	var shu_state = RunStateScript.new()
	shu_state.start_new(repository.get_item("leaders", "liu_bei"))
	shu_state.owned_soul_ids = ["guan_yu_god"]
	shu_state.soul_loadout = ["", "", "", "guan_yu_god", ""]
	battle = BattleStateScript.new(repository, 915)
	battle.start_common_siege(shu_state, _siege_node())
	battle.hand = ["guan_yu_god"]
	battle.orders = 10
	battle.momentum = -1
	battle.enemy_front[0] = _enemy_unit("黄巾校尉", 6, 12)
	_expect(battle.play_card(0, "player_front:0"), "神关羽无法打出。")
	_expect(not bool(battle.player_front[0]["sleeping"]), "神关羽败势下没有获得突击。")
	_expect(battle.player_attack(0, "enemy_front:0"), "神关羽无法攻击。")
	_expect(battle.enemy_front[0] == null, "神关羽没有斩杀低攻敌方前军。")
	_expect(int(battle.player_front[0]["attack"]) >= 10, "神关羽斩杀或追击没有强化我方前军。")

	var guan_task_state = RunStateScript.new()
	guan_task_state.start_new(repository.get_item("leaders", "liu_bei"))
	guan_task_state.owned_soul_ids = ["guan_yu"]
	guan_task_state.soul_loadout = ["guan_yu", "", "", "", ""]
	battle = BattleStateScript.new(repository, 918)
	battle.start_common_siege(guan_task_state, _siege_node())
	battle.hand = ["guan_yu"]
	battle.orders = 10
	battle.momentum = -3
	battle.enemy_front[0] = _enemy_unit("黄巾校尉", 6, 12)
	battle.enemy_defense = 1
	_expect(battle.play_card(0, "player_front:0"), "关羽无法打出。")
	battle.momentum = -3
	_expect(battle.player_attack(0, "enemy_front:0"), "关羽无法威震华夏斩杀。")
	_expect(
		int(guan_task_state.soul_awakening_progress.get("guan_yu_executes", 0)) == 1,
		"关羽威震华夏没有记录神觉醒任务进度。"
	)
	_expect(
		bool(guan_task_state.soul_awakening_progress.get("guan_yu_deadlock_execute_win", false)),
		"关羽死局斩杀并获胜没有记录鬼觉醒任务。"
	)

	var shu_ghost_state = RunStateScript.new()
	shu_ghost_state.start_new(repository.get_item("leaders", "liu_bei"))
	shu_ghost_state.owned_soul_ids = ["guan_yu_ghost"]
	shu_ghost_state.soul_loadout = ["", "", "", "guan_yu_ghost", ""]
	battle = BattleStateScript.new(repository, 916)
	battle.start_common_siege(shu_ghost_state, _siege_node())
	battle.hand = ["guan_yu_ghost"]
	battle.orders = 10
	battle.momentum = -3
	battle.enemy_front[0] = _enemy_unit("黄巾校尉", 6, 12)
	var gaze_before: int = shu_ghost_state.gaze
	_expect(battle.play_card(0, "player_front:0"), "鬼关羽无法打出。")
	_expect(battle.player_attack(0, "enemy_front:0"), "鬼关羽无法攻击。")
	_expect(battle.player_front[0] != null and int(battle.player_front[0]["attacks_remaining"]) >= 1, "鬼关羽死局斩杀没有获得再攻击。")
	_expect(shu_ghost_state.gaze >= gaze_before + 6, "鬼关羽斩杀和追击没有累计注视。")


func _recruit_node(quality: String) -> Dictionary:
	return {
		"offer_id": "recruit-%s" % quality,
		"slot": "opportunity",
		"slot_name": "机遇",
		"node_id": "recruit",
		"type": "recruit",
		"quality": quality,
		"title": "访贤募勇",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "",
	}


func _siege_node() -> Dictionary:
	return {
		"offer_id": "soul-siege",
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": "common",
		"title": "将魂测试",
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
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

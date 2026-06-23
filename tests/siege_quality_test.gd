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

	_test_siege_templates(repository)
	_test_advanced_enemy_rules(repository)

	if failed:
		quit(1)
		return
	print("SIEGE_QUALITY_TEST_OK qualities=5 initial_units=ok spells=ok threshold=ok")
	quit(0)


func _test_siege_templates(repository: DataRepository) -> void:
	var expected := {
		"common": [24, 0, 0, "common_siege"],
		"rare": [32, 1, 0, "rare_siege"],
		"epic": [42, 0, 1, "epic_siege"],
		"legendary": [54, 1, 1, "legendary_siege"],
		"destiny": [60, 1, 1, "destiny_siege"],
	}
	for quality in expected.keys():
		var battle := _make_battle(repository, str(quality), 1)
		var row: Array = expected[quality]
		_expect(str(battle.encounter["id"]) == str(row[3]), "%s攻城没有选中正确模板。" % quality)
		_expect(battle.enemy_defense == int(row[0]), "%s攻城城防错误。" % quality)
		_expect(_unit_count(battle.enemy_front) == int(row[1]), "%s攻城初始前军数量错误。" % quality)
		_expect(_unit_count(battle.enemy_rear) == int(row[2]), "%s攻城初始后援数量错误。" % quality)

	var rare := _make_battle(repository, "rare", 1)
	rare.end_player_turn(rare.run_state_ref)
	_expect(_unit_count(rare.enemy_rear) == 1, "稀有攻城第一回合没有召唤黄巾弓手到后援。")

	rare.enemy_turn = 3
	rare._execute_enemy_action(rare._plan_enemy_action(rare.run_state_ref), rare.run_state_ref)
	_expect(_unit_count(rare.enemy_front) == 3, "稀有攻城第4回合没有形成多单位铺场。")

	var epic := _make_battle(repository, "epic", 1)
	epic.enemy_turn = 3
	epic._execute_enemy_action(epic._plan_enemy_action(epic.run_state_ref), epic.run_state_ref)
	_expect(_unit_count(epic.enemy_front) == 2, "史诗攻城第4回合没有召唤两名竹枪队。")

	var legendary := _make_battle(repository, "legendary", 1)
	legendary.enemy_turn = 1
	legendary._execute_enemy_action(legendary._plan_enemy_action(legendary.run_state_ref), legendary.run_state_ref)
	_expect(_unit_count(legendary.enemy_front) == 3, "传奇攻城第2回合没有召唤大怪与小怪混合场面。")

	var destiny := _make_battle(repository, "destiny", 1)
	destiny.enemy_turn = 1
	destiny._execute_enemy_action(destiny._plan_enemy_action(destiny.run_state_ref), destiny.run_state_ref)
	_expect(_unit_count(destiny.enemy_front) == 3, "天命攻城第2回合没有召唤鬼兵/疫魂混合场面。")


func _test_advanced_enemy_rules(repository: DataRepository) -> void:
	var epic := _make_battle(repository, "epic", 1)
	epic.player_front[0] = _player_unit("甲", 2, 5)
	epic.player_front[1] = _player_unit("乙", 2, 5)
	epic._cast_enemy_spell("wind_rain", epic.run_state_ref)
	_expect(int(epic.player_front[0]["health"]) == 3, "呼风唤雨在有后援时应造成2点AOE。")
	_expect(int(epic.player_front[1]["health"]) == 3, "呼风唤雨没有命中所有前军。")

	var legendary := _make_battle(repository, "legendary", 1)
	var commander_attack_before := int(legendary.enemy_rear[0]["attack"])
	var commander_health_before := int(legendary.enemy_rear[0]["health"])
	legendary._summon_enemy_unit("mutated_brute", legendary.run_state_ref)
	_expect(
		int(legendary.enemy_rear[0]["attack"]) == commander_attack_before + 1
		and int(legendary.enemy_rear[0]["health"]) == commander_health_before + 1,
		"黄巾渠帅没有因召唤前军获得+1/+1。"
	)
	legendary.enemy_front[0]["health"] = 0
	var defense_before := legendary.enemy_defense
	legendary._collect_dead_units()
	_expect(legendary.enemy_defense == defense_before - 2, "渠帅在场时前军阵亡没有改为城防-2。")

	var destiny := _make_battle(repository, "destiny", 1)
	var morale_before := destiny.player_morale
	destiny._cast_enemy_spell("red_thunder", destiny.run_state_ref)
	_expect(destiny.player_morale == morale_before - 3, "天罚赤雷没有在空场时伤害军心。")
	_expect(destiny.temporary_gaze >= 1, "天罚赤雷没有提高临时天道注视。")

	var stage_two := _make_battle(repository, "rare", 2)
	var threshold := int(ceil(float(stage_two.enemy_max_defense) * 0.5))
	stage_two.enemy_defense = threshold
	var front_before := _unit_count(stage_two.enemy_front)
	stage_two._check_result()
	_expect(
		_unit_count(stage_two.enemy_front) > front_before,
		"第二阶段攻城低于半血没有触发增援。"
	)

	var dynamic_legendary := _make_battle(repository, "legendary", 1)
	dynamic_legendary.enemy_turn = 4
	dynamic_legendary.enemy_front[0] = null
	dynamic_legendary.enemy_spell_cooldown = 1
	var dynamic_plan := dynamic_legendary._plan_enemy_action(dynamic_legendary.run_state_ref)
	_expect(str(dynamic_plan.get("action", "")) == "summon_group", "传奇动态补兵应优先生成小怪群。")
	dynamic_legendary._execute_enemy_action(dynamic_plan, dynamic_legendary.run_state_ref)
	_expect(
		_count_unit_id(dynamic_legendary.enemy_front, "plague_soul") >= 1,
		"传奇动态补兵没有补出疫魂小怪。"
	)

	var dynamic_destiny := _make_battle(repository, "destiny", 1)
	dynamic_destiny.enemy_turn = 4
	dynamic_destiny.enemy_front[0] = null
	dynamic_destiny.enemy_spell_cooldown = 1
	dynamic_plan = dynamic_destiny._plan_enemy_action(dynamic_destiny.run_state_ref)
	_expect(str(dynamic_plan.get("action", "")) == "summon_group", "天命动态补兵应优先生成疫魂黄巾。")
	dynamic_destiny._execute_enemy_action(dynamic_plan, dynamic_destiny.run_state_ref)
	_expect(
		_count_unit_id(dynamic_destiny.enemy_front, "plague_turban") >= 1,
		"天命动态补兵没有补出疫魂黄巾。"
	)


func _make_battle(repository: DataRepository, quality: String, stage: int) -> BattleState:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.stage = stage
	var battle = BattleStateScript.new(repository, 700 + stage)
	battle.start_common_siege(state, _siege_node(quality))
	return battle


func _siege_node(quality: String) -> Dictionary:
	return {
		"offer_id": "siege-quality-%s" % quality,
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": quality,
		"title": "高品质攻城",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "guandu",
	}


func _player_unit(unit_name: String, attack: int, health: int) -> Dictionary:
	return {
		"id": "test_player",
		"card_id": "",
		"card_type": "token",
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


func _unit_count(slots: Array) -> int:
	var count := 0
	for unit in slots:
		if unit != null:
			count += 1
	return count


func _count_unit_id(slots: Array, unit_id: String) -> int:
	var count := 0
	for unit in slots:
		if unit != null and str(unit.get("id", "")) == unit_id:
			count += 1
	return count


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

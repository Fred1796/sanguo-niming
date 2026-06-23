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

	_test_boss_battle_setup(repository)
	_test_boss_completion(repository)

	if failed:
		quit(1)
		return
	print("BOSS_BATTLE_TEST_OK bosses=3 setup completion=ok")
	quit(0)


func _test_boss_battle_setup(repository: DataRepository) -> void:
	var expected := {
		"bo_cai": {"defense": 64, "front": 1, "rear": 0},
		"zhang_bao": {"defense": 82, "front": 0, "rear": 2},
		"zhang_jiao": {"defense": 96, "front": 1, "rear": 1},
	}
	for boss_id in expected:
		var run_state := _run_for_boss(repository, str(boss_id))
		run_state.owned_equipment_ids.append("dilu")
		var boss := repository.get_item("bosses", str(boss_id))
		var battle = BattleStateScript.new(repository, 600 + int(boss.get("stage", 1)))
		battle.start_boss_battle(run_state, boss)
		_expect(battle.is_boss_battle(), "%s 没有被标记为Boss战。" % boss_id)
		_expect(str(battle.boss_id) == str(boss_id), "%s Boss id错误。" % boss_id)
		_expect(battle.enemy_defense == int(expected[boss_id]["defense"]), "%s 城防错误。" % boss_id)
		_expect(_count_units(battle.enemy_front) == int(expected[boss_id]["front"]), "%s 初始前军数量错误。" % boss_id)
		_expect(_count_units(battle.enemy_rear) == int(expected[boss_id]["rear"]), "%s 初始后援数量错误。" % boss_id)
		_expect(not battle.can_retreat(), "%s Boss战不应允许的卢撤退。" % boss_id)
		_expect(not battle.planned_enemy_action.is_empty(), "%s 没有生成敌方意图。" % boss_id)
		_expect(not str(battle.planned_enemy_action.get("reason", "")).is_empty(), "%s 敌方意图没有行动原因。" % boss_id)
		_expect(not battle.battle_briefing_title().is_empty(), "%s 战斗情报标题为空。" % boss_id)
		_expect(battle.battle_briefing_lines().size() > 0, "%s 战斗情报正文为空。" % boss_id)
		_expect(battle.battle_pressure_lines().size() > 0, "%s 战斗压力说明为空。" % boss_id)


func _test_boss_completion(repository: DataRepository) -> void:
	var run_state := _run_for_boss(repository, "bo_cai")
	var copper_before := run_state.copper
	var choices_before := run_state.choice_count
	var summary := run_state.complete_boss(run_state.morale - 3, "bo_cai")
	_expect(not summary.is_empty(), "波才胜利结算返回空。")
	_expect(run_state.copper == copper_before + 100, "Boss胜利应获得100铜钱。")
	_expect(run_state.choice_count == choices_before, "Boss战不应增加选择次数。")
	_expect(run_state.stage == 2, "击败波才后应进入第二阶段。")
	_expect(run_state.boss_defeated.has("bo_cai"), "击败Boss没有记录。")
	_expect(run_state.boss_preparation.is_empty(), "击败Boss后准备状态没有清空。")

	run_state.choice_count = 20
	run_state.boss_preparation = {"boss_id": "zhang_bao", "heal_used": true, "shop_used": true}
	summary = run_state.complete_boss(run_state.morale, "zhang_bao")
	_expect(bool(summary.get("awakening_unlocked", false)), "击败张宝后应标记领袖觉醒窗口。")
	_expect(run_state.stage == 3, "击败张宝后应进入第三阶段。")

	run_state.choice_count = 30
	run_state.boss_preparation = {"boss_id": "zhang_jiao", "heal_used": true, "shop_used": true}
	summary = run_state.complete_boss(run_state.morale, "zhang_jiao")
	_expect(bool(summary.get("ending_ready", false)), "击败张角后应标记进入结局。")
	_expect(run_state.stage == 3, "击败张角后阶段不应越界。")


func _run_for_boss(repository: DataRepository, boss_id: String) -> RunState:
	var run_state = RunStateScript.new()
	run_state.start_new(repository.get_item("leaders", "cao_cao"))
	var boss := repository.get_item("bosses", boss_id)
	run_state.choice_count = int(boss.get("trigger_choice", 10))
	run_state.stage = int(boss.get("stage", 1))
	run_state.boss_preparation = {
		"boss_id": boss_id,
		"heal_used": true,
		"shop_used": true,
	}
	return run_state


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

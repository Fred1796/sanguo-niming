extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const ShopGeneratorScript := preload("res://game/shop_generator.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return
	_test_boss_data(repository)
	_test_first_preparation(repository)
	_test_later_preparations(repository)
	if failed:
		quit(1)
		return
	print("BOSS_PREPARATION_TEST_OK bosses=3 triggers=10,20,30 rest shop save=ok")
	quit(0)


func _test_boss_data(repository: DataRepository) -> void:
	_expect(repository.get_all("bosses").size() == 3, "Boss数据不是3条。")
	var expected := {
		"bo_cai": [1, 10, 20, "rare"],
		"zhang_bao": [2, 20, 25, "epic"],
		"zhang_jiao": [3, 30, 30, "legendary"],
	}
	for boss_id in expected:
		var boss := repository.get_item("bosses", boss_id)
		_expect(not boss.is_empty(), "缺少Boss：%s。" % boss_id)
		_expect(int(boss["stage"]) == int(expected[boss_id][0]), "Boss阶段错误。")
		_expect(int(boss["trigger_choice"]) == int(expected[boss_id][1]), "Boss触发次数错误。")
		_expect(int(boss["preparation_heal"]) == int(expected[boss_id][2]), "Boss准备恢复错误。")
		_expect(str(boss["shop_quality"]) == str(expected[boss_id][3]), "Boss商店品质错误。")


func _test_first_preparation(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.choice_count = 9
	state.morale = 20
	state.current_node_offer = [_rest_node()]
	state.pending_node = _rest_node()
	state.complete_rest("recover")
	_expect(state.choice_count == 10, "第十次节点没有正确计数。")
	_expect(str(state.boss_preparation.get("boss_id", "")) == "bo_cai", "第十次选择没有触发波才准备。")
	_expect(state.stage == 1, "Boss战前不应提前进入下一阶段。")

	var heal_result := state.use_boss_preparation_rest(20)
	_expect(int(heal_result.get("restored", -1)) == 20, "波才战前修整没有恢复20军心。")
	_expect(state.morale == 52, "普通修整与Boss修整后的军心不正确。")
	_expect(state.choice_count == 10, "Boss免费修整错误增加了选择次数。")
	_expect(state.use_boss_preparation_rest(20).is_empty(), "同一阶段可以重复免费修整。")

	var generator = ShopGeneratorScript.new(repository, 4101)
	var shop := generator.generate(
		"rare",
		state.leader_id,
		state.owned_soul_ids,
		state.owned_equipment_ids
	)
	_expect(state.begin_boss_preparation_shop(shop), "无法进入Boss准备商店。")
	_expect(state.choice_count == 10, "Boss准备商店错误增加了选择次数。")
	_expect(bool(state.boss_preparation["shop_used"]), "进入商店后没有标记本阶段已使用。")
	_expect(str(state.pending_shop.get("source", "")) == "boss_preparation", "商店没有记录Boss准备来源。")
	_expect(str(state.pending_shop.get("boss_id", "")) == "bo_cai", "商店没有记录对应Boss。")

	var restored = RunStateScript.new()
	_expect(restored.load_from_dict(state.to_dict(), repository), "Boss准备商店无法通过存档恢复。")
	_expect(restored.boss_preparation == state.boss_preparation, "Boss准备状态恢复后发生变化。")
	_expect(restored.pending_shop == state.pending_shop, "Boss准备商店恢复后被重抽。")
	_expect(restored.leave_shop(), "无法离开Boss准备商店。")
	_expect(not restored.boss_preparation.is_empty(), "离开商店后Boss准备状态丢失。")
	_expect(
		not restored.begin_boss_preparation_shop(shop),
		"离开后可以重复进入同一阶段Boss商店。"
	)

	var legacy_payload := state.to_dict()
	legacy_payload.erase("boss_preparation")
	legacy_payload["pending_shop"] = {}
	var migrated = RunStateScript.new()
	_expect(migrated.load_from_dict(legacy_payload, repository), "旧版第十次选择存档无法加载。")
	_expect(
		str(migrated.boss_preparation.get("boss_id", "")) == "bo_cai",
		"旧版存档没有自动补建波才准备。"
	)


func _test_later_preparations(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "liu_bei"))
	state.choice_count = 19
	state.stage = 2
	state.boss_defeated = ["bo_cai"]
	state.current_node_offer = [_rest_node()]
	state.pending_node = _rest_node()
	state.complete_rest("recover")
	_expect(str(state.boss_preparation.get("boss_id", "")) == "zhang_bao", "第二十次选择没有触发张宝准备。")

	state.boss_preparation = {}
	state.choice_count = 29
	state.stage = 3
	state.boss_defeated = ["bo_cai", "zhang_bao"]
	state.current_node_offer = [_rest_node()]
	state.pending_node = _rest_node()
	state.complete_rest("recover")
	_expect(str(state.boss_preparation.get("boss_id", "")) == "zhang_jiao", "第三十次选择没有触发张角准备。")
	_expect(state.choice_count == 30, "选择次数应封顶为30。")


func _rest_node() -> Dictionary:
	return {
		"offer_id": "boss-preparation-rest",
		"slot": "management",
		"slot_name": "经营",
		"node_id": "rest",
		"type": "rest",
		"quality": "common",
		"title": "修整",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "",
	}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

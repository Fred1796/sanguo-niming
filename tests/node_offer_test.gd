extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const NodeOfferGeneratorScript := preload("res://game/node_offer_generator.gd")
const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://node_offer_test_save.json"

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		return

	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	var generator = NodeOfferGeneratorScript.new(repository, 20260612)

	var legal_targets := generator.get_legal_siege_targets(state)
	_expect(legal_targets == ["chenliu", "guandu", "runan"], "曹操开局合法攻城目标不正确：%s" % [legal_targets])

	var offer := generator.generate_offer(state)
	_validate_offer(offer, generator, state, repository)
	state.record_generated_offer(offer)
	_expect(state.node_offer_round == 1, "生成轮次没有递增。")

	var saved_offer: Array = state.current_node_offer.duplicate(true)
	var second_generator = NodeOfferGeneratorScript.new(repository, 9)
	var ignored_new_offer: Array = second_generator.generate_offer(state)
	_expect(state.current_node_offer == saved_offer, "单独生成候选不应覆盖已保存候选。")
	_expect(ignored_new_offer.size() == 3, "后续生成器无法生成完整候选。")

	for sample_index in range(1000):
		var sample := generator.generate_offer(state)
		_validate_offer(sample, generator, state, repository)

	var low_quality := generator.get_quality_weights("opportunity", "siege", state)
	state.threat = 100
	var high_threat_quality := generator.get_quality_weights("opportunity", "siege", state)
	_expect(
		float(high_threat_quality["legendary"]) > float(low_quality["legendary"]),
		"天下威胁没有提高传奇权重。"
	)

	state.threat = 0
	state.gaze = 100
	var high_gaze_quality := generator.get_quality_weights("opportunity", "siege", state)
	_expect(
		float(high_gaze_quality["destiny"]) > float(low_quality["destiny"]),
		"天道注视没有提高天命权重。"
	)
	var management_quality := generator.get_quality_weights("management", "encounter", state)
	_expect(float(management_quality["destiny"]) == 0.0, "经营位不应生成天命品质。")

	state.morale = 20
	state.max_morale = 70
	state.copper = 20
	state.rounds_without_shop = 3
	state.rounds_without_rest = 3
	var management_types := generator.get_type_weights("management", state)
	_expect(is_equal_approx(float(management_types["shop"]), 26.25), "低铜钱与商店保底权重计算不正确。")
	_expect(is_equal_approx(float(management_types["rest"]), 90.0), "低军心与修整保底权重计算不正确。")

	var save_service = SaveServiceScript.new(TEST_SAVE_PATH)
	save_service.delete_save()
	_expect(save_service.save_state(state), "节点存档写入失败。")
	var loaded_state = save_service.load_state(repository)
	_expect(loaded_state != null, "节点存档读取失败：%s" % save_service.last_error)
	_expect(loaded_state.current_node_offer == state.current_node_offer, "三选一候选没有完整恢复。")
	_expect(loaded_state.node_offer_round == state.node_offer_round, "节点轮次没有恢复。")
	save_service.delete_save()

	if failed:
		quit(1)
		return
	print("NODE_OFFER_TEST_OK samples=1000 slots=3 adjacency=ok weights=ok persistence=ok")
	quit(0)


func _validate_offer(
	offer: Array,
	generator: NodeOfferGenerator,
	state: RunState,
	repository: DataRepository
) -> void:
	_expect(offer.size() == 3, "三选一必须正好生成三个节点。")
	if offer.size() != 3:
		return

	var expected_slots := ["advance", "management", "opportunity"]
	var siege_count := 0
	var shop_count := 0
	var rest_count := 0
	var siege_targets := []
	var legal_targets := generator.get_legal_siege_targets(state)

	for index in range(offer.size()):
		var node: Dictionary = offer[index]
		_expect(node["slot"] == expected_slots[index], "固定槽位顺序不正确。")
		var template := repository.get_item("nodes", str(node["node_id"]))
		_expect(not template.is_empty(), "候选引用了不存在的节点模板。")
		_expect(template["allowed_qualities"].has(node["quality"]), "节点生成了不支持的品质。")
		if node["slot"] == "management":
			_expect(node["quality"] != "destiny", "经营位生成了天命品质。")

		match str(node["type"]):
			"siege":
				siege_count += 1
				var target_id := str(node["target_city_id"])
				_expect(legal_targets.has(target_id), "攻城绑定了不相邻城市：%s" % target_id)
				_expect(not siege_targets.has(target_id), "同轮攻城重复绑定城市：%s" % target_id)
				siege_targets.append(target_id)
			"shop":
				shop_count += 1
			"rest":
				rest_count += 1

	_expect(siege_count <= 2, "同轮出现超过两个攻城。")
	_expect(shop_count <= 1, "同轮出现超过一个商店。")
	_expect(rest_count <= 1, "同轮出现超过一个修整。")


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

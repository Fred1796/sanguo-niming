extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const EncounterGeneratorScript := preload("res://game/encounter_generator.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return
	_test_encounter_data(repository)
	_test_reward_generation(repository)
	_test_encounter_state(repository)
	if failed:
		quit(1)
		return
	print("ENCOUNTER_TEST_OK samples=5 rewards state save delete_reduction=ok")
	quit(0)


func _test_encounter_data(repository: DataRepository) -> void:
	_expect(repository.get_all("encounters").size() == 5, "奇遇样板数量不是5。")
	var generator = EncounterGeneratorScript.new(repository, 3101)
	for quality in ["common", "rare", "epic", "legendary", "destiny"]:
		var event := generator.generate_event(quality)
		_expect(not event.is_empty(), "%s品质无法生成奇遇。" % quality)
		_expect(str(event.get("quality", "")) == quality, "奇遇品质生成错误。")
		_expect(event.get("options", []).size() == 3, "奇遇没有生成三个选项。")


func _test_reward_generation(repository: DataRepository) -> void:
	var generator = EncounterGeneratorScript.new(repository, 3102)
	var common_corps := generator.generate_cards("cao_cao", ["common"], ["corps"])
	_expect(common_corps.size() == 3, "普通军团奖励无法生成三张不同候选。")
	_validate_card_candidates(common_corps, repository, ["common"])

	var epic_cards := generator.generate_cards("liu_bei", ["epic"], ["tactic"])
	_expect(not epic_cards.is_empty(), "史诗计策奖励池为空。")
	_validate_card_candidates(epic_cards, repository, ["epic"])

	var equipment := generator.generate_equipment(
		"legendary",
		[],
		["epic", "legendary"]
	)
	_expect(equipment.size() == 3, "史诗/传奇装备无法生成三件不同候选。")
	var equipment_seen := {}
	for equipment_id_value in equipment:
		var equipment_id := str(equipment_id_value)
		_expect(repository.has_item("equipment", equipment_id), "装备候选引用无效。")
		_expect(not equipment_seen.has(equipment_id), "装备候选出现重复。")
		_expect(
			["epic", "legendary"].has(str(repository.get_item("equipment", equipment_id)["rarity"])),
			"装备候选品质不在史诗/传奇范围。"
		)
		equipment_seen[equipment_id] = true

	var souls := generator.generate_souls("cao_cao", [], 3)
	_expect(souls.size() == 3, "当前阵营无法生成三个将魂候选。")
	for soul_id_value in souls:
		var soul := repository.get_item("souls", str(soul_id_value))
		_expect(str(soul.get("faction", "")) == "wei", "奇遇将魂不是当前领袖阵营。")


func _test_encounter_state(repository: DataRepository) -> void:
	var generator = EncounterGeneratorScript.new(repository, 3103)
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.choice_count = 2
	state.current_node_offer = [_encounter_node("common")]
	state.pending_node = _encounter_node("common")
	var copper_before: int = state.copper
	var summary := state.begin_encounter("refugees_join", "common")
	_expect(not summary.is_empty(), "合法奇遇无法开启。")
	_expect(state.choice_count == 3, "进入奇遇没有消耗一次选择。")
	_expect(int(summary.get("income", 0)) == 8, "第三次选择没有结算一城收入。")
	_expect(state.copper == copper_before + 8, "奇遇的城市收入没有加入铜钱。")
	_expect(str(state.pending_encounter.get("phase", "")) == "choice", "奇遇没有进入选项阶段。")

	var reward_ids := generator.generate_cards("cao_cao", ["common"], ["corps"])
	_expect(state.apply_encounter_changes(-20, 10, -3, 0), "奇遇资源变化无法结算。")
	_expect(state.set_encounter_phase("card_reward", "card", reward_ids), "无法设置奇遇卡牌奖励。")
	var restored = RunStateScript.new()
	_expect(restored.load_from_dict(state.to_dict(), repository), "奇遇奖励无法通过存档恢复。")
	_expect(restored.pending_encounter == state.pending_encounter, "恢复后奇遇候选发生变化。")
	var deck_size: int = restored.deck_card_ids.size()
	_expect(restored.claim_encounter_reward("card", str(reward_ids[0])), "无法领取奇遇卡牌。")
	_expect(restored.deck_card_ids.size() == deck_size + 1, "奇遇卡牌没有加入牌组。")
	_expect(restored.pending_encounter.is_empty(), "领取后奇遇状态没有清空。")

	var delete_state = RunStateScript.new()
	delete_state.start_new(repository.get_item("leaders", "liu_bei"))
	delete_state.current_node_offer = [_encounter_node("destiny")]
	delete_state.pending_node = _encounter_node("destiny")
	delete_state.begin_encounter("yellow_heaven_whisper", "destiny")
	_expect(delete_state.apply_encounter_changes(0, -8, 0, 10), "以血问命代价无法结算。")
	_expect(
		delete_state.set_encounter_phase("delete", "", [], "blood_equipment"),
		"以血问命无法进入删牌阶段。"
	)
	var delete_card_id := str(delete_state.deck_card_ids[0])
	var delete_size: int = delete_state.deck_card_ids.size()
	_expect(delete_state.delete_encounter_card(delete_card_id), "奇遇免费删牌失败。")
	_expect(delete_state.deck_card_ids.size() == delete_size - 1, "奇遇删牌没有减少牌组。")
	var equipment_ids := generator.generate_equipment(
		"legendary",
		delete_state.owned_equipment_ids,
		["epic", "legendary"]
	)
	delete_state.set_encounter_phase("equipment_reward", "equipment", equipment_ids)
	var delete_restored = RunStateScript.new()
	_expect(
		delete_restored.load_from_dict(delete_state.to_dict(), repository),
		"以血问命的装备奖励无法恢复。"
	)

	var price_state = RunStateScript.new()
	price_state.start_new(repository.get_item("leaders", "cao_cao"))
	price_state.current_node_offer = [_encounter_node("legendary")]
	price_state.pending_node = _encounter_node("legendary")
	price_state.begin_encounter("scholar_night_visit", "legendary")
	_expect(
		price_state.apply_encounter_changes(0, 0, 0, 0, 10),
		"永久删牌减价无法应用。"
	)
	_expect(price_state.shop_delete_price() == 40, "删牌减价没有影响首次商店价格。")
	price_state.delete_count = 1
	_expect(price_state.shop_delete_price() == 65, "删牌递增与永久减价没有共同生效。")
	price_state.delete_price_reduction = 999
	_expect(price_state.shop_delete_price() == 30, "删牌价格没有保持30铜钱下限。")


func _validate_card_candidates(card_ids: Array, repository: DataRepository, rarities: Array) -> void:
	var seen := {}
	for card_id_value in card_ids:
		var card_id := str(card_id_value)
		var card := repository.get_item("cards", card_id)
		_expect(not card.is_empty(), "卡牌候选引用无效。")
		_expect(bool(card.get("collectible", false)), "卡牌候选不可收集。")
		_expect(rarities.has(str(card.get("rarity", ""))), "卡牌候选品质错误。")
		_expect(not seen.has(card_id), "卡牌候选出现重复。")
		seen[card_id] = true


func _encounter_node(quality: String) -> Dictionary:
	return {
		"offer_id": "encounter-%s" % quality,
		"slot": "opportunity",
		"slot_name": "机缘",
		"node_id": "encounter",
		"type": "encounter",
		"quality": quality,
		"title": "乱世奇遇",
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

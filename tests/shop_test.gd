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
	_test_generation(repository)
	_test_shop_state(repository)
	if failed:
		quit(1)
		return
	print("SHOP_TEST_OK samples=1000 items=5 discount=1 purchase delete save=ok")
	quit(0)


func _test_generation(repository: DataRepository) -> void:
	var common_generator = ShopGeneratorScript.new(repository, 1901)
	var legendary_generator = ShopGeneratorScript.new(repository, 1902)
	var common_high_rarity := 0
	var legendary_high_rarity := 0
	for sample in range(1000):
		var common_shop := common_generator.generate("common", "cao_cao", [], [])
		var legendary_shop := legendary_generator.generate("legendary", "cao_cao", [], [])
		_validate_shop(common_shop, repository)
		_validate_shop(legendary_shop, repository)
		common_high_rarity += _high_rarity_count(common_shop)
		legendary_high_rarity += _high_rarity_count(legendary_shop)
	_expect(
		legendary_high_rarity > common_high_rarity * 3,
		"传奇商店的史诗/传奇商品提升不明显。"
	)

	var owned_souls := ["xiahou_dun", "zhang_liao", "dian_wei", "xu_chu", "guo_jia"]
	var no_soul_shop := legendary_generator.generate("legendary", "cao_cao", owned_souls, [])
	for product in no_soul_shop["items"]:
		_expect(str(product["kind"]) != "soul", "已拥有全部魏将魂后商店仍出售将魂。")


func _validate_shop(shop: Dictionary, repository: DataRepository) -> void:
	var items: Array = shop.get("items", [])
	_expect(items.size() == 5, "商店没有生成3张卡牌和2件装备。")
	var slots := {}
	var ids := {}
	var card_count := 0
	var equipment_count := 0
	var discount_count := 0
	for product in items:
		var slot_id := str(product["slot_id"])
		var item_id := str(product["id"])
		slots[slot_id] = true
		ids[item_id] = true
		if str(product["kind"]) == "equipment":
			equipment_count += 1
			_expect(repository.has_item("equipment", item_id), "商店装备引用无效。")
		else:
			card_count += 1
			_expect(
				repository.has_item("cards", item_id) or repository.has_item("souls", item_id),
				"商店卡牌商品引用无效。"
			)
		if bool(product["discounted"]):
			discount_count += 1
			_expect(
				int(product["price"]) == int(round(float(product["base_price"]) * 0.7)),
				"七折商品价格计算错误。"
			)
		else:
			_expect(int(product["price"]) == int(product["base_price"]), "非折扣商品价格发生变化。")
	_expect(slots.size() == 5 and ids.size() == 5, "同一商店出现重复商品或槽位。")
	_expect(card_count == 3 and equipment_count == 2, "商店商品分类数量错误。")
	_expect(discount_count == 1, "商店必须恰好有1件七折商品。")


func _test_shop_state(repository: DataRepository) -> void:
	var state = RunStateScript.new()
	state.start_new(repository.get_item("leaders", "cao_cao"))
	state.copper = 500
	state.choice_count = 2
	state.current_node_offer = [_shop_node("rare")]
	state.pending_node = _shop_node("rare")
	var generator = ShopGeneratorScript.new(repository, 2001)
	var shop := generator.generate("rare", "cao_cao", [], [])
	var summary := state.begin_shop(shop)
	_expect(not summary.is_empty(), "合法商店无法开启。")
	_expect(state.choice_count == 3, "进入商店没有消耗一次选择。")
	_expect(int(summary["income"]) == 8, "第三次选择进入商店应结算一城8铜钱。")
	_expect(state.pending_node.is_empty() and not state.pending_shop.is_empty(), "商店没有替代待处理节点。")

	var restored = RunStateScript.new()
	_expect(restored.load_from_dict(state.to_dict(), repository), "商店无法通过存档恢复。")
	_expect(restored.pending_shop == state.pending_shop, "商店恢复后商品或折扣发生变化。")

	var product: Dictionary = restored.pending_shop["items"][0]
	var copper_before: int = restored.copper
	var price := int(product["price"])
	var kind := str(product["kind"])
	var item_id := str(product["id"])
	_expect(restored.purchase_shop_item(str(product["slot_id"])), "无法购买可负担商品。")
	_expect(restored.copper == copper_before - price, "购买没有扣除正确铜钱。")
	_expect(bool(restored.pending_shop["items"][0]["sold"]), "购买后商品没有标记售罄。")
	if kind == "card":
		_expect(restored.deck_card_ids.has(item_id), "购买卡牌没有进入牌组。")
	elif kind == "soul":
		_expect(restored.owned_soul_ids.has(item_id), "购买将魂没有进入收藏。")
	else:
		_expect(restored.owned_equipment_ids.has(item_id), "购买装备没有进入收藏。")
	_expect(not restored.purchase_shop_item(str(product["slot_id"])), "售罄商品可以重复购买。")

	var delete_card_id := str(restored.deck_card_ids[0])
	var deck_size_before: int = restored.deck_card_ids.size()
	var copies_before: int = restored.deck_card_ids.count(delete_card_id)
	var delete_price := restored.shop_delete_price()
	var copper_before_delete: int = restored.copper
	_expect(restored.delete_shop_card(delete_card_id), "无法使用商店删牌服务。")
	_expect(restored.deck_card_ids.size() == deck_size_before - 1, "删牌没有减少牌组数量。")
	_expect(restored.deck_card_ids.count(delete_card_id) == copies_before - 1, "删牌没有只删除一张。")
	_expect(restored.copper == copper_before_delete - delete_price, "删牌扣费错误。")
	_expect(restored.delete_count == 1 and restored.shop_delete_price() == 75, "删牌价格没有递增25。")
	_expect(not restored.delete_shop_card(delete_card_id), "同一商店可以重复删牌。")
	_expect(restored.leave_shop(), "无法离开商店。")
	_expect(restored.pending_shop.is_empty(), "离店后商店状态没有清空。")


func _high_rarity_count(shop: Dictionary) -> int:
	var count := 0
	for product in shop.get("items", []):
		if ["epic", "legendary"].has(str(product.get("rarity", ""))):
			count += 1
	return count


func _shop_node(quality: String) -> Dictionary:
	return {
		"offer_id": "shop-%s" % quality,
		"slot": "management",
		"slot_name": "经营",
		"node_id": "shop",
		"type": "shop",
		"quality": quality,
		"title": "行商军市",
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

extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://foundation_test_save.json"


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		return

	_expect(repository.get_all("leaders").size() == 2, "必须只有曹操和刘备两位领袖。")
	_expect(repository.get_all("cities").size() == 18, "必须定义十八城。")
	_expect(repository.get_all("cards").size() == 60, "第一版卡池必须定义60张卡牌，含8张觉醒领袖天命牌。")
	_expect(repository.get_all("equipment").size() == 12, "第一版必须定义12件装备。")

	for leader in repository.get_all("leaders"):
		var portrait_path := str(leader.get("portrait_path", ""))
		_expect(not portrait_path.is_empty(), "%s 缺少领袖立绘路径。" % leader["name"])
		_expect(ResourceLoader.exists(portrait_path), "%s 的领袖立绘不存在：%s" % [leader["name"], portrait_path])
		_expect(load(portrait_path) is Texture2D, "%s 的领袖立绘不是可用纹理。" % leader["name"])
		_expect(leader["initial_deck"].size() == 12, "%s 的初始卡组不是十二张。" % leader["name"])

		var state = RunStateScript.new()
		state.start_new(leader)
		_expect(state.leader_id == leader["id"], "新局领袖不正确。")
		_expect(state.owned_city_ids == [leader["start_city_id"]], "新局初始城不正确。")
		_expect(state.deck_card_ids.size() == 12, "新局牌组数量不正确。")

		var restored = RunStateScript.new()
		_expect(restored.load_from_dict(state.to_dict(), repository), "RunState 字典往返失败。")
		_expect(restored.to_dict() == state.to_dict(), "RunState 往返后内容发生变化。")

	var cao := repository.get_item("leaders", "cao_cao")
	var save_state = RunStateScript.new()
	save_state.start_new(cao)
	var save_service = SaveServiceScript.new(TEST_SAVE_PATH)
	save_service.delete_save()
	_expect(save_service.save_state(save_state), "测试存档写入失败：%s" % save_service.last_error)
	_expect(save_service.has_save(), "测试存档写入后不存在。")

	var loaded_state = save_service.load_state(repository)
	_expect(loaded_state != null, "测试存档读取失败：%s" % save_service.last_error)
	_expect(loaded_state.leader_id == "cao_cao", "测试存档领袖不正确。")
	_expect(loaded_state.deck_card_ids.size() == 12, "测试存档牌组数量不正确。")
	_expect(save_service.delete_save(), "测试存档清理失败。")

	print("FOUNDATION_TEST_OK leaders=2 cities=18 cards=60 equipment=12 decks=12 save_roundtrip=ok")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

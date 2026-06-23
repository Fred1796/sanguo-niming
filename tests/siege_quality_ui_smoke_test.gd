extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://siege_quality_ui_smoke_test_save.json"

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main_scene: PackedScene = load("res://game/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var test_save = SaveServiceScript.new(TEST_SAVE_PATH)
	test_save.delete_save()
	main.save_service = test_save
	main._start_new_run("cao_cao")
	await process_frame

	var node := _siege_node("legendary")
	main.run_state.current_node_offer = [node]
	main.run_state.pending_node = node.duplicate(true)
	main.show_node_entry_screen()
	await process_frame
	var enter_button := _find_button(main, "进入攻城")
	_expect(enter_button != null and not enter_button.disabled, "传奇攻城入口没有开放。")

	main._start_pending_common_siege()
	await process_frame
	_expect(main.battle != null, "传奇攻城没有创建战斗。")
	_expect(str(main.battle.encounter.get("quality", "")) == "legendary", "UI进入后没有使用传奇攻城模板。")
	_expect(main.battle.enemy_defense == 54, "传奇攻城UI进入后的城防不正确。")

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("SIEGE_QUALITY_UI_SMOKE_TEST_OK viewport=1280x720 legendary_entry=ok")
	quit(0)


func _siege_node(quality: String) -> Dictionary:
	return {
		"offer_id": "siege-quality-ui-%s" % quality,
		"slot": "advance",
		"slot_name": "推进",
		"node_id": "siege",
		"type": "siege",
		"quality": quality,
		"title": "黄天渠帅城",
		"description": "测试",
		"risk": "测试",
		"reward": "测试",
		"target_city_id": "guandu",
	}


func _find_button(root_node: Node, text: String) -> Button:
	for node in _all_descendants(root_node):
		if node is Button and (node as Button).text == text:
			return node
	return null


func _all_descendants(root_node: Node) -> Array:
	var result := []
	var pending: Array = root_node.get_children()
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		result.append(node)
		pending.append_array(node.get_children())
	return result


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)

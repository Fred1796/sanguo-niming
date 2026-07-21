extends SceneTree

const SaveServiceScript := preload("res://game/save_service.gd")
const TEST_SAVE_PATH := "user://boss_reward_test_save.json"

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_scene: PackedScene = load("res://game/main.tscn")
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var test_save = SaveServiceScript.new(TEST_SAVE_PATH)
	test_save.delete_save()
	main.save_service = test_save

	await _test_boss_reward_sequence(main, test_save)
	_test_awakening_and_ending(main, test_save)

	test_save.delete_save()
	main.queue_free()
	if failed:
		quit(1)
		return
	print("BOSS_REWARD_TEST_OK soul policy awakening ending save=ok")
	quit(0)


func _test_boss_reward_sequence(main, test_save: SaveService) -> void:
	main._start_new_run("cao_cao")
	_prepare_completed_boss(main, "bo_cai")
	var reward: Dictionary = main._make_boss_reward_state("bo_cai")
	main.run_state.set_pending_boss_reward(reward)
	_expect(str(main.run_state.pending_boss_reward.get("phase", "")) == "soul_reward", "波才奖励没有从将魂开始。")
	_expect(main.run_state.pending_boss_reward.get("soul_ids", []).size() == 3, "Boss将魂奖励应展示3个候选。")
	_expect(main.run_state.pending_boss_reward.get("policy_ids", []).size() == 3, "Boss国策奖励应预生成3个候选。")
	main._show_boss_soul_reward_screen()
	await process_frame
	_expect(_count_controls_starting(main, "CardArt_") == 3, "Boss将魂三选一没有显示三张对应卡图。")

	var soul_id := str(main.run_state.pending_boss_reward["soul_ids"][0])
	_expect(main.run_state.claim_boss_soul_reward(soul_id), "无法领取Boss将魂奖励。")
	_expect(main.run_state.owned_soul_ids.has(soul_id), "领取后没有加入将魂收藏。")
	_expect(str(main.run_state.pending_boss_reward.get("phase", "")) == "policy_reward", "领取将魂后没有进入国策奖励。")

	var policy_id := str(main.run_state.pending_boss_reward["policy_ids"][0])
	_expect(main.run_state.claim_boss_policy_reward(policy_id), "无法领取Boss国策奖励。")
	_expect(main.run_state.owned_policy_ids.has(policy_id), "领取后没有加入国策收藏。")
	_expect(main.run_state.pending_boss_reward.is_empty(), "波才国策后应结束Boss奖励。")

	test_save.save_state(main.run_state)
	var restored = test_save.load_state(main.repository)
	_expect(restored != null and restored.owned_policy_ids.has(policy_id), "Boss奖励存档恢复失败。")


func _test_awakening_and_ending(main, _test_save: SaveService) -> void:
	main._start_new_run("liu_bei")
	_prepare_completed_boss(main, "zhang_bao")
	main.run_state.set_pending_boss_reward(main._make_boss_reward_state("zhang_bao"))
	main.run_state.claim_boss_soul_reward(str(main.run_state.pending_boss_reward["soul_ids"][0]))
	main.run_state.claim_boss_policy_reward(str(main.run_state.pending_boss_reward["policy_ids"][0]))
	_expect(str(main.run_state.pending_boss_reward.get("phase", "")) == "awakening", "张宝后没有进入领袖觉醒。")
	_expect(main.run_state.choose_leader_awakening("ghost"), "无法选择领袖鬼觉醒。")
	_expect(main.run_state.leader_awakening == "ghost", "领袖觉醒状态没有写入。")
	_expect(main.run_state.pending_boss_reward.is_empty(), "领袖觉醒后应结束Boss奖励。")

	_prepare_completed_boss(main, "zhang_jiao")
	main.run_state.set_pending_boss_reward(main._make_boss_reward_state("zhang_jiao"))
	main.run_state.claim_boss_soul_reward(str(main.run_state.pending_boss_reward["soul_ids"][0]))
	main.run_state.claim_boss_policy_reward(str(main.run_state.pending_boss_reward["policy_ids"][0]))
	_expect(str(main.run_state.pending_boss_reward.get("phase", "")) == "ending", "张角后没有进入结局阶段。")


func _prepare_completed_boss(main, boss_id: String) -> void:
	var boss: Dictionary = main.repository.get_item("bosses", boss_id)
	main.run_state.choice_count = int(boss.get("trigger_choice", 10))
	main.run_state.stage = int(boss.get("stage", 1))
	main.run_state.boss_preparation = {
		"boss_id": boss_id,
		"heal_used": true,
		"shop_used": true,
	}
	main.run_state.complete_boss(main.run_state.morale, boss_id)


func _count_controls_starting(root_node: Node, prefix: String) -> int:
	var count := 0
	for node in _all_descendants(root_node):
		if node is Control and str(node.name).begins_with(prefix):
			count += 1
	return count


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

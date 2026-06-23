extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const NodeOfferGeneratorScript := preload("res://game/node_offer_generator.gd")
const BattleStateScript := preload("res://game/battle_state.gd")
const CardRewardGeneratorScript := preload("res://game/card_reward_generator.gd")
const EquipmentRewardGeneratorScript := preload("res://game/equipment_reward_generator.gd")
const RecruitGeneratorScript := preload("res://game/recruit_generator.gd")
const ShopGeneratorScript := preload("res://game/shop_generator.gd")
const EncounterGeneratorScript := preload("res://game/encounter_generator.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	if not repository.load_all():
		_fail("数据校验失败：\n%s" % "\n".join(repository.errors))
		quit(1)
		return

	for leader_id in ["cao_cao", "liu_bei"]:
		_test_full_run(repository, leader_id)

	if failed:
		quit(1)
		return
	print("FULL_RUN_BALANCE_TEST_OK leaders=2 choices=30 bosses=3 ending=ok")
	quit(0)


func _test_full_run(repository: DataRepository, leader_id: String) -> void:
	var seed_base := 24000 + (0 if leader_id == "cao_cao" else 1000)
	var run_state = RunStateScript.new()
	run_state.start_new(repository.get_item("leaders", leader_id))
	var node_generator = NodeOfferGeneratorScript.new(repository, seed_base + 1)
	var card_generator = CardRewardGeneratorScript.new(repository, seed_base + 2)
	var equipment_generator = EquipmentRewardGeneratorScript.new(repository, seed_base + 3)
	var recruit_generator = RecruitGeneratorScript.new(repository, seed_base + 4)
	var shop_generator = ShopGeneratorScript.new(repository, seed_base + 5)
	var encounter_generator = EncounterGeneratorScript.new(repository, seed_base + 6)

	var battle_seed := seed_base + 100
	var choice_safety := 0
	while run_state.choice_count < 30 and choice_safety < 80:
		choice_safety += 1
		if not run_state.boss_preparation.is_empty():
			battle_seed = _resolve_boss(
				repository,
				run_state,
				shop_generator,
				equipment_generator,
				encounter_generator,
				battle_seed
			)
			if battle_seed < 0:
				return
			continue

		if run_state.current_node_offer.is_empty():
			run_state.record_generated_offer(node_generator.generate_offer(run_state))
		var offer := _choose_offer(run_state, recruit_generator)
		_expect(not offer.is_empty(), "%s 没有可选择节点。" % leader_id)
		if offer.is_empty():
			return
		_expect(run_state.select_pending_node(str(offer["offer_id"])), "%s 无法锁定节点。" % leader_id)
		battle_seed = _resolve_node(
			repository,
			run_state,
			card_generator,
			equipment_generator,
			recruit_generator,
			shop_generator,
			encounter_generator,
			battle_seed
		)
		if battle_seed < 0:
			return
		_resolve_pending_card_reward(run_state, repository)
		_resolve_pending_equipment_reward(run_state, repository)

	while not run_state.boss_preparation.is_empty():
		battle_seed = _resolve_boss(
			repository,
			run_state,
			shop_generator,
			equipment_generator,
			encounter_generator,
			battle_seed
		)
		if battle_seed < 0:
			return

	_expect(run_state.choice_count == 30, "%s 没有完成30次选择。" % leader_id)
	_expect(run_state.boss_defeated.has("bo_cai"), "%s 没有击败波才。" % leader_id)
	_expect(run_state.boss_defeated.has("zhang_bao"), "%s 没有击败张宝。" % leader_id)
	_expect(run_state.boss_defeated.has("zhang_jiao"), "%s 没有击败张角。" % leader_id)
	_expect(str(run_state.pending_boss_reward.get("phase", "")) == "ending", "%s 没有进入结局阶段。" % leader_id)
	_expect(run_state.player_city_count() >= 4, "%s 完整跑局占城过少。" % leader_id)
	_expect(run_state.deck_card_ids.size() >= 12, "%s 完整跑局牌组异常。" % leader_id)


func _choose_offer(run_state: RunState, recruit_generator: RecruitGenerator) -> Dictionary:
	var offers: Array = run_state.current_node_offer
	if offers.is_empty():
		return {}
	if run_state.morale <= maxi(8, int(floor(float(run_state.max_morale) * 0.35))):
		var rest := _first_offer_of_type(offers, "rest")
		if not rest.is_empty():
			return rest

	var shop := _first_offer_of_type(offers, "shop")
	if not shop.is_empty() and run_state.copper >= 70:
		return shop
	var recruit := _first_affordable_recruit(offers, run_state, recruit_generator)
	if run_state.stage >= 2 and not recruit.is_empty() and run_state.owned_soul_ids.size() < 3:
		return recruit
	var siege := _best_siege_offer(offers, _max_safe_siege_score(run_state))
	if not siege.is_empty() and run_state.morale > maxi(18, int(floor(float(run_state.max_morale) * 0.45))):
		return siege
	if not recruit.is_empty() and run_state.owned_soul_ids.size() < 3:
		return recruit
	if run_state.morale < run_state.max_morale:
		var rest := _first_offer_of_type(offers, "rest")
		if not rest.is_empty():
			return rest
	var fallback_recruit := _first_affordable_recruit(offers, run_state, recruit_generator)
	if not fallback_recruit.is_empty():
		return fallback_recruit
	var encounter := _first_offer_of_type(offers, "encounter")
	if not encounter.is_empty():
		return encounter
	if not shop.is_empty():
		return shop
	var fallback_rest := _first_offer_of_type(offers, "rest")
	if not fallback_rest.is_empty():
		return fallback_rest
	var forced_siege := _best_siege_offer(offers)
	if not forced_siege.is_empty():
		return forced_siege
	return offers[0].duplicate(true)


func _resolve_node(
	repository: DataRepository,
	run_state: RunState,
	card_generator: CardRewardGenerator,
	equipment_generator: EquipmentRewardGenerator,
	recruit_generator: RecruitGenerator,
	shop_generator: ShopGenerator,
	encounter_generator: EncounterGenerator,
	battle_seed: int
) -> int:
	match str(run_state.pending_node.get("type", "")):
		"siege":
			var battle = BattleStateScript.new(repository, battle_seed)
			battle.start_common_siege(run_state, run_state.pending_node)
			_auto_play_battle(battle, run_state)
			if battle.result == "retreat":
				run_state.complete_retreat(battle.player_morale)
				return battle_seed + 1
			_expect(
				battle.result == "victory",
				"完整跑局攻城失败：%s / %s。\n%s" % [
					run_state.leader_id,
					str(run_state.pending_node.get("quality", "")),
					_battle_failure_details(run_state, battle),
				]
			)
			if battle.result != "victory":
				return -1
			run_state.complete_siege(battle.player_morale)
			var rewards := card_generator.generate(
				run_state.stage,
				str(run_state.pending_node.get("quality", "common")),
				run_state.leader_id,
				3
			)
			if not rewards.is_empty():
				run_state.set_pending_card_reward(rewards)
			return battle_seed + 1
		"rest":
			var option := "recover" if run_state.morale < run_state.max_morale else "prepare"
			var summary := run_state.complete_rest(option)
			_expect(not summary.is_empty(), "完整跑局修整结算失败。")
			if str(summary.get("reward_type", "")) == "card":
				var quality := str(summary.get("quality", "common"))
				var rarities := ["common", "rare"] if quality == "rare" else ["rare", "epic"]
				run_state.set_pending_card_reward(card_generator.generate_from_rarities(run_state.leader_id, rarities, 3))
			elif str(summary.get("reward_type", "")) == "equipment":
				run_state.set_pending_equipment_reward(equipment_generator.generate(run_state.owned_equipment_ids, 3, run_state.owned_policy_ids))
			return battle_seed
		"recruit":
			var quality := str(run_state.pending_node.get("quality", "common"))
			var options := recruit_generator.generate(
				quality,
				run_state.leader_id,
				run_state.owned_soul_ids,
				3,
				run_state.owned_policy_ids
			)
			var summary := run_state.begin_recruit(options, recruit_generator.cost_for_quality(quality))
			_expect(not summary.is_empty(), "完整跑局招募结算失败。")
			if not run_state.pending_recruit_options.is_empty():
				var option := _best_recruit_option(run_state.pending_recruit_options, repository)
				if not option.is_empty():
					run_state.claim_recruit_option(str(option["kind"]), str(option["id"]))
					if str(option["kind"]) == "soul":
						_assign_first_empty_soul(run_state, str(option["id"]), repository)
			return battle_seed
		"shop":
			var shop_data := shop_generator.generate(
				str(run_state.pending_node.get("quality", "common")),
				run_state.leader_id,
				run_state.owned_soul_ids,
				run_state.owned_equipment_ids,
				run_state.owned_policy_ids
			)
			var summary := run_state.begin_shop(shop_data)
			_expect(not summary.is_empty(), "完整跑局商店结算失败。")
			_buy_one_affordable_shop_item(run_state, repository)
			run_state.leave_shop()
			return battle_seed
		"encounter":
			var quality := str(run_state.pending_node.get("quality", "common"))
			var event := encounter_generator.generate_event(quality)
			var summary := run_state.begin_encounter(str(event.get("id", "")), quality)
			_expect(not summary.is_empty(), "完整跑局奇遇开启失败。")
			run_state.complete_encounter()
			return battle_seed
		_:
			_fail("未知节点类型：%s。" % str(run_state.pending_node.get("type", "")))
			return battle_seed


func _resolve_boss(
	repository: DataRepository,
	run_state: RunState,
	shop_generator: ShopGenerator,
	equipment_generator: EquipmentRewardGenerator,
	encounter_generator: EncounterGenerator,
	battle_seed: int
) -> int:
	var boss_id := str(run_state.boss_preparation.get("boss_id", ""))
	var boss := repository.get_item("bosses", boss_id)
	run_state.use_boss_preparation_rest(int(boss.get("preparation_heal", 0)))
	var shop_data := shop_generator.generate(
		str(boss.get("preparation_shop_quality", "legendary")),
		run_state.leader_id,
		run_state.owned_soul_ids,
		run_state.owned_equipment_ids,
		run_state.owned_policy_ids
	)
	if run_state.begin_boss_preparation_shop(shop_data):
		_buy_one_affordable_shop_item(run_state, repository)
		run_state.leave_shop()

	var battle = BattleStateScript.new(repository, battle_seed)
	battle.start_boss_battle(run_state, boss)
	_auto_play_battle(battle, run_state)
	_expect(
		battle.result == "victory",
		"完整跑局Boss失败：%s / %s。\n%s" % [
			run_state.leader_id,
			boss_id,
			_battle_failure_details(run_state, battle),
		]
	)
	if battle.result != "victory":
		return -1

	var summary := run_state.complete_boss(battle.player_morale, boss_id)
	_expect(not summary.is_empty(), "完整跑局Boss结算失败：%s。" % boss_id)
	run_state.set_pending_boss_reward(_make_boss_reward_state(repository, run_state, equipment_generator, encounter_generator, boss_id))
	_resolve_boss_reward(run_state)
	return battle_seed + 1


func _make_boss_reward_state(
	repository: DataRepository,
	run_state: RunState,
	equipment_generator: EquipmentRewardGenerator,
	encounter_generator: EncounterGenerator,
	boss_id: String
) -> Dictionary:
	var soul_ids := encounter_generator.generate_souls(run_state.leader_id, run_state.owned_soul_ids, 3)
	var policy_ids := _policy_candidates(repository, run_state, 3)
	var reward := {
		"boss_id": boss_id,
		"phase": "soul_reward",
		"soul_ids": soul_ids,
		"equipment_ids": [],
		"policy_ids": policy_ids,
	}
	if soul_ids.is_empty():
		reward["phase"] = "equipment_reward"
		reward["equipment_ids"] = equipment_generator.generate(run_state.owned_equipment_ids, 3, run_state.owned_policy_ids)
	return reward


func _resolve_boss_reward(run_state: RunState) -> void:
	var safety := 0
	while not run_state.pending_boss_reward.is_empty() and safety < 6:
		safety += 1
		match str(run_state.pending_boss_reward.get("phase", "")):
			"soul_reward":
				var soul_ids: Array = run_state.pending_boss_reward.get("soul_ids", [])
				_expect(not soul_ids.is_empty(), "Boss将魂奖励为空。")
				if not soul_ids.is_empty():
					var soul_id := str(soul_ids[0])
					run_state.claim_boss_soul_reward(soul_id)
					_assign_first_empty_soul(run_state, soul_id, null)
			"equipment_reward":
				var equipment_ids: Array = run_state.pending_boss_reward.get("equipment_ids", [])
				_expect(not equipment_ids.is_empty(), "Boss装备奖励为空。")
				if not equipment_ids.is_empty():
					run_state.claim_boss_equipment_reward(str(equipment_ids[0]))
			"policy_reward":
				var policy_ids: Array = run_state.pending_boss_reward.get("policy_ids", [])
				_expect(not policy_ids.is_empty(), "Boss国策奖励为空。")
				if not policy_ids.is_empty():
					run_state.claim_boss_policy_reward(_best_policy_id(policy_ids))
			"awakening":
				run_state.choose_leader_awakening("god")
			"ending":
				return
			_:
				_fail("未知Boss奖励阶段：%s。" % str(run_state.pending_boss_reward.get("phase", "")))
				return


func _resolve_pending_card_reward(run_state: RunState, repository: DataRepository) -> void:
	if run_state.pending_card_reward_ids.is_empty():
		return
	var best_card_id := ""
	var best_score := -999
	for card_id_value in run_state.pending_card_reward_ids:
		var card_id := str(card_id_value)
		var card := repository.get_item("cards", card_id)
		var score := _rarity_score(str(card.get("rarity", ""))) * 20
		score += int(card.get("cost", 0))
		if str(card.get("type", "")) == "corps":
			score += 4
		if str(card.get("type", "")) == "tactic":
			score += 2
		if score > best_score:
			best_score = score
			best_card_id = card_id
	if not best_card_id.is_empty():
		run_state.claim_card_reward(best_card_id)


func _resolve_pending_equipment_reward(run_state: RunState, repository: DataRepository) -> void:
	if run_state.pending_equipment_reward_ids.is_empty():
		return
	var best_equipment_id := ""
	var best_score := -999
	for equipment_id_value in run_state.pending_equipment_reward_ids:
		var equipment_id := str(equipment_id_value)
		var equipment := repository.get_item("equipment", equipment_id)
		var score := _equipment_score(equipment)
		if score > best_score:
			best_score = score
			best_equipment_id = equipment_id
	if not best_equipment_id.is_empty():
		run_state.claim_equipment_reward(best_equipment_id)


func _best_recruit_option(options: Array, repository: DataRepository) -> Dictionary:
	var best := {}
	var best_score := -999
	for option in options:
		var option_id := str(option.get("id", ""))
		var score := 0
		if str(option.get("kind", "")) == "soul":
			score = 100 + int(repository.get_item("souls", option_id).get("cost", 0))
		else:
			var card := repository.get_item("cards", option_id)
			score = _rarity_score(str(card.get("rarity", ""))) * 20 + int(card.get("cost", 0))
		if score > best_score:
			best_score = score
			best = option.duplicate(true)
	return best


func _auto_play_battle(battle: BattleState, run_state: RunState) -> void:
	var safety_turns := 0
	while battle.result == "" and safety_turns < 70:
		safety_turns += 1
		_resolve_pending_choice(battle)
		if not battle.leader_active_used:
			if battle.leader_id == "cao_cao":
				battle.use_leader_active("momentum")
			else:
				var empty_index := _first_empty(battle.player_front)
				if empty_index >= 0:
					battle.use_leader_active("support", empty_index)

		var action_safety := 0
		var played_card := true
		while played_card and battle.result == "" and action_safety < 50:
			action_safety += 1
			played_card = false
			_resolve_pending_choice(battle)
			var hand_index := _best_playable_card_index(battle)
			if hand_index >= 0:
				var targets := battle.get_play_targets(hand_index)
				var target := _best_play_target(battle, targets)
				if battle.play_card(hand_index, target):
					played_card = true

		_resolve_pending_choice(battle)
		for zone in ["player_rear", "player_front"]:
			var slot_count := battle.player_rear.size() if zone == "player_rear" else battle.player_front.size()
			for attacker_index in range(slot_count):
				var attack_safety := 0
				while battle.result == "" and attack_safety < 3:
					attack_safety += 1
					var targets := battle.get_unit_attack_targets(zone, attacker_index)
					if targets.is_empty():
						break
					var target := _best_attack_target(targets)
					battle.player_unit_attack(zone, attacker_index, target)

		if battle.result == "":
			if battle.can_retreat() and battle.player_morale <= maxi(8, int(floor(float(battle.player_max_morale) * 0.20))):
				battle.retreat()
				break
			battle.end_player_turn(run_state)


func _best_playable_card_index(battle: BattleState) -> int:
	var best_index := -1
	var best_cost := -1
	for hand_index in range(battle.hand.size()):
		var targets := battle.get_play_targets(hand_index)
		if targets.is_empty():
			continue
		var card := battle._get_player_card(str(battle.hand[hand_index]))
		if ["corps", "soul"].has(str(card.get("type", ""))) and not _has_empty_play_target(battle, targets):
			continue
		var cost := battle.get_card_cost(hand_index)
		if best_index < 0 or cost > best_cost:
			best_index = hand_index
			best_cost = cost
	return best_index


func _has_empty_play_target(battle: BattleState, targets: Array) -> bool:
	for target_value in targets:
		var target := str(target_value)
		var parts := target.split(":")
		if parts.size() != 2:
			continue
		var index := int(parts[1])
		match str(parts[0]):
			"player_front":
				if index >= 0 and index < battle.player_front.size() and battle.player_front[index] == null:
					return true
			"player_rear":
				if index >= 0 and index < battle.player_rear.size() and battle.player_rear[index] == null:
					return true
	return false


func _best_play_target(_battle: BattleState, targets: Array) -> String:
	if targets.is_empty():
		return "none"
	for prefix in ["enemy_rear", "enemy_front", "enemy_defense", "player_front", "player_rear"]:
		for target in targets:
			if str(target) == prefix or str(target).begins_with(prefix):
				return str(target)
	return str(targets[0])


func _best_attack_target(targets: Array) -> String:
	for target in targets:
		if str(target).begins_with("enemy_rear"):
			return str(target)
	for target in targets:
		if str(target) == "enemy_defense":
			return str(target)
	for target in targets:
		if str(target).begins_with("enemy_front"):
			return str(target)
	return str(targets[0])


func _resolve_pending_choice(battle: BattleState) -> void:
	var safety := 0
	while not battle.pending_choice.is_empty() and safety < 10:
		safety += 1
		match battle.pending_choice:
			"foresight":
				battle.resolve_foresight(true)
			"press":
				battle.resolve_press_choice("order")
			"discard":
				battle.discard_pending_card(maxi(0, battle.hand.size() - 1))
			_:
				return


func _buy_one_affordable_shop_item(run_state: RunState, repository: DataRepository) -> void:
	if run_state.pending_shop.is_empty():
		return
	var items: Array = run_state.pending_shop.get("items", [])
	var best_slot := ""
	var best_score := -999
	for item in items:
		if bool(item.get("sold", false)) or run_state.copper < int(item.get("price", 0)):
			continue
		var score := 0
		match str(item.get("kind", "")):
			"soul":
				score = 40
			"equipment":
				score = 30 + _equipment_score(repository.get_item("equipment", str(item.get("id", ""))))
			"card":
				score = 20
		score += _rarity_score(str(item.get("rarity", "")))
		if score > best_score:
			best_score = score
			best_slot = str(item.get("slot_id", ""))
	if not best_slot.is_empty():
		var before_souls := run_state.owned_soul_ids.duplicate()
		run_state.purchase_shop_item(best_slot)
		for soul_id_value in run_state.owned_soul_ids:
			var soul_id := str(soul_id_value)
			if not before_souls.has(soul_id):
				_assign_first_empty_soul(run_state, soul_id, repository)


func _assign_first_empty_soul(run_state: RunState, soul_id: String, repository) -> void:
	if run_state.soul_loadout.has(soul_id):
		return
	var awakened := false
	if repository != null:
		awakened = bool(repository.get_item("souls", soul_id).get("awakened", false))
	var start_index := 3 if awakened else 0
	for slot_index in range(start_index, run_state.soul_loadout.size()):
		if str(run_state.soul_loadout[slot_index]).is_empty():
			run_state.assign_soul_to_loadout(soul_id, slot_index, awakened)
			return


func _policy_candidates(repository: DataRepository, run_state: RunState, count: int) -> Array:
	var candidates := []
	for policy in repository.get_all("policies"):
		var policy_id := str(policy.get("id", ""))
		if policy_id.is_empty() or run_state.owned_policy_ids.has(policy_id):
			continue
		candidates.append(policy_id)
	candidates.sort_custom(func(a, b): return _policy_score(str(a)) > _policy_score(str(b)))
	var result := []
	for policy_id in candidates:
		result.append(policy_id)
		if result.size() >= count:
			return result
	return result


func _first_offer_of_type(offers: Array, node_type: String) -> Dictionary:
	for offer in offers:
		if str(offer.get("type", "")) == node_type:
			return offer.duplicate(true)
	return {}


func _first_affordable_recruit(offers: Array, run_state: RunState, recruit_generator: RecruitGenerator) -> Dictionary:
	var best := {}
	var best_score := -999
	for offer in offers:
		if str(offer.get("type", "")) != "recruit":
			continue
		if run_state.copper >= recruit_generator.cost_for_quality(str(offer.get("quality", "common"))):
			var score := _rarity_score(str(offer.get("quality", "common")))
			if score > best_score:
				best_score = score
				best = offer.duplicate(true)
	return best


func _best_siege_offer(offers: Array, max_quality_score := 99) -> Dictionary:
	var best := {}
	var best_score := 999
	for offer in offers:
		if str(offer.get("type", "")) != "siege":
			continue
		var score := _rarity_score(str(offer.get("quality", "common")))
		if score > max_quality_score:
			continue
		if best.is_empty() or score < best_score:
			best = offer.duplicate(true)
			best_score = score
	return best


func _max_safe_siege_score(run_state: RunState) -> int:
	return 1


func _rarity_score(rarity: String) -> int:
	match rarity:
		"common":
			return 1
		"rare":
			return 2
		"epic":
			return 3
		"legendary":
			return 4
		"destiny":
			return 5
		_:
			return 0


func _equipment_score(equipment: Dictionary) -> int:
	match str(equipment.get("id", "")):
		"taiping_talisman":
			return 120
		"green_dragon_blade":
			return 105
		"mengde_new_book":
			return 100
		"red_hare":
			return 85
		"heaven_reliant_sword":
			return 80
		"black_iron_armor":
			return 75
		"seven_star_sword":
			return 70
		"old_war_banner":
			return 65
		"baggage_seal":
			return 60
		"iron_scale_armor":
			return 55
		"supply_cart":
			return 40
		"dilu":
			return 35
		_:
			return _rarity_score(str(equipment.get("rarity", ""))) * 10


func _best_policy_id(policy_ids: Array) -> String:
	var best_policy_id := ""
	var best_score := -999
	for policy_id_value in policy_ids:
		var policy_id := str(policy_id_value)
		var score := _policy_score(policy_id)
		if score > best_score:
			best_score = score
			best_policy_id = policy_id
	return best_policy_id


func _policy_score(policy_id: String) -> int:
	match policy_id:
		"break_yellow_heaven":
			return 110
		"vanguard_order":
			return 100
		"prefecture_defense":
			return 90
		"myriad_soul_banner":
			return 85
		"reverse_fate_edict":
			return 80
		"investiture_altar":
			return 75
		"open_armory":
			return 70
		"talent_hall":
			return 65
		"tuntian_system":
			return 60
		"command_emperor":
			return 50
		_:
			return 0


func _first_empty(slots: Array) -> int:
	for index in range(slots.size()):
		if slots[index] == null:
			return index
	return -1


func _battle_failure_details(run_state: RunState, battle: BattleState) -> String:
	var recent_logs := battle.log_entries.slice(maxi(0, battle.log_entries.size() - 10), battle.log_entries.size())
	var summary_text := battle.battle_summary_text().replace("\n", " / ")
	var offer_bits := []
	for offer in run_state.current_node_offer:
		offer_bits.append("%s/%s/%s" % [
			str(offer.get("slot", "")),
			str(offer.get("type", "")),
			str(offer.get("quality", "")),
		])
	return "choices=%d stage=%d morale=%d/%d copper=%d cities=%d deck=%d souls=%s equipment=%s policies=%s offers=%s enemy_defense=%d/%d turns=%d summary=%s logs=%s" % [
		run_state.choice_count,
		run_state.stage,
		battle.player_morale,
		battle.player_max_morale,
		run_state.copper,
		run_state.player_city_count(),
		run_state.deck_card_ids.size(),
		str(run_state.soul_loadout),
		str(run_state.owned_equipment_ids),
		str(run_state.owned_policy_ids),
		" | ".join(offer_bits),
		battle.enemy_defense,
		battle.enemy_max_defense,
		battle.player_turn,
		summary_text,
		" | ".join(recent_logs),
	]


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	failed = true
	push_error(message)

class_name RunState
extends RefCounted

const SAVE_VERSION := 1

var save_version := SAVE_VERSION
var leader_id := ""
var leader_awakening := ""
var choice_count := 0
var stage := 1
var morale := 0
var max_morale := 0
var copper := 0
var threat := 0
var gaze := 0
var owned_city_ids: Array = []
var deck_card_ids: Array = []
var owned_soul_ids: Array = []
var soul_loadout: Array = ["", "", "", "", ""]
var owned_equipment_ids: Array = []
var owned_policy_ids: Array = []
var delete_count := 0
var delete_price_reduction := 0
var boss_defeated: Array = []
var boss_preparation: Dictionary = {}
var soul_awakening_progress: Dictionary = {}
var current_node_offer: Array = []
var pending_node: Dictionary = {}
var node_offer_round := 0
var rounds_without_shop := 0
var rounds_without_rest := 0
var used_equipment_state: Dictionary = {}
var pending_card_reward_ids: Array = []
var pending_equipment_reward_ids: Array = []
var pending_recruit_options: Array = []
var pending_shop: Dictionary = {}
var pending_encounter: Dictionary = {}
var pending_boss_reward: Dictionary = {}
var started_at_unix := 0
var last_saved_at_unix := 0
var load_error := ""


func start_new(leader: Dictionary) -> void:
	save_version = SAVE_VERSION
	leader_id = str(leader["id"])
	leader_awakening = ""
	choice_count = 0
	stage = 1
	morale = int(leader["morale"])
	max_morale = int(leader["morale"])
	copper = int(leader["copper"])
	threat = int(leader["threat"])
	gaze = int(leader["gaze"])
	owned_city_ids = [str(leader["start_city_id"])]
	deck_card_ids = _copy_array(leader["initial_deck"])
	owned_soul_ids = []
	soul_loadout = ["", "", "", "", ""]
	owned_equipment_ids = []
	owned_policy_ids = []
	delete_count = 0
	delete_price_reduction = 0
	boss_defeated = []
	boss_preparation = {}
	soul_awakening_progress = {}
	current_node_offer = []
	pending_node = {}
	node_offer_round = 0
	rounds_without_shop = 0
	rounds_without_rest = 0
	used_equipment_state = {}
	pending_card_reward_ids = []
	pending_equipment_reward_ids = []
	pending_recruit_options = []
	pending_shop = {}
	pending_encounter = {}
	pending_boss_reward = {}
	started_at_unix = int(Time.get_unix_time_from_system())
	last_saved_at_unix = started_at_unix
	load_error = ""


func load_from_dict(payload: Dictionary, repository: DataRepository) -> bool:
	load_error = ""
	if int(payload.get("save_version", -1)) != SAVE_VERSION:
		load_error = "存档版本不兼容。"
		return false

	var loaded_leader_id := str(payload.get("leader_id", ""))
	if not repository.has_item("leaders", loaded_leader_id):
		load_error = "存档引用了不存在的领袖：%s。" % loaded_leader_id
		return false

	var loaded_cities := _copy_array(payload.get("owned_city_ids", []))
	if loaded_cities.is_empty():
		load_error = "存档没有任何已占领城市。"
		return false
	for city_id_value in loaded_cities:
		if not repository.has_item("cities", str(city_id_value)):
			load_error = "存档引用了不存在的城市：%s。" % str(city_id_value)
			return false

	var loaded_deck := _copy_array(payload.get("deck_card_ids", []))
	for card_id_value in loaded_deck:
		if not repository.has_item("cards", str(card_id_value)):
			load_error = "存档引用了不存在的卡牌：%s。" % str(card_id_value)
			return false

	var loaded_equipment := _copy_array(payload.get("owned_equipment_ids", []))
	for equipment_id_value in loaded_equipment:
		if not repository.has_item("equipment", str(equipment_id_value)):
			load_error = "存档引用了不存在的装备：%s。" % str(equipment_id_value)
			return false

	var loaded_policies := _copy_array(payload.get("owned_policy_ids", []))
	var seen_policy_ids := {}
	for policy_id_value in loaded_policies:
		var policy_id := str(policy_id_value)
		if not repository.has_item("policies", policy_id) or seen_policy_ids.has(policy_id):
			load_error = "存档引用了无效或重复的国策：%s。" % policy_id
			return false
		seen_policy_ids[policy_id] = true

	var loaded_souls := _copy_array(payload.get("owned_soul_ids", []))
	var seen_owned_souls := {}
	var seen_owned_soul_bases := {}
	for soul_id_value in loaded_souls:
		var soul_id := str(soul_id_value)
		if not repository.has_item("souls", soul_id) or seen_owned_souls.has(soul_id):
			load_error = "存档引用了无效或重复的将魂：%s。" % soul_id
			return false
		var base_soul_id := _soul_base_id(repository, soul_id)
		if seen_owned_soul_bases.has(base_soul_id):
			load_error = "存档同时拥有同一武将的原版和觉醒版：%s。" % base_soul_id
			return false
		seen_owned_souls[soul_id] = true
		seen_owned_soul_bases[base_soul_id] = true

	var loaded_soul_loadout := _normalized_soul_loadout(payload.get("soul_loadout", []))
	var seen_loadout_souls := {}
	var seen_loadout_soul_bases := {}
	for slot_index in range(loaded_soul_loadout.size()):
		var soul_id_value = loaded_soul_loadout[slot_index]
		var soul_id := str(soul_id_value)
		if soul_id.is_empty():
			continue
		if not loaded_souls.has(soul_id) or seen_loadout_souls.has(soul_id):
			load_error = "存档中的将魂出战编成无效：%s。" % soul_id
			return false
		if bool(repository.get_item("souls", soul_id).get("awakened", false)) and slot_index < 3:
			load_error = "觉醒将魂只能进入两个觉醒槽。"
			return false
		var loadout_base_soul_id := _soul_base_id(repository, soul_id)
		if seen_loadout_soul_bases.has(loadout_base_soul_id):
			load_error = "出战编成不能同时包含同一武将的原版和觉醒版：%s。" % loadout_base_soul_id
			return false
		seen_loadout_souls[soul_id] = true
		seen_loadout_soul_bases[loadout_base_soul_id] = true

	var loaded_card_rewards := _copy_array(payload.get("pending_card_reward_ids", []))
	if loaded_card_rewards.size() > 4:
		load_error = "存档中的待领取卡牌奖励数量无效。"
		return false
	var seen_reward_ids := {}
	for card_id_value in loaded_card_rewards:
		var card_id := str(card_id_value)
		if not repository.has_item("cards", card_id):
			load_error = "存档引用了不存在的待领取卡牌：%s。" % card_id
			return false
		if not bool(repository.get_item("cards", card_id).get("collectible", false)):
			load_error = "存档中的待领取卡牌不可收集：%s。" % card_id
			return false
		if seen_reward_ids.has(card_id):
			load_error = "存档中的待领取卡牌奖励存在重复项。"
			return false
		seen_reward_ids[card_id] = true

	var loaded_equipment_rewards := _copy_array(payload.get("pending_equipment_reward_ids", []))
	if loaded_equipment_rewards.size() > 4:
		load_error = "存档中的待领取装备奖励数量无效。"
		return false
	var seen_equipment_ids := {}
	for equipment_id_value in loaded_equipment_rewards:
		var equipment_id := str(equipment_id_value)
		if not repository.has_item("equipment", equipment_id):
			load_error = "存档引用了不存在的待领取装备：%s。" % equipment_id
			return false
		if loaded_equipment.has(equipment_id) or seen_equipment_ids.has(equipment_id):
			load_error = "存档中的待领取装备奖励存在重复项。"
			return false
		seen_equipment_ids[equipment_id] = true

	var loaded_recruit_options := _copy_array(payload.get("pending_recruit_options", []))
	if loaded_recruit_options.size() > 3:
		load_error = "存档中的招募候选数量无效。"
		return false
	var seen_recruit_ids := {}
	for option in loaded_recruit_options:
		if not option is Dictionary:
			load_error = "存档中的招募候选格式无效。"
			return false
		var kind := str(option.get("kind", ""))
		var item_id := str(option.get("id", ""))
		if seen_recruit_ids.has(item_id):
			load_error = "存档中的招募候选存在重复项。"
			return false
		if kind == "card":
			if not repository.has_item("cards", item_id):
				load_error = "存档中的招募卡牌不存在：%s。" % item_id
				return false
			var recruit_card := repository.get_item("cards", item_id)
			if not bool(recruit_card.get("collectible", false)) or str(recruit_card.get("type", "")) != "corps":
				load_error = "存档中的招募卡牌不是可收集军团：%s。" % item_id
				return false
		elif kind == "soul":
			if not repository.has_item("souls", item_id) or loaded_souls.has(item_id):
				load_error = "存档中的招募将魂无效：%s。" % item_id
				return false
		else:
			load_error = "存档中的招募候选类型无效。"
			return false
		seen_recruit_ids[item_id] = true

	var loaded_shop := _copy_dictionary(payload.get("pending_shop", {}))
	if not loaded_shop.is_empty() and not _validate_saved_shop(
		loaded_shop,
		repository,
		loaded_souls,
		loaded_equipment
	):
		return false
	if not loaded_shop.is_empty():
		_normalize_saved_shop(loaded_shop)

	var loaded_encounter := _copy_dictionary(payload.get("pending_encounter", {}))
	if not loaded_encounter.is_empty() and not _validate_saved_encounter(loaded_encounter, repository):
		return false
	if not loaded_encounter.is_empty():
		_normalize_saved_encounter(loaded_encounter)

	var loaded_boss_preparation := _copy_dictionary(payload.get("boss_preparation", {}))
	if (
		not loaded_boss_preparation.is_empty()
		and not _validate_saved_boss_preparation(loaded_boss_preparation, repository)
	):
		return false
	if not loaded_boss_preparation.is_empty():
		_normalize_saved_boss_preparation(loaded_boss_preparation)
	if str(loaded_shop.get("source", "")) == "boss_preparation":
		if (
			loaded_boss_preparation.is_empty()
			or not bool(loaded_boss_preparation.get("shop_used", false))
			or str(loaded_shop.get("boss_id", ""))
			!= str(loaded_boss_preparation.get("boss_id", ""))
		):
			load_error = "存档中的Boss准备商店与准备状态不匹配。"
			return false

	var loaded_boss_defeated := _copy_array(payload.get("boss_defeated", []))
	var seen_defeated_bosses := {}
	for boss_id_value in loaded_boss_defeated:
		var boss_id := str(boss_id_value)
		if not repository.has_item("bosses", boss_id) or seen_defeated_bosses.has(boss_id):
			load_error = "存档引用了无效或重复的已击败Boss：%s。" % boss_id
			return false
		seen_defeated_bosses[boss_id] = true
	if (
		not loaded_boss_preparation.is_empty()
		and loaded_boss_defeated.has(str(loaded_boss_preparation.get("boss_id", "")))
	):
		load_error = "存档中的Boss不能同时处于已击败与准备状态。"
		return false

	var loaded_offer := _copy_array(payload.get("current_node_offer", []))
	if not loaded_offer.is_empty() and loaded_offer.size() != 3:
		load_error = "存档中的三选一候选数量无效。"
		return false
	for offer in loaded_offer:
		if not _validate_saved_offer(offer, repository):
			return false

	var loaded_pending := _copy_dictionary(payload.get("pending_node", {}))
	if not loaded_pending.is_empty():
		if not _validate_saved_offer(loaded_pending, repository):
			return false
		var pending_offer_id := str(loaded_pending.get("offer_id", ""))
		var pending_exists := false
		for offer in loaded_offer:
			if str(offer.get("offer_id", "")) == pending_offer_id:
				pending_exists = true
				break
		if not pending_exists:
			load_error = "存档中锁定的节点不属于当前三选一。"
			return false

	var loaded_boss_reward := _copy_dictionary(payload.get("pending_boss_reward", {}))
	if not loaded_boss_reward.is_empty() and not _validate_saved_boss_reward(loaded_boss_reward, repository):
		return false
	_normalize_saved_boss_reward(loaded_boss_reward)

	save_version = SAVE_VERSION
	leader_id = loaded_leader_id
	leader_awakening = str(payload.get("leader_awakening", ""))
	choice_count = clampi(int(payload.get("choice_count", 0)), 0, 30)
	stage = clampi(int(payload.get("stage", 1)), 1, 3)
	max_morale = maxi(1, int(payload.get("max_morale", 1)))
	morale = clampi(int(payload.get("morale", max_morale)), 0, max_morale)
	copper = maxi(0, int(payload.get("copper", 0)))
	threat = clampi(int(payload.get("threat", 0)), 0, 100)
	gaze = clampi(int(payload.get("gaze", 0)), 0, 100)
	owned_city_ids = loaded_cities
	deck_card_ids = loaded_deck
	owned_soul_ids = loaded_souls
	soul_loadout = loaded_soul_loadout
	owned_equipment_ids = loaded_equipment
	owned_policy_ids = loaded_policies
	delete_count = maxi(0, int(payload.get("delete_count", 0)))
	delete_price_reduction = maxi(0, int(payload.get("delete_price_reduction", 0)))
	boss_defeated = loaded_boss_defeated
	boss_preparation = loaded_boss_preparation
	soul_awakening_progress = _copy_dictionary(payload.get("soul_awakening_progress", {}))
	current_node_offer = loaded_offer
	pending_node = loaded_pending
	node_offer_round = maxi(0, int(payload.get("node_offer_round", 0)))
	rounds_without_shop = maxi(0, int(payload.get("rounds_without_shop", 0)))
	rounds_without_rest = maxi(0, int(payload.get("rounds_without_rest", 0)))
	used_equipment_state = _copy_dictionary(payload.get("used_equipment_state", {}))
	pending_card_reward_ids = loaded_card_rewards
	pending_equipment_reward_ids = loaded_equipment_rewards
	pending_recruit_options = loaded_recruit_options
	pending_shop = loaded_shop
	pending_encounter = loaded_encounter
	pending_boss_reward = loaded_boss_reward
	started_at_unix = int(payload.get("started_at_unix", Time.get_unix_time_from_system()))
	last_saved_at_unix = int(payload.get("last_saved_at_unix", started_at_unix))
	_start_boss_preparation_if_due()
	return true


func to_dict() -> Dictionary:
	return {
		"save_version": save_version,
		"leader_id": leader_id,
		"choice_count": choice_count,
		"stage": stage,
		"morale": morale,
		"max_morale": max_morale,
		"copper": copper,
		"threat": threat,
		"gaze": gaze,
		"owned_city_ids": _copy_array(owned_city_ids),
		"deck_card_ids": _copy_array(deck_card_ids),
		"owned_soul_ids": _copy_array(owned_soul_ids),
		"soul_loadout": _copy_array(soul_loadout),
		"owned_equipment_ids": _copy_array(owned_equipment_ids),
		"owned_policy_ids": _copy_array(owned_policy_ids),
		"delete_count": delete_count,
		"delete_price_reduction": delete_price_reduction,
		"boss_defeated": _copy_array(boss_defeated),
		"boss_preparation": boss_preparation.duplicate(true),
		"soul_awakening_progress": soul_awakening_progress.duplicate(true),
		"current_node_offer": current_node_offer.duplicate(true),
		"pending_node": pending_node.duplicate(true),
		"node_offer_round": node_offer_round,
		"rounds_without_shop": rounds_without_shop,
		"rounds_without_rest": rounds_without_rest,
		"used_equipment_state": used_equipment_state.duplicate(true),
		"pending_card_reward_ids": _copy_array(pending_card_reward_ids),
		"pending_equipment_reward_ids": _copy_array(pending_equipment_reward_ids),
		"pending_recruit_options": pending_recruit_options.duplicate(true),
		"pending_shop": pending_shop.duplicate(true),
		"pending_encounter": pending_encounter.duplicate(true),
		"pending_boss_reward": pending_boss_reward.duplicate(true),
		"started_at_unix": started_at_unix,
		"last_saved_at_unix": last_saved_at_unix,
	}


func player_city_count() -> int:
	return owned_city_ids.size()


func record_generated_offer(offer: Array) -> void:
	current_node_offer = offer.duplicate(true)
	pending_node = {}
	node_offer_round += 1

	var has_shop := false
	var has_rest := false
	for node in current_node_offer:
		if str(node.get("type", "")) == "shop":
			has_shop = true
		if str(node.get("type", "")) == "rest":
			has_rest = true
	rounds_without_shop = 0 if has_shop else rounds_without_shop + 1
	rounds_without_rest = 0 if has_rest else rounds_without_rest + 1


func select_pending_node(offer_id: String) -> bool:
	for node in current_node_offer:
		if str(node.get("offer_id", "")) == offer_id:
			pending_node = node.duplicate(true)
			return true
	return false


func complete_siege(battle_morale: int) -> Dictionary:
	var quality := str(pending_node.get("quality", "common"))
	var target_city_id := str(pending_node.get("target_city_id", ""))
	var copper_rewards := {
		"common": 12,
		"rare": 20,
		"epic": 35,
		"legendary": 50,
		"destiny": 60,
	}
	var threat_rewards := {
		"common": 3,
		"rare": 5,
		"epic": 8,
		"legendary": 12,
		"destiny": 8,
	}

	morale = clampi(battle_morale, 0, max_morale)
	if not target_city_id.is_empty() and not owned_city_ids.has(target_city_id):
		owned_city_ids.append(target_city_id)
	copper += int(copper_rewards.get(quality, 0))
	threat = clampi(threat + int(threat_rewards.get(quality, 0)), 0, 100)
	if quality == "destiny":
		gaze = clampi(gaze + 10, 0, 100)

	var income := _finish_choice(false)
	return {
		"quality": quality,
		"city_id": target_city_id,
		"copper_reward": int(copper_rewards.get(quality, 0)),
		"income": income,
	}


func complete_rest(option: String) -> Dictionary:
	if str(pending_node.get("type", "")) != "rest":
		return {}
	var quality := str(pending_node.get("quality", "common"))
	var heal_table := {
		"recover": {"common": 12, "rare": 18, "epic": 24, "legendary": 30},
		"prepare": {"common": 6, "rare": 9, "epic": 12, "legendary": 15},
	}
	var copper_table := {
		"recover": {"common": 0, "rare": 10, "epic": 20, "legendary": 0},
		"prepare": {"common": 10, "rare": 0, "epic": 0, "legendary": 0},
	}
	if not heal_table.has(option):
		return {}

	var morale_before := morale
	var heal_amount := int(heal_table[option].get(quality, 0))
	var copper_gain := int(copper_table[option].get(quality, 0))
	morale = mini(max_morale, morale + heal_amount)
	copper += copper_gain
	var income := _finish_choice(true)
	return {
		"quality": quality,
		"option": option,
		"morale_restored": morale - morale_before,
		"copper_reward": copper_gain,
		"income": income,
		"reward_type": (
			"equipment"
			if quality == "legendary"
			else ("card" if option == "prepare" and ["rare", "epic"].has(quality) else "")
		),
	}


func complete_retreat(battle_morale: int) -> Dictionary:
	morale = clampi(battle_morale, 0, max_morale)
	used_equipment_state["dilu"] = true
	var income := _finish_choice(false)
	return {"income": income}


func complete_boss(battle_morale: int, defeated_boss_id: String) -> Dictionary:
	if (
		boss_preparation.is_empty()
		or str(boss_preparation.get("boss_id", "")) != defeated_boss_id
		or boss_defeated.has(defeated_boss_id)
	):
		return {}
	morale = clampi(battle_morale, 0, max_morale)
	copper += 100
	boss_defeated.append(defeated_boss_id)
	boss_preparation = {}
	current_node_offer = []
	pending_node = {}
	pending_shop = {}
	if defeated_boss_id == "bo_cai":
		stage = maxi(stage, 2)
	elif defeated_boss_id == "zhang_bao":
		stage = maxi(stage, 3)
	return {
		"boss_id": defeated_boss_id,
		"copper_reward": 100,
		"stage": stage,
		"awakening_unlocked": defeated_boss_id == "zhang_bao",
		"ending_ready": defeated_boss_id == "zhang_jiao",
	}


func begin_recruit(options: Array, cost: int) -> Dictionary:
	if str(pending_node.get("type", "")) != "recruit" or copper < cost or options.is_empty():
		return {}
	copper -= cost
	pending_recruit_options = options.duplicate(true)
	var income := _finish_choice(true)
	return {"cost": cost, "income": income}


func claim_recruit_option(kind: String, item_id: String) -> bool:
	var found := false
	for option in pending_recruit_options:
		if str(option.get("kind", "")) == kind and str(option.get("id", "")) == item_id:
			found = true
			break
	if not found:
		return false
	if kind == "card":
		deck_card_ids.append(item_id)
	elif kind == "soul":
		if owned_soul_ids.has(item_id):
			return false
		owned_soul_ids.append(item_id)
	else:
		return false
	pending_recruit_options = []
	return true


func skip_recruit() -> bool:
	if pending_recruit_options.is_empty():
		return false
	pending_recruit_options = []
	return true


func begin_shop(shop_data: Dictionary) -> Dictionary:
	if str(pending_node.get("type", "")) != "shop" or shop_data.is_empty():
		return {}
	pending_shop = shop_data.duplicate(true)
	var income := _finish_choice(true)
	return {"income": income}


func begin_boss_preparation_shop(shop_data: Dictionary) -> bool:
	if (
		boss_preparation.is_empty()
		or bool(boss_preparation.get("shop_used", false))
		or not pending_shop.is_empty()
		or shop_data.is_empty()
	):
		return false
	pending_shop = shop_data.duplicate(true)
	pending_shop["source"] = "boss_preparation"
	pending_shop["boss_id"] = str(boss_preparation.get("boss_id", ""))
	boss_preparation["shop_used"] = true
	return true


func use_boss_preparation_rest(heal_amount: int) -> Dictionary:
	if (
		boss_preparation.is_empty()
		or bool(boss_preparation.get("heal_used", false))
		or heal_amount <= 0
	):
		return {}
	var morale_before := morale
	morale = mini(max_morale, morale + heal_amount)
	boss_preparation["heal_used"] = true
	return {
		"requested": heal_amount,
		"restored": morale - morale_before,
	}


func purchase_shop_item(slot_id: String) -> bool:
	if pending_shop.is_empty():
		return false
	var items: Array = pending_shop.get("items", [])
	for item in items:
		if str(item.get("slot_id", "")) != slot_id or bool(item.get("sold", false)):
			continue
		var price := int(item.get("price", 0))
		if copper < price:
			return false
		var kind := str(item.get("kind", ""))
		var item_id := str(item.get("id", ""))
		if kind == "card":
			deck_card_ids.append(item_id)
		elif kind == "soul":
			if owned_soul_ids.has(item_id):
				return false
			owned_soul_ids.append(item_id)
		elif kind == "equipment":
			if owned_equipment_ids.has(item_id):
				return false
			owned_equipment_ids.append(item_id)
		else:
			return false
		copper -= price
		item["sold"] = true
		pending_shop["items"] = items
		return true
	return false


func shop_delete_price() -> int:
	var base_price := maxi(30, 50 + delete_count * 25 - delete_price_reduction)
	if has_policy("command_emperor"):
		return maxi(30, int(round(float(base_price) * 0.85)))
	return base_price


func delete_shop_card(card_id: String) -> bool:
	if pending_shop.is_empty() or bool(pending_shop.get("delete_used", false)):
		return false
	var price := shop_delete_price()
	if copper < price:
		return false
	var card_index := deck_card_ids.find(card_id)
	if card_index < 0:
		return false
	deck_card_ids.remove_at(card_index)
	copper -= price
	delete_count += 1
	pending_shop["delete_used"] = true
	return true


func leave_shop() -> bool:
	if pending_shop.is_empty():
		return false
	pending_shop = {}
	return true


func begin_encounter(event_id: String, quality: String) -> Dictionary:
	if (
		str(pending_node.get("type", "")) != "encounter"
		or event_id.is_empty()
		or not ["common", "rare", "epic", "legendary", "destiny"].has(quality)
	):
		return {}
	pending_encounter = {
		"event_id": event_id,
		"quality": quality,
		"phase": "choice",
		"reward_kind": "",
		"reward_ids": [],
		"followup": "",
	}
	var income := _finish_choice(true)
	return {"income": income}


func apply_encounter_changes(
	copper_delta: int,
	morale_delta: int,
	threat_delta: int,
	gaze_delta: int,
	delete_reduction_delta := 0
) -> bool:
	if pending_encounter.is_empty() or copper + copper_delta < 0:
		return false
	if morale_delta < 0 and morale + morale_delta <= 0:
		return false
	copper += copper_delta
	morale = clampi(morale + morale_delta, 0, max_morale)
	threat = clampi(threat + threat_delta, 0, 100)
	gaze = clampi(gaze + gaze_delta, 0, 100)
	delete_price_reduction = maxi(0, delete_price_reduction + delete_reduction_delta)
	return true


func set_encounter_phase(
	phase: String,
	reward_kind := "",
	reward_ids: Array = [],
	followup := ""
) -> bool:
	if pending_encounter.is_empty():
		return false
	if not [
		"choice",
		"reward_type",
		"sever_choice",
		"delete",
		"card_reward",
		"equipment_reward",
		"soul_reward",
	].has(phase):
		return false
	pending_encounter["phase"] = phase
	pending_encounter["reward_kind"] = reward_kind
	pending_encounter["reward_ids"] = reward_ids.duplicate(true)
	pending_encounter["followup"] = followup
	return true


func claim_encounter_reward(kind: String, item_id: String) -> bool:
	if (
		pending_encounter.is_empty()
		or str(pending_encounter.get("reward_kind", "")) != kind
		or not pending_encounter.get("reward_ids", []).has(item_id)
	):
		return false
	match kind:
		"card":
			deck_card_ids.append(item_id)
		"soul":
			if owned_soul_ids.has(item_id):
				return false
			owned_soul_ids.append(item_id)
		"equipment":
			if owned_equipment_ids.has(item_id):
				return false
			owned_equipment_ids.append(item_id)
		_:
			return false
	pending_encounter = {}
	return true


func delete_encounter_card(card_id: String) -> bool:
	if pending_encounter.is_empty() or str(pending_encounter.get("phase", "")) != "delete":
		return false
	var card_index := deck_card_ids.find(card_id)
	if card_index < 0:
		return false
	deck_card_ids.remove_at(card_index)
	return true


func complete_encounter() -> bool:
	if pending_encounter.is_empty():
		return false
	pending_encounter = {}
	return true


func assign_soul_to_loadout(soul_id: String, slot_index: int, awakened := false) -> bool:
	if not owned_soul_ids.has(soul_id) or slot_index < 0 or slot_index >= soul_loadout.size():
		return false
	if bool(awakened) and slot_index < 3:
		return false
	for existing_index in range(soul_loadout.size()):
		if str(soul_loadout[existing_index]) == soul_id:
			soul_loadout[existing_index] = ""
	soul_loadout[slot_index] = soul_id
	return true


func clear_soul_loadout_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= soul_loadout.size() or str(soul_loadout[slot_index]).is_empty():
		return false
	soul_loadout[slot_index] = ""
	return true


func awaken_soul(soul_id: String, path: String, repository: DataRepository) -> bool:
	if not can_awaken_soul(soul_id, path, repository):
		return false
	var awakened_id := _awakened_soul_id(soul_id, path)
	var equipped_index := soul_loadout.find(soul_id)
	var target_slot := equipped_index
	if equipped_index >= 0 and equipped_index < 3:
		target_slot = _first_empty_awakened_soul_slot()

	var owned_index := owned_soul_ids.find(soul_id)
	owned_soul_ids[owned_index] = awakened_id
	for index in range(soul_loadout.size()):
		if str(soul_loadout[index]) == soul_id:
			soul_loadout[index] = ""
	if target_slot >= 3:
		soul_loadout[target_slot] = awakened_id
	return true


func can_awaken_soul(soul_id: String, path: String, repository: DataRepository) -> bool:
	if not owned_soul_ids.has(soul_id) or not ["god", "ghost"].has(path):
		return false
	if not soul_awakening_task_complete(soul_id, path):
		return false
	var awakened_id := _awakened_soul_id(soul_id, path)
	if awakened_id.is_empty() or not repository.has_item("souls", awakened_id):
		return false
	if owned_soul_ids.has(awakened_id):
		return false
	for owned_id_value in owned_soul_ids:
		var owned_id := str(owned_id_value)
		if owned_id == soul_id:
			continue
		if _soul_base_id(repository, owned_id) == soul_id:
			return false
	var equipped_index := soul_loadout.find(soul_id)
	if equipped_index >= 0 and equipped_index < 3 and _first_empty_awakened_soul_slot() < 0:
		return false
	return true


func soul_awakening_status(soul_id: String, path: String) -> Dictionary:
	var key := "%s:%s" % [soul_id, path]
	match key:
		"xiahou_dun:god":
			var current := int(soul_awakening_progress.get("xiahou_dun_damage_taken", 0))
			return _make_soul_awakening_status(
				"独守魏阵",
				"夏侯惇在本局累计承受至少12点伤害。",
				current,
				12
			)
		"xiahou_dun:ghost":
			var current := int(soul_awakening_progress.get("xiahou_dun_half_kills", 0))
			return _make_soul_awakening_status(
				"啖睛不退",
				"触发啖睛后，在生命不高于一半时累计击杀2个敌方单位。",
				current,
				2
			)
		"guan_yu:god":
			var current := int(soul_awakening_progress.get("guan_yu_executes", 0))
			return _make_soul_awakening_status(
				"义绝千军",
				"使用威震华夏累计斩杀2名敌方前军。",
				current,
				2
			)
		"guan_yu:ghost":
			var completed := bool(soul_awakening_progress.get("guan_yu_deadlock_execute_win", false))
			return {
				"title": "败走麦城",
				"description": "在死局中使用威震华夏斩杀敌方前军，并赢得该场战斗。",
				"current": 1 if completed else 0,
				"required": 1,
				"complete": completed,
				"progress_text": "已完成" if completed else "未完成",
			}
		_:
			return {
				"title": "未开放",
				"description": "该将魂暂未设计觉醒任务。",
				"current": 0,
				"required": 1,
				"complete": false,
				"progress_text": "未开放",
			}


func soul_awakening_task_complete(soul_id: String, path: String) -> bool:
	return bool(soul_awakening_status(soul_id, path).get("complete", false))


func record_xiahou_dun_damage_taken(amount: int) -> Dictionary:
	if amount <= 0 or not owned_soul_ids.has("xiahou_dun"):
		return {}
	var current := int(soul_awakening_progress.get("xiahou_dun_damage_taken", 0))
	soul_awakening_progress["xiahou_dun_damage_taken"] = current + amount
	return soul_awakening_status("xiahou_dun", "god")


func record_xiahou_dun_half_kill() -> Dictionary:
	if not owned_soul_ids.has("xiahou_dun"):
		return {}
	var current := int(soul_awakening_progress.get("xiahou_dun_half_kills", 0))
	soul_awakening_progress["xiahou_dun_half_kills"] = current + 1
	return soul_awakening_status("xiahou_dun", "ghost")


func record_guan_yu_execute() -> Dictionary:
	if not owned_soul_ids.has("guan_yu"):
		return {}
	var current := int(soul_awakening_progress.get("guan_yu_executes", 0))
	soul_awakening_progress["guan_yu_executes"] = current + 1
	return soul_awakening_status("guan_yu", "god")


func record_guan_yu_deadlock_execute_victory() -> Dictionary:
	if not owned_soul_ids.has("guan_yu"):
		return {}
	soul_awakening_progress["guan_yu_deadlock_execute_win"] = true
	return soul_awakening_status("guan_yu", "ghost")


func _make_soul_awakening_status(
	title: String,
	description: String,
	current: int,
	required: int
) -> Dictionary:
	return {
		"title": title,
		"description": description,
		"current": maxi(0, current),
		"required": maxi(1, required),
		"complete": current >= required,
		"progress_text": "%d / %d" % [maxi(0, current), maxi(1, required)],
	}


func has_policy(policy_id: String) -> bool:
	return owned_policy_ids.has(policy_id)


func grant_equipment(equipment_id: String) -> bool:
	if equipment_id.is_empty() or owned_equipment_ids.has(equipment_id):
		return false
	owned_equipment_ids.append(equipment_id)
	return true


func set_pending_card_reward(card_ids: Array) -> void:
	pending_card_reward_ids = card_ids.duplicate(true)


func claim_card_reward(card_id: String) -> bool:
	if not pending_card_reward_ids.has(card_id):
		return false
	deck_card_ids.append(card_id)
	pending_card_reward_ids = []
	return true


func skip_card_reward() -> bool:
	if pending_card_reward_ids.is_empty():
		return false
	pending_card_reward_ids = []
	return true


func set_pending_equipment_reward(equipment_ids: Array) -> void:
	pending_equipment_reward_ids = equipment_ids.duplicate(true)


func claim_equipment_reward(equipment_id: String) -> bool:
	if not pending_equipment_reward_ids.has(equipment_id) or owned_equipment_ids.has(equipment_id):
		return false
	owned_equipment_ids.append(equipment_id)
	pending_equipment_reward_ids = []
	return true


func set_pending_boss_reward(reward: Dictionary) -> void:
	pending_boss_reward = reward.duplicate(true)


func claim_boss_soul_reward(soul_id: String) -> bool:
	if (
		str(pending_boss_reward.get("phase", "")) != "soul_reward"
		or not pending_boss_reward.get("soul_ids", []).has(soul_id)
	):
		return false
	if not owned_soul_ids.has(soul_id):
		owned_soul_ids.append(soul_id)
	pending_boss_reward["phase"] = "policy_reward"
	return true


func claim_boss_equipment_reward(equipment_id: String) -> bool:
	if (
		str(pending_boss_reward.get("phase", "")) != "equipment_reward"
		or not pending_boss_reward.get("equipment_ids", []).has(equipment_id)
	):
		return false
	if not owned_equipment_ids.has(equipment_id):
		owned_equipment_ids.append(equipment_id)
	pending_boss_reward["phase"] = "policy_reward"
	return true


func claim_boss_policy_reward(policy_id: String) -> bool:
	if (
		str(pending_boss_reward.get("phase", "")) != "policy_reward"
		or not pending_boss_reward.get("policy_ids", []).has(policy_id)
	):
		return false
	if not owned_policy_ids.has(policy_id):
		owned_policy_ids.append(policy_id)
	if policy_id == "myriad_soul_banner":
		gaze = clampi(gaze + 5, 0, 100)
	var boss_id := str(pending_boss_reward.get("boss_id", ""))
	if boss_id == "zhang_bao" and leader_awakening.is_empty():
		pending_boss_reward["phase"] = "awakening"
	elif boss_id == "zhang_jiao":
		pending_boss_reward["phase"] = "ending"
	else:
		pending_boss_reward = {}
	return true


func choose_leader_awakening(path: String) -> bool:
	if (
		str(pending_boss_reward.get("phase", "")) != "awakening"
		or not ["god", "ghost"].has(path)
		or not leader_awakening.is_empty()
	):
		return false
	leader_awakening = path
	_replace_leader_cards_for_awakening(path)
	if path == "god" and owned_policy_ids.has("investiture_altar"):
		morale = mini(max_morale, morale + 15)
	pending_boss_reward = {}
	return true


func _replace_leader_cards_for_awakening(path: String) -> void:
	var replacements := {}
	if leader_id == "cao_cao":
		if path == "god":
			replacements = {
				"wei_wu_ling": "wei_wu_ling_god",
				"guan_cang_hai": "guan_cang_hai_god",
			}
		else:
			replacements = {
				"wei_wu_ling": "wei_wu_ling_ghost",
				"guan_cang_hai": "guan_cang_hai_ghost",
			}
	elif leader_id == "liu_bei":
		if path == "god":
			replacements = {
				"ren_de_ling": "ren_de_ling_god",
				"tao_yuan_zhi": "tao_yuan_zhi_god",
			}
		else:
			replacements = {
				"ren_de_ling": "ren_de_ling_ghost",
				"tao_yuan_zhi": "tao_yuan_zhi_ghost",
			}
	for index in range(deck_card_ids.size()):
		var card_id := str(deck_card_ids[index])
		if replacements.has(card_id):
			deck_card_ids[index] = replacements[card_id]


func clear_ending_reward() -> void:
	if str(pending_boss_reward.get("phase", "")) == "ending":
		pending_boss_reward = {}


func _finish_choice(noncombat: bool) -> int:
	if noncombat and owned_equipment_ids.has("supply_cart"):
		morale = mini(max_morale, morale + 2)
	choice_count = mini(30, choice_count + 1)
	var income := 0
	if choice_count % 3 == 0:
		income = owned_city_ids.size() * 8
		if has_policy("tuntian_system"):
			income += int(floor(float(owned_city_ids.size()) / 3.0)) * 18
		copper += income
	current_node_offer = []
	pending_node = {}
	_start_boss_preparation_if_due()
	return income


func _start_boss_preparation_if_due() -> void:
	if not boss_preparation.is_empty():
		return
	var boss_by_choice := {
		10: "bo_cai",
		20: "zhang_bao",
		30: "zhang_jiao",
	}
	var boss_id := str(boss_by_choice.get(choice_count, ""))
	if boss_id.is_empty() or boss_defeated.has(boss_id):
		return
	current_node_offer = []
	pending_node = {}
	boss_preparation = {
		"boss_id": boss_id,
		"heal_used": false,
		"shop_used": false,
	}


func _normalized_soul_loadout(value: Variant) -> Array:
	var result := ["", "", "", "", ""]
	if not value is Array:
		return result
	for index in range(mini(value.size(), result.size())):
		result[index] = str(value[index])
	return result


func _copy_array(value: Variant) -> Array:
	if value is Array:
		return value.duplicate(true)
	return []


func _copy_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value.duplicate(true)
	return {}


func _validate_saved_offer(offer: Variant, repository: DataRepository) -> bool:
	if not offer is Dictionary:
		load_error = "存档中的节点候选格式无效。"
		return false
	var node_id := str(offer.get("node_id", ""))
	if not repository.has_item("nodes", node_id):
		load_error = "存档引用了不存在的节点模板：%s。" % node_id
		return false
	var target_city_id := str(offer.get("target_city_id", ""))
	if not target_city_id.is_empty() and not repository.has_item("cities", target_city_id):
		load_error = "存档引用了不存在的节点城市：%s。" % target_city_id
		return false
	if str(offer.get("offer_id", "")).is_empty():
		load_error = "存档中的节点候选缺少 offer_id。"
		return false
	return true


func _validate_saved_shop(
	shop: Dictionary,
	repository: DataRepository,
	owned_souls: Array,
	owned_equipment: Array
) -> bool:
	var quality := str(shop.get("quality", ""))
	if not ["common", "rare", "epic", "legendary"].has(quality):
		load_error = "存档中的商店品质无效。"
		return false
	var items = shop.get("items", [])
	if not items is Array or items.size() > 5:
		load_error = "存档中的商店商品数量无效。"
		return false
	var seen_slots := {}
	var seen_ids := {}
	var discounted_count := 0
	for item in items:
		if not item is Dictionary:
			load_error = "存档中的商店商品格式无效。"
			return false
		var slot_id := str(item.get("slot_id", ""))
		var kind := str(item.get("kind", ""))
		var item_id := str(item.get("id", ""))
		var sold := bool(item.get("sold", false))
		if slot_id.is_empty() or seen_slots.has(slot_id) or item_id.is_empty() or seen_ids.has(item_id):
			load_error = "存档中的商店商品存在重复或缺失标识。"
			return false
		if int(item.get("base_price", 0)) <= 0 or int(item.get("price", 0)) <= 0:
			load_error = "存档中的商店商品价格无效。"
			return false
		if bool(item.get("discounted", false)):
			discounted_count += 1
		if kind == "card":
			if not repository.has_item("cards", item_id):
				load_error = "存档中的商店卡牌不存在：%s。" % item_id
				return false
			var card := repository.get_item("cards", item_id)
			if not bool(card.get("collectible", false)) or str(card.get("rarity", "")) == "destiny":
				load_error = "存档中的商店卡牌不可出售：%s。" % item_id
				return false
		elif kind == "soul":
			if not repository.has_item("souls", item_id):
				load_error = "存档中的商店将魂不存在：%s。" % item_id
				return false
			if owned_souls.has(item_id) and not sold:
				load_error = "存档中的未售商店将魂已被拥有：%s。" % item_id
				return false
		elif kind == "equipment":
			if not repository.has_item("equipment", item_id):
				load_error = "存档中的商店装备不存在：%s。" % item_id
				return false
			if owned_equipment.has(item_id) and not sold:
				load_error = "存档中的未售商店装备已被拥有：%s。" % item_id
				return false
		else:
			load_error = "存档中的商店商品类型无效。"
			return false
		seen_slots[slot_id] = true
		seen_ids[item_id] = true
	if not items.is_empty() and discounted_count != 1:
		load_error = "存档中的商店折扣商品数量无效。"
		return false
	if not shop.get("delete_used", false) is bool:
		load_error = "存档中的商店删牌状态无效。"
		return false
	var source := str(shop.get("source", ""))
	if not ["", "boss_preparation"].has(source):
		load_error = "存档中的商店来源无效。"
		return false
	if source == "boss_preparation" and str(shop.get("boss_id", "")).is_empty():
		load_error = "存档中的Boss准备商店缺少Boss标识。"
		return false
	return true


func _normalize_saved_shop(shop: Dictionary) -> void:
	shop["quality"] = str(shop.get("quality", "common"))
	shop["delete_used"] = bool(shop.get("delete_used", false))
	var source := str(shop.get("source", ""))
	if source == "boss_preparation":
		shop["source"] = source
		shop["boss_id"] = str(shop.get("boss_id", ""))
	else:
		shop.erase("source")
		shop.erase("boss_id")
	var items: Array = shop.get("items", [])
	for item in items:
		item["slot_id"] = str(item.get("slot_id", ""))
		item["kind"] = str(item.get("kind", ""))
		item["id"] = str(item.get("id", ""))
		item["rarity"] = str(item.get("rarity", "common"))
		item["base_price"] = int(item.get("base_price", 0))
		item["price"] = int(item.get("price", 0))
		item["discounted"] = bool(item.get("discounted", false))
		item["sold"] = bool(item.get("sold", false))
	shop["items"] = items


func _validate_saved_encounter(encounter: Dictionary, repository: DataRepository) -> bool:
	var event_id := str(encounter.get("event_id", ""))
	if not repository.has_item("encounters", event_id):
		load_error = "存档引用了不存在的奇遇：%s。" % event_id
		return false
	var event := repository.get_item("encounters", event_id)
	if str(encounter.get("quality", "")) != str(event.get("quality", "")):
		load_error = "存档中的奇遇品质不匹配。"
		return false
	var phase := str(encounter.get("phase", ""))
	if not [
		"choice",
		"reward_type",
		"sever_choice",
		"delete",
		"card_reward",
		"equipment_reward",
		"soul_reward",
	].has(phase):
		load_error = "存档中的奇遇阶段无效。"
		return false
	var reward_kind := str(encounter.get("reward_kind", ""))
	var expected_kind: String = str({
		"card_reward": "card",
		"equipment_reward": "equipment",
		"soul_reward": "soul",
	}.get(phase, ""))
	if reward_kind != expected_kind:
		load_error = "存档中的奇遇奖励类型无效。"
		return false
	var reward_ids = encounter.get("reward_ids", [])
	if not reward_ids is Array or reward_ids.size() > 3:
		load_error = "存档中的奇遇奖励候选数量无效。"
		return false
	if expected_kind.is_empty() and not reward_ids.is_empty():
		load_error = "存档中的奇遇阶段不应包含奖励候选。"
		return false
	if not expected_kind.is_empty() and reward_ids.is_empty():
		load_error = "存档中的奇遇奖励候选为空。"
		return false
	var seen_ids := {}
	for item_id_value in reward_ids:
		var item_id := str(item_id_value)
		if item_id.is_empty() or seen_ids.has(item_id):
			load_error = "存档中的奇遇奖励候选存在重复或空标识。"
			return false
		if (
			(expected_kind == "card" and not repository.has_item("cards", item_id))
			or (expected_kind == "equipment" and not repository.has_item("equipment", item_id))
			or (expected_kind == "soul" and not repository.has_item("souls", item_id))
		):
			load_error = "存档中的奇遇奖励引用无效：%s。" % item_id
			return false
		seen_ids[item_id] = true
	var followup := str(encounter.get("followup", ""))
	if not ["", "blood_equipment"].has(followup):
		load_error = "存档中的奇遇后续步骤无效。"
		return false
	return true


func _normalize_saved_encounter(encounter: Dictionary) -> void:
	encounter["event_id"] = str(encounter.get("event_id", ""))
	encounter["quality"] = str(encounter.get("quality", "common"))
	encounter["phase"] = str(encounter.get("phase", "choice"))
	encounter["reward_kind"] = str(encounter.get("reward_kind", ""))
	encounter["reward_ids"] = _copy_array(encounter.get("reward_ids", []))
	encounter["followup"] = str(encounter.get("followup", ""))


func _validate_saved_boss_preparation(
	preparation: Dictionary,
	repository: DataRepository
) -> bool:
	var boss_id := str(preparation.get("boss_id", ""))
	if not repository.has_item("bosses", boss_id):
		load_error = "存档引用了不存在的Boss准备：%s。" % boss_id
		return false
	if not preparation.get("heal_used", false) is bool:
		load_error = "存档中的Boss免费修整状态无效。"
		return false
	if not preparation.get("shop_used", false) is bool:
		load_error = "存档中的Boss商店状态无效。"
		return false
	return true


func _normalize_saved_boss_preparation(preparation: Dictionary) -> void:
	preparation["boss_id"] = str(preparation.get("boss_id", ""))
	preparation["heal_used"] = bool(preparation.get("heal_used", false))
	preparation["shop_used"] = bool(preparation.get("shop_used", false))


func _validate_saved_boss_reward(reward: Dictionary, repository: DataRepository) -> bool:
	var boss_id := str(reward.get("boss_id", ""))
	if not repository.has_item("bosses", boss_id):
		load_error = "存档引用了不存在的Boss奖励：%s。" % boss_id
		return false
	var phase := str(reward.get("phase", ""))
	if not ["soul_reward", "equipment_reward", "policy_reward", "awakening", "ending"].has(phase):
		load_error = "存档中的Boss奖励阶段无效。"
		return false
	if phase == "soul_reward":
		return _validate_reward_ids(reward.get("soul_ids", []), "souls", repository, "Boss将魂奖励")
	if phase == "equipment_reward":
		return _validate_reward_ids(reward.get("equipment_ids", []), "equipment", repository, "Boss装备奖励")
	if phase == "policy_reward":
		return _validate_reward_ids(reward.get("policy_ids", []), "policies", repository, "Boss国策奖励")
	return true


func _validate_reward_ids(ids_value: Variant, collection_name: String, repository: DataRepository, label: String) -> bool:
	if not ids_value is Array or ids_value.is_empty() or ids_value.size() > 4:
		load_error = "存档中的%s候选数量无效。" % label
		return false
	var seen_ids := {}
	for item_id_value in ids_value:
		var item_id := str(item_id_value)
		if item_id.is_empty() or seen_ids.has(item_id) or not repository.has_item(collection_name, item_id):
			load_error = "存档中的%s候选无效：%s。" % [label, item_id]
			return false
		seen_ids[item_id] = true
	return true


func _normalize_saved_boss_reward(reward: Dictionary) -> void:
	if reward.is_empty():
		return
	reward["boss_id"] = str(reward.get("boss_id", ""))
	reward["phase"] = str(reward.get("phase", ""))
	reward["soul_ids"] = _copy_array(reward.get("soul_ids", []))
	reward["equipment_ids"] = _copy_array(reward.get("equipment_ids", []))
	reward["policy_ids"] = _copy_array(reward.get("policy_ids", []))


func _awakened_soul_id(soul_id: String, path: String) -> String:
	var routes := {
		"xiahou_dun": {
			"god": "xiahou_dun_god",
			"ghost": "xiahou_dun_ghost",
		},
		"guan_yu": {
			"god": "guan_yu_god",
			"ghost": "guan_yu_ghost",
		},
	}
	return str(routes.get(soul_id, {}).get(path, ""))


func _first_empty_awakened_soul_slot() -> int:
	for slot_index in range(3, soul_loadout.size()):
		if str(soul_loadout[slot_index]).is_empty():
			return slot_index
	return -1


func _soul_base_id(repository: DataRepository, soul_id: String) -> String:
	var soul := repository.get_item("souls", soul_id)
	if soul.is_empty():
		return soul_id
	return str(soul.get("base_soul_id", soul_id))

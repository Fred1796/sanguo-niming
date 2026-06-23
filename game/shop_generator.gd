class_name ShopGenerator
extends RefCounted

const QUALITY_WEIGHTS := {
	"common": {"common": 65.0, "rare": 30.0, "epic": 4.0, "legendary": 1.0},
	"rare": {"common": 45.0, "rare": 38.0, "epic": 14.0, "legendary": 3.0},
	"epic": {"common": 25.0, "rare": 40.0, "epic": 28.0, "legendary": 7.0},
	"legendary": {"common": 10.0, "rare": 28.0, "epic": 42.0, "legendary": 20.0},
}
const CARD_PRICES := {
	"common": 30,
	"rare": 55,
	"epic": 85,
	"legendary": 135,
}
const EQUIPMENT_PRICES := {
	"common": 65,
	"rare": 100,
	"epic": 145,
	"legendary": 190,
}
const FALLBACK_RARITIES := {
	"common": ["rare", "epic"],
	"rare": ["common", "epic"],
	"epic": ["rare", "common"],
	"legendary": ["epic", "rare", "common"],
}

var repository: DataRepository
var rng := RandomNumberGenerator.new()


func _init(data_repository: DataRepository, seed_value := 0) -> void:
	repository = data_repository
	if int(seed_value) == 0:
		rng.randomize()
	else:
		rng.seed = int(seed_value)


func generate(
	quality: String,
	leader_id: String,
	owned_soul_ids: Array,
	owned_equipment_ids: Array,
	policy_ids: Array = []
) -> Dictionary:
	var leader := repository.get_item("leaders", leader_id)
	var faction := str(leader.get("faction", ""))
	var items := []
	var used_card_ids := {}
	var used_equipment_ids := {}
	for equipment_id_value in owned_equipment_ids:
		used_equipment_ids[str(equipment_id_value)] = true

	var card_slots := 4 if policy_ids.has("command_emperor") else 3
	for index in range(card_slots):
		var rarity := _roll_rarity(quality)
		var product := _make_card_product(
			"card_%d" % index,
			faction,
			rarity,
			owned_soul_ids,
			used_card_ids
		)
		if not product.is_empty():
			items.append(product)

	var equipment_slots := 3 if policy_ids.has("command_emperor") else 2
	for index in range(equipment_slots):
		var rarity := _roll_rarity(quality)
		var equipment := _take_equipment(rarity, used_equipment_ids)
		if equipment.is_empty():
			continue
		var equipment_id := str(equipment["id"])
		used_equipment_ids[equipment_id] = true
		items.append(_make_product(
			"equipment_%d" % index,
			"equipment",
			equipment_id,
			str(equipment["rarity"]),
			int(EQUIPMENT_PRICES[str(equipment["rarity"])])
		))

	if not items.is_empty():
		var discount_index := rng.randi_range(0, items.size() - 1)
		items[discount_index]["discounted"] = true
		items[discount_index]["price"] = int(round(float(items[discount_index]["base_price"]) * 0.7))
	if policy_ids.has("command_emperor"):
		for item in items:
			item["price"] = int(round(float(item["price"]) * 0.85))

	return {
		"quality": quality,
		"items": items,
		"delete_used": false,
	}


func _make_card_product(
	slot_id: String,
	faction: String,
	rarity: String,
	owned_soul_ids: Array,
	used_ids: Dictionary
) -> Dictionary:
	if rarity == "legendary":
		var soul := _take_soul(faction, owned_soul_ids, used_ids)
		if not soul.is_empty():
			var soul_id := str(soul["id"])
			used_ids[soul_id] = true
			return _make_product(
				slot_id,
				"soul",
				soul_id,
				"legendary",
				int(CARD_PRICES["legendary"])
			)
		rarity = "epic"

	var card := _take_card(faction, rarity, used_ids)
	if card.is_empty():
		return {}
	var card_id := str(card["id"])
	used_ids[card_id] = true
	var actual_rarity := str(card["rarity"])
	return _make_product(
		slot_id,
		"card",
		card_id,
		actual_rarity,
		int(CARD_PRICES[actual_rarity])
	)


func _make_product(
	slot_id: String,
	kind: String,
	item_id: String,
	rarity: String,
	base_price: int
) -> Dictionary:
	return {
		"slot_id": slot_id,
		"kind": kind,
		"id": item_id,
		"rarity": rarity,
		"base_price": base_price,
		"price": base_price,
		"discounted": false,
		"sold": false,
	}


func _take_card(faction: String, rarity: String, used_ids: Dictionary) -> Dictionary:
	var rarity_order := [rarity]
	rarity_order.append_array(FALLBACK_RARITIES.get(rarity, []))
	for candidate_rarity in rarity_order:
		var pool := []
		for card in repository.get_all("cards"):
			var card_id := str(card["id"])
			if used_ids.has(card_id) or not bool(card.get("collectible", false)):
				continue
			if str(card.get("rarity", "")) == "destiny":
				continue
			if not ["neutral", faction].has(str(card.get("faction", ""))):
				continue
			if str(card.get("rarity", "")) == candidate_rarity:
				pool.append(card)
		if not pool.is_empty():
			return pool[rng.randi_range(0, pool.size() - 1)]
	return {}


func _take_soul(faction: String, owned_ids: Array, used_ids: Dictionary) -> Dictionary:
	var pool := []
	for soul in repository.get_all("souls"):
		var soul_id := str(soul["id"])
		if str(soul.get("faction", "")) != faction:
			continue
		if bool(soul.get("awakened", false)) or owned_ids.has(soul_id) or used_ids.has(soul_id):
			continue
		pool.append(soul)
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)]


func _take_equipment(rarity: String, used_ids: Dictionary) -> Dictionary:
	var rarity_order := [rarity]
	rarity_order.append_array(FALLBACK_RARITIES.get(rarity, []))
	for candidate_rarity in rarity_order:
		var pool := []
		for equipment in repository.get_all("equipment"):
			var equipment_id := str(equipment["id"])
			if used_ids.has(equipment_id):
				continue
			if str(equipment.get("rarity", "")) == candidate_rarity:
				pool.append(equipment)
		if not pool.is_empty():
			return pool[rng.randi_range(0, pool.size() - 1)]
	return {}


func _roll_rarity(quality: String) -> String:
	var weights: Dictionary = QUALITY_WEIGHTS.get(quality, QUALITY_WEIGHTS["common"])
	var roll := rng.randf_range(0.0, 100.0)
	var cursor := 0.0
	for rarity in ["common", "rare", "epic", "legendary"]:
		cursor += float(weights.get(rarity, 0.0))
		if roll < cursor:
			return rarity
	return "common"

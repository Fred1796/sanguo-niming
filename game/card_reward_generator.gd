class_name CardRewardGenerator
extends RefCounted

const RARITY_WEIGHTS := {
	1: {
		"common": {"common": 88.0, "rare": 11.0, "epic": 0.8, "legendary": 0.2},
		"rare": {"common": 65.0, "rare": 30.0, "epic": 4.0, "legendary": 1.0},
		"epic": {"common": 35.0, "rare": 45.0, "epic": 17.0, "legendary": 3.0},
		"legendary": {"common": 10.0, "rare": 35.0, "epic": 40.0, "legendary": 15.0},
	},
	2: {
		"common": {"common": 78.0, "rare": 19.0, "epic": 2.5, "legendary": 0.5},
		"rare": {"common": 50.0, "rare": 38.0, "epic": 10.0, "legendary": 2.0},
		"epic": {"common": 25.0, "rare": 43.0, "epic": 27.0, "legendary": 5.0},
		"legendary": {"common": 5.0, "rare": 25.0, "epic": 45.0, "legendary": 25.0},
	},
	3: {
		"common": {"common": 68.0, "rare": 26.0, "epic": 5.0, "legendary": 1.0},
		"rare": {"common": 38.0, "rare": 42.0, "epic": 16.0, "legendary": 4.0},
		"epic": {"common": 15.0, "rare": 40.0, "epic": 37.0, "legendary": 8.0},
		"legendary": {"common": 0.0, "rare": 18.0, "epic": 47.0, "legendary": 35.0},
	},
}

const FALLBACK_RARITIES := {
	"common": ["rare", "epic", "legendary"],
	"rare": ["common", "epic", "legendary"],
	"epic": ["rare", "common", "legendary"],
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


func generate(stage: int, node_quality: String, leader_id: String, count := 3) -> Array:
	if node_quality == "destiny":
		return []
	var leader := repository.get_item("leaders", leader_id)
	var faction := str(leader.get("faction", ""))
	var legal_cards := _legal_cards(faction)
	var result := []
	var used_ids := {}

	for candidate_index in range(count):
		var rolled_rarity := _roll_rarity(stage, node_quality)
		var card := _take_unique_card(legal_cards, rolled_rarity, used_ids)
		if card.is_empty():
			break
		var card_id := str(card["id"])
		used_ids[card_id] = true
		result.append(card_id)
	return result


func generate_from_rarities(leader_id: String, rarities: Array, count := 3) -> Array:
	var leader := repository.get_item("leaders", leader_id)
	var legal_cards := _legal_cards(str(leader.get("faction", "")))
	var result := []
	var used_ids := {}
	for candidate_index in range(count):
		var rarity := str(rarities[rng.randi_range(0, rarities.size() - 1)])
		var card := _take_unique_card(legal_cards, rarity, used_ids)
		if card.is_empty():
			break
		var card_id := str(card["id"])
		used_ids[card_id] = true
		result.append(card_id)
	return result


func _legal_cards(faction: String) -> Array:
	var result := []
	for card in repository.get_all("cards"):
		if not bool(card.get("collectible", false)):
			continue
		if str(card.get("rarity", "")) == "destiny":
			continue
		var card_faction := str(card.get("faction", ""))
		if card_faction != "neutral" and card_faction != faction:
			continue
		result.append(card)
	return result


func _roll_rarity(stage: int, node_quality: String) -> String:
	var stage_table: Dictionary = RARITY_WEIGHTS.get(clampi(stage, 1, 3), {})
	var weights: Dictionary = stage_table.get(node_quality, stage_table.get("common", {}))
	var roll := rng.randf_range(0.0, 100.0)
	var cumulative := 0.0
	for rarity in ["common", "rare", "epic", "legendary"]:
		cumulative += float(weights.get(rarity, 0.0))
		if roll < cumulative:
			return rarity
	return "common"


func _take_unique_card(cards: Array, rarity: String, used_ids: Dictionary) -> Dictionary:
	var rarity_order := [rarity]
	rarity_order.append_array(FALLBACK_RARITIES.get(rarity, []))
	for candidate_rarity in rarity_order:
		var pool := []
		for card in cards:
			var card_id := str(card["id"])
			if used_ids.has(card_id):
				continue
			if str(card.get("rarity", "")) == candidate_rarity:
				pool.append(card)
		if not pool.is_empty():
			return pool[rng.randi_range(0, pool.size() - 1)]
	return {}

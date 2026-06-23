class_name RecruitGenerator
extends RefCounted

const RECRUIT_COSTS := {
	"common": 10,
	"rare": 20,
	"epic": 40,
	"legendary": 60,
}
const QUALITY_WEIGHTS := {
	"common": {"common": 74.0, "rare": 22.0, "epic": 3.0, "legendary": 1.0},
	"rare": {"common": 43.0, "rare": 42.0, "epic": 10.0, "legendary": 5.0},
	"epic": {"common": 8.0, "rare": 32.0, "epic": 40.0, "legendary": 20.0},
}
const FALLBACK_RARITIES := {
	"common": ["rare", "epic"],
	"rare": ["common", "epic"],
	"epic": ["rare", "common"],
}

var repository: DataRepository
var rng := RandomNumberGenerator.new()


func _init(data_repository: DataRepository, seed_value := 0) -> void:
	repository = data_repository
	if int(seed_value) == 0:
		rng.randomize()
	else:
		rng.seed = int(seed_value)


func cost_for_quality(quality: String) -> int:
	return int(RECRUIT_COSTS.get(quality, 0))


func generate(
	quality: String,
	leader_id: String,
	owned_soul_ids: Array,
	count := 3,
	policy_ids: Array = []
) -> Array:
	var faction := str(repository.get_item("leaders", leader_id).get("faction", ""))
	var used_ids := {}
	var result := []
	if quality == "legendary":
		var souls := _available_souls(faction, owned_soul_ids, used_ids)
		_shuffle(souls)
		for soul in souls:
			if result.size() >= count:
				break
			var soul_id := str(soul["id"])
			used_ids[soul_id] = true
			result.append({"kind": "soul", "id": soul_id})
		while result.size() < count:
			var card := _take_corps(faction, "epic", used_ids)
			if card.is_empty():
				break
			var card_id := str(card["id"])
			used_ids[card_id] = true
			result.append({"kind": "card", "id": card_id})
		return result

	for candidate_index in range(count):
		var rarity := _roll_rarity(quality, policy_ids)
		if rarity == "legendary":
			var souls := _available_souls(faction, owned_soul_ids, used_ids)
			if not souls.is_empty():
				var soul: Dictionary = souls[rng.randi_range(0, souls.size() - 1)]
				var soul_id := str(soul["id"])
				used_ids[soul_id] = true
				result.append({"kind": "soul", "id": soul_id})
				continue
			rarity = "epic"
		var card := _take_corps(faction, rarity, used_ids)
		if card.is_empty():
			break
		var card_id := str(card["id"])
		used_ids[card_id] = true
		result.append({"kind": "card", "id": card_id})
	return result


func _available_souls(faction: String, owned_ids: Array, used_ids: Dictionary) -> Array:
	var result := []
	for soul in repository.get_all("souls"):
		var soul_id := str(soul["id"])
		if str(soul.get("faction", "")) != faction:
			continue
		if bool(soul.get("awakened", false)) or owned_ids.has(soul_id) or used_ids.has(soul_id):
			continue
		result.append(soul)
	return result


func _take_corps(faction: String, rarity: String, used_ids: Dictionary) -> Dictionary:
	var rarity_order := [rarity]
	rarity_order.append_array(FALLBACK_RARITIES.get(rarity, ["epic", "rare", "common"]))
	for candidate_rarity in rarity_order:
		var pool := []
		for card in repository.get_all("cards"):
			var card_id := str(card["id"])
			if used_ids.has(card_id) or not bool(card.get("collectible", false)):
				continue
			if str(card.get("type", "")) != "corps":
				continue
			if not ["neutral", faction].has(str(card.get("faction", ""))):
				continue
			if str(card.get("rarity", "")) == candidate_rarity:
				pool.append(card)
		if not pool.is_empty():
			return pool[rng.randi_range(0, pool.size() - 1)]
	return {}


func _roll_rarity(quality: String, policy_ids: Array = []) -> String:
	var weights: Dictionary = QUALITY_WEIGHTS.get(quality, QUALITY_WEIGHTS["common"]).duplicate(true)
	if policy_ids.has("talent_hall"):
		var bonus := mini(2.0, float(weights.get("common", 0.0)))
		weights["common"] = float(weights.get("common", 0.0)) - bonus
		weights["legendary"] = float(weights.get("legendary", 0.0)) + bonus
	var roll := rng.randf_range(0.0, 100.0)
	var cursor := 0.0
	for rarity in ["common", "rare", "epic", "legendary"]:
		cursor += float(weights.get(rarity, 0.0))
		if roll < cursor:
			return rarity
	return "common"


func _shuffle(items: Array) -> void:
	for index in range(items.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var value = items[index]
		items[index] = items[swap_index]
		items[swap_index] = value

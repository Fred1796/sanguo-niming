class_name EquipmentRewardGenerator
extends RefCounted

const LEGENDARY_SHOP_WEIGHTS := {
	"common": 10.0,
	"rare": 28.0,
	"epic": 42.0,
	"legendary": 20.0,
}
const FALLBACK_RARITIES := {
	"common": ["rare", "epic", "legendary"],
	"rare": ["common", "epic", "legendary"],
	"epic": ["rare", "legendary", "common"],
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


func generate(owned_ids: Array, count := 3, policy_ids: Array = []) -> Array:
	if policy_ids.has("open_armory"):
		count += 1
	var result := []
	var used_ids := {}
	for equipment_id_value in owned_ids:
		used_ids[str(equipment_id_value)] = true

	for candidate_index in range(count):
		var rarity := _weighted_pick(LEGENDARY_SHOP_WEIGHTS)
		var equipment := _take_unique_equipment(rarity, used_ids)
		if equipment.is_empty():
			break
		var equipment_id := str(equipment["id"])
		used_ids[equipment_id] = true
		result.append(equipment_id)
	return result


func _take_unique_equipment(rarity: String, used_ids: Dictionary) -> Dictionary:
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


func _weighted_pick(weights: Dictionary) -> String:
	var roll := rng.randf_range(0.0, 100.0)
	var cursor := 0.0
	for rarity in ["common", "rare", "epic", "legendary"]:
		cursor += float(weights.get(rarity, 0.0))
		if roll < cursor:
			return rarity
	return "common"

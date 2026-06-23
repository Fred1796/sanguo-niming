class_name EncounterGenerator
extends RefCounted

const RARITY_ORDER := ["common", "rare", "epic", "legendary"]
const EQUIPMENT_WEIGHTS := {
	"epic": {"common": 25.0, "rare": 40.0, "epic": 28.0, "legendary": 7.0},
	"legendary": {"common": 10.0, "rare": 28.0, "epic": 42.0, "legendary": 20.0},
}

var repository: DataRepository
var rng := RandomNumberGenerator.new()


func _init(data_repository: DataRepository, seed_value := 0) -> void:
	repository = data_repository
	if int(seed_value) == 0:
		rng.randomize()
	else:
		rng.seed = int(seed_value)


func generate_event(quality: String) -> Dictionary:
	var pool := []
	for event in repository.get_all("encounters"):
		if str(event.get("quality", "")) == quality:
			pool.append(event)
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)].duplicate(true)


func generate_cards(
	leader_id: String,
	rarities: Array,
	card_types: Array = [],
	count := 3
) -> Array:
	var faction := str(repository.get_item("leaders", leader_id).get("faction", ""))
	var exact_pool := _legal_cards(faction, rarities, card_types)
	var result := _take_unique_records(exact_pool, count)
	if result.size() >= count:
		return _record_ids(result)

	var used_ids := {}
	for record in result:
		used_ids[str(record["id"])] = true
	var fallback_pool := _legal_cards(faction, rarities, [])
	for record in fallback_pool:
		if not used_ids.has(str(record["id"])):
			exact_pool.append(record)
	result = _take_unique_records(exact_pool, count)
	return _record_ids(result)


func generate_equipment(
	quality: String,
	owned_ids: Array,
	allowed_rarities: Array = [],
	count := 3
) -> Array:
	var used_ids := {}
	for equipment_id_value in owned_ids:
		used_ids[str(equipment_id_value)] = true
	var result := []
	for candidate_index in range(count):
		var rarity := (
			str(allowed_rarities[rng.randi_range(0, allowed_rarities.size() - 1)])
			if not allowed_rarities.is_empty()
			else _weighted_pick(EQUIPMENT_WEIGHTS.get(quality, EQUIPMENT_WEIGHTS["legendary"]))
		)
		var equipment := _take_equipment(rarity, used_ids, allowed_rarities)
		if equipment.is_empty():
			break
		var equipment_id := str(equipment["id"])
		used_ids[equipment_id] = true
		result.append(equipment_id)
	return result


func generate_souls(leader_id: String, owned_ids: Array, count := 3) -> Array:
	var faction := str(repository.get_item("leaders", leader_id).get("faction", ""))
	var pool := []
	for soul in repository.get_all("souls"):
		if str(soul.get("faction", "")) != faction:
			continue
		if bool(soul.get("awakened", false)) or owned_ids.has(str(soul["id"])):
			continue
		pool.append(soul)
	return _record_ids(_take_unique_records(pool, count))


func roll_percent(chance: float) -> bool:
	return rng.randf_range(0.0, 100.0) < chance


func _legal_cards(faction: String, rarities: Array, card_types: Array) -> Array:
	var result := []
	for card in repository.get_all("cards"):
		if not bool(card.get("collectible", false)):
			continue
		if str(card.get("rarity", "")) == "destiny":
			continue
		if not ["neutral", faction].has(str(card.get("faction", ""))):
			continue
		if not rarities.has(str(card.get("rarity", ""))):
			continue
		if not card_types.is_empty() and not card_types.has(str(card.get("type", ""))):
			continue
		result.append(card)
	return result


func _take_unique_records(pool: Array, count: int) -> Array:
	var shuffled := pool.duplicate()
	_shuffle(shuffled)
	return shuffled.slice(0, mini(count, shuffled.size()))


func _record_ids(records: Array) -> Array:
	var result := []
	for record in records:
		result.append(str(record["id"]))
	return result


func _take_equipment(rarity: String, used_ids: Dictionary, allowed_rarities: Array) -> Dictionary:
	var rarity_order := [rarity]
	if allowed_rarities.is_empty():
		for candidate_rarity in RARITY_ORDER:
			if candidate_rarity != rarity:
				rarity_order.append(candidate_rarity)
	else:
		for candidate_rarity in allowed_rarities:
			if str(candidate_rarity) != rarity:
				rarity_order.append(str(candidate_rarity))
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
	for rarity in RARITY_ORDER:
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

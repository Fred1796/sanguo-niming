class_name NodeOfferGenerator
extends RefCounted

const SLOT_ORDER := ["advance", "management", "opportunity"]
const SLOT_TYPE_WEIGHTS := {
	"advance": {"siege": 90.0, "recruit": 5.0, "encounter": 5.0},
	"management": {"shop": 35.0, "recruit": 30.0, "rest": 30.0, "encounter": 5.0},
	"opportunity": {"siege": 40.0, "recruit": 25.0, "shop": 15.0, "rest": 10.0, "encounter": 10.0},
}
const STAGE_QUALITY_WEIGHTS := {
	1: {"common": 55.0, "rare": 30.0, "epic": 12.0, "legendary": 3.0, "destiny": 0.0},
	2: {"common": 25.0, "rare": 40.0, "epic": 25.0, "legendary": 8.0, "destiny": 2.0},
	3: {"common": 10.0, "rare": 30.0, "epic": 35.0, "legendary": 18.0, "destiny": 7.0},
}
const SLOT_NAMES := {
	"advance": "推进",
	"management": "经营",
	"opportunity": "机遇",
}

var repository: DataRepository
var rng := RandomNumberGenerator.new()


func _init(data_repository: DataRepository, seed_value := 0) -> void:
	repository = data_repository
	if int(seed_value) == 0:
		rng.randomize()
	else:
		rng.seed = int(seed_value)


func generate_offer(state: RunState) -> Array:
	var offers := []
	var used_city_ids := []
	var type_counts := {}

	for slot_id in SLOT_ORDER:
		var type_weights := get_type_weights(slot_id, state, type_counts)
		var node_type := _weighted_pick(type_weights)
		if node_type.is_empty():
			node_type = "encounter"

		var template := _pick_template(node_type, state.stage)
		if template.is_empty():
			continue

		var target_city_id := ""
		if node_type == "siege":
			var legal_targets := get_legal_siege_targets(state)
			for used_city_id in used_city_ids:
				legal_targets.erase(used_city_id)
			if legal_targets.is_empty():
				node_type = "encounter"
				template = _pick_template(node_type, state.stage)
			else:
				target_city_id = str(legal_targets[rng.randi_range(0, legal_targets.size() - 1)])
				used_city_ids.append(target_city_id)

		var quality_weights := get_quality_weights(slot_id, node_type, state)
		var quality := _weighted_pick(quality_weights)
		var offer := _build_offer(state, slot_id, template, quality, target_city_id)
		offers.append(offer)
		type_counts[node_type] = int(type_counts.get(node_type, 0)) + 1

	return offers


func get_type_weights(slot_id: String, state: RunState, type_counts := {}) -> Dictionary:
	var weights: Dictionary = SLOT_TYPE_WEIGHTS.get(slot_id, {}).duplicate(true)

	if state.player_city_count() >= repository.get_all("cities").size():
		weights.erase("siege")
	if int(type_counts.get("siege", 0)) >= 2:
		weights.erase("siege")
	if int(type_counts.get("shop", 0)) >= 1:
		weights.erase("shop")
	if int(type_counts.get("rest", 0)) >= 1:
		weights.erase("rest")
	if state.copper < 10:
		weights.erase("recruit")

	if slot_id == "management":
		var morale_ratio := float(state.morale) / float(maxi(1, state.max_morale))
		if morale_ratio < 0.35 and weights.has("rest"):
			weights["rest"] = float(weights["rest"]) * 2.0
		if state.copper < 30 and weights.has("shop"):
			weights["shop"] = float(weights["shop"]) * 0.5
		if state.rounds_without_shop >= 3 and weights.has("shop"):
			weights["shop"] = float(weights["shop"]) * 1.5
		if state.rounds_without_rest >= 3 and morale_ratio < 0.60 and weights.has("rest"):
			weights["rest"] = float(weights["rest"]) * 1.5
		if state.stage >= 2 and state.owned_soul_ids.size() < 3 and state.copper >= 10 and weights.has("recruit"):
			weights["recruit"] = float(weights["recruit"]) * 4.0
	elif slot_id == "opportunity":
		if state.stage >= 2 and state.owned_soul_ids.size() < 3 and state.copper >= 10 and weights.has("recruit"):
			weights["recruit"] = float(weights["recruit"]) * 2.0

	if weights.has("siege") and get_legal_siege_targets(state).is_empty():
		weights.erase("siege")
	return weights


func get_quality_weights(slot_id: String, node_type: String, state: RunState) -> Dictionary:
	var stage := clampi(state.stage, 1, 3)
	var weights: Dictionary = STAGE_QUALITY_WEIGHTS[stage].duplicate(true)

	if slot_id == "management":
		weights["destiny"] = 0.0
	elif slot_id == "opportunity":
		weights["common"] = float(weights["common"]) * 0.75
		weights["epic"] = float(weights["epic"]) * 1.25
		weights["legendary"] = float(weights["legendary"]) * 1.25
		weights["destiny"] = float(weights["destiny"]) * 1.25

	weights["legendary"] = float(weights["legendary"]) + floori(float(state.threat) / 10.0) * 3.0
	weights["destiny"] = float(weights["destiny"]) + floori(float(state.gaze) / 10.0) * 3.0
	if slot_id == "management":
		weights["destiny"] = 0.0

	var template := _first_template(node_type, stage)
	var allowed: Array = template.get("allowed_qualities", [])
	if not allowed.has("destiny"):
		weights["legendary"] = float(weights["legendary"]) + float(weights["destiny"])
		weights["destiny"] = 0.0

	for quality in weights.keys():
		if not allowed.has(quality):
			weights[quality] = 0.0
	return weights


func get_legal_siege_targets(state: RunState) -> Array:
	var targets := []
	for owned_city_id_value in state.owned_city_ids:
		var owned_city := repository.get_item("cities", str(owned_city_id_value))
		for connected_id_value in owned_city.get("connections", []):
			var connected_id := str(connected_id_value)
			if state.owned_city_ids.has(connected_id) or targets.has(connected_id):
				continue
			targets.append(connected_id)
	targets.sort()
	return targets


func _pick_template(node_type: String, stage: int) -> Dictionary:
	var candidates := []
	for template in repository.get_all("nodes"):
		if str(template.get("type", "")) != node_type:
			continue
		if int(template.get("min_stage", 1)) > stage or int(template.get("max_stage", 3)) < stage:
			continue
		candidates.append(template)
	if candidates.is_empty():
		return {}
	return candidates[rng.randi_range(0, candidates.size() - 1)]


func _first_template(node_type: String, stage: int) -> Dictionary:
	for template in repository.get_all("nodes"):
		if str(template.get("type", "")) != node_type:
			continue
		if int(template.get("min_stage", 1)) <= stage and int(template.get("max_stage", 3)) >= stage:
			return template
	return {}


func _build_offer(
	state: RunState,
	slot_id: String,
	template: Dictionary,
	quality: String,
	target_city_id: String
) -> Dictionary:
	var node_name := str(template["name"])
	if not target_city_id.is_empty():
		node_name = "攻取%s" % repository.get_item("cities", target_city_id).get("name", target_city_id)

	return {
		"offer_id": "%d-%s-%d" % [state.node_offer_round + 1, slot_id, rng.randi()],
		"slot": slot_id,
		"slot_name": SLOT_NAMES[slot_id],
		"node_id": str(template["id"]),
		"type": str(template["type"]),
		"quality": quality,
		"title": node_name,
		"description": str(template["description"]),
		"risk": str(template["risk"]),
		"reward": str(template["reward"]),
		"target_city_id": target_city_id,
	}


func _weighted_pick(weights: Dictionary) -> String:
	var total := 0.0
	for value in weights.values():
		total += maxf(0.0, float(value))
	if total <= 0.0:
		return ""

	var roll := rng.randf_range(0.0, total)
	var cursor := 0.0
	var keys: Array = weights.keys()
	keys.sort()
	for key in keys:
		cursor += maxf(0.0, float(weights[key]))
		if roll <= cursor:
			return str(key)
	return str(keys.back())

class_name DataRepository
extends RefCounted

const DATA_PATHS := {
	"leaders": "res://data/leaders.json",
	"cities": "res://data/cities.json",
	"cards": "res://data/cards.json",
	"nodes": "res://data/nodes.json",
	"encounters": "res://data/encounters.json",
	"souls": "res://data/souls.json",
	"equipment": "res://data/equipment.json",
	"policies": "res://data/policies.json",
	"enemies": "res://data/enemies.json",
	"bosses": "res://data/bosses.json",
	"keywords": "res://data/keywords.json",
}

const CARD_TYPES := ["corps", "tactic", "formation", "leader", "soul", "status"]
const CARD_RARITIES := ["common", "rare", "epic", "legendary", "destiny"]
const CARD_FACTIONS := ["neutral", "wei", "shu", "wu", "qun"]
const CARD_POSITIONS := ["none", "front", "rear"]
const LEADER_FACTIONS := ["wei", "shu"]
const NODE_TYPES := ["siege", "shop", "recruit", "rest", "encounter"]
const NODE_QUALITIES := ["common", "rare", "epic", "legendary", "destiny"]

var collections: Dictionary = {}
var indexes: Dictionary = {}
var errors: Array = []
var warnings: Array = []


func load_all() -> bool:
	collections.clear()
	indexes.clear()
	errors.clear()
	warnings.clear()

	for collection_name in DATA_PATHS:
		collections[collection_name] = _load_array(DATA_PATHS[collection_name], collection_name)
		_build_index(collection_name)

	_validate_cards()
	_validate_cities()
	_validate_leaders()
	_validate_keywords()
	_validate_nodes()
	_validate_encounters()
	_validate_enemies()
	_validate_bosses()
	_validate_equipment()
	_validate_policies()
	_validate_souls()
	return errors.is_empty()


func get_all(collection_name: String) -> Array:
	return collections.get(collection_name, [])


func get_item(collection_name: String, item_id: String) -> Dictionary:
	var index: Dictionary = indexes.get(collection_name, {})
	return index.get(item_id, {})


func has_item(collection_name: String, item_id: String) -> bool:
	var index: Dictionary = indexes.get(collection_name, {})
	return index.has(item_id)


func validation_summary() -> String:
	if errors.is_empty():
		return "数据校验通过：%d 位领袖、%d 座城、%d 张卡牌数据。" % [
			get_all("leaders").size(),
			get_all("cities").size(),
			get_all("cards").size(),
		]
	return "数据校验失败：%d 个错误。" % errors.size()


func _load_array(path: String, collection_name: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("%s：无法打开 %s。" % [collection_name, path])
		return []

	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	if parse_error != OK:
		errors.append("%s：JSON 解析失败，第 %d 行：%s。" % [
			collection_name,
			parser.get_error_line(),
			parser.get_error_message(),
		])
		return []

	if not parser.data is Array:
		errors.append("%s：根节点必须是数组。" % collection_name)
		return []
	return parser.data


func _build_index(collection_name: String) -> void:
	var index := {}
	var records: Array = collections.get(collection_name, [])
	for record_index in range(records.size()):
		var record = records[record_index]
		if not record is Dictionary:
			errors.append("%s[%d]：记录必须是对象。" % [collection_name, record_index])
			continue
		var item_id := str(record.get("id", "")).strip_edges()
		if item_id.is_empty():
			errors.append("%s[%d]：缺少 id。" % [collection_name, record_index])
			continue
		if index.has(item_id):
			errors.append("%s：id 重复：%s。" % [collection_name, item_id])
			continue
		index[item_id] = record
	indexes[collection_name] = index


func _validate_cards() -> void:
	for card in get_all("cards"):
		if not card is Dictionary:
			continue
		var card_id := str(card.get("id", "<unknown>"))
		_require_fields("cards", card, [
			"name", "type", "rarity", "faction", "cost", "position",
			"attack", "health", "keywords", "description", "effect_id", "collectible",
		], card_id)
		_validate_enum("cards", card_id, "type", str(card.get("type", "")), CARD_TYPES)
		_validate_enum("cards", card_id, "rarity", str(card.get("rarity", "")), CARD_RARITIES)
		_validate_enum("cards", card_id, "faction", str(card.get("faction", "")), CARD_FACTIONS)
		_validate_enum("cards", card_id, "position", str(card.get("position", "")), CARD_POSITIONS)
		if int(card.get("cost", -1)) < 0:
			errors.append("cards/%s：cost 不能小于 0。" % card_id)
		if not card.get("keywords", []) is Array:
			errors.append("cards/%s：keywords 必须是数组。" % card_id)
		if not card.get("collectible", false) is bool:
			errors.append("cards/%s：collectible 必须是布尔值。" % card_id)


func _validate_cities() -> void:
	if get_all("cities").size() != 18:
		errors.append("cities：第一版必须正好定义 18 座城，当前为 %d。" % get_all("cities").size())

	for city in get_all("cities"):
		if not city is Dictionary:
			continue
		var city_id := str(city.get("id", "<unknown>"))
		_require_fields("cities", city, ["name", "region", "map_position", "connections"], city_id)

		var map_position = city.get("map_position", [])
		if not map_position is Array or map_position.size() != 2:
			errors.append("cities/%s：map_position 必须包含两个坐标。" % city_id)
		else:
			var x := float(map_position[0])
			var y := float(map_position[1])
			if x < 0.0 or x > 1.0 or y < 0.0 or y > 1.0:
				errors.append("cities/%s：map_position 必须位于 0 到 1。" % city_id)

		var connections = city.get("connections", [])
		if not connections is Array:
			errors.append("cities/%s：connections 必须是数组。" % city_id)
			continue
		for connected_id_value in connections:
			var connected_id := str(connected_id_value)
			if connected_id == city_id:
				errors.append("cities/%s：不能连接自身。" % city_id)
				continue
			if not has_item("cities", connected_id):
				errors.append("cities/%s：连接了不存在的城市 %s。" % [city_id, connected_id])
				continue
			var connected_city := get_item("cities", connected_id)
			if not connected_city.get("connections", []).has(city_id):
				errors.append("cities：%s 与 %s 的连接不是双向连接。" % [city_id, connected_id])


func _validate_leaders() -> void:
	if get_all("leaders").size() != 2:
		errors.append("leaders：第一版只能包含曹操和刘备，当前为 %d 位。" % get_all("leaders").size())

	for leader in get_all("leaders"):
		if not leader is Dictionary:
			continue
		var leader_id := str(leader.get("id", "<unknown>"))
		_require_fields("leaders", leader, [
			"name", "title", "faction", "beast", "color", "portrait_path", "morale", "copper",
			"threat", "gaze", "start_city_id", "playstyle", "passive", "active",
			"god_awakening", "ghost_awakening", "initial_deck",
		], leader_id)
		_validate_enum("leaders", leader_id, "faction", str(leader.get("faction", "")), LEADER_FACTIONS)
		var portrait_path := str(leader.get("portrait_path", ""))
		if not ResourceLoader.exists(portrait_path):
			errors.append("leaders/%s：领袖立绘不存在：%s。" % [leader_id, portrait_path])

		var start_city_id := str(leader.get("start_city_id", ""))
		if not has_item("cities", start_city_id):
			errors.append("leaders/%s：初始城不存在：%s。" % [leader_id, start_city_id])

		var initial_deck = leader.get("initial_deck", [])
		if not initial_deck is Array:
			errors.append("leaders/%s：initial_deck 必须是数组。" % leader_id)
			continue
		if initial_deck.size() != 12:
			errors.append("leaders/%s：初始卡组必须为 12 张，当前为 %d。" % [leader_id, initial_deck.size()])
		for card_id_value in initial_deck:
			var card_id := str(card_id_value)
			if not has_item("cards", card_id):
				errors.append("leaders/%s：初始卡组引用不存在的卡牌 %s。" % [leader_id, card_id])


func _validate_keywords() -> void:
	for keyword in get_all("keywords"):
		if not keyword is Dictionary:
			continue
		var keyword_id := str(keyword.get("id", "<unknown>"))
		_require_fields("keywords", keyword, ["name", "description"], keyword_id)

	for card in get_all("cards"):
		if not card is Dictionary:
			continue
		for keyword_id_value in card.get("keywords", []):
			var keyword_id := str(keyword_id_value)
			if not has_item("keywords", keyword_id):
				errors.append("cards/%s：引用不存在的关键词 %s。" % [card.get("id", ""), keyword_id])


func _validate_nodes() -> void:
	if get_all("nodes").size() < NODE_TYPES.size():
		errors.append("nodes：第一版至少需要五种节点模板。")

	var seen_types := {}
	for node in get_all("nodes"):
		if not node is Dictionary:
			continue
		var node_id := str(node.get("id", "<unknown>"))
		_require_fields("nodes", node, [
			"type", "name", "min_stage", "max_stage", "allowed_qualities",
			"description", "risk", "reward",
		], node_id)

		var node_type := str(node.get("type", ""))
		_validate_enum("nodes", node_id, "type", node_type, NODE_TYPES)
		seen_types[node_type] = true

		var min_stage := int(node.get("min_stage", 0))
		var max_stage := int(node.get("max_stage", 0))
		if min_stage < 1 or max_stage > 3 or min_stage > max_stage:
			errors.append("nodes/%s：阶段范围无效。" % node_id)

		var allowed_qualities = node.get("allowed_qualities", [])
		if not allowed_qualities is Array or allowed_qualities.is_empty():
			errors.append("nodes/%s：allowed_qualities 必须是非空数组。" % node_id)
			continue
		for quality_value in allowed_qualities:
			_validate_enum("nodes", node_id, "allowed_qualities", str(quality_value), NODE_QUALITIES)

	for node_type in NODE_TYPES:
		if not seen_types.has(node_type):
			errors.append("nodes：缺少 %s 类型模板。" % node_type)


func _validate_encounters() -> void:
	if get_all("encounters").size() != 5:
		errors.append("encounters：第一版必须定义五个品质样板，当前为%d个。" % get_all("encounters").size())
	var seen_qualities := {}
	for event in get_all("encounters"):
		if not event is Dictionary:
			continue
		var event_id := str(event.get("id", "<unknown>"))
		_require_fields("encounters", event, ["quality", "title", "description", "options"], event_id)
		var quality := str(event.get("quality", ""))
		_validate_enum("encounters", event_id, "quality", quality, NODE_QUALITIES)
		if seen_qualities.has(quality):
			errors.append("encounters：品质%s存在多个第一版样板。" % quality)
		seen_qualities[quality] = true
		var options = event.get("options", [])
		if not options is Array or options.size() < 2 or options.size() > 3:
			errors.append("encounters/%s：options 必须包含2至3项。" % event_id)
			continue
		var seen_option_ids := {}
		for option in options:
			if not option is Dictionary:
				errors.append("encounters/%s：选项必须是对象。" % event_id)
				continue
			_require_fields(
				"encounters/%s" % event_id,
				option,
				["id", "title", "description", "effect_id"],
				str(option.get("id", "<unknown>"))
			)
			var option_id := str(option.get("id", ""))
			if seen_option_ids.has(option_id):
				errors.append("encounters/%s：选项id重复：%s。" % [event_id, option_id])
			seen_option_ids[option_id] = true
	for quality in NODE_QUALITIES:
		if not seen_qualities.has(quality):
			errors.append("encounters：缺少%s品质样板。" % quality)


func _validate_enemies() -> void:
	var record_types := ["unit", "formation", "spell", "encounter"]
	for enemy_record in get_all("enemies"):
		if not enemy_record is Dictionary:
			continue
		var record_id := str(enemy_record.get("id", "<unknown>"))
		_require_fields("enemies", enemy_record, ["record_type", "name"], record_id)
		var record_type := str(enemy_record.get("record_type", ""))
		_validate_enum("enemies", record_id, "record_type", record_type, record_types)
		match record_type:
			"unit":
				_require_fields("enemies", enemy_record, [
					"position", "attack", "health", "keywords", "description",
				], record_id)
			"formation":
				_require_fields("enemies", enemy_record, ["description"], record_id)
			"spell":
				_require_fields("enemies", enemy_record, ["damage", "description"], record_id)
			"encounter":
				_require_fields("enemies", enemy_record, [
					"quality", "defense_by_stage", "formation_id", "spell_id",
					"fixed_actions", "description",
				], record_id)
				if not has_item("enemies", str(enemy_record.get("formation_id", ""))):
					errors.append("enemies/%s：引用的阵法不存在。" % record_id)
				if not has_item("enemies", str(enemy_record.get("spell_id", ""))):
					errors.append("enemies/%s：引用的妖术不存在。" % record_id)
				for action in enemy_record.get("fixed_actions", []):
					if str(action.get("action", "")) == "summon":
						var unit_id := str(action.get("unit_id", ""))
						if not has_item("enemies", unit_id):
							errors.append("enemies/%s：固定行动引用不存在的单位 %s。" % [record_id, unit_id])
					elif str(action.get("action", "")) == "summon_group":
						_validate_enemy_action_units(record_id, action.get("units", []))


func _validate_bosses() -> void:
	if get_all("bosses").size() != 3:
		errors.append("bosses：第一版必须定义3名阶段Boss，当前为%d名。" % get_all("bosses").size())
	var seen_stages := {}
	var seen_choices := {}
	for boss in get_all("bosses"):
		if not boss is Dictionary:
			continue
		var boss_id := str(boss.get("id", "<unknown>"))
		_require_fields("bosses", boss, [
			"name", "stage", "trigger_choice", "defense", "preparation_heal",
			"shop_quality", "initial_units", "formation", "spell", "core_mechanic",
			"description", "reward_summary",
		], boss_id)
		var boss_stage := int(boss.get("stage", 0))
		var trigger_choice := int(boss.get("trigger_choice", 0))
		if boss_stage < 1 or boss_stage > 3 or seen_stages.has(boss_stage):
			errors.append("bosses/%s：stage无效或重复：%d。" % [boss_id, boss_stage])
		seen_stages[boss_stage] = true
		if not [10, 20, 30].has(trigger_choice) or seen_choices.has(trigger_choice):
			errors.append("bosses/%s：trigger_choice无效或重复：%d。" % [boss_id, trigger_choice])
		seen_choices[trigger_choice] = true
		if int(boss.get("defense", 0)) <= 0 or int(boss.get("preparation_heal", 0)) <= 0:
			errors.append("bosses/%s：城防与准备恢复必须大于0。" % boss_id)
		_validate_enum(
			"bosses",
			boss_id,
			"battle_quality",
			str(boss.get("battle_quality", "rare")),
			NODE_QUALITIES
		)
		_validate_enum(
			"bosses",
			boss_id,
			"shop_quality",
			str(boss.get("shop_quality", "")),
			["rare", "epic", "legendary"]
		)
		if not boss.get("initial_units", []) is Array:
			errors.append("bosses/%s：initial_units必须是数组。" % boss_id)
		_validate_boss_enemy_references(boss, boss_id)


func _validate_boss_enemy_references(boss: Dictionary, boss_id: String) -> void:
	for field_name in ["formation_id", "spell_id", "base_unit_id", "followup_front_unit_id"]:
		var enemy_id := str(boss.get(field_name, ""))
		if enemy_id.is_empty():
			continue
		if not has_item("enemies", enemy_id):
			errors.append("bosses/%s：%s 引用了不存在的敌方数据 %s。" % [boss_id, field_name, enemy_id])
	for entry in boss.get("initial_unit_ids", []):
		if not entry is Dictionary:
			errors.append("bosses/%s：initial_unit_ids 必须由对象组成。" % boss_id)
			continue
		var unit_id := str(entry.get("unit_id", ""))
		if not has_item("enemies", unit_id):
			errors.append("bosses/%s：初始单位引用不存在：%s。" % [boss_id, unit_id])
	for action in boss.get("fixed_actions", []):
		if not action is Dictionary:
			errors.append("bosses/%s：fixed_actions 必须由对象组成。" % boss_id)
			continue
		for field_name in ["unit_id", "formation_id", "spell_id"]:
			var enemy_id := str(action.get(field_name, ""))
			if not enemy_id.is_empty() and not has_item("enemies", enemy_id):
				errors.append("bosses/%s：固定行动引用不存在：%s。" % [boss_id, enemy_id])
		if str(action.get("action", "")) == "summon_group":
			_validate_enemy_action_units("bosses/%s" % boss_id, action.get("units", []))
	for threshold in boss.get("thresholds", []):
		if not threshold is Dictionary:
			errors.append("bosses/%s：thresholds 必须由对象组成。" % boss_id)
			continue
		if int(threshold.get("defense_lte", 0)) <= 0:
			errors.append("bosses/%s：thresholds 缺少有效 defense_lte。" % boss_id)
		for field_name in ["unit_id", "formation_id", "spell_id"]:
			var enemy_id := str(threshold.get(field_name, ""))
			if not enemy_id.is_empty() and not has_item("enemies", enemy_id):
				errors.append("bosses/%s：血线行动引用不存在：%s。" % [boss_id, enemy_id])


func _validate_enemy_action_units(owner_id: String, units: Array) -> void:
	for entry in units:
		if not entry is Dictionary:
			errors.append("%s：summon_group 的 units 必须由对象组成。" % owner_id)
			continue
		var unit_id := str(entry.get("unit_id", ""))
		if not has_item("enemies", unit_id):
			errors.append("%s：summon_group 引用不存在的单位 %s。" % [owner_id, unit_id])


func _validate_equipment() -> void:
	var rarities := ["common", "rare", "epic", "legendary"]
	if get_all("equipment").size() != 12:
		errors.append("equipment：第一版必须定义12件装备，当前为%d件。" % get_all("equipment").size())
	for equipment in get_all("equipment"):
		if not equipment is Dictionary:
			continue
		var equipment_id := str(equipment.get("id", "<unknown>"))
		_require_fields("equipment", equipment, ["name", "rarity", "description", "effect_id"], equipment_id)
		_validate_enum(
			"equipment",
			equipment_id,
			"rarity",
			str(equipment.get("rarity", "")),
			rarities
		)


func _validate_policies() -> void:
	if get_all("policies").size() != 10:
		errors.append("policies：第一版必须定义10个国策，当前为%d个。" % get_all("policies").size())
	for policy in get_all("policies"):
		if not policy is Dictionary:
			continue
		var policy_id := str(policy.get("id", "<unknown>"))
		_require_fields("policies", policy, ["name", "description", "effect_id"], policy_id)


func _validate_souls() -> void:
	if get_all("souls").size() != 14:
		errors.append("souls：第一版必须定义10名原版将魂和4名天命将魂，当前为%d名。" % get_all("souls").size())
	for soul in get_all("souls"):
		if not soul is Dictionary:
			continue
		var soul_id := str(soul.get("id", "<unknown>"))
		_require_fields("souls", soul, [
			"name", "type", "faction", "rarity", "cost", "position", "attack", "health",
			"keywords", "description", "effect_id", "awakened",
		], soul_id)
		_validate_enum("souls", soul_id, "type", str(soul.get("type", "")), ["soul"])
		_validate_enum("souls", soul_id, "faction", str(soul.get("faction", "")), ["wei", "shu"])
		_validate_enum("souls", soul_id, "rarity", str(soul.get("rarity", "")), ["legendary", "destiny"])
		_validate_enum("souls", soul_id, "position", str(soul.get("position", "")), ["front", "rear"])
		if bool(soul.get("awakened", false)):
			var base_soul_id := str(soul.get("base_soul_id", ""))
			if base_soul_id.is_empty() or not has_item("souls", base_soul_id):
				errors.append("souls/%s：觉醒将魂必须引用有效 base_soul_id。" % soul_id)
		for keyword_id_value in soul.get("keywords", []):
			if not has_item("keywords", str(keyword_id_value)):
				errors.append("souls/%s：引用不存在的关键词%s。" % [soul_id, str(keyword_id_value)])


func _require_fields(collection_name: String, record: Dictionary, fields: Array, item_id: String) -> void:
	for field_name in fields:
		if not record.has(field_name):
			errors.append("%s/%s：缺少字段 %s。" % [collection_name, item_id, field_name])


func _validate_enum(
	collection_name: String,
	item_id: String,
	field_name: String,
	value: String,
	allowed_values: Array
) -> void:
	if not allowed_values.has(value):
		errors.append("%s/%s：%s 的值无效：%s。" % [collection_name, item_id, field_name, value])

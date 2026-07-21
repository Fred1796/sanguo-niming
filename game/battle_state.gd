class_name BattleState
extends RefCounted

const HAND_LIMIT := 10
const STARTING_HAND_SIZE := 5
const TURN_DRAW_COUNT := 5
const BASE_ORDERS := 3
const FRONT_SLOTS := 3
const REAR_SLOTS := 2
const ROUND_FRONT_POWER_THRESHOLD := 2.0
const QUALITY_NAMES := {
	"common": "普通",
	"rare": "稀有",
	"epic": "史诗",
	"legendary": "传奇",
	"destiny": "天命",
}

var repository: DataRepository
var rng := RandomNumberGenerator.new()
var run_state_ref: RunState

var leader_id := ""
var leader_awakening := ""
var battle_kind := "siege"
var boss_id := ""
var node: Dictionary = {}
var encounter: Dictionary = {}
var player_morale := 0
var player_max_morale := 0
var enemy_defense := 0
var enemy_max_defense := 0
var momentum := 0
var round_situation_score := 0
var player_turn := 1
var enemy_turn := 0
var orders := BASE_ORDERS
var stored_orders := 0
var extra_next_orders := 0
var extra_next_draws := 0
var draw_pile: Array = []
var discard_pile: Array = []
var fallen_souls: Array = []
var hand: Array = []
var player_front: Array = [null, null, null]
var player_rear: Array = [null, null]
var enemy_front: Array = [null, null, null]
var enemy_rear: Array = [null, null]
var player_formation: Dictionary = {}
var enemy_formation: Dictionary = {}
var result := ""
var pending_choice := ""
var pending_discard_count := 0
var pending_press_after_discard := false
var pending_end_turn_after_discard := false
var foresight_card_id := ""
var planned_enemy_action: Dictionary = {}
var last_enemy_action_was_spell := false
var enemy_spell_cooldown := 0
var leader_active_used := false
var cao_first_momentum_triggered := false
var liu_first_front_death_triggered := false
var round_player_direct_situation_used := false
var round_enemy_direct_situation_used := false
var gaze_plague_triggered := false
var threat_first_summon_triggered := false
var next_corps_discount := 0
var corps_discount_this_turn := 0
var next_corps_free_and_rush := false
var card_cost_modifiers: Dictionary = {}
var battle_gaze := 0
var temporary_gaze := 0
var gaze_spell_bonus_used := false
var equipment_ids: Array = []
var policy_ids: Array = []
var first_front_played := false
var first_store_cycle_triggered := false
var first_momentum_equipment_triggered := false
var first_front_damage_guard_triggered := false
var first_tactic_equipment_triggered := false
var first_restore_policy_triggered := false
var vanguard_order_used := false
var myriad_soul_banner_triggers := 0
var break_yellow_heaven_used := false
var blocked_enemy_formations: Array = []
var reverse_fate_edict_used := false
var taiping_talisman_consumed := false
var momentum_increased_this_turn := false
var advantage_attack_bonus_used_this_turn := false
var disadvantage_attack_penalty_used_this_turn := false
var disadvantage_tactic_bonus_used_this_turn := false
var hanshi_militia_death_draw_active := false
var tao_yuan_formation_used_this_turn := false
var militia_buff_used_this_turn := false
var leader_militia_buff_used_this_turn := false
var zhang_liao_first_kill_used := false
var zhao_yun_return_used := false
var huang_zhong_first_shot_used := false
var xu_chu_first_pursuit_used := false
var guan_yu_execute_used := false
var guan_yu_deadlock_execute_this_battle := false
var zhang_fei_bridge_used := false
var zhuge_ba_zhen_used := false
var guo_jia_spell_damage_reduction := 0
var guo_jia_spell_blocked_once := false
var foresight_remaining := 0
var defense_thresholds_triggered: Dictionary = {}
var battle_stats: Dictionary = {}
var log_entries: Array = []


func _init(data_repository: DataRepository, seed_value := 0) -> void:
	repository = data_repository
	if int(seed_value) == 0:
		rng.randomize()
	else:
		rng.seed = int(seed_value)


func start_common_siege(run_state: RunState, node_offer: Dictionary) -> void:
	var battle_node := node_offer.duplicate(true)
	_start_battle(
		run_state,
		battle_node,
		_encounter_for_quality(str(battle_node.get("quality", "common"))),
		"siege",
		""
	)


func start_boss_battle(run_state: RunState, boss: Dictionary) -> void:
	var stage_value := int(boss.get("stage", run_state.stage))
	var synthetic_node := {
		"offer_id": "boss:%s" % str(boss.get("id", "")),
		"type": "boss",
		"quality": str(boss.get("battle_quality", "legendary")),
		"title": str(boss.get("name", "Boss")),
		"description": str(boss.get("description", "")),
		"target_city_id": "",
	}
	var boss_encounter := {
		"id": str(boss.get("id", "")),
		"name": str(boss.get("name", "Boss")),
		"quality": str(boss.get("battle_quality", "legendary")),
		"defense_by_stage": {
			"1": int(boss.get("defense", 1)),
			"2": int(boss.get("defense", 1)),
			"3": int(boss.get("defense", 1)),
		},
		"stage": stage_value,
		"formation_id": str(boss.get("formation_id", "")),
		"spell_id": str(boss.get("spell_id", "")),
		"base_unit_id": str(boss.get("base_unit_id", "huangjin_follower")),
		"followup_front_unit_id": str(boss.get("followup_front_unit_id", boss.get("base_unit_id", "huangjin_follower"))),
		"initial_units": boss.get("initial_unit_ids", []).duplicate(true),
		"fixed_actions": boss.get("fixed_actions", []).duplicate(true),
		"thresholds": boss.get("thresholds", []).duplicate(true),
		"core_mechanic": str(boss.get("core_mechanic", "")),
		"description": str(boss.get("description", "")),
	}
	_start_battle(run_state, synthetic_node, boss_encounter, "boss", str(boss.get("id", "")))


func is_boss_battle() -> bool:
	return battle_kind == "boss"


func _start_battle(
	run_state: RunState,
	node_offer: Dictionary,
	encounter_data: Dictionary,
	kind: String,
	battle_id: String
) -> void:
	run_state_ref = run_state
	leader_id = run_state.leader_id
	leader_awakening = run_state.leader_awakening
	battle_kind = kind
	boss_id = battle_id
	node = node_offer.duplicate(true)
	encounter = encounter_data.duplicate(true)
	player_morale = run_state.morale
	player_max_morale = run_state.max_morale
	enemy_max_defense = int(encounter["defense_by_stage"][str(run_state.stage)])
	enemy_defense = enemy_max_defense
	momentum = 0
	if run_state.stage >= 3:
		momentum -= 1
	if run_state.threat >= 75:
		momentum -= 1
	momentum = clampi(momentum, -3, 3)
	round_situation_score = 0

	player_turn = 1
	enemy_turn = 0
	orders = BASE_ORDERS
	stored_orders = 0
	extra_next_orders = 0
	extra_next_draws = 0
	draw_pile = run_state.deck_card_ids.duplicate(true)
	for soul_id_value in run_state.soul_loadout:
		var soul_id := str(soul_id_value)
		if not soul_id.is_empty():
			draw_pile.append(soul_id)
	discard_pile = []
	fallen_souls = []
	hand = []
	player_front = [null, null, null]
	player_rear = [null, null]
	enemy_front = [null, null, null]
	enemy_rear = [null, null]
	player_formation = {}
	enemy_formation = {}
	result = ""
	pending_choice = ""
	pending_discard_count = 0
	pending_press_after_discard = false
	pending_end_turn_after_discard = false
	foresight_card_id = ""
	last_enemy_action_was_spell = false
	enemy_spell_cooldown = 0
	leader_active_used = false
	cao_first_momentum_triggered = false
	liu_first_front_death_triggered = false
	round_player_direct_situation_used = false
	round_enemy_direct_situation_used = false
	gaze_plague_triggered = false
	threat_first_summon_triggered = false
	next_corps_discount = 0
	corps_discount_this_turn = 0
	next_corps_free_and_rush = false
	card_cost_modifiers = {}
	policy_ids = run_state.owned_policy_ids.duplicate(true)
	battle_gaze = maxi(0, run_state.gaze - (25 if _has_policy("investiture_altar") else 0))
	temporary_gaze = 0
	gaze_spell_bonus_used = false
	equipment_ids = run_state.owned_equipment_ids.duplicate(true)
	first_front_played = false
	first_store_cycle_triggered = false
	first_momentum_equipment_triggered = false
	first_front_damage_guard_triggered = false
	first_tactic_equipment_triggered = false
	first_restore_policy_triggered = false
	vanguard_order_used = false
	myriad_soul_banner_triggers = 0
	break_yellow_heaven_used = false
	blocked_enemy_formations = []
	reverse_fate_edict_used = false
	taiping_talisman_consumed = false
	momentum_increased_this_turn = false
	_reset_momentum_damage_triggers()
	hanshi_militia_death_draw_active = false
	tao_yuan_formation_used_this_turn = false
	militia_buff_used_this_turn = false
	leader_militia_buff_used_this_turn = false
	zhang_liao_first_kill_used = false
	zhao_yun_return_used = false
	huang_zhong_first_shot_used = false
	xu_chu_first_pursuit_used = false
	guan_yu_execute_used = false
	guan_yu_deadlock_execute_this_battle = false
	zhang_fei_bridge_used = false
	zhuge_ba_zhen_used = false
	guo_jia_spell_damage_reduction = 0
	guo_jia_spell_blocked_once = false
	foresight_remaining = 0
	defense_thresholds_triggered = {}
	log_entries = []
	_reset_battle_stats()

	_shuffle(draw_pile)
	_draw_cards(STARTING_HAND_SIZE)
	_setup_initial_enemy_units(run_state)
	if _has_policy("prefecture_defense") and run_state.owned_city_ids.size() >= 4:
		var restore_amount := int(floor(float(run_state.owned_city_ids.size()) / 4.0)) * 3
		_restore_morale(restore_amount)
		if restore_amount > 0:
			_log("州郡联防：战斗开始恢复%d军心。" % restore_amount)
	if _has_equipment("red_hare"):
		orders += 1
		_log("赤兔马：首回合军令+1。")
	if _has_equipment("old_war_banner"):
		_change_momentum(1)
		_log("旧军旗：战势+1。")
	_record_momentum_turn_state()
	planned_enemy_action = _plan_enemy_action(run_state)
	_log("%s开始：敌方城防 %d。" % [encounter.get("name", "攻城"), enemy_defense])


func _reset_battle_stats() -> void:
	battle_stats = {
		"battle_kind": battle_kind,
		"battle_quality": str(encounter.get("quality", node.get("quality", "common"))),
		"enemy_name": str(encounter.get("name", node.get("title", "敌军"))),
		"starting_morale": player_morale,
		"lowest_morale": player_morale,
		"min_momentum": momentum,
		"max_momentum": momentum,
		"press_turns": 0,
		"deadlock_turns": 0,
		"cards_played": 0,
		"end_turn_discards": 0,
		"overdraw_discards": 0,
		"enemy_units_killed": 0,
		"player_units_dead": 0,
		"enemy_direct_hits": 0,
		"player_direct_hits": 0,
		"enemy_spells": 0,
		"enemy_summons": 0,
		"enemy_formations": 0,
	}


func battle_summary() -> Dictionary:
	var summary := battle_stats.duplicate(true)
	var starting_morale := int(summary.get("starting_morale", player_max_morale))
	var lowest_morale := int(summary.get("lowest_morale", player_morale))
	summary["result"] = result
	summary["turns"] = maxi(1, player_turn)
	summary["ending_morale"] = player_morale
	summary["morale_lost"] = maxi(0, starting_morale - player_morale)
	summary["lowest_morale"] = mini(lowest_morale, player_morale)
	summary["min_momentum"] = mini(int(summary.get("min_momentum", momentum)), momentum)
	summary["max_momentum"] = maxi(int(summary.get("max_momentum", momentum)), momentum)
	summary["enemy_defense"] = enemy_defense
	summary["enemy_max_defense"] = enemy_max_defense
	summary["diagnosis_tags"] = _battle_diagnosis_tags(summary)
	return summary


func battle_summary_text() -> String:
	var summary: Dictionary = battle_summary()
	var tags: Array = summary.get("diagnosis_tags", [])
	var tag_values := PackedStringArray()
	for tag_value in tags:
		tag_values.append(str(tag_value))
	var tag_text := "、".join(tag_values) if not tag_values.is_empty() else "常规战斗"
	var battle_label := str(summary.get("enemy_name", "敌军"))
	var quality_label := _quality_name(str(summary.get("battle_quality", "common")))
	return "%s · %s\n用时%d回合 / 损失军心%d / 最低军心%d / 战势区间 %+d~%+d / 打出牌%d / 弃牌%d / 溢出%d\n标签：%s\n击杀敌军%d / 我方阵亡%d / 我方直击%d / 敌方直击%d / 妖术%d / 召唤%d / 阵法%d" % [
		battle_label,
		quality_label,
		int(summary.get("turns", 1)),
		int(summary.get("morale_lost", 0)),
		int(summary.get("lowest_morale", player_morale)),
		int(summary.get("min_momentum", momentum)),
		int(summary.get("max_momentum", momentum)),
		int(summary.get("cards_played", 0)),
		int(summary.get("end_turn_discards", 0)),
		int(summary.get("overdraw_discards", 0)),
		tag_text,
		int(summary.get("enemy_units_killed", 0)),
		int(summary.get("player_units_dead", 0)),
		int(summary.get("player_direct_hits", 0)),
		int(summary.get("enemy_direct_hits", 0)),
		int(summary.get("enemy_spells", 0)),
		int(summary.get("enemy_summons", 0)),
		int(summary.get("enemy_formations", 0)),
	]


func _battle_diagnosis_tags(summary: Dictionary) -> Array:
	var tags: Array = []
	var starting_morale := maxi(1, int(summary.get("starting_morale", player_max_morale)))
	var morale_lost := int(summary.get("morale_lost", 0))
	var lowest_morale := int(summary.get("lowest_morale", player_morale))
	var cards_played := int(summary.get("cards_played", 0))
	var end_turn_discards := int(summary.get("end_turn_discards", 0))
	var enemy_units_killed := int(summary.get("enemy_units_killed", 0))
	var player_units_dead := int(summary.get("player_units_dead", 0))

	if lowest_morale <= int(ceil(float(starting_morale) * 0.25)):
		tags.append("险胜")
	if int(summary.get("deadlock_turns", 0)) >= 2 or int(summary.get("min_momentum", 0)) <= -3:
		tags.append("战势失控")
	if end_turn_discards >= maxi(8, cards_played * 2):
		tags.append("卡手明显")
	if player_units_dead >= enemy_units_killed + 2 or int(summary.get("enemy_direct_hits", 0)) >= 2:
		tags.append("敌方压场")
	if (
		str(summary.get("result", "")) == "victory"
		and morale_lost <= maxi(3, int(ceil(float(starting_morale) * 0.15)))
		and int(summary.get("min_momentum", 0)) >= 0
	):
		tags.append("场面稳定")
	if tags.is_empty():
		tags.append("常规战斗")
	return tags


func _increment_battle_stat(key: String, amount := 1) -> void:
	if battle_stats.is_empty():
		return
	battle_stats[key] = int(battle_stats.get(key, 0)) + amount


func _track_morale() -> void:
	if battle_stats.is_empty():
		return
	battle_stats["lowest_morale"] = mini(int(battle_stats.get("lowest_morale", player_morale)), player_morale)


func _track_momentum() -> void:
	if battle_stats.is_empty():
		return
	battle_stats["min_momentum"] = mini(int(battle_stats.get("min_momentum", momentum)), momentum)
	battle_stats["max_momentum"] = maxi(int(battle_stats.get("max_momentum", momentum)), momentum)


func _record_momentum_turn_state() -> void:
	if battle_stats.is_empty():
		return
	if momentum == 3:
		_increment_battle_stat("press_turns")
	elif momentum == -3:
		_increment_battle_stat("deadlock_turns")


func get_card_cost(hand_index: int) -> int:
	if hand_index < 0 or hand_index >= hand.size():
		return 99
	var card := _get_player_card(str(hand[hand_index]))
	var cost := int(card.get("cost", 0))
	var card_id := str(card.get("id", ""))
	cost = maxi(0, cost - int(card_cost_modifiers.get(card_id, 0)))
	if _is_unit_card(card):
		if battle_kind == "siege" and _has_policy("vanguard_order") and not vanguard_order_used:
			cost = maxi(0, cost - 1)
		if next_corps_free_and_rush:
			return 0
		cost = maxi(0, cost - next_corps_discount - corps_discount_this_turn)
	if str(card.get("effect_id", "")) == "tactic_shensu" and momentum == 3:
		cost = maxi(0, cost - 1)
	return cost


func _is_unit_card(card: Dictionary) -> bool:
	return ["corps", "soul"].has(str(card.get("type", "")))


func get_play_targets(hand_index: int) -> Array:
	if hand_index < 0 or hand_index >= hand.size():
		return []
	if not pending_choice.is_empty() or result != "":
		return []
	var card := _get_player_card(str(hand[hand_index]))
	if get_card_cost(hand_index) > orders:
		return []

	if ["corps", "soul"].has(str(card.get("type", ""))):
		if str(card.get("position", "front")) == "rear":
			return (
				_playable_unit_slot_targets(player_rear, "player_rear")
				+ _playable_unit_slot_targets(player_front, "player_front")
			)
		return _playable_unit_slot_targets(player_front, "player_front")
	if str(card.get("type", "")) == "formation":
		return ["none"]

	match str(card.get("effect_id", "")):
		"damage_enemy_unit_3", "tactic_fanjian", "tactic_wuchao":
			return _occupied_slot_targets(enemy_front, "enemy_front") + _occupied_slot_targets(enemy_rear, "enemy_rear")
		"damage_front_4_breach_2", "tactic_break_camp":
			return _occupied_slot_targets(enemy_front, "enemy_front")
		"liu_buff_draw_on_losing", "tactic_taoyuan_oath", "liu_ghost_buff_death_draw":
			return _occupied_slot_targets(player_front, "player_front")
		_:
			return ["none"]


func play_card(hand_index: int, target := "none") -> bool:
	var valid_targets := get_play_targets(hand_index)
	if not valid_targets.has(target):
		return false

	var card_id := str(hand[hand_index])
	var card := _get_player_card(card_id)
	var cost := get_card_cost(hand_index)
	var zhao_yun_replayed := card_id == "zhao_yun" and int(card_cost_modifiers.get(card_id, 0)) >= 2
	orders -= cost
	hand.remove_at(hand_index)
	card_cost_modifiers.erase(card_id)
	_increment_battle_stat("cards_played")

	if _is_unit_card(card):
		if next_corps_discount > 0:
			next_corps_discount = 0
		var target_data := _parse_target(target)
		var slot_index := int(target_data["index"])
		var unit := _make_player_unit(card)
		unit["deployed_zone"] = str(target_data["zone"])
		if str(card.get("position", "front")) == "rear" and target_data["zone"] == "player_front":
			unit["rear_disabled"] = true
		var replaced_name := _replace_player_slot_if_needed(target_data["zone"], slot_index)
		if target_data["zone"] == "player_rear":
			player_rear[slot_index] = unit
		else:
			player_front[slot_index] = unit
			if not first_front_played:
				first_front_played = true
				if _has_equipment("iron_scale_armor"):
					unit["max_health"] = int(unit["max_health"]) + 1
					unit["health"] = int(unit["health"]) + 1
					_log("铁札甲使本场第一名前军获得+0/+1。")
				if _has_policy("prefecture_defense") and run_state_ref.owned_city_ids.size() >= 8:
					unit["max_health"] = int(unit["max_health"]) + 2
					unit["health"] = int(unit["health"]) + 2
					_log("州郡联防使本场第一名前军获得+0/+2。")
		if next_corps_free_and_rush:
			next_corps_free_and_rush = false
			_grant_rush(unit)
		if zhao_yun_replayed:
			_buff_unit(unit, 2, 2)
			_log("赵云七进七出后再入阵，获得+2/+2。")
		if (
			_is_unit_card(card)
			and battle_kind == "siege"
			and _has_policy("vanguard_order")
			and not vanguard_order_used
		):
			vanguard_order_used = true
			_grant_rush(unit)
			_log("先登军令：本场第一张单位牌费用-1并获得突击。")
		_resolve_unit_entry_effect(unit, card)
		if str(card.get("type", "")) == "soul":
			var situation_bonus := 3 if bool(card.get("awakened", false)) or str(card.get("rarity", "")) == "destiny" else 2
			_record_round_situation(
				situation_bonus,
				"天命将魂登场" if situation_bonus >= 3 else "将魂登场"
			)
		if replaced_name.is_empty():
			_log("我方打出%s。" % card["name"])
		else:
			_log("换防：撤下%s，打出%s。" % [replaced_name, card["name"]])
	elif str(card.get("type", "")) == "formation":
		if not player_formation.is_empty():
			var replaced_id := str(player_formation.get("card_id", ""))
			if not replaced_id.is_empty():
				discard_pile.append(replaced_id)
		player_formation = card.duplicate(true)
		player_formation["card_id"] = card_id
		_log("我方布下%s。" % card["name"])
	else:
		_resolve_card_effect(card, target)
		discard_pile.append(card_id)
		if str(card.get("type", "")) == "tactic":
			_trigger_first_tactic_equipment()

	_check_result()
	return true


func get_attack_targets(attacker_index: int) -> Array:
	return get_unit_attack_targets("player_front", attacker_index)


func get_unit_attack_targets(zone: String, attacker_index: int) -> Array:
	var attacker_slots: Array = player_front if zone == "player_front" else player_rear
	if attacker_index < 0 or attacker_index >= attacker_slots.size():
		return []
	if result != "" or not pending_choice.is_empty():
		return []
	var attacker = attacker_slots[attacker_index]
	if (
		attacker == null
		or bool(attacker["sleeping"])
		or int(attacker["attacks_remaining"]) <= 0
		or bool(attacker.get("cannot_attack", false))
		or bool(attacker.get("rear_disabled", false))
	):
		return []
	if zone == "player_rear":
		if not attacker["keywords"].has("ranged"):
			return []
		if _count_units(enemy_front) > 0:
			return _occupied_slot_targets(enemy_front, "enemy_front")
		if not bool(attacker.get("rush_locked", false)):
			return ["enemy_defense"]
		return []
	if _count_units(enemy_front) > 0:
		var targets := _occupied_slot_targets(enemy_front, "enemy_front")
		if attacker["keywords"].has("raid"):
			targets.append_array(_occupied_slot_targets(enemy_rear, "enemy_rear"))
		return targets
	var open_targets := _occupied_slot_targets(enemy_rear, "enemy_rear")
	if not bool(attacker.get("rush_locked", false)):
		open_targets.append("enemy_defense")
	return open_targets


func player_attack(attacker_index: int, target: String) -> bool:
	return player_unit_attack("player_front", attacker_index, target)


func player_unit_attack(zone: String, attacker_index: int, target: String) -> bool:
	if not get_unit_attack_targets(zone, attacker_index).has(target):
		return false
	var attacker_slots: Array = player_front if zone == "player_front" else player_rear
	var attacker: Dictionary = attacker_slots[attacker_index]
	attacker["attacks_remaining"] = int(attacker["attacks_remaining"]) - 1
	var huang_zhong_first_ranged_attack: bool = (
		str(attacker.get("effect_id", "")) == "soul_huang_zhong"
		and attacker["keywords"].has("ranged")
		and not huang_zhong_first_shot_used
	)
	if huang_zhong_first_ranged_attack:
		huang_zhong_first_shot_used = true
	var attack_damage := _player_combat_damage(attacker, true)

	if target == "enemy_defense":
		enemy_defense -= attack_damage
		_log("%s直击城防，造成%d点伤害。" % [attacker["name"], attack_damage])
		if attack_damage > 0 and not round_player_direct_situation_used:
			round_player_direct_situation_used = true
			_increment_battle_stat("player_direct_hits")
			_record_round_situation(1, "我方直击城防")
		_check_result()
		return true

	var target_data := _parse_target(target)
	var target_slots: Array = enemy_front if target_data["zone"] == "enemy_front" else enemy_rear
	var defender: Dictionary = target_slots[int(target_data["index"])]
	if (
		str(attacker.get("effect_id", "")) == "soul_xu_chu"
		and target_data["zone"] == "enemy_front"
		and int(defender["health"]) < int(attacker["health"])
	):
		attacker["breach"] = int(attacker.get("breach", 0)) + 2
		_log("许褚压阵猛击，破阵永久+2。")
	var defender_had_guard: bool = defender["keywords"].has("guard")
	var retaliation := 0 if attacker["keywords"].has("ranged") else int(defender["attack"])
	var attacker_effect_id := str(attacker.get("effect_id", ""))
	var executed: bool = (
		_is_guan_yu_execute_effect(attacker_effect_id)
		and target_data["zone"] == "enemy_front"
		and not guan_yu_execute_used
		and int(defender["attack"]) <= int(attacker["attack"])
	)
	if executed:
		guan_yu_execute_used = true
		defender["health"] = 0
		retaliation = 0
		_log("关羽发动威震华夏，斩杀%s。" % defender["name"])
		_record_guan_yu_execute_task(attacker_effect_id)
	else:
		_apply_unit_damage(defender, attack_damage)
		_apply_player_unit_damage(attacker, retaliation, defender)
	var defender_died := int(defender["health"]) <= 0
	if not executed:
		_log(
			"%s远射%s。" % [attacker["name"], defender["name"]]
			if attacker["keywords"].has("ranged")
			else "%s攻击%s，双方交锋。" % [attacker["name"], defender["name"]]
		)
	if (
		defender_died
		and target_data["zone"] == "enemy_front"
		and int(attacker["health"]) > 0
		and int(attacker.get("breach", 0)) > 0
		and not defender_had_guard
	):
		enemy_defense -= int(attacker["breach"])
		_log("%s触发破阵%d。" % [attacker["name"], int(attacker["breach"])])
	if executed:
		_trigger_guan_yu_execute_success(attacker)
	if huang_zhong_first_ranged_attack and defender_died and int(attacker["health"]) > 0:
		enemy_defense -= 3
		_draw_cards(1)
		_log("百步穿杨：黄忠首次远射击杀，敌方城防-3并抽1。")
	_trigger_post_attack_effects(attacker, target_data)
	_collect_dead_units()
	if defender_died and int(attacker["health"]) > 0:
		_record_xiahou_half_kill_task(attacker)
		_trigger_player_pursuit(attacker, zone, attacker_index)
	_check_result()
	return true


func end_player_turn(run_state: RunState) -> bool:
	if result != "" or not pending_choice.is_empty():
		return false
	stored_orders = mini(2, maxi(0, orders))
	_trigger_player_end_turn_effects()
	if stored_orders > 0 and _has_equipment("baggage_seal") and not first_store_cycle_triggered:
		first_store_cycle_triggered = true
		extra_next_draws += 1
		_log("辎重印：首次蓄势，下回合额外抽1。")
	if pending_discard_count > 0:
		pending_end_turn_after_discard = true
		return true
	_finish_player_end_turn(run_state)
	return true


func _finish_player_end_turn(run_state: RunState) -> void:
	_discard_remaining_hand_at_end_turn()
	_enemy_turn(run_state)
	if result == "":
		_start_player_turn()
		planned_enemy_action = _plan_enemy_action(run_state)


func _discard_remaining_hand_at_end_turn() -> void:
	if hand.is_empty():
		return
	var discarded_count := hand.size()
	for card_id_value in hand:
		discard_pile.append(str(card_id_value))
	hand.clear()
	card_cost_modifiers.clear()
	_increment_battle_stat("end_turn_discards", discarded_count)
	_log("回合结束：弃置剩余手牌%d张。" % discarded_count)


func can_retreat() -> bool:
	return (
		result.is_empty()
		and pending_choice.is_empty()
		and not is_boss_battle()
		and _has_equipment("dilu")
		and not bool(run_state_ref.used_equipment_state.get("dilu", false))
	)


func retreat() -> bool:
	if not can_retreat():
		return false
	result = "retreat"
	_track_morale()
	_log("的卢载主突围，本次攻城撤退。")
	return true


func resolve_foresight(keep_on_top: bool) -> bool:
	if pending_choice != "foresight" or foresight_card_id.is_empty():
		return false
	if not keep_on_top and not draw_pile.is_empty():
		var top_card = draw_pile.pop_back()
		draw_pile.push_front(top_card)
		_log("预见：将%s置于牌堆底。" % _get_player_card(foresight_card_id)["name"])
	else:
		_log("预见：保留%s在牌堆顶。" % _get_player_card(foresight_card_id)["name"])
	foresight_card_id = ""
	pending_choice = ""
	if pending_discard_count > 0:
		pending_choice = "discard"
	elif pending_press_after_discard:
		pending_press_after_discard = false
		pending_choice = "press"
	elif foresight_remaining > 0:
		_start_next_foresight()
	return true


func resolve_press_choice(choice: String) -> bool:
	if pending_choice != "press" or not ["order", "draw"].has(choice):
		return false
	if choice == "order":
		orders += 1
		_log("压阵：获得1军令。")
	else:
		_draw_cards(1)
		_log("压阵：抽1。")
	pending_choice = ""
	if pending_discard_count > 0:
		pending_choice = "discard"
	elif foresight_remaining > 0:
		_start_next_foresight()
	return true


func discard_pending_card(hand_index: int) -> bool:
	if pending_choice != "discard" or hand_index < 0 or hand_index >= hand.size():
		return false
	var card_id := str(hand[hand_index])
	hand.remove_at(hand_index)
	discard_pile.append(card_id)
	pending_discard_count -= 1
	_log("弃置%s。" % _get_player_card(card_id)["name"])
	if pending_discard_count <= 0:
		if pending_press_after_discard:
			pending_press_after_discard = false
			pending_choice = "press"
		elif foresight_remaining > 0:
			pending_choice = ""
			_start_next_foresight()
		else:
			pending_choice = ""
	if pending_choice.is_empty() and pending_end_turn_after_discard:
		pending_end_turn_after_discard = false
		_finish_player_end_turn(run_state_ref)
	return true


func use_leader_active(option: String, target_index := -1) -> bool:
	if leader_active_used or result != "" or not pending_choice.is_empty():
		return false
	if leader_id == "cao_cao":
		if option == "momentum":
			leader_active_used = true
			if leader_awakening == "ghost":
				_change_momentum(2)
				run_state_ref.gaze = clampi(run_state_ref.gaze + 2, 0, 100)
				battle_gaze = clampi(battle_gaze + 2, 0, 100)
				_log("吞天黑龙：战势+2，天道注视+2。")
			else:
				_change_momentum(1)
				_draw_cards(1)
				if leader_awakening == "god":
					extra_next_orders += 1
					_log("魏武应龙：战势+1，抽1，蓄势1。")
				else:
					_log("魏武决断：战势+1，抽1。")
			return true
		if option == "draw":
			leader_active_used = true
			_draw_cards(4 if leader_awakening == "ghost" else 3)
			pending_discard_count = 1
			pending_choice = "discard"
			if leader_awakening == "god":
				next_corps_discount = maxi(next_corps_discount, 1)
				_log("魏武应龙：抽3弃1，下一张单位牌费用-1。")
			elif leader_awakening == "ghost":
				player_morale -= 3
				_check_result()
				_log("吞天黑龙：抽4弃1，失去3军心。")
			else:
				_log("魏武决断：抽3，请弃1。")
			return true
	elif leader_id == "liu_bei":
		if option == "support" and target_index >= 0 and target_index < FRONT_SLOTS and player_front[target_index] == null:
			leader_active_used = true
			if leader_awakening == "ghost":
				player_morale -= 3
				_summon_player_token_at(target_index, "血誓民兵", 2, 1, "militia")
				_summon_player_token("血誓民兵", 2, 1, "militia")
				if momentum < 0:
					_draw_cards(1)
				if momentum == -3:
					orders += 1
				_check_result()
				_log("血誓怨麟：失去3军心，召唤血誓民兵。")
				return true
			_summon_player_token_at(
				target_index,
				"仁麟义勇" if leader_awakening == "god" else "义勇",
				2 if leader_awakening == "god" else 1,
				3
			)
			if leader_awakening == "god":
				for unit in player_front:
					if unit != null and str(unit.get("token_kind", "")) == "militia":
						_buff_unit(unit, 0, 1)
			if momentum < 0:
				_draw_cards(1)
			if momentum == -3:
				orders += 1
			_log("昭烈相援：召唤%s。" % ("2/3仁麟义勇" if leader_awakening == "god" else "1/3义勇"))
			return true
	return false


func can_use_guo_jia_active(rear_index: int) -> bool:
	if result != "" or not pending_choice.is_empty():
		return false
	if rear_index < 0 or rear_index >= player_rear.size():
		return false
	var unit = player_rear[rear_index]
	return (
		unit != null
		and str(unit.get("effect_id", "")) == "soul_guo_jia"
		and int(unit.get("guo_jia_active_turn", -1)) != player_turn
	)


func use_guo_jia_active(rear_index: int) -> bool:
	if not can_use_guo_jia_active(rear_index):
		return false
	var unit: Dictionary = player_rear[rear_index]
	unit["guo_jia_active_turn"] = player_turn
	_apply_player_unit_damage(unit, 2)
	_draw_cards(1)
	orders += 1
	guo_jia_spell_damage_reduction = maxi(guo_jia_spell_damage_reduction, 1)
	_log("郭嘉自损2点生命，抽1、获得1军令，并削弱敌方下一次妖术。")
	_collect_dead_units()
	_check_result()
	return true


func can_use_zhuge_ba_zhen(rear_index: int) -> bool:
	if rear_index < 0 or rear_index >= player_rear.size():
		return false
	var unit = player_rear[rear_index]
	return (
		unit != null
		and str(unit.get("effect_id", "")) == "soul_zhuge_liang"
		and not zhuge_ba_zhen_used
		and result == ""
		and pending_choice.is_empty()
	)


func use_zhuge_ba_zhen(rear_index: int) -> bool:
	if not can_use_zhuge_ba_zhen(rear_index):
		return false
	zhuge_ba_zhen_used = true
	var militia_count := 0
	for unit in player_front:
		if unit != null and str(unit.get("token_kind", "")) == "militia":
			unit["health"] = 0
			militia_count += 1
	if militia_count <= 0:
		_log("八阵图发动，但场上没有民兵可化阵。")
		return true
	_collect_dead_units()
	var summoned := 0
	for count_index in range(militia_count):
		if _summon_player_token("八阵兵", 2, 2, "ba_zhen"):
			summoned += 1
	_log("八阵图：%d名民兵化阵，召唤%d名2/2八阵兵。" % [militia_count, summoned])
	_check_result()
	return true


func enemy_intent_text() -> String:
	var attack_count := 0
	for unit in enemy_front:
		if unit != null and not bool(unit["sleeping"]):
			attack_count += 1
	var action_text := str(planned_enemy_action.get("text", "整备"))
	if attack_count > 0:
		return "%d名前军将攻击；随后%s" % [attack_count, action_text]
	return action_text


func enemy_intent_reason_text() -> String:
	return str(planned_enemy_action.get("reason", "按当前场面执行默认行动。"))


func battle_briefing_title() -> String:
	var name := str(encounter.get("name", node.get("title", "敌军")))
	var quality := _quality_name(str(encounter.get("quality", node.get("quality", "common"))))
	var stage := int(run_state_ref.stage if run_state_ref != null else encounter.get("stage", 1))
	if is_boss_battle():
		var core := str(encounter.get("core_mechanic", ""))
		return "Boss · %s · %s%s" % [
			name,
			quality,
			" · %s" % core if not core.is_empty() else "",
		]
	return "普通攻城 · %s · %s · 第%d阶段" % [name, quality, stage]


func battle_briefing_lines() -> Array:
	var lines := []
	var description := str(encounter.get("description", ""))
	if not description.is_empty():
		lines.append("概况：%s" % description)
	var core := str(encounter.get("core_mechanic", ""))
	if not core.is_empty():
		lines.append("核心机制：%s。" % core)
	lines.append("初始部署：%s" % _initial_deployment_text())
	var formation_id := str(encounter.get("formation_id", ""))
	if not formation_id.is_empty():
		var formation := repository.get_item("enemies", formation_id)
		if not formation.is_empty():
			lines.append("阵法：%s - %s" % [
				formation.get("name", "敌方阵法"),
				formation.get("description", ""),
			])
	var spell_id := str(encounter.get("spell_id", ""))
	if not spell_id.is_empty():
		var spell := repository.get_item("enemies", spell_id)
		if not spell.is_empty():
			lines.append("妖术：%s - %s" % [spell.get("name", "妖术"), spell.get("description", "")])
	for threshold_line in _threshold_briefing_lines():
		lines.append(threshold_line)
	return lines


func battle_pressure_lines() -> Array:
	var lines := []
	var threat := int(run_state_ref.threat if run_state_ref != null else 0)
	var gaze := int(run_state_ref.gaze if run_state_ref != null else battle_gaze)
	var threat_parts := []
	if threat >= 25:
		threat_parts.append("本场第一个敌方召唤单位攻击+1")
	if threat >= 75:
		threat_parts.append("战斗开始战势-1")
	lines.append("天下威胁 %d：%s" % [
		threat,
		"；".join(threat_parts) if not threat_parts.is_empty() else "当前无已接入的额外军事压力",
	])
	var gaze_parts := []
	if battle_gaze != gaze:
		gaze_parts.append("封神台折减后，本场按%d结算" % battle_gaze)
	if battle_gaze >= 25:
		gaze_parts.append("本场第一次敌方妖术伤害+1")
	if battle_gaze >= 50:
		gaze_parts.append("本场第一个敌方前军阵亡时召唤1/1疫魂")
	lines.append("天道注视 %d：%s" % [
		gaze,
		"；".join(gaze_parts) if not gaze_parts.is_empty() else "当前无已接入的额外异变压力",
	])
	lines.append(
		"妖术冷却：%s"
		% ("冷却中，下一次敌方行动不能释放普通妖术" if enemy_spell_cooldown > 0 else "可用，若满足条件可能释放")
	)
	return lines


func detailed_enemy_intent_text() -> String:
	var lines := []
	var attack_count := 0
	var attack_total := 0
	for unit in enemy_front:
		if unit == null or bool(unit["sleeping"]) or bool(unit.get("stunned", false)):
			continue
		attack_count += 1
		attack_total += int(unit.get("attack", 0)) + (1 if momentum == -3 else 0)
	if attack_count > 0:
		lines.append("进攻：%d名前军可行动，若无人阻挡，合计约%d点军心伤害。" % [attack_count, attack_total])
	else:
		lines.append("进攻：当前没有可行动的敌方前军。")
	lines.append("行动：%s" % _planned_enemy_action_detail())
	lines.append("原因：%s" % enemy_intent_reason_text())
	lines.append(
		"妖术冷却：%s"
		% ("冷却中" if enemy_spell_cooldown > 0 else "可用")
	)
	if not enemy_formation.is_empty():
		lines.append("阵法：%s - %s" % [
			enemy_formation.get("name", "敌方阵法"),
			enemy_formation.get("description", ""),
		])
	for pressure_line in battle_pressure_lines():
		lines.append(pressure_line)
	return "\n".join(lines)


func _planned_enemy_action_detail() -> String:
	match str(planned_enemy_action.get("action", "wait")):
		"summon", "summon_and_fortify":
			var unit_id := str(planned_enemy_action.get("unit_id", ""))
			var unit := repository.get_item("enemies", unit_id)
			var count := int(planned_enemy_action.get("count", 1))
			var suffix := "；随后全体前军获得破阵1" if str(planned_enemy_action.get("action", "")) == "summon_and_fortify" else ""
			return "召唤%s%s（%d/%d）%s。" % [
				unit.get("name", unit_id),
				"×%d" % count if count > 1 else "",
				int(unit.get("attack", 0)),
				int(unit.get("health", 0)),
				suffix,
			]
		"formation":
			var formation := repository.get_item("enemies", str(planned_enemy_action.get("formation_id", "")))
			return "打出%s：%s" % [formation.get("name", "阵法"), formation.get("description", "")]
		"spell":
			return _spell_detail_text(str(planned_enemy_action.get("spell_id", "")))
		"fortify":
			return "敌方所有前军蓄备破阵1；击杀我方前军时会追加军心伤害。"
		"empower_ghost_king":
			return "强化黄天鬼王，使其获得+2/+2；若鬼王不在场则召唤黄天鬼兵。"
		_:
			return str(planned_enemy_action.get("text", "整备"))


func _spell_detail_text(spell_id: String) -> String:
	var spell := repository.get_item("enemies", spell_id)
	var damage := int(spell.get("damage", 0))
	if battle_gaze >= 25 and not gaze_spell_bonus_used:
		damage += 1
	var mode := str(spell.get("target_mode", "single_front"))
	match mode:
		"all_player_front":
			var actual_damage := damage + (1 if _count_units(enemy_rear) > 0 else 0)
			return "释放%s：对所有我方前军造成%d点伤害。" % [spell.get("name", "妖术"), actual_damage]
		"all_units_plus_highest":
			return "释放%s：对所有我方单位造成%d点伤害，并追加雷击攻击最高单位3点。" % [
				spell.get("name", "妖术"),
				damage,
			]
		"all_units_and_morale":
			return "释放%s：对所有单位造成%d点伤害，并对我方军心造成3点伤害。" % [
				spell.get("name", "妖术"),
				damage,
			]
		_:
			return "释放%s：对一个我方前军造成%d点伤害。" % [spell.get("name", "妖术"), damage]


func _initial_deployment_text() -> String:
	var entries := []
	for entry in encounter.get("initial_units", []):
		var unit_id := str(entry.get("unit_id", ""))
		var unit := repository.get_item("enemies", unit_id)
		if unit.is_empty():
			continue
		var count := int(entry.get("count", 1))
		entries.append("%s%s" % [unit.get("name", unit_id), "×%d" % count if count > 1 else ""])
	if entries.is_empty():
		return "无初始单位，依照回合脚本逐步铺场。"
	return "、".join(entries)


func _threshold_briefing_lines() -> Array:
	var lines := []
	for threshold in encounter.get("thresholds", []):
		var defense_lte := int(threshold.get("defense_lte", 0))
		if defense_lte <= 0:
			continue
		var parts := []
		var unit_id := str(threshold.get("unit_id", ""))
		if not unit_id.is_empty():
			var unit := repository.get_item("enemies", unit_id)
			parts.append("召唤%s%s" % [
				unit.get("name", unit_id),
				"×%d" % int(threshold.get("count", 1)) if int(threshold.get("count", 1)) > 1 else "",
			])
		var spell_id := str(threshold.get("spell_id", ""))
		if not spell_id.is_empty():
			var spell := repository.get_item("enemies", spell_id)
			parts.append("释放%s" % spell.get("name", spell_id))
		var formation_id := str(threshold.get("formation_id", ""))
		if not formation_id.is_empty():
			var formation := repository.get_item("enemies", formation_id)
			parts.append("打出%s" % formation.get("name", formation_id))
		if bool(threshold.get("fortify", false)):
			parts.append("蓄备破阵")
		if threshold.has("set_momentum"):
			parts.append("战势设为%+d" % int(threshold.get("set_momentum", 0)))
		var log_text := str(threshold.get("log", ""))
		if not log_text.is_empty():
			parts.append(log_text)
		if not parts.is_empty():
			lines.append("城防≤%d：%s。" % [defense_lte, "；".join(parts)])
	return lines


func _quality_name(quality: String) -> String:
	return str(QUALITY_NAMES.get(quality, quality))


func momentum_name() -> String:
	match momentum:
		3:
			return "压阵"
		1, 2:
			return "胜势"
		-1, -2:
			return "败势"
		-3:
			return "死局"
		_:
			return "均势"


func _resolve_card_effect(card: Dictionary, target: String) -> void:
	match str(card.get("effect_id", "")):
		"damage_enemy_unit_3":
			var target_data := _parse_target(target)
			var slots: Array = enemy_front if target_data["zone"] == "enemy_front" else enemy_rear
			var unit: Dictionary = slots[int(target_data["index"])]
			var damage := 3 + _tactic_damage_bonus()
			_apply_unit_damage(unit, damage)
			_log("短兵令对%s造成%d点伤害。" % [unit["name"], damage])
			_collect_dead_units()
		"restore_morale_3":
			_restore_morale(3)
			_log("整备恢复3军心。")
		"cao_momentum_foresight":
			_change_momentum(1)
			_begin_foresight()
			_log("魏武令：战势+1，预见1。")
		"cao_draw_discount_corps":
			_draw_cards(1)
			if momentum > 0:
				next_corps_discount = maxi(next_corps_discount, 1)
			_log("观沧海：抽1。")
		"cao_god_momentum_foresight":
			_change_momentum(1)
			_begin_foresight()
			_begin_foresight()
			if momentum == 3:
				_draw_cards(1)
			_log("魏武令·神：战势+1，预见2%s。" % ("，压阵抽1" if momentum == 3 else ""))
		"cao_god_draw_discount_corps":
			_draw_cards(1)
			if momentum > 0:
				next_corps_discount = maxi(next_corps_discount, 2)
			_log("观沧海·神：抽1%s。" % ("，下一张单位牌费用-2" if momentum > 0 else ""))
		"cao_ghost_momentum_gaze":
			_change_momentum(2)
			run_state_ref.gaze = clampi(run_state_ref.gaze + 2, 0, 100)
			battle_gaze = clampi(battle_gaze + 2, 0, 100)
			_log("魏武令·鬼：战势+2，天道注视+2。")
		"cao_ghost_draw_discount_corps":
			_draw_cards(2)
			player_morale -= 2
			if momentum > 0:
				next_corps_discount = maxi(next_corps_discount, 2)
			_log("观沧海·鬼：抽2，失去2军心%s。" % ("，下一张单位牌费用-2" if momentum > 0 else ""))
		"liu_restore_summon_militia":
			_restore_morale(3)
			_summon_player_token("民兵", 1, 1)
			_log("仁德令：恢复3军心并召唤民兵。")
		"liu_buff_draw_on_losing":
			var target_data := _parse_target(target)
			var unit: Dictionary = player_front[int(target_data["index"])]
			unit["max_health"] = int(unit["max_health"]) + 1
			unit["health"] = int(unit["health"]) + 1
			if momentum < 0:
				_draw_cards(1)
			_log("桃园志使%s获得+0/+1。" % unit["name"])
		"liu_god_restore_summon_militia":
			_restore_morale(5)
			_summon_player_token("民兵", 2, 2)
			_log("仁德令·神：恢复5军心并召唤2/2民兵。")
		"liu_god_buff_all_draw_militia":
			var has_militia := false
			for unit in player_front:
				if unit == null:
					continue
				_buff_unit(unit, 0, 1)
				if str(unit.get("token_kind", "")) == "militia":
					has_militia = true
			if has_militia:
				_draw_cards(1)
			_log("桃园志·神：我方前军生命+1%s。" % ("，控制民兵抽1" if has_militia else ""))
		"liu_ghost_summon_blood_militia":
			player_morale -= 2
			_summon_player_token("血誓民兵", 2, 1, "militia")
			_summon_player_token("血誓民兵", 2, 1, "militia")
			_log("仁德令·鬼：失去2军心，召唤血誓民兵。")
		"liu_ghost_buff_death_draw":
			var target_data := _parse_target(target)
			var unit: Dictionary = player_front[int(target_data["index"])]
			_buff_unit(unit, 2, 0)
			unit["ghost_taoyuan_draw_on_death"] = true
			unit["ghost_taoyuan_mark_turn"] = player_turn
			run_state_ref.gaze = clampi(run_state_ref.gaze + 1, 0, 100)
			battle_gaze = clampi(battle_gaze + 1, 0, 100)
			_log("桃园志·鬼使%s攻击+2，天道注视+1。" % unit["name"])
		"damage_front_4_breach_2":
			var target_data := _parse_target(target)
			var unit: Dictionary = enemy_front[int(target_data["index"])]
			var damage := 4 + _tactic_damage_bonus()
			_apply_unit_damage(unit, damage)
			var killed := int(unit["health"]) <= 0
			_log("破阵槌对%s造成%d点伤害。" % [unit["name"], damage])
			_collect_dead_units()
			if killed:
				enemy_defense -= 2
				_log("破阵槌余势冲击城防，造成2点伤害。")
		"damage_all_front_3_gain_order_on_kill":
			var killed_any := false
			var damage := 3 + _tactic_damage_bonus()
			var hit_count := 0
			for unit in enemy_front:
				if unit == null:
					continue
				hit_count += 1
				_apply_unit_damage(unit, damage)
				if int(unit["health"]) <= 0:
					killed_any = true
			_log("焚寨火令对敌方所有前军造成%d点伤害。" % damage)
			_collect_dead_units()
			if hit_count >= 2:
				orders += 1
				_log("焚寨火令焚及多军，获得1军令。")
			if killed_any:
				_draw_cards(1)
				_log("焚寨火令造成阵亡，抽1。")
		"tactic_zhengjun":
			if momentum > 0:
				var drawn := _draw_cards(1)
				if not drawn.is_empty():
					_queue_discard(1)
			_begin_foresight()
			_log("整军：预见1%s。" % ("，抽1后弃1" if momentum > 0 else ""))
		"tactic_fanjian":
			var target_data := _parse_target(target)
			var slots: Array = enemy_front if target_data["zone"] == "enemy_front" else enemy_rear
			var unit: Dictionary = slots[int(target_data["index"])]
			var damage := 3 + _tactic_damage_bonus()
			_apply_unit_damage(unit, damage)
			var killed := int(unit["health"]) <= 0
			_log("反间对%s造成%d点伤害。" % [unit["name"], damage])
			_collect_dead_units()
			if killed:
				_draw_cards(1)
		"tactic_jiling_draw":
			var drawn := _draw_cards(1)
			if not drawn.is_empty():
				var drawn_id := str(drawn[0])
				var drawn_card := _get_player_card(drawn_id)
				var drawn_type := str(drawn_card.get("type", ""))
				if ["corps", "soul"].has(drawn_type):
					card_cost_modifiers[drawn_id] = int(card_cost_modifiers.get(drawn_id, 0)) + 1
				elif drawn_type == "tactic":
					_begin_foresight()
			_log("急令调军：抽1并整备后续行动。")
		"tactic_wuchao":
			var target_data := _parse_target(target)
			var slots: Array = enemy_front if target_data["zone"] == "enemy_front" else enemy_rear
			var unit: Dictionary = slots[int(target_data["index"])]
			var damage := 6 + _tactic_damage_bonus()
			_apply_unit_damage(unit, damage)
			var killed := int(unit["health"]) <= 0
			_log("火烧乌巢重创%s，造成%d点伤害。" % [unit["name"], damage])
			_collect_dead_units()
			if killed:
				_draw_cards(1)
				if momentum > 0:
					extra_next_orders += 1
					_log("火势乘胜，蓄势1。")
		"tactic_xietianzi":
			_change_momentum(1)
			corps_discount_this_turn += 1
			if momentum == 3:
				_draw_cards(1)
			_log("挟天子令：战势+1，本回合单位牌费用-1。")
		"tactic_shensu":
			_change_momentum(1)
			next_corps_free_and_rush = true
			if momentum > 0:
				for unit in player_front:
					if unit == null:
						continue
					unit["breach"] = int(unit.get("breach", 0)) + 1
					unit["temporary_breach"] = int(unit.get("temporary_breach", 0)) + 1
			_log("兵贵神速：下一张单位牌费用为0并获得突击。")
		"tactic_yisheng":
			_restore_morale(2)
			if momentum < 0:
				_summon_player_token("民兵", 1, 1)
			_log("义声：恢复2军心。")
		"tactic_rende":
			_restore_morale(4)
			for unit in player_front:
				if unit != null:
					_buff_unit(unit, 0, 1)
			_log("仁德：恢复4军心，我方前军生命+1。")
		"tactic_juyi":
			_summon_player_token("民兵", 1, 1)
			if momentum < 0:
				_summon_player_token("民兵", 1, 1)
			_log("举义：召集民兵。")
		"tactic_taoyuan_oath":
			var target_data := _parse_target(target)
			var unit: Dictionary = player_front[int(target_data["index"])]
			_buff_unit(unit, 1, 2)
			_summon_player_token("民兵", 1, 1)
			if momentum < 0:
				_draw_cards(1)
			_log("桃园血誓使%s获得+1/+2。" % unit["name"])
		"tactic_xiemin":
			var summoned := 0
			for summon_index in range(2):
				if _summon_player_token("民兵", 1, 1):
					summoned += 1
			for unit in player_front:
				if unit != null and str(unit.get("token_kind", "")) == "militia":
					_buff_unit(unit, 0, 1)
			_restore_morale((2 - summoned) * 3)
			_log("携民渡江：召唤%d名民兵。" % summoned)
		"tactic_hanshi_endure":
			hanshi_militia_death_draw_active = true
			var token_size := 2 if momentum == -3 else 1
			for index in range(player_front.size()):
				if player_front[index] == null:
					_summon_player_token_at(index, "民兵", token_size, token_size)
			_log("汉室不绝：以民兵填满前军。")
		"tactic_break_camp":
			var target_data := _parse_target(target)
			var unit: Dictionary = enemy_front[int(target_data["index"])]
			var damage := 3 + (1 if unit["keywords"].has("guard") else 0) + _tactic_damage_bonus()
			_apply_unit_damage(unit, damage)
			_log("破寨令对%s造成%d点伤害。" % [unit["name"], damage])
			_collect_dead_units()
		"tactic_fire_oil":
			var damage := 1 + _tactic_damage_bonus()
			var hit_count := 0
			for unit in enemy_front:
				if unit != null:
					hit_count += 1
					_apply_unit_damage(unit, damage)
			_log("火油罐对敌方所有前军造成%d点伤害。" % damage)
			_collect_dead_units()
			if hit_count >= 2:
				_draw_cards(1)
				_log("火油漫阵，命中多名敌军，抽1。")
		"tactic_wood_shield":
			for unit in player_front:
				if unit != null:
					unit["shield_once"] = true
			_log("木盾阵：我方前军下一次受伤-1。")
		"tactic_decoys":
			for summon_index in range(2):
				_summon_player_token("疑兵", 1, 1, "decoy", true)
			_log("草木皆兵：召唤疑兵。")


func _resolve_unit_entry_effect(unit: Dictionary, card: Dictionary) -> void:
	match str(card.get("effect_id", "")):
		"unit_qingzhou":
			if momentum > 0:
				unit["max_health"] = int(unit["max_health"]) + 1
				unit["health"] = int(unit["health"]) + 1
				_log("青州兵乘胜列阵，获得+0/+1。")
		"unit_breach_1":
			unit["breach"] = 1
		"unit_weiwu_breach":
			if momentum > 0:
				unit["breach"] = 2
				_log("魏武锐士乘胜获得破阵2。")
		"unit_xudu_guard":
			unit["breach"] = 2
			if momentum > 0:
				unit["keywords"].append("guard")
				_log("许都禁军乘胜获得护卫。")
		"unit_juntun_momentum":
			_change_momentum(1)
			_log("军屯工兵进场整备，战势+1。")
		"unit_hubao_entry_damage":
			if momentum_increased_this_turn:
				var target_index := _lowest_health_unit_index(enemy_front)
				if target_index >= 0:
					var target: Dictionary = enemy_front[target_index]
					_apply_unit_damage(target, 2)
					_log("虎豹骑突袭%s，造成2点伤害。" % target["name"])
					_collect_dead_units()
		"unit_hubao_discount":
			if momentum > 0:
				next_corps_discount = maxi(next_corps_discount, 2 if momentum == 3 else 1)
			_log("虎豹督军调度后续单位。")
		"unit_taoyuan_cycle":
			if momentum < 0:
				_draw_cards(1)
				pending_discard_count += 1
				pending_choice = "discard"
				_log("桃园义勇：抽1，请弃1。")
		"unit_zhuojun_guard":
			if _count_units(player_front) > 1:
				unit["keywords"].append("guard")
				_log("涿郡乡勇因同袍在场获得护卫。")
		"unit_baier_summon":
			if momentum < 0:
				if _summon_player_token("民兵", 1, 1):
					_log("白毦兵召唤1/1民兵。")
		"unit_hanshi_fill":
			if momentum < 0:
				for index in range(player_front.size()):
					if player_front[index] == null:
						_summon_player_token_at(index, "民兵", 1, 1)
				_log("汉室义军以民兵填满空前军位。")
		"soul_xiahou_dun":
			_stun_highest_attack_enemy_front("夏侯惇登场震慑%s。")
			if momentum < 0:
				_apply_player_unit_damage(unit, 1)
				_log("夏侯惇于败势中自伤，激发刚烈。")
				_collect_dead_units()
		"soul_xiahou_dun_god":
			_stun_highest_attack_enemy_front("神夏侯惇登场震慑%s。")
			if momentum < 0:
				_damage_all_units(1)
				_log("神夏侯惇败势登场，神威震荡全场。")
				_collect_dead_units()
		"soul_xiahou_dun_ghost":
			_apply_player_unit_damage(unit, 2)
			var target_index := _highest_attack_unit_index(enemy_front)
			if target_index >= 0:
				_apply_unit_damage(enemy_front[target_index], 4)
				_log("鬼夏侯惇登场浴血，重创%s。" % enemy_front[target_index]["name"])
				_collect_dead_units()
		"soul_guan_yu":
			unit["breach"] = 2
			if momentum < 0:
				_grant_rush(unit)
				_change_momentum(1)
				_log("关羽乘败势突击，战势+1。")
		"soul_guan_yu_god":
			unit["breach"] = 2
			if momentum < 0:
				_grant_rush(unit)
				_change_momentum(1)
				for ally in player_front:
					if ally != null:
						_buff_unit(ally, 1, 1)
				_log("神关羽乘败势突击，战势+1，我方前军+1/+1。")
		"soul_guan_yu_ghost":
			unit["breach"] = 3
			run_state_ref.gaze = clampi(run_state_ref.gaze + 2, 0, 100)
			battle_gaze = clampi(battle_gaze + 2, 0, 100)
			if momentum < 0:
				_grant_rush(unit)
				if momentum == -3:
					unit["extra_attacks"] = maxi(int(unit.get("extra_attacks", 0)), 1)
					unit["attacks_remaining"] = int(unit["attacks_remaining"]) + 1
					_log("鬼关羽死局登场，获得突击与连战，天道注视+2。")
				else:
					_log("鬼关羽乘败势突击，天道注视+2。")
			else:
				_log("鬼关羽怨刃出鞘，天道注视+2。")
		"soul_zhang_fei":
			unit["breach"] = 1
			if momentum < 0:
				unit["attack"] = int(unit["attack"]) + 2
				_log("张飞于败势中攻击+2。")
			_trigger_zhang_fei_bridge(unit)
			for enemy_unit in enemy_front:
				if enemy_unit != null and int(enemy_unit["attack"]) < int(unit["attack"]):
					enemy_unit["stunned"] = true
			if momentum == -3:
				for enemy_unit in enemy_front:
					if enemy_unit == null:
						continue
					enemy_unit["stunned"] = true
			_log("张飞怒喝，震慑弱于自身的敌方前军。")
		"soul_zhao_yun":
			_recall_front_ally_for_zhao_yun(unit)
			_restore_morale(5)
			_log("赵云救回前军同袍，恢复5军心。")
			if _count_units(player_front) == 1:
				_grant_rush(unit)
				_log("赵云独战获得突击。")
		"soul_zhang_liao":
			_zhang_liao_entry_strike()
		"soul_dian_wei":
			_stun_highest_attack_enemy_front("典韦登场震慑%s。")
		"soul_xu_chu":
			unit["breach"] = int(unit.get("breach", 0)) + 2
			_log("许褚登场获得破阵2。")
		"soul_guo_jia":
			foresight_remaining += 2
			if pending_choice.is_empty():
				_start_next_foresight()
			_log("郭嘉登场预见2。")
		"soul_huang_zhong":
			_huang_zhong_entry_shot()
		"soul_zhuge_liang":
			var empty_before := _first_empty_index(player_front) >= 0
			if empty_before:
				for count_index in range(2):
					_summon_player_token("民兵", 1, 1)
				_log("诸葛亮登场召唤民兵。")
			else:
				var buffed := 0
				for ally in player_front:
					if ally != null and str(ally.get("token_kind", "")) == "militia":
						_buff_unit(ally, 1, 1)
						buffed += 1
				_log("诸葛亮登场无空位，使%d名民兵+1/+1。" % buffed)


func _trigger_player_start_turn_effects() -> void:
	for unit in player_rear:
		if unit == null:
			continue
		match str(unit.get("effect_id", "")):
			"unit_xiaoshi_foresight":
				_begin_foresight()
				_log("校事斥候预见1。")
			"unit_renyi_summon":
				if _count_units(player_front) < 2:
					_summon_player_token("民兵", 1, 1)
					_log("仁义门客召集民兵。")


func _trigger_player_end_turn_effects() -> void:
	for unit in player_rear:
		if unit == null:
			continue
		match str(unit.get("effect_id", "")):
			"unit_junfu_store_draw":
				if stored_orders > 0:
					extra_next_draws += 1
					_log("军府参军整备蓄势，下回合额外抽1。")
			"unit_baggage_cycle":
				if stored_orders > 0:
					extra_next_draws += 1
					_log("辎重兵整备蓄势，下回合额外抽1。")
			"unit_medic_heal":
				var target := _lowest_damaged_player_unit()
				if not target.is_empty():
					var heal := 3 if momentum < 0 else 2
					target["health"] = mini(int(target["max_health"]), int(target["health"]) + heal)
					_log("随军医者为%s恢复%d点生命。" % [target["name"], heal])


func _trigger_player_formation_on_enemy_turn() -> void:
	if str(player_formation.get("effect_id", "")) != "formation_bamen":
		return
	var target_index := _highest_attack_unit_index(enemy_front)
	if target_index < 0:
		return
	var target: Dictionary = enemy_front[target_index]
	if momentum == 3:
		target["stunned"] = true
		_log("八门金锁阵震慑%s。" % target["name"])
	else:
		var reduction := mini(2, int(target["attack"]))
		target["attack"] = int(target["attack"]) - reduction
		target["temporary_attack_reduction"] = int(target.get("temporary_attack_reduction", 0)) + reduction
		_log("八门金锁阵使%s本回合攻击力-%d。" % [target["name"], reduction])


func _restore_enemy_temporary_modifiers() -> void:
	for unit in enemy_front:
		if unit == null:
			continue
		var reduction := int(unit.get("temporary_attack_reduction", 0))
		if reduction > 0:
			unit["attack"] = int(unit["attack"]) + reduction
			unit["temporary_attack_reduction"] = 0


func _trigger_post_attack_effects(attacker: Dictionary, target_data: Dictionary) -> void:
	if (
		str(attacker.get("effect_id", "")) != "unit_repeating_crossbow"
		or int(attacker.get("repeating_crossbow_turn", -1)) == player_turn
		or str(target_data.get("zone", "")) != "enemy_front"
	):
		return
	attacker["repeating_crossbow_turn"] = player_turn
	var candidates := []
	for index in range(enemy_front.size()):
		if index != int(target_data["index"]) and enemy_front[index] != null:
			candidates.append(index)
	if candidates.is_empty():
		return
	var splash_index: int = int(candidates[rng.randi_range(0, candidates.size() - 1)])
	var splash_target: Dictionary = enemy_front[splash_index]
	_apply_unit_damage(splash_target, 2)
	_log("连弩车追射%s，造成2点伤害。" % splash_target["name"])


func _is_guan_yu_execute_effect(effect_id: String) -> bool:
	return ["soul_guan_yu", "soul_guan_yu_god", "soul_guan_yu_ghost"].has(effect_id)


func _trigger_guan_yu_execute_success(attacker: Dictionary) -> void:
	var was_deadlock := momentum == -3
	_change_momentum(1)
	match str(attacker.get("effect_id", "")):
		"soul_guan_yu":
			_log("威震华夏斩将成功，战势+1。")
		"soul_guan_yu_god":
			for unit in player_front:
				if unit != null:
					_buff_unit(unit, 1, 1)
			_log("武圣青龙斩杀成功：战势+1，我方前军+1/+1。")
		"soul_guan_yu_ghost":
				if was_deadlock:
					attacker["attacks_remaining"] = int(attacker["attacks_remaining"]) + 1
					run_state_ref.gaze = clampi(run_state_ref.gaze + 4, 0, 100)
					battle_gaze = clampi(battle_gaze + 4, 0, 100)
					_log("怨刃青龙于死局斩杀，获得再攻击，天道注视+4。")


func _record_guan_yu_execute_task(effect_id: String) -> void:
	if effect_id != "soul_guan_yu":
		return
	var god_status := run_state_ref.record_guan_yu_execute()
	if not god_status.is_empty():
		_log("觉醒任务·义绝千军：%s。" % str(god_status.get("progress_text", "")))
	if momentum == -3:
		guan_yu_deadlock_execute_this_battle = true
		_log("觉醒任务·败走麦城：已达成死局斩杀，本场获胜后解锁。")


func _trigger_player_pursuit(attacker: Dictionary, zone: String, attacker_index: int) -> void:
	match str(attacker.get("effect_id", "")):
		"soul_zhang_liao":
			orders += 1
			_begin_foresight()
			_log("张辽追击：获得1军令并预见1。")
			if not zhang_liao_first_kill_used:
				zhang_liao_first_kill_used = true
				_damage_enemy_units(2)
				enemy_defense -= 2
				_collect_dead_units()
				_log("威震逍遥津：敌方所有单位受到2点伤害，城防-2。")
		"soul_xu_chu":
			if int(attacker.get("extra_attacks", 0)) == 0:
				attacker["extra_attacks"] = 1
				attacker["attacks_remaining"] = int(attacker["attacks_remaining"]) + 1
				_log("许褚追击获得连战。")
			if not xu_chu_first_pursuit_used:
				xu_chu_first_pursuit_used = true
				enemy_defense -= 2
				_log("许褚首次追击，敌方城防-2。")
		"soul_guan_yu":
			for unit in player_front:
				if unit != null:
					_buff_unit(unit, 1, 0)
			_log("关羽追击：所有我方前军攻击+1。")
		"soul_guan_yu_god":
			for unit in player_front:
				if unit != null:
					_buff_unit(unit, 1, 0)
			if momentum < 0:
				_draw_cards(1)
			_log("神关羽追击：所有我方前军攻击+1%s。" % ("，败势抽1" if momentum < 0 else ""))
		"soul_guan_yu_ghost":
			run_state_ref.gaze = clampi(run_state_ref.gaze + 2, 0, 100)
			battle_gaze = clampi(battle_gaze + 2, 0, 100)
			player_morale -= 2
			_track_morale()
			enemy_defense -= 2
			_log("鬼关羽追击：天道注视+2，敌我军心俱损。")
		"soul_zhao_yun":
			if not zhao_yun_return_used:
				zhao_yun_return_used = true
				var slots: Array = player_front if zone == "player_front" else player_rear
				if attacker_index >= 0 and attacker_index < slots.size() and slots[attacker_index] == attacker:
					slots[attacker_index] = null
				var card_id := str(attacker.get("card_id", ""))
				if hand.size() < HAND_LIMIT:
					hand.append(card_id)
					card_cost_modifiers[card_id] = maxi(2, int(card_cost_modifiers.get(card_id, 0)))
				else:
					discard_pile.append(card_id)
				_log("赵云七进七出，返回手牌；本场再次打出费用-2并获得+2/+2。")
		"unit_scout_pursuit":
			_begin_foresight()
			_log("游骑斥候追击，预见1。")


func _enemy_turn(run_state: RunState) -> void:
	enemy_turn += 1
	_reset_guard_usage()
	_prepare_enemy_units()
	_trigger_player_formation_on_enemy_turn()
	_trigger_enemy_formation()
	_enemy_units_attack()
	_enemy_rear_units_attack()
	_check_result()
	if result != "":
		return
	_execute_enemy_action(planned_enemy_action, run_state)
	_trigger_enemy_rear_end_effects()
	_apply_delay_pressure(run_state.stage)
	_restore_enemy_temporary_modifiers()
	_check_result()


func _start_player_turn() -> void:
	player_turn += 1
	momentum_increased_this_turn = false
	_reset_momentum_damage_triggers()
	corps_discount_this_turn = 0
	hanshi_militia_death_draw_active = false
	tao_yuan_formation_used_this_turn = false
	militia_buff_used_this_turn = false
	leader_militia_buff_used_this_turn = false
	_reset_guard_usage()
	for unit in player_front:
		if unit == null:
			continue
		var temporary_breach := int(unit.get("temporary_breach", 0))
		if temporary_breach > 0:
			unit["breach"] = maxi(0, int(unit.get("breach", 0)) - temporary_breach)
			unit["temporary_breach"] = 0
		unit["age"] = int(unit.get("age", 0)) + 1
		unit["rush_locked"] = false
		unit["sleeping"] = false
		unit["attacks_remaining"] = 1 + int(unit.get("extra_attacks", 0))
		unit["shield_once"] = false
	for unit in player_rear:
		if unit == null:
			continue
		unit["age"] = int(unit.get("age", 0)) + 1
		unit["rush_locked"] = false
		unit["sleeping"] = false
		unit["attacks_remaining"] = 1 + int(unit.get("extra_attacks", 0))
		unit["shield_once"] = false

	orders = BASE_ORDERS + stored_orders + extra_next_orders
	stored_orders = 0
	extra_next_orders = 0
	_resolve_round_situation()
	_record_momentum_turn_state()
	_draw_cards(TURN_DRAW_COUNT)
	if extra_next_draws > 0:
		var bonus_draws := extra_next_draws
		extra_next_draws = 0
		_draw_cards(bonus_draws)
		_log("蓄势整备：额外抽%d。" % bonus_draws)
	_trigger_player_start_turn_effects()
	if leader_id == "cao_cao" and momentum == 3:
		_draw_cards(1)
		if leader_awakening == "god":
			next_corps_discount = maxi(next_corps_discount, 1)
			_log("魏武应龙：压阵期间本回合第一张单位牌费用-1。")
		elif leader_awakening == "ghost":
			for unit in player_front:
				if unit == null:
					continue
				unit["breach"] = int(unit.get("breach", 0)) + 1
				unit["temporary_breach"] = int(unit.get("temporary_breach", 0)) + 1
			_log("吞天黑龙：压阵期间我方前军本回合获得破阵1。")
	if momentum == 3:
		if not pending_choice.is_empty():
			pending_press_after_discard = true
		else:
			pending_choice = "press"
	_log("第%d回合开始，获得%d军令。" % [player_turn, orders])


func _encounter_for_quality(quality: String) -> Dictionary:
	var encounter_id := "%s_siege" % quality
	if quality == "common":
		encounter_id = "common_siege"
	var data := repository.get_item("enemies", encounter_id)
	return data if not data.is_empty() else repository.get_item("enemies", "common_siege")


func _setup_initial_enemy_units(run_state: RunState) -> void:
	for entry in encounter.get("initial_units", []):
		var unit_id := str(entry.get("unit_id", ""))
		for count_index in range(int(entry.get("count", 1))):
			var template := repository.get_item("enemies", unit_id)
			if template.is_empty():
				continue
			var zone := str(template.get("position", "front"))
			var slots: Array = enemy_rear if zone == "rear" else enemy_front
			var index := _first_empty_index(slots)
			if index < 0:
				continue
			var unit := _make_enemy_unit(unit_id, template, run_state, false)
			slots[index] = unit
			_resolve_enemy_unit_entry_effect(unit)
			_trigger_enemy_summon_followups(unit)
			_log("敌方初始部署%s。" % unit["name"])


func _plan_enemy_action(run_state: RunState) -> Dictionary:
	var next_turn := enemy_turn + 1
	for action in encounter.get("fixed_actions", []):
		if int(action.get("turn", 0)) != next_turn:
			continue
		if guo_jia_spell_blocked_once:
			guo_jia_spell_blocked_once = false
			if str(action.get("action", "")) == "spell":
				return _fallback_summon_plan("郭嘉遗计封锁妖术，敌方改为补兵。")
		if (
			str(action.get("action", "")) == "spell"
			and not _can_cast_spell(str(action.get("spell_id", encounter.get("spell_id", ""))))
		):
			return _fallback_summon_plan("第%d敌方回合固定妖术无法释放，改为补兵。" % next_turn)
		return _describe_enemy_action(action, "第%d敌方回合固定脚本。" % next_turn)

	var quality := str(encounter.get("quality", "common"))
	var front_count := _count_units(enemy_front)
	var spell_id := str(encounter.get("spell_id", "talisman_fire"))
	if quality == "epic" and _count_units(enemy_rear) == 0:
		return _summon_plan("charm_water_priest", 1, "史诗攻城缺少后援，优先补出符水道士。")
	if guo_jia_spell_blocked_once:
		guo_jia_spell_blocked_once = false
		return _fallback_summon_plan("郭嘉遗计封锁妖术，敌方改为补兵。")
	if _should_cast_enemy_spell(spell_id, front_count):
		return _spell_plan(spell_id, _spell_plan_reason(spell_id, front_count, quality))
	if quality == "destiny" and front_count == 2:
		return {
			"action": "empower_ghost_king",
			"text": "强化黄天鬼王",
			"reason": "天命攻城双前军后，优先强化黄天鬼王压迫场面。",
		}
	if front_count < 2:
		if ["epic", "legendary", "destiny"].has(quality):
			return _swarm_summon_plan(quality, 2, "高品质攻城前军少于2，优先补出小怪群。")
		var unit_id := str(encounter.get("base_unit_id", "huangjin_follower"))
		var count := 2 if quality == "common" else 1
		return _summon_plan(unit_id, count, "敌方前军少于2，优先补兵。")
	if front_count == 2:
		if ["epic", "legendary", "destiny"].has(quality):
			return _swarm_summon_plan(quality, 1, "高品质攻城前军等于2，补小怪填满战线。")
		return _summon_plan(
			str(encounter.get("followup_front_unit_id", encounter.get("base_unit_id", "bamboo_spear"))),
			1,
			"敌方前军等于2，继续补出进阶前军。"
		)
	return _fortify_plan("为全体前军蓄备破阵1", "敌方前军已满，转为蓄备破阵。")


func _describe_enemy_action(action: Dictionary, reason := "") -> Dictionary:
	match str(action.get("action", "")):
		"summon":
			return _summon_plan(str(action["unit_id"]), int(action.get("count", 1)), reason)
		"summon_group":
			return _summon_group_plan(action.get("units", []), reason)
		"formation":
			var formation := repository.get_item("enemies", str(action["formation_id"]))
			return {
				"action": "formation",
				"formation_id": str(action["formation_id"]),
				"text": "打出%s" % formation.get("name", "阵法"),
				"reason": reason,
			}
		"spell":
			return _spell_plan(str(action["spell_id"]), reason)
		"fortify":
			return _fortify_plan(str(action.get("text", "蓄备破阵")), reason)
		"summon_and_fortify":
			var plan := _summon_plan(str(action["unit_id"]), int(action.get("count", 1)), reason)
			plan["action"] = "summon_and_fortify"
			plan["text"] = "%s，并蓄备破阵" % plan["text"]
			return plan
	return {"action": "wait", "text": "整备", "reason": reason}


func _summon_plan(unit_id: String, count: int, reason := "") -> Dictionary:
	var unit := repository.get_item("enemies", unit_id)
	return {
		"action": "summon",
		"unit_id": unit_id,
		"count": count,
		"text": "召唤%s%s" % [unit.get("name", unit_id), "×%d" % count if count > 1 else ""],
		"reason": reason,
	}


func _swarm_summon_plan(quality: String, max_count: int, reason := "") -> Dictionary:
	match quality:
		"epic":
			return _summon_group_plan([{"unit_id": "bamboo_spear", "count": max_count}], reason)
		"legendary":
			var units := [{"unit_id": "plague_soul", "count": 1}]
			if max_count > 1:
				units.append({"unit_id": "bamboo_spear", "count": max_count - 1})
			return _summon_group_plan(units, reason)
		"destiny":
			return _summon_group_plan([{"unit_id": "plague_turban", "count": max_count}], reason)
	return _summon_plan(str(encounter.get("base_unit_id", "huangjin_follower")), max_count, reason)


func _summon_group_plan(units: Array, reason := "") -> Dictionary:
	var names := []
	for entry_value in units:
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		var unit_id := str(entry.get("unit_id", ""))
		var count := int(entry.get("count", 1))
		var unit := repository.get_item("enemies", unit_id)
		names.append("%s%s" % [unit.get("name", unit_id), "×%d" % count if count > 1 else ""])
	return {
		"action": "summon_group",
		"units": units.duplicate(true),
		"text": "召唤%s" % "、".join(names),
		"reason": reason,
	}


func _spell_plan(spell_id: String, reason := "") -> Dictionary:
	var spell := repository.get_item("enemies", spell_id)
	return {
		"action": "spell",
		"spell_id": spell_id,
		"text": "释放%s" % spell.get("name", spell_id),
		"reason": reason,
	}


func _fortify_plan(text := "为全体前军蓄备破阵1", reason := "") -> Dictionary:
	return {
		"action": "fortify",
		"text": text,
		"reason": reason,
	}


func _fallback_summon_plan(reason := "无法释放妖术，改为补兵。") -> Dictionary:
	return _summon_plan(str(encounter.get("base_unit_id", "huangjin_follower")), 1, reason)


func _spell_plan_reason(spell_id: String, front_count: int, quality: String) -> String:
	if ["epic", "legendary", "destiny"].has(quality):
		return "%s攻城妖术可用，优先施压。" % _quality_name(quality)
	if front_count == 2:
		return "敌方前军等于2，按规则有概率释放妖术。"
	if _spell_can_kill_front(spell_id):
		return "妖术可击杀或压制我方前军。"
	return "妖术可用，执行默认施压。"


func _can_cast_spell(spell_id: String) -> bool:
	if guo_jia_spell_blocked_once:
		return false
	if enemy_spell_cooldown > 0:
		return false
	if spell_id.is_empty():
		return false
	var spell := repository.get_item("enemies", spell_id)
	if spell.is_empty():
		return false
	var mode := str(spell.get("target_mode", "single_front"))
	if mode == "all_units_and_morale":
		return true
	return _count_units(player_front) > 0


func _should_cast_enemy_spell(spell_id: String, front_count: int) -> bool:
	if not _can_cast_spell(spell_id):
		return false
	var quality := str(encounter.get("quality", "common"))
	if ["epic", "legendary", "destiny"].has(quality):
		return true
	if front_count == 2:
		return rng.randf() < 0.5
	return _spell_can_kill_front(spell_id)


func _spell_can_kill_front(spell_id: String) -> bool:
	var spell := repository.get_item("enemies", spell_id)
	var damage := int(spell.get("damage", 0))
	for unit in player_front:
		if unit != null and _preview_unit_damage(unit, damage) >= int(unit["health"]):
			return true
	return false


func _fortify_enemy_front() -> void:
	for unit in enemy_front:
		if unit != null:
			unit["breach"] = maxi(1, int(unit.get("breach", 0)))
	_log("敌军前军蓄备破阵1。")


func _empower_enemy_unit(unit_id: String, attack_bonus: int, health_bonus: int) -> bool:
	for unit in enemy_front:
		if unit != null and str(unit.get("id", "")) == unit_id:
			_buff_enemy_unit(unit, attack_bonus, health_bonus)
			_log("%s获得+%d/+%d。" % [unit["name"], attack_bonus, health_bonus])
			return true
	return false


func _execute_enemy_action(action: Dictionary, run_state: RunState) -> void:
	var action_type := str(action.get("action", "wait"))
	if action_type == "spell" and guo_jia_spell_blocked_once:
		guo_jia_spell_blocked_once = false
		action_type = "summon"
		action = _fallback_summon_plan("郭嘉遗计封锁妖术，敌方改为补兵。")
	last_enemy_action_was_spell = action_type == "spell"
	if enemy_spell_cooldown > 0 and action_type != "spell":
		enemy_spell_cooldown = maxi(0, enemy_spell_cooldown - 1)
	match action_type:
		"summon":
			for count_index in range(int(action.get("count", 1))):
				_summon_enemy_unit(str(action["unit_id"]), run_state)
		"summon_group":
			_execute_enemy_summon_group(action.get("units", []), run_state)
		"summon_and_fortify":
			for count_index in range(int(action.get("count", 1))):
				_summon_enemy_unit(str(action["unit_id"]), run_state)
			_fortify_enemy_front()
		"formation":
			var formation_id := str(action["formation_id"])
			if blocked_enemy_formations.has(formation_id):
				_log("破黄天令余威仍在，%s无法再成阵。" % repository.get_item("enemies", formation_id).get("name", "敌方阵法"))
				return
			if _has_policy("break_yellow_heaven") and not break_yellow_heaven_used:
				break_yellow_heaven_used = true
				blocked_enemy_formations.append(formation_id)
				extra_next_orders += 1
				_record_round_situation(1, "摧毁敌方阵法")
				_log("破黄天令摧毁%s，下回合获得1军令。" % repository.get_item("enemies", formation_id).get("name", "敌方阵法"))
				return
			enemy_formation = repository.get_item("enemies", formation_id).duplicate(true)
			_increment_battle_stat("enemy_formations")
			_log("敌方打出%s。" % enemy_formation.get("name", "阵法"))
		"spell":
			if _can_cast_spell(str(action["spell_id"])):
				_cast_enemy_spell(str(action["spell_id"]), run_state)
				enemy_spell_cooldown = 1
			else:
				_summon_enemy_unit(str(encounter.get("base_unit_id", "huangjin_follower")), run_state)
		"fortify":
			_fortify_enemy_front()
		"empower_ghost_king":
			if not _empower_enemy_unit("ghost_king", 2, 2):
				_summon_enemy_unit("ghost_soldier", run_state)


func _execute_enemy_summon_group(units: Array, run_state: RunState) -> void:
	for entry_value in units:
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		for count_index in range(int(entry.get("count", 1))):
			_summon_enemy_unit(str(entry.get("unit_id", "")), run_state)


func _prepare_enemy_units() -> void:
	for slots in [enemy_front, enemy_rear]:
		for unit in slots:
			if unit == null:
				continue
			if bool(unit.get("stunned", false)):
				unit["stunned"] = false
				unit["sleeping"] = true
				unit["attacks_remaining"] = 0
				continue
			unit["sleeping"] = false
			unit["attacks_remaining"] = 1
			unit["age"] = int(unit.get("age", 0)) + 1


func _trigger_enemy_formation() -> void:
	match str(enemy_formation.get("id", "")):
		"huangtian_war_drum":
			var buffed := 0
			for unit in enemy_front:
				if unit == null or int(unit.get("age", 0)) < 1:
					continue
				unit["attack"] = int(unit["attack"]) + 1
				buffed += 1
			if buffed > 0:
				_log("黄天战鼓令%d名前军攻击力+1。" % buffed)
		"taiping_altar":
			if _count_units(enemy_rear) > 0:
				var index := _random_occupied_index(enemy_front)
				if index >= 0:
					_buff_enemy_unit(enemy_front[index], 1, 1)
					_log("太平妖坛使%s获得+1/+1。" % enemy_front[index]["name"])
			else:
				_summon_enemy_unit("huangjin_follower", run_state_ref)
		"huangtian_banner":
			for unit in enemy_front:
				if unit == null:
					continue
				unit["attack"] = int(unit["attack"]) + 1
				if momentum < 0:
					unit["breach"] = maxi(1, int(unit.get("breach", 0)))
			_log("黄天大纛压阵，敌方前军攻击力+1。")
		"huangtian_rift":
			for unit in enemy_front:
				if unit != null:
					unit["attack"] = int(unit["attack"]) + 1
			if _count_units(enemy_front) > 0:
				_log("黄天裂隙鼓动鬼军，敌方前军攻击力+1。")


func _enemy_units_attack() -> void:
	for enemy_index in range(enemy_front.size()):
		var attacker = enemy_front[enemy_index]
		if attacker == null or bool(attacker["sleeping"]) or bool(attacker.get("stunned", false)):
			continue
		var target_index := _choose_enemy_attack_target(int(attacker["attack"]))
		if target_index < 0:
			var damage := int(attacker["attack"]) + (1 if momentum == -3 else 0)
			player_morale -= damage
			_track_morale()
			_log("%s直击我方军心，造成%d点伤害。" % [attacker["name"], damage])
			if damage > 0 and not round_enemy_direct_situation_used:
				round_enemy_direct_situation_used = true
				_increment_battle_stat("enemy_direct_hits")
				_record_round_situation(-1, "敌方直击军心")
			_check_result()
			if result != "":
				return
			continue

		var defender: Dictionary = player_front[target_index]
		var target_had_guard: bool = defender["keywords"].has("guard")
		var enemy_damage := int(attacker["attack"])
		var retaliation := _player_combat_damage(defender, false)
		_apply_player_unit_damage(defender, enemy_damage, attacker)
		_apply_unit_damage(attacker, retaliation)
		var defender_died := int(defender["health"]) <= 0
		_log("%s攻击%s，双方交锋。" % [attacker["name"], defender["name"]])
		if defender_died and int(attacker["health"]) > 0 and int(attacker.get("breach", 0)) > 0 and not target_had_guard:
			player_morale -= int(attacker["breach"])
			_track_morale()
			_log("%s触发破阵%d。" % [attacker["name"], int(attacker["breach"])])
		attacker["breach"] = 0
		_collect_dead_units()
		_check_result()
		if result != "":
			return


func _enemy_rear_units_attack() -> void:
	for enemy_index in range(enemy_rear.size()):
		var attacker = enemy_rear[enemy_index]
		if (
			attacker == null
			or bool(attacker.get("sleeping", false))
			or bool(attacker.get("stunned", false))
			or int(attacker.get("attacks_remaining", 0)) <= 0
			or not attacker.get("keywords", []).has("ranged")
		):
			continue
		var target_index := _choose_enemy_attack_target(int(attacker["attack"]))
		if target_index < 0:
			continue
		var defender: Dictionary = player_front[target_index]
		attacker["attacks_remaining"] = int(attacker["attacks_remaining"]) - 1
		_apply_player_unit_damage(defender, int(attacker["attack"]), attacker)
		_log("%s远射%s。" % [attacker["name"], defender["name"]])
		_collect_dead_units()
		_check_result()
		if result != "":
			return


func _choose_enemy_attack_target(attack_value: int) -> int:
	for index in range(player_front.size()):
		var forced_unit = player_front[index]
		if forced_unit != null and str(forced_unit.get("effect_id", "")) == "soul_dian_wei":
			return index
	var killable := []
	for index in range(player_front.size()):
		var unit = player_front[index]
		if unit == null:
			continue
		if _preview_unit_damage(unit, attack_value) >= int(unit["health"]):
			killable.append(index)
	if not killable.is_empty():
		var best_index: int = killable[0]
		for index in killable:
			if int(player_front[index]["health"]) < int(player_front[best_index]["health"]):
				best_index = index
		return best_index

	var highest_attack_index := -1
	for index in range(player_front.size()):
		var unit = player_front[index]
		if unit == null:
			continue
		if highest_attack_index < 0 or int(unit["attack"]) > int(player_front[highest_attack_index]["attack"]):
			highest_attack_index = index
	return highest_attack_index


func _cast_enemy_spell(spell_id: String, run_state: RunState) -> void:
	var spell := repository.get_item("enemies", spell_id)
	_increment_battle_stat("enemy_spells")
	var damage := int(spell.get("damage", 0))
	if battle_gaze >= 25 and not gaze_spell_bonus_used:
		damage += 1
		gaze_spell_bonus_used = true
	if guo_jia_spell_damage_reduction > 0:
		damage = maxi(0, damage - guo_jia_spell_damage_reduction)
		_log("郭嘉遗策使本次妖术伤害-%d。" % guo_jia_spell_damage_reduction)
		guo_jia_spell_damage_reduction = 0
	var killed_any := false
	match str(spell.get("target_mode", "single_front")):
		"all_player_front":
			var actual_damage := damage + (1 if _count_units(enemy_rear) > 0 else 0)
			killed_any = _damage_player_front(actual_damage)
			_log("%s对我方所有前军造成%d点伤害。" % [spell["name"], actual_damage])
		"all_units_plus_highest":
			killed_any = _damage_player_units(damage)
			var target := _highest_attack_player_unit()
			if not target.is_empty():
				_apply_player_unit_damage(target, 3)
				killed_any = killed_any or int(target["health"]) <= 0
				_log("%s追加雷击%s。" % [spell["name"], target["name"]])
		"all_units_and_morale":
			killed_any = _damage_player_units(damage)
			_damage_enemy_units(damage)
			player_morale -= 3
			_track_morale()
			temporary_gaze += 1
			_log("%s撕裂战场，并对我方军心造成3点伤害。" % spell["name"])
		_:
			var target_index := _choose_spell_target(damage)
			if target_index < 0:
				return
			var target: Dictionary = player_front[target_index]
			_apply_player_unit_damage(target, damage)
			killed_any = int(target["health"]) <= 0
			_log("%s对%s造成%d点伤害。" % [spell["name"], target["name"], damage])
	_trigger_enemy_spell_followups(killed_any)
	_collect_dead_units()


func _choose_spell_target(damage: int) -> int:
	var killable := []
	for index in range(player_front.size()):
		var unit = player_front[index]
		if unit != null and _preview_unit_damage(unit, damage) >= int(unit["health"]):
			killable.append(index)
	if not killable.is_empty():
		return int(killable[0])
	return _choose_enemy_attack_target(0)


func _summon_enemy_unit(unit_id: String, run_state: RunState) -> bool:
	var template := repository.get_item("enemies", unit_id)
	var zone := str(template.get("position", "front"))
	var slots: Array = enemy_rear if zone == "rear" else enemy_front
	var index := _first_empty_index(slots)
	if index < 0:
		if zone == "front":
			_fortify_enemy_front()
		return false
	var unit := _make_enemy_unit(unit_id, template, run_state, true)
	slots[index] = unit
	_resolve_enemy_unit_entry_effect(unit)
	_trigger_enemy_summon_followups(unit)
	_increment_battle_stat("enemy_summons")
	_log("敌方召唤%s。" % template["name"])
	return true


func _make_enemy_unit(
	unit_id: String,
	template: Dictionary,
	run_state: RunState,
	sleeping: bool
) -> Dictionary:
	var attack := int(template["attack"])
	var health := int(template["health"])
	var position := str(template.get("position", "front"))
	if run_state.stage == 2:
		attack += 0 if position == "rear" else 1
		health += 1
	elif run_state.stage >= 3:
		attack += 1 if position == "rear" else 2
		health += 2
	if run_state.threat >= 25 and not threat_first_summon_triggered:
		attack += 1
		threat_first_summon_triggered = true
	return {
		"id": unit_id,
		"card_id": "",
		"name": template["name"],
		"attack": attack,
		"health": health,
		"max_health": health,
		"keywords": template.get("keywords", []).duplicate(true),
		"sleeping": sleeping,
		"attacks_remaining": 0,
		"guard_used": false,
		"age": 0 if sleeping else 1,
		"breach": int(template.get("breach", 0)),
		"stunned": false,
	}


func _resolve_enemy_unit_entry_effect(unit: Dictionary) -> void:
	match str(unit.get("id", "")):
		"huangjin_captain":
			for ally in enemy_front:
				if ally != null and ally != unit:
					ally["attack"] = int(ally["attack"]) + 1
			_log("黄巾伍长鼓动其他前军攻击力+1。")


func _trigger_enemy_summon_followups(unit: Dictionary) -> void:
	var template := repository.get_item("enemies", str(unit.get("id", "")))
	if str(template.get("position", "front")) != "front":
		return
	if str(unit.get("id", "")).begins_with("huangjin") or str(unit.get("id", "")) in [
		"bamboo_spear",
		"mutated_brute",
		"ghost_soldier",
		"plague_turban",
	]:
		for rear_unit in enemy_rear:
			if rear_unit != null and str(rear_unit.get("id", "")) == "huangjin_commander":
				_buff_enemy_unit(rear_unit, 1, 1)
				_log("黄巾渠帅因召唤前军获得+1/+1。")


func _trigger_enemy_spell_followups(killed_any: bool) -> void:
	for rear_unit in enemy_rear:
		if rear_unit == null:
			continue
		match str(rear_unit.get("id", "")):
			"taiping_sorcerer":
				var target := _lowest_health_player_front()
				if not target.is_empty():
					_apply_player_unit_damage(target, 1)
					_log("太平术士追加符咒，%s受到1点伤害。" % target["name"])
			"ghost_priest":
				var priest_killed := _damage_player_front(1)
				_log("黄天鬼祭令我方所有前军受到1点伤害。")
				if killed_any or priest_killed:
					_summon_enemy_unit("plague_soul", run_state_ref)


func _trigger_enemy_rear_end_effects() -> void:
	for rear_unit in enemy_rear:
		if rear_unit == null:
			continue
		match str(rear_unit.get("id", "")):
			"charm_water_priest":
				enemy_defense = mini(enemy_max_defense, enemy_defense + 2)
				_log("符水道士使敌方城防恢复2。")


func _buff_enemy_unit(unit: Dictionary, attack_bonus: int, health_bonus: int) -> void:
	unit["attack"] = int(unit["attack"]) + attack_bonus
	unit["max_health"] = int(unit["max_health"]) + health_bonus
	unit["health"] = int(unit["health"]) + health_bonus


func _random_occupied_index(slots: Array) -> int:
	var candidates := []
	for index in range(slots.size()):
		if slots[index] != null:
			candidates.append(index)
	if candidates.is_empty():
		return -1
	return int(candidates[rng.randi_range(0, candidates.size() - 1)])


func _damage_player_front(amount: int) -> bool:
	var killed_any := false
	for unit in player_front:
		if unit == null:
			continue
		_apply_player_unit_damage(unit, amount)
		killed_any = killed_any or int(unit["health"]) <= 0
	return killed_any


func _damage_player_units(amount: int) -> bool:
	var killed_any := false
	for slots in [player_front, player_rear]:
		for unit in slots:
			if unit == null:
				continue
			_apply_player_unit_damage(unit, amount)
			killed_any = killed_any or int(unit["health"]) <= 0
	return killed_any


func _damage_enemy_units(amount: int) -> bool:
	var killed_any := false
	for slots in [enemy_front, enemy_rear]:
		for unit in slots:
			if unit == null:
				continue
			_apply_unit_damage(unit, amount)
			killed_any = killed_any or int(unit["health"]) <= 0
	return killed_any


func _highest_attack_player_unit() -> Dictionary:
	var best: Dictionary = {}
	for slots in [player_front, player_rear]:
		for unit in slots:
			if unit == null:
				continue
			if best.is_empty() or int(unit["attack"]) > int(best["attack"]):
				best = unit
	return best


func _apply_delay_pressure(stage: int) -> void:
	var start_turn := 7 if stage == 1 else (6 if stage == 2 else 5)
	if enemy_turn < start_turn or (enemy_turn - start_turn) % 2 != 0:
		return
	for unit in enemy_front:
		if unit != null:
			unit["attack"] = int(unit["attack"]) + 1
	_log("战事拖延，敌方前军攻击力+1。")


func _collect_dead_units() -> void:
	var player_dead := 0
	var enemy_dead := 0
	var enemy_front_dead := 0
	var first_player_dead_slot := -1
	var dead_player_units := []
	var dead_enemy_units := []

	for index in range(player_front.size()):
		var unit = player_front[index]
		if unit == null or int(unit["health"]) > 0:
			continue
		if first_player_dead_slot < 0:
			first_player_dead_slot = index
		_move_dead_player_card(unit)
		dead_player_units.append(unit)
		player_front[index] = null
		player_dead += 1

	for index in range(player_rear.size()):
		var unit = player_rear[index]
		if unit == null or int(unit["health"]) > 0:
			continue
		_move_dead_player_card(unit)
		dead_player_units.append(unit)
		player_rear[index] = null
		player_dead += 1

	for index in range(enemy_front.size()):
		var unit = enemy_front[index]
		if unit == null or int(unit["health"]) > 0:
			continue
		dead_enemy_units.append(unit)
		enemy_front[index] = null
		enemy_dead += 1
		enemy_front_dead += 1

	for index in range(enemy_rear.size()):
		var unit = enemy_rear[index]
		if unit == null or int(unit["health"]) > 0:
			continue
		dead_enemy_units.append(unit)
		enemy_rear[index] = null
		enemy_dead += 1

	if enemy_dead != 0 or player_dead != 0:
		_increment_battle_stat("enemy_units_killed", enemy_dead)
		_increment_battle_stat("player_units_dead", player_dead)
		var effective_enemy_dead := enemy_dead
		if enemy_front_dead > 0 and _has_enemy_rear_unit("huangjin_commander"):
			effective_enemy_dead -= enemy_front_dead
			enemy_defense -= enemy_front_dead * 2
			_log("黄巾渠帅压阵，敌方前军阵亡改为城防-%d。" % (enemy_front_dead * 2))
		elif enemy_front_dead > 0 and is_boss_battle():
			var collapse_damage := 5 if boss_id == "bo_cai" else (4 if boss_id == "zhang_bao" else 5)
			enemy_defense -= enemy_front_dead * collapse_damage
			_log("军潮溃散，Boss城防-%d。" % (enemy_front_dead * collapse_damage))
		if effective_enemy_dead > 0:
			_record_round_situation(effective_enemy_dead, "敌方单位阵亡")
		if player_dead > 0:
			_record_round_situation(-player_dead, "我方单位阵亡")
		if enemy_front_dead > 0 and str(enemy_formation.get("id", "")) == "huangtian_rift":
			temporary_gaze += enemy_front_dead
			_log("黄天裂隙吸纳亡魂，临时天道注视+%d。" % enemy_front_dead)
		if enemy_front_dead > 0:
			for unit in enemy_front:
				if unit != null and str(unit.get("id", "")) == "ghost_king":
					unit["attack"] = int(unit["attack"]) + enemy_front_dead
					_log("黄天鬼王吞噬战死前军，攻击力+%d。" % enemy_front_dead)

	for dead_unit in dead_enemy_units:
		if str(dead_unit.get("id", "")) == "plague_turban":
			player_morale -= 2
			enemy_defense -= 2
			_log("疫魂黄巾崩散，双方军心/城防各受2点伤害。")

	var death_effect_damaged_enemy := false
	for dead_unit in dead_player_units:
		if (
			str(dead_unit.get("card_type", "")) == "soul"
			and _has_policy("myriad_soul_banner")
			and myriad_soul_banner_triggers < 3
		):
			myriad_soul_banner_triggers += 1
			_draw_cards(1)
			orders += 1
			_log("万魂幡：将魂阵亡，抽1并获得1军令。")
		match str(dead_unit.get("effect_id", "")):
			"unit_hanshi_fill":
				_restore_morale(4)
				_log("汉室义军阵亡，恢复4军心。")
			"unit_baier_recruit_death":
				if momentum < 0:
					_draw_cards(1)
					_log("白毦新兵阵亡，于败势中抽1。")
			"unit_yijun_death":
				if momentum < 0:
					extra_next_orders += 1
				if momentum == -3:
					_draw_cards(1)
				_log("义军老卒阵亡，留下后续军令。")
			"unit_baier_elite_death":
				if momentum < 0:
					_draw_cards(1)
				if momentum == -3:
					orders += 1
				_log("白毦死士阵亡，激励后军。")
			"soul_dian_wei":
				if _damage_enemy_units(3):
					death_effect_damaged_enemy = true
				enemy_defense -= 2
				extra_next_orders += 1
				_log("典韦阵亡：敌方所有单位受到3点伤害，城防-2，蓄势1。")
			"soul_guo_jia":
				for enemy_unit in enemy_front:
					if enemy_unit != null:
						enemy_unit["stunned"] = true
				guo_jia_spell_blocked_once = true
				_log("郭嘉遗计震慑敌方所有前军，并封锁敌方下一个妖术行动。")
		if str(dead_unit.get("token_kind", "")) == "militia" and hanshi_militia_death_draw_active:
			_draw_cards(1)
			_log("汉室不绝：民兵阵亡，抽1。")
		if str(dead_unit.get("token_kind", "")) == "militia" and _has_rear_effect("soul_zhuge_liang"):
			var zhuge_unit := _rear_effect_unit("soul_zhuge_liang")
			if not zhuge_unit.is_empty() and int(zhuge_unit.get("zhuge_militia_death_turn", -1)) != player_turn:
				zhuge_unit["zhuge_militia_death_turn"] = player_turn
				_draw_cards(1)
				_log("诸葛亮后援：本回合第一次民兵阵亡，抽1。")
		if (
			bool(dead_unit.get("ghost_taoyuan_draw_on_death", false))
			and int(dead_unit.get("ghost_taoyuan_mark_turn", -1)) == player_turn
		):
			_draw_cards(2)
			_log("桃园志·鬼：血誓单位阵亡，抽2。")
		if (
			str(dead_unit.get("token_kind", "")) == "militia"
			and leader_id == "liu_bei"
			and leader_awakening == "ghost"
			and momentum == -3
		):
			orders += 1
			run_state_ref.gaze = clampi(run_state_ref.gaze + 1, 0, 100)
			battle_gaze = clampi(battle_gaze + 1, 0, 100)
			_log("血誓怨麟：死局中民兵阵亡，获得1军令，天道注视+1。")
		if str(dead_unit.get("token_kind", "")) == "decoy":
			var drawn := _draw_cards(1)
			if not drawn.is_empty():
				_queue_discard(1)
			_log("疑兵阵亡：抽1后弃1。")

	if player_dead > 0 and leader_id == "liu_bei" and not liu_first_front_death_triggered:
		liu_first_front_death_triggered = true
		if first_player_dead_slot >= 0 and player_front[first_player_dead_slot] == null:
			if leader_awakening == "god":
				_summon_player_token_at(first_player_dead_slot, "仁麟民兵", 2, 2)
			elif leader_awakening == "ghost":
				_summon_player_token_at(first_player_dead_slot, "血誓民兵", 2, 1)
			else:
				_summon_player_token_at(first_player_dead_slot, "民兵", 1, 1)
		_draw_cards(1)
		_log("仁望：召唤%s并抽1。" % (
			"2/2仁麟民兵"
			if leader_awakening == "god"
			else ("2/1血誓民兵" if leader_awakening == "ghost" else "1/1民兵")
		))

	if (
		first_player_dead_slot >= 0
		and str(player_formation.get("effect_id", "")) == "formation_taoyuan"
		and not tao_yuan_formation_used_this_turn
	):
		tao_yuan_formation_used_this_turn = true
		var target := _lowest_health_player_front()
		if target.is_empty():
			_draw_cards(1)
			_log("桃园同心阵：前军尽失，抽1。")
		else:
			_buff_unit(target, 1, 1)
			_log("桃园同心阵使%s获得+1/+1。" % target["name"])

	if enemy_dead > 0 and not gaze_plague_triggered:
		if battle_gaze >= 50:
			gaze_plague_triggered = true
			_summon_enemy_token("疫魂", 1, 1)
	if death_effect_damaged_enemy:
		_collect_dead_units()


func _move_dead_player_card(unit: Dictionary) -> void:
	var card_id := str(unit.get("card_id", ""))
	if card_id.is_empty():
		return
	if str(unit.get("card_type", "")) == "soul":
		if not fallen_souls.has(card_id):
			fallen_souls.append(card_id)
		return
	discard_pile.append(card_id)


func round_situation_name() -> String:
	if round_situation_score > 0:
		return "我方占优"
	if round_situation_score < 0:
		return "敌方占优"
	return "周旋"


func _record_round_situation(amount: int, reason: String) -> void:
	if amount == 0:
		return
	round_situation_score += amount
	_log("战况%+d：%s。" % [amount, reason])


func _resolve_round_situation() -> void:
	_apply_front_power_situation()
	var score := round_situation_score
	if score > 0:
		_log("战况结算：本轮战况%+d，我方占优，战势+1。" % score)
		_change_momentum(1)
	elif score < 0:
		_log("战况结算：本轮战况%+d，敌方占优，战势-1。" % score)
		_change_momentum(-1)
	else:
		_log("战况结算：本轮战况0，双方周旋，战势不变。")
	_clear_round_situation()


func _clear_round_situation() -> void:
	round_situation_score = 0
	round_player_direct_situation_used = false
	round_enemy_direct_situation_used = false


func _apply_front_power_situation() -> void:
	var player_power := _front_power(player_front)
	var enemy_power := _front_power(enemy_front)
	var diff := player_power - enemy_power
	if diff >= ROUND_FRONT_POWER_THRESHOLD:
		_record_round_situation(1, "我方前军战力占优")
	elif diff <= -ROUND_FRONT_POWER_THRESHOLD:
		_record_round_situation(-1, "敌方前军战力占优")


func _front_power(slots: Array) -> float:
	var total := 0.0
	for unit in slots:
		if unit == null:
			continue
		total += float(int(unit.get("attack", 0))) + float(int(unit.get("health", 0))) / 2.0
	return total


func _summon_enemy_token(unit_name: String, attack: int, health: int) -> void:
	var index := _first_empty_index(enemy_front)
	if index < 0:
		return
	enemy_front[index] = {
		"id": "token",
		"card_id": "",
		"name": unit_name,
		"attack": attack,
		"health": health,
		"max_health": health,
		"keywords": [],
		"sleeping": true,
			"attacks_remaining": 0,
			"guard_used": false,
			"age": 0,
			"breach": 0,
			"stunned": false,
		}


func _change_momentum(amount: int) -> void:
	if amount == 0:
		return
	var previous := momentum
	momentum = clampi(momentum + amount, -3, 3)
	_track_momentum()
	if momentum > previous:
		momentum_increased_this_turn = true
	if previous >= 0 and momentum < 0:
		for unit in player_front:
			if unit != null and str(unit.get("effect_id", "")) == "soul_zhang_fei":
				_trigger_zhang_fei_bridge(unit)
	if (
		momentum > previous
		and _has_equipment("heaven_reliant_sword")
		and not first_momentum_equipment_triggered
	):
		first_momentum_equipment_triggered = true
		_draw_cards(1)
		if leader_id == "cao_cao":
			orders += 1
		_log("倚天剑：首次战势提高时抽1%s。" % ("并获得1军令" if leader_id == "cao_cao" else ""))
	if momentum > previous and leader_id == "cao_cao" and not cao_first_momentum_triggered:
		cao_first_momentum_triggered = true
		orders += 1
		if leader_awakening == "god":
			_begin_foresight()
			_log("魏武应龙：首次战势提高，获得1军令并预见1。")
		elif leader_awakening == "ghost":
			orders += 1
			run_state_ref.gaze = clampi(run_state_ref.gaze + 2, 0, 100)
			battle_gaze = clampi(battle_gaze + 2, 0, 100)
			_log("吞天黑龙：首次战势提高，获得2军令，天道注视+2。")
		else:
			_log("挟势：获得1军令。")
	if previous == -3 and momentum >= -2:
		_draw_cards(1)
		orders += 1
		_log("逆命：抽1并获得1军令。")
		if _has_policy("reverse_fate_edict") and not reverse_fate_edict_used:
			reverse_fate_edict_used = true
			_draw_cards(1)
			orders += 1
			_restore_morale(3)
			_log("逆命诏：额外抽1、获得1军令并恢复3军心。")


func _restore_morale(amount: int) -> void:
	var before := player_morale
	player_morale = mini(player_max_morale, player_morale + amount)
	if (
		player_morale > before
		and _has_policy("investiture_altar")
		and not first_restore_policy_triggered
	):
		first_restore_policy_triggered = true
		player_morale = mini(player_max_morale, player_morale + 3)
		_log("封神台：本场第一次恢复军心额外恢复3。")


func _draw_cards(count: int) -> Array:
	var drawn_ids := []
	for draw_index in range(count):
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return drawn_ids
			draw_pile = discard_pile.duplicate(true)
			discard_pile.clear()
			_shuffle(draw_pile)
		if draw_pile.is_empty():
			return drawn_ids
		var card_id = draw_pile.pop_back()
		if hand.size() >= HAND_LIMIT:
			discard_pile.append(card_id)
			_increment_battle_stat("overdraw_discards")
		else:
			hand.append(card_id)
			drawn_ids.append(str(card_id))
	return drawn_ids


func _begin_foresight() -> void:
	foresight_remaining += 1
	if pending_choice.is_empty():
		_start_next_foresight()


func _start_next_foresight() -> void:
	if foresight_remaining <= 0:
		return
	if draw_pile.is_empty() and not discard_pile.is_empty():
		draw_pile = discard_pile.duplicate(true)
		discard_pile.clear()
		_shuffle(draw_pile)
	if draw_pile.is_empty():
		foresight_remaining = 0
		return
	foresight_remaining -= 1
	foresight_card_id = str(draw_pile.back())
	pending_choice = "foresight"


func _make_player_unit(card: Dictionary) -> Dictionary:
	var unit := {
		"id": str(card["id"]),
		"card_id": str(card["id"]),
		"card_type": str(card.get("type", "corps")),
		"name": str(card["name"]),
		"attack": int(card["attack"]),
		"health": int(card["health"]),
		"max_health": int(card["health"]),
		"keywords": card.get("keywords", []).duplicate(true),
		"sleeping": true,
		"attacks_remaining": 0,
		"guard_used": false,
		"age": 0,
		"breach": int(card.get("breach", 0)),
		"effect_id": str(card.get("effect_id", "")),
		"rush_locked": false,
		"rear_disabled": false,
		"extra_attacks": 0,
		"temporary_breach": 0,
		"shield_once": false,
		"stunned": false,
	}
	if unit["keywords"].has("rush"):
		_grant_rush(unit)
	return unit


func _make_token_unit(
	unit_name: String,
	attack: int,
	health: int,
	token_kind := "",
	cannot_attack := false
) -> Dictionary:
	return {
		"id": "token",
		"card_id": "",
		"card_type": "token",
		"name": unit_name,
		"attack": attack,
		"health": health,
		"max_health": health,
		"keywords": [],
		"sleeping": true,
		"attacks_remaining": 0,
		"guard_used": false,
		"age": 0,
		"breach": 0,
		"rush_locked": false,
		"rear_disabled": false,
		"extra_attacks": 0,
		"temporary_breach": 0,
		"shield_once": false,
		"stunned": false,
		"token_kind": token_kind,
		"cannot_attack": cannot_attack,
	}


func _grant_rush(unit: Dictionary) -> void:
	unit["sleeping"] = false
	unit["attacks_remaining"] = 1
	unit["rush_locked"] = true


func _apply_unit_damage(unit: Dictionary, amount: int) -> int:
	var actual_damage := _preview_unit_damage(unit, amount)
	unit["health"] = int(unit["health"]) - actual_damage
	if unit["keywords"].has("guard") and not bool(unit.get("guard_used", false)):
		unit["guard_used"] = true
	return actual_damage


func _is_xiahou_dun_damage_effect(effect_id: String) -> bool:
	return ["soul_xiahou_dun", "soul_xiahou_dun_god", "soul_xiahou_dun_ghost"].has(effect_id)


func _xiahou_counterattack(unit: Dictionary) -> void:
	var target_index := _lowest_health_unit_index(enemy_front)
	var target_slots := enemy_front
	if target_index < 0:
		target_index = _lowest_health_unit_index(enemy_rear)
		target_slots = enemy_rear
	if target_index < 0:
		return
	var target: Dictionary = target_slots[target_index]
	var damage := _player_combat_damage(unit, false)
	_apply_unit_damage(target, damage)
	_log("%s反扑%s，造成%d点伤害。" % [unit["name"], target["name"], damage])
	if int(target.get("health", 0)) <= 0:
		_record_xiahou_half_kill_task(unit)


func _apply_player_unit_damage(unit: Dictionary, amount: int, source := {}) -> int:
	if (
		amount > 0
		and _has_equipment("black_iron_armor")
		and not first_front_damage_guard_triggered
	):
		first_front_damage_guard_triggered = true
		if not unit["keywords"].has("guard"):
			unit["keywords"].append("guard")
		_log("玄铁重甲使%s获得护卫。" % unit["name"])
	var adjusted_amount := amount
	if amount > 0 and bool(unit.get("shield_once", false)):
		adjusted_amount = maxi(0, amount - 1)
		unit["shield_once"] = false
	var actual_damage := _apply_unit_damage(unit, adjusted_amount)
	if actual_damage > 0 and _is_xiahou_dun_damage_effect(str(unit.get("effect_id", ""))):
		var effect_id := str(unit.get("effect_id", ""))
		if effect_id == "soul_xiahou_dun":
			var god_status := run_state_ref.record_xiahou_dun_damage_taken(actual_damage)
			if not god_status.is_empty():
				_log("觉醒任务·独守魏阵：%s。" % str(god_status.get("progress_text", "")))
		if int(unit.get("xiahou_damage_turn", -1)) != enemy_turn:
			unit["xiahou_damage_turn"] = enemy_turn
			_change_momentum(1)
			if effect_id == "soul_xiahou_dun_god" and int(unit["health"]) > 0:
				unit["health"] = mini(int(unit["max_health"]), int(unit["health"]) + 1)
			var counter_damage := 3 if effect_id == "soul_xiahou_dun_ghost" else 2
			var counter_target: Dictionary = {}
			if source is Dictionary and not source.is_empty() and int(source.get("health", 0)) > 0:
				counter_target = source
			else:
				var counter_index := _highest_attack_unit_index(enemy_front)
				if counter_index >= 0:
					counter_target = enemy_front[counter_index]
			if not counter_target.is_empty():
				_apply_unit_damage(counter_target, counter_damage)
			if effect_id == "soul_xiahou_dun_ghost":
				run_state_ref.gaze = clampi(run_state_ref.gaze + 1, 0, 100)
				battle_gaze = clampi(battle_gaze + 1, 0, 100)
			_log("%s受创不退，战势+1%s。" % [
				unit["name"],
				"并恢复1生命" if effect_id == "soul_xiahou_dun_god" and int(unit["health"]) > 0 else "",
			])
			if not counter_target.is_empty():
				_log("%s刚烈反击%s，造成%d点伤害%s。" % [
					unit["name"],
					counter_target["name"],
					counter_damage,
					"，天道注视+1" if effect_id == "soul_xiahou_dun_ghost" else "",
				])
		if (
			not bool(unit.get("xiahou_half_triggered", false))
			and int(unit["health"]) > 0
			and int(unit["health"]) * 2 <= int(unit["max_health"])
		):
			unit["xiahou_half_triggered"] = true
			unit["attack"] = int(unit["attack"]) + (3 if effect_id == "soul_xiahou_dun_ghost" else 2)
			unit["breach"] = int(unit.get("breach", 0)) + (2 if effect_id == "soul_xiahou_dun_ghost" else 1)
			if effect_id == "soul_xiahou_dun_god":
				var target_index := _highest_attack_unit_index(enemy_front)
				if target_index >= 0:
					enemy_front[target_index]["stunned"] = true
				_log("神夏侯惇刚烈独目，攻击力+2、破阵1并震慑敌方前军。")
			elif effect_id == "soul_xiahou_dun_ghost":
				_xiahou_counterattack(unit)
				_log("鬼夏侯惇啖睛恶侯，攻击力+3、破阵2并立即反扑。")
			else:
				_log("夏侯惇啖睛，攻击力+2并获得破阵1。")
	return actual_damage


func _record_xiahou_half_kill_task(unit: Dictionary) -> void:
	if str(unit.get("effect_id", "")) != "soul_xiahou_dun":
		return
	if (
		not bool(unit.get("xiahou_half_triggered", false))
		or int(unit.get("health", 0)) <= 0
		or int(unit.get("health", 0)) * 2 > int(unit.get("max_health", 1))
	):
		return
	var status := run_state_ref.record_xiahou_dun_half_kill()
	if not status.is_empty():
		_log("觉醒任务·啖睛不退：%s。" % str(status.get("progress_text", "")))


func _preview_unit_damage(unit: Dictionary, amount: int) -> int:
	var actual_damage := maxi(0, amount)
	if unit["keywords"].has("guard") and not bool(unit.get("guard_used", false)):
		actual_damage = maxi(1, actual_damage - 1) if actual_damage > 0 else 0
	return actual_damage


func _player_combat_damage(unit: Dictionary, consume_momentum_effect := false) -> int:
	var damage := int(unit["attack"])
	if str(unit.get("card_type", "")) == "soul" and _has_equipment("green_dragon_blade"):
		damage += 1
	if consume_momentum_effect and damage > 0 and momentum > 0 and not advantage_attack_bonus_used_this_turn:
		advantage_attack_bonus_used_this_turn = true
		damage += 1
		_log("胜势：本回合首次前军攻击伤害+1。")
	elif consume_momentum_effect and damage > 0 and momentum < 0 and not disadvantage_attack_penalty_used_this_turn:
		disadvantage_attack_penalty_used_this_turn = true
		damage = maxi(1, damage - 1)
		_log("败势：本回合首次前军攻击伤害-1，最低1。")
	return maxi(0, damage)


func _reset_momentum_damage_triggers() -> void:
	advantage_attack_bonus_used_this_turn = false
	disadvantage_attack_penalty_used_this_turn = false
	disadvantage_tactic_bonus_used_this_turn = false


func _reset_guard_usage() -> void:
	for slots in [player_front, player_rear, enemy_front, enemy_rear]:
		for unit in slots:
			if unit != null:
				unit["guard_used"] = false


func _check_result() -> void:
	_track_morale()
	_track_momentum()
	if enemy_defense <= 0:
		result = "victory"
		enemy_defense = 0
		_log("敌方城防崩溃，%s胜利。" % ("Boss战" if is_boss_battle() else "攻城"))
		if guan_yu_deadlock_execute_this_battle:
			var status := run_state_ref.record_guan_yu_deadlock_execute_victory()
			guan_yu_deadlock_execute_this_battle = false
			if not status.is_empty():
				_log("觉醒任务·败走麦城：%s。" % str(status.get("progress_text", "")))
	else:
		_trigger_defense_thresholds()
	if result == "victory":
		return
	if player_morale <= 0:
		if (
			_has_equipment("taiping_talisman")
			and not taiping_talisman_consumed
			and not bool(run_state_ref.used_equipment_state.get("taiping_talisman", false))
		):
			taiping_talisman_consumed = true
			player_morale = mini(player_max_morale, 10)
			_log("太平符阻止败亡，军心恢复至%d，天道注视+5。" % player_morale)
			return
		result = "defeat"
		player_morale = 0
		_log("我方军心归零，本局失败。")


func _trigger_defense_thresholds() -> void:
	var scripted_thresholds: Array = encounter.get("thresholds", [])
	if not scripted_thresholds.is_empty():
		_trigger_scripted_defense_thresholds(scripted_thresholds)
		return
	for threshold in _defense_thresholds_for_stage():
		var key := str(threshold)
		if defense_thresholds_triggered.has(key) or enemy_defense > int(threshold):
			continue
		defense_thresholds_triggered[key] = true
		var unit_id := str(encounter.get("base_unit_id", "huangjin_follower"))
		if _summon_enemy_unit(unit_id, run_state_ref):
			_log("敌方城防跌破%d，增援%s。" % [int(threshold), repository.get_item("enemies", unit_id).get("name", unit_id)])
		else:
			for unit in enemy_front:
				if unit != null:
					unit["attack"] = int(unit["attack"]) + 1
					unit["breach"] = maxi(1, int(unit.get("breach", 0)))
			_log("敌方城防跌破%d，前军转为猛攻。" % int(threshold))


func _trigger_scripted_defense_thresholds(thresholds: Array) -> void:
	for threshold_value in thresholds:
		if not threshold_value is Dictionary:
			continue
		var threshold: Dictionary = threshold_value
		var defense_line := int(threshold.get("defense_lte", 0))
		var key := str(defense_line)
		if defense_thresholds_triggered.has(key) or defense_line <= 0 or enemy_defense > defense_line:
			continue
		defense_thresholds_triggered[key] = true
		var unit_id := str(threshold.get("unit_id", ""))
		for count_index in range(int(threshold.get("count", 1))):
			if not unit_id.is_empty():
				_summon_enemy_unit(unit_id, run_state_ref)
		var formation_id := str(threshold.get("formation_id", ""))
		if not formation_id.is_empty():
			if _has_policy("break_yellow_heaven") and not break_yellow_heaven_used:
				break_yellow_heaven_used = true
				blocked_enemy_formations.append(formation_id)
				extra_next_orders += 1
				_record_round_situation(1, "摧毁敌方阵法")
				_log("破黄天令摧毁%s，下回合获得1军令。" % repository.get_item("enemies", formation_id).get("name", "敌方阵法"))
			elif not blocked_enemy_formations.has(formation_id):
				enemy_formation = repository.get_item("enemies", formation_id).duplicate(true)
				_increment_battle_stat("enemy_formations")
		var spell_id := str(threshold.get("spell_id", ""))
		if not spell_id.is_empty() and _can_cast_spell(spell_id):
			_cast_enemy_spell(spell_id, run_state_ref)
			enemy_spell_cooldown = 1
		if bool(threshold.get("fortify", false)):
			_fortify_enemy_front()
		if threshold.has("set_momentum"):
			momentum = clampi(int(threshold["set_momentum"]), -3, 3)
			_track_momentum()
		var log_text := str(threshold.get("log", "敌方城防跌破%d，Boss机制触发。" % defense_line))
		_log(log_text)


func _defense_thresholds_for_stage() -> Array:
	if int(run_state_ref.stage) == 2:
		return [int(ceil(float(enemy_max_defense) * 0.5))]
	if int(run_state_ref.stage) >= 3:
		return [
			int(ceil(float(enemy_max_defense) * 0.66)),
			int(ceil(float(enemy_max_defense) * 0.33)),
		]
	return []


func _parse_target(target: String) -> Dictionary:
	var parts := target.split(":")
	return {
		"zone": str(parts[0]),
		"index": int(parts[1]) if parts.size() > 1 else -1,
	}


func _empty_slot_targets(slots: Array, zone: String) -> Array:
	var targets := []
	for index in range(slots.size()):
		if slots[index] == null:
			targets.append("%s:%d" % [zone, index])
	return targets


func _playable_unit_slot_targets(slots: Array, zone: String) -> Array:
	var targets := []
	for index in range(slots.size()):
		if slots[index] == null:
			targets.append("%s:%d" % [zone, index])
	for index in range(slots.size()):
		var unit = slots[index]
		if unit != null and _can_replace_player_unit(unit):
			targets.append("%s:%d" % [zone, index])
	return targets


func _can_replace_player_unit(unit: Variant) -> bool:
	if unit == null:
		return true
	var card_type := str(unit.get("card_type", ""))
	return card_type == "corps" or card_type == "token"


func _replace_player_slot_if_needed(zone: String, slot_index: int) -> String:
	var slots: Array = player_rear if zone == "player_rear" else player_front
	if slot_index < 0 or slot_index >= slots.size():
		return ""
	var old_unit = slots[slot_index]
	if old_unit == null:
		return ""
	if not _can_replace_player_unit(old_unit):
		return ""
	var old_name := str(old_unit.get("name", "旧部"))
	if str(old_unit.get("card_type", "")) == "corps":
		var old_card_id := str(old_unit.get("card_id", ""))
		if not old_card_id.is_empty():
			discard_pile.append(old_card_id)
	slots[slot_index] = null
	return old_name


func _occupied_slot_targets(slots: Array, zone: String) -> Array:
	var targets := []
	for index in range(slots.size()):
		if slots[index] != null:
			targets.append("%s:%d" % [zone, index])
	return targets


func _first_empty_index(slots: Array) -> int:
	for index in range(slots.size()):
		if slots[index] == null:
			return index
	return -1


func _has_equipment(equipment_id: String) -> bool:
	return equipment_ids.has(equipment_id)


func _has_policy(policy_id: String) -> bool:
	return policy_ids.has(policy_id)


func _get_player_card(card_id: String) -> Dictionary:
	var card := repository.get_item("cards", card_id)
	if not card.is_empty():
		return card
	return repository.get_item("souls", card_id)


func _tactic_damage_bonus() -> int:
	var bonus := 1 if _has_equipment("seven_star_sword") else 0
	if momentum < 0 and not disadvantage_tactic_bonus_used_this_turn:
		disadvantage_tactic_bonus_used_this_turn = true
		bonus += 1
		_log("败势：本回合首次计策伤害+1。")
	return bonus


func _trigger_first_tactic_equipment() -> void:
	if not _has_equipment("mengde_new_book") or first_tactic_equipment_triggered:
		return
	first_tactic_equipment_triggered = true
	orders += 1
	_begin_foresight()
	_log("孟德新书：首次计策后预见1并获得1军令。")


func _queue_discard(count: int) -> void:
	if count <= 0:
		return
	pending_discard_count += count
	if pending_choice.is_empty():
		pending_choice = "discard"


func _buff_unit(unit: Dictionary, attack_bonus: int, health_bonus: int) -> void:
	unit["attack"] = int(unit["attack"]) + attack_bonus
	unit["max_health"] = int(unit["max_health"]) + health_bonus
	unit["health"] = int(unit["health"]) + health_bonus


func _stun_highest_attack_enemy_front(log_template: String) -> void:
	var target_index := _highest_attack_unit_index(enemy_front)
	if target_index < 0:
		return
	enemy_front[target_index]["stunned"] = true
	_log(log_template % enemy_front[target_index]["name"])


func _damage_all_units(amount: int) -> bool:
	var killed_any := false
	for slots in [player_front, player_rear]:
		for unit in slots:
			if unit == null:
				continue
			_apply_player_unit_damage(unit, amount)
			killed_any = killed_any or int(unit["health"]) <= 0
	killed_any = _damage_enemy_units(amount) or killed_any
	return killed_any


func _zhang_liao_entry_strike() -> void:
	var target_index := _lowest_health_unit_index(enemy_rear)
	var target_slots := enemy_rear
	if target_index < 0:
		target_index = _lowest_health_unit_index(enemy_front)
		target_slots = enemy_front
	if target_index < 0:
		return
	var target: Dictionary = target_slots[target_index]
	_apply_unit_damage(target, 3)
	_log("张辽登场突袭%s，造成3点伤害。" % target["name"])
	_collect_dead_units()


func _huang_zhong_entry_shot() -> void:
	var target := _best_huang_zhong_entry_target()
	if target.is_empty():
		return
	var already_damaged := int(target["health"]) < int(target["max_health"])
	var damage := 5 if already_damaged else 3
	_apply_unit_damage(target, damage)
	_log("黄忠登场射中%s，造成%d点伤害。" % [target["name"], damage])
	_collect_dead_units()


func _best_huang_zhong_entry_target() -> Dictionary:
	var best_damaged: Dictionary = {}
	var best_any: Dictionary = {}
	for slots in [enemy_front, enemy_rear]:
		for unit in slots:
			if unit == null:
				continue
			if best_any.is_empty() or int(unit["health"]) < int(best_any["health"]):
				best_any = unit
			if int(unit["health"]) < int(unit["max_health"]):
				if best_damaged.is_empty() or int(unit["health"]) < int(best_damaged["health"]):
					best_damaged = unit
	return best_damaged if not best_damaged.is_empty() else best_any


func _recall_front_ally_for_zhao_yun(zhao_yun: Dictionary) -> void:
	var target_index := -1
	for index in range(player_front.size()):
		var unit = player_front[index]
		if unit == null or unit == zhao_yun or not _can_replace_player_unit(unit):
			continue
		if target_index < 0 or int(unit["health"]) < int(player_front[target_index]["health"]):
			target_index = index
	if target_index < 0:
		return
	var recalled: Dictionary = player_front[target_index]
	player_front[target_index] = null
	if str(recalled.get("card_type", "")) == "corps":
		var card_id := str(recalled.get("card_id", ""))
		if not card_id.is_empty():
			if hand.size() < HAND_LIMIT:
				hand.append(card_id)
			else:
				discard_pile.append(card_id)
		_log("赵云救回%s。" % recalled["name"])
	else:
		_log("赵云救下%s。" % recalled["name"])


func _trigger_zhang_fei_bridge(unit: Dictionary) -> void:
	if zhang_fei_bridge_used or momentum >= 0:
		return
	zhang_fei_bridge_used = true
	if not unit["keywords"].has("guard"):
		unit["keywords"].append("guard")
	for enemy_unit in enemy_front:
		if enemy_unit == null:
			continue
		var reduction := mini(1, int(enemy_unit["attack"]))
		enemy_unit["attack"] = int(enemy_unit["attack"]) - reduction
		enemy_unit["temporary_attack_reduction"] = int(enemy_unit.get("temporary_attack_reduction", 0)) + reduction
	_log("据水断桥：张飞获得护卫，敌方前军本回合攻击力-1。")


func _summon_player_token(
	unit_name: String,
	attack: int,
	health: int,
	token_kind := "militia",
	cannot_attack := false
) -> bool:
	var index := _first_empty_index(player_front)
	if index < 0:
		return false
	return _summon_player_token_at(index, unit_name, attack, health, token_kind, cannot_attack)


func _summon_player_token_at(
	index: int,
	unit_name: String,
	attack: int,
	health: int,
	token_kind := "militia",
	cannot_attack := false
) -> bool:
	if index < 0 or index >= player_front.size() or player_front[index] != null:
		return false
	var unit := _make_token_unit(unit_name, attack, health, token_kind, cannot_attack)
	if (
		token_kind == "militia"
		and leader_id == "liu_bei"
		and leader_awakening == "god"
		and not leader_militia_buff_used_this_turn
	):
		leader_militia_buff_used_this_turn = true
		_buff_unit(unit, 0, 1)
		_log("昭烈仁麟：本回合首名民兵生命+1。")
	if token_kind == "militia" and not militia_buff_used_this_turn and _has_rear_effect("soul_zhuge_liang"):
		militia_buff_used_this_turn = true
		_buff_unit(unit, 1, 1)
		_log("诸葛亮练兵，使本回合首名民兵获得+1/+1。")
	player_front[index] = unit
	return true


func _has_rear_effect(effect_id: String) -> bool:
	for unit in player_rear:
		if unit != null and str(unit.get("effect_id", "")) == effect_id:
			return true
	return false


func _rear_effect_unit(effect_id: String) -> Dictionary:
	for unit in player_rear:
		if unit != null and str(unit.get("effect_id", "")) == effect_id:
			return unit
	return {}


func _has_enemy_rear_unit(unit_id: String) -> bool:
	for unit in enemy_rear:
		if unit != null and str(unit.get("id", "")) == unit_id:
			return true
	return false


func _lowest_health_unit_index(slots: Array) -> int:
	var best_index := -1
	for index in range(slots.size()):
		var unit = slots[index]
		if unit == null:
			continue
		if best_index < 0 or int(unit["health"]) < int(slots[best_index]["health"]):
			best_index = index
	return best_index


func _highest_attack_unit_index(slots: Array) -> int:
	var best_index := -1
	for index in range(slots.size()):
		var unit = slots[index]
		if unit == null:
			continue
		if best_index < 0 or int(unit["attack"]) > int(slots[best_index]["attack"]):
			best_index = index
	return best_index


func _lowest_damaged_player_unit() -> Dictionary:
	var best: Dictionary = {}
	for slots in [player_front, player_rear]:
		for unit in slots:
			if unit == null or int(unit["health"]) >= int(unit["max_health"]):
				continue
			if best.is_empty() or int(unit["health"]) < int(best["health"]):
				best = unit
	return best


func _lowest_health_player_front() -> Dictionary:
	var index := _lowest_health_unit_index(player_front)
	return {} if index < 0 else player_front[index]


func _lowest_attack_player_front() -> Dictionary:
	var best: Dictionary = {}
	for unit in player_front:
		if unit == null:
			continue
		if best.is_empty() or int(unit["attack"]) < int(best["attack"]):
			best = unit
	return best


func _count_units(slots: Array) -> int:
	var count := 0
	for unit in slots:
		if unit != null:
			count += 1
	return count


func _shuffle(items: Array) -> void:
	for index in range(items.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var value = items[index]
		items[index] = items[swap_index]
		items[swap_index] = value


func _log(message: String) -> void:
	log_entries.append(message)
	while log_entries.size() > 8:
		log_entries.pop_front()

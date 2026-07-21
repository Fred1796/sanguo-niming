class_name BattleHandView
extends Control

const CARD_SIZE := Vector2(124, 176)
const HOVER_SCALE := Vector2(1.3, 1.3)
const HOVER_LIFT := 70.0
const ANIMATION_TIME := 0.15

var _cards: Array[Control] = []
var _base_positions: Dictionary = {}
var _base_rotations: Dictionary = {}
var _tweens: Dictionary = {}
var _interaction_locked := false
var _focused_card: Control


func _ready() -> void:
	clip_contents = false
	resized.connect(_layout_cards)


func set_cards(cards: Array) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	_base_positions.clear()
	_base_rotations.clear()
	_tweens.clear()
	_focused_card = null
	for value in cards:
		if not value is Control:
			continue
		var card := value as Control
		_cards.append(card)
		add_child(card)
		card.custom_minimum_size = CARD_SIZE
		card.size = CARD_SIZE
		card.pivot_offset = Vector2(CARD_SIZE.x * 0.5, CARD_SIZE.y)
		card.mouse_entered.connect(focus_card.bind(card))
		card.mouse_exited.connect(release_card.bind(card))
		if card.has_signal("drag_state_changed"):
			card.connect("drag_state_changed", _on_card_drag_state_changed.bind(card))
	_layout_cards()


func focus_card(card: Control) -> void:
	if _interaction_locked or not _cards.has(card):
		return
	if _focused_card != null and _focused_card != card:
		release_card(_focused_card)
	_focused_card = card
	_stop_tween(card)
	var base_position: Vector2 = _base_positions.get(card, card.position)
	var target_position := base_position + Vector2(0, -HOVER_LIFT)
	var scaled_half_width := CARD_SIZE.x * HOVER_SCALE.x * 0.5
	var target_center_x := target_position.x + CARD_SIZE.x * 0.5
	if target_center_x - scaled_half_width < 0.0:
		target_position.x += scaled_half_width - target_center_x
	elif target_center_x + scaled_half_width > size.x:
		target_position.x -= target_center_x + scaled_half_width - size.x
	card.z_index = 1000
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "position", target_position, ANIMATION_TIME)
	tween.tween_property(card, "scale", HOVER_SCALE, ANIMATION_TIME)
	tween.tween_property(card, "rotation", 0.0, ANIMATION_TIME)
	_tweens[card] = tween


func release_card(card: Control) -> void:
	if not _cards.has(card):
		return
	_stop_tween(card)
	if _focused_card == card:
		_focused_card = null
	card.z_index = _cards.find(card)
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "position", _base_positions.get(card, card.position), ANIMATION_TIME)
	tween.tween_property(card, "scale", Vector2.ONE, ANIMATION_TIME)
	tween.tween_property(card, "rotation", float(_base_rotations.get(card, 0.0)), ANIMATION_TIME)
	_tweens[card] = tween


func set_interaction_locked(locked: bool) -> void:
	_interaction_locked = locked
	if locked and _focused_card != null:
		release_card(_focused_card)


func _layout_cards() -> void:
	if _cards.is_empty() or size.x <= 0.0:
		return
	var count := _cards.size()
	var available_width := maxf(CARD_SIZE.x, size.x - 8.0)
	var step := CARD_SIZE.x + 8.0
	if count > 1:
		step = minf(step, (available_width - CARD_SIZE.x) / float(count - 1))
	step = maxf(28.0, step)
	var total_width := CARD_SIZE.x + step * float(count - 1)
	var start_x := maxf(4.0, (size.x - total_width) * 0.5)
	var base_y := maxf(0.0, size.y - CARD_SIZE.y)
	for index in range(count):
		var card := _cards[index]
		var spread := 0.0
		if count > 1:
			spread = (float(index) / float(count - 1)) * 2.0 - 1.0
		var card_position := Vector2(start_x + step * index, base_y + absf(spread) * 6.0)
		var card_rotation := deg_to_rad(spread * 2.4)
		_base_positions[card] = card_position
		_base_rotations[card] = card_rotation
		if card != _focused_card:
			card.position = card_position
			card.scale = Vector2.ONE
			card.rotation = card_rotation
			card.z_index = index


func _on_card_drag_state_changed(active: bool, _targets: Array, card: Control) -> void:
	set_interaction_locked(active)
	if active:
		release_card(card)


func _stop_tween(card: Control) -> void:
	var tween: Tween = _tweens.get(card)
	if tween != null and tween.is_valid():
		tween.kill()
	_tweens.erase(card)

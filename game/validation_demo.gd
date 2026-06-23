extends Node2D

const CELL_SIZE := 32
const BOARD_ORIGIN := Vector2(96, 80)
const FALL_INTERVAL := 0.35

var block := Vector2i(5, 0)
var fall_timer := 0.0
var rng := RandomNumberGenerator.new()
var color := Color("#54c7ff")


func _ready() -> void:
	rng.randomize()
	queue_redraw()


func _process(delta: float) -> void:
	fall_timer += delta
	if fall_timer >= FALL_INTERVAL:
		fall_timer = 0.0
		block.y += 1
		if block.y > 15:
			block = Vector2i(rng.randi_range(0, 9), 0)
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	match key_event.keycode:
		KEY_LEFT:
			block.x = max(0, block.x - 1)
		KEY_RIGHT:
			block.x = min(9, block.x + 1)
		KEY_DOWN:
			block.y = min(15, block.y + 1)
		KEY_R:
			block = Vector2i(5, 0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("#10131f"))
	for y in range(16):
		for x in range(10):
			draw_rect(Rect2(BOARD_ORIGIN + Vector2(x, y) * CELL_SIZE, Vector2(CELL_SIZE - 2, CELL_SIZE - 2)), Color("#151a29"))

	draw_rect(Rect2(BOARD_ORIGIN + Vector2(block.x, block.y) * CELL_SIZE, Vector2(CELL_SIZE - 2, CELL_SIZE - 2)), color)
	draw_string(ThemeDB.fallback_font, Vector2(460, 120), "Godot environment OK", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#f4ead2"))
	draw_string(ThemeDB.fallback_font, Vector2(460, 168), "Arrow keys move / drop, R resets.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#c9d3e6"))

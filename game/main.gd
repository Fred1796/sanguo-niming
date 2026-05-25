extends Node2D

const COLUMNS := 10
const ROWS := 20
const CELL_SIZE := 28
const BOARD_ORIGIN := Vector2(80, 60)
const FALL_INTERVAL := 0.55
const SOFT_DROP_INTERVAL := 0.06

var shapes := [
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
]

var colors := [
	Color("#54c7ff"),
	Color("#ffd166"),
	Color("#c77dff"),
	Color("#5be37d"),
	Color("#ff5d73"),
	Color("#4d96ff"),
	Color("#ff9f43"),
]

var board: Array = []
var current_cells: Array = []
var current_position := Vector2i.ZERO
var current_color := 0
var fall_timer := 0.0
var score := 0
var game_over := false
var rng := RandomNumberGenerator.new()
var score_label: Label
var help_label: Label
var status_label: Label


func _ready() -> void:
	rng.randomize()
	_create_labels()
	reset_game()


func _process(delta: float) -> void:
	if game_over:
		return

	fall_timer += delta
	var interval := SOFT_DROP_INTERVAL if Input.is_key_pressed(KEY_DOWN) else FALL_INTERVAL
	if fall_timer >= interval:
		fall_timer = 0.0
		step_down()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if game_over:
		if key_event.keycode == KEY_R:
			reset_game()
		return

	match key_event.keycode:
		KEY_LEFT:
			try_move(Vector2i.LEFT)
		KEY_RIGHT:
			try_move(Vector2i.RIGHT)
		KEY_DOWN:
			step_down()
		KEY_UP:
			rotate_piece()
		KEY_R:
			reset_game()


func reset_game() -> void:
	board.clear()
	for y in range(ROWS):
		var row := []
		for x in range(COLUMNS):
			row.append(-1)
		board.append(row)

	score = 0
	game_over = false
	spawn_piece()
	update_labels()
	queue_redraw()


func spawn_piece() -> void:
	var shape_index := rng.randi_range(0, shapes.size() - 1)
	current_cells = shapes[shape_index].duplicate()
	current_color = shape_index
	current_position = Vector2i(COLUMNS / 2, 0)
	fall_timer = 0.0

	if not can_place(current_cells, current_position):
		game_over = true
		update_labels()


func step_down() -> void:
	if try_move(Vector2i.DOWN):
		return

	lock_piece()
	clear_full_lines()
	if not game_over:
		spawn_piece()
	update_labels()
	queue_redraw()


func try_move(offset: Vector2i) -> bool:
	var target_position := current_position + offset
	if can_place(current_cells, target_position):
		current_position = target_position
		queue_redraw()
		return true
	return false


func rotate_piece() -> void:
	var rotated_cells := []
	for cell in current_cells:
		rotated_cells.append(Vector2i(-cell.y, cell.x))

	var kicks := [0, -1, 1, -2, 2]
	for kick in kicks:
		var target_position := current_position + Vector2i(kick, 0)
		if can_place(rotated_cells, target_position):
			current_cells = rotated_cells
			current_position = target_position
			queue_redraw()
			return


func can_place(cells: Array, position: Vector2i) -> bool:
	for cell in cells:
		var grid_position: Vector2i = position + cell
		if grid_position.x < 0 or grid_position.x >= COLUMNS:
			return false
		if grid_position.y >= ROWS:
			return false
		if grid_position.y >= 0 and board[grid_position.y][grid_position.x] != -1:
			return false
	return true


func lock_piece() -> void:
	for cell in current_cells:
		var grid_position: Vector2i = current_position + cell
		if grid_position.y < 0:
			game_over = true
			return
		board[grid_position.y][grid_position.x] = current_color


func clear_full_lines() -> void:
	var new_board := []
	var cleared_lines := 0

	for y in range(ROWS - 1, -1, -1):
		var full := true
		for x in range(COLUMNS):
			if board[y][x] == -1:
				full = false
				break

		if full:
			cleared_lines += 1
		else:
			new_board.push_front(board[y].duplicate())

	while new_board.size() < ROWS:
		var empty_row := []
		for x in range(COLUMNS):
			empty_row.append(-1)
		new_board.push_front(empty_row)

	board = new_board
	if cleared_lines > 0:
		score += [0, 100, 300, 500, 800][min(cleared_lines, 4)]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("#10131f"))
	draw_rect(
		Rect2(BOARD_ORIGIN - Vector2(4, 4), Vector2(COLUMNS * CELL_SIZE + 8, ROWS * CELL_SIZE + 8)),
		Color("#202638")
	)

	for y in range(ROWS):
		for x in range(COLUMNS):
			var cell_rect := Rect2(
				BOARD_ORIGIN + Vector2(x * CELL_SIZE, y * CELL_SIZE),
				Vector2(CELL_SIZE, CELL_SIZE)
			)
			draw_rect(cell_rect, Color("#151a29"), false, 1.0)
			if board[y][x] != -1:
				draw_cell(Vector2i(x, y), board[y][x])

	if not game_over:
		for cell in current_cells:
			var grid_position: Vector2i = current_position + cell
			if grid_position.y >= 0:
				draw_cell(grid_position, current_color)


func draw_cell(grid_position: Vector2i, color_index: int) -> void:
	var pixel_position := BOARD_ORIGIN + Vector2(grid_position.x * CELL_SIZE, grid_position.y * CELL_SIZE)
	var rect := Rect2(pixel_position + Vector2(1, 1), Vector2(CELL_SIZE - 2, CELL_SIZE - 2))
	draw_rect(rect, colors[color_index % colors.size()])
	draw_rect(rect, Color(1, 1, 1, 0.22), false, 2.0)


func _create_labels() -> void:
	score_label = Label.new()
	score_label.position = Vector2(400, 80)
	score_label.add_theme_font_size_override("font_size", 26)
	add_child(score_label)

	help_label = Label.new()
	help_label.position = Vector2(400, 135)
	help_label.add_theme_font_size_override("font_size", 18)
	help_label.text = "Arrow keys: move / rotate / drop\nR: restart"
	add_child(help_label)

	status_label = Label.new()
	status_label.position = Vector2(400, 230)
	status_label.add_theme_font_size_override("font_size", 24)
	add_child(status_label)


func update_labels() -> void:
	score_label.text = "Score: %d" % score
	status_label.text = "Game Over - Press R" if game_over else "Godot environment OK"


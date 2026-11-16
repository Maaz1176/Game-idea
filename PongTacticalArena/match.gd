extends Node2D

const Arena = preload("res://arena.gd")
const Paddle = preload("res://paddle.gd")
const Ball = preload("res://ball.gd")
const Deflector = preload("res://deflector.gd")
const Computer = preload("res://computer.gd")
const MatchMenu = preload("res://match_menu.gd")

enum Phase { MENU, PREPARE, RALLY, FINISHED }

const PREP_SECONDS := 15.0
const REVEAL_SECONDS := 10.0
const BOARD_PRICE := 2
const WIN_SCORE := 5
const PLACEMENT_SPEED := 430.0

@onready var arena: Arena = $Arena
@onready var hud: Node2D = $HUD
@onready var menu: MatchMenu = $MenuLayer/Menu

var ball: Ball
var computer := Computer.new()
var paddles: Array[Paddle] = []
var boards: Array[Deflector] = []
var scores := [0, 0]
var coins := [3, 3]
var player_placed := false
var cursor := Vector2.ZERO
var board_upward := true
var computer_plan: Dictionary = {}
var computer_revealed := false
var computer_placed := false
var phase := Phase.MENU
var prep_left := PREP_SECONDS
var rally_number := 1
var serve_side := 1
var player_message := ""
var redirect_flash := 0.0


func _ready() -> void:
	arena.set_layout(get_viewport_rect().size)
	for player in range(2):
		var paddle := Paddle.new()
		paddle.player = player
		paddle.tint = Arena.PLAYER_COLORS[player]
		add_child(paddle)
		paddles.append(paddle)

	ball = Ball.new()
	ball.redirected.connect(_show_redirect)
	add_child(ball)
	get_viewport().size_changed.connect(_resize_arena)
	menu.play_requested.connect(_start_match)
	_reset_positions()
	_update_preview()


func _start_match() -> void:
	if phase != Phase.MENU and phase != Phase.FINISHED:
		return
	menu.hide()
	scores = [0, 0]
	coins = [3, 3]
	rally_number = 1
	_begin_preparation()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if key == 0:
		key = event.keycode

	var window := get_window()
	if key == KEY_F11:
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if key == KEY_ESCAPE and window.mode == Window.MODE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
		return

	if phase == Phase.PREPARE:
		_handle_preparation_key(key)


func _physics_process(delta: float) -> void:
	if phase == Phase.PREPARE:
		if not player_placed:
			_move_preview(_move_input(), delta)
		prep_left = maxf(prep_left - delta, 0.0)
		if not computer_revealed and prep_left <= PREP_SECONDS - REVEAL_SECONDS + 0.00001:
			_reveal_computer_choice()
		if prep_left == 0.0:
			_start_rally()
	elif phase == Phase.RALLY:
		var court := arena.court
		paddles[0].move_paddle(_move_input().y, court, delta)
		var computer_axis := computer.paddle_axis(
			delta, court, paddles[1].position, ball.position, ball.velocity, Ball.RADIUS
		)
		paddles[1].move_paddle(computer_axis, court, delta)

		ball.advance(delta)
		if ball.position.x < court.position.x - Ball.RADIUS:
			_award_point(1)
		elif ball.position.x > court.end.x + Ball.RADIUS:
			_award_point(0)
		redirect_flash = maxf(redirect_flash - delta, 0.0)
	hud.queue_redraw()


func _move_input() -> Vector2:
	return Vector2(
		float(_direction_pressed(KEY_D, KEY_RIGHT)) - float(_direction_pressed(KEY_A, KEY_LEFT)),
		float(_direction_pressed(KEY_S, KEY_DOWN)) - float(_direction_pressed(KEY_W, KEY_UP))
	)


func _direction_pressed(letter: Key, arrow: Key) -> bool:
	# Accept both printed letters and physical WASD positions.
	return (
		Input.is_key_pressed(letter) or Input.is_physical_key_pressed(letter)
		or Input.is_key_pressed(arrow) or Input.is_physical_key_pressed(arrow)
	)


func _move_preview(input: Vector2, delta: float) -> void:
	if input == Vector2.ZERO:
		return
	var zone := arena.placement_area(0)
	cursor = (cursor + input.normalized() * PLACEMENT_SPEED * delta).clamp(zone.position, zone.end)
	_update_preview()


func _handle_preparation_key(key: int) -> void:
	if key == KEY_R and computer_revealed:
		_start_rally()
	elif not player_placed:
		if key == KEY_Q:
			board_upward = not board_upward
		elif key == KEY_E:
			player_placed = _buy_board(0, cursor, board_upward)
			player_message = "Deflector placed." if player_placed else "You need 2 coins."
		_update_preview()


func _buy_board(player: int, at: Vector2, upward: bool) -> bool:
	if coins[player] < BOARD_PRICE:
		return false
	var board := Deflector.new()
	board.player = player
	board.position = at
	board.output_direction = Arena.deflector_direction(player, upward)
	board.tint = Arena.PLAYER_COLORS[player]
	add_child(board)
	boards.append(board)
	coins[player] -= BOARD_PRICE
	return true


func _reveal_computer_choice() -> void:
	computer_revealed = true
	if not computer_plan.is_empty():
		var zone := arena.placement_area(1)
		var placement: Vector2 = computer_plan.placement
		computer_placed = _buy_board(1, zone.position + placement * zone.size, computer_plan.upward)


func _begin_preparation() -> void:
	phase = Phase.PREPARE
	prep_left = PREP_SECONDS
	redirect_flash = 0.0
	serve_side = 1 if rally_number % 2 == 1 else -1
	player_placed = false
	board_upward = true
	player_message = ""
	computer_revealed = false
	computer_placed = false
	computer_plan = computer.plan_board(serve_side, coins[1], BOARD_PRICE)
	_reset_positions()
	_update_preview()


func _reset_positions() -> void:
	var center := arena.court.get_center()
	cursor = arena.placement_area(0).get_center()
	for player in range(2):
		paddles[player].position = Vector2(_paddle_x(player), center.y)
	ball.position = center
	ball.velocity = Vector2.ZERO
	ball.show()
	ball.queue_redraw()


func _resize_arena() -> void:
	var previous_court := arena.court
	var previous_zones := [arena.placement_area(0), arena.placement_area(1)]
	arena.set_layout(get_viewport_rect().size)
	var court := arena.court
	var zone := arena.placement_area(0)
	cursor = _remap(cursor, previous_zones[0], zone).clamp(zone.position, zone.end)
	var height_margin := Paddle.SIZE.y * 0.5
	for player in range(2):
		var paddle_position := _remap(paddles[player].position, previous_court, court)
		paddles[player].position = Vector2(
			_paddle_x(player), clampf(paddle_position.y, court.position.y + height_margin, court.end.y - height_margin)
		)
	for board in boards:
		board.position = _remap(board.position, previous_zones[board.player], arena.placement_area(board.player))
	if phase == Phase.MENU or phase == Phase.PREPARE:
		ball.position = court.get_center()
	else:
		var ball_position := _remap(ball.position, previous_court, court)
		ball_position.y = clampf(ball_position.y, court.position.y + Ball.RADIUS, court.end.y - Ball.RADIUS)
		ball.position = ball_position
		computer.reaction_left = 0.0
	_update_preview()


func _paddle_x(player: int) -> float:
	return arena.court.position.x + Arena.PADDLE_INSET if player == 0 else arena.court.end.x - Arena.PADDLE_INSET


func _remap(at: Vector2, previous: Rect2, current: Rect2) -> Vector2:
	return current.position + (at - previous.position) / previous.size * current.size


func _start_rally() -> void:
	phase = Phase.RALLY
	computer.begin_rally(arena.court.get_center().y)
	ball.serve(serve_side)
	_update_preview()


func _award_point(player: int) -> void:
	scores[player] += 1
	coins[player] += 2
	coins[1 - player] += 3
	for board in boards:
		board.collision_layer = 0
		board.hide()
		board.queue_free()
	boards.clear()

	if scores[player] == WIN_SCORE:
		phase = Phase.FINISHED
		ball.velocity = Vector2.ZERO
		ball.hide()
		var result := "You win" if player == 0 else "Computer wins"
		menu.show_result(result, scores[0], scores[1])
		_update_preview()
	else:
		rally_number += 1
		_begin_preparation()


func _show_redirect() -> void:
	redirect_flash = 0.9


func _update_preview() -> void:
	arena.planning = phase == Phase.PREPARE
	arena.serve_side = serve_side
	arena.preview_visible = arena.planning and not player_placed
	arena.preview_position = cursor
	arena.preview_upward = board_upward
	arena.preview_affordable = coins[0] >= BOARD_PRICE
	arena.queue_redraw()
	hud.queue_redraw()

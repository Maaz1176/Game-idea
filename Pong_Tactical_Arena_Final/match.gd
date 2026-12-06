extends Node2D

# The main game script. It owns the match: phases, timers, scores, coins,
# buying powers, and telling the other nodes what to show.
#
# Every rally goes through these phases (see Rules.Phase):
#   CHOICE  -> pick a power with the mouse or 1 / 2 / 3 (optional)
#   PREPARE -> move it with the arrows, place it with E / Enter (optional)
#   RALLY   -> play until someone scores
#   POINT   -> a short pause, then back to CHOICE
# MENU is the title screen; FINISHED is the result screen after a match.
# R skips straight from CHOICE or PREPARE to RALLY without spending coins.
# In every two-item array below: [0] = human, [1] = CPU.

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")
const Arena = preload("res://arena.gd")
const Paddle = preload("res://paddle.gd")
const Ball = preload("res://ball.gd")
const Obstacle = preload("res://obstacle.gd")
const Deflector = preload("res://deflector.gd")
const Spring = preload("res://spring.gd")
const Portal = preload("res://portal.gd")
const Computer = preload("res://computer.gd")
const MatchMenu = preload("res://match_menu.gd")
const PowerPicker = preload("res://power_picker.gd")
const PauseMenu = preload("res://pause_menu.gd")

# ---- Timers (seconds) ----
const FIRST_CHOICE_SECONDS := 10.0   # the first rally gives more time to learn
const FIRST_PREP_SECONDS := 20.0
const LATER_CHOICE_SECONDS := 7.0
const LATER_PREP_SECONDS := 13.0
const POINT_PAUSE_SECONDS := 1.65
const FIRST_HEAT_SECONDS := 25.0     # a long rally speeds the ball up after this...
const HEAT_INTERVAL_SECONDS := 11.0  # ...and again every 11 seconds
const MESSAGE_SECONDS := 3.5

# ---- Placing powers ----
const PLACEMENT_SPEED := 430.0       # how fast the arrows move the preview
const MIN_CLEARANCE := 58.0          # powers must be at least this far apart

# ---- Nodes from match.tscn ----
@onready var menu: MatchMenu = $MenuLayer/Menu
@onready var picker: PowerPicker = $PickerLayer/Picker
@onready var pause_menu: PauseMenu = $PauseLayer/Pause

# ---- Nodes created in code ----
var ball: Ball
var paddles: Array[Paddle] = []
var obstacles: Array[Obstacle] = []   # powers currently on the court
var computer := Computer.new()

# ---- Match state ----
var phase := Rules.Phase.MENU
var scores: Array[int] = [0, 0]
var coins: Array[int] = [Rules.STARTING_COINS, Rules.STARTING_COINS]
var rally_number := 1
var serve_side := 1                   # +1 serves toward the CPU, -1 toward the human

# ---- Timers ----
var time_left := 0.0                  # seconds left to choose / place
var time_total := 1.0                 # what time_left started from (the HUD shows the ratio)
var prep_seconds := 0.0               # how long placing gets, once a power is chosen
var heat_left := FIRST_HEAT_SECONDS   # seconds until the ball speeds up
var point_pause_left := 0.0

# ---- This rally ----
var has_bought: Array[bool] = [false, false]
var chosen_power := -1                # a Rules.Power value, or -1 for "nothing chosen"
var deflector_upward := true
var cursor := Vector2.ZERO            # where the human's power preview is
var computer_plan: Dictionary = {}    # what the CPU will buy; {} = nothing
var hits: Array[int] = [0, 0]         # paddle returns by each player

# ---- Short message shown in the HUD ("MOVE AWAY FROM OBSTACLE", ...) ----
var message := ""
var message_left := 0.0


func _ready() -> void:
    for player in 2:
        var paddle := Paddle.new()
        paddle.player = player
        paddle.tint = Ui.PLAYER_COLORS[player]
        add_child(paddle)
        paddles.append(paddle)
    ball = Ball.new()
    ball.paddle_hit.connect(_on_paddle_hit)
    add_child(ball)
    menu.play_requested.connect(_start_match)
    picker.selected.connect(_choose_power)
    pause_menu.resume_requested.connect(_set_paused.bind(false))
    pause_menu.restart_requested.connect(_restart_from_pause)
    _reset_positions()


# ---------------------------------------------------------------- match flow

func _start_match() -> void:
    menu.hide()
    picker.hide()
    _clear_obstacles()
    scores = [0, 0]
    coins = [Rules.STARTING_COINS, Rules.STARTING_COINS]
    rally_number = 1
    computer.level = menu.difficulty_level
    _begin_preparation()


func _in_match() -> bool:
    return phase != Rules.Phase.MENU and phase != Rules.Phase.FINISHED


# Reset everything for the next rally and open the power picker.
func _begin_preparation() -> void:
    phase = Rules.Phase.CHOICE
    var first_rally := rally_number == 1
    time_total = FIRST_CHOICE_SECONDS if first_rally else LATER_CHOICE_SECONDS
    time_left = time_total
    prep_seconds = FIRST_PREP_SECONDS if first_rally else LATER_PREP_SECONDS
    heat_left = FIRST_HEAT_SECONDS
    serve_side = 1 if rally_number % 2 == 1 else -1   # odd rallies serve right, even serve left
    hits = [0, 0]
    has_bought = [false, false]
    chosen_power = -1
    deflector_upward = true
    message_left = 0.0
    computer_plan = computer.plan_loadout(coins[1])
    _reset_positions()
    picker.show_choices(coins[0])


# R, or a timer running out, starts the rally. Only E / Enter ever spends coins.
func _start_rally() -> void:
    picker.hide()
    _place_computer_power()
    phase = Rules.Phase.RALLY
    computer.begin_rally()
    # Each later rally serves slightly faster (up to +18%).
    ball.serve(serve_side, 1.0 + minf((rally_number - 1) * 0.013, 0.18))


func _award_point(player: int) -> void:
    scores[player] += 1
    coins[player] = mini(coins[player] + Rules.SCORER_REWARD, Rules.MAX_COINS)
    coins[1 - player] = mini(coins[1 - player] + Rules.OTHER_REWARD, Rules.MAX_COINS)
    _clear_obstacles()
    ball.reset_ball()
    ball.hide()
    if scores[player] >= Rules.WIN_SCORE:
        phase = Rules.Phase.FINISHED
        menu.show_result("YOU WIN!" if player == 0 else "CPU WINS", scores[0], scores[1])
    else:
        phase = Rules.Phase.POINT
        point_pause_left = POINT_PAUSE_SECONDS


func _set_paused(paused: bool) -> void:
    get_tree().paused = paused
    pause_menu.visible = paused
    if paused:
        pause_menu.resume_button.grab_focus()


# Restarts the match (not the application): scores, coins and rally reset.
func _restart_from_pause() -> void:
    _set_paused(false)
    _start_match()


# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
    var key := Ui.pressed_key(event)
    if key == KEY_ESCAPE and _in_match():
        _set_paused(true)
        get_viewport().set_input_as_handled()
    elif key == KEY_F11:
        var window := get_window()
        window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
    elif phase == Rules.Phase.CHOICE:
        if key == KEY_R:
            _start_rally()
        elif key >= KEY_1 and key <= KEY_3:
            _choose_power(key - KEY_1)
    elif phase == Rules.Phase.PREPARE:
        if key == KEY_E or key == KEY_ENTER or key == KEY_KP_ENTER:
            _place_chosen_power()
        elif key == KEY_R:
            _start_rally()
        elif key == KEY_Q:
            deflector_upward = not deflector_upward


# The arrow keys / WASD as a direction, for example (1, 0) when holding right.
func _arrow_input() -> Vector2:
    return Vector2(
        float(_held(KEY_D, KEY_RIGHT)) - float(_held(KEY_A, KEY_LEFT)),
        float(_held(KEY_S, KEY_DOWN)) - float(_held(KEY_W, KEY_UP)))


func _held(letter: Key, arrow: Key) -> bool:
    return Input.is_physical_key_pressed(letter) or Input.is_physical_key_pressed(arrow)


# ---------------------------------------------------------------- every frame

func _physics_process(delta: float) -> void:
    message_left = maxf(message_left - delta, 0.0)
    if phase == Rules.Phase.CHOICE:
        time_left -= delta
        if time_left <= 0.0:
            _start_rally()   # time is up: play without a power, no coins spent
    elif phase == Rules.Phase.PREPARE:
        _move_cursor(delta)
        time_left -= delta
        if time_left <= 0.0:
            _start_rally()   # time is up: placing is optional, nothing is bought for you
    elif phase == Rules.Phase.RALLY:
        _tick_rally(delta)
    elif phase == Rules.Phase.POINT:
        point_pause_left -= delta
        if point_pause_left <= 0.0:
            rally_number += 1
            _begin_preparation()


func _tick_rally(delta: float) -> void:
    heat_left -= delta
    if heat_left <= 0.0:
        heat_left = HEAT_INTERVAL_SECONDS
        ball.heat_up()
    paddles[0].move_paddle(_arrow_input().y, delta)
    paddles[1].move_paddle(computer.paddle_axis(delta, paddles[1].position.y, ball.position, ball.velocity), delta)
    ball.advance(delta)
    if ball.position.x < Arena.COURT.position.x - Ball.RADIUS:
        _award_point(1)   # ball went past the human's goal
    elif ball.position.x > Arena.COURT.end.x + Ball.RADIUS:
        _award_point(0)   # ball went past the CPU's goal


# ---------------------------------------------------------------- buying powers

func _choose_power(kind: int) -> void:
    if coins[0] < Rules.POWER_PRICES[kind]:
        return
    chosen_power = kind
    picker.hide()
    phase = Rules.Phase.PREPARE
    time_total = prep_seconds
    time_left = prep_seconds
    message_left = 0.0


func _move_cursor(delta: float) -> void:
    var zone: Rect2 = Arena.ZONES[0]
    cursor += _arrow_input().normalized() * PLACEMENT_SPEED * delta
    # Keep the power inside the placement zone, including its far edges.
    cursor = cursor.clamp(zone.position, zone.end - Vector2.ONE)


# The human pressed E / Enter: try to buy and place the chosen power at the cursor.
func _place_chosen_power() -> void:
    var problem := _buy(0, chosen_power, cursor, deflector_upward)
    message = ("%s READY — R TO PLAY" % Rules.POWER_NAMES[chosen_power]) if problem.is_empty() else problem
    message_left = MESSAGE_SECONDS


# The CPU decided before the rally what to buy; its power appears when the rally starts.
# If the spot is taken, it silently buys nothing.
func _place_computer_power() -> void:
    if not computer_plan.is_empty():
        _buy(1, computer_plan["kind"], computer_plan["position"], computer_plan["upward"])


# Spend coins and put a power on the court. Used by both the human and the CPU.
# Returns "" on success, or the reason the purchase is not allowed (nothing changes).
# Affordability and zone limits are already guaranteed by the callers.
func _buy(player: int, kind: int, at: Vector2, upward: bool) -> String:
    if has_bought[player]:
        return "ONE POWER PER RALLY"
    if not position_clear(at):
        return "MOVE AWAY FROM OBSTACLE"
    var power := _make_power(player, kind, upward)
    power.position = at
    add_child(power)
    obstacles.append(power)
    has_bought[player] = true
    coins[player] -= Rules.POWER_PRICES[kind]
    return ""


func _make_power(player: int, kind: int, upward: bool) -> Obstacle:
    var power: Obstacle
    if kind == Rules.Power.DEFLECTOR:
        var deflector := Deflector.new()
        deflector.output_direction = Deflector.aim(player, upward)
        power = deflector
    elif kind == Rules.Power.SPRING:
        power = Spring.new()
    else:
        var portal := Portal.new()
        portal.exit_position = Arena.CENTER   # the player places the entrance; the exit is always the court centre
        power = portal
    power.player = player
    power.tint = Ui.POWER_COLORS[kind] if kind == Rules.Power.PORTAL else Ui.PLAYER_COLORS[player]
    return power


# True if `at` is far enough from every power already on the court.
func position_clear(at: Vector2) -> bool:
    return obstacles.all(func(obstacle): return at.distance_to(obstacle.position) >= MIN_CLEARANCE)


func _clear_obstacles() -> void:
    for obstacle in obstacles:
        obstacle.queue_free()
    obstacles.clear()


# ---------------------------------------------------------------- ball contact

func _on_paddle_hit(player: int) -> void:
    hits[player] += 1
    # Every 3rd return by the same player in one rally earns a bonus coin.
    if hits[player] % Rules.RETURNS_PER_BONUS == 0:
        coins[player] = mini(coins[player] + 1, Rules.MAX_COINS)


# ---------------------------------------------------------------- layout

func _reset_positions() -> void:
    cursor = Arena.ZONES[0].get_center()
    for player in 2:
        paddles[player].position = Vector2(Arena.PADDLE_X[player], Arena.CENTER.y)
    ball.position = Arena.CENTER
    ball.reset_ball()
    ball.show()

extends Node2D

# Draws the stadium, the court, the placement zones and the power preview,
# and owns the invisible top and bottom walls the ball bounces off.
# The window is always 1280 x 800 (project.godot keeps that shape), so the layout never changes.

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")
const Deflector = preload("res://deflector.gd")
const Portal = preload("res://portal.gd")

const STADIUM: Texture2D = preload("res://assets/neon_stadium.png")
const COURT_SKIN: Texture2D = preload("res://assets/neon_court.png")

const VIEW := Vector2(1280.0, 800.0)
const COURT := Rect2(72.0, 102.0, 1136.0, 600.0)
const CENTER := Vector2(640.0, 402.0)                    # the middle of the court
const PADDLE_X := [106.0, 1174.0]                        # [human, CPU]
const ZONES := [Rect2(156.0, 152.0, 434.0, 500.0),       # where [human, CPU] may place powers
        Rect2(690.0, 152.0, 434.0, 500.0)]
const ZONE_FILLS := [Color(Color("#53b4ff"), 0.105), Color(Color("#ff986b"), 0.075)]
const EDGE := Color("#365374")

@onready var game = get_parent()   # the Match node; this script only reads its variables


func _ready() -> void:
    for y in [COURT.position.y - 20.0, COURT.end.y + 20.0]:
        var shape := RectangleShape2D.new()
        shape.size = Vector2(COURT.size.x + 80.0, 40.0)
        var collider := CollisionShape2D.new()
        collider.shape = shape
        var wall := StaticBody2D.new()
        wall.add_child(collider)
        wall.position = Vector2(CENTER.x, y)
        add_child(wall)


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    _draw_background()
    _draw_court()
    _draw_court_lines()
    if game.obstacles.any(func(obstacle): return obstacle is Portal):
        _draw_portal_exit()
    if game.phase == Rules.Phase.PREPARE and not game.has_bought[0]:
        _draw_preview()


func _draw_background() -> void:
    draw_texture_rect(STADIUM, Rect2(Vector2.ZERO, VIEW), false)
    # Dark overlay so the gameplay stands apart from the scenery.
    draw_rect(Rect2(Vector2.ZERO, VIEW), Color("#030815", 0.63))
    draw_rect(Rect2(0.0, 0.0, VIEW.x, 8.0), Color("#287aaa", 0.20))
    draw_rect(Rect2(0.0, VIEW.y - 8.0, VIEW.x, 8.0), Color("#287aaa", 0.10))


func _draw_court() -> void:
    draw_rect(COURT.grow(15.0), Color("#142449", 0.23))
    draw_rect(COURT.grow(10.0), Color("#101c32"))
    draw_rect(COURT.grow(5.0), Color("#1b3048"))
    draw_texture_rect(COURT_SKIN, COURT, false)
    draw_rect(COURT, Color("#030915", 0.42))   # keeps the court quiet behind the ball
    # While placing powers, show where each player may put theirs.
    if game.phase == Rules.Phase.PREPARE:
        for side in 2:
            draw_rect(ZONES[side], ZONE_FILLS[side])
            draw_rect(ZONES[side], Color(Ui.PLAYER_COLORS[side], 0.54), false, 2.0)


func _draw_court_lines() -> void:
    draw_dashed_line(Vector2(CENTER.x, COURT.position.y), Vector2(CENTER.x, COURT.end.y), Color("#67829e", 0.28), 2.0, 13.0)
    draw_arc(CENTER, 61.0, 0.0, TAU, 76, Color("#6b8ca9", 0.24), 2.0, true)
    draw_arc(CENTER, 17.0, 0.0, TAU, 52, Color("#6b8ca9", 0.22), 2.0, true)
    draw_rect(COURT.grow(6.0), Color("#336083", 0.22), false, 3.0)
    draw_rect(COURT, Color(EDGE, 0.55), false, 2.0)
    # The top and bottom edges glow warmer as the match gets closer to the end.
    var intensity := minf(float(game.scores[0] + game.scores[1]) / float(Rules.WIN_SCORE * 2 - 1), 1.0)
    var edge := Color(Color("#57abed").lerp(Color("#ffae7b"), intensity * 0.55), 0.28)
    draw_line(COURT.position, Vector2(COURT.end.x, COURT.position.y), edge, 3.0)
    draw_line(Vector2(COURT.position.x, COURT.end.y), COURT.end, edge, 3.0)
    # Each player's goal line.
    for side in 2:
        var goal_x := COURT.position.x if side == 0 else COURT.end.x
        draw_line(Vector2(goal_x, CENTER.y - 75.0), Vector2(goal_x, CENTER.y + 75.0), Color(Ui.PLAYER_COLORS[side], 0.56), 4.0, true)
        draw_circle(Vector2(goal_x, CENTER.y), 12.0, Color(Ui.PLAYER_COLORS[side], 0.08))


# A quiet marker at the court centre showing where portals send the ball.
func _draw_portal_exit() -> void:
    draw_circle(CENTER, 32.0, Color("#b58aff", 0.05))
    draw_arc(CENTER, 25.0, 0.0, TAU, 48, Color("#bd9bff", 0.31), 3.0, true)
    draw_circle(CENTER, 11.0, Color("#bb8cff", 0.09))


# The human's power at the cursor. Red when it is too close to another power.
func _draw_preview() -> void:
    var at: Vector2 = game.cursor
    var tint: Color = Ui.BLUE if game.position_clear(at) else Ui.WARNING
    draw_circle(at, 36.0, Color(tint, 0.10))
    for k in 4:
        var direction := Vector2.RIGHT.rotated(k * PI * 0.5)
        draw_line(at + direction * 40.0, at + direction * 48.0, Color(tint, 0.77), 2.5, true)
    draw_arc(at, 32.0, 0.0, TAU, 48, Color(tint, 0.72), 2.0, true)
    if game.chosen_power == Rules.Power.DEFLECTOR:
        var tangent := Deflector.aim(0, game.deflector_upward).orthogonal()
        draw_line(at - tangent * 29.0, at + tangent * 29.0, Color(tint, 0.25), 17.0, true)
        draw_line(at - tangent * 29.0, at + tangent * 29.0, tint, 9.0, true)
    elif game.chosen_power == Rules.Power.SPRING:
        draw_polyline(Ui.coil_points(at, 17.0, 13.0), tint, 5.0, true)
    else:
        draw_arc(at, 20.0, 0.0, TAU, 42, Ui.PURPLE, 6.0, true)
        draw_circle(at, 8.0, Color(Ui.PURPLE, 0.55))

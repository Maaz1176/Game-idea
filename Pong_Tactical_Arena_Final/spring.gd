extends "res://obstacle.gd"

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")

# Spring: stays on the court for the whole rally. Every hit speeds the ball up
# and launches it toward the spring owner's opponent.

const RADIUS := 18.0


func _ready() -> void:
    super()
    var shape := CircleShape2D.new()
    shape.radius = RADIUS
    add_collider(shape)


func launch_toward_opponent(incoming_velocity: Vector2) -> Vector2:
    # The human owns the left side (+X attacks the CPU); the CPU owns the right
    # side (-X attacks the human). Never bounce back toward the owner.
    var horizontal := Rules.attack_direction(player)
    # Keep some of the incoming up/down motion so shots can still be angled,
    # while making sure the ball mostly travels sideways.
    var vertical_slope: float = clampf(incoming_velocity.y / maxf(absf(incoming_velocity.x), 150.0), -0.75, 0.75)
    return Vector2(horizontal, vertical_slope).normalized()


func _draw() -> void:
    draw_circle(Vector2.ZERO, 28.0, Color(tint, 0.055))
    draw_arc(Vector2.ZERO, 29.0, -PI * 0.6, PI * 0.6, 33, Color(tint, 0.15), 2.0, true)
    draw_circle(Vector2.ZERO, 22.0, Color("#111d31"))
    draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 49, Color(tint, 0.85), 4.0, true)
    var coil := Ui.coil_points(Vector2.ZERO, 15.0, 11.0)
    draw_polyline(coil, Color(tint, 0.22), 10.0, true)
    draw_polyline(coil, tint, 5.0, true)
    draw_circle(Vector2(-14.0, -11.0), 3.1, Color("#ffffff", 0.85))
    draw_circle(Vector2(15.0, -11.0), 3.1, Color("#ffffff", 0.85))

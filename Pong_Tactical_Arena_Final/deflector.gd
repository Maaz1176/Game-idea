extends "res://obstacle.gd"

const Rules = preload("res://game_rules.gd")

# Deflector: a short bar that redirects the ball toward its owner's opponent.
# Q flips it between aiming up and aiming down.

var output_direction := Vector2.RIGHT   # where the deflector sends the ball
var hit_count := 0


# The direction a deflector sends the ball: always toward the opponent, angled up or down.
static func aim(owner_player: int, upward: bool) -> Vector2:
    var vertical := -0.76 if upward else 0.76
    return Vector2(Rules.attack_direction(owner_player), vertical).normalized()


func _ready() -> void:
    super()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(11.0, 60.0)
    add_collider(shape, output_direction.angle())


# Keep the chosen left/right direction but vary the outgoing angle a little.
# A fixed outgoing angle made some wall-and-deflector routes repeat forever.
func redirect(incoming_velocity: Vector2, contact_point: Vector2) -> Vector2:
    hit_count += 1
    var horizontal := signf(output_direction.x)
    var aim_slope: float = output_direction.y / maxf(absf(output_direction.x), 0.001)
    var tangent: Vector2 = output_direction.orthogonal()
    var contact_offset: float = clampf((contact_point - position).dot(tangent) / 27.0, -1.0, 1.0)
    var incoming_slope: float = clampf(incoming_velocity.y / maxf(absf(incoming_velocity.x), 150.0), -1.0, 1.0)
    # A small per-hit wobble breaks a perfect repeat even if the ball hits the same spot.
    var wobble: float = sin(float(hit_count) * 2.39996) * 0.17
    var outgoing_slope: float = clampf(aim_slope + contact_offset * 0.23 + incoming_slope * 0.12 + wobble, -1.25, 1.25)
    return Vector2(horizontal, outgoing_slope).normalized()


func _draw() -> void:
    var tangent: Vector2 = output_direction.orthogonal()
    draw_line(-tangent * 32.0, tangent * 32.0, Color(tint, 0.10), 21.0, true)
    draw_line(-tangent * 29.0, tangent * 29.0, Color("#07162a"), 14.0, true)
    draw_line(-tangent * 29.0, tangent * 29.0, tint, 9.0, true)
    draw_line(-tangent * 27.0, tangent * 27.0, Color("#f1f9ff", 0.8), 2.0, true)
    for i in range(3):
        var point: Vector2 = tangent * (-21.0 + float(i) * 21.0)
        draw_circle(point, 2.8, Color("#082544"))
        draw_circle(point, 1.4, Color("#ffffff", 0.87))
    # A small arrow shows which way the ball will be sent.
    var direction: Vector2 = output_direction.normalized()
    draw_line(direction * 16.0 - direction.orthogonal() * 4.0, direction * 23.0, Color(tint, 0.8), 2.0, true)
    draw_line(direction * 16.0 + direction.orthogonal() * 4.0, direction * 23.0, Color(tint, 0.8), 2.0, true)

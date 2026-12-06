extends "res://obstacle.gd"

# Portal: the owner places one entrance. A ball that enters comes out of the
# fixed exit at the court centre, heading toward the owner's opponent.

const RADIUS := 20.0
const PORTAL_LAYER := 2   # physics layer 2 is only for portals (see ball.gd)

var exit_position := Vector2.ZERO


func _ready() -> void:
    super()
    # Portals live on their own layer so the ball can ignore portals for a moment
    # right after a warp, without ignoring every other obstacle too.
    collision_layer = PORTAL_LAYER
    collision_mask = 0
    var shape := CircleShape2D.new()
    shape.radius = RADIUS
    add_collider(shape)


func _draw() -> void:
    draw_circle(Vector2.ZERO, 31.5, Color(tint, 0.06))
    draw_circle(Vector2.ZERO, 23.0, Color("#0a1531"))
    draw_arc(Vector2.ZERO, 31.0, 0.0, PI * 1.45, 49, Color(tint, 0.32), 2.6, true)
    for i in range(6):
        var begin: float = float(i) * TAU / 6.0
        draw_arc(Vector2.ZERO, 24.0, begin, begin + 0.62, 12, Color("#d9b8ff", 0.38), 4.0, true)
    draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 46, Color(tint, 0.86), 3.0, true)
    draw_circle(Vector2.ZERO, 13.0, Color(tint, 0.33))
    draw_circle(Vector2.ZERO, 7.0, Color("#e7d5ff", 0.78))
    for j in range(4):
        draw_circle(Vector2.RIGHT.rotated(float(j) * PI * 0.5) * 31.0, 2.3, Color("#f1dbff", 0.36))

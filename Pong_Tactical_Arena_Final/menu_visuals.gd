extends Node2D

# Decorative title-screen artwork; drawn BEHIND the menu buttons only.

const Ui = preload("res://ui_kit.gd")

const GREEN := Color("#6bf3c7")


func _draw() -> void:
    var screen := get_viewport_rect().size
    var cx := screen.x * 0.5
    var cy := screen.y * 0.5
    # Blue rings on the left, orange on the right.
    for side in 2:
        var tint: Color = Ui.PLAYER_COLORS[side]
        var ring_center := Vector2(screen.x * (0.12 if side == 0 else 0.88), cy)
        for ring in 3:
            draw_arc(ring_center, 158.0 + ring * 28.0, -PI * 0.5, PI * 1.15, 70, Color(tint, 0.15 - ring * 0.035), 3.0, true)
    # Two guide lines above and below the central menu card.
    draw_line(Vector2(cx - 370.0, cy - 245.0), Vector2(cx + 370.0, cy - 245.0), Color(GREEN, 0.24), 2.0)
    draw_line(Vector2(cx - 370.0, cy + 240.0), Vector2(cx + 370.0, cy + 240.0), Color(GREEN, 0.24), 2.0)

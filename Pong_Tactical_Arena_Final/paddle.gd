extends StaticBody2D

# A paddle. The human's is moved with W/S or Up/Down, the CPU's by computer.gd.

const Arena = preload("res://arena.gd")

const SIZE := Vector2(16.0, 94.0)
const SPEED := 465.0

var player := 0             # 0 = human (left), 1 = CPU (right)
var tint := Color.WHITE


func _ready() -> void:
    var shape := RectangleShape2D.new()
    shape.size = SIZE
    var collider := CollisionShape2D.new()
    collider.shape = shape
    add_child(collider)


# axis: -1 = up, +1 = down, 0 = stay. The paddle stops at the top and bottom of the court.
func move_paddle(axis: float, delta: float) -> void:
    var half := SIZE.y * 0.5
    position.y = clampf(position.y + axis * SPEED * delta, Arena.COURT.position.y + half, Arena.COURT.end.y - half)


func _draw() -> void:
    draw_rect(Rect2(-SIZE * 0.5 - Vector2(9.0, 12.0), SIZE + Vector2(18.0, 24.0)), Color(tint, 0.055))
    draw_rect(Rect2(-SIZE * 0.5 - Vector2(4.0, 5.0), SIZE + Vector2(8.0, 10.0)), Color("#020815", 0.94))
    draw_rect(Rect2(-SIZE * 0.5 - Vector2(1.5, 1.5), SIZE + Vector2(3.0, 3.0)), tint)
    draw_rect(Rect2(-SIZE * 0.5 + Vector2(3.0, 3.0), SIZE - Vector2(6.0, 6.0)), Color("#f9feff", 0.99))
    draw_line(Vector2(-SIZE.x * 0.5 - 3.0, -SIZE.y * 0.5 + 4.0), Vector2(-SIZE.x * 0.5 - 3.0, SIZE.y * 0.5 - 4.0), Color(tint, 0.72), 2.5, true)

extends StaticBody2D

const SIZE := Vector2(16.0, 94.0)
const SPEED := 465.0

var player := 0
var tint := Color.WHITE


func _ready() -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = SIZE
	collider.shape = shape
	add_child(collider)


func move_paddle(axis: float, court: Rect2, delta: float) -> void:
	var margin := SIZE.y * 0.5
	position.y = clampf(position.y + axis * SPEED * delta, court.position.y + margin, court.end.y - margin)


func _draw() -> void:
	draw_rect(Rect2(-SIZE * 0.5, SIZE), tint)
	draw_rect(Rect2(-3, -SIZE.y * 0.5 + 6, 6, SIZE.y - 12), tint.lightened(0.27))

extends StaticBody2D

const IDLE_OPACITY := 0.5

var player := 0
var output_direction := Vector2.RIGHT
var tint := Color.WHITE
var hit_blink: Tween


func _ready() -> void:
	self_modulate.a = IDLE_OPACITY
	var shape := RectangleShape2D.new()
	shape.size = Vector2(11.0, 60.0)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.rotation = output_direction.angle()
	add_child(collider)


func blink() -> void:
	if hit_blink != null and hit_blink.is_valid():
		hit_blink.kill()
	self_modulate.a = 1.0
	hit_blink = create_tween()
	hit_blink.tween_interval(0.06)
	hit_blink.tween_property(self, "self_modulate:a", IDLE_OPACITY, 0.07)
	hit_blink.tween_property(self, "self_modulate:a", 1.0, 0.05)
	hit_blink.tween_property(self, "self_modulate:a", IDLE_OPACITY, 0.12)


func _draw() -> void:
	var tangent := output_direction.orthogonal()
	draw_line(-tangent * 29, tangent * 29, tint, 9.0, true)

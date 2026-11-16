extends CharacterBody2D

const Paddle = preload("res://paddle.gd")
const Deflector = preload("res://deflector.gd")

signal redirected

const RADIUS := 8.0
const SERVE_SPEED := 530.0
const MAX_SPEED := 1050.0

var last_direction := Vector2.RIGHT


func _ready() -> void:
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = RADIUS
	collider.shape = shape
	add_child(collider)


func serve(side: int) -> void:
	velocity = Vector2(side * SERVE_SPEED, 0)


func advance(delta: float) -> void:
	var remaining := delta
	# Sweep the circle and reuse the fraction of the step left after contact.
	for contact in range(5):
		var motion := velocity * remaining
		if motion.length_squared() < 0.0001:
			break
		var collision := move_and_collide(motion)
		if collision == null:
			break

		remaining *= clampf(1.0 - collision.get_travel().length() / motion.length(), 0.0, 1.0)
		var speed := velocity.length()
		var body := collision.get_collider()
		if body is Paddle:
			var offset := clampf((position.y - body.position.y) / (Paddle.SIZE.y * 0.5), -1.0, 1.0)
			var side := 1.0 if body.player == 0 else -1.0
			velocity = Vector2.from_angle(offset * 0.95) * minf(speed + 65.0, MAX_SPEED)
			velocity.x *= side
			position.x = body.position.x + side * (Paddle.SIZE.x * 0.5 + RADIUS + 0.5)
		elif body is Deflector:
			velocity = body.output_direction * speed
			# Set the ball just outside the outgoing side, keeping its hit offset.
			var tangent: Vector2 = body.output_direction.orthogonal()
			var hit_offset := clampf((position - body.position).dot(tangent), -30.0, 30.0)
			position = body.position + tangent * hit_offset + body.output_direction * (RADIUS + 6.5)
			body.blink()
			redirected.emit()
		else:
			velocity = velocity.bounce(collision.get_normal())
			position += collision.get_normal() * 0.2

	last_direction = velocity.normalized()
	queue_redraw()


func _draw() -> void:
	if velocity.length_squared() > 0.0:
		draw_line(-last_direction * 25, -last_direction * 5, Color("#7f96a9"), 3.0, true)
	draw_circle(Vector2.ZERO, RADIUS + 3, Color("#223547", 0.13), true, -1, true)
	draw_circle(Vector2.ZERO, RADIUS, Color("#1d2b3b"), true, -1, true)

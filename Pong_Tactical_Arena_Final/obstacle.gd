extends StaticBody2D

# Shared code for the three powers placed on the court: Deflector, Spring and
# Portal. Each of them `extends "res://obstacle.gd"` and only adds what makes
# it different (its shape, how it redirects the ball, and how it looks).

const IDLE_OPACITY := 0.5    # powers are drawn half-transparent so the ball stays easy to see

var player := 0              # owner: 0 = human (left side), 1 = CPU (right side)
var tint := Color.WHITE


func _ready() -> void:
    self_modulate.a = IDLE_OPACITY


func add_collider(shape: Shape2D, angle: float = 0.0) -> void:
    var collider := CollisionShape2D.new()
    collider.shape = shape
    collider.rotation = angle
    add_child(collider)

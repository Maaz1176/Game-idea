extends Node2D

const SIDE_MARGIN := 28.0
const COURT_TOP := 111.0
const FOOTER_HEIGHT := 70.0
const PADDLE_INSET := 34.0
const BOARD_CLEARANCE := 50.0
const PLAYER_COLORS = [Color("#1466ac"), Color("#ad471e")]
const PLACEMENT_COLORS = [Color("#ebf4fd"), Color("#fcf0e8")]
const FIELD := Color("#ffffff")
const EDGE := Color("#a3b1bf")

var court := Rect2()
var top_wall: StaticBody2D
var bottom_wall: StaticBody2D
var planning := true
var serve_side := 1
var preview_visible := false
var preview_position := Vector2.ZERO
var preview_upward := true
var preview_affordable := true


func _ready() -> void:
	top_wall = _make_wall()
	bottom_wall = _make_wall()


func set_layout(view_size: Vector2) -> void:
	court = Rect2(
		SIDE_MARGIN, COURT_TOP,
		view_size.x - 2.0 * SIDE_MARGIN, view_size.y - COURT_TOP - FOOTER_HEIGHT
	)
	var wall_size := Vector2(court.size.x + 80.0, 40.0)
	_resize_wall(top_wall, court.position.y - 20.0, wall_size)
	_resize_wall(bottom_wall, court.end.y + 20.0, wall_size)
	queue_redraw()


func placement_area(player: int) -> Rect2:
	var center := court.get_center().x
	var left := court.position.x + PADDLE_INSET + BOARD_CLEARANCE
	var right := center - BOARD_CLEARANCE
	if player == 1:
		left = center + BOARD_CLEARANCE
		right = court.end.x - PADDLE_INSET - BOARD_CLEARANCE
	return Rect2(
		left, court.position.y + BOARD_CLEARANCE,
		right - left, court.size.y - BOARD_CLEARANCE * 2.0
	)


func _make_wall() -> StaticBody2D:
	var wall := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	collider.shape = RectangleShape2D.new()
	wall.add_child(collider)
	add_child(wall)
	return wall


func _resize_wall(wall: StaticBody2D, y: float, wall_size: Vector2) -> void:
	var collider := wall.get_child(0) as CollisionShape2D
	var shape := collider.shape as RectangleShape2D
	shape.size = wall_size
	wall.position = Vector2(court.get_center().x, y)


static func deflector_direction(player: int, upward: bool) -> Vector2:
	return Vector2(1 if player == 0 else -1, -0.76 if upward else 0.76).normalized()


func _draw() -> void:
	var serve := court.get_center()
	draw_rect(court, FIELD)
	if planning:
		for player in range(2):
			var zone := placement_area(player)
			draw_rect(zone, PLACEMENT_COLORS[player])
			draw_rect(zone, Color(PLAYER_COLORS[player], 0.44), false, 1.0)

	var center_top := Vector2(serve.x, court.position.y)
	var center_bottom := Vector2(serve.x, court.end.y)
	draw_dashed_line(center_top, center_bottom, EDGE, 1.25, 8.0, true, true)
	draw_arc(serve, 45.0, 0, TAU, 64, EDGE, 1.5, true)
	draw_rect(court, EDGE, false, 1.5)

	for player in range(2):
		var goal_x := court.position.x if player == 0 else court.end.x
		draw_line(Vector2(goal_x, serve.y - 55), Vector2(goal_x, serve.y + 55), PLAYER_COLORS[player], 3.0)

	if not planning:
		return

	var serve_start := serve + Vector2(14 * serve_side, 0)
	var serve_end := serve + Vector2((court.size.x * 0.5 - PADDLE_INSET - 20) * serve_side, 0)
	draw_dashed_line(serve_start, serve_end, Color("#788a9c"), 1.0, 8.0, true, true)
	if preview_visible:
		var color: Color = PLAYER_COLORS[0] if preview_affordable else Color("#677483")
		var tangent := deflector_direction(0, preview_upward).orthogonal()
		draw_circle(preview_position, 25.0, FIELD, true, -1, true)
		draw_arc(preview_position, 25.0, 0, TAU, 48, Color(color, 0.42), 1.35, true)
		draw_line(preview_position - tangent * 20, preview_position + tangent * 20, Color(color, 0.5), 4.0, true)

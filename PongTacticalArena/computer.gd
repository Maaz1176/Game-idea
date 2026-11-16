extends RefCounted

const REACTION_TIME := 0.32
const PADDLE_EFFORT := 0.62

var random := RandomNumberGenerator.new()
var target_y := 0.0
var reaction_left := 0.0
var aim_offset := 0.0


func plan_board(serve_side: int, coins: int, price: int) -> Dictionary:
	if coins < price:
		return {}

	# A straight serve toward this side makes a board more useful.
	var buy_chance := 0.80 if serve_side == 1 else 0.46
	if coins == price:
		buy_chance *= 0.80
	if random.randf() >= buy_chance:
		return {}

	var placement := Vector2(random.randf_range(0.20, 0.80), 0.5)
	if serve_side == -1:
		placement.y = random.randf_range(0.22, 0.78)
	return {"placement": placement, "upward": random.randf() < placement.y}


func begin_rally(center_y: float) -> void:
	target_y = center_y
	reaction_left = 0.0
	aim_offset = random.randf_range(17.0, 34.0) * (-1.0 if random.randf() < 0.5 else 1.0)


func paddle_axis(delta: float, court: Rect2, paddle: Vector2, ball: Vector2, velocity: Vector2, radius: float) -> float:
	reaction_left -= delta
	if reaction_left <= 0.0:
		reaction_left = REACTION_TIME
		var center := court.get_center()
		target_y = center.y
		# Give the player room to place shots before the CPU starts tracking.
		if velocity.x > 0.0 and ball.x >= center.x and ball.x < paddle.x:
			var time_to_paddle := (paddle.x - ball.x) / velocity.x
			var top := court.position.y + radius
			var height := court.size.y - 2.0 * radius
			var travel := fposmod(ball.y + velocity.y * time_to_paddle - top, 2.0 * height)
			target_y = top + minf(travel, 2.0 * height - travel) + aim_offset
	return clampf((target_y - paddle.y) / 22.0, -1.0, 1.0) * PADDLE_EFFORT

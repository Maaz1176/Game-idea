extends Node2D

const Arena = preload("res://arena.gd")
const Match = preload("res://match.gd")
const INK := Color("#1d2b3b")
const MUTED := Color("#4a5b6d")

@onready var match_game: Match = get_parent()

var font := ThemeDB.fallback_font


func _draw() -> void:
	if match_game == null or match_game.phase == Match.Phase.MENU:
		return

	var court := match_game.arena.court
	var center_x := court.get_center().x
	var footer_y := court.end.y + 40.0
	_score_panel(court.position.x, 0)
	_score_panel(court.end.x - 179.0, 1)

	if match_game.phase == Match.Phase.PREPARE:
		var seconds := ceili(match_game.prep_left)
		_center(center_x, 55.0, "Setup  ·  %ds" % seconds, 27, INK)
		_center(center_x, 84.0, computer_status(), 15, MUTED)

		var controls := "WASD / Arrows  Move    ·    Q  Rotate    ·    E  Place deflector (%d coins)" % Match.BOARD_PRICE
		if match_game.player_placed or not match_game.player_message.is_empty():
			controls = match_game.player_message
		if match_game.computer_revealed:
			controls += "    ·    R  Serve"
		_center(center_x, footer_y, controls, 16, MUTED)
	elif match_game.phase == Match.Phase.RALLY:
		if match_game.redirect_flash > 0.0:
			_center(center_x, 63.0, "Deflected!", 20, Color("#11654a"))
		_center(center_x, footer_y, "W / S or ↑ / ↓  Move paddle", 15, MUTED)


func computer_status() -> String:
	if not match_game.computer_revealed:
		var seconds := ceili(match_game.prep_left - (Match.PREP_SECONDS - Match.REVEAL_SECONDS))
		return "CPU reveals in %ds" % maxi(seconds, 1)
	return "CPU placed a deflector" if match_game.computer_placed else "CPU skipped"


func _score_panel(x: float, player: int) -> void:
	var tint: Color = Arena.PLAYER_COLORS[player]
	var panel := Rect2(x, 27.0, 179.0, 61.0)
	draw_rect(panel, Arena.PLACEMENT_COLORS[player])
	draw_rect(Rect2(x, 27.0, 3.0, 61.0), tint)
	_print(Vector2(x + 15.0, 51.0), "YOU" if player == 0 else "CPU", 14, tint)
	_print(Vector2(x + 15.0, 73.0), "%d coins" % match_game.coins[player], 14, MUTED)
	_center(x + 138.0, 72.0, str(match_game.scores[player]), 34, tint)


func _center(x: float, y: float, text: String, size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_print(Vector2(x - width * 0.5, y), text, size, color)


func _print(at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

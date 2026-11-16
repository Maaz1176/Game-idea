extends Control

signal play_requested

const INK := Color("#192c43")
const MUTED := Color("#53667a")
const BLUE := Color("#1466ac")

@onready var title: Label = %Title
@onready var detail: Label = %Detail
@onready var start_button: Button = %Start
@onready var quit_button: Button = %Quit


func _ready() -> void:
	var card := _surface(Color("#ffffff"), Color("#d6e1ec"), 22)
	card.shadow_color = Color("#172f4a", 0.15)
	card.shadow_size = 15
	card.shadow_offset = Vector2(0, 8)
	%Card.add_theme_stylebox_override("panel", card)
	title.add_theme_color_override("font_color", INK)
	detail.add_theme_color_override("font_color", MUTED)

	_style_button(start_button, BLUE, Color("#0f5490"), Color("#0d477b"), Color.WHITE)
	_style_button(quit_button, Color("#eef3f8"), Color("#e1eaf4"), Color("#d6e2f0"), INK)
	start_button.pressed.connect(func() -> void: play_requested.emit())
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	show_start()


func show_start() -> void:
	title.text = "Pong: Tactical Arena"
	detail.text = "You vs. Computer"
	start_button.text = "Start Game"
	quit_button.hide()
	show()
	start_button.grab_focus()


func show_result(result: String, player_score: int, computer_score: int) -> void:
	title.text = result
	detail.text = "You  %d  –  %d  Computer" % [player_score, computer_score]
	start_button.text = "Restart"
	quit_button.show()
	show()
	start_button.grab_focus()


func _style_button(button: Button, normal: Color, hover: Color, pressed: Color, ink: Color) -> void:
	button.add_theme_stylebox_override("normal", _surface(normal, normal, 11))
	button.add_theme_stylebox_override("hover", _surface(hover, hover, 11))
	button.add_theme_stylebox_override("pressed", _surface(pressed, pressed, 11))
	var focus := _surface(Color.TRANSPARENT, Color("#7ca9ce"), 11)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(property, ink)


func _surface(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

extends Control

# Shown while the game is paused. The node uses "Always" process mode (set in
# match.tscn), so it keeps working while the rest of the game is frozen.
signal resume_requested
signal restart_requested

const Ui = preload("res://ui_kit.gd")

@onready var resume_button: Button = %Resume
@onready var restart_button: Button = %Restart


func _ready() -> void:
    var panel := Ui.box(Color("#0f203b"), Ui.BLUE, 16, 2)
    panel.shadow_color = Color(Ui.BLUE, 0.25)
    panel.shadow_size = 35
    panel.shadow_offset = Vector2(0.0, 8.0)
    %Card.add_theme_stylebox_override("panel", panel)
    %Title.add_theme_color_override("font_color", Ui.INK)
    %Title.add_theme_color_override("font_shadow_color", Color(Ui.BLUE, 0.25))
    %Detail.add_theme_color_override("font_color", Ui.MUTED)
    Ui.style_button(resume_button, Color("#2188ce"), Color("#3ba9e8"), Color("#1767a8"), Ui.INK)
    Ui.style_button(restart_button, Color("#293e5e"), Color("#416083"), Color("#20304a"), Ui.INK)
    resume_button.pressed.connect(resume_requested.emit)
    restart_button.pressed.connect(restart_requested.emit)
    hide()


func _input(event: InputEvent) -> void:
    if visible and Ui.pressed_key(event) == KEY_ESCAPE:
        resume_requested.emit()
        get_viewport().set_input_as_handled()

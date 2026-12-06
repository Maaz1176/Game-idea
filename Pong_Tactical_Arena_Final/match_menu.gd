extends Control

# The title / result menu: shows the rules screen first, then the CPU
# difficulty buttons and ENTER THE ARENA (or REMATCH after a match).

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")
const RulesScreen = preload("res://rules_screen.gd")

signal play_requested

const LEVEL_NAMES := ["NORMAL", "RIVAL", "ACE"]
const LEVEL_COLORS := [Ui.BLUE, Ui.PURPLE, Color("#ffb27b")]

@onready var title: Label = %Title
@onready var detail: Label = %Detail
@onready var start_button: Button = %Start
@onready var quit_button: Button = %Quit
@onready var difficulty_hint: Label = %DifficultyHint
@onready var rules_screen: RulesScreen = $Rules
@onready var level_buttons: Array = [%Normal, %Rival, %Ace]

var difficulty_level := 0   # 0 = Normal, 1 = Rival, 2 = Ace


func _ready() -> void:
    var card := Ui.box(Color("#101e37"), Color("#43d1ff"), 18, 2)
    card.shadow_color = Color(Ui.BLUE, 0.27)
    card.shadow_size = 34
    card.shadow_offset = Vector2(0.0, 9.0)
    %Card.add_theme_stylebox_override("panel", card)
    title.add_theme_color_override("font_color", Ui.INK)
    detail.add_theme_color_override("font_color", Ui.MUTED)
    difficulty_hint.add_theme_color_override("font_color", Ui.MUTED)
    Ui.style_button(start_button, Color("#2188ce"), Color("#3ba9e8"), Color("#1767a8"), Color.WHITE)
    Ui.style_button(quit_button, Color("#253753"), Color("#375274"), Color("#20304a"), Ui.INK)
    for i in level_buttons.size():
        level_buttons[i].pressed.connect(_set_difficulty.bind(i))
    _update_options()
    rules_screen.continue_requested.connect(_show_main_menu)
    start_button.pressed.connect(play_requested.emit)
    quit_button.pressed.connect(get_tree().quit)
    # The game starts on the How to Play screen; the menu card appears after Enter.
    title.text = "PONG  //  TACTICAL ARENA"
    detail.text = "NEON ARENA   •   FIRST TO %d WINS" % Rules.WIN_SCORE
    start_button.text = "ENTER THE ARENA"
    quit_button.hide()
    %Card.hide()
    rules_screen.show()


# While the menu is open, the left/right arrows also change the difficulty.
func _input(event: InputEvent) -> void:
    var key := Ui.pressed_key(event)
    if visible and not rules_screen.visible and (key == KEY_LEFT or key == KEY_RIGHT):
        _set_difficulty(posmod(difficulty_level + (1 if key == KEY_RIGHT else -1), LEVEL_NAMES.size()))
        get_viewport().set_input_as_handled()


func _set_difficulty(index: int) -> void:
    difficulty_level = index
    _update_options()


# The three difficulty buttons: the selected one glows.
func _update_options() -> void:
    for i in level_buttons.size():
        var button: Button = level_buttons[i]
        var accent: Color = LEVEL_COLORS[i]
        var active := i == difficulty_level
        button.text = ("●  " if active else "") + LEVEL_NAMES[i]
        var normal := Ui.box(Color("#1c2a43"), Color("#354760"), 10, 1)
        if active:
            normal = Ui.box(Color(accent, 0.19), accent, 10, 3)
            normal.shadow_color = Color(accent, 0.31)
            normal.shadow_size = 12
        button.add_theme_stylebox_override("normal", normal)
        button.add_theme_stylebox_override("hover", Ui.box(Color(accent, 0.31), accent, 10, 2))
        button.add_theme_stylebox_override("pressed", Ui.box(Color(accent, 0.50), accent, 10, 2))
        button.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, Color("#f4faff"), 10, 2))
        button.add_theme_color_override("font_color", Ui.INK if active else Ui.MUTED)
        for state in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
            button.add_theme_color_override(state, Ui.INK)
    difficulty_hint.text = "SELECTED: %s   •   CLICK A LEVEL OR USE LEFT / RIGHT" % LEVEL_NAMES[difficulty_level]


# The first Enter only closes the instructions. The player then picks
# Normal / Rival / Ace and starts the match from this menu.
func _show_main_menu() -> void:
    rules_screen.hide()
    %Card.show()
    start_button.call_deferred("grab_focus")


func show_result(result: String, player_score: int, computer_score: int) -> void:
    title.text = result
    detail.text = "FINAL SCORE   %d : %d   /   READY FOR ANOTHER?" % [player_score, computer_score]
    start_button.text = "REMATCH"
    quit_button.show()
    %Card.show()
    show()
    start_button.grab_focus()

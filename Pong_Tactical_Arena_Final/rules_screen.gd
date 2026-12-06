extends Control

# Short gameplay instructions only. Press Enter (or the button) to open the title menu.
# Difficulty is selected on that menu, not on this tutorial.
signal continue_requested

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")

const PANEL := Rect2(130.0, 95.0, 1020.0, 610.0)       # the card, centred in the 1280 x 800 window
const BUTTON := Rect2(318.0, 469.0, 384.0, 57.0)       # the continue button, inside the card


func _ready() -> void:
    hide()
    var button := Button.new()
    button.text = "PRESS ENTER TO CONTINUE"
    button.position = PANEL.position + BUTTON.position
    button.size = BUTTON.size
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 18)
    Ui.style_button(button, Color("#12334c"), Color("#14506d"), Color("#0e2a40"), Ui.INK)
    button.pressed.connect(continue_requested.emit)
    add_child(button)


func _input(event: InputEvent) -> void:
    var key := Ui.pressed_key(event)
    if is_visible_in_tree() and (key == KEY_ENTER or key == KEY_KP_ENTER):
        get_viewport().set_input_as_handled()
        continue_requested.emit()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("#020714", 0.94))
    draw_set_transform(PANEL.position)   # everything below is placed relative to the card
    var prices := Rules.POWER_PRICES
    Ui.draw_box(self, Rect2(Vector2.ZERO, PANEL.size), Color("#0e1c34"), Color("#4d9dd7"), 22, 2)
    draw_line(Vector2(24.0, 3.0), Vector2(996.0, 3.0), Color(Ui.BLUE, 0.72), 3.0, true)

    Ui.draw_text(self, Vector2(34.0, 37.0), "HOW TO PLAY", 14, Ui.BLUE)
    Ui.draw_text(self, Vector2(34.0, 82.0), "PONG  //  TACTICAL ARENA", 29, Ui.INK)
    Ui.draw_text(self, Vector2(808.0, 83.0), "FIRST TO %d WINS" % Rules.WIN_SCORE, 15, Ui.GOLD)
    Ui.draw_text(self, Vector2(35.0, 112.0), "Score %d points to win. A power can help, but you can always skip it." % Rules.WIN_SCORE, 15, Ui.MUTED)

    # Three quick instruction cards instead of a wall of rules.
    _instruction_card(32.0, "01", "CHOOSE", ["Click or press 1 / 2 / 3", "Deflector %d  •  Spring %d" % [prices[0], prices[1]], "Portal %d  •  Or skip" % prices[2]], Ui.BLUE)
    _instruction_card(352.0, "02", "PLACE", ["Arrows / WASD to move", "E / Enter to place & buy", "Q rotates Deflector"], Ui.PURPLE)
    _instruction_card(672.0, "03", "PLAY", ["R starts / skips setup", "W/S or arrows: paddle", "Esc: pause"], Ui.GOLD)

    # Four bite-size facts about coins.
    Ui.draw_box(self, Rect2(32.0, 335.0, 956.0, 119.0), Color("#142741"), Color("#385574"), 13, 1)
    Ui.draw_text(self, Vector2(52.0, 356.0), "COINS  //  HOW TO EARN THEM", 14, Ui.GOLD)
    _coin_fact(51.0, "MATCH START", "%d COINS EACH" % Rules.STARTING_COINS)
    _coin_fact(279.0, "YOU SCORE", "YOU +%d / CPU +%d" % [Rules.SCORER_REWARD, Rules.OTHER_REWARD])
    _coin_fact(507.0, "CPU SCORES", "CPU +%d / YOU +%d" % [Rules.SCORER_REWARD, Rules.OTHER_REWARD])
    _coin_fact(735.0, "EVERY %d PADDLE HITS" % Rules.RETURNS_PER_BONUS, "+1 COIN")
    Ui.draw_text(self, Vector2(53.0, 443.0), "Choosing is free. Pay only when you place a power. Unused coins carry over (max %d)." % Rules.MAX_COINS, 13, Ui.MUTED)

    Ui.draw_centered_text(self, 510.0, 565.0, "Choose a power or press R to skip. Keep the ball out of your goal!", 14, Ui.MUTED)


func _coin_fact(x: float, heading: String, value: String) -> void:
    Ui.draw_box(self, Rect2(x, 365.0, 216.0, 58.0), Color("#112239"), Color("#365676"), 8, 1)
    Ui.draw_text(self, Vector2(x + 13.0, 382.0), heading, 11, Ui.MUTED)
    Ui.draw_text(self, Vector2(x + 13.0, 407.0), value, 15, Ui.GOLD)


func _instruction_card(x: float, number: String, heading: String, lines: Array, accent: Color) -> void:
    Ui.draw_box(self, Rect2(x, 132.0, 316.0, 192.0), Color("#142640"), Color(accent, 0.48), 14, 1)
    Ui.draw_box(self, Rect2(x + 17.0, 151.0, 46.0, 42.0), Color(accent, 0.12), Color(accent, 0.58), 10, 1)
    Ui.draw_centered_text(self, x + 40.0, 179.0, number, 16, accent)
    Ui.draw_text(self, Vector2(x + 76.0, 180.0), heading, 18, Ui.INK)
    draw_line(Vector2(x + 20.0, 200.0), Vector2(x + 294.0, 200.0), Color(accent, 0.19), 1.0)
    for i in lines.size():
        Ui.draw_text(self, Vector2(x + 22.0, 232.0 + i * 29.0), lines[i], 14, Ui.INK if i == 0 else Ui.MUTED)

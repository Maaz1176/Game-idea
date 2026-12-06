extends Control

# The "CHOOSE YOUR POWER" overlay shown at the start of every rally: three
# clickable cards. Choosing is free; the match only charges when you place.
signal selected(kind: int)

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")

const CENTER_X := 640.0                      # the window is always 1280 x 800
const PANEL := Rect2(165.0, 212.0, 950.0, 476.0)
const CARD_SIZE := Vector2(258.0, 184.0)
const CARD_LEFT := 231.0
const CARD_GAP := 22.0
const CARD_TOP := 416.0

var coins := Rules.STARTING_COINS   # the human's balance, to grey out unaffordable cards
var hover_index := -1


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hide()


func show_choices(balance: int) -> void:
    coins = balance
    hover_index = -1
    show()
    queue_redraw()


func _can_afford(kind: int) -> bool:
    return coins >= Rules.POWER_PRICES[kind]


func _card_rect(kind: int) -> Rect2:
    return Rect2(Vector2(CARD_LEFT + (CARD_SIZE.x + CARD_GAP) * kind, CARD_TOP), CARD_SIZE)


# The affordable card under the mouse, or -1.
func _card_at(at: Vector2) -> int:
    for kind in 3:
        if _can_afford(kind) and _card_rect(kind).has_point(at):
            return kind
    return -1


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        hover_index = _card_at(event.position)
        queue_redraw()
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var kind := _card_at(event.position)
        if kind >= 0:
            selected.emit(kind)
            accept_event()


func _draw() -> void:
    draw_rect(Rect2(0.0, 144.0, 1280.0, 656.0), Color("#030818", 0.84))
    Ui.draw_box(self, PANEL.grow(5.0), Color("#0b1630"), Color("#233f61"), 23, 2)
    Ui.draw_box(self, PANEL, Color("#111e37"), Color("#446d94"), 20, 2)
    draw_line(PANEL.position + Vector2(28.0, 3.0), Vector2(PANEL.end.x - 28.0, PANEL.position.y + 3.0), Color(Ui.BLUE, 0.74), 3.0)
    Ui.draw_centered_text(self, CENTER_X, PANEL.position.y + 67.0, "CHOOSE YOUR POWER", 27, Color("#f5faff"))
    Ui.draw_centered_text(self, CENTER_X, PANEL.position.y + 97.0, "PICK ONE, OR SKIP THIS RALLY", 13, Color("#74a7d2"))
    var coin_line := "● %d COINS     YOU SCORE +%d     CPU SCORES +%d     %d HITS +1" % [coins, Rules.SCORER_REWARD, Rules.OTHER_REWARD, Rules.RETURNS_PER_BONUS]
    Ui.draw_centered_text(self, CENTER_X, PANEL.position.y + 129.0, coin_line, 13, Color("#ffd792"))
    for kind in 3:
        _draw_card(kind)
    Ui.draw_centered_text(self, CENTER_X, PANEL.end.y - 23.0, "MOUSE / 1–3 CHOOSE     •     R SKIP & PLAY (NO COST)", 13, Color("#9dbddd"))


func _draw_card(kind: int) -> void:
    var rect := _card_rect(kind)
    var active := _can_afford(kind)
    var hovering := hover_index == kind
    var tint: Color = Ui.POWER_COLORS[kind] if active else Color("#46586d")
    var fill := Color("#141f32")
    if hovering:
        fill = Color("#203954")
    elif active:
        fill = Color("#1b2c47")
    Ui.draw_box(self, rect, fill, tint if hovering else Color(tint, 0.46), 18, 3 if hovering else 2)
    draw_line(rect.position + Vector2(13.0, 18.0), Vector2(rect.end.x - 13.0, rect.position.y + 18.0), Color(tint, 0.36), 2.0, true)
    # The icon sits in a ring, clear of the top rule and the text.
    var icon := rect.position + Vector2(rect.size.x * 0.5, 72.0)
    draw_arc(icon, 39.0, -PI * 0.5, PI * 0.95, 32, Color(tint, 0.42 if active else 0.12), 2.0, true)
    draw_circle(icon, 32.0, Color(tint, 0.12))
    draw_circle(icon, 26.0, Color("#10203a"))
    Ui.draw_power_icon(self, kind, icon, tint)
    var cx := rect.get_center().x
    Ui.draw_centered_text(self, cx, rect.end.y - 42.0, Rules.POWER_NAMES[kind], 16, tint if active else Color("#71849a"))
    Ui.draw_centered_text(self, cx, rect.end.y - 16.0, "● %d" % Rules.POWER_PRICES[kind], 14, Color("#f6d18d") if active else Color("#69788a"))
    if hovering:
        draw_line(Vector2(rect.position.x + 18.0, rect.end.y - 6.0), Vector2(rect.end.x - 18.0, rect.end.y - 6.0), Color(tint, 0.82), 3.0, true)

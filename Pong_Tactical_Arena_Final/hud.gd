extends Node2D

# The in-game heads-up display: both score panels, the round timer, the
# power strip under the court and the one-line control hints. It only READS
# match.gd's variables and never changes the game.

const Rules = preload("res://game_rules.gd")
const Ui = preload("res://ui_kit.gd")
const Arena = preload("res://arena.gd")

const HINT_COLOR := Color("#ffd18e")

@onready var game = get_parent()   # the Match node


func _process(_delta: float) -> void:
    queue_redraw()   # timers, scores and coins change every frame


func _draw() -> void:
    var phase: int = game.phase
    if phase == Rules.Phase.MENU:
        return
    var court := Arena.COURT
    var cx := Arena.CENTER.x
    draw_line(Vector2(court.position.x, 8.0), Vector2(cx - 195.0, 8.0), Color(Ui.BLUE, 0.23), 1.5, true)
    draw_line(Vector2(cx + 195.0, 8.0), Vector2(court.end.x, 8.0), Color(Ui.ORANGE, 0.23), 1.5, true)
    Ui.draw_centered_text(self, cx, 15.0, "P O N G   //   T A C T I C A L   A R E N A", 10, Color("#9bd8ff"))
    _player_score(court.position.x, 0)
    _player_score(court.end.x - 174.0, 1)
    _top_timer(cx)
    _power_strip(cx, court.end.y + 11.0)
    # Controls stay on one thin footer line, outside the playfield.
    var footer := ""
    if phase == Rules.Phase.CHOICE:
        footer = "SELECT ONE POWER   ·   R SKIP"
    elif phase == Rules.Phase.PREPARE:
        footer = "ARROWS MOVE   ·   E / ENTER PLACE   ·   R PLAY OR SKIP"
        if game.message_left > 0.0:
            Ui.draw_centered_text(self, cx + 210.0, 82.0, game.message, 10, HINT_COLOR)
    elif phase == Rules.Phase.RALLY:
        footer = "W / S MOVE   ·   RALLY x%d   ·   ESC PAUSE" % (game.hits[0] + game.hits[1])
    elif phase == Rules.Phase.POINT:
        footer = "NEXT ROUND..."
    Ui.draw_centered_text(self, cx, court.end.y + 86.0, footer, 11, Ui.MUTED)


# The round clock in the top centre: a countdown ring while choosing / placing.
func _top_timer(cx: float) -> void:
    var phase: int = game.phase
    var labels := ["", "CHOOSE", "PLACE", "RALLY", "POINT", "POINT"]   # in Rules.Phase order
    var p := Vector2(cx, 54.0)
    draw_circle(p, 36.0, Color("#48bfff", 0.07))
    draw_circle(p, 32.0, Color("#10213c"))
    for mark in 12:
        var direction := Vector2.RIGHT.rotated(-PI * 0.5 + mark * TAU / 12.0)
        draw_line(p + direction * 33.0, p + direction * 36.0, Color("#68a9d5", 0.44), 1.3, true)
    draw_arc(p, 31.0, 0.0, TAU, 60, Color(Ui.BLUE, 0.13), 2.0, true)
    draw_arc(p, 27.0, 0.0, TAU, 60, Color("#334e6d"), 3.0, true)
    if phase == Rules.Phase.CHOICE or phase == Rules.Phase.PREPARE:
        var fraction := clampf(game.time_left / game.time_total, 0.0, 1.0)
        draw_arc(p, 27.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 60, Ui.BLUE, 3.0, true)
        Ui.draw_centered_text(self, cx, 62.0, "%02d" % ceili(game.time_left), 21, Ui.INK)
    else:
        Ui.draw_centered_text(self, cx, 62.0, "GO" if phase == Rules.Phase.RALLY else "+1", 16, Ui.BLUE)
    Ui.draw_centered_text(self, cx, 98.0, labels[phase], 10, Color("#abddff"))


func _player_score(x: float, player: int) -> void:
    var tint: Color = Ui.PLAYER_COLORS[player]
    var y := 22.0
    var rect := Rect2(x, y, 174.0, 68.0)
    draw_rect(rect.grow(3.0), Color(tint, 0.06), false, 2.0)
    Ui.draw_box(self, rect, Color("#102139"), Color(tint, 0.65), 12)
    draw_rect(Rect2(x + 4.0, y + 5.0, 3.0, 58.0), tint)
    Ui.draw_text(self, Vector2(x + 14.0, y + 16.0), "PLAYER 01" if player == 0 else "CPU OPPONENT", 10, tint)
    draw_circle(Vector2(x + 20.0, y + 40.0), 5.3, Ui.GOLD)
    draw_arc(Vector2(x + 20.0, y + 40.0), 2.6, 0.0, TAU, 20, Color("#fff1cb"), 1.0, true)
    Ui.draw_text(self, Vector2(x + 32.0, y + 45.0), "%d" % game.coins[player], 15, Color("#ffdd98"))
    Ui.draw_text(self, Vector2(x + 52.0, y + 44.0), "COINS", 9, Color("#b8c5d7"))
    Ui.draw_centered_text(self, x + 139.0, y + 46.0, "%d" % game.scores[player], 29, Ui.INK)
    # One dot per point needed to win; filled dots are points scored.
    for dot in Rules.WIN_SCORE:
        var p := Vector2(x + 17.0 + dot * 20.0, y + 60.0)
        var active: bool = dot < game.scores[player]
        draw_circle(p, 3.0, tint if active else Color("#3b5270"))
        if active:
            draw_circle(p, 4.7, Color(tint, 0.14))


# The three power cards under the court. The bought power stays highlighted during the rally.
func _power_strip(cx: float, top: float) -> void:
    var width := 155.0
    var gap := 13.0
    var start := cx - (width * 3.0 + gap * 2.0) * 0.5
    var placing: bool = game.phase == Rules.Phase.PREPARE
    var bought: bool = game.has_bought[0]
    for i in 3:
        var rect := Rect2(start + (width + gap) * i, top, width, 57.0)
        var selected: bool = game.chosen_power == i and (placing or (game.phase == Rules.Phase.RALLY and bought))
        var active: bool = placing and not bought
        var tint := Color("#58738d")
        if active or selected:
            tint = Ui.POWER_COLORS[i]
        if selected:
            draw_rect(rect.grow(3.0), Color(tint, 0.11), false, 2.0)
        Ui.draw_box(self, rect, Color("#132b46") if selected else Color("#102037"), tint if selected else Color(tint, 0.42), 12)
        draw_line(rect.position + Vector2(6.0, 5.0), rect.position + Vector2(width - 6.0, 5.0), Color(tint, 0.32), 1.5, true)
        var icon := rect.position + Vector2(26.0, 29.0)
        draw_circle(icon, 18.0, Color(tint, 0.09))
        draw_arc(icon, 16.0, -PI * 0.4, PI * 1.3, 32, Color(tint, 0.48), 1.2, true)
        Ui.draw_power_icon(self, i, icon, tint, 0.5)
        Ui.draw_text(self, rect.position + Vector2(51.0, 28.0), Rules.POWER_NAMES[i], 11, tint)
        draw_circle(rect.position + Vector2(56.0, 41.0), 4.0, Ui.GOLD)
        Ui.draw_text(self, rect.position + Vector2(67.0, 46.0), "%d" % Rules.POWER_PRICES[i], 12, Ui.GOLD if (active or selected) else Ui.MUTED)
        if selected:
            draw_line(rect.position + Vector2(3.0, 10.0), rect.position + Vector2(3.0, 47.0), tint, 2.5, true)
            draw_circle(rect.position + Vector2(width - 12.0, 12.0), 2.6, tint)

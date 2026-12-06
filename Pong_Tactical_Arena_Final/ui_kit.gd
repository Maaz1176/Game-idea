extends RefCounted

# Colours and small helpers shared by every screen that styles buttons or draws
# its own UI in _draw(). Call them like: Ui.draw_centered_text(self, x, y, "HI", 14, Ui.INK)

const Rules = preload("res://game_rules.gd")

const BLUE := Color("#50b9ff")      # the human player's team colour
const ORANGE := Color("#ff9569")    # the CPU's team colour
const PURPLE := Color("#ba8eff")    # portals
const GOLD := Color("#ffd887")      # coins
const INK := Color("#f3fbff")       # main text
const MUTED := Color("#a6bfd6")     # secondary text
const WARNING := Color("#ff6582")   # illegal placement preview

const PLAYER_COLORS := [BLUE, ORANGE]          # index 0 = human, 1 = CPU
const POWER_COLORS := [BLUE, BLUE, PURPLE]     # same order as Rules.Power

# Style boxes drawn every frame are cached so we don't create new ones each frame.
static var _box_cache: Dictionary = {}


# A new rounded box style. Use this for theme overrides you want to tweak further.
static func box(fill: Color, border: Color, radius: int, border_width: int = 1) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(radius)
    return style


# Draw a rounded box. Only call this from inside `canvas`'s _draw() function.
static func draw_box(canvas: CanvasItem, rect: Rect2, fill: Color, border: Color, radius: int, border_width: int = 2) -> void:
    var key := "%s|%s|%d|%d" % [fill.to_html(), border.to_html(), radius, border_width]
    if not _box_cache.has(key):
        _box_cache[key] = box(fill, border, radius, border_width)
    canvas.draw_style_box(_box_cache[key], rect)


# Draw text whose baseline starts at `at`. Only call this from inside _draw().
static func draw_text(canvas: CanvasItem, at: Vector2, text: String, size: int, color: Color) -> void:
    canvas.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# Draw text centred horizontally on x. Only call this from inside _draw().
static func draw_centered_text(canvas: CanvasItem, x: float, y: float, text: String, size: int, color: Color) -> void:
    var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    draw_text(canvas, Vector2(x - width * 0.5, y), text, size, color)


# Give a Button flat rounded colours for its normal / hover / pressed states.
static func style_button(button: Button, normal: Color, hover: Color, pressed: Color, ink: Color) -> void:
    button.add_theme_stylebox_override("normal", box(normal, normal, 11))
    button.add_theme_stylebox_override("hover", box(hover, hover, 11))
    button.add_theme_stylebox_override("pressed", box(pressed, pressed, 11))
    button.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, Color("#91dbff"), 11, 2))
    for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(state, ink)


# The zig-zag line used to draw a Spring icon. It runs from -half_width to
# +half_width around `center`, bouncing `amplitude` pixels up and down.
static func coil_points(center: Vector2, half_width: float, amplitude: float) -> PackedVector2Array:
    var points := PackedVector2Array()
    for i in 7:
        var y := -amplitude if i % 2 == 0 else amplitude
        points.append(center + Vector2(-half_width + i * half_width / 3.0, y))
    return points


# A power's icon, centred on p. scale 1.0 is the big picker size. Only call this from inside _draw().
static func draw_power_icon(canvas: CanvasItem, kind: int, p: Vector2, tint: Color, scale: float = 1.0) -> void:
    if kind == Rules.Power.DEFLECTOR:
        var a := p + Vector2(-17.0, 17.0) * scale
        var b := p + Vector2(17.0, -17.0) * scale
        canvas.draw_line(a, b, Color(tint, 0.27), 12.0 * scale, true)
        canvas.draw_line(a, b, tint, 7.0 * scale, true)
        canvas.draw_line(a, b, Color("#f3ffff"), maxf(2.0 * scale, 1.0), true)
    elif kind == Rules.Power.SPRING:
        var coil := coil_points(p, 21.0 * scale, 15.0 * scale)
        canvas.draw_polyline(coil, Color(tint, 0.27), 9.0 * scale, true)
        canvas.draw_polyline(coil, tint, 5.0 * scale, true)
    else:
        canvas.draw_arc(p, 22.0 * scale, 0.0, TAU, 48, Color(tint, 0.36), 6.0 * scale, true)
        canvas.draw_arc(p, 17.0 * scale, 0.0, TAU, 48, tint, 5.0 * scale, true)
        canvas.draw_circle(p, 8.0 * scale, Color(tint, 0.55))


# Returns the key of a fresh key press, or KEY_NONE for anything else
# (mouse events, key releases, and auto-repeat while a key is held down).
static func pressed_key(event: InputEvent) -> int:
    var key_event := event as InputEventKey
    if key_event == null or not key_event.pressed or key_event.echo:
        return KEY_NONE
    # physical_keycode is the key's position, so WASD works on any keyboard layout.
    if key_event.physical_keycode != KEY_NONE:
        return key_event.physical_keycode
    return key_event.keycode

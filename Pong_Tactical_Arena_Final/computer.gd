extends RefCounted

# The CPU opponent: decides which power to buy before a rally and moves its
# paddle during the rally. Index 0/1/2 in these arrays = Normal / Rival / Ace.

const Rules = preload("res://game_rules.gd")
const Arena = preload("res://arena.gd")

const REACTION_TIMES := [0.35, 0.275, 0.205]   # seconds between "looks" at the ball
const PADDLE_EFFORTS := [0.61, 0.76, 0.88]     # fraction of full paddle speed used
# How far (in pixels) the CPU aims away from the perfect spot. Smaller = more accurate.
const AIM_RANGES := [Vector2(23.0, 43.0), Vector2(14.0, 31.0), Vector2(7.0, 18.0)]

var level := 0              # 0 = Normal, 1 = Rival, 2 = Ace
var target_y := 0.0         # where the CPU wants its paddle to be
var reaction_left := 0.0    # time until the CPU looks at the ball again
var aim_offset := 0.0


# Decide what the CPU buys this rally. Returns {} when it buys nothing, otherwise
# {"kind": Power, "position": a spot inside its placement zone, "upward": bool}.
func plan_loadout(coins: int) -> Dictionary:
    var affordable: Array[int] = []
    for kind in Rules.POWER_PRICES.size():
        if coins >= Rules.POWER_PRICES[kind]:
            affordable.append(kind)
    # One chance in five of keeping the coins for a later round.
    if affordable.is_empty() or randf() < 0.20:
        return {}
    var zone: Rect2 = Arena.ZONES[1]
    var spot := Vector2(randf_range(0.14, 0.86), randf_range(0.15, 0.85))
    return {"kind": affordable.pick_random(), "position": zone.position + spot * zone.size, "upward": randf() < 0.5}


func begin_rally() -> void:
    reaction_left = 0.0
    var bounds: Vector2 = AIM_RANGES[level]
    aim_offset = randf_range(bounds.x, bounds.y) * (1.0 if randf() < 0.5 else -1.0)


# Returns how to move the CPU paddle this frame: -1 (up) .. +1 (down).
func paddle_axis(delta: float, paddle_y: float, ball: Vector2, ball_velocity: Vector2) -> float:
    reaction_left -= delta
    if reaction_left <= 0.0:
        reaction_left = REACTION_TIMES[level]
        # Follow the ball when it is on the CPU side and coming toward it, else return to the middle.
        target_y = Arena.CENTER.y
        if ball_velocity.x > 0.0 and ball.x >= Arena.CENTER.x:
            target_y = ball.y + aim_offset
    var distance := target_y - paddle_y
    if absf(distance) <= 12.0:
        return 0.0
    return PADDLE_EFFORTS[level] * signf(distance)

extends RefCounted

# Every number that defines how the game is played lives here, so the
# rules screen, the HUD, the power picker, the CPU and the match logic
# can never disagree with each other. Change a rule once, here.

const WIN_SCORE := 5               # first player to this many points wins

# What the match is doing right now (see match.gd).
enum Phase { MENU, CHOICE, PREPARE, RALLY, POINT, FINISHED }

# ---- Powers you can buy before a rally ----
enum Power { DEFLECTOR, SPRING, PORTAL }
const POWER_NAMES := ["DEFLECTOR", "SPRING", "PORTAL"]   # same order as Power
const POWER_PRICES := [2, 3, 5]                          # same order as Power

# ---- Coins ----
const STARTING_COINS := 3
const MAX_COINS := 10
const SCORER_REWARD := 3           # coins for the player who scored
const OTHER_REWARD := 1            # coins for the player who was scored on
const RETURNS_PER_BONUS := 3       # every 3rd paddle return in one rally gives +1 coin


# +1 = toward the CPU (the human attacks to the right), -1 = toward the human.
static func attack_direction(player: int) -> float:
    return 1.0 if player == 0 else -1.0

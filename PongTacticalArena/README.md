# Pong: Tactical Arena

A single-player Pong prototype. You control the blue paddle and the computer
controls the orange paddle.

## Run

1. Unzip the project.
2. In Godot 4.6, choose Import and open `Pong_Tactical_Arena/project.godot`.
3. Press F5 and click **Start Game**. The game opens full-screen and adjusts to
   the display. Press F11 to toggle full screen or Esc for windowed mode.

If the editor uses its embedded Game preview, open the Game tab menu and turn
off **Embed Game on Next Play**, then stop and run the project again.

## Play

| Action | Keys |
| --- | --- |
| Move the board preview inside your colored area | WASD or arrow keys |
| Change the board's tilt | Q |
| Buy and place a Deflector Board | E |
| Start the rally early, after the reveal | R |
| Move your paddle during the rally | W / S or Up / Down |

You and the computer start with 3 coins each. A Deflector Board costs 2 coins
and redirects the ball at the same speed. The tilt sets whether the ball heads
up or down toward the opponent. The board is half-transparent and blinks on hit.

Preparation lasts 15 seconds. After 10 seconds, you see where the computer
placed its board or that it chose to skip. You can keep setting up until the timer
runs out or press R after the reveal to start the rally early.

The winner of each point earns 2 coins and the other side earns 3. Boards clear
after the point and unused coins carry over. First to 5 wins. Click **Restart** or **Quit** on
the result card.

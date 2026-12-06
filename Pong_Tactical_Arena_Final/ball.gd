extends CharacterBody2D

# The ball. It moves itself with swept collisions and decides how to bounce
# off each kind of object. The paddle_hit signal lets the match count returns.

const Rules = preload("res://game_rules.gd")
const Paddle = preload("res://paddle.gd")
const Deflector = preload("res://deflector.gd")
const Spring = preload("res://spring.gd")
const Portal = preload("res://portal.gd")

signal paddle_hit(player: int)   # emitted when a paddle returns the ball

const RADIUS := 8.0
const SERVE_SPEED := 530.0
const MAX_SPEED := 1050.0
const PADDLE_SPEED_GAIN := 42.0      # every paddle return makes the ball a bit faster
const HEAT_SPEED_FACTOR := 1.07      # long-rally speed-up
const SPRING_BOOST := 1.38           # a spring multiplies speed by this...
const BOOST_SECONDS := 1.05          # ...for this long
const PORTAL_COOLDOWN := 0.30        # ignore portals this long after a warp

# Physics layers: layer 1 = walls, paddles, deflectors, springs; layer 2 = portals.
const MASK_ALL := 3  # layers 1 and 2 combined
const MASK_NO_PORTALS := 1

var boost_left := 0.0
var boost_normal_speed := SERVE_SPEED   # speed to return to when a spring boost ends
var portal_left := 0.0


func _ready() -> void:
    collision_mask = MASK_ALL
    var shape := CircleShape2D.new()
    shape.radius = RADIUS
    var collider := CollisionShape2D.new()
    collider.shape = shape
    add_child(collider)


func reset_ball() -> void:
    velocity = Vector2.ZERO
    boost_left = 0.0
    portal_left = 0.0
    collision_mask = MASK_ALL
    queue_redraw()


# side: +1 serves toward the CPU, -1 toward the human.
func serve(side: int, speed_factor: float) -> void:
    reset_ball()
    var tilt := randf_range(0.18, 0.42) * (1.0 if randf() < 0.5 else -1.0)
    velocity = Vector2(side, tilt).normalized() * minf(SERVE_SPEED * speed_factor, MAX_SPEED)


# Very long rallies get faster, and the ball is pointed at a goal again,
# so a rally can't bounce up and down forever.
func heat_up() -> void:
    var speed := minf(velocity.length() * HEAT_SPEED_FACTOR, MAX_SPEED)
    var horizontal := 1.0 if velocity.x >= 0.0 else -1.0
    velocity = Vector2(horizontal, randf_range(-0.45, 0.45)).normalized() * speed
    if boost_left > 0.0:
        boost_normal_speed = minf(boost_normal_speed * HEAT_SPEED_FACTOR, MAX_SPEED)


# Called by the match every physics frame during a rally.
func advance(delta: float) -> void:
    if boost_left > 0.0:
        boost_left = maxf(boost_left - delta, 0.0)
        if boost_left == 0.0:
            velocity = velocity.normalized() * boost_normal_speed
    if portal_left > 0.0:
        portal_left = maxf(portal_left - delta, 0.0)
        if portal_left == 0.0:
            collision_mask = MASK_ALL
    _move_and_bounce(delta)
    queue_redraw()   # the ball turns green while a spring boost is active


func _move_and_bounce(delta: float) -> void:
    var time_left := delta
    # Up to 8 contacts per frame. After each one, keep moving for the time left.
    for _contact in 8:
        var motion := velocity * time_left
        if motion.length_squared() < 0.0001:
            return
        var collision := move_and_collide(motion)
        if collision == null:
            return
        time_left *= collision.get_remainder().length() / motion.length()
        var body := collision.get_collider()
        if body is Paddle:
            _bounce_off_paddle(body as Paddle)
        elif body is Deflector:
            _bounce_off_deflector(body as Deflector)
        elif body is Spring:
            _bounce_off_spring(body as Spring)
        elif body is Portal:
            _warp_through(body as Portal)
        else:   # a wall
            velocity = velocity.bounce(collision.get_normal())
            position += collision.get_normal() * 0.2


func _bounce_off_paddle(paddle: Paddle) -> void:
    var side := Rules.attack_direction(paddle.player)
    # Where the ball hits (-1 = top edge, +1 = bottom edge) decides the new angle.
    var offset := clampf((position.y - paddle.position.y) / (Paddle.SIZE.y * 0.5), -1.0, 1.0)
    var speed := minf(velocity.length() + PADDLE_SPEED_GAIN, MAX_SPEED)
    velocity = Vector2(side, offset * 0.8).normalized() * speed
    if boost_left > 0.0:
        boost_normal_speed = minf(boost_normal_speed + PADDLE_SPEED_GAIN, MAX_SPEED)
    # Put the ball just in front of the paddle so it can't get stuck inside it.
    position.x = paddle.position.x + side * (Paddle.SIZE.x * 0.5 + RADIUS + 0.5)
    paddle_hit.emit(paddle.player)


func _bounce_off_deflector(deflector: Deflector) -> void:
    velocity = deflector.redirect(velocity, position) * velocity.length()
    # Move the ball fully clear of the thin deflector so it can't hit it again right away.
    var tangent := deflector.output_direction.orthogonal()
    var along_bar := clampf((position - deflector.position).dot(tangent), -23.0, 23.0)
    position = deflector.position + tangent * along_bar + deflector.output_direction * (RADIUS + 20.0)


func _bounce_off_spring(spring: Spring) -> void:
    if boost_left <= 0.0:
        boost_normal_speed = velocity.length()
    # Always launch AWAY from the spring's owner, whichever side the ball came from.
    var direction := spring.launch_toward_opponent(velocity)
    velocity = direction * minf(boost_normal_speed * SPRING_BOOST, MAX_SPEED)
    boost_left = BOOST_SECONDS
    position = spring.position + direction * (Spring.RADIUS + RADIUS + 4.0)


func _warp_through(portal: Portal) -> void:
    # Come out of the fixed centre exit, heading toward the portal owner's opponent.
    var speed := velocity.length()
    var slope := clampf(velocity.y / maxf(speed, 1.0), -0.65, 0.65)
    var direction := Vector2(Rules.attack_direction(portal.player), slope).normalized()
    velocity = direction * speed
    position = portal.exit_position + direction * (Portal.RADIUS + RADIUS + 8.0)
    portal_left = PORTAL_COOLDOWN
    collision_mask = MASK_NO_PORTALS   # don't fall straight back into a portal


func _draw() -> void:
    var accent := Color("#5bffc7") if boost_left > 0.0 else Color("#88e2ff")
    # A dark outline separates the fast-moving ball from white or blue court lines.
    draw_circle(Vector2.ZERO, RADIUS + 4.0, Color("#010613", 0.98))
    draw_circle(Vector2.ZERO, RADIUS + 1.5, accent)
    draw_circle(Vector2.ZERO, RADIUS, Color("#ffffff"))

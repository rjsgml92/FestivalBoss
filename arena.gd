extends Node2D

var pos := Vector2(320, 240)
var facing := Vector2.UP
var cooldown := 0.0
var dash := 0.0

func _physics_process(delta: float) -> void:
    var direction := Vector2(
        int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
        int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
    ).normalized()
    cooldown = maxf(0, cooldown - delta)
    dash = maxf(0, dash - delta)
    if dash <= 0 and direction != Vector2.ZERO:
        facing = direction
    if Input.is_action_just_pressed("ui_select") and cooldown <= 0:
        dash = 0.12
        cooldown = 0.8
    pos += (facing * 480.0 if dash > 0 else direction * 145.0) * delta
    pos = pos.clamp(Vector2(25, 25), Vector2(615, 335))
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(0, 0, 640, 360), Color("101729"))
    for x in range(16, 624, 32):
        for y in range(16, 344, 32):
            draw_rect(Rect2(x, y, 31, 31), Color("233751"))
    draw_circle(Vector2(320, 80), 32, Color("ff936b"))
    draw_circle(pos.round(), 8, Color.WHITE if dash > 0 else Color("62f7db"))
    draw_rect(Rect2(16, 342, 608 * (1 - cooldown / 0.8), 4), Color("62f7db"))

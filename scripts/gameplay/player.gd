extends CharacterBody2D

enum State { MOVE, DASH, ATTACK, PARRY, HIT, END }

const DASH_COOLDOWN := 48
const PARRY_COOLDOWN := 54
const ATTACK_COOLDOWN := 40
const SPEED := 145.0
const FLOOR := Rect2(63, 113, 514, 193)

var hp := 100
var state := State.MOVE
var remaining := 0
var dash_cd := 0
var parry_cd := 0
var attack_cd := 0
var last_hit := -1
var facing := Vector2.UP
var walking := false
var step := 0
var trail: Array[Vector2] = []
@onready var radius: float = $Hurtbox/Shape.shape.radius


func advance() -> bool:
	dash_cd = maxi(0, dash_cd - 1)
	parry_cd = maxi(0, parry_cd - 1)
	attack_cd = maxi(0, attack_cd - 1)
	if remaining > 0:
		remaining -= 1
		if remaining == 0:
			state = State.MOVE
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var fired := false
	if state == State.MOVE:
		if direction != Vector2.ZERO:
			facing = direction.normalized()
		if Input.is_action_just_pressed("dodge") and dash_cd == 0:
			state = State.DASH
			remaining = 11
			dash_cd = DASH_COOLDOWN
		elif Input.is_action_just_pressed("parry") and parry_cd == 0:
			state = State.PARRY
			remaining = 17
			parry_cd = PARRY_COOLDOWN
		elif attack_cd == 0 and (Input.is_action_pressed("attack") or Input.is_action_just_pressed("attack")):
			state = State.ATTACK
			remaining = 5
			attack_cd = ATTACK_COOLDOWN
			fired = true
	velocity = direction * SPEED
	if state == State.DASH:
		trail.push_back(position)
		velocity = facing * 500.0
	elif state == State.HIT:
		velocity = Vector2.ZERO
	if trail.size() > 5 or (not trail.is_empty() and state != State.DASH):
		trail.pop_front()
	walking = velocity != Vector2.ZERO
	if walking:
		step += 1
	move_and_slide()
	position = position.clamp(FLOOR.position, FLOOR.end)
	queue_redraw()
	return fired


func take_hit(id: int, damage: int) -> void:
	if state in [State.DASH, State.END] or last_hit == id:
		return
	last_hit = id
	hp = maxi(0, hp - damage)
	state = State.HIT
	remaining = 13


func _draw() -> void:
	for point in trail:
		draw_circle(point - position - Vector2(0, 10), 6, Color("68e9fb66"))
	if state == State.PARRY:
		draw_circle(Vector2(0, -10), 22, Color("87ffff44"))
		draw_arc(Vector2(0, -10), 22, 0, TAU, 32, Color("b0ffff"), 2)
	var bounce := int(walking and step % 18 < 9)
	ActorArt.student(self, bounce, state == State.HIT)
	draw_circle(Vector2.ZERO, 2, Color.WHITE)

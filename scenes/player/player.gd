class_name PlayerController
extends CharacterBody2D

enum State {
	MOVE,
	DASH,
	ATTACK,
	PARRY,
	DEFEATED,
}

signal hp_changed(current_hp: int, max_hp: int)
signal damaged(amount: int, action_id: int)
signal defeated()
signal attack_swing(action_id: int, origin: Vector2, direction: Vector2, attack_range: float, half_angle_rad: float, damage: int)
signal parry_succeeded(world_pos: Vector2)

const MAX_HP: int = 100
const MOVE_SPEED: float = 660.0
const DASH_SPEED: float = 2100.0
const DASH_DURATION: float = 0.14
const DASH_COOLDOWN: float = 0.48

const ATTACK_DAMAGE: int = 20
const ATTACK_RANGE: float = 225.0
const ATTACK_HALF_ANGLE_RAD: float = deg_to_rad(58.0)
const ATTACK_STATE_DURATION: float = 0.11
const ATTACK_COOLDOWN: float = 0.20

const PARRY_WINDOW_DURATION: float = 0.095
const PARRY_COOLDOWN: float = 0.58
const PARRY_RADIUS: float = 42.0
const PARRY_GRACE_DURATION: float = 0.04

const HURTBOX_RADIUS: float = 27.0
const ARENA_MIN := Vector2(78.0, 102.0)
const ARENA_MAX := Vector2(1842.0, 990.0)

var state: int = State.MOVE
var hp: int = MAX_HP
var facing: Vector2 = Vector2.UP
var dash_dir: Vector2 = Vector2.UP
var controls_enabled: bool = true

var state_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var parry_cooldown_timer: float = 0.0
var parry_grace_timer: float = 0.0
var hurt_flash_timer: float = 0.0
var parry_flash_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
const KNOCKBACK_DECAY: float = 6.5

var slash_timer: float = 0.0
var slash_dir: Vector2 = Vector2.UP
var next_attack_action_id: int = 1000
var hit_action_ids: Dictionary = {}
var afterimages: Array[Dictionary] = []

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	reset_for_round(Vector2(960.0, 774.0))

func reset_for_round(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	state = State.MOVE
	hp = MAX_HP
	facing = Vector2.UP
	dash_dir = Vector2.UP
	controls_enabled = true
	state_timer = 0.0
	dash_cooldown_timer = 0.0
	attack_cooldown_timer = 0.0
	parry_cooldown_timer = 0.0
	parry_grace_timer = 0.0
	hurt_flash_timer = 0.0
	parry_flash_timer = 0.0
	knockback_velocity = Vector2.ZERO
	slash_timer = 0.0
	next_attack_action_id = 1000
	hit_action_ids.clear()
	afterimages.clear()
	hp_changed.emit(hp, MAX_HP)
	queue_redraw()

func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	parry_cooldown_timer = maxf(0.0, parry_cooldown_timer - delta)
	parry_grace_timer = maxf(0.0, parry_grace_timer - delta)
	hurt_flash_timer = maxf(0.0, hurt_flash_timer - delta)
	parry_flash_timer = maxf(0.0, parry_flash_timer - delta)
	slash_timer = maxf(0.0, slash_timer - delta)
	_update_afterimages(delta)

	if state == State.DEFEATED or not controls_enabled:
		velocity = Vector2.ZERO
		queue_redraw()
		return

	var move_input := _get_move_input()
	if move_input != Vector2.ZERO and state == State.MOVE:
		facing = move_input

	match state:
		State.MOVE:
			if Input.is_action_just_pressed("dodge") and dash_cooldown_timer <= 0.0:
				_start_dash(move_input)
			elif Input.is_action_just_pressed("parry") and parry_cooldown_timer <= 0.0:
				_start_parry()
			elif Input.is_action_just_pressed("attack") and attack_cooldown_timer <= 0.0:
				_start_attack()
			else:
				velocity = move_input * MOVE_SPEED
				global_position += velocity * delta
		State.DASH:
			state_timer -= delta
			velocity = dash_dir * DASH_SPEED
			global_position += velocity * delta
			afterimages.append({"pos": global_position, "alpha": 0.72})
			if state_timer <= 0.0:
				state = State.MOVE
		State.ATTACK:
			state_timer -= delta
			velocity = move_input * (MOVE_SPEED * 0.55)
			global_position += velocity * delta
			if state_timer <= 0.0:
				state = State.MOVE
		State.PARRY:
			state_timer -= delta
			velocity = move_input * (MOVE_SPEED * 0.45)
			global_position += velocity * delta
			if state_timer <= 0.0:
				state = State.MOVE

	if knockback_velocity.length_squared() > 4.0:
		global_position += knockback_velocity * delta
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_velocity.length() * KNOCKBACK_DECAY * delta)
	else:
		knockback_velocity = Vector2.ZERO

	global_position = global_position.clamp(ARENA_MIN, ARENA_MAX)
	queue_redraw()

func _get_move_input() -> Vector2:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir

func _start_dash(move_input: Vector2) -> void:
	state = State.DASH
	state_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN
	dash_dir = move_input if move_input != Vector2.ZERO else facing
	facing = dash_dir

func _start_attack() -> void:
	state = State.ATTACK
	state_timer = ATTACK_STATE_DURATION
	attack_cooldown_timer = ATTACK_COOLDOWN
	var to_mouse := get_global_mouse_position() - get_body_center()
	slash_dir = to_mouse.normalized() if to_mouse.length_squared() > 16.0 else facing
	facing = slash_dir
	slash_timer = 0.13
	var action_id := next_attack_action_id
	next_attack_action_id += 1
	attack_swing.emit(action_id, get_body_center(), slash_dir, ATTACK_RANGE, ATTACK_HALF_ANGLE_RAD, ATTACK_DAMAGE)

func _start_parry() -> void:
	state = State.PARRY
	state_timer = PARRY_WINDOW_DURATION
	parry_cooldown_timer = PARRY_COOLDOWN
	var to_mouse := get_global_mouse_position() - get_body_center()
	if to_mouse.length_squared() > 16.0:
		facing = to_mouse.normalized()

func trigger_test_attack(aim_direction: Vector2) -> int:
	var dir := aim_direction.normalized() if aim_direction.length_squared() > 0.0 else Vector2.UP
	slash_dir = dir
	facing = dir
	slash_timer = 0.13
	var action_id := next_attack_action_id
	next_attack_action_id += 1
	attack_swing.emit(action_id, get_body_center(), slash_dir, ATTACK_RANGE, ATTACK_HALF_ANGLE_RAD, ATTACK_DAMAGE)
	return action_id

func trigger_test_dash(dir: Vector2 = Vector2.RIGHT) -> void:
	_start_dash(dir.normalized())

func trigger_test_parry() -> void:
	_start_parry()

func is_invulnerable() -> bool:
	return state == State.DASH

func is_parrying() -> bool:
	return (state == State.PARRY and state_timer > 0.0) or parry_grace_timer > 0.0

func on_parry_success() -> void:
	parry_cooldown_timer = 0.0
	parry_grace_timer = PARRY_GRACE_DURATION
	parry_flash_timer = 0.26
	state = State.MOVE
	state_timer = 0.0
	parry_succeeded.emit(get_body_center())
	queue_redraw()

func get_body_center() -> Vector2:
	return global_position + Vector2(0.0, -24.0)

func get_hurtbox_radius() -> float:
	return HURTBOX_RADIUS

func get_parry_radius() -> float:
	return PARRY_RADIUS

func get_dash_ready_ratio() -> float:
	return clampf(1.0 - (dash_cooldown_timer / DASH_COOLDOWN), 0.0, 1.0)

func get_parry_ready_ratio() -> float:
	return clampf(1.0 - (parry_cooldown_timer / PARRY_COOLDOWN), 0.0, 1.0)

func apply_knockback(impulse: Vector2) -> void:
	if state == State.DEFEATED or is_invulnerable():
		return
	knockback_velocity = impulse

func apply_damage(amount: int, action_id: int) -> bool:
	if state == State.DEFEATED or amount <= 0:
		return false
	if action_id >= 0 and hit_action_ids.has(action_id):
		return false
	if is_invulnerable():
		return false
	if action_id >= 0:
		hit_action_ids[action_id] = true
	hp = clampi(hp - amount, 0, MAX_HP)
	hurt_flash_timer = 0.20
	hp_changed.emit(hp, MAX_HP)
	damaged.emit(amount, action_id)
	if hp <= 0:
		state = State.DEFEATED
		velocity = Vector2.ZERO
		defeated.emit()
	queue_redraw()
	return true

func _update_afterimages(delta: float) -> void:
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["alpha"] = float(afterimages[i]["alpha"]) - delta * 5.8
		if float(afterimages[i]["alpha"]) <= 0.0:
			afterimages.remove_at(i)

func _draw() -> void:
	# Dash afterimages
	for ghost in afterimages:
		var offset: Vector2 = ghost["pos"] - global_position
		var a: float = ghost["alpha"]
		draw_circle(offset + Vector2(0.0, -24.0), 24.0, Color(0.75, 0.98, 1.0, a * 0.55))

	# Shadow at feet origin (0, 0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 27.0, Color(0.04, 0.07, 0.14, 0.65))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Basic attack slash arc
	if slash_timer > 0.0:
		var t := slash_timer / 0.13
		var center := Vector2(0.0, -24.0)
		var base_angle := slash_dir.angle()
		var pts := PackedVector2Array()
		pts.append(center)
		var steps := 16
		for i in range(steps + 1):
			var frac := float(i) / float(steps)
			var ang := base_angle - ATTACK_HALF_ANGLE_RAD + (ATTACK_HALF_ANGLE_RAD * 2.0 * frac)
			pts.append(center + Vector2.from_angle(ang) * ATTACK_RANGE)
		draw_colored_polygon(pts, Color(0.45, 0.98, 0.90, 0.28 * t))
		draw_arc(center, ATTACK_RANGE, base_angle - ATTACK_HALF_ANGLE_RAD, base_angle + ATTACK_HALF_ANGLE_RAD, 20, Color(0.85, 1.0, 0.98, 0.92 * t), 8.0)

	# Parry shield ring
	if is_parrying():
		var ring_center := Vector2(0.0, -24.0)
		draw_circle(ring_center, PARRY_RADIUS, Color(1.0, 0.88, 0.35, 0.18))
		draw_arc(ring_center, PARRY_RADIUS, 0.0, TAU, 36, Color(1.0, 0.92, 0.42, 0.95), 6.0)
	elif parry_flash_timer > 0.0:
		var ratio := parry_flash_timer / 0.26
		draw_arc(Vector2(0.0, -24.0), PARRY_RADIUS + (1.0 - ratio) * 54.0, 0.0, TAU, 36, Color(0.45, 1.0, 0.85, ratio), 7.0)

	# Character body (1920x1080 crisp 3/4 silhouette)
	var body_color := Color("62f7db")
	if state == State.DEFEATED:
		body_color = Color("5a677d")
	elif hurt_flash_timer > 0.0:
		body_color = Color("ff5d73")
	elif state == State.DASH:
		body_color = Color.WHITE
	elif state == State.PARRY:
		body_color = Color("ffe670")

	draw_rect(Rect2(-18, -45, 36, 42), body_color)
	draw_rect(Rect2(-15, -60, 30, 21), Color("e6f4ff") if hurt_flash_timer <= 0.0 else Color("ff9fb0"))
	var look := facing.normalized() * 9.0
	draw_rect(Rect2(look.x - 6.0, -54.0 + look.y * 0.5, 12.0, 6.0), Color("101729"))

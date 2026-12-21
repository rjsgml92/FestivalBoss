class_name PlayerController
extends CharacterBody2D

enum State {
	MOVE,
	DASH,
	ATTACK,
	PARRY,
	DEFEATED,
}

signal dash_started
signal dash_ready
signal healed(amount: int, previous_hp: int)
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
const PARRY_MOVE_SPEED := MOVE_SPEED * 0.45

const HURTBOX_RADIUS: float = 27.0
const ARENA_MIN := Vector2(158.0, 244.0)
const ARENA_MAX := Vector2(1762.0, 960.0)
const SLASH_DURATION := 0.16
const SHEET := preload("res://assets/sprites/duelist.png")
var anim_time := 0.0
var cinematic_lean := 0.0
var obstacle: CharacterBody2D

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
var wait_for_release := false
# The recorder can supply a virtual cursor without taking over the desktop mouse.
var read_cursor: Callable = get_global_mouse_position
var hit_action_ids: Dictionary = {}
var afterimages: Array[Dictionary] = []

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	reset_for_round(global_position)

func reset_for_round(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	state = State.MOVE
	anim_time = 0
	cinematic_lean = 0.0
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
	wait_for_release = Input.is_action_pressed("attack") or Input.is_action_just_pressed("attack")
	hit_action_ids.clear()
	afterimages.clear()
	hp_changed.emit(hp, MAX_HP)
	queue_redraw()

func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	var was_charging := dash_cooldown_timer > 0.0
	dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	if was_charging and dash_cooldown_timer <= 0.0 and controls_enabled and state != State.DEFEATED:
		dash_ready.emit()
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

	anim_time += delta
	if not Input.is_action_pressed("attack") and not Input.is_action_just_pressed("attack"):
		wait_for_release = false
	var move_input := _get_move_input()
	if state == State.DASH and state_timer <= 0.0:
		state = State.MOVE
	# Defensive input takes precedence while holding the attack button.
	if state == State.ATTACK and (
			(Input.is_action_just_pressed("dodge") and dash_cooldown_timer <= 0.0)
			or (Input.is_action_just_pressed("parry") and can_start_parry())):
		slash_timer = 0.0
		state = State.MOVE
	if move_input != Vector2.ZERO and state == State.MOVE:
		facing = move_input

	match state:
		State.MOVE:
			if Input.is_action_just_pressed("dodge") and dash_cooldown_timer <= 0.0:
				_start_dash(move_input)
			elif Input.is_action_just_pressed("parry") and can_start_parry():
				_start_parry()
			elif not wait_for_release and attack_cooldown_timer <= 0.0 and (
					Input.is_action_just_pressed("attack") or Input.is_action_pressed("attack")):
				_start_attack()
			else:
				velocity = move_input * MOVE_SPEED
				global_position += velocity * delta
		State.ATTACK:
			state_timer -= delta
			velocity = move_input * (MOVE_SPEED * 0.55)
			global_position += velocity * delta
			if state_timer <= 0.0:
				state = State.MOVE
		State.PARRY:
			state_timer -= delta
			velocity = move_input * PARRY_MOVE_SPEED
			global_position += velocity * delta
			if state_timer <= 0.0:
				state = State.MOVE

	# Move on the input tick. Stay invulnerable through the last moving tick as well.
	if state == State.DASH:
		state_timer -= delta
		velocity = dash_dir * DASH_SPEED
		global_position += velocity * delta
	if knockback_velocity.length_squared() > 4.0:
		global_position += knockback_velocity * delta
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_velocity.length() * KNOCKBACK_DECAY * delta)
	else:
		knockback_velocity = Vector2.ZERO

	global_position = constrained_feet(global_position, state == State.DASH and state_timer > 0.0)
	if state == State.DASH:
		afterimages.append({"pos": global_position, "alpha": 0.72})
	queue_redraw()

func constrained_feet(feet: Vector2, crossing: bool = false) -> Vector2:
	# A charging teacher is an attack, not a wall pushing the player out of its own path.
	if obstacle is BossController and obstacle.charging():
		crossing = true
	if obstacle and not crossing:
		var separation := feet - obstacle.global_position
		if separation.length_squared() < 94.0 * 94.0:
			var normal := separation.normalized() if separation.length_squared() > 0.01 else dash_dir
			feet = obstacle.global_position + 94.0 * normal
	return feet.clamp(ARENA_MIN, ARENA_MAX)

func parry_step(delta: float) -> Vector2:
	return _get_move_input() * PARRY_MOVE_SPEED * delta

func _get_move_input() -> Vector2:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir

func _start_dash(move_input: Vector2) -> void:
	slash_timer = 0.0
	state = State.DASH
	state_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN
	dash_dir = move_input if move_input != Vector2.ZERO else facing
	facing = dash_dir
	dash_started.emit()

func _start_attack() -> void:
	state = State.ATTACK
	velocity = Vector2.ZERO
	state_timer = ATTACK_STATE_DURATION
	attack_cooldown_timer = ATTACK_COOLDOWN
	var to_mouse: Vector2 = read_cursor.call() - get_body_center()
	slash_dir = to_mouse.normalized() if to_mouse.length_squared() > 16.0 else facing
	facing = slash_dir
	slash_timer = SLASH_DURATION
	var action_id := next_attack_action_id
	next_attack_action_id += 1
	attack_swing.emit(action_id, get_body_center(), slash_dir, ATTACK_RANGE, ATTACK_HALF_ANGLE_RAD, ATTACK_DAMAGE)

func _start_parry() -> void:
	slash_timer = 0.0
	state = State.PARRY
	velocity = Vector2.ZERO
	state_timer = PARRY_WINDOW_DURATION
	parry_cooldown_timer = PARRY_COOLDOWN
	var to_mouse: Vector2 = read_cursor.call() - get_body_center()
	if to_mouse.length_squared() > 16.0:
		facing = to_mouse.normalized()

func trigger_test_attack(aim_direction: Vector2) -> int:
	var dir := aim_direction.normalized() if aim_direction.length_squared() > 0.0 else Vector2.UP
	slash_dir = dir
	facing = dir
	slash_timer = SLASH_DURATION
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

func can_start_parry() -> bool:
	return controls_enabled and state in [State.MOVE, State.ATTACK] and parry_cooldown_timer <= 0.0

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

func restore(amount: int) -> int:
	if state == State.DEFEATED or hp >= MAX_HP or amount <= 0:
		return 0
	var gained := mini(MAX_HP - hp, amount)
	hp += gained
	hp_changed.emit(hp, MAX_HP)
	healed.emit(gained, hp-gained)
	return gained

func was_hit_by(action_id: int) -> bool:
	return action_id >= 0 and hit_action_ids.has(action_id)

func apply_damage(amount: int, action_id: int) -> bool:
	if state == State.DEFEATED or amount <= 0:
		return false
	if was_hit_by(action_id):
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
	var row := 1 if absf(facing.x) > 0.6 else (2 if facing.y < 0 else 0)
	var frame := int(anim_time * 2.4) % 2
	if velocity.length_squared() > 1:
		frame = 2 + int(anim_time * 10.0) % 2
	match state:
		State.ATTACK: frame = 4
		State.DASH: frame = 5
		State.PARRY: frame = 6
	if slash_timer > 0.0:
		frame = [4,8,9][posmod(next_attack_action_id-1001,3)]
	if absf(cinematic_lean)>0.04:
		frame = 7
	if hurt_flash_timer > 0.0 or state == State.DEFEATED:
		frame = 7
	var flip := -1.0 if facing.x < -0.10 else 1.0
	var source := Rect2(frame*48, row*48, 48,48)
	if not afterimages.is_empty():
		var tail: Vector2 = afterimages[0].pos - global_position
		BladeFX.jet(self,Vector2(0,-44),dash_dir,tail.length(),false)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.44))
	draw_circle(Vector2.ZERO, 46, Color("0c1539a8"))
	draw_arc(Vector2.ZERO, 42, 0, TAU, 28, Color("48fce4"), 5)
	draw_set_transform(Vector2.ZERO)
	var overhead := slash_timer>0 and slash_dir.y < -0.62
	if overhead:
		BladeFX.draw_student(self,flip)
	var attack_lean := cinematic_lean*0.22
	var follow := Vector2.ZERO
	if slash_timer > 0.0:
		var u := 1.0-slash_timer/SLASH_DURATION
		attack_lean = flip*slash_dir.x*0.14*sin(PI*(0.24+u*0.76))
		var variant := posmod(next_attack_action_id-1001,3)
		var reach := 16.0 if variant == 2 else 8.0
		follow = slash_dir*reach*sin(PI*(0.25+u*0.75))
		if variant == 1:
			attack_lean *= -1.0
		elif variant == 2:
			follow.y += 7.0*sin(PI*u)
	draw_set_transform(follow,attack_lean,Vector2(flip,1))
	draw_texture_rect_region(SHEET, Rect2(-72,-132,144,144), source,
			Color("ff7570") if hurt_flash_timer > 0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if not overhead:
		BladeFX.draw_student(self,flip)
	draw_rect(Rect2(-6,-6,12,12), Color.WHITE)

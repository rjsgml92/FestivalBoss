class_name PlayerController
extends CharacterBody2D

enum State {
	MOVE,
	DASH,
	ATTACK,
	PARRY,
	SKILL,
	DEFEATED,
	DOWN,
}

signal dash_started
signal dash_ready
signal adrenaline_activated
signal adrenaline_reset
signal heavy_skill_started
signal heavy_skill_impact(action_id: int, impact_pos: Vector2, radius: float, damage: int)
signal healed(amount: int, previous_hp: int)
signal hp_changed(current_hp: int, max_hp: int)
signal damaged(amount: int, action_id: int)
signal defeated()
signal attack_swing(action_id: int, origin: Vector2, direction: Vector2, attack_range: float, half_angle_rad: float, damage: int)
signal parry_succeeded(world_pos: Vector2)
signal knocked_down(direction: Vector2)
signal skidded(at: Vector2)
signal slammed(at: Vector2)
signal hit_floor(at: Vector2)
signal dazed(at: Vector2)
signal got_up(at: Vector2)

const MAX_HP: int = 100
const MOVE_SPEED: float = 660.0
const DASH_SPEED: float = 2100.0
const DASH_DURATION: float = 0.14
const DASH_COOLDOWN: float = 0.70

const ATTACK_DAMAGE: int = 20
const ATTACK_RANGE: float = 225.0
const ATTACK_HALF_ANGLE_RAD: float = deg_to_rad(58.0)
const ATTACK_STATE_DURATION: float = 0.11
const ATTACK_COOLDOWN: float = 0.20

const PARRY_WINDOW_DURATION: float = 0.15
const PARRY_COOLDOWN: float = 0.46
## The big swings (blade, roar, red packets) also accept a press this early.
const HEAVY_PARRY_EARLY := 0.26
const PARRY_RADIUS: float = 56.0
## Generous parry tuning for Festival & Practice modes (Wild stays strict).
const FESTIVAL_PARRY_WINDOW: float = 0.24
const FESTIVAL_PARRY_COOLDOWN: float = 0.34
const FESTIVAL_HEAVY_EARLY: float = 0.36
const FESTIVAL_PARRY_RADIUS: float = 74.0
const PARRY_GRACE_DURATION: float = 0.05
const PARRY_INVULN_DURATION: float = 0.35
const PARRY_MOVE_SPEED := MOVE_SPEED * 0.45

# Adrenaline (the wild mode only): fills beside the teacher, and goes off by itself when full.
# In wild mode R heavy slam has a 20s cooldown; adrenaline gives 1.5x damage + 2x speed for 10s.
const CLOSE_ZONE := 330.0
const ADRENALINE_MAX: float = 100.0
const ADRENALINE_BUFF_DURATION: float = 10.0
const ADRENALINE_DMG_MULT: float = 1.5
const ADRENALINE_SPEED_MULT: float = 2.0
const ADRENALINE_NEAR_DIST: float = 160.0
const ADRENALINE_FAR_DIST: float = 680.0
const ADRENALINE_MAX_RATE: float = 26.0

# Heavy slam (R key in wild mode, 20s cooldown): 100 base damage, interrupts active boss trajectory for 1.3s stun!
const SKILL_COOLDOWN: float = 20.0
const SKILL_DAMAGE: int = 100
const SKILL_WINDUP: float = 0.16
const SKILL_RECOVERY: float = 0.24
const SKILL_OFFSET: float = 120.0
const SKILL_RADIUS: float = 225.0

## Knockdown (docs/25d-round2-spec.md 4): impact freeze, thrown back, toppled, flat and
## trembling, then up on one knee. Control returns after 0.88 s (0.63 s when mashing).
## Untouchable from the hit until RISE_GRACE after standing, blinking through the grace.
const DOWN_IMPACT := 0.10
const DOWN_SLIDE := 0.28
const DOWN_FALL := 0.08
const DOWN_LIE := 0.30
const DOWN_RISE := 0.12
const DOWN_MASH := 0.05
const DOWN_MASH_MAX := 0.25
const DOWN_PUSH := 240.0
const DOWN_SKID_STEP := 80.0
## Carried off by the domain wave: through the air, a bounce and a skid, out cold, a stir,
## then up on the planted blade.
const BLOWN_FLY := 0.55
const BLOWN_SKID := 0.30
const BLOWN_RISE := 0.75
const BLOWN_STIR := 0.30
const BLOWN_LIFT := 60.0
const RISE_GRACE := 0.40
## Invulnerable, blinking, after taking a hit.
const HIT_GRACE := 0.80
const FRAME_HIT := 7
const FRAME_KNEEL := 10
const FRAME_LYING := 11
const FRAME_LYING_RAISED := 12
const FRAME_TOPPLE := 13

const HURTBOX_RADIUS: float = 27.0
const ARENA_MIN := Vector2(158.0, 244.0)
const ARENA_MAX := Vector2(1762.0, 960.0)
## Where the feet may go now: the fight floor, or a stretch of the corridor (hall.gd).
var area_min := ARENA_MIN
var area_max := ARENA_MAX
## The corridor walks the student round a corner or through a door, or slows the first parry down.
var led := Vector2.ZERO
var pace := 1.0
const SLASH_DURATION := 0.16
const SHEET := preload("res://assets/sprites/duelist.png")
var anim_time := 0.0
var cinematic_lean := 0.0
## A hop in place, in pixels off the floor.
var cinematic_lift := 0.0
## How the last drawing showed the body: flat on the floor or in the air, and how high.
var shown_flat := false
var shown_lift := 0.0
## A sheet frame held by the ending, or -1.
var cinematic_pose := -1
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
var parry_invuln_timer: float = 0.0
var hurt_flash_timer: float = 0.0
var parry_flash_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
const KNOCKBACK_DECAY: float = 6.5
var down_time := 0.0
var down_dir := Vector2.DOWN
var down_from := Vector2.ZERO
var down_push := 0.0
var down_skid := 0.0
var down_mash := true
var down_beats := PackedFloat32Array([DOWN_IMPACT, DOWN_SLIDE, DOWN_FALL, DOWN_LIE, DOWN_RISE])
var rise_grace := 0.0
## Physics ticks left of an impact freeze. Presses made during it act when it ends.
var hold_ticks := 0
var held_presses: Dictionary = {}
var steady_grace := false

var slash_timer: float = 0.0
var slash_dir: Vector2 = Vector2.UP
var has_adrenaline := false
var wild_mode := false
var festival_parry := false
var adrenaline: float = 0.0
var adrenaline_filling := false
var adrenaline_buff_timer: float = 0.0
## The next attack is the slam (non-wild); wild mode uses R key with SKILL_COOLDOWN.
var slam_ready := false
var skill_cooldown_timer: float = 0.0
var skill_elapsed: float = 0.0
var skill_impacted: bool = false
var skill_dir: Vector2 = Vector2.UP
var skill_impact_pos: Vector2 = Vector2.ZERO
var skill_impact_fx_timer: float = 0.0
var next_attack_action_id: int = 1000
var wait_for_release := false
# The recorder can supply a virtual cursor without taking over the desktop mouse.
var read_cursor: Callable = get_global_mouse_position
var hit_action_ids: Dictionary = {}
var afterimages: Array[Dictionary] = []
var since_parry := 99.0
## The cel drawn last, for the wild mode's colored ghosts.
var sheet_cel := Rect2()
var sheet_flip := 1.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	reset_for_round(global_position)

func reset_for_round(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	state = State.MOVE
	anim_time = 0
	cinematic_lean = 0.0
	cinematic_lift = 0.0
	cinematic_pose = -1
	hp = MAX_HP
	facing = Vector2.UP
	dash_dir = Vector2.UP
	controls_enabled = true
	state_timer = 0.0
	dash_cooldown_timer = 0.0
	attack_cooldown_timer = 0.0
	parry_cooldown_timer = 0.0
	parry_grace_timer = 0.0
	parry_invuln_timer = 0.0
	hurt_flash_timer = 0.0
	parry_flash_timer = 0.0
	knockback_velocity = Vector2.ZERO
	down_time = 0.0
	down_push = 0.0
	rise_grace = 0.0
	hold_ticks = 0
	held_presses.clear()
	slash_timer = 0.0
	adrenaline = 0.0
	adrenaline_buff_timer = 0.0
	slam_ready = false
	skill_cooldown_timer = 0.0
	skill_elapsed = 0.0
	skill_impacted = false
	skill_impact_fx_timer = 0.0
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

## Hitstop: the body and every timer hold still for some physics ticks.
func hold(ticks: int) -> void:
	hold_ticks = maxi(hold_ticks, ticks)

func _pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action) or held_presses.has(action)

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		_update_fallen(delta)
		return
	if hold_ticks > 0:
		hold_ticks -= 1
		for action: StringName in [&"dodge", &"parry", &"attack", &"heavy_skill"]:
			if Input.is_action_just_pressed(action):
				held_presses[action] = true
		queue_redraw()
		return
	_step(delta)
	held_presses.clear()

func _step(delta: float) -> void:
	var was_charging := dash_cooldown_timer > 0.0
	dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	if was_charging and dash_cooldown_timer <= 0.0 and controls_enabled and state != State.DEFEATED:
		dash_ready.emit()
	attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	parry_cooldown_timer = maxf(0.0, parry_cooldown_timer - delta)
	parry_grace_timer = maxf(0.0, parry_grace_timer - delta)
	since_parry += delta
	parry_invuln_timer = maxf(0.0, parry_invuln_timer - delta)
	skill_cooldown_timer = maxf(0.0, skill_cooldown_timer - delta)
	skill_impact_fx_timer = maxf(0.0, skill_impact_fx_timer - delta)
	hurt_flash_timer = maxf(0.0, hurt_flash_timer - delta)
	parry_flash_timer = maxf(0.0, parry_flash_timer - delta)
	slash_timer = maxf(0.0, slash_timer - delta)
	rise_grace = maxf(0.0, rise_grace - delta)
	_update_adrenaline(delta)
	_update_afterimages(delta)

	# A body on the floor keeps getting up through cutscenes too.
	if state == State.DEFEATED or (not controls_enabled and state != State.DOWN):
		velocity = Vector2.ZERO
		queue_redraw()
		return

	anim_time += delta
	if not Input.is_action_pressed("attack") and not Input.is_action_just_pressed("attack"):
		wait_for_release = false
	if state == State.DOWN:
		_update_down(delta)
	else:
		_update_control(delta)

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

## Out of health: thrown back a little, down, and staying down.
func _update_fallen(delta: float) -> void:
	hurt_flash_timer = maxf(0.0, hurt_flash_timer - delta)
	velocity = Vector2.ZERO
	var before := down_time
	down_time += delta
	var u := clampf((down_time - down_beats[0]) / down_beats[1], 0.0, 1.0)
	global_position = constrained_feet(down_from + down_dir * down_push * (1.0 - pow(1.0 - u, 3.0)))
	if before < _beat_end(1) and down_time >= _beat_end(1):
		hit_floor.emit(global_position)
	queue_redraw()

func _update_down(delta: float) -> void:
	velocity = Vector2.ZERO
	var before := down_time
	down_time += delta
	var floor_at := _beat_end(1)
	var lie_at := _beat_end(2)
	# Thrown back: ease-out cubic over the slide. A wall or the teacher stops it on the spot.
	if down_push > 0.0 and down_time > down_beats[0]:
		var u := clampf((down_time - down_beats[0]) / down_beats[1], 0.0, 1.0)
		var travel := down_push * (1.0 - pow(1.0 - u, 3.0))
		var want := down_from + down_dir * travel
		var placed := constrained_feet(want)
		global_position = placed
		while travel >= down_skid:
			skidded.emit(down_from + down_dir * down_skid)
			down_skid += DOWN_SKID_STEP
		if placed.distance_to(want) > 1.0:
			down_push = 0.0
			slammed.emit(placed)
	if before < floor_at and down_time >= floor_at:
		hit_floor.emit(global_position)
	if not down_mash and down_time > floor_at and down_time < lie_at and int(before / 0.09) != int(down_time / 0.09):
		skidded.emit(global_position)
	if before < lie_at and down_time >= lie_at:
		dazed.emit(global_position)
	# Every fresh key press before the rise shortens the struggle, up to DOWN_MASH_MAX.
	if down_mash and controls_enabled and down_time < _beat_end(3) and _mash_pressed():
		var cut := minf(DOWN_MASH, down_beats[3] - (DOWN_LIE - DOWN_MASH_MAX))
		down_beats[3] -= maxf(0.0, cut)
	if down_time >= _beat_end(4):
		state = State.MOVE
		state_timer = 0.0
		rise_grace = RISE_GRACE
		got_up.emit(global_position)

## Ends a knockdown at once, e.g. when a cutscene hands control back.
func stand_up() -> void:
	if state != State.DOWN:
		return
	state = State.MOVE
	state_timer = 0.0
	rise_grace = RISE_GRACE
	got_up.emit(global_position)
	queue_redraw()

func _beat_end(beat: int) -> float:
	var t := 0.0
	for i in beat + 1:
		t += down_beats[i]
	return t

func _mash_pressed() -> bool:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"dodge", &"attack", &"parry"]:
		if Input.is_action_just_pressed(action):
			return true
	return false

## 0 impact freeze, 1 thrown back, 2 toppling, 3 flat and trembling, 4 rising; -1 standing.
func down_phase() -> int:
	if state != State.DOWN and state != State.DEFEATED:
		return -1
	for beat in 4:
		if down_time < _beat_end(beat):
			return beat
	return 4

## Progress 0..1 through the current knockdown beat.
func down_beat_progress() -> float:
	var beat := down_phase()
	if beat < 0 or down_beats[beat] <= 0.0:
		return 1.0
	return clampf((down_time - (_beat_end(beat) - down_beats[beat])) / down_beats[beat], 0.0, 1.0)

## Seconds left before the player can act again, for the teacher's pacing and tests.
func down_left() -> float:
	return maxf(0.0, _beat_end(4) - down_time) if state == State.DOWN else 0.0

func _update_control(delta: float) -> void:
	var move_input := _get_move_input()
	if state == State.DASH and state_timer <= 0.0:
		state = State.MOVE
	# Defensive input takes precedence while holding the attack button.
	if state == State.ATTACK and (
			(_pressed(&"dodge") and dash_cooldown_timer <= 0.0)
			or (_pressed(&"parry") and can_start_parry())
			or (wild_mode and _pressed(&"heavy_skill") and can_start_heavy_skill())):
		slash_timer = 0.0
		state = State.MOVE
	if move_input != Vector2.ZERO and state == State.MOVE:
		facing = move_input

	match state:
		State.MOVE:
			if led != Vector2.ZERO:
				# Being walked somewhere: only the feet move.
				velocity = led * MOVE_SPEED * pace
				global_position += velocity * delta
			elif _pressed(&"dodge") and dash_cooldown_timer <= 0.0:
				_start_dash(move_input)
			elif _pressed(&"parry") and can_start_parry():
				_start_parry()
			elif wild_mode and _pressed(&"heavy_skill") and can_start_heavy_skill():
				_start_heavy_skill()
			elif not wait_for_release and attack_cooldown_timer <= 0.0 and (
					_pressed(&"attack") or Input.is_action_pressed("attack")):
				if not wild_mode and can_start_heavy_skill():
					_start_heavy_skill()
				else:
					_start_attack()
			else:
				velocity = move_input * MOVE_SPEED * pace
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
		State.SKILL:
			skill_elapsed += delta
			velocity = Vector2.ZERO
			if not skill_impacted and skill_elapsed >= SKILL_WINDUP:
				skill_impacted = true
				skill_impact_pos = (global_position + skill_dir * SKILL_OFFSET).clamp(area_min, area_max)
				skill_impact_fx_timer = 0.36
				var action_id := next_attack_action_id
				next_attack_action_id += 1
				heavy_skill_impact.emit(action_id, skill_impact_pos, SKILL_RADIUS, get_skill_damage())
			if skill_elapsed >= SKILL_WINDUP + SKILL_RECOVERY:
				state = State.MOVE

func constrained_feet(feet: Vector2, crossing: bool = false) -> Vector2:
	# A charging or vanished (stealth/airborne) teacher is not a physical wall on the floor.
	if obstacle is BossController and (obstacle.charging() or obstacle.is_vanished()):
		crossing = true
	if obstacle and not crossing:
		var separation := feet - obstacle.global_position
		if separation.length_squared() < 94.0 * 94.0:
			var normal := separation.normalized() if separation.length_squared() > 0.01 else dash_dir
			feet = obstacle.global_position + 94.0 * normal
	return feet.clamp(area_min, area_max)

func parry_step(delta: float) -> Vector2:
	return _get_move_input() * PARRY_MOVE_SPEED * delta

func _get_move_input() -> Vector2:
	if led != Vector2.ZERO:
		return led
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
	var spd_div := attack_pace()
	state_timer = ATTACK_STATE_DURATION / spd_div
	attack_cooldown_timer = ATTACK_COOLDOWN / spd_div
	var to_mouse: Vector2 = read_cursor.call() - get_body_center()
	slash_dir = to_mouse.normalized() if to_mouse.length_squared() > 16.0 else facing
	facing = slash_dir
	slash_timer = SLASH_DURATION / spd_div
	var action_id := next_attack_action_id
	next_attack_action_id += 1
	attack_swing.emit(action_id, get_body_center(), slash_dir, ATTACK_RANGE, ATTACK_HALF_ANGLE_RAD, get_attack_damage())

func _start_heavy_skill() -> void:
	slash_timer = 0.0
	state = State.SKILL
	velocity = Vector2.ZERO
	skill_elapsed = 0.0
	skill_impacted = false
	if wild_mode:
		skill_cooldown_timer = SKILL_COOLDOWN
	else:
		slam_ready = false
	var to_mouse: Vector2 = read_cursor.call() - get_body_center()
	skill_dir = to_mouse.normalized() if to_mouse.length_squared() > 16.0 else facing
	facing = skill_dir
	heavy_skill_started.emit()

func _start_parry() -> void:
	slash_timer = 0.0
	state = State.PARRY
	velocity = Vector2.ZERO
	state_timer = get_parry_window()
	since_parry = 0.0
	parry_cooldown_timer = get_parry_cooldown()
	var to_mouse: Vector2 = read_cursor.call() - get_body_center()
	if to_mouse.length_squared() > 16.0:
		facing = to_mouse.normalized()

func trigger_test_attack(aim_direction: Vector2) -> int:
	var dir := aim_direction.normalized() if aim_direction.length_squared() > 0.0 else Vector2.UP
	slash_dir = dir
	facing = dir
	var spd_div := attack_pace()
	slash_timer = SLASH_DURATION / spd_div
	attack_cooldown_timer = ATTACK_COOLDOWN / spd_div
	var action_id := next_attack_action_id
	next_attack_action_id += 1
	attack_swing.emit(action_id, get_body_center(), slash_dir, ATTACK_RANGE, ATTACK_HALF_ANGLE_RAD, get_attack_damage())
	return action_id

func trigger_test_heavy_skill(aim_direction: Vector2) -> void:
	var dir := aim_direction.normalized() if aim_direction.length_squared() > 0.0 else Vector2.UP
	slash_timer = 0.0
	state = State.SKILL
	velocity = Vector2.ZERO
	skill_elapsed = 0.0
	skill_impacted = false
	if wild_mode:
		skill_cooldown_timer = SKILL_COOLDOWN
	else:
		slam_ready = false
	skill_dir = dir
	facing = dir
	heavy_skill_started.emit()

func trigger_test_dash(dir: Vector2 = Vector2.RIGHT) -> void:
	_start_dash(dir.normalized())

func trigger_test_parry() -> void:
	_start_parry()

## Whether apply_damage would land this action now.
func can_be_hit(action_id: int) -> bool:
	return state != State.DEFEATED and not is_invulnerable() and not was_hit_by(action_id)

func is_invulnerable() -> bool:
	return state == State.DASH or state == State.DOWN or rise_grace > 0.0

func is_parry_protected() -> bool:
	return parry_invuln_timer > 0.0

func can_start_parry() -> bool:
	return controls_enabled and state in [State.MOVE, State.ATTACK] and parry_cooldown_timer <= 0.0

func can_start_heavy_skill() -> bool:
	if wild_mode:
		return controls_enabled and state in [State.MOVE, State.ATTACK] and skill_cooldown_timer <= 0.0
	return controls_enabled and state in [State.MOVE, State.ATTACK] and slam_ready

func get_skill_ready_ratio() -> float:
	if wild_mode:
		return clampf(1.0 - (skill_cooldown_timer / SKILL_COOLDOWN), 0.0, 1.0)
	return 1.0 if slam_ready else 0.0

func is_adrenaline_active() -> bool:
	return adrenaline_buff_timer > 0.0

func get_adrenaline_ratio() -> float:
	if is_adrenaline_active():
		return clampf(adrenaline_buff_timer / ADRENALINE_BUFF_DURATION, 0.0, 1.0)
	return clampf(adrenaline / ADRENALINE_MAX, 0.0, 1.0)

func get_attack_damage() -> int:
	return roundi(ATTACK_DAMAGE * ADRENALINE_DMG_MULT) if is_adrenaline_active() else ATTACK_DAMAGE

func get_attack_cooldown() -> float:
	return ATTACK_COOLDOWN / attack_pace()

func get_skill_damage() -> int:
	return roundi(SKILL_DAMAGE * ADRENALINE_DMG_MULT) if is_adrenaline_active() else SKILL_DAMAGE

func _update_adrenaline(delta: float) -> void:
	adrenaline_filling = false
	if not has_adrenaline or state == State.DEFEATED:
		return
	if adrenaline_buff_timer > 0.0:
		adrenaline_buff_timer = maxf(0.0, adrenaline_buff_timer - delta)
		adrenaline = (adrenaline_buff_timer / ADRENALINE_BUFF_DURATION) * ADRENALINE_MAX
		if adrenaline_buff_timer <= 0.0:
			adrenaline = 0.0
		return
	if not controls_enabled or obstacle == null:
		return
	if obstacle is BossController and (obstacle.state in [BossController.State.TRANSITION, BossController.State.DEFEATED] or obstacle.is_vanished()):
		return
	var rate := 0.0
	var dist := global_position.distance_to(obstacle.global_position)
	if dist < ADRENALINE_FAR_DIST:
		var closeness := clampf(1.0 - (dist - ADRENALINE_NEAR_DIST) / (ADRENALINE_FAR_DIST - ADRENALINE_NEAR_DIST), 0.0, 1.0)
		rate = ADRENALINE_MAX_RATE * (0.18 + 0.82 * closeness)
	adrenaline_filling = rate > 0.0 and dist <= CLOSE_ZONE
	adrenaline = minf(ADRENALINE_MAX, adrenaline + rate * delta)
	if adrenaline >= ADRENALINE_MAX:
		adrenaline_buff_timer = ADRENALINE_BUFF_DURATION
		slam_ready = not wild_mode
		adrenaline_activated.emit()

func attack_pace() -> float:
	if not is_adrenaline_active():
		return 1.0
	return ADRENALINE_SPEED_MULT

func _lose_adrenaline() -> void:
	if adrenaline <= 0.0 and adrenaline_buff_timer <= 0.0:
		return
	adrenaline = 0.0
	adrenaline_buff_timer = 0.0
	slam_ready = false
	adrenaline_reset.emit()

func get_parry_window() -> float:
	return FESTIVAL_PARRY_WINDOW if festival_parry else PARRY_WINDOW_DURATION

func get_parry_cooldown() -> float:
	return FESTIVAL_PARRY_COOLDOWN if festival_parry else PARRY_COOLDOWN

func get_heavy_parry_early() -> float:
	return FESTIVAL_HEAVY_EARLY if festival_parry else HEAVY_PARRY_EARLY

func is_parrying() -> bool:
	return (state == State.PARRY and state_timer > 0.0) or parry_grace_timer > 0.0

func can_block_heavy() -> bool:
	if wild_mode:
		return is_parrying()
	return is_parrying() or (since_parry <= get_heavy_parry_early() and state in [State.MOVE, State.ATTACK])

func on_parry_success() -> void:
	since_parry = 99.0
	parry_cooldown_timer = 0.0
	parry_grace_timer = PARRY_GRACE_DURATION
	parry_invuln_timer = PARRY_INVULN_DURATION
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
	return FESTIVAL_PARRY_RADIUS if festival_parry else PARRY_RADIUS

func get_dash_ready_ratio() -> float:
	return clampf(1.0 - (dash_cooldown_timer / DASH_COOLDOWN), 0.0, 1.0)

func get_parry_ready_ratio() -> float:
	return clampf(1.0 - (parry_cooldown_timer / get_parry_cooldown()), 0.0, 1.0)

func apply_knockback(impulse: Vector2) -> void:
	if state == State.DEFEATED or is_invulnerable() or is_parry_protected():
		return
	knockback_velocity = impulse

## Thrown off the feet along direction for push px. A cutscene that moves the body itself
## passes push 0 and stand_in, the seconds until it must be standing: no freeze, no mashing.
func knock_down(direction: Vector2, push: float = DOWN_PUSH, stand_in: float = -1.0) -> void:
	if state in [State.DEFEATED, State.DOWN] or ((state == State.DASH or parry_invuln_timer > 0.0) and stand_in < 0.0):
		return
	down_dir = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.DOWN
	down_from = global_position
	down_push = push
	down_skid = DOWN_SKID_STEP
	down_mash = stand_in < 0.0
	if stand_in < 0.0:
		down_beats = PackedFloat32Array([DOWN_IMPACT, DOWN_SLIDE, DOWN_FALL, DOWN_LIE, DOWN_RISE])
	else:
		var lie := maxf(0.1, stand_in - BLOWN_FLY - BLOWN_SKID - BLOWN_RISE)
		down_beats = PackedFloat32Array([0.0, BLOWN_FLY, BLOWN_SKID, lie, BLOWN_RISE])
		# Little time left: every beat shrinks in proportion so the stand-up still lands on time.
		var total := BLOWN_FLY + BLOWN_SKID + lie + BLOWN_RISE
		var fit := maxf(stand_in, 0.3) / total
		if fit < 1.0:
			for i in down_beats.size():
				down_beats[i] *= fit
	knockback_velocity = Vector2.ZERO
	facing = -down_dir
	state = State.DOWN
	state_timer = 0.0
	down_time = 0.0
	slash_timer = 0.0
	velocity = Vector2.ZERO
	afterimages.clear()
	knocked_down.emit(down_dir)
	queue_redraw()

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
	rise_grace = HIT_GRACE
	_lose_adrenaline()
	hp_changed.emit(hp, MAX_HP)
	damaged.emit(amount, action_id)
	if hp <= 0:
		state = State.DEFEATED
		velocity = Vector2.ZERO
		rise_grace = 0.0
		var away := global_position - obstacle.global_position if obstacle else Vector2.DOWN
		down_dir = away.normalized() if away.length_squared() > 1.0 else Vector2.DOWN
		down_from = global_position
		down_push = 120.0
		down_time = 0.0
		down_beats = PackedFloat32Array([0.10, 0.28, DOWN_FALL, 1000.0, 1.0])
		defeated.emit()
	queue_redraw()
	return true

func _update_afterimages(delta: float) -> void:
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["alpha"] = float(afterimages[i]["alpha"]) - delta * 5.8
		if float(afterimages[i]["alpha"]) <= 0.0:
			afterimages.remove_at(i)

## Three stars circling over the head of the lying cels: small and quick when dazed, big and
## slow when out cold.
func _draw_daze(head: float) -> void:
	var cold := not down_mash and state == State.DOWN
	var center := Vector2(39.0 * head, -96.0 if cold else -78.0)
	var size := 2.0 if cold else 1.0
	for i in 3:
		var a := down_time * TAU / (1.0 if cold else 0.3) + i * TAU / 3.0
		var p := (center + Vector2(cos(a) * 27.0 * (1.5 if cold else 1.0), sin(a) * 9.0 * size)).snapped(Vector2(3, 3))
		var tint := Color("ffd35a") if cold else (Color("ffed83") if i % 2 == 0 else Color("fffdf0"))
		if cold:
			draw_rect(Rect2(p - Vector2(12, 6), Vector2(24, 12)), Color("101127"))
			draw_rect(Rect2(p - Vector2(6, 12), Vector2(12, 24)), Color("101127"))
		draw_rect(Rect2(p - Vector2(4.5, 1.5) * size, Vector2(9, 3) * size), tint)
		draw_rect(Rect2(p - Vector2(1.5, 4.5) * size, Vector2(3, 9) * size), tint)

func _draw() -> void:
	var row := 1 if absf(facing.x) > 0.6 else (2 if facing.y < 0 else 0)
	var frame := int(anim_time * 2.4) % 2
	if velocity.length_squared() > 1:
		frame = 2 + int(anim_time * 10.0) % 2
	match state:
		State.ATTACK: frame = 4
		State.DASH: frame = 5
		State.PARRY: frame = 6
		State.SKILL: frame = 4 if skill_elapsed < SKILL_WINDUP else 9
	if slash_timer > 0.0:
		frame = [4,8,9][posmod(next_attack_action_id-1001,3)]
	if absf(cinematic_lean)>0.04:
		frame = 7
	if hurt_flash_timer > 0.0 or state == State.DEFEATED:
		frame = 7
	if cinematic_pose >= 0:
		frame = cinematic_pose
	var flip := -1.0 if facing.x < -0.10 else 1.0
	# Knockdown cels move in whole sprite pixels (3 world px) only.
	var lift := 0.0
	var flat := false
	var beat := down_phase()
	if beat >= 0:
		var u := down_beat_progress()
		var head := 1.0 if down_dir.x >= 0.0 else -1.0
		match beat:
			_ when not down_mash and state == State.DOWN:
				# Out of a cutscene's wave: everything below, longer and higher.
				if beat < 4:
					row = 0
					flip = head
				if beat <= 1:
					frame = FRAME_HIT if u < 0.12 else (FRAME_TOPPLE if u < 0.45 else FRAME_LYING)
					lift = snappedf(BLOWN_LIFT * 4.0 * u * (1.0 - u), 3.0)
				elif beat == 2:
					flat = true
					frame = FRAME_LYING
					lift = snappedf(24.0 * sin(PI * clampf(u / 0.55, 0.0, 1.0)), 3.0)
				elif beat == 3:
					flat = true
					var left := (1.0 - u) * down_beats[3]
					frame = FRAME_LYING_RAISED if left < BLOWN_STIR and fmod(left, 0.2) < 0.1 else FRAME_LYING
				else:
					flat = u < 0.18
					if flat:
						row = 0
						flip = head
					frame = FRAME_LYING_RAISED if flat else (FRAME_KNEEL if u < 0.78 else 0)
			0, 1:
				frame = FRAME_HIT
			2:
				row = 0
				flip = head
				flat = u >= 0.35
				frame = FRAME_LYING if flat else FRAME_TOPPLE
				if flat:
					lift = snappedf(18.0 * sin(PI * (u - 0.35) / 0.65), 3.0)
			3:
				row = 0
				flip = head
				flat = true
				frame = FRAME_LYING if state == State.DEFEATED or int(down_time * 30.0) % 2 == 0 else FRAME_LYING_RAISED
			4:
				frame = FRAME_KNEEL if u < 0.6 else 0
	var source := Rect2(frame*48, row*48, 48,48)
	if not afterimages.is_empty():
		var tail: Vector2 = afterimages[0].pos - global_position
		BladeFX.jet(self,Vector2(0,-44),dash_dir,tail.length(),false,false,wild_mode)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.5 if flat else 1.0,0.44))
	draw_circle(Vector2.ZERO, 46, Color("14040a" if wild_mode else "0c1539", 0.66))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.44))
	var foot_col := Color("d91a3c" if not is_adrenaline_active() else "ff2e4d") if wild_mode else Color("ff8f3a" if is_adrenaline_active() else "48fce4")
	draw_arc(Vector2.ZERO, 42, 0, TAU, 28, Color(foot_col, 0.45 if beat >= 0 else 1.0), 6 if is_adrenaline_active() else 5)
	if is_adrenaline_active():
		var pulse := 0.5 + 0.5 * sin(anim_time * 18.0)
		var adr_ring := Color(0.88, 0.08, 0.22, 0.82) if wild_mode else Color(1.0, 0.58, 0.16, 0.72)
		draw_arc(Vector2.ZERO, 54.0 + pulse * 10.0, 0, TAU, 28, adr_ring, 4)
	draw_set_transform(Vector2.ZERO)
	if state == State.SKILL and skill_elapsed < SKILL_WINDUP:
		lift = maxf(lift, 48.0 * sin(PI * clampf(skill_elapsed / SKILL_WINDUP, 0.0, 1.0)))
	lift = maxf(lift, cinematic_lift)
	shown_flat = flat
	shown_lift = lift
	if beat == 1 and not down_mash and state == State.DOWN:
		# Air torn open behind the body.
		for k in 5:
			var side := down_dir.orthogonal() * (k - 2) * 17.0
			BladeFX.shard(self, Vector2(0, -34 - lift) + side - down_dir * (52.0 + 20.0 * (k % 3)), -down_dir, 150.0 * (1.0 - down_beat_progress()) + 20.0, 7.0, Color(Color("ff9aa8") if k % 2 else Color.WHITE, 0.8 * (1.0 - down_beat_progress())))
	if skill_impact_fx_timer > 0.0:
		var u := 1.0 - (skill_impact_fx_timer / 0.36)
		var power := 1.0 - u
		var rel := skill_impact_pos - global_position
		if wild_mode:
			draw_circle(rel, SKILL_RADIUS * (0.35 + 0.65 * u), Color(0.32, 0.02, 0.08, 0.42 * power))
			draw_arc(rel, SKILL_RADIUS * (0.25 + 0.85 * u), 0, TAU, 36, Color(0.14, 0.01, 0.04, power), 18.0 * power)
			draw_arc(rel, SKILL_RADIUS * (0.25 + 0.85 * u), 0, TAU, 36, Color(0.92, 0.12, 0.28, power), 10.0 * power)
			draw_arc(rel, SKILL_RADIUS * (0.15 + 0.70 * u), 0, TAU, 32, Color(1.0, 0.82, 0.86, power), 5.0 * power)
			for k in 10:
				var ang := k * TAU / 10.0 + 0.15
				var ray := Vector2.from_angle(ang)
				BladeFX.shard(self, rel + ray * SKILL_RADIUS * (0.3 + 0.6 * u), ray, 72.0 * power, 11.0 * power, Color(0.18, 0.01, 0.05, power))
				BladeFX.shard(self, rel + ray * SKILL_RADIUS * (0.3 + 0.6 * u), ray, 58.0 * power, 6.0 * power, Color(0.95, 0.16, 0.32, power))
			if u < 0.55:
				var bp := 1.0 - u / 0.55
				BladeFX.shard(self, rel + Vector2(0, -110.0 * bp), Vector2.UP, 155.0 * bp, 28.0 * bp, Color(0.18, 0.01, 0.05, bp))
				BladeFX.shard(self, rel + Vector2(0, -110.0 * bp), Vector2.UP, 145.0 * bp, 18.0 * bp, Color(0.86, 0.09, 0.24, bp))
				BladeFX.shard(self, rel + Vector2(0, -110.0 * bp), Vector2.UP, 128.0 * bp, 7.0 * bp, Color(1.0, 0.85, 0.88, bp))
		else:
			draw_circle(rel, SKILL_RADIUS * (0.35 + 0.65 * u), Color(0.35, 0.96, 1.0, 0.24 * power))
			draw_arc(rel, SKILL_RADIUS * (0.25 + 0.85 * u), 0, TAU, 40, Color(1.0, 0.96, 0.82, power), 14.0 * power)
			draw_arc(rel, SKILL_RADIUS * (0.15 + 0.70 * u), 0, TAU, 36, Color(1.0, 0.72, 0.24, power), 8.0 * power)
			for k in 10:
				var ang := k * TAU / 10.0 + 0.15
				var ray := Vector2.from_angle(ang)
				BladeFX.shard(self, rel + ray * SKILL_RADIUS * (0.3 + 0.6 * u), ray, 68.0 * power, 10.0 * power, Color(1.0, 0.95, 0.75, power))
			if u < 0.55:
				var bp := 1.0 - u / 0.55
				BladeFX.shard(self, rel + Vector2(0, -110.0 * bp), Vector2.UP, 145.0 * bp, 24.0 * bp, Color(0.45, 0.98, 1.0, bp))
				BladeFX.shard(self, rel + Vector2(0, -110.0 * bp), Vector2.UP, 130.0 * bp, 11.0 * bp, Color(1.0, 1.0, 1.0, bp))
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
	if beat >= 0:
		attack_lean = 0.0
	var tone := Color("ff7570") if hurt_flash_timer > 0 and beat < 0 else Color.WHITE
	if is_adrenaline_active() and tone == Color.WHITE:
		tone = Color.WHITE.lerp(Color("ffae6b"), 0.35 + 0.25 * sin(anim_time * 9.0))
	# Blink at 10 Hz while the getting-up grace lasts, so its end is visible.
	# With reduced flashing the body stays evenly faded instead.
	if rise_grace > 0.0 and beat < 0:
		if steady_grace:
			tone.a = 0.6
		elif int(rise_grace * 20.0) % 2 == 1:
			tone.a = 0.35
	draw_set_transform(follow + Vector2(0, -lift),attack_lean,Vector2(flip,1))
	draw_texture_rect_region(SHEET, Rect2(-72,-132,144,144), source, tone)
	sheet_cel = source
	sheet_flip = flip
	draw_set_transform(Vector2.ZERO)
	if not overhead:
		BladeFX.draw_student(self,flip)
	if beat == 3 and (down_mash or down_beat_progress() * down_beats[3] > 0.12):
		_draw_daze(1.0 if down_dir.x >= 0.0 else -1.0)
	draw_rect(Rect2(-6,-6,12,12), Color.WHITE)

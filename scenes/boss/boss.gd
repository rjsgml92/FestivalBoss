class_name BossController
extends CharacterBody2D

enum State {
	IDLE,
	TELEGRAPH,
	ACTIVE,
	RECOVER,
	STUNNED,
	DEFEATED,
}

signal hp_changed(current_hp: int, max_hp: int)
signal state_changed(new_state: int, pattern_name: String, hint_text: String)
signal damaged(amount: int, action_id: int)
signal stunned(duration: float)
signal code_parried(world_pos: Vector2)
signal damage_player_requested(amount: int, action_id: int, source_pattern: StringName)
signal defeated()

# Real teacher name intentionally withheld until consent is confirmed (see AGENTS.md).
const BOSS_DISPLAY_NAME: String = "[정보실의 절대자]"
const MAX_HP: int = 1000
const HURTBOX_RADIUS: float = 78.0
const GLASSES_OFFSET := Vector2(0.0, -108.0)
const BODY_CENTER_OFFSET := Vector2(0.0, -54.0)

const INITIAL_IDLE_DURATION: float = 0.55
const STUN_DURATION: float = 1.3

# Pattern 1: AI Glasses Beam (expanded 110 deg sweep, full 1920x1080 reach)
const BEAM_SPAN_RAD: float = deg_to_rad(110.0)
const BEAM_LENGTH: float = 1500.0
const BEAM_HALF_WIDTH: float = 28.0

# Pattern 2: Code Transmission (fast 7-projectile fan spread)
const CODE_COUNT: int = 7
const CODE_FAN_STEP_RAD: float = deg_to_rad(11.0)
const CODE_SPEED: float = 1150.0
const CODE_REFLECT_SPEED: float = 1750.0
const CODE_RADIUS: float = 28.0

# Pattern 3: Error Zone (1920x1080 grid = 19x10 tiles of 96px, 3 predictive 5x5 squares)
const GRID_ORIGIN := Vector2(48.0, 48.0)
const GRID_TILE_SIZE: float = 96.0
const GRID_COLS: int = 19
const GRID_ROWS: int = 10
const ERROR_ZONE_COUNT: int = 3
const ERROR_ZONE_SPAWN_INTERVAL: float = 0.42
const ERROR_ZONE_HALF_EXTENT: int = 2 # 5x5 square (-2..+2 in both X and Y)
const ERROR_ZONE_LEAD_DISTANCE: float = 240.0 # ~2.5 tiles ahead in player's movement direction

# Reactive Anti-Melee Pattern: Mic Shockwave (사자후)
const MIC_PATTERN_PATH: String = "res://resources/patterns/mic_shockwave.tres"
const MIC_TRIGGER_RADIUS: float = GRID_TILE_SIZE * 3.0 # 3 tiles (288px)
const MIC_AOE_RADIUS: float = GRID_TILE_SIZE * 3.5 # 336px
const MIC_BASE_CHANCE: float = 0.20
const MIC_CHANCE_PER_SEC: float = 0.25
const MIC_MAX_CHANCE: float = 0.85
const MIC_KNOCKBACK_SPEED: float = 1550.0

const PATTERN_PATHS: Array[String] = [
	"res://resources/patterns/glasses_beam.tres",
	"res://resources/patterns/code_transmission.tres",
	"res://resources/patterns/error_zone.tres",
]

var patterns: Array[BossPatternData] = []
var mic_pattern: BossPatternData = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var state: int = State.IDLE
var hp: int = MAX_HP
var active_enabled: bool = true

var pattern_index: int = 0
var current_pattern: BossPatternData = null
var current_action_id: int = 1
var state_timer: float = 0.0
var state_duration: float = 0.0
var hurt_flash_timer: float = 0.0
var hit_action_ids: Dictionary = {}

# Proximity tracking for Mic Shockwave
var close_range_time: float = 0.0
var last_was_mic_wave: bool = false
var mic_knockback_applied: bool = false

# Pattern 1: AI Glasses Beam
var beam_sweep_dir: int = 1 # 1: left->right, -1: right->left
var beam_start_angle: float = PI * 0.5
var beam_end_angle: float = PI * 0.5
var beam_current_angle: float = PI * 0.5

# Pattern 2: Code Transmission (7-way fan)
var code_projectiles: Array[Dictionary] = []
var code_aim_dir: Vector2 = Vector2.DOWN

# Pattern 3: Error Zone (3 staggered 3x3 squares centered on player)
var error_zones: Array[Dictionary] = []
var error_zones_remaining: int = 0
var error_spawn_timer: float = 0.0
var error_zones_spawned_this_pattern: int = 0

var target_player: PlayerController = null

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_load_patterns()
	reset_for_round(Vector2(960.0, 290.0))

func _load_patterns() -> void:
	patterns.clear()
	for path in PATTERN_PATHS:
		var res := load(path) as BossPatternData
		if res != null:
			patterns.append(res)
	if patterns.is_empty():
		var p1 := BossPatternData.new()
		p1.pattern_id = &"glasses_beam"
		p1.display_name = "AI 안경 빔 (광각 110°)"
		p1.counterplay_hint = "Space 대시로 고속 회피"
		p1.damage = 35
		p1.telegraph_duration = 0.62
		p1.active_duration = 0.58
		p1.recover_duration = 0.50
		var p2 := BossPatternData.new()
		p2.pattern_id = &"code_transmission"
		p2.display_name = "코드 전송 (7연발 부채꼴)"
		p2.counterplay_hint = "우클릭 패링으로 반사"
		p2.damage = 30
		p2.telegraph_duration = 0.55
		p2.active_duration = 2.2
		p2.recover_duration = 0.45
		var p3 := BossPatternData.new()
		p3.pattern_id = &"error_zone"
		p3.display_name = "오류 구역 (예측 3연속 5×5)"
		p3.counterplay_hint = "WASD·대시로 예측 경로 회피"
		p3.damage = 25
		p3.telegraph_duration = 0.72
		p3.active_duration = 0.36
		p3.recover_duration = 0.52
		patterns = [p1, p2, p3]
	mic_pattern = load(MIC_PATTERN_PATH) as BossPatternData
	if mic_pattern == null:
		mic_pattern = BossPatternData.new()
		mic_pattern.pattern_id = &"mic_shockwave"
		mic_pattern.display_name = "마이크 음파 (사자후)"
		mic_pattern.counterplay_hint = "범위 밖으로 이탈 · Space 대시"
		mic_pattern.damage = 25
		mic_pattern.telegraph_duration = 0.58
		mic_pattern.active_duration = 0.38
		mic_pattern.recover_duration = 0.55

func set_target_player(player: PlayerController) -> void:
	target_player = player

func set_active_enabled(enabled: bool) -> void:
	active_enabled = enabled

func reset_for_round(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = MAX_HP
	active_enabled = true
	pattern_index = 0
	current_pattern = null
	current_action_id = 1
	hurt_flash_timer = 0.0
	hit_action_ids.clear()
	beam_sweep_dir = 1
	close_range_time = 0.0
	last_was_mic_wave = false
	mic_knockback_applied = false
	rng.seed = 20261218
	_clear_hazards()
	_enter_state(State.IDLE, INITIAL_IDLE_DURATION, "전투 개시 (극상)", "패턴 준비 중...")
	hp_changed.emit(hp, MAX_HP)
	queue_redraw()

func _clear_hazards() -> void:
	code_projectiles.clear()
	error_zones.clear()
	error_zones_remaining = 0
	error_spawn_timer = 0.0
	error_zones_spawned_this_pattern = 0
	mic_knockback_applied = false

func _enter_state(new_state: int, duration: float, title: String, hint: String) -> void:
	state = new_state
	state_timer = duration
	state_duration = maxf(duration, 0.001)
	state_changed.emit(state, title, hint)
	queue_redraw()

func get_body_center() -> Vector2:
	return global_position + BODY_CENTER_OFFSET

func get_glasses_pos() -> Vector2:
	return global_position + GLASSES_OFFSET

func get_hurtbox_radius() -> float:
	return HURTBOX_RADIUS

func get_state_progress() -> float:
	if state_duration <= 0.001:
		return 1.0
	return clampf(1.0 - (state_timer / state_duration), 0.0, 1.0)

func has_active_code_projectiles() -> bool:
	return not code_projectiles.is_empty()

func has_reflected_code_projectile() -> bool:
	for proj in code_projectiles:
		if bool(proj["reflected"]):
			return true
	return false

func get_mic_shockwave_chance() -> float:
	return clampf(MIC_BASE_CHANCE + close_range_time * MIC_CHANCE_PER_SEC, MIC_BASE_CHANCE, MIC_MAX_CHANCE)

func is_player_within_mic_range() -> bool:
	if target_player == null:
		return false
	return target_player.global_position.distance_to(global_position) <= MIC_TRIGGER_RADIUS

func _physics_process(delta: float) -> void:
	hurt_flash_timer = maxf(0.0, hurt_flash_timer - delta)
	if state == State.DEFEATED or not active_enabled:
		queue_redraw()
		return

	if state != State.STUNNED and target_player != null:
		if is_player_within_mic_range():
			close_range_time = minf(close_range_time + delta, 5.0)
		else:
			close_range_time = maxf(0.0, close_range_time - delta * 1.4)

	state_timer -= delta

	match state:
		State.IDLE:
			if state_timer <= 0.0:
				_begin_next_pattern()
		State.TELEGRAPH:
			_update_telegraph()
			if state_timer <= 0.0:
				_activate_current_pattern()
		State.ACTIVE:
			_update_active_pattern(delta)
		State.RECOVER:
			if state_timer <= 0.0:
				_begin_next_pattern()
		State.STUNNED:
			if state_timer <= 0.0:
				_begin_next_pattern()

	queue_redraw()

func _begin_next_pattern() -> void:
	_clear_hazards()
	if patterns.is_empty():
		return

	# Proximity-weighted reactive anti-melee check (within 3 tiles)
	if not last_was_mic_wave and mic_pattern != null and is_player_within_mic_range():
		if rng.randf() < get_mic_shockwave_chance():
			_start_mic_shockwave()
			return

	last_was_mic_wave = false
	current_pattern = patterns[pattern_index]
	pattern_index = (pattern_index + 1) % patterns.size()
	current_action_id += 1

	match current_pattern.pattern_id:
		&"glasses_beam":
			_setup_glasses_beam_telegraph()
			_enter_state(
				State.TELEGRAPH,
				current_pattern.telegraph_duration,
				current_pattern.display_name,
				current_pattern.counterplay_hint
			)
		&"code_transmission":
			_setup_code_transmission_telegraph()
			_enter_state(
				State.TELEGRAPH,
				current_pattern.telegraph_duration,
				current_pattern.display_name,
				current_pattern.counterplay_hint
			)
		&"error_zone":
			_setup_error_zone_sequence()
			var total_dur := current_pattern.telegraph_duration + current_pattern.active_duration + ERROR_ZONE_SPAWN_INTERVAL * float(ERROR_ZONE_COUNT) + 0.5
			_enter_state(
				State.ACTIVE,
				total_dur,
				current_pattern.display_name,
				current_pattern.counterplay_hint
			)

func _start_mic_shockwave() -> void:
	_clear_hazards()
	last_was_mic_wave = true
	close_range_time = 0.0
	current_pattern = mic_pattern
	current_action_id += 1
	_enter_state(
		State.TELEGRAPH,
		current_pattern.telegraph_duration,
		current_pattern.display_name,
		current_pattern.counterplay_hint
	)

func _setup_glasses_beam_telegraph() -> void:
	var aim_pos := target_player.get_body_center() if target_player != null else Vector2(960.0, 780.0)
	var center_angle := (aim_pos - get_glasses_pos()).angle()
	var half_span := BEAM_SPAN_RAD * 0.5
	if beam_sweep_dir >= 0:
		beam_start_angle = center_angle - half_span
		beam_end_angle = center_angle + half_span
	else:
		beam_start_angle = center_angle + half_span
		beam_end_angle = center_angle - half_span
	beam_sweep_dir *= -1
	beam_current_angle = beam_start_angle

func _setup_code_transmission_telegraph() -> void:
	var aim_pos := target_player.get_body_center() if target_player != null else Vector2(960.0, 780.0)
	var delta_vec := aim_pos - get_glasses_pos()
	code_aim_dir = delta_vec.normalized() if delta_vec.length_squared() > 1.0 else Vector2.DOWN

func _setup_error_zone_sequence() -> void:
	error_zones.clear()
	error_zones_spawned_this_pattern = 0
	error_zones_remaining = ERROR_ZONE_COUNT
	error_spawn_timer = 0.0
	_spawn_one_error_zone_at_player()

func _spawn_one_error_zone_at_player() -> void:
	if error_zones_remaining <= 0:
		return
	error_zones_remaining -= 1
	error_zones_spawned_this_pattern += 1
	error_spawn_timer = ERROR_ZONE_SPAWN_INTERVAL

	var target_pos := Vector2(960.0, 720.0)
	if target_player != null:
		target_pos = target_player.global_position
		# 1st zone: directly under player's feet.
		# 2nd & 3rd zones: lead slightly ahead in player's current movement direction.
		if error_zones_spawned_this_pattern >= 2 and target_player.velocity.length_squared() > 100.0:
			target_pos += target_player.velocity.normalized() * ERROR_ZONE_LEAD_DISTANCE

	var base_col := clampi(int(floor((target_pos.x - GRID_ORIGIN.x) / GRID_TILE_SIZE)), 0, GRID_COLS - 1)
	var base_row := clampi(int(floor((target_pos.y - GRID_ORIGIN.y) / GRID_TILE_SIZE)), 0, GRID_ROWS - 1)

	var rects: Array[Rect2] = []
	for dy in range(-ERROR_ZONE_HALF_EXTENT, ERROR_ZONE_HALF_EXTENT + 1):
		for dx in range(-ERROR_ZONE_HALF_EXTENT, ERROR_ZONE_HALF_EXTENT + 1):
			var c := base_col + dx
			var r := base_row + dy
			if c < 0 or c >= GRID_COLS or r < 0 or r >= GRID_ROWS:
				continue
			rects.append(Rect2(
				GRID_ORIGIN.x + float(c) * GRID_TILE_SIZE,
				GRID_ORIGIN.y + float(r) * GRID_TILE_SIZE,
				GRID_TILE_SIZE,
				GRID_TILE_SIZE
			))

	current_action_id += 1
	var tele := current_pattern.telegraph_duration if current_pattern != null else 0.62
	var act := current_pattern.active_duration if current_pattern != null else 0.35
	error_zones.append({
		"rects": rects,
		"center_cell": Vector2i(base_col, base_row),
		"timer": 0.0,
		"telegraph": tele,
		"active": act,
		"action_id": current_action_id,
	})

func _update_telegraph() -> void:
	if current_pattern == null:
		return
	if current_pattern.pattern_id == &"code_transmission" and state_timer > 0.16 and target_player != null:
		var delta_vec := target_player.get_body_center() - get_glasses_pos()
		if delta_vec.length_squared() > 1.0:
			code_aim_dir = delta_vec.normalized()

func _get_code_fan_directions() -> Array[Vector2]:
	var dirs: Array[Vector2] = []
	var base_angle := code_aim_dir.angle()
	var half_count := float(CODE_COUNT - 1) * 0.5
	for i in range(CODE_COUNT):
		var angle_offset := (float(i) - half_count) * CODE_FAN_STEP_RAD
		dirs.append(Vector2.from_angle(base_angle + angle_offset))
	return dirs

func _activate_current_pattern() -> void:
	if current_pattern == null:
		return
	match current_pattern.pattern_id:
		&"glasses_beam":
			beam_current_angle = beam_start_angle
		&"code_transmission":
			code_projectiles.clear()
			var origin := get_glasses_pos()
			for dir in _get_code_fan_directions():
				code_projectiles.append({
					"pos": origin + dir * 48.0,
					"vel": dir * CODE_SPEED,
					"reflected": false,
				})
		&"error_zone":
			pass
		&"mic_shockwave":
			mic_knockback_applied = false

	_enter_state(
		State.ACTIVE,
		current_pattern.active_duration,
		current_pattern.display_name,
		current_pattern.counterplay_hint
	)

func _update_active_pattern(delta: float) -> void:
	if current_pattern == null:
		return
	match current_pattern.pattern_id:
		&"glasses_beam":
			var progress := get_state_progress()
			beam_current_angle = lerpf(beam_start_angle, beam_end_angle, progress)
			_check_beam_hit()
			if state_timer <= 0.0:
				_enter_recover()
		&"code_transmission":
			_update_code_projectiles(delta)
			if state == State.ACTIVE and (code_projectiles.is_empty() or state_timer <= 0.0):
				code_projectiles.clear()
				_enter_recover()
		&"error_zone":
			_update_error_zones(delta)
			if state == State.ACTIVE and error_zones_remaining <= 0 and error_zones.is_empty():
				_enter_recover()
		&"mic_shockwave":
			_check_mic_shockwave_hit()
			if state_timer <= 0.0:
				_enter_recover()

func _enter_recover() -> void:
	var rec := current_pattern.recover_duration if current_pattern != null else 0.50
	var title := current_pattern.display_name if current_pattern != null else "회복"
	_enter_state(State.RECOVER, rec, title + " 종료", "공격 틈!")

func _enter_stunned() -> void:
	_clear_hazards()
	_enter_state(State.STUNNED, STUN_DURATION, "패링 성공! 보스 경직", "좌클릭 기본 공격 찬스!")
	stunned.emit(STUN_DURATION)

func _check_beam_hit() -> void:
	if target_player == null or current_pattern == null:
		return
	var origin := get_glasses_pos()
	var end_pt := origin + Vector2.from_angle(beam_current_angle) * BEAM_LENGTH
	var dist := _point_to_segment_distance(target_player.get_body_center(), origin, end_pt)
	if dist <= BEAM_HALF_WIDTH + target_player.get_hurtbox_radius():
		damage_player_requested.emit(current_pattern.damage, current_action_id, &"glasses_beam")

func _update_code_projectiles(delta: float) -> void:
	if code_projectiles.is_empty():
		return

	var arena_bounds := Rect2(-80.0, -80.0, 2080.0, 1240.0)
	var parry_triggered_this_frame := false

	for i in range(code_projectiles.size() - 1, -1, -1):
		var proj: Dictionary = code_projectiles[i]
		var pos: Vector2 = proj["pos"]
		var vel: Vector2 = proj["vel"]
		var reflected: bool = proj["reflected"]

		if reflected:
			var to_boss := get_body_center() - pos
			if to_boss.length_squared() > 1.0:
				vel = to_boss.normalized() * CODE_REFLECT_SPEED
			pos += vel * delta
			proj["pos"] = pos
			proj["vel"] = vel
			if pos.distance_to(get_body_center()) <= HURTBOX_RADIUS + CODE_RADIUS:
				_enter_stunned()
				return
			continue

		pos += vel * delta
		proj["pos"] = pos

		if target_player != null:
			var p_center := target_player.get_body_center()
			if target_player.is_parrying() and pos.distance_to(p_center) <= target_player.get_parry_radius() + CODE_RADIUS:
				proj["reflected"] = true
				var to_boss := (get_body_center() - pos).normalized()
				proj["vel"] = to_boss * CODE_REFLECT_SPEED
				state_timer = maxf(state_timer, 1.8)
				if not parry_triggered_this_frame:
					parry_triggered_this_frame = true
					target_player.on_parry_success()
					code_parried.emit(pos)
				continue
			if pos.distance_to(p_center) <= target_player.get_hurtbox_radius() + CODE_RADIUS:
				code_projectiles.remove_at(i)
				damage_player_requested.emit(current_pattern.damage, current_action_id, &"code_transmission")
				continue

		if not arena_bounds.has_point(pos):
			code_projectiles.remove_at(i)

func _update_error_zones(delta: float) -> void:
	if error_zones_remaining > 0:
		error_spawn_timer -= delta
		if error_spawn_timer <= 0.0:
			_spawn_one_error_zone_at_player()

	for i in range(error_zones.size() - 1, -1, -1):
		var zone: Dictionary = error_zones[i]
		var t: float = float(zone["timer"]) + delta
		zone["timer"] = t
		var tele: float = float(zone["telegraph"])
		var act: float = float(zone["active"])
		if t >= tele and t < tele + act:
			_check_single_error_zone_hit(zone)
		elif t >= tele + act:
			error_zones.remove_at(i)

func _check_single_error_zone_hit(zone: Dictionary) -> void:
	if target_player == null or current_pattern == null:
		return
	var p_pos := target_player.global_position
	var radius := target_player.get_hurtbox_radius() * 0.75
	var rects: Array = zone["rects"]
	for rect in rects:
		var r: Rect2 = rect
		var closest := Vector2(
			clampf(p_pos.x, r.position.x, r.end.x),
			clampf(p_pos.y, r.position.y, r.end.y)
		)
		if p_pos.distance_to(closest) <= radius:
			damage_player_requested.emit(current_pattern.damage, int(zone["action_id"]), &"error_zone")
			return

func _check_mic_shockwave_hit() -> void:
	if target_player == null or current_pattern == null:
		return
	var boss_center := get_body_center()
	var player_center := target_player.get_body_center()
	if player_center.distance_to(boss_center) <= MIC_AOE_RADIUS + target_player.get_hurtbox_radius():
		damage_player_requested.emit(current_pattern.damage, current_action_id, &"mic_shockwave")
		if not mic_knockback_applied and not target_player.is_invulnerable():
			mic_knockback_applied = true
			var away := target_player.global_position - global_position
			var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.DOWN
			target_player.apply_knockback(dir * MIC_KNOCKBACK_SPEED)

func check_player_melee_hit(action_id: int, origin: Vector2, direction: Vector2, attack_range: float, half_angle_rad: float, damage: int) -> bool:
	if state == State.DEFEATED:
		return false
	var to_boss := get_body_center() - origin
	var dist := to_boss.length()
	if dist > attack_range + HURTBOX_RADIUS:
		return false
	if dist > 0.01:
		var angle_diff := absf(direction.angle_to(to_boss.normalized()))
		if angle_diff > half_angle_rad + 0.35:
			return false
	return apply_damage(damage, action_id)

func apply_damage(amount: int, action_id: int) -> bool:
	if state == State.DEFEATED or amount <= 0:
		return false
	if action_id >= 0 and hit_action_ids.has(action_id):
		return false
	if action_id >= 0:
		hit_action_ids[action_id] = true
	hp = clampi(hp - amount, 0, MAX_HP)
	hurt_flash_timer = 0.14
	hp_changed.emit(hp, MAX_HP)
	damaged.emit(amount, action_id)
	if hp <= 0:
		_clear_hazards()
		_enter_state(State.DEFEATED, 0.0, "보스 격파!", "")
		defeated.emit()
	queue_redraw()
	return true

func force_pattern_for_test(pattern_id: StringName) -> void:
	if pattern_id == &"mic_shockwave":
		_start_mic_shockwave()
		return
	for i in range(patterns.size()):
		if patterns[i].pattern_id == pattern_id:
			last_was_mic_wave = true # prevent random mic override when forcing a main pattern
			pattern_index = i
			_begin_next_pattern()
			return

func _point_to_segment_distance(point: Vector2, seg_a: Vector2, seg_b: Vector2) -> float:
	var ab := seg_b - seg_a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq <= 0.0001:
		return point.distance_to(seg_a)
	var t := clampf((point - seg_a).dot(ab) / ab_len_sq, 0.0, 1.0)
	var proj := seg_a + ab * t
	return point.distance_to(proj)

func draw_floor_hazards(canvas: CanvasItem) -> void:
	if current_pattern == null:
		return
	var origin := get_glasses_pos()

	# Pattern 1: AI Glasses Beam wide 110 deg telegraph fan on floor
	if current_pattern.pattern_id == &"glasses_beam" and state == State.TELEGRAPH:
		var prog := get_state_progress()
		var pts := PackedVector2Array()
		pts.append(origin)
		var steps := 24
		for i in range(steps + 1):
			var frac := float(i) / float(steps)
			var ang := lerpf(beam_start_angle, beam_end_angle, frac)
			pts.append(origin + Vector2.from_angle(ang) * BEAM_LENGTH)
		canvas.draw_colored_polygon(pts, Color(1.0, 0.22, 0.35, 0.14 + 0.16 * prog))
		canvas.draw_line(origin, origin + Vector2.from_angle(beam_start_angle) * BEAM_LENGTH, Color(1.0, 0.72, 0.30, 0.95), 6.0)
		canvas.draw_line(origin, origin + Vector2.from_angle(beam_end_angle) * BEAM_LENGTH, Color(1.0, 0.35, 0.45, 0.60), 4.0)
		var ind_r := 340.0
		var ind_ang := lerpf(beam_start_angle, beam_end_angle, prog)
		canvas.draw_arc(origin, ind_r, minf(beam_start_angle, beam_end_angle), maxf(beam_start_angle, beam_end_angle), 28, Color(1.0, 0.85, 0.45, 0.82), 5.0)
		canvas.draw_circle(origin + Vector2.from_angle(ind_ang) * ind_r, 11.0, Color(1.0, 0.95, 0.55, 0.95))

	# Pattern 3: Error Zone (3 staggered 3x3 centered squares — telegraph pass then active pass)
	elif current_pattern.pattern_id == &"error_zone":
		for zone in error_zones:
			var t: float = float(zone["timer"])
			var tele: float = float(zone["telegraph"])
			if t < tele:
				var prog := clampf(t / maxf(tele, 0.001), 0.0, 1.0)
				for rect in zone["rects"]:
					var r: Rect2 = rect
					canvas.draw_rect(r, Color(1.0, 0.60, 0.20, 0.16 + 0.24 * prog))
					var inset := lerpf(r.size.x * 0.45, 6.0, prog)
					var inner := r.grow(-inset)
					canvas.draw_rect(inner, Color(1.0, 0.32, 0.28, 0.36))
					canvas.draw_rect(r, Color(1.0, 0.82, 0.32, 0.92), false, 5.0)
		for zone in error_zones:
			var t: float = float(zone["timer"])
			var tele: float = float(zone["telegraph"])
			var act: float = float(zone["active"])
			if t >= tele and t < tele + act:
				for rect in zone["rects"]:
					var r: Rect2 = rect
					canvas.draw_rect(r, Color(1.0, 0.14, 0.32, 0.76))
					canvas.draw_rect(r, Color(1.0, 0.86, 0.88, 0.96), false, 5.0)
					var m := 18.0
					canvas.draw_line(r.position + Vector2(m, m), r.end - Vector2(m, m), Color.WHITE, 6.0)
					canvas.draw_line(Vector2(r.end.x - m, r.position.y + m), Vector2(r.position.x + m, r.end.y - m), Color.WHITE, 6.0)

	# Reactive Pattern: Mic Shockwave (사자후) floor danger circle
	elif current_pattern.pattern_id == &"mic_shockwave":
		var center := get_body_center()
		if state == State.TELEGRAPH:
			var prog := get_state_progress()
			canvas.draw_circle(center, MIC_AOE_RADIUS, Color(0.75, 0.32, 1.0, 0.10 + 0.14 * prog))
			canvas.draw_circle(center, MIC_AOE_RADIUS * prog, Color(1.0, 0.45, 0.72, 0.24))
			canvas.draw_arc(center, MIC_AOE_RADIUS, 0.0, TAU, 48, Color(1.0, 0.75, 0.40, 0.92), 5.0)
			canvas.draw_arc(center, MIC_AOE_RADIUS * prog, 0.0, TAU, 40, Color(0.85, 0.95, 1.0, 0.85), 4.0)
		elif state == State.ACTIVE:
			var prog := get_state_progress()
			canvas.draw_circle(center, MIC_AOE_RADIUS, Color(0.85, 0.22, 0.95, 0.32 * (1.0 - prog * 0.4)))
			canvas.draw_arc(center, MIC_AOE_RADIUS, 0.0, TAU, 48, Color(1.0, 0.85, 0.95, 0.95), 7.0)

func draw_upper_hazards(canvas: CanvasItem) -> void:
	if current_pattern == null:
		return
	var origin := get_glasses_pos()

	# Pattern 1: Active AI Glasses Beam
	if current_pattern.pattern_id == &"glasses_beam" and state == State.ACTIVE:
		var end_pt := origin + Vector2.from_angle(beam_current_angle) * BEAM_LENGTH
		canvas.draw_line(origin, origin + Vector2.from_angle(beam_end_angle) * BEAM_LENGTH, Color(1.0, 0.35, 0.45, 0.28), 3.0)
		canvas.draw_line(origin, end_pt, Color(1.0, 0.20, 0.35, 0.56), BEAM_HALF_WIDTH * 2.0)
		canvas.draw_line(origin, end_pt, Color(1.0, 0.78, 0.45, 0.92), BEAM_HALF_WIDTH * 1.1)
		canvas.draw_line(origin, end_pt, Color.WHITE, 12.0)
		canvas.draw_circle(origin, 32.0, Color(1.0, 0.85, 0.65, 0.95))

	# Pattern 2: Code Transmission (7-way fan telegraph + 7 square projectiles)
	elif current_pattern.pattern_id == &"code_transmission":
		if state == State.TELEGRAPH:
			var prog := get_state_progress()
			var flash := state_timer <= 0.16
			for dir in _get_code_fan_directions():
				canvas.draw_line(origin, origin + dir * 480.0, Color(0.45, 0.88, 1.0, 0.24 if not flash else 0.62), 3.5)
			var orbit_r := lerpf(98.0, 12.0, prog)
			for i in range(CODE_COUNT):
				var ang := float(i) * (TAU / float(CODE_COUNT)) + prog * 5.2
				var sq_pos := origin + Vector2.from_angle(ang) * orbit_r
				var sq_col := Color.WHITE if flash else Color("66e0ff")
				canvas.draw_rect(Rect2(sq_pos - Vector2(10.0, 10.0), Vector2(20.0, 20.0)), sq_col)
			if flash:
				canvas.draw_circle(origin, 46.0, Color(1.0, 0.96, 0.65, 0.78))
				canvas.draw_rect(Rect2(origin - Vector2(20.0, 20.0), Vector2(40.0, 40.0)), Color.WHITE)
		else:
			for proj in code_projectiles:
				var p: Vector2 = proj["pos"]
				var reflected: bool = proj["reflected"]
				var col := Color("ffe66d") if reflected else Color("49d6ff")
				var core := Color.WHITE if reflected else Color("d9fbff")
				var half := CODE_RADIUS
				canvas.draw_rect(Rect2(p - Vector2(half + 6.0, half + 6.0), Vector2((half + 6.0) * 2.0, (half + 6.0) * 2.0)), Color(col.r, col.g, col.b, 0.35))
				canvas.draw_rect(Rect2(p - Vector2(half, half), Vector2(half * 2.0, half * 2.0)), col)
				canvas.draw_rect(Rect2(p - Vector2(half - 8.0, half - 8.0), Vector2((half - 8.0) * 2.0, (half - 8.0) * 2.0)), core, false, 4.0)
				canvas.draw_line(p + Vector2(-12, -6), p + Vector2(12, -6), Color("101729"), 5.0)
				canvas.draw_line(p + Vector2(-12, 6), p + Vector2(6, 6), Color("101729"), 5.0)

	# Reactive Pattern: Mic Shockwave (사자후) concentric sonic boom rings
	elif current_pattern.pattern_id == &"mic_shockwave" and state == State.ACTIVE:
		var center := get_body_center()
		var prog := get_state_progress()
		for k in range(3):
			var wave_p := fmod(prog + float(k) * 0.33, 1.0)
			var r := lerpf(48.0, MIC_AOE_RADIUS, wave_p)
			var alpha := (1.0 - wave_p) * 0.92
			canvas.draw_arc(center, r, 0.0, TAU, 48, Color(0.92, 0.72, 1.0, alpha), 9.0)
			canvas.draw_arc(center, r, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, alpha * 0.75), 3.0)
		# Radial acoustic roar lines
		for s in range(12):
			var ang := float(s) * (TAU / 12.0) + prog * 0.4
			var inner_pt := center + Vector2.from_angle(ang) * lerpf(64.0, 160.0, prog)
			var outer_pt := center + Vector2.from_angle(ang) * MIC_AOE_RADIUS
			canvas.draw_line(inner_pt, outer_pt, Color(1.0, 0.85, 1.0, 0.55 * (1.0 - prog * 0.5)), 4.0)

func _draw() -> void:
	# Shadow at feet origin (0, 0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 72.0, Color(0.03, 0.06, 0.12, 0.72))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var body_col := Color("ff936b")
	if state == State.DEFEATED:
		body_col = Color("5c6678")
	elif hurt_flash_timer > 0.0:
		body_col = Color.WHITE
	elif state == State.STUNNED:
		body_col = Color("c59dff")

	# Coat / torso (3/4 view, 1920x1080 scale)
	draw_rect(Rect2(-54, -96, 108, 90), body_col)
	draw_rect(Rect2(-42, -84, 84, 66), Color("24304a") if hurt_flash_timer <= 0.0 else Color("ffe8d6"))
	# Head
	draw_rect(Rect2(-39, -132, 78, 48), Color("ffd6bd") if hurt_flash_timer <= 0.0 else Color.WHITE)
	draw_rect(Rect2(-42, -141, 84, 18), Color("1d2438"))

	# Signature AI Glasses (centered at y = -108)
	var glasses_col := Color("62f7db")
	if state == State.STUNNED:
		glasses_col = Color("8c9ab5")
	elif current_pattern != null and current_pattern.pattern_id == &"glasses_beam" and (state == State.TELEGRAPH or state == State.ACTIVE):
		glasses_col = Color("ff4769")
	elif current_pattern != null and current_pattern.pattern_id == &"code_transmission" and state == State.TELEGRAPH:
		glasses_col = Color.WHITE if state_timer <= 0.16 else Color("49d6ff")

	draw_rect(Rect2(-33, -117, 27, 15), glasses_col)
	draw_rect(Rect2(6, -117, 27, 15), glasses_col)
	draw_line(Vector2(-6, -110), Vector2(6, -110), Color("101729"), 5.0)

	# Handheld microphone visual during Mic Shockwave (사자후)
	if current_pattern != null and current_pattern.pattern_id == &"mic_shockwave" and (state == State.TELEGRAPH or state == State.ACTIVE):
		draw_line(Vector2(34, -72), Vector2(54, -96), Color("d0dbe8"), 6.0)
		draw_circle(Vector2(57, -100), 12.0, Color("e5a3ff") if state == State.ACTIVE else Color("98b2cf"))
		draw_arc(Vector2(57, -100), 12.0, 0.0, TAU, 16, Color("101729"), 3.0)

	# Stun visual indicator above head
	if state == State.STUNNED:
		var remain_ratio := clampf(state_timer / STUN_DURATION, 0.0, 1.0)
		draw_rect(Rect2(-66, -174, 132, 14), Color("101729"))
		draw_rect(Rect2(-63, -171, 126.0 * remain_ratio, 8), Color("ffe66d"))
		for i in range(3):
			var ang := state_timer * 7.5 + float(i) * (TAU / 3.0)
			var star_pos := Vector2(cos(ang) * 54.0, -150.0 + sin(ang) * 12.0)
			draw_circle(star_pos, 7.0, Color("ffe66d"))

class_name BossController
extends CharacterBody2D

enum State {
	IDLE,
	TELEGRAPH,
	ACTIVE,
	RECOVER,
	STUNNED,
	FIX,
	TRANSITION,
	DEFEATED,
}

signal hp_changed(current_hp: int, max_hp: int)
signal state_changed(new_state: int, pattern_name: String, hint_text: String)
signal damaged(amount: int, action_id: int)
signal stunned(duration: float)
signal code_parried(world_pos: Vector2)
signal reflected_hit
signal damage_player_requested(amount: int, action_id: int, source_pattern: StringName)
signal defeated()

signal phase_changed(number: int)
signal fix_applied(from: Vector2, amount: int)

const BOSS_DISPLAY_NAME: String = "정보실의 절대자"
const MAX_HP: int = 12800
const PHASE_THRESHOLD := MAX_HP / 2
## The highlight takes its time: down, a second of quiet, close-up, up, gather, wave, and six
## beats of the new song while the student flies, lies there and gets up.
const TRANSITION_TIME := 7.3
## Real seconds against the beats all poses and effects are written in (wave at 3.94).
const DOMAIN_MAP: Array[Vector2] = [Vector2(0, 0), Vector2(0.82, 0.82), Vector2(2.3, 2.02), Vector2(3.2, 2.76), Vector2(4.2, 3.3), Vector2(4.9, 3.94), Vector2(7.3, 6.34)]
## Getting up, in real seconds: pushed off the floor, on one knee for a moment, then standing.
const GET_UP := 2.3
const KNEEL := 2.44
const STAND := 2.8
const UPRIGHT := 3.2
const SHEET := preload("res://assets/sprites/instructor.png")
const RUSH := preload("res://resources/patterns/red_shift.tres")
const COMBO_SLASH := preload("res://resources/patterns/combo_slash.tres")
const SHADOW_STEP := preload("res://resources/patterns/shadow_step.tres")
const AFTERIMAGE_REND := preload("res://resources/patterns/afterimage_rend.tres")
const LEAP_SLAM := preload("res://resources/patterns/leap_slam.tres")
var rush: RedShift
var melee: Phase2Melee
var leap_cross_toggle := 0
signal cut_started
## A glitch step to another spot by the back wall (night lab only).
signal blinked(from: Vector2)
signal melee_impact(world_pos: Vector2, kind: StringName)
signal attack_sound(cue: StringName)
const CROSS := preload("res://resources/patterns/matrix_cross.tres")
const DROP := preload("res://resources/patterns/data_drop.tres")
## The AI room shares no attack with the night lab (with leap_slam restored).
const PHASE_TWO: Array[BossPatternData] = [CROSS, COMBO_SLASH, RUSH, LEAP_SLAM, DROP, SHADOW_STEP]
## The wild mode: blades only (with leap_slam restored).
const PHASE_TWO_MELEE: Array[BossPatternData] = [RUSH, COMBO_SLASH, SHADOW_STEP, AFTERIMAGE_REND, LEAP_SLAM]
var melee_only := false
signal last_stand_started
## The student has held out.
signal last_stand_broken
var last_stand := -1
var last_stand_due := false
var exam: LastExam
## What is left of the bar, in fractions.
var exam_left := 0.0
## A golden blow already touching the student: a parry this late still turns it back.
const LATE_PARRY := 0.09
const FESTIVAL_LATE_PARRY := 0.14
var golden_hit := {}
var phase := 1
var transition_from_fix := false
var anim_time := 0.0
var _blocks: Array[Vector2i] = []
var rig := TeacherRig.new()
## Sheet column forced by cutscenes while the boss is idle; -1 lets the fight decide.
var cinematic_pose := -1
## Below 1 the teacher is still coming together out of loose pixels.
var forming := 1.0
var cross_lanes: Array[Rect2] = []
var drop_points: Array[Vector2] = []
var volley_parried := false
## What the last counter was worth, for the number on screen.
var counter_damage := 0
var fixed_stun := false
const COMPILE_SPEED := 1180.0
const COMPILE_GAP := 225.0
const COMPILE_DELAY := 0.18
const COMPILE_WAVES := 3
var compile_announced := 0
const FIX_DAMAGE := 480
const FIX_RADIUS := 63.0
var compile_dir := Vector2.DOWN
var compile_starts: Array[Vector2] = []
var red_packets: Array[Dictionary] = []
var fix_position := Vector2.ZERO
const HURTBOX_RADIUS: float = 78.0
const GLASSES_OFFSET := Vector2(0.0, -108.0)
const BODY_CENTER_OFFSET := Vector2(0.0, -54.0)

const INITIAL_IDLE_DURATION: float = 0.55
const STUN_DURATION: float = 1.3

# Pattern 1: AI Glasses Beam (expanded 110 deg sweep, full 1920x1080 reach)
const BEAM_SPAN_RAD: float = deg_to_rad(110.0)
const BEAM_LENGTH: float = 1500.0
const BEAM_HALF_WIDTH: float = 28.0
const WILD_BEAM_SHOTS: int = 3
const WILD_BEAM_AIM: float = 0.44
const WILD_BEAM_LOCK: float = 0.14
const WILD_BEAM_FIRE: float = 0.16
const WILD_BEAM_HALF_W: float = 36.0

# Pattern 2: Code Transmission (fast 7-projectile fan spread)
const CODE_COUNT: int = 7
const CODE_FAN_STEP_RAD: float = deg_to_rad(11.0)
const CODE_SPEED: float = 1150.0
const CODE_REFLECT_SPEED: float = 1750.0
const CODE_RADIUS: float = 28.0
const REFLECT_DAMAGE := 140
## Attacks a right click can turn back; the gold sign over the teacher marks them.
const PARRYABLE: Array[StringName] = [&"code_transmission", &"red_shift", &"mic_shockwave", &"red_compile", &"combo_slash", &"afterimage_rend"]
## Wild mode: mic_shockwave is strictly unparryable (must dash/move out).
const WILD_PARRYABLE: Array[StringName] = [&"code_transmission", &"red_shift", &"red_compile", &"combo_slash", &"afterimage_rend"]
const HEAVY_PARRY_DAMAGE := 80
const REFLECT_DAMAGE_NIGHT := 120
## The first gold volleys of a round fly slower until one is returned (booth modes only).
const LESSON_SPEED := 805.0
const LESSON_VOLLEYS := 2
## Pause after the domain expansion before the first AI attack is announced.
const OVERRIDE_BREATHER := 0.6
const AI_RESUME_IDLE := 1.4

# OVERRIDE: after the domain expansion every attack is announced and recovered from faster,
# and the night lab's own attacks come back wider.
const AI_TELL := 0.82
const AI_TELL_BY_PATTERN := {&"error_zone": 0.95, &"mic_shockwave": 1.2, &"red_shift": 1.0, &"combo_slash": 1.0, &"shadow_step": 1.0,
		&"afterimage_rend": 0.8, &"leap_slam": 0.67}
const AI_RECOVER := 0.80
## Share of the newcomers' longer first warning that is kept in the AI room.
const AI_FIRST_LOOK := 0.4
const AI_BEAM_SPAN := deg_to_rad(140.0)
const AI_BEAM_HALF_WIDTH := 40.0
## The beam sweeps, recharges (long enough for a second dash), and sweeps back.
const AI_BEAM_SWEEP := 0.5
const AI_BEAM_GAP := 0.5 # long enough to get the dash back near the turning side
const AI_CODE_COUNT := 11
const AI_CODE_STEP := deg_to_rad(10.0)
const AI_CODE_SPEED := 1450.0
const AI_COMPILE_LANES := 5
const AI_COMPILE_WAVES := 4
const AI_COMPILE_SPEED := 1450.0
const AI_COMPILE_DELAY := 0.15
const AI_ZONE_COUNT := 5
const AI_ZONE_INTERVAL := 0.34
## Under one dash (about 340 px), so a dash away escapes even from right beside the teacher.
const AI_MIC_RADIUS := 310.0
## The roar answers hugging in the AI room too, but rarely enough to keep the attacks varied.
const AI_MIC_CHANCE := 0.4
const AI_RUSH_TEMPO := 1.0
const AI_RUSH_REACH := 1.0
## The data strike falls again at once, on wherever the student went.
const DROP_WAVES := 2
const DROP_AGAIN := 0.62

# The wild mode's last stand: near the end of the second bar the teacher throws everything at
# once (last_exam.gd). The bar runs down by itself while the student holds out, a little faster
# with every hit; empty, the teacher drops to one knee and the next cut is the last.
const LAST_STAND_HP := 1200
## last_stand: -1 before it, then
const CALLED := 0
const ASKING := 1
const SPENT := 2
const EXAM := preload("res://resources/patterns/last_exam.tres")
const EXAM_SPOT := Vector2(960, 400)
const EXAM_HIT := 0.2
const LAST_STAND_CALL := 2.6
## On one knee this long before a cut counts, so a held button does not skip the sight.
const SPENT_GRACE := 0.7

## Before each new round of the four night lab attacks the teacher shows up elsewhere.
const BLINK_SPOTS: Array[Vector2] = [Vector2(560, 344), Vector2(960, 344), Vector2(1360, 344)]
const BLINK_CLEAR := 230.0

# Pattern 3: Error Zone (1920x1080 grid = 19x10 tiles of 96px, 3 predictive 5x5 squares)
const GRID_ORIGIN := Vector2(48.0, 48.0)
const GRID_TILE_SIZE: float = 96.0
const GRID_COLS: int = 19
const GRID_ROWS: int = 10
const ERROR_ZONE_COUNT: int = 3
const ERROR_ZONE_SPAWN_INTERVAL: float = 0.42
const ERROR_ZONE_HALF_EXTENT: int = 2 # 5x5 square (-2..+2 in both X and Y)
const ERROR_ZONE_LEAD_DISTANCE: float = 132.0 # Walkable even along the long edge of a predicted tile.

# Reactive Anti-Melee Pattern: Mic Shockwave (사자후)
const MIC_PATTERN_PATH: String = "res://resources/patterns/mic_shockwave.tres"
const MIC_TRIGGER_RADIUS: float = GRID_TILE_SIZE * 3.0 # 3 tiles (288px)
const MIC_AOE_RADIUS: float = GRID_TILE_SIZE * 3.5 # 336px
const MIC_BASE_CHANCE: float = 0.20
const MIC_CHANCE_PER_SEC: float = 0.25
const MIC_MAX_CHANCE: float = 0.85
## Only the front of the roar hurts, for less time than a dash is untouchable.
const MIC_HIT_WINDOW := 0.10
const MIC_KNOCKBACK_SPEED: float = 1550.0
## After a knockdown the next attack starts no earlier than this long after control returns.
const DOWN_BREATHER: float = 0.5

const PATTERN_PATHS: Array[String] = [
	"res://resources/patterns/glasses_beam.tres",
	"res://resources/patterns/code_transmission.tres",
	"res://resources/patterns/red_compile.tres",
	"res://resources/patterns/error_zone.tres",
]
const WILD_PATTERN_PATHS: Array[String] = [
	"res://resources/patterns/glasses_beam.tres",
	"res://resources/patterns/code_transmission.tres",
	"res://resources/patterns/red_compile.tres",
	"res://resources/patterns/data_drop.tres",
	"res://resources/patterns/error_zone.tres",
]

var patterns: Array[BossPatternData] = []
var wild_patterns: Array[BossPatternData] = []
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
## Physics ticks left of an impact freeze, and of the body rattling from a hit.
var hold_ticks := 0
var flinch_ticks := 0
var defeat_age := 0.0
## Booth difficulty, set by the arena: damage dealt to the teacher, how much longer the first
## warning of each pattern lasts, and whether the slow parry lesson is on.
var damage_scale := 1.0
var first_look := 1.0
## Longer warnings in the AI room for the easier booth modes.
var ai_ease := 1.0
## Shorter warnings in the night lab and shorter rests after attacks, for the wild mode.
var night_ease := 1.0
var rest_ease := 1.0
var parry_lesson := false
var seen_patterns: Dictionary = {}
## Stretch of the warning being shown now (1 once the pattern has been seen).
var look_scale := 1.0
var code_speed := CODE_SPEED
var lesson_volleys := 0
var lesson_done := false

# Pattern 1: AI Glasses Beam
var beam_sweep_dir: int = 1 # 1: left->right, -1: right->left
var beam_start_angle: float = PI * 0.5
var beam_end_angle: float = PI * 0.5
var beam_current_angle: float = PI * 0.5
## False only while the AI room beam recharges between its two sweeps.
var beam_lit := true
var beam_returned := false
var beam_locked := false
var beam_shots_left := 0
var beam_shot_timer := 0.0
var drop_waves_left := 0
var blink_enabled := true

# Pattern 2: Code Transmission (7-way fan)
var code_projectiles: Array[Dictionary] = []
var code_aim_dir: Vector2 = Vector2.DOWN

# Pattern 3: Error Zone (3 staggered 5x5 squares centered on player)
var error_zones: Array[Dictionary] = []
var error_zones_remaining: int = 0
var error_spawn_timer: float = 0.0
var error_zones_spawned_this_pattern: int = 0

var target_player: PlayerController = null

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_load_patterns()
	reset_for_round(global_position)

func _load_patterns() -> void:
	patterns.clear()
	wild_patterns.clear()
	for path in PATTERN_PATHS:
		var res := load(path) as BossPatternData
		if res != null:
			patterns.append(res)
	for path in WILD_PATTERN_PATHS:
		var res := load(path) as BossPatternData
		if res != null:
			wild_patterns.append(res)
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
	phase = 1
	last_stand = -1
	last_stand_due = false
	transition_from_fix = false
	anim_time = 0.0
	rig = TeacherRig.new()
	active_enabled = true
	pattern_index = 0
	current_pattern = null
	current_action_id = 1
	hurt_flash_timer = 0.0
	hit_action_ids.clear()
	beam_sweep_dir = 1
	leap_cross_toggle = 0
	close_range_time = 0.0
	last_was_mic_wave = false
	mic_knockback_applied = false
	hold_ticks = 0
	flinch_ticks = 0
	defeat_age = 0.0
	seen_patterns.clear()
	look_scale = 1.0
	code_speed = CODE_SPEED
	lesson_volleys = 0
	lesson_done = false
	rng.seed = 20261218
	_clear_hazards()
	_enter_state(State.IDLE, INITIAL_IDLE_DURATION, "도전 시작", "보스에게 접근하세요")
	hp_changed.emit(hp, MAX_HP)
	queue_redraw()

## Straight into the AI room, for a retry after falling there.
func resume_ai_room() -> void:
	phase = 2
	hp = PHASE_THRESHOLD
	last_was_mic_wave = true
	_enter_state(State.IDLE, AI_RESUME_IDLE, "OVERRIDE", "곧 공격이 시작된다")
	hp_changed.emit(hp, MAX_HP)

## Straight to the last stand, for a retry after falling there.
func resume_last_stand() -> void:
	resume_ai_room()
	hp = LAST_STAND_HP
	last_stand_due = true
	hp_changed.emit(hp, MAX_HP)

## Seconds into the call of the last stand, or -1.
func calling() -> float:
	return LAST_STAND_CALL - state_timer if last_stand == CALLED and state == State.IDLE else -1.0

func _call_last_stand() -> void:
	last_stand_due = false
	last_stand = CALLED
	_clear_hazards()
	current_pattern = null
	# Center stage, in front of the board.
	if global_position.distance_to(EXAM_SPOT) > 40.0:
		var from := global_position
		global_position = EXAM_SPOT
		blinked.emit(from)
	_enter_state(State.IDLE, LAST_STAND_CALL, EXAM.display_name, EXAM.counterplay_hint)
	last_stand_started.emit()

func _start_exam() -> void:
	last_stand = ASKING
	current_pattern = EXAM
	look_scale = 1.0
	exam_left = LAST_STAND_HP
	# The song's climax began on the bolt of the call; the first strike lands a bar after it.
	exam = LastExam.new((LAST_STAND_CALL - Storm.SLAM) / LastExam.BEAT - 4.0, ai_ease)
	_enter_state(State.ACTIVE, 9999.0, EXAM.display_name, EXAM.counterplay_hint)

func _step_exam(delta: float) -> void:
	exam.step(delta, self)
	if exam == null or not active_enabled:
		return
	if exam.beat > 0.0:
		exam_left -= LAST_STAND_HP * delta / (LastExam.LENGTH_BEATS * LastExam.BEAT)
	hp = clampi(ceili(exam_left), 1, hp)
	hp_changed.emit(hp, MAX_HP)
	if exam_left <= 1.0:
		# Held out: every attack stops at once.
		last_stand = SPENT
		_clear_hazards()
		current_pattern = null
		fixed_stun = true
		_enter_state(State.STUNNED, 9999.0, EXAM.display_name, "")
		last_stand_broken.emit()

func _clear_hazards() -> void:
	exam = null
	rush = null
	melee = null
	golden_hit = {}
	compile_starts.clear()
	red_packets.clear()
	compile_announced = 0
	fix_position = Vector2.ZERO
	cross_lanes.clear()
	drop_points.clear()
	drop_waves_left = 0
	beam_lit = true
	beam_locked = false
	beam_shots_left = 0
	beam_shot_timer = 0.0
	volley_parried = false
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

func domain_beat() -> float:
	var t := TRANSITION_TIME - state_timer
	for i in range(1, DOMAIN_MAP.size()):
		if t <= DOMAIN_MAP[i].x:
			return remap(t, DOMAIN_MAP[i - 1].x, DOMAIN_MAP[i].x, DOMAIN_MAP[i - 1].y, DOMAIN_MAP[i].y)
	return DOMAIN_MAP[-1].y

func get_state_progress() -> float:
	if state_duration <= 0.001:
		return 1.0
	return clampf(1.0 - (state_timer / state_duration), 0.0, 1.0)

func has_reflected_code_projectile() -> bool:
	for proj in code_projectiles:
		if bool(proj["reflected"]):
			return true
	return false

func get_mic_shockwave_chance() -> float:
	var chance := clampf(MIC_BASE_CHANCE + close_range_time * MIC_CHANCE_PER_SEC, MIC_BASE_CHANCE, MIC_MAX_CHANCE)
	return chance * AI_MIC_CHANCE if phase == 2 else chance

func is_player_within_mic_range() -> bool:
	if target_player == null:
		return false
	return target_player.global_position.distance_to(global_position) <= MIC_TRIGGER_RADIUS

func _physics_process(delta: float) -> void:
	hurt_flash_timer = maxf(0.0, hurt_flash_timer - delta)
	flinch_ticks = maxi(0, flinch_ticks - 1)
	if state == State.DEFEATED:
		if hold_ticks > 0:
			hold_ticks -= 1
		else:
			defeat_age += delta
	if state == State.DEFEATED or not active_enabled:
		rig.step(delta, self)
		queue_redraw()
		return
	# Hitstop: the whole teacher, timers included, holds still for the impact frames.
	if hold_ticks > 0:
		hold_ticks -= 1
		queue_redraw()
		return

	anim_time += delta
	rig.step(delta, self)
	if state == State.TRANSITION:
		state_timer -= delta
		if state_timer <= 0.0:
			_enter_state(State.IDLE, OVERRIDE_BREATHER, "OVERRIDE", "곧 공격이 시작된다")
		queue_redraw()
		return

	if state != State.STUNNED and target_player != null:
		if is_player_within_mic_range():
			close_range_time = minf(close_range_time + delta, 5.0)
		else:
			close_range_time = maxf(0.0, close_range_time - delta * 1.4)

	if last_stand_due:
		_call_last_stand()
		return
	state_timer -= delta

	match state:
		State.IDLE:
			if state_timer <= 0.0:
				_begin_next_pattern()
		State.TELEGRAPH:
			_update_telegraph(delta)
			if state_timer <= 0.0:
				_activate_current_pattern()
		State.ACTIVE:
			_update_active_pattern(delta)
		State.FIX:
			if target_player.global_position.distance_to(fix_position) <= FIX_RADIUS:
				_collect_fix()
			elif state_timer <= 0.0:
				_blink()
				_begin_next_pattern()
		State.RECOVER:
			if state_timer <= 0.0 and not _student_needs_room():
				_blink()
				_begin_next_pattern()
		State.STUNNED:
			if state_timer <= 0.0:
				_begin_next_pattern()

	_step_golden(delta)
	queue_redraw()

func _blink() -> void:
	if not blink_enabled or phase != 1 or pattern_index != 0 or target_player == null:
		return
	var free: Array[Vector2] = []
	for spot in BLINK_SPOTS:
		if spot.distance_to(global_position) > 1.0 and spot.distance_to(target_player.global_position) >= BLINK_CLEAR:
			free.append(spot)
	if free.is_empty():
		return
	var from := global_position
	global_position = free[rng.randi_range(0, free.size() - 1)]
	blinked.emit(from)

func _begin_next_pattern() -> void:
	_clear_hazards()
	if patterns.is_empty():
		return
	if last_stand == CALLED:
		_start_exam()
		return

	# Proximity-weighted reactive anti-melee check (within 3 tiles)
	if phase == 1 and not last_was_mic_wave and mic_pattern != null and is_player_within_mic_range():
		if rng.randf() < get_mic_shockwave_chance():
			_start_mic_shockwave()
			return

	last_was_mic_wave = false
	var sequence: Array = second_phase() if phase == 2 else first_phase()
	var chosen: BossPatternData = sequence[pattern_index % sequence.size()]
	pattern_index = (pattern_index + 1) % sequence.size()
	_start_pattern(chosen)

func first_phase() -> Array[BossPatternData]:
	return wild_patterns if melee_only and not wild_patterns.is_empty() else patterns

func second_phase() -> Array[BossPatternData]:
	return PHASE_TWO_MELEE if melee_only else PHASE_TWO

func _start_pattern(chosen: BossPatternData) -> void:
	_clear_hazards()
	current_pattern = chosen
	current_action_id += 4
	_look()

	match current_pattern.pattern_id:
		&"red_shift":
			_aim_rush()
		&"combo_slash":
			melee = Phase2Melee.make_combo(global_position, target_player.global_position, current_pattern.radius)
		&"shadow_step":
			melee = Phase2Melee.make_shadow(global_position, target_player.global_position, target_player.facing, current_pattern.radius)
			melee.lead = 0.45 if melee_only else 0.60
		&"afterimage_rend":
			melee = Phase2Melee.make_rend(global_position, target_player.global_position, current_pattern.radius)
		&"leap_slam":
			melee = Phase2Melee.make_leap(global_position, target_player.global_position, current_pattern.radius, (leap_cross_toggle % 2) == 1)
			melee.waves = 3 if melee_only else 0
			melee.lock = 0.95 if melee_only else 0.75
			leap_cross_toggle += 1
		&"glasses_beam":
			_setup_glasses_beam_telegraph()
		&"code_transmission":
			_setup_code_transmission_telegraph()
		&"red_compile":
			# Freeze aim at the first keystroke. Visible lanes and all three waves share this basis.
			compile_dir = get_body_center().direction_to(target_player.get_body_center())
			if compile_dir.is_zero_approx():
				compile_dir = Vector2.DOWN
			var lanes := AI_COMPILE_LANES if phase == 2 else 3
			for i in lanes:
				compile_starts.append(get_body_center() + compile_dir.orthogonal() * (i - lanes / 2) * COMPILE_GAP)
		&"matrix_cross":
			var focus := target_player.global_position
			var width := current_pattern.radius
			cross_lanes.assign([
				Rect2(0, focus.y - width, 1920, 2 * width),
				Rect2(focus.x - width, 0, 2 * width, 1080)
			])
		&"data_drop":
			drop_waves_left = DROP_WAVES - 1
			_aim_drop()
		&"error_zone":
			_setup_error_zone_sequence()
			var total_dur := telegraph_time() + current_pattern.active_duration + zone_interval() * float(zone_count()) + 0.5
			_enter_state(
				State.ACTIVE,
				total_dur,
				current_pattern.display_name,
				current_pattern.counterplay_hint
			)

			return
	_enter_state(State.TELEGRAPH, telegraph_time(),
			current_pattern.display_name, current_pattern.counterplay_hint)

## The first warning of each pattern in a round is stretched so newcomers can read it.
func _look() -> void:
	var id := current_pattern.pattern_id
	look_scale = 1.0
	if not seen_patterns.has(id):
		look_scale = first_look if phase == 1 else lerpf(1.0, first_look, AI_FIRST_LOOK)
	seen_patterns[id] = true

func telegraph_time() -> float:
	if melee_only and current_pattern.pattern_id == &"glasses_beam":
		return WILD_BEAM_AIM
	var tempo := night_ease
	if phase == 2:
		tempo = AI_TELL_BY_PATTERN.get(current_pattern.pattern_id, AI_TELL) * ai_ease
	return current_pattern.telegraph_duration * look_scale * tempo

func beam_half_width() -> float:
	if melee_only:
		return WILD_BEAM_HALF_W
	return AI_BEAM_HALF_WIDTH if phase == 2 else BEAM_HALF_WIDTH

## 0 to 1 while the beam recharges for its next shot/sweep.
func beam_recharge() -> float:
	if melee_only:
		return clampf(1.0 - beam_shot_timer / WILD_BEAM_AIM, 0.0, 1.0)
	return clampf((state_duration - state_timer - AI_BEAM_SWEEP) / AI_BEAM_GAP, 0.0, 1.0)

func compile_speed() -> float:
	return AI_COMPILE_SPEED if phase == 2 else COMPILE_SPEED

func compile_waves() -> int:
	return AI_COMPILE_WAVES if phase == 2 else COMPILE_WAVES

func compile_delay() -> float:
	return AI_COMPILE_DELAY if phase == 2 else COMPILE_DELAY

func zone_count() -> int:
	return AI_ZONE_COUNT if phase == 2 else ERROR_ZONE_COUNT

func zone_interval() -> float:
	return AI_ZONE_INTERVAL if phase == 2 else ERROR_ZONE_SPAWN_INTERVAL

func mic_radius() -> float:
	return AI_MIC_RADIUS if phase == 2 else MIC_AOE_RADIUS

func active_time() -> float:
	if melee_only and current_pattern.pattern_id == &"glasses_beam":
		return WILD_BEAM_FIRE + float(WILD_BEAM_SHOTS - 1) * (WILD_BEAM_AIM + WILD_BEAM_FIRE) + 0.08
	if phase == 2:
		match current_pattern.pattern_id:
			&"glasses_beam": return AI_BEAM_SWEEP * 2.0 + AI_BEAM_GAP
			&"red_shift": return current_pattern.active_duration / AI_RUSH_TEMPO
			&"leap_slam":
				if melee != null and melee.waves == 0:
					return Phase2Melee.LEAP_LAND_TIME + 0.42
	return current_pattern.active_duration

func _aim_rush() -> void:
	rush = RedShift.new(global_position, target_player.global_position, current_pattern.radius * (AI_RUSH_REACH if phase == 2 else 1.0))

## One strike on the student and a ring around, where the floor allows.
func _aim_drop() -> void:
	var focus := target_player.global_position
	drop_points.append(focus)
	for i in 6:
		var p := focus + Vector2.from_angle(i * TAU / 6.0) * 465.0
		if p == p.clamp(PlayerController.ARENA_MIN, PlayerController.ARENA_MAX):
			drop_points.append(p)

func _start_mic_shockwave() -> void:
	_clear_hazards()
	last_was_mic_wave = true
	close_range_time = 0.0
	current_pattern = mic_pattern
	current_action_id += 1
	_look()
	_enter_state(
		State.TELEGRAPH,
		telegraph_time(),
		current_pattern.display_name,
		current_pattern.counterplay_hint
	)

func _setup_glasses_beam_telegraph() -> void:
	var aim_pos := target_player.get_body_center() if target_player != null else Vector2(960.0, 780.0)
	var center_angle := (aim_pos - get_glasses_pos()).angle()
	if melee_only:
		beam_start_angle = center_angle
		beam_end_angle = center_angle
		beam_current_angle = center_angle
		beam_lit = false
		beam_returned = false
		beam_locked = false
		beam_shots_left = WILD_BEAM_SHOTS - 1
		beam_shot_timer = WILD_BEAM_AIM
		return
	var half_span := (AI_BEAM_SPAN if phase == 2 else BEAM_SPAN_RAD) * 0.5
	beam_lit = true
	beam_returned = false
	beam_locked = false
	beam_shots_left = 0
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
	code_speed = AI_CODE_SPEED if phase == 2 else CODE_SPEED
	if phase == 1 and parry_lesson and not lesson_done and lesson_volleys < LESSON_VOLLEYS:
		lesson_volleys += 1
		code_speed = LESSON_SPEED

func teaching_parry() -> bool:
	return code_speed < CODE_SPEED and not lesson_done

func _setup_error_zone_sequence() -> void:
	error_zones.clear()
	error_zones_spawned_this_pattern = 0
	error_zones_remaining = zone_count()
	error_spawn_timer = 0.0
	_spawn_one_error_zone_at_player()

func _spawn_one_error_zone_at_player() -> void:
	if error_zones_remaining <= 0:
		return
	error_zones_remaining -= 1
	error_zones_spawned_this_pattern += 1
	error_spawn_timer = zone_interval()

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

	# In wild mode each error zone is a separate threat; in festival night lab they share one hit.
	if phase == 2 or melee_only or error_zones_spawned_this_pattern == 1:
		current_action_id += 1
	var tele := telegraph_time() if current_pattern != null else 0.62
	var act := current_pattern.active_duration if current_pattern != null else 0.35
	error_zones.append({
		"rects": rects,
		"center_cell": Vector2i(base_col, base_row),
		"timer": 0.0,
		"telegraph": tele,
		"active": act,
		"action_id": current_action_id,
	})
	attack_sound.emit(&"boss_error_arm")

func _update_telegraph(delta: float = 0.0) -> void:
	if current_pattern == null:
		return
	if melee != null and target_player != null:
		melee.clock = -state_timer
		melee.step_telegraph(get_state_progress(), global_position, target_player.global_position, target_player.facing)
		if melee.kind == &"combo_slash":
			global_position = melee.origin
		return
	if melee_only and current_pattern.pattern_id == &"glasses_beam" and target_player != null:
		if state_timer > WILD_BEAM_LOCK:
			var want := (target_player.get_body_center() - get_glasses_pos()).angle()
			beam_current_angle = lerp_angle(beam_current_angle, want, clampf(delta * 11.0, 0.0, 1.0))
			beam_locked = false
		else:
			beam_locked = true
		return
	if current_pattern.pattern_id == &"code_transmission" and state_timer > 0.16 and target_player != null:
		var delta_vec := target_player.get_body_center() - get_glasses_pos()
		if delta_vec.length_squared() > 1.0:
			code_aim_dir = delta_vec.normalized()

func _get_code_fan_directions() -> Array[Vector2]:
	var dirs: Array[Vector2] = []
	var base_angle := code_aim_dir.angle()
	var count := AI_CODE_COUNT if phase == 2 else CODE_COUNT
	var step := AI_CODE_STEP if phase == 2 else CODE_FAN_STEP_RAD
	var half_count := float(count - 1) * 0.5
	for i in range(count):
		var angle_offset := (float(i) - half_count) * step
		dirs.append(Vector2.from_angle(base_angle + angle_offset))
	return dirs

func parryable() -> bool:
	if current_pattern == null or state not in [State.TELEGRAPH, State.ACTIVE]:
		return false
	return (WILD_PARRYABLE if melee_only else PARRYABLE).has(current_pattern.pattern_id)

## A golden blow reaches the student. It lands LATE_PARRY later, unless it is turned back.
## Even someone still safe after the last hit can turn it back.
func _golden(action: int) -> void:
	if golden_hit.is_empty() and not target_player.hit_action_ids.has(action) and not target_player.is_parry_protected():
		var grace := FESTIVAL_LATE_PARRY if target_player.festival_parry else LATE_PARRY
		golden_hit = {"left": grace, "action": action, "damage": current_pattern.damage, "id": current_pattern.pattern_id}

func _step_golden(delta: float) -> void:
	if golden_hit.is_empty():
		return
	if golden_hit.get("id", &"") == &"code_transmission":
		if target_player != null and target_player.can_block_heavy() and not target_player.was_hit_by(int(golden_hit.action)):
			var at: Vector2 = golden_hit.get("at", target_player.get_body_center())
			golden_hit = {}
			var to_boss := (get_body_center() - at).normalized()
			if to_boss.is_zero_approx():
				to_boss = Vector2.UP
			var reflected_pkt := {"pos": at, "_prev": at, "vel": to_boss * CODE_REFLECT_SPEED, "reflected": true}
			code_projectiles.assign([reflected_pkt])
			state_timer = maxf(state_timer, 1.8)
			volley_parried = true
			lesson_done = true
			target_player.on_parry_success()
			code_parried.emit(at)
			return
	elif _countered(target_player.get_body_center().move_toward(get_body_center(), 46.0)):
		golden_hit = {}
		return
	golden_hit.left -= delta
	if golden_hit.left <= 0.0:
		var hit := golden_hit
		golden_hit = {}
		if target_player != null and target_player.is_parry_protected():
			return
		if hit.id == &"mic_shockwave" and target_player != null and not mic_knockback_applied and not target_player.is_invulnerable():
			mic_knockback_applied = true
			var away := target_player.global_position - global_position
			var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.DOWN
			target_player.apply_knockback(dir * MIC_KNOCKBACK_SPEED)
		damage_player_requested.emit(hit.damage, hit.action, hit.id)
		if hit.id == &"code_transmission" and target_player != null and target_player.was_hit_by(hit.action):
			code_projectiles.clear()

## The student meets a big attack with the blade up: it breaks, the teacher reels.
func _countered(at: Vector2) -> bool:
	if target_player == null or not target_player.can_block_heavy():
		return false
	golden_hit = {}
	var dmg := REFLECT_DAMAGE if melee_only else HEAVY_PARRY_DAMAGE
	counter_damage = dmg
	lesson_done = true
	var opens_fix := current_pattern.pattern_id == &"red_compile"
	target_player.on_parry_success()
	code_parried.emit(at)
	attack_sound.emit(&"boss_reflect_arrival")
	apply_damage(dmg, -1)
	if state in [State.DEFEATED, State.TRANSITION]:
		return true
	if opens_fix:
		open_fix()
	else:
		_enter_stunned()
	return true

## Seconds until a big attack reaches the student where they stand now.
func _heavy_contact_time() -> float:
	var wait := state_timer if state == State.TELEGRAPH else 0.0
	var age := state_duration - state_timer if state == State.ACTIVE else 0.0
	var foot := target_player.global_position
	match current_pattern.pattern_id:
		&"combo_slash", &"afterimage_rend":
			return melee.contact_time(foot, wait, age) if melee != null else INF
		&"mic_shockwave":
			if state == State.TELEGRAPH and foot.distance_to(get_body_center()) <= mic_radius():
				return wait
		&"red_shift":
			if rush == null or rush.age >= RedShift.CUT or target_player.hit_action_ids.has(current_action_id):
				return INF
			# Run the charge ahead: its body may arrive before the blade does.
			var tick := 1.0 / Engine.physics_ticks_per_second
			var pace := tick * (AI_RUSH_TEMPO if phase == 2 else 1.0)
			var now := rush.age
			var due := INF
			var previous := rush.at(now)
			for frame in range(1, 40):
				rush.age = now + pace * frame
				if rush.touches(foot, previous):
					due = wait + tick * frame
					break
				if rush.age >= RedShift.CUT:
					break
				previous = rush.at(rush.age)
			rush.age = now
			return due
		&"red_compile":
			var reach := current_pattern.radius + target_player.get_parry_radius()
			var best := INF
			for start: Vector2 in compile_starts:
				var gap := target_player.get_body_center() - start
				var side := absf(gap.dot(compile_dir.orthogonal()))
				if side >= reach:
					continue
				var along := gap.dot(compile_dir) - sqrt(reach * reach - side * side)
				for wave in compile_waves():
					var due := maxf(0.0, along) / compile_speed() + wave * compile_delay() - age
					if due > 0.0:
						best = minf(best, wait + due)
			return best
	return INF

## A press now would turn the coming blow back: the one thing gold on the floor means (festival mode).
func press_now() -> bool:
	if melee_only:
		return false
	return target_player != null and parry_contact_time() <= target_player.get_heavy_parry_early() and (target_player.can_start_parry() or target_player.can_block_heavy())

func parry_contact_time() -> float:
	if not parryable():
		return INF
	if current_pattern.pattern_id != &"code_transmission":
		return _heavy_contact_time()
	if volley_parried:
		return INF
	var tick := 1.0 / Engine.physics_ticks_per_second
	var horizon := ceili(0.36 / tick)
	var wait := 0
	var sources := PackedVector2Array()
	var steps := PackedVector2Array()
	if state == State.TELEGRAPH:
		# The warning ends one tick before the first projectile moves.
		wait = ceili(state_timer / tick)
		if wait >= horizon:
			return INF
		for dir in _get_code_fan_directions():
			sources.append(get_glasses_pos())
			steps.append(dir * code_speed * tick)
	elif state == State.ACTIVE:
		for shot in code_projectiles:
			sources.append(shot.pos)
			steps.append(shot.vel * tick)
	else:
		return INF
	# Predict the held direction, using the same slow walk and bounds as the real parry.
	# On the press tick the player changes state without moving.
	var feet := target_player.global_position
	var offset := target_player.get_body_center() - feet
	var move := target_player.parry_step(tick)
	var reach := CODE_RADIUS + target_player.get_parry_radius()
	for frame in range(1, horizon + 1):
		if frame > 1:
			feet = target_player.constrained_feet(feet + move)
		if frame <= wait:
			continue
		for i in sources.size():
			var next := sources[i] + steps[i]
			if _point_to_segment_distance(feet + offset, sources[i], next) <= reach:
				return frame * tick
			sources[i] = next
	return INF

func _activate_current_pattern() -> void:
	if current_pattern == null:
		return
	match current_pattern.pattern_id:
		&"glasses_beam":
			if melee_only:
				beam_lit = true
				beam_locked = true
				beam_shot_timer = WILD_BEAM_FIRE
			else:
				beam_current_angle = beam_start_angle
		&"code_transmission":
			code_projectiles.clear()
			var origin := get_glasses_pos()
			for dir in _get_code_fan_directions():
				code_projectiles.append({
					"pos": origin,
					"vel": dir * code_speed,
					"reflected": false,
				})
		&"error_zone":
			pass
		&"mic_shockwave":
			mic_knockback_applied = false

	_enter_state(
		State.ACTIVE,
		active_time(),
		current_pattern.display_name,
		current_pattern.counterplay_hint
	)
	match current_pattern.pattern_id:
		&"code_transmission": attack_sound.emit(&"boss_gold_launch")
		&"mic_shockwave": attack_sound.emit(&"boss_mic_impact")
		&"matrix_cross": attack_sound.emit(&"boss_cross_ignite")
		&"data_drop": attack_sound.emit(&"boss_data_land")
		&"red_shift": attack_sound.emit(&"boss_rush_drive")
		&"red_compile": compile_announced = 0
	# Resolve the same area that will be drawn this tick, including the very first angle.
	if current_pattern.pattern_id in [&"glasses_beam", &"matrix_cross", &"data_drop", &"mic_shockwave", &"red_compile"]:
		_update_active_pattern(0.0)

func _transition_to_ai_lab(key_hit: bool) -> void:
	transition_from_fix = key_hit
	_clear_hazards()
	phase = 2
	current_pattern = null
	pattern_index = 0
	# The attacks return changed, so each gets a first look again.
	seen_patterns.clear()
	close_range_time = 0.0
	# Guarantee the first AI attack even if the player is standing nearby.
	last_was_mic_wave = true
	_enter_state(State.TRANSITION, TRANSITION_TIME, "AI실 개방", "잠시 후 코드 절단")
	phase_changed.emit(phase)

func _check_lab_hit() -> void:
	var foot := target_player.global_position
	for lane in cross_lanes:
		if foot == foot.clamp(lane.position, lane.end):
			damage_player_requested.emit(current_pattern.damage, current_action_id, current_pattern.pattern_id)
			return
	for point in drop_points:
		if foot.distance_to(point) <= current_pattern.radius:
			damage_player_requested.emit(current_pattern.damage, current_action_id, current_pattern.pattern_id)
			return

func _update_active_pattern(delta: float) -> void:
	if current_pattern == null:
		return
	# Expired areas will not be rendered. Never hit a player entering a cleared lane.
	if state_timer <= 0.000001 and current_pattern.pattern_id in [&"matrix_cross", &"data_drop", &"glasses_beam", &"mic_shockwave"]:
		var again := drop_waves_left
		_clear_hazards()
		if again > 0:
			drop_waves_left = again - 1
			current_action_id += 1
			_aim_drop()
			_enter_state(State.TELEGRAPH, DROP_AGAIN * look_scale, current_pattern.display_name, current_pattern.counterplay_hint)
			return
		_enter_recover()
		return
	match current_pattern.pattern_id:
		&"red_shift":
			if state_timer <= 0.000001:
				rush = null
				_enter_recover()
				return
			var previous := global_position
			var old := rush.age
			rush.age = (state_duration - state_timer) * (AI_RUSH_TEMPO if phase == 2 else 1.0)
			global_position = rush.at(rush.age)
			if old < RedShift.RUN and rush.age >= RedShift.RUN:
				attack_sound.emit(&"boss_rush_plant")
			if old < RedShift.CUT and rush.age >= RedShift.CUT:
				cut_started.emit()
			if melee_only:
				var rush_touches := rush.touches(target_player.global_position, previous)
				if target_player != null and target_player.is_parrying() and not target_player.was_hit_by(current_action_id):
					var in_dash := rush.age < RedShift.CUT and (rush.age < RedShift.RUN or not previous.is_equal_approx(rush.finish)) and rush.in_dash_corridor(target_player.global_position, previous, 14.0, 14.0)
					var in_cut := rush.age >= RedShift.CUT and target_player.global_position.distance_to(rush.finish) <= rush.radius + 14.0
					if rush_touches or in_dash or in_cut:
						golden_hit = {}
						counter_damage = REFLECT_DAMAGE
						target_player.on_parry_success()
						code_parried.emit(target_player.get_body_center().move_toward(get_body_center(), 46.0))
						attack_sound.emit(&"boss_reflect_arrival")
						melee_impact.emit(get_body_center(), &"melee_parry")
						reflected_hit.emit()
						apply_damage(REFLECT_DAMAGE, -1)
						if state != State.DEFEATED:
							_enter_stunned()
						return
				if rush_touches:
					damage_player_requested.emit(current_pattern.damage, current_action_id, &"red_shift")
			elif rush.touches(target_player.global_position, previous):
				_golden(current_action_id)
		&"last_exam":
			_step_exam(delta)
		&"combo_slash", &"shadow_step", &"afterimage_rend", &"leap_slam":
			if state_timer <= 0.000001 or melee == null:
				var finished_leap := current_pattern.pattern_id == &"leap_slam"
				melee = null
				if finished_leap:
					_enter_stunned(1.5, "도약 강타 후 경직 (1.5초)")
				else:
					_enter_recover()
				return
			var previous_melee_pos := global_position
			melee.clock = state_duration - state_timer
			var res := melee.advance_active(state_duration - state_timer, global_position, target_player.global_position, target_player.facing)
			global_position = res["boss_pos"]
			var cue: StringName = res["cue"]
			if cue != &"":
				attack_sound.emit(cue)
			var impact_kind: StringName = res["impact_kind"]
			if impact_kind != &"":
				melee_impact.emit(res["impact_pos"], impact_kind)
			var melee_action_id := current_action_id + int(res["action_offset"])
			if melee_only:
				var hit_is_parryable := bool(res["parryable"]) and bool(res["hit"])
				var combo_parried := (
					melee.kind == &"combo_slash"
					and target_player != null
					and target_player.is_parrying()
					and not target_player.was_hit_by(melee_action_id)
					and (hit_is_parryable or melee.can_parry_combo(target_player.global_position, 16.0))
				)
				var rend_parried := (
					melee.kind == &"afterimage_rend"
					and melee.stage == 1
					and target_player != null
					and target_player.is_parrying()
					and not target_player.was_hit_by(current_action_id)
					and (hit_is_parryable or _point_to_segment_distance(target_player.global_position, previous_melee_pos, global_position) <= Phase2Melee.REND_DIRECT_HALF_W + 16.0)
				)
				if combo_parried or rend_parried:
					golden_hit = {}
					counter_damage = REFLECT_DAMAGE
					target_player.on_parry_success()
					code_parried.emit(target_player.get_body_center().move_toward(get_body_center(), 46.0))
					attack_sound.emit(&"boss_reflect_arrival")
					melee_impact.emit(get_body_center(), &"melee_parry")
					reflected_hit.emit()
					apply_damage(REFLECT_DAMAGE, -1)
					if state != State.DEFEATED:
						_enter_stunned()
					return
				if bool(res["hit"]):
					damage_player_requested.emit(roundi(current_pattern.damage * float(res["power"])), melee_action_id, current_pattern.pattern_id)
			elif bool(res["parryable"]) and bool(res["hit"]):
				_golden(melee_action_id)
			elif bool(res["hit"]):
				damage_player_requested.emit(roundi(current_pattern.damage * float(res["power"])), melee_action_id, current_pattern.pattern_id)
		&"red_compile":
			_update_compile(delta)
		&"matrix_cross", &"data_drop":
			_check_lab_hit()
		&"glasses_beam":
			if melee_only:
				beam_shot_timer -= delta
				if beam_lit:
					_check_beam_hit()
					if beam_shot_timer <= 0.0:
						if beam_shots_left > 0:
							beam_shots_left -= 1
							beam_lit = false
							beam_locked = false
							beam_shot_timer = WILD_BEAM_AIM
							current_action_id += 1
							attack_sound.emit(&"boss_lens_reprime")
						else:
							beam_lit = false
							_enter_recover()
							return
				else:
					if beam_shot_timer > WILD_BEAM_LOCK and target_player != null:
						var want := (target_player.get_body_center() - get_glasses_pos()).angle()
						beam_current_angle = lerp_angle(beam_current_angle, want, clampf(delta * 11.0, 0.0, 1.0))
						beam_locked = false
					else:
						beam_locked = true
					if beam_shot_timer <= 0.0:
						beam_lit = true
						beam_locked = true
						beam_shot_timer = WILD_BEAM_FIRE
						attack_sound.emit(&"boss_lens_launch")
						_check_beam_hit()
				return
			var sweep := state_duration
			var elapsed := state_duration - state_timer
			if phase == 2:
				sweep = AI_BEAM_SWEEP
				if elapsed >= AI_BEAM_SWEEP - 0.000001 and not beam_returned:
					# Dark while it recharges: the same fan, now read from the far side.
					beam_returned = true
					beam_lit = false
					attack_sound.emit(&"boss_lens_reprime")
					var far := beam_end_angle
					beam_end_angle = beam_start_angle
					beam_start_angle = far
				if beam_returned:
					elapsed -= AI_BEAM_SWEEP + AI_BEAM_GAP
					if elapsed < -0.000001:
						beam_current_angle = beam_start_angle
						return
					if not beam_lit:
						beam_lit = true
						attack_sound.emit(&"boss_lens_launch")
						attack_sound.emit(&"boss_lens_body")
			# Include both endpoints in the visible sweep at 60 Hz.
			var hz := Engine.physics_ticks_per_second
			var last := maxi(1, ceili(sweep * hz - 0.000001) - 1)
			var progress := clampf(elapsed * hz / last, 0.0, 1.0)
			beam_current_angle = lerpf(beam_start_angle, beam_end_angle, progress)
			_check_beam_hit()
		&"code_transmission":
			_update_code_projectiles(delta)
			if state == State.ACTIVE and golden_hit.is_empty() and (code_projectiles.is_empty() or state_timer <= 0.0):
				code_projectiles.clear()
				_enter_recover()
		&"error_zone":
			_update_error_zones(delta)
			if state == State.ACTIVE and error_zones_remaining <= 0 and error_zones.is_empty():
				_enter_recover()
		&"mic_shockwave":
			var mic_win := 0.05 if melee_only else MIC_HIT_WINDOW
			if state_duration - state_timer <= mic_win:
				_check_mic_shockwave_hit()

func compile_clear_distance() -> float:
	if state != State.ACTIVE or compile_starts.is_empty():
		return 0.0
	# The first lane's last packet has the same progress as the other two.
	var last_wave := (compile_waves() - 1) * compile_starts.size()
	if red_packets.size() <= last_wave:
		return 0.0
	var rear: Vector2 = red_packets[last_wave].pos
	return maxf(0.0, rear.distance_to(compile_starts[0]) - current_pattern.radius - target_player.get_hurtbox_radius())

func compile_cleared_screen() -> bool:
	var cleared := compile_clear_distance()
	if cleared <= 0.0:
		return false
	for source in compile_starts:
		var p := source + compile_dir * cleared
		if p.x >= 0 and p.x <= 1920 and p.y >= 82 and p.y <= 985:
			return false
	return true

func _update_compile(delta: float = 0.0) -> void:
	red_packets.clear()
	var elapsed := state_duration - state_timer
	var victim := target_player.get_body_center()
	var hurt_reach := current_pattern.radius + target_player.get_hurtbox_radius()
	var parry_reach := (hurt_reach + 22.0) if melee_only else (current_pattern.radius + target_player.get_parry_radius())
	var speed := compile_speed()
	for wave in compile_waves():
		var age := elapsed - wave * compile_delay()
		if age < 0.0:
			continue
		if wave >= compile_announced:
			compile_announced = wave+1
			attack_sound.emit(&"boss_compile_shot")
		var prev_age := maxf(0.0, age - delta)
		for lane in compile_starts.size():
			var pos := compile_starts[lane] + compile_dir * speed * age
			var prev_pos := compile_starts[lane] + compile_dir * speed * prev_age
			red_packets.append({"pos": pos, "prev": prev_pos, "label": (wave + lane) % 3})
	if not target_player.was_hit_by(current_action_id):
		for pkt in red_packets:
			var pos: Vector2 = pkt["pos"]
			var prev_pos: Vector2 = pkt["prev"]
			var dist := _point_to_segment_distance(victim, prev_pos, pos) if melee_only else pos.distance_to(victim)
			if dist <= parry_reach and _countered(pos):
				return
	if not target_player.is_parry_protected():
		for pkt in red_packets:
			var pos: Vector2 = pkt["pos"]
			var prev_pos: Vector2 = pkt["prev"]
			var dist := _point_to_segment_distance(victim, prev_pos, pos) if melee_only else pos.distance_to(victim)
			if dist <= hurt_reach:
				if melee_only or target_player.festival_parry:
					if golden_hit.is_empty() and not target_player.was_hit_by(current_action_id):
						var grace := 0.035 if melee_only else FESTIVAL_LATE_PARRY
						golden_hit = {"left": grace, "action": current_action_id, "damage": current_pattern.damage, "id": &"red_compile"}
					return
				damage_player_requested.emit(current_pattern.damage, current_action_id, &"red_compile")
				if not active_enabled:
					return
	if state_timer > 0.0 or not golden_hit.is_empty():
		return
	open_fix()

## The opening after the compile attack.
func open_fix() -> void:
	_clear_hazards()
	# Keep the key within reach, clear of the boss, and away from the player's current feet.
	var feet := target_player.global_position
	var offset := 320.0 if feet.x < 960.0 else -320.0
	fix_position = Vector2(feet.x + offset, clampf(feet.y, 470, 875))
	if fix_position.distance_to(global_position) < 230:
		var side := 1.0 if feet.y < 610 else -1.0
		fix_position = Vector2(feet.x + offset * 0.38, feet.y + side * 292)
		if fix_position.distance_to(global_position) < 230:
			fix_position = Vector2(feet.x, feet.y + side * 316)
			# Near the upper wall the two clamped options can both land under the teacher.
			# This point is 449 px from the previous candidate and stays inside the arena.
			if fix_position.distance_to(global_position) < 158:
				fix_position = feet + Vector2(offset,0)
	_enter_state(State.FIX, current_pattern.recover_duration, "수정 키", "FIX를 밟으세요")

func _collect_fix() -> void:
	var start := fix_position
	var before := hp
	if not apply_damage(FIX_DAMAGE, -1, true):
		return
	if state == State.FIX:
		_enter_stunned()
		fixed_stun = true
	fix_applied.emit(start, before - hp)

## Freeze for an impact (hitstop) for some physics ticks, without touching any timer.
func hold(ticks: int) -> void:
	hold_ticks = maxi(hold_ticks, ticks)
	flinch(ticks)

## Rattle the body one sprite pixel either way; the fight keeps running.
func flinch(ticks: int) -> void:
	flinch_ticks = maxi(flinch_ticks, ticks)

## What a listed damage value takes off in the current booth mode.
func dealt(amount: int) -> int:
	return roundi(amount * damage_scale * (EXAM_HIT if exam != null else 1.0))

func reflect_damage() -> int:
	if melee_only:
		return REFLECT_DAMAGE
	return REFLECT_DAMAGE if phase == 2 else REFLECT_DAMAGE_NIGHT

## A knocked-down student gets DOWN_BREATHER after control returns before any attack lands.
func _student_needs_room() -> bool:
	if target_player == null:
		return false
	var left := target_player.down_left()
	return left > 0.0 and left + DOWN_BREATHER > _shortest_telegraph()

func _shortest_telegraph() -> float:
	var best := mic_pattern.telegraph_duration if mic_pattern != null else 0.55
	for p in patterns:
		best = minf(best, p.telegraph_duration)
	return best

func _enter_recover() -> void:
	var rec := current_pattern.recover_duration if current_pattern != null else 0.50
	if phase == 2:
		rec *= AI_RECOVER
	rec *= rest_ease
	var title := current_pattern.display_name if current_pattern != null else "회복"
	_enter_state(State.RECOVER, rec, title + " 종료", "공격 틈!")

func _enter_stunned(duration: float = STUN_DURATION, title: String = "패링 성공! 보스 경직") -> void:
	fixed_stun = false
	_clear_hazards()
	_enter_state(State.STUNNED, duration, title, "좌클릭 기본 공격 찬스!")
	stunned.emit(duration)

func _check_beam_hit() -> void:
	if target_player == null or current_pattern == null:
		return
	var origin := get_glasses_pos()
	var end_pt := origin + Vector2.from_angle(beam_current_angle) * BEAM_LENGTH
	var dist := _point_to_segment_distance(target_player.get_body_center(), origin, end_pt)
	if dist <= beam_half_width() + target_player.get_hurtbox_radius():
		damage_player_requested.emit(current_pattern.damage, current_action_id, &"glasses_beam")

func _update_code_projectiles(delta: float) -> void:
	if code_projectiles.is_empty():
		return

	var arena_bounds := Rect2(-80.0, -80.0, 2080.0, 1240.0)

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
				attack_sound.emit(&"boss_reflect_arrival")
				counter_damage = reflect_damage()
				if phase == 2:
					reflected_hit.emit()
				apply_damage(reflect_damage(),-1)
				if state in [State.DEFEATED, State.TRANSITION]:
					return
				_enter_stunned()
				return
			continue

		var previous := pos
		pos += vel * delta
		proj["pos"] = pos
		proj["_prev"] = previous

		if not arena_bounds.has_point(pos):
			code_projectiles.remove_at(i)

	if target_player != null and not volley_parried:
		var p_center := target_player.get_body_center()
		var hurt_r := target_player.get_hurtbox_radius() + CODE_RADIUS
		var parry_r := (hurt_r + 22.0) if melee_only else (target_player.get_parry_radius() + CODE_RADIUS)
		if target_player.is_parrying() and not target_player.was_hit_by(current_action_id):
			for proj in code_projectiles:
				if bool(proj["reflected"]):
					continue
				var prev_p: Vector2 = proj.get("_prev", proj["pos"])
				var cur_p: Vector2 = proj["pos"]
				if _point_to_segment_distance(p_center, prev_p, cur_p) <= parry_r:
					golden_hit = {}
					proj["reflected"] = true
					var to_boss := (get_body_center() - cur_p).normalized()
					proj["vel"] = to_boss * CODE_REFLECT_SPEED
					state_timer = maxf(state_timer, 1.8)
					volley_parried = true
					lesson_done = true
					target_player.on_parry_success()
					code_parried.emit(cur_p)
					code_projectiles.assign([proj])
					return
		if not target_player.is_parry_protected():
			for i in range(code_projectiles.size() - 1, -1, -1):
				var proj: Dictionary = code_projectiles[i]
				if bool(proj["reflected"]):
					continue
				var prev_p: Vector2 = proj.get("_prev", proj["pos"])
				var cur_p: Vector2 = proj["pos"]
				if _point_to_segment_distance(p_center, prev_p, cur_p) <= hurt_r:
					if melee_only or target_player.festival_parry:
						if golden_hit.is_empty() and not target_player.was_hit_by(current_action_id):
							var grace := 0.035 if melee_only else FESTIVAL_LATE_PARRY
							golden_hit = {"left": grace, "action": current_action_id, "damage": current_pattern.damage, "id": &"code_transmission", "at": cur_p}
						return
					code_projectiles.remove_at(i)
					damage_player_requested.emit(current_pattern.damage, current_action_id, &"code_transmission")
					if target_player.was_hit_by(current_action_id):
						code_projectiles.clear()
						return

func _update_error_zones(delta: float) -> void:
	if error_zones_remaining > 0:
		error_spawn_timer -= delta
		if error_spawn_timer <= 0.0:
			_spawn_one_error_zone_at_player()

	var sounded := false
	for i in range(error_zones.size() - 1, -1, -1):
		var zone: Dictionary = error_zones[i]
		var previous: float = zone["timer"]
		var t := previous + delta
		zone["timer"] = t
		var tele: float = float(zone["telegraph"])
		var act: float = float(zone["active"])
		if t >= tele and t < tele + act:
			if previous < tele and not sounded:
				attack_sound.emit(&"boss_error_ignite")
				sounded = true
			_check_single_error_zone_hit(zone)
			if not active_enabled: return
		elif t >= tele + act:
			error_zones.remove_at(i)

func _check_single_error_zone_hit(zone: Dictionary) -> void:
	if target_player == null or current_pattern == null:
		return
	var p_pos := target_player.global_position
	var rects: Array = zone["rects"]
	for rect in rects:
		var r: Rect2 = rect
		var closest := Vector2(
			clampf(p_pos.x, r.position.x, r.end.x),
			clampf(p_pos.y, r.position.y, r.end.y)
		)
		if p_pos == closest:
			damage_player_requested.emit(current_pattern.damage, int(zone["action_id"]), &"error_zone")
			return

func _check_mic_shockwave_hit() -> void:
	if target_player == null or current_pattern == null:
		return
	if target_player.was_hit_by(current_action_id) or target_player.is_parry_protected():
		return
	var boss_center := get_body_center()
	if target_player.global_position.distance_to(boss_center) <= mic_radius():
		if not melee_only and _countered(target_player.get_body_center().move_toward(boss_center, 46.0)):
			return
		if not melee_only and target_player.festival_parry:
			_golden(current_action_id)
			return
		# Push first: the hit itself starts the invulnerable grace.
		if not mic_knockback_applied and not target_player.is_invulnerable():
			mic_knockback_applied = true
			var away := target_player.global_position - global_position
			var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.DOWN
			target_player.apply_knockback(dir * MIC_KNOCKBACK_SPEED)
		damage_player_requested.emit(current_pattern.damage, current_action_id, &"mic_shockwave")

func is_vanished() -> bool:
	if melee == null or state not in [State.TELEGRAPH, State.ACTIVE]:
		return false
	if melee.kind == &"shadow_step" and state == State.ACTIVE and melee.stage == 0:
		return true
	if melee.kind == &"leap_slam":
		if state == State.TELEGRAPH and melee.visual_air_height >= 20.0:
			return true
		if state == State.ACTIVE and melee.age < Phase2Melee.LEAP_LAND_TIME:
			return true
	return melee.visual_alpha <= 0.05 or melee.visual_air_height >= 80.0

func is_trajectory_active() -> bool:
	return current_pattern != null and exam == null and state in [State.TELEGRAPH, State.ACTIVE] and not is_vanished()

func receive_heavy_skill_hit(action_id: int, impact_pos: Vector2, skill_radius: float, damage: int) -> Dictionary:
	if state in [State.DEFEATED, State.TRANSITION] or is_vanished():
		return {"hit": false, "interrupted": false}
	var reach := skill_radius + HURTBOX_RADIUS
	if impact_pos.distance_to(global_position) > reach and impact_pos.distance_to(get_body_center()) > reach:
		return {"hit": false, "interrupted": false}
	var was_trajectory := is_trajectory_active()
	var landed := apply_damage(damage, action_id)
	if not landed:
		return {"hit": false, "interrupted": false}
	var interrupted := false
	if was_trajectory and state not in [State.DEFEATED, State.TRANSITION]:
		interrupted = true
		_enter_stunned()
	return {"hit": true, "interrupted": interrupted}

func check_player_melee_hit(action_id: int, origin: Vector2, direction: Vector2, attack_range: float, half_angle_rad: float, damage: int) -> bool:
	if state == State.DEFEATED or is_vanished():
		return false
	var to_boss := get_body_center() - origin
	var dist := to_boss.length()
	if dist > attack_range + HURTBOX_RADIUS:
		return false
	if direction.is_zero_approx():
		return false
	if dist > 0.01:
		var offset := direction.angle_to(to_boss)
		var closest_ray := direction.normalized().rotated(clampf(offset, -half_angle_rad, half_angle_rad))
		var endpoint := origin + closest_ray * attack_range
		if _point_to_segment_distance(get_body_center(), origin, endpoint) > HURTBOX_RADIUS:
			return false
	return apply_damage(damage, action_id)

func apply_damage(amount: int, action_id: int, key_hit: bool = false) -> bool:
	if not active_enabled or state in [State.DEFEATED, State.TRANSITION] or is_vanished() or amount <= 0:
		return false
	if last_stand == SPENT and state == State.STUNNED and state_duration - state_timer < SPENT_GRACE and amount < PHASE_THRESHOLD:
		return false
	if action_id >= 0 and hit_action_ids.has(action_id):
		return false
	if action_id >= 0:
		hit_action_ids[action_id] = true
	# A collected key keeps its full value when crossing the phase boundary.
	var floor_hp := PHASE_THRESHOLD if phase == 1 and not key_hit else 0
	# A blow as large as the whole bar (tests, tools) skips the last stand.
	if melee_only and phase == 2 and amount < PHASE_THRESHOLD:
		if last_stand < 0 and hp - dealt(amount) <= LAST_STAND_HP:
			last_stand_due = true
		if last_stand_due or last_stand == CALLED:
			floor_hp = mini(hp, LAST_STAND_HP)
		elif last_stand == ASKING:
			floor_hp = 1
	amount = dealt(amount)
	if exam != null:
		exam_left -= amount
	hp = clampi(hp - amount, floor_hp, MAX_HP)
	hurt_flash_timer = 0.14
	hp_changed.emit(hp, MAX_HP)
	damaged.emit(amount, action_id)
	if phase == 1 and hp <= PHASE_THRESHOLD:
		_transition_to_ai_lab(key_hit)
	elif hp <= 0:
		_clear_hazards()
		_enter_state(State.DEFEATED, 0.0, "보스 격파!", "")
		defeated.emit()
	queue_redraw()
	return true

func force_pattern_for_test(pattern_id: StringName) -> void:
	if pattern_id == &"mic_shockwave":
		_start_mic_shockwave()
		return
	var sequence: Array = second_phase() if phase == 2 else first_phase()
	for i in range(sequence.size()):
		if sequence[i].pattern_id == pattern_id:
			last_was_mic_wave = true # prevent random mic override when forcing a main pattern
			pattern_index = i
			_begin_next_pattern()
			return
	var fallback := load("res://resources/patterns/%s.tres" % String(pattern_id)) as BossPatternData
	if fallback != null:
		_start_pattern(fallback)

func _point_to_segment_distance(point: Vector2, seg_a: Vector2, seg_b: Vector2) -> float:
	var ab := seg_b - seg_a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq <= 0.0001:
		return point.distance_to(seg_a)
	var t := clampf((point - seg_a).dot(ab) / ab_len_sq, 0.0, 1.0)
	var proj := seg_a + ab * t
	return point.distance_to(proj)

func covers_player() -> bool:
	if not target_player or is_vanished():
		return false
	var offset := target_player.global_position - global_position
	return offset.y < 0.0 and offset.y > -180 and absf(offset.x) < 113

func charging() -> bool:
	if rush != null and state == State.ACTIVE and rush.age < RedShift.RUN:
		return true
	if melee != null and state == State.ACTIVE:
		if melee.kind == &"afterimage_rend" and melee.stage == 1:
			return true
		if melee.kind == &"combo_slash" and melee.stage in [1, 3, 5]:
			return true
	return false

## Blocks of 2 x 2 sprite pixels fly in, glowing, and settle from the shoes up.
func _draw_forming(frame: int) -> void:
	if _blocks.is_empty():
		var art := SHEET.get_image()
		if art.is_compressed():
			art.decompress()
		for y in range(0, 64, 2):
			for x in range(0, 64, 2):
				if art.get_pixel(6 * 64 + x, y).a > 0.5 or art.get_pixel(6 * 64 + x + 1, y + 1).a > 0.5:
					_blocks.append(Vector2i(x, y))
	for i in _blocks.size():
		var cell := _blocks[i]
		var start := 0.42 * (1.0 - cell.y / 64.0) + 0.16 * TeacherRig._hash(i, 1)
		var u := clampf((forming - start) / 0.4, 0.0, 1.0)
		if u <= 0.0:
			continue
		var home := Vector2(-96, -180) + Vector2(cell) * 3.0
		var far := Vector2((TeacherRig._hash(i, 2) - 0.5) * 520.0, -40.0 - 230.0 * TeacherRig._hash(i, 3))
		var left := pow(1.0 - u, 3.0)
		var spot := (home + far * left).snapped(Vector2(3, 3))
		if u < 0.85:
			var big := 6.0 if i % 3 else 9.0
			draw_rect(Rect2(spot, Vector2(big, big)), [Color("ff365b"), Color("60ffe3"), Color("fff2dc")][i % 3 if i % 9 else 2])
		else:
			draw_texture_rect_region(SHEET, Rect2(spot, Vector2(6, 6)), Rect2(frame * 64 + cell.x, cell.y, 2, 2))

func _draw() -> void:
	var air_y := melee.visual_air_height if melee != null and state in [State.TELEGRAPH, State.ACTIVE] else 0.0
	var vis_alpha := melee.visual_alpha if melee != null and state in [State.TELEGRAPH, State.ACTIVE] else 1.0
	if vis_alpha <= 0.01:
		return
	var shadow_scale := clampf(1.0 - air_y / 700.0, 0.35, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(shadow_scale, 0.4 * shadow_scale) * smoothstep(0.35, 0.8, forming))
	draw_circle(Vector2.ZERO, 71, Color("0a0c276e"))
	draw_set_transform(Vector2.ZERO)
	if state == State.TRANSITION:
		var elapsed := domain_beat()
		var arc := sin(PI * clampf(elapsed / 0.82,0,1))
		var recoil := smoothstep(0,0.82,elapsed)*(1.0-smoothstep(2.08,2.78,elapsed))
		var down := smoothstep(0.44,0.82,elapsed)*(1.0-smoothstep(2.06,2.72,elapsed))
		var crouch := sin(PI*smoothstep(2.02,2.76,elapsed))
		var gathering := smoothstep(2.78,3.83,elapsed)*(1.0-smoothstep(3.93,4.22,elapsed))
		var lift := 105.0 if transition_from_fix else 61.0
		# Rotate around the center of mass, fixing the landing height as the torso settles.
		var rotation := -0.38*arc-1.45*down
		var pivot := Vector2(-66*recoil,-78-lift*arc+49*down+24*crouch-17*gathering)
		var real := TRANSITION_TIME - state_timer
		if real >= KNEEL and real < UPRIGHT:
			# No tumbling: the coat sinks over the legs in whole pixels, and comes up again.
			var u := smoothstep(STAND, UPRIGHT - 0.06, real)
			rig.kneel(self, roundi(9.0 * (1.0 - u)), real > STAND + 0.12)
			return
		if real >= GET_UP and real < KNEEL:
			var push := smoothstep(GET_UP, KNEEL, real)
			rotation = lerpf(-1.45, -0.35, push)
			pivot = Vector2(-66, -29).lerp(Vector2(-14, -66), push)
			crouch = 0.0
		elif real > 1.3 and real < GET_UP:
			# Lying there but alive: a breath of one pixel.
			pivot.y += -3.0 if fmod(real, 1.3) < 0.35 else 0.0
		draw_set_transform(pivot,rotation,Vector2(1+0.05*crouch,1-0.14*crouch))
		var pose := 4 if elapsed < 2.24 else (0 if elapsed < 2.78 or elapsed > 5.2 else 5)
		if gathering > 0.0:
			# The one moment the teacher is the show: a great circle behind, energy in both hands.
			draw_set_transform(Vector2.ZERO)
			TeacherRig.seal(self, Vector2(0, -92), 330.0, 1.0, anim_time * 0.8, gathering, TeacherRig.RED)
			for side: float in [-1.0, 1.0]:
				TeacherRig.aura(self, TeacherRig.spot(TeacherRig.hand(2, side)) + Vector2(0, -17 * gathering), gathering * 1.5, TeacherRig.RED, anim_time + side)
			draw_set_transform(pivot,rotation,Vector2(1+0.05*crouch,1-0.14*crouch))
		draw_texture_rect_region(SHEET,Rect2(-96,-102,192,192),Rect2(pose*64,0,64,64))
		draw_set_transform(Vector2.ZERO)
		return
	var frame := 1 if fmod(anim_time, 2.9) < 0.12 else 0
	if cinematic_pose >= 0 and state in [State.IDLE, State.FIX, State.DEFEATED]:
		frame = cinematic_pose
	elif state == State.STUNNED or state == State.DEFEATED:
		frame = 4
	elif state == State.TRANSITION:
		frame = 5
	elif current_pattern != null and state in [State.TELEGRAPH, State.ACTIVE]:
		match current_pattern.pattern_id:
			# Every other attack is acted out by the rig.
			&"red_shift": frame = 0
	var rattle := 0.0
	if flinch_ticks > 0:
		rattle = 3.0 if flinch_ticks % 2 == 0 else -3.0
	var tint := Color("ff9d94") if hurt_flash_timer > 0 else Color.WHITE
	tint.a *= vis_alpha
	if phase == 2 and not rush and not melee and state not in [State.STUNNED, State.DEFEATED]:
		for k in 7:
			var theta := k * TAU / 7.0 + anim_time * 0.7
			var pos := Vector2(cos(theta) * 104, -94 + sin(theta) * 54)
			# Orbiting code brackets are scenery. Diamonds are reserved for incoming attacks.
			var side := 1 if pos.x >= 0 else -1
			var bracket := PackedVector2Array([pos + Vector2(-side * 8,-9), pos + Vector2(0,-9),
					pos + Vector2(0,9), pos + Vector2(-side * 8,9)])
			draw_polyline(bracket, Color("731c4d"), 9)
			draw_polyline(bracket, Color("ff6680"), 4)
	if rush and state in [State.ACTIVE,State.TELEGRAPH]:
		var side := 1.0 if rush.direction.x >= 0 else -1.0
		if state == State.ACTIVE and rush.age < RedShift.RUN + 0.12:
			var distance := rush.at(rush.age-0.20).distance_to(global_position)
			BladeFX.jet(self,Vector2(0,-67),rush.direction,distance,true,not melee_only,false,melee_only)
		if state == State.ACTIVE and rush.age >= RedShift.RUN:
			side = -1.0 if rush.facing.x < 0.0 else 1.0
		var lean := -0.16 * get_state_progress() if state == State.TELEGRAPH else (0.31 if rush.age < RedShift.RUN else -0.15)
		if rush.age>=RedShift.CUT:
			lean = lerpf(-0.15,0.22,smoothstep(RedShift.CUT,RedShift.CUT+0.14,rush.age))
		draw_set_transform(Vector2.ZERO,lean*side,Vector2(side,1))
		# Torso and trailing arm angle into the lunge. The weapon arm follows the fan in the VFX layer.
		for i in 2:
			var base := Vector2(-22,-73+i*18)
			var tail := base + Vector2(-97-i*26,23-i*45+10*sin(anim_time*18))
			BladeFX.shard(self,base.lerp(tail,0.5),base.direction_to(tail),base.distance_to(tail)/2,15-i*4,Color("790f42"))
			BladeFX.shard(self,base.lerp(tail,0.5),base.direction_to(tail),base.distance_to(tail)/2,7-i*2,Color("ff2542"))
		draw_texture_rect_region(SHEET,Rect2(-96,-180,192,111),Rect2(frame*64,0,64,37),tint)
		draw_texture_rect_region(SHEET,Rect2(-96,-69,135,36),Rect2(frame*64,37,45,12),tint)
		draw_texture_rect_region(SHEET,Rect2(-96,-33,96,33),Rect2(frame*64,49,32,11),tint)
		var step := smoothstep(RedShift.RUN-0.1,RedShift.CUT,rush.age)
		draw_texture_rect_region(SHEET,Rect2(step*14,-33,96,33+step*7),Rect2(frame*64+32,49,32,11),tint)
		draw_line(Vector2(-39,-118),Vector2(-18,-111),Color("311737"),5)
		draw_line(Vector2(18,-111),Vector2(39,-118),Color("311737"),5)
		BladeFX.glint(self,Vector2(22,-105),Vector2.RIGHT,18,SignalFX.RED,tint.a)
		draw_rect(Rect2(-12,-94,27,16),Color("ffe6d9"))
		draw_line(Vector2(-11,-86),Vector2(9,-86),Color("9d4053"),4)
	elif state == State.DEFEATED and cinematic_pose < 0:
		# After the final freeze the teacher sags to one side, in whole sprite pixels.
		var sag := smoothstep(0.05, 0.6, defeat_age)
		draw_set_transform(Vector2(rattle, snappedf(24.0 * sag, 3.0)), -0.20 * sag, Vector2(1.0, 1.0 - 0.12 * sag))
		draw_texture_rect_region(SHEET, Rect2(-96,-180,192,192), Rect2(frame*64,0,64,64), tint)
	elif forming < 1.0:
		_draw_forming(frame)
	elif state == State.STUNNED and last_stand == SPENT:
		# On one knee, breathing hard.
		rig.kneel(self, 9 if fmod(anim_time, 0.9) < 0.45 else 8, false)
	elif cinematic_pose >= 0 or frame == 4:
		draw_texture_rect_region(SHEET, Rect2(-96+rattle,-180,192,192), Rect2(frame*64,0,64,64), tint)
	elif melee != null and melee.kind == &"afterimage_rend" and state == State.ACTIVE and melee.stage == 1:
		# The whole teacher becomes the projectile.
		BladeFX.jet(self, Vector2(0.0, -76.0), melee.facing, 220.0, true, not melee_only, false, melee_only)
		draw_set_transform(Vector2(0.0, -76.0), melee.facing.angle(), Vector2(1.28, 0.78))
		draw_texture_rect_region(SHEET, Rect2(-96,-96,192,192), Rect2(frame*64,0,64,64), Color("fff2b8"))
		BladeFX.glint(self, Vector2(72, 0), Vector2.RIGHT, 38.0, SignalFX.GOLD, 0.98)
	else:
		if air_y > 0.5:
			draw_set_transform(Vector2(0.0, -air_y))
		rig.draw(self, tint, rattle)
	draw_set_transform(Vector2.ZERO)
	if state == State.STUNNED and last_stand != SPENT:
		draw_rect(Rect2(-75,-191,150,16), Color("120f29"))
		draw_rect(Rect2(-72,-188,144.0 * (1.0-get_state_progress()),10), Color("ffdb69"))
		for i in 0 if fixed_stun else 3: # a FIX brings its own light, no stars
			var theta := i*TAU/3.0 + anim_time*6.0
			SignalFX.spark(self, Vector2(69*cos(theta),-156+23*sin(theta)), 12, Color("ffe066"))

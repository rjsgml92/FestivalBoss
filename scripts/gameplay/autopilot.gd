class_name Autopilot
extends RefCounted
## Plays the demo on the title screen with the same inputs a visitor has.
const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"dodge", &"parry", &"attack"]
var game: Node
var escape := Vector2.ZERO
var planned := -1
var ticks := 0

func _init(arena: Node) -> void:
	game = arena

func release() -> void:
	for action in ACTIONS:
		Input.action_release(action)

func _hold(action: StringName, on: bool) -> void:
	if on and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not on and Input.is_action_pressed(action):
		Input.action_release(action)

func steer() -> void:
	ticks += 1
	var boss: BossController = game.boss
	var player: PlayerController = game.player
	var id := boss.current_pattern.pattern_id if boss.current_pattern else &""
	var warned := boss.state == BossController.State.TELEGRAPH
	var danger := warned or boss.state == BossController.State.ACTIVE
	var gap := player.position.distance_to(boss.position)
	var goal := boss.position + Vector2(0, 170 if boss.position.y < 700 else -170)
	var dodge := false
	var parry := false
	var flee := false
	if boss.exam != null:
		goal = boss.exam.refuge(player.position, boss.position)
	elif danger:
		match id:
			&"mic_shockwave":
				flee = true
				var out := boss.mic_radius() + 90.0
				goal = boss.position + boss.position.direction_to(player.position) * out
				if goal != goal.clamp(player.ARENA_MIN, player.ARENA_MAX):
					goal = boss.position + Vector2(0, out if boss.position.y < 600 else -out)
				dodge = warned and boss.state_timer < 0.35 and gap < boss.mic_radius()
			&"code_transmission":
				parry = boss.parry_contact_time() <= player.PARRY_WINDOW_DURATION and player.can_start_parry()
			&"glasses_beam":
				if not warned:
					var ray := boss.get_glasses_pos().direction_to(player.get_body_center())
					var ahead := Vector2.from_angle(boss.beam_current_angle).angle_to(ray) * signf(boss.beam_end_angle - boss.beam_start_angle)
					if ahead < 0.5 and ahead > -0.13:
						goal = player.position - SignalFX.sweep_direction(ray, boss.beam_start_angle, boss.beam_end_angle) * 390.0
						dodge = true
			&"red_shift", &"red_compile", &"combo_slash", &"afterimage_rend":
				# Stand and turn it back: the best part of the show.
				flee = true
				goal = player.position
				parry = boss.parry_contact_time() <= player.PARRY_WINDOW_DURATION and player.can_start_parry()
			_:
				flee = true
				if planned != boss.current_action_id or ticks % 6 == 0:
					planned = boss.current_action_id
					escape = _clear_floor(boss, player)
				goal = escape
				dodge = player.position.distance_to(goal) > 150.0 and boss.state_timer < 0.45
	if boss.state == BossController.State.FIX:
		goal = boss.fix_position
	var way := goal - player.position
	_hold(&"move_up", way.y < -9.0)
	_hold(&"move_down", way.y > 9.0)
	_hold(&"move_left", way.x < -9.0)
	_hold(&"move_right", way.x > 9.0)
	_hold(&"dodge", dodge)
	_hold(&"parry", parry)
	_hold(&"attack", gap < 264.0 and not dodge and not flee)

## The nearest spot outside everything marked on the floor.
func _clear_floor(boss: BossController, player: PlayerController) -> Vector2:
	var best := player.position
	var cost := INF
	for x in range(180, 1760, 70):
		for y in range(260, 960, 58):
			var p := Vector2(x, y)
			if p.distance_to(player.position) < cost and p.distance_to(boss.position) > 110.0 and not _marked(boss, p):
				cost = p.distance_to(player.position)
				best = p
	return best

func _marked(boss: BossController, p: Vector2) -> bool:
	for lane in boss.cross_lanes:
		if lane.grow(46).has_point(p):
			return true
	for zone in boss.error_zones:
		for rect: Rect2 in zone.rects:
			if rect.grow(24).has_point(p):
				return true
	for point: Vector2 in boss.drop_points:
		if p.distance_to(point) < 220.0:
			return true
	if boss.rush != null:
		if p.distance_to(boss.rush.finish) < boss.rush.radius + 30.0 or boss._point_to_segment_distance(p, boss.rush.start, boss.rush.finish) < boss.rush.WIDTH + 64.0:
			return true
	if boss.melee != null and _melee_marked(boss.melee, p, boss.state == BossController.State.TELEGRAPH, boss.get_state_progress()):
		return true
	for start: Vector2 in boss.compile_starts:
		if absf((p + Vector2(0, -60) - start).dot(boss.compile_dir.orthogonal())) < 58.0:
			return true
	return false

func _melee_marked(m: Phase2Melee, p: Vector2, warned: bool, progress: float) -> bool:
	match m.kind:
		&"shadow_step":
			# Nothing to run from until the "!".
			if warned or (m.stage == 0 and not m.marked()):
				return false
			return p.distance_to(m.finish) < m.radius + 30.0 and absf(m.facing.angle_to(p - m.finish)) < Phase2Melee.SHADOW_HALF_ARC + 0.15
		&"leap_slam":
			if warned and progress < m.lock:
				return false
			var off := p - m.finish
			return off.length() < m.radius + 30.0 or m.waves > 0 and minf(absf(off.x), absf(off.y)) < Phase2Melee.LEAP_WAVE_3_HALF_W + 24.0
	return false

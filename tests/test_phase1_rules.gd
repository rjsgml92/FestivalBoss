extends SceneTree

var failures: Array[String] = []
var checks := 0
var _ran: bool = false
var _arena: Node = null

func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	checks += 1
	if actual != expected:
		failures.append("FAIL [%s]: expected=%s, actual=%s" % [label, str(expected), str(actual)])

func _assert_true(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append("FAIL [%s]: condition was false" % label)

func _step_physics(arena: Node, frames: int, delta: float = 1.0 / 60.0) -> void:
	for _i in range(frames):
		arena._physics_process(delta)
		arena.player._physics_process(delta)
		arena.boss._physics_process(delta)

func _initialize() -> void:
	var packed := load("res://arena.tscn") as PackedScene
	_assert_true(packed != null, "load arena.tscn")
	if packed == null:
		_finish()
		return
	_arena = packed.instantiate()
	root.add_child(_arena)

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run_tests(_arena)
	return true

func _run_tests(arena: Node) -> void:
	var player: PlayerController = arena.player
	var boss: BossController = arena.boss
	var session: GameSession = arena.session
	_assert_eq(session.state, GameSession.State.READY, "hold the clock until start")
	arena.set_mode(2)
	arena.reset_round()

	# 1. Verify initial values & 1920x1080 maximized laptop-fit display config
	_assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1920, "viewport width 1920")
	_assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1080, "viewport height 1080")
	_assert_eq(ProjectSettings.get_setting("display/window/size/mode"), 2, "window starts maximized to fit laptop screen")
	_assert_eq(player.hp, 100, "initial player HP")
	_assert_eq(boss.hp, boss.MAX_HP, "initial boss HP")
	_assert_true(is_equal_approx(BossController.STUN_DURATION, 1.3), "boss stun duration 1.3s")
	_assert_eq(session.state, GameSession.State.PLAYING, "initial session PLAYING")
	_assert_eq(int(ceil(session.remaining_time)), 180, "initial timer 180s")

	# 2. Verify basic attack deals 20 damage, single-hit per action_id, and repeated attacks win
	player.global_position = boss.global_position + Vector2(0.0, 150.0)
	var first_action := player.trigger_test_attack(Vector2.UP)
	_assert_eq(boss.hp, boss.MAX_HP - 20, "basic attack deals 20 dmg")
	var dup_hit := boss.apply_damage(20, first_action)
	_assert_true(not dup_hit, "duplicate attack action_id ignored")
	_assert_eq(boss.hp, boss.MAX_HP - 20, "boss HP unchanged on duplicate action_id")
	for _k in range(boss.PHASE_THRESHOLD / player.ATTACK_DAMAGE - 1):
		player.trigger_test_attack(Vector2.UP)
	_assert_eq(boss.hp, boss.PHASE_THRESHOLD, "phase threshold at half health")
	_assert_eq(boss.state, BossController.State.TRANSITION, "enter the AI room")
	while boss.state == BossController.State.TRANSITION:
		_step_physics(arena, 1)
	_step_physics(arena, 1)
	player.global_position = boss.global_position + Vector2(0.0, 175.0)
	for _k in range(boss.PHASE_THRESHOLD / player.ATTACK_DAMAGE):
		player.trigger_test_attack(Vector2.UP)
	_assert_eq(boss.hp, boss.LAST_STAND_HP, "the last question holds the bar")
	boss.last_stand = boss.LAST_STAND.size()
	boss.last_stand_due = false
	boss.armored = false
	for _k in range(boss.LAST_STAND_HP / player.ATTACK_DAMAGE):
		player.trigger_test_attack(Vector2.UP)
	_assert_eq(boss.hp, 0, "boss defeated after basic attacks")
	_assert_eq(session.state, GameSession.State.VICTORY, "victory state reached")

	# 3. Verify reset restores everything cleanly
	arena.reset_round()
	_assert_eq(player.hp, 100, "reset player HP 100")
	_assert_eq(boss.hp, boss.MAX_HP, "reset boss HP")
	_assert_eq(session.state, GameSession.State.PLAYING, "reset session PLAYING")
	_assert_true(is_equal_approx(session.remaining_time, 180.0), "reset timer 180.0s")

	# 4. Verify the four main attacks cycle in order away from the mic trigger.
	var observed_order: Array[StringName] = []
	for _cycle in range(5):
		boss._begin_next_pattern()
		observed_order.append(boss.current_pattern.pattern_id)
	_assert_eq(observed_order, [&"glasses_beam", &"code_transmission", &"red_compile", &"error_zone", &"glasses_beam"], "4-pattern cycle order")

	# 5. Pattern 1: Expanded AI Glasses Beam (110 deg) deals 35 dmg ONCE across sweep
	arena.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 360.0)
	boss.force_pattern_for_test(&"glasses_beam")
	var beam_span := absf(boss.beam_end_angle - boss.beam_start_angle)
	_assert_true(beam_span >= deg_to_rad(109.0), "glasses beam span expanded to 110 deg")
	_step_physics(arena, 45) # telegraph ends (~0.62s) -> enters active
	_step_physics(arena, 40) # full 110 deg beam sweep crosses player
	_assert_eq(player.hp, 65, "glasses beam deals 35 dmg once (100 -> 65)")

	# 5b. Dash invulnerability blocks beam damage completely
	arena.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 360.0)
	boss.force_pattern_for_test(&"glasses_beam")
	boss._activate_current_pattern()
	boss.beam_current_angle = (player.get_body_center() - boss.get_glasses_pos()).angle()
	player.trigger_test_dash(Vector2.RIGHT)
	boss._check_beam_hit()
	_assert_eq(player.hp, 100, "dash invulnerability avoids beam damage")

	# 6. Pattern 2: Code Transmission fires 7 fan projectiles fast; unparried deals 30 once
	arena.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 420.0)
	boss.force_pattern_for_test(&"code_transmission")
	_step_physics(arena, 34) # telegraph finishes (0.55s) -> 7 fan projectiles spawned
	_assert_eq(boss.code_projectiles.size(), 7, "code transmission launches 7 fan projectiles")
	_step_physics(arena, 35) # center projectile hits player
	_assert_eq(player.hp, 70, "code transmission volley deals 30 dmg once (100 -> 70)")

	# 6b. Pattern 2: Stricter right-click parry reflects incoming fan code back and stuns boss for 1.3s!
	_assert_true(PlayerController.PARRY_WINDOW_DURATION <= 0.10, "strict parry window <= 0.10s")
	_assert_true(PlayerController.PARRY_RADIUS <= 45.0, "strict parry radius <= 45px")
	arena.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 420.0)
	boss.force_pattern_for_test(&"code_transmission")
	_step_physics(arena, 34) # telegraph finishes -> 7 projectiles launched
	var saw_reflected := false
	var saw_stunned := false
	for _f in range(90):
		for proj in boss.code_projectiles:
			if not bool(proj["reflected"]) and Vector2(proj["pos"]).distance_to(player.get_body_center()) <= player.get_parry_radius() + BossController.CODE_RADIUS + 8.0:
				player.trigger_test_parry()
				break
		_step_physics(arena, 1)
		if boss.has_reflected_code_projectile():
			saw_reflected = true
		if boss.state == BossController.State.STUNNED:
			saw_stunned = true
			break
	_assert_true(saw_reflected, "parry reflects fan code projectile")
	_assert_true(saw_stunned, "reflected fan code stuns boss")
	_assert_eq(player.hp, 100, "parry takes 0 player damage")

	# 7. Pattern 3: Error Zone spawns 3 5x5 squares (25 tiles); 1st under feet, 2nd & 3rd lead movement direction
	arena.reset_round()
	player.global_position = Vector2(960.0, 624.0)
	boss.force_pattern_for_test(&"error_zone")
	_assert_eq(boss.error_zones.size(), 1, "first error zone spawns immediately")
	_assert_eq((boss.error_zones[0]["rects"] as Array).size(), 25, "each error zone is symmetric 5x5 square (25 tiles)")
	var expected_center_1 := Vector2i(int(floor((960.0 - 48.0) / 96.0)), int(floor((624.0 - 48.0) / 96.0)))
	_assert_eq(boss.error_zones[0]["center_cell"], expected_center_1, "1st error zone centered directly under player feet")
	# Simulate player moving right when 2nd zone spawns -> 2nd zone leads ahead (+X)
	player.global_position = Vector2(960.0, 624.0)
	var pre_col_2 := int(floor((player.global_position.x - 48.0) / 96.0))
	for _s in range(26):
		player.velocity = Vector2(PlayerController.MOVE_SPEED, 0.0)
		boss._physics_process(1.0 / 60.0)
	_assert_eq(boss.error_zones_spawned_this_pattern, 2, "second error zone spawns")
	var zone2_center: Vector2i = boss.error_zones[boss.error_zones.size() - 1]["center_cell"]
	_assert_true(zone2_center.x > pre_col_2, "2nd error zone leads ahead of player movement direction")
	# Move player to open area and verify 3rd zone spawns with movement lead (downward), then test single-hit 25 dmg
	player.global_position = Vector2(432.0, 432.0)
	var pre_row_3 := int(floor((player.global_position.y - 48.0) / 96.0))
	for _s in range(26):
		player.velocity = Vector2(0.0, PlayerController.MOVE_SPEED)
		boss._physics_process(1.0 / 60.0)
	_assert_eq(boss.error_zones_spawned_this_pattern, 3, "total 3 error zones spawned per pattern")
	var zone3_center: Vector2i = boss.error_zones[boss.error_zones.size() - 1]["center_cell"]
	_assert_true(zone3_center.y > pre_row_3, "3rd error zone leads ahead of player movement direction")
	# Place player inside zone 3 center through its activation -> deals 25 dmg ONCE
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(48.0 + (float(zone3_center.x) + 0.5) * 96.0, 48.0 + (float(zone3_center.y) + 0.5) * 96.0)
	_step_physics(arena, 65)
	_assert_eq(player.hp, 75, "single 5x5 error zone deals 25 dmg once (100 -> 75)")

	# 7b. Reactive Pattern: Mic Shockwave (사자후) proximity weighting + single-hit 25 dmg + knockback
	arena.reset_round()
	var base_chance := boss.get_mic_shockwave_chance()
	player.global_position = boss.global_position + Vector2(0.0, 180.0) # within 3 tiles (288px)
	_step_physics(arena, 60) # stay close for ~1s
	var weighted_chance := boss.get_mic_shockwave_chance()
	_assert_true(weighted_chance > base_chance, "mic shockwave chance increases the longer player hugs boss")
	arena.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 160.0)
	var dist_before := player.global_position.distance_to(boss.global_position)
	boss.force_pattern_for_test(&"mic_shockwave")
	_step_physics(arena, 45) # telegraph (0.58s) -> active blast + knockback
	_step_physics(arena, 15) # knockback pushes player outward
	var dist_after := player.global_position.distance_to(boss.global_position)
	_assert_eq(player.hp, 75, "mic shockwave deals 25 dmg once (100 -> 75)")
	_assert_true(dist_after > dist_before + 100.0, "mic shockwave knocks player outward away from boss")

	# 8. Defeat on Player HP 0
	arena.reset_round()
	player.apply_damage(100, 9999)
	_assert_eq(player.hp, 0, "player HP clamped to 0")
	_assert_eq(session.state, GameSession.State.DEFEAT, "defeat state on 0 HP")

	# 9. Defeat on 180s timeout
	arena.reset_round()
	session.step(180.5)
	_assert_eq(session.state, GameSession.State.DEFEAT, "defeat state on 180s timeout")

	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("Phase 1 checks ", checks, ", failed 0")
		quit(0)
	else:
		for msg in failures:
			printerr(msg)
		quit(1)

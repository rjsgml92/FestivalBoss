extends SceneTree
## Regressions for the festival booth and for contact at the edge of each telegraph.
const DT := 1.0 / 60.0
var game: Node
var player: PlayerController
var boss: BossController
var failures := 0
var checks := 0
var zero_events := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	preload("res://tests/plain_rules.gd").on(game)
	player = game.player
	boss = game.boss
	game.reset_round()
	for i in 2:
		boss.force_pattern_for_test(&"glasses_beam")
		var a := boss.beam_start_angle
		var b := boss.beam_end_angle
		var v := Vector2.from_angle(a)
		var actual := (Vector2.from_angle(lerpf(a, b, 0.01)) - v).normalized()
		check(SignalFX.sweep_direction(v, a, b).dot(actual) > 0.999, "arrow follows sweep " + str(i))
	check(not swing(300, 76, 111), "no phantom hit beyond slash tip")
	check(swing(120, 90, 112), "nearby boss intersects the slash side")
	check(not swing(304, 0, 113), "just outside attack range")
	check(swing(302, 0, 114), "just inside attack range")
	floor_tests()
	boundary_tests()
	volley_tests()
	menu_tests()
	game.queue_free()
	await process_frame
	print("Review checks ", checks, ", failed ", failures)
	quit(int(failures > 0))

func swing(distance: int, angle: float, id: int) -> bool:
	var start := boss.get_body_center() + Vector2.DOWN * distance
	return boss.check_player_melee_hit(id, start, Vector2.UP.rotated(deg_to_rad(angle)),
			player.ATTACK_RANGE, player.ATTACK_HALF_ANGLE_RAD, player.ATTACK_DAMAGE)

func floor_tests() -> void:
	game.reset_round()
	boss.force_pattern_for_test(&"mic_shockwave")
	boss._activate_current_pattern()
	player.position = boss.get_body_center() + Vector2.DOWN * (boss.MIC_AOE_RADIUS + 1)
	boss._check_mic_shockwave_hit()
	check(player.hp == 100, "foot outside mic circle")
	player.position.y -= 2
	boss._check_mic_shockwave_hit()
	check(player.hp == 75, "foot inside mic circle")
	for pattern in [&"matrix_cross", &"data_drop", &"error_zone"]:
		game.reset_round()
		boss.apply_damage(boss.PHASE_THRESHOLD, 550)
		boss.force_pattern_for_test(pattern)
		if pattern == &"error_zone":
			player.position = boss.error_zones[0].rects[0].position + Vector2(-1, 30)
			boss._check_single_error_zone_hit(boss.error_zones[0])
			check(player.hp == 100, "one pixel outside error")
			player.position.x += 2
			boss._check_single_error_zone_hit(boss.error_zones[0])
		else:
			var center := player.position
			var dir := Vector2.ONE if pattern == &"matrix_cross" else Vector2.RIGHT
			player.position = center + dir * (boss.current_pattern.radius + 1)
			boss._check_lab_hit()
			check(player.hp == 100, "one pixel outside " + str(pattern))
			player.position -= dir * 2
			boss._check_lab_hit()
		check(game.hits == 1, "inside " + str(pattern))

func boundary_tests() -> void:
	game.reset_round()
	boss.force_pattern_for_test(&"glasses_beam")
	var edge := Vector2.from_angle(boss.beam_start_angle - deg_to_rad(3.5)) * 700
	player.position = boss.get_glasses_pos() + edge + Vector2(0,24)
	while boss.state == BossController.State.TELEGRAPH:
		boss._physics_process(DT)
	check(player.hp == 65, "first visible beam angle is active")
	while boss.state == BossController.State.ACTIVE:
		boss._physics_process(DT)
	check(is_equal_approx(boss.beam_current_angle, boss.beam_end_angle), "last visible angle reaches endpoint")
	game.reset_round()
	boss.apply_damage(boss.PHASE_THRESHOLD, 811)
	boss.force_pattern_for_test(&"matrix_cross")
	var safe := player.position + Vector2.ONE * (boss.current_pattern.radius + 8)
	player.position = safe
	while boss.state == BossController.State.TELEGRAPH or boss.state_timer > DT:
		boss._physics_process(DT)
	player.position.x -= 11
	boss._physics_process(DT)
	check(boss.state == BossController.State.RECOVER and player.hp == 100, "no final invisible hit")
	game.reset_round()
	player.position = boss.position + Vector2(0,315)
	player.trigger_test_dash(Vector2.UP)
	for i in 9:
		player._physics_process(DT)
	check(player.is_invulnerable() and not player.apply_damage(20, 521), "protected to end of movement")
	check(player.position.y < boss.position.y and player.afterimages.back().pos == player.position, "center dash exits forward")
	player._physics_process(DT)
	check(not player.is_invulnerable(), "vulnerable immediately after dash")
	game.reset_round()
	boss.force_pattern_for_test(&"red_compile")
	boss._activate_current_pattern()
	for i in 20:
		boss._physics_process(DT)
	check(boss.compile_clear_distance() == 0, "lane stays armed before final pulse")
	for i in 50:
		boss._physics_process(DT)
	var last_center: Vector2 = boss.red_packets.back().pos
	var start := boss.compile_starts.back() as Vector2
	var remaining := last_center.distance_to(start) - boss.compile_clear_distance()
	check(is_equal_approx(remaining, boss.current_pattern.radius + player.get_hurtbox_radius()), "lane clears behind actual last hitbox")

func volley_tests() -> void:
	for y in [244, 247, 248, 250, 500]:
		game.reset_round()
		player.position = Vector2(960, y)
		check(boss.covers_player() == (y < 344), "behind-boss overlay " + str(y))
		boss.force_pattern_for_test(&"code_transmission")
		boss._activate_current_pattern()
		for tick in 24:
			if game.hits == 1:
				player.trigger_test_parry()
			boss._physics_process(DT)
		check(player.hp == 70 and game.hits == 1 and game.parries == 0, "no reward after hit " + str(y))
	game.reset_round()
	player.position = Vector2(960, 248)
	boss.force_pattern_for_test(&"code_transmission")
	boss._activate_current_pattern()
	player.trigger_test_dash(Vector2.RIGHT)
	check(not player.can_start_parry(), "no parry prompt during dash")
	boss._physics_process(DT)
	check(game.hits == 0 and not player.was_hit_by(boss.current_action_id), "dodge is not a hit")
	for i in 10:
		player._physics_process(DT)
	check(player.can_start_parry(), "parry available after dash")
	for action: StringName in [&"", &"move_left", &"move_right", &"move_up", &"move_down"]:
		test_prompt(action)

func test_prompt(action: StringName) -> void:
	var misses := 0
	var prompts := 0
	if action != &"":
		Input.action_press(action)
	for d in range(178, 700):
		game.reset_round()
		player.position = boss.get_glasses_pos() + Vector2(0, d + 24)
		boss.force_pattern_for_test(&"code_transmission")
		var attempted := false
		for tick in 110:
			if not attempted and boss.parry_contact_time() <= player.PARRY_WINDOW_DURATION:
				player.trigger_test_parry()
				attempted = true
				prompts += 1
			else:
				player._physics_process(DT)
			boss._physics_process(DT)
			if game.hits or game.parries:
				break
		if attempted and (game.hits or game.parries != 1):
			misses += 1
	if action != &"":
		Input.action_release(action)
	var label := "stationary" if action == &"" else String(action)
	print(label, " 522 positions, prompts=", prompts, " failed=", misses)
	# Sideways movement can clear the fan altogether, making a prompt unnecessary.
	check(misses == 0 and (prompts == 522 if action == &"" else prompts > 400), "first parry prompt " + label)

func menu_tests() -> void:
	game.reset_round()
	boss.force_pattern_for_test(&"error_zone")
	game._on_focus_lost()
	game._physics_process(1.0)
	check(game.paused and game.session.remaining_time == 180.0, "focus loss freezes timer")
	game.reset_round(true)
	check(not game.paused and not boss.active_enabled and not player.controls_enabled, "safe title after pause")
	check(boss.error_zones.is_empty() and not game.start_requested, "no previous hazards or clicks")
	game.reset_round()
	check(boss.is_physics_processing() and player.is_physics_processing(), "new round re-enables movement")
	game.session.time_changed.connect(func(t: float, _limit: float):
		if t == 0.0:
			zero_events += 1)
	for i in 60:
		game.session.step(DT)
	check(game.hud.seconds == 179, "clock changes on tick 60")
	game.session.step(179.0)
	check(zero_events == 1 and game.session.state == GameSession.State.DEFEAT, "one timeout")

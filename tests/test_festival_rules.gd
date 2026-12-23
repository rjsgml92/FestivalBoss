extends SceneTree
## Festival rules (docs/boss-plan-round3.md 2): hit grace, clock, freezes, booth modes, first
## looks, the slow parry lesson, endings, flash budget, audio buses and the play log.

const DT := 1.0 / 60.0
const LOG := "user://test-plays.csv"
var checks := 0
var failures := 0
var game: Node
var boss: BossController
var player: PlayerController
var ran := false

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)

func step(frames: int) -> void:
	for i in frames:
		game._physics_process(DT)
		boss._physics_process(DT)
		player._physics_process(DT)

func _initialize() -> void:
	game = (load("res://arena.tscn") as PackedScene).instantiate()
	root.add_child(game)

func _process(_delta: float) -> bool:
	if ran:
		return true
	ran = true
	boss = game.boss
	player = game.player
	check(game.mode == game.FESTIVAL, "festival mode is the default")
	check(game.log_path == "", "automated runs write no play log")
	grace()
	clock_and_freeze()
	modes()
	first_looks()
	lesson()
	endings()
	dodge_and_blink()
	resume()
	developer()
	wild()
	heavy_parry()
	last_blow()
	opening()
	flashes()
	buses()
	play_log()
	demo() # last: this whole test is one frame, so its key presses would linger
	print("Festival rule checks %d, failed %d" % [checks, failures])
	quit(int(failures > 0))
	return true

func grace() -> void:
	preload("res://tests/plain_rules.gd").on(game)
	game.reset_round()
	boss.set_active_enabled(false)
	game._on_boss_damage_player_requested(30, 501, &"glasses_beam")
	game._on_boss_damage_player_requested(30, 502, &"glasses_beam")
	check(player.hp == 70 and game.hits == 1 and game.pattern_hits[&"glasses_beam"] == 1, "a second attack right after a hit does nothing")
	step(game.FREEZE_HURT + 46)
	check(player.is_invulnerable(), "still safe at 0.77 s")
	step(4)
	check(not player.is_invulnerable(), "vulnerable again after 0.8 s")
	# Standing still in the night lab's error zones costs one hit; the AI room keeps them apart.
	game.reset_round()
	player.position = Vector2(960, 700)
	boss.force_pattern_for_test(&"error_zone")
	step(170)
	check(player.hp == 75 and game.hits == 1, "three zones, one hit in phase 1")

func clock_and_freeze() -> void:
	game.reset_round()
	player.position = boss.position + Vector2(0, 150)
	step(1)
	var expected := [0, 0, game.FREEZE_THIRD]
	for i in 3:
		player.trigger_test_attack(Vector2.UP)
		check(game.freeze_ticks == expected[i], "freeze on hit %d" % (i + 1))
		check(boss.flinch_ticks > 0, "the teacher's body reacts to hit %d" % (i + 1))
	var left: float = game.session.remaining_time
	var timer := boss.state_timer
	step(game.FREEZE_THIRD)
	check(game.session.remaining_time == left and boss.state_timer == timer, "clock and teacher stop together")
	step(1)
	check(game.session.remaining_time < left and boss.state_timer < timer, "and start again together")
	# A dash pressed during a freeze is kept, not lost.
	player.hold(3)
	player.held_presses[&"dodge"] = true
	step(3)
	check(player.state != PlayerController.State.DASH, "no dash inside the freeze")
	step(1)
	check(player.state == PlayerController.State.DASH and player.held_presses.is_empty(), "the held dash starts right after it")
	game.reset_round()
	boss.apply_damage(boss.PHASE_THRESHOLD, 5)
	left = game.session.remaining_time
	var ticks := 0
	while boss.state == BossController.State.TRANSITION:
		step(1)
		ticks += 1
	check(game.session.remaining_time == left, "the clock waits out the domain expansion")
	check(absi(ticks - ceili(boss.TRANSITION_TIME * 60.0) - game.FREEZE_DOMAIN) <= 1, "the domain peak holds nine ticks")
	step(30)
	check(boss.state == BossController.State.IDLE, "0.6 s to breathe before the first AI attack")
	step(10)
	check(boss.state == BossController.State.TELEGRAPH, "then the attack is announced")

func modes() -> void:
	var taken := [15, 23, 30]
	var dealt := [31, 26, 40]
	for i in 3:
		game.set_mode(i)
		game.reset_round()
		game._on_boss_damage_player_requested(30, 77, &"matrix_cross")
		check(player.hp == 100 - taken[i], "damage taken in mode %d" % i)
		boss.apply_damage(20, 78)
		check(boss.hp == boss.MAX_HP - dealt[i], "damage dealt in mode %d" % i)
	var f2 := InputEventKey.new()
	f2.physical_keycode = KEY_F2
	f2.pressed = true
	game._unhandled_input(f2)
	check(game.mode == 2, "no mode change inside a round")
	game._set_paused(true)
	game._unhandled_input(f2)
	check(game.mode == 2, "nor while it is paused")
	game.reset_round(true)
	game._unhandled_input(f2)
	check(game.dev_mode and game.mode == game.FESTIVAL, "F2 on the title: after the wild mode comes developer mode")
	game.cycle_mode()
	check(not game.dev_mode and game.mode == 0 and is_equal_approx(boss.damage_scale, 1.0 / 0.65), "F2 on the title changes the mode")

func first_looks() -> void:
	game.set_mode(1)
	game.reset_round()
	player.position = Vector2(300, 900)
	var base: float = boss.patterns[0].telegraph_duration
	boss._begin_next_pattern()
	check(is_equal_approx(boss.state_duration, base * 1.4), "the first beam warning is 1.4 times longer")
	for i in 4:
		boss._begin_next_pattern()
	check(boss.current_pattern.pattern_id == &"glasses_beam" and is_equal_approx(boss.state_duration, base), "the second one is not")
	preload("res://tests/plain_rules.gd").on(game)
	game.reset_round()
	player.position = Vector2(300, 900)
	boss._begin_next_pattern()
	check(is_equal_approx(boss.state_duration, base), "without help the warnings are never stretched")

func volley(parry: bool) -> float:
	player.rise_grace = 0.0
	player.reset_for_round(boss.position + Vector2(0, 420))
	boss.force_pattern_for_test(&"code_transmission")
	boss._activate_current_pattern()
	var speed: float = boss.code_projectiles[0].vel.length()
	var predicted := -1
	for i in 90:
		var eta := boss.parry_contact_time()
		if predicted < 0 and eta < INF:
			predicted = i + roundi(eta / DT)
		if parry and eta <= player.PARRY_WINDOW_DURATION and player.can_start_parry():
			player.trigger_test_parry()
		step(1)
		if boss.volley_parried:
			check(absi(i + 1 - predicted) <= 7, "the ring meets the packet at %d px/s" % speed)
			break
	step(90)
	return speed

func lesson() -> void:
	game.set_mode(1)
	game.reset_round()
	check(volley(false) == 805.0 and volley(false) == 805.0, "two slow volleys")
	check(is_equal_approx(volley(false), 1150.0), "then full speed")
	game.reset_round()
	var before := boss.hp
	check(volley(true) == 805.0 and game.parries == 1, "a slow volley can be returned")
	check(boss.hp <= before - boss.REFLECT_DAMAGE_NIGHT, "a night lab return deals 120")
	check(is_equal_approx(volley(true), 1150.0), "one success ends the lesson")
	preload("res://tests/plain_rules.gd").on(game)
	game.reset_round()
	check(is_equal_approx(volley(false), 1150.0), "no lesson without help")
	# A return that breaks the first bar goes to the transition, not to a stun.
	game.reset_round()
	boss.apply_damage(boss.PHASE_THRESHOLD - 50, 9)
	volley(true)
	check(boss.phase == 2 and boss.hp == boss.PHASE_THRESHOLD and boss.state == BossController.State.TRANSITION, "a return can break the first bar")

func endings() -> void:
	game.reset_round()
	game._on_boss_damage_player_requested(1000, 5, &"glasses_beam")
	check(game.session.state == GameSession.State.DEFEAT and game.ending_left > 0.0, "the fall comes before the results")
	step(40)
	check(player.down_phase() == 3 and not game.ending_stamped(), "the student lies flat, then the stamp")
	step(10)
	check(game.ending_stamped(), "stamped at 0.8 s")
	step(80)
	check(game.ending_left == 0.0 and game.hud.cut_percent() == 0, "results after two seconds")
	game.reset_round()
	check(player.state == PlayerController.State.MOVE and player.down_phase() == -1, "standing again on retry")
	boss.apply_damage(2560, 6)
	check(game.hud.cut_percent() == 40, "progress matches the bar on screen, not the hidden total")
	boss.apply_damage(boss.PHASE_THRESHOLD, 7)
	while boss.state == BossController.State.TRANSITION:
		step(1)
	boss.apply_damage(boss.PHASE_THRESHOLD, 8)
	check(game.session.state == GameSession.State.VICTORY and game.hud.cut_percent() == 100, "victory")
	var from := player.position
	step(60)
	check(is_equal_approx(game.ending_age, Finale.ASK) and boss.defeat_age == 0.0 and player.position == from, "time waits for the last cut")
	game.advance_ending()
	step(12)
	check(boss.position.distance_to(player.position) > 100.0 and player.position != from, "the press cuts through")
	game.advance_ending()
	check(not game.ending_stamped(), "the cut itself cannot be skipped")
	while game.ending_age < Finale.HOME:
		step(1)
	check(game.stage._ai_reveal() == 0.0, "the night lab is back")
	game.advance_ending()
	step(30)
	check(game.ending_stamped() and game.ending_left > 0.0 and boss.cinematic_pose == 0, "skipping on still lands the stamp")
	game.advance_ending()
	check(game.ending_left == 0.0, "then the results")
	game.reset_round()
	check(player.cinematic_pose == -1 and boss.cinematic_pose == -1, "poses reset")
	boss.apply_damage(9999, 21)
	while boss.state == BossController.State.TRANSITION:
		step(1)
	boss.apply_damage(9999, 22)
	var ticks := 0
	while game.ending_left > 0.0 and ticks < 1500:
		step(1)
		ticks += 1
	check(ticks > 700 and ticks < 820, "nobody pressing: the ending still finishes")

func resume() -> void:
	game.reset_round()
	game.session.remaining_time = 70.0
	boss.apply_damage(9999, 41)
	while boss.state == BossController.State.TRANSITION:
		step(1)
	player.stand_up()
	player.state = PlayerController.State.MOVE
	for n in [1, 2, 3, 4]:
		player.rise_grace = 0.0
		game._on_boss_damage_player_requested(1000, 500 + n, &"glasses_beam")
		game.ending_left = 0.0
		check(game.can_resume(), "fell in the AI room")
		game.start_requested = true
		step(1)
		check(game.session.is_playing() and boss.phase == 2 and boss.hp == boss.PHASE_THRESHOLD and player.hp == 100 and game.continues == n, "retry starts in the AI room")
		check(game.session.remaining_time > 119.9 and game.intro_left == 0.0 and game.stage._ai_reveal() == 1.0, "with time to win and no cutscene")
		while boss.state == BossController.State.IDLE:
			step(1)
		check(boss.current_pattern.pattern_id == &"matrix_cross", "the fight goes on")
		player.rise_grace = 0.0
		var full := 100 * float(game.rules.taken)
		game._on_boss_damage_player_requested(50, 600 + n, &"glasses_beam")
		check(100 - player.hp == roundi(full * 0.5 * (1.0 - minf(0.3, 0.1 * n))), "each retry hits a little softer, up to 30%")
	boss.apply_damage(9999, 42)
	check(game.log_row()[2] == "승리(이어하기)" and game.grade() in ["B", "C"], "kept out of the ranking")
	game.reset_round(true)
	game.start_requested = true
	step(1)
	check(game.continues == 0 and boss.phase == 1, "the next visitor starts from the beginning")

func dev_key(code: Key, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.ctrl_pressed = ctrl
	game._unhandled_input(event)

func developer() -> void:
	game.reset_round()
	dev_key(KEY_1)
	check(boss.hp == boss.MAX_HP and not game.dev_mode, "off by default: the keys do nothing")
	dev_key(KEY_F9)
	check(not game.dev_mode, "F9 alone does nothing")
	dev_key(KEY_F9, true)
	dev_key(KEY_1)
	check(boss.state == BossController.State.TRANSITION, "1: the domain expansion")
	step(20)
	dev_key(KEY_1)
	step(20) # the wave still freezes everyone for a moment
	check(boss.state != BossController.State.TRANSITION and boss.phase == 2 and player.state != PlayerController.State.DOWN and player.controls_enabled, "1 again: straight to the AI room")
	player.rise_grace = 0.0
	dev_key(KEY_2)
	game._on_boss_damage_player_requested(1000, 800, &"glasses_beam")
	check(player.hp == 100, "2: no damage")
	dev_key(KEY_1)
	check(game.session.state == GameSession.State.VICTORY and game.dev_used, "then the kill, unrecorded")
	dev_key(KEY_2)
	game.reset_round()
	dev_key(KEY_3)
	check(game.session.state == GameSession.State.VICTORY and boss.phase == 2, "3: the ending from phase 1")
	dev_key(KEY_F9, true)
	game.reset_round()
	check(not game.dev_mode and not game.dev_safe and not game.dev_used, "off again")
	var kept: int = game.mode
	game.reset_round(true)
	game.set_mode(game.FESTIVAL)
	dev_key(KEY_F2)
	check(game.wild() and not game.dev_mode, "after the festival: wild mode")
	dev_key(KEY_F2)
	check(game.dev_mode and game.mode == game.FESTIVAL, "then developer mode, on festival rules")
	game.hall_wanted = true
	game.start_requested = true
	step(2)
	check(game.hall.on, "it starts on the way to the lab")
	dev_key(KEY_1)
	check(not game.hall.on and game.intro_left > 1.0, "1: the entrance")
	dev_key(KEY_1)
	check(game.intro_left <= game.INTRO_SKIP_TO and game.dev_used, "1: the fight, unrecorded")
	step(40)
	check(game.intro_left == 0.0 and boss.visible and boss.forming == 1.0 and boss.active_enabled and boss.hp == boss.MAX_HP, "with a whole teacher")
	game.hall_wanted = false
	game.reset_round(true)
	dev_key(KEY_F2)
	check(game.mode == 0 and not game.dev_mode, "then practice")
	dev_key(KEY_F2)
	check(game.mode == game.FESTIVAL and not game.dev_mode, "then the festival")
	game.set_mode(kept)

func dodge_and_blink() -> void:
	game.reset_round()
	player.trigger_test_dash(Vector2.RIGHT)
	game._on_boss_damage_player_requested(20, 700, &"glasses_beam")
	step(30)
	check(game.dodges == 1 and player.hp == 100, "a hit dashed through counts as a dodge")
	player.dash_cooldown_timer = 0.0
	player.trigger_test_dash(Vector2.LEFT)
	game._on_boss_damage_player_requested(20, 701, &"glasses_beam")
	step(14)
	game._on_boss_damage_player_requested(20, 701, &"glasses_beam")
	step(20)
	check(game.dodges == 1 and player.hp < 100, "but not when the same attack still lands")
	game.reset_round()
	player.position = Vector2(960, 700)
	var home := boss.position
	boss.pattern_index = 0
	boss._blink()
	check(boss.position != home and boss.position in boss.BLINK_SPOTS, "the teacher steps to another spot")
	boss.pattern_index = 1
	home = boss.position
	boss._blink()
	check(boss.position == home, "only before a new round of attacks")
	boss.pattern_index = 0
	boss.phase = 2
	boss._blink()
	check(boss.position == home, "never in the AI room")

func last_blow() -> void:
	game.reset_round()
	boss.apply_damage(9999, 31)
	while boss.state == BossController.State.TRANSITION:
		step(1)
	var id := 100
	while boss.hp > boss.dealt(100):
		boss.apply_damage(100, id)
		id += 1
	step(12)
	check(boss.phase == 2 and game.session.is_playing(), "the bar goes all the way down")
	boss.apply_damage(100, id)
	check(boss.hp == 0 and game.session.state == GameSession.State.VICTORY, "the empty bar ends the fight")
	step(10)
	check(game.ending_age <= Finale.ASK, "time stops for the last cut")
	check(game.grade() in ["S", "A", "B", "C"], "graded")

func wild() -> void:
	game.set_mode(2)
	game.reset_round()
	check(game.wild() and boss.melee_only and player.has_adrenaline, "wild mode: blades only, full adrenaline")
	player.position = boss.position + Vector2(0, 150)
	for i in 9:
		player.trigger_test_attack(Vector2.UP)
	check(game.rage.bolts.is_empty() and game.rage.pillars.is_empty() and game.rage.bits.is_empty(), "plain swings stay plain")
	boss.apply_damage(9999, 61)
	while boss.state == BossController.State.TRANSITION:
		step(1)
	# Every attack's extra effects, twice, without growing past their limits.
	for i in 2:
		for id in [&"matrix_cross", &"red_shift", &"data_drop", &"glasses_beam", &"error_zone", &"red_compile", &"mic_shockwave", &"code_transmission"]:
			boss.force_pattern_for_test(id)
			for k in 130:
				player.hp = 100
				step(1)
	check(game.rage.bits.size() <= 150 and game.rage.bolts.size() <= 26 and game.rage.pillars.size() <= 30, "effects stay bounded")
	player.stand_up()
	player.rise_grace = 0.0
	player.state = PlayerController.State.MOVE
	player.hp = 100
	game._on_boss_damage_player_requested(10, 7001, &"matrix_cross")
	check(player.hp == 90, "full damage")
	last_stand()
	game.set_mode(game.FESTIVAL)
	game.reset_round()
	player.position = boss.position + Vector2(0, 150)
	player.trigger_test_attack(Vector2.UP)
	check(game.rage.bolts.is_empty() and boss.rest_ease == 1.0 and boss.night_ease == 1.0, "other modes keep none of it")

## The wild mode's last stand: called near the end of the bar, over by itself, then one cut.
func last_stand() -> void:
	game.reset_round()
	boss.resume_ai_room()
	player.hp = 30
	step(5)
	boss.apply_damage(6000, 62)
	check(boss.hp == boss.LAST_STAND_HP, "the bar stops for the last stand")
	step(2)
	check(boss.last_stand == boss.CALLED and game.in_call() and player.hp == 30 + game.LAST_STAND_HEAL, "called, with a breath")
	var clock: float = game.session.remaining_time
	while boss.last_stand == boss.CALLED: step(1)
	check(is_equal_approx(clock, game.session.remaining_time), "the clock stands still")
	check(boss.exam != null and player.controls_enabled, "the storm breaks and the student can move")
	# Standing still is hit; whoever is hit too often falls and may try this part again.
	var was := player.hp
	while boss.exam != null and boss.exam.beat < 1.5: step(1)
	check(player.hp < was, "it hits")
	player.hp = 1
	while game.session.is_playing(): step(1)
	check(game.can_resume(), "retry")
	game.start_requested = true
	step(3)
	check(boss.last_stand == boss.CALLED and boss.hp == boss.LAST_STAND_HP, "the retry starts at the last stand")
	while boss.last_stand == boss.CALLED: step(1)
	var pilot := Autopilot.new(game)
	var ticks := 0
	while boss.exam != null and game.session.is_playing() and ticks < 1200:
		Input.action_release(&"attack")
		pilot.steer()
		Input.action_release(&"attack")
		step(1)
		ticks += 1
	pilot.release()
	check(ticks > 400 and ticks < 900, "it ends by itself: %d ticks" % ticks)
	check(player.hp >= 60, "and can be dodged: %d" % player.hp)
	check(boss.last_stand == boss.SPENT and boss.state == BossController.State.STUNNED and boss.hp == 1, "worn out, waiting for the last cut")
	# No frames pass in a test, so the last press would count again every tick.
	player.set_controls_enabled(false)
	step(120)
	check(boss.state == BossController.State.STUNNED, "it waits")
	boss.apply_damage(48, 63)
	check(game.session.state == GameSession.State.VICTORY, "one cut ends it")
	# Festival rules never come here.
	game.set_mode(game.FESTIVAL)
	game.reset_round()
	boss.resume_ai_room()
	step(2)
	boss.apply_damage(4000, 64)
	step(2)
	boss.apply_damage(900, 65)
	check(boss.last_stand == -1 and not boss.last_stand_due, "not in the festival")

## Every parryable attack, both rooms: pressed when the ring turns white, a little early, or not at all.
func heavy_parry() -> void:
	for room in [1, 2]:
		for id in [&"mic_shockwave", &"red_compile"] if room == 1 else [&"red_shift", &"mic_shockwave", &"red_compile"]:
			for early in [0.0, 0.05, -1.0]:
				game.reset_round()
				if room == 2:
					boss.resume_ai_room()
				player.rise_grace = 0.0
				player.position = boss.position + Vector2(0, 230)
				var before := boss.hp
				boss.force_pattern_for_test(id)
				check(boss.parryable(), "%s carries the gold sign" % id)
				var pressed := false
				var ticks := 0
				while boss.hp == before and player.hp == 100 and ticks < 200:
					if early >= 0.0 and not pressed and boss.parry_contact_time() <= player.PARRY_WINDOW_DURATION + early:
						pressed = true
						player.trigger_test_parry()
					step(1)
					ticks += 1
				if early >= 0.0:
					check(player.hp == 100 and boss.hp == before - boss.dealt(boss.HEAVY_PARRY_DAMAGE) and game.parries == 1, "%s turned back in room %d, early %.2f" % [id, room, early])
					check(boss.state == (BossController.State.FIX if id == &"red_compile" else BossController.State.STUNNED), "and it opens the teacher up")
					step(60)
					check(player.hp == 100 or boss.current_pattern.pattern_id != id, "nothing left of it lands")
				else:
					check(player.hp < 100 and boss.hp == before, "%s still hurts without a press" % id)
	for id in [&"glasses_beam", &"matrix_cross", &"data_drop", &"error_zone"]:
		boss.force_pattern_for_test(id)
		check(not boss.parryable() and boss.parry_contact_time() == INF, "%s cannot be parried" % id)

func demo() -> void:
	game.reset_round(true)
	game.start_demo()
	check(game.demo != null and game.intro_left > 0.0, "the demo opens with the teacher")
	var ticks := 0
	var saw_ai := false
	while game.demo != null and ticks < 9000:
		step(1)
		ticks += 1
		saw_ai = saw_ai or boss.phase == 2
	check(saw_ai and ticks > 2400 and ticks < 9000, "it fights into the AI room and ends by itself, %d ticks" % ticks)
	check(game.session.state == GameSession.State.READY and not Input.is_action_pressed("attack"), "back on the title, keys released")
	game.start_demo()
	step(60)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	game._input(key)
	check(game.demo == null and game.session.state == GameSession.State.READY, "any key returns to the title")

func opening() -> void:
	game.reset_round(true)
	game.start_requested = true
	step(2)
	check(game.intro_left > 0.0 and game.session.remaining_time == 180.0, "the teacher's entrance comes first")
	game.session.finish_defeat()
	game.ending_left = 0.0
	game.start_requested = true
	step(1)
	check(game.intro_left == 0.0, "a retry goes straight to the fight")

func flashes() -> void:
	var fx: Node = game.stage.fx
	game.stage.time = 100.0
	fx.flash_log.clear()
	var shown := 0
	for i in 20:
		game.stage.time += 0.1
		shown += int(fx.screen_flash(0.2))
	check(shown == 4, "at most two ordinary flashes a second (%d in 2 s)" % shown)
	game.stage.cut_frames = 0
	check(fx.screen_flash(0.4, 2) and game.stage.cut_frames == 2, "a big moment still gets its white frames")
	game.stage.time += 5.0
	game.hud.menu.calm = true
	game.refresh_comfort()
	game.stage.cut_frames = 0
	fx.flash = 0.0
	fx.screen_flash(0.5, 2)
	check(game.stage.cut_frames == 0 and is_equal_approx(fx.flash, 0.15), "reduced flashing: no white frames, 0.3 strength")
	game.stage.shake = 0.0
	fx.kick(1.0)
	check(is_equal_approx(game.stage.shake, 0.5) and player.steady_grace, "and half the shake, no blinking")
	game.hud.menu.calm = false
	game.refresh_comfort()

func buses() -> void:
	var music := AudioServer.get_bus_index(&"Music")
	var sfx := AudioServer.get_bus_index(&"SFX")
	check(music > 0 and sfx > 0, "music and effects buses exist")
	check(AudioServer.get_bus_effect_count(0) == 1 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "limiter on the master")
	check(is_equal_approx((AudioServer.get_bus_effect(0, 0) as AudioEffectHardLimiter).ceiling_db, -1.0), "ceiling at -1 dB")
	for track in [game.night_music, game.phase_music, game.final_music]:
		check(track.bus == &"Music", "songs on the music bus")
	check(game.cue_players[&"parry"].bus == &"SFX", "cues on the effects bus")

func play_log() -> void:
	if FileAccess.file_exists(LOG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))
	game.log_path = LOG
	game.set_mode(1)
	for i in 2:
		game.reset_round()
		game._on_boss_damage_player_requested(25, 5, &"mic_shockwave")
		player.rise_grace = 0.0
		game._on_boss_damage_player_requested(1000, 6, &"glasses_beam")
	game.log_path = ""
	var file := FileAccess.open(LOG, FileAccess.READ)
	var head := file.get_csv_line()
	var row := file.get_csv_line()
	var second := file.get_csv_line()
	check(head.size() == 22 and row.size() == 22 and second.size() == 22, "one header, one line per round")
	check(row[1] == "축제" and row[2] == "패배" and row[9] == "2" and row[10] == "안경 빔", "mode, result, hits and cause of the last hit")
	check(row[head.find("피격: 마이크 음파")] == "1" and row[head.find("피격: 안경 빔")] == "1", "hits per pattern")
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))

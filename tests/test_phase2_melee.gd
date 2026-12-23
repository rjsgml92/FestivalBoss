extends SceneTree

const DT := 1.0 / 60.0
var game: Node
var boss: BossController
var player: PlayerController
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func verify(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL ", label)

func step(ticks: int) -> void:
	for _i in ticks:
		game._physics_process(DT)
		player._physics_process(DT)
		boss._physics_process(DT)

func enter_p2() -> void:
	game.reset_round()
	boss.apply_damage(boss.PHASE_THRESHOLD, 100)
	boss.state_timer = 0.0
	player.set_controls_enabled(true)

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	boss = game.boss
	player = game.player
	game.set_mode(3)

	# 1. Verify Phase 2 melee rotation order (all 5 melee patterns)
	enter_p2()
	var order: Array[StringName] = []
	for _k in 6:
		boss._begin_next_pattern()
		order.append(boss.current_pattern.pattern_id)
	verify(order == [&"red_shift", &"combo_slash", &"shadow_step", &"afterimage_rend", &"leap_slam", &"red_shift"], "phase 2 melee rotation order")

	# 2. Pattern #5: combo_slash — golden parryable + readable beat gaps
	enter_p2()
	boss.global_position = Vector2(960, 420)
	player.global_position = Vector2(960, 620)
	boss.force_pattern_for_test(&"combo_slash")
	var hp_before_parry := boss.hp
	boss._activate_current_pattern()
	player.trigger_test_parry()
	step(2)
	verify(player.hp == 100, "golden combo parry prevents player damage")
	verify(boss.state == BossController.State.STUNNED, "golden combo parry stuns boss")
	verify(boss.hp == hp_before_parry - boss.HEAVY_PARRY_DAMAGE, "golden combo parry deals counter damage")

	# Edge & point-blank combo_slash parry checks (uses full player.get_parry_radius() + no blind spot behind lunge!)
	enter_p2()
	boss.global_position = Vector2(960, 420)
	player.global_position = Vector2(960, 420 + 300) # just inside the slash radius (310)
	boss.force_pattern_for_test(&"combo_slash")
	boss._activate_current_pattern()
	player.trigger_test_parry()
	step(2)
	verify(player.hp == 100 and boss.state == BossController.State.STUNNED, "combo beat 1 parry works at the outer edge")

	# Getting hit by Beat 1 still allows parrying Beat 2 cleanly!
	enter_p2()
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 520)
	boss.force_pattern_for_test(&"combo_slash")
	boss._activate_current_pattern()
	step(10) # Beat 1 hits (-25)
	verify(player.hp == 75, "beat 1 hits when unparried before beat 2 parry test")
	step(38) # right before Beat 2 (0.76s), past the hitstop
	player.trigger_test_parry()
	step(7) # Beat 2 parried cleanly!
	verify(boss.state == BossController.State.STUNNED and player.hp == 87, "beat 2 can be parried cleanly even after beat 1 hit (+12 parry heal)")

	# Beat 3 thrust parry works from side margin via parry_radius!
	enter_p2()
	boss.global_position = Vector2(960, 340)
	player.global_position = Vector2(960, 950) # outside Beat 1 & 2, directly along Beat 3 lock line
	boss.force_pattern_for_test(&"combo_slash")
	boss._activate_current_pattern()
	step(93) # age ~1.55s: Beat 3 locked straight DOWN; 50px sideways is still inside the thrust
	player.global_position = Vector2(960 + 50, 950)
	player.trigger_test_parry()
	step(4) # Beat 3 thrust parried!
	verify(player.hp == 100 and boss.state == BossController.State.STUNNED, "combo beat 3 thrust can be parried cleanly from the side")

	# Unparried combo_slash: beat 1 -> gap -> beat 2 -> gap -> long beat 3 thrust
	enter_p2()
	boss.global_position = Vector2(960, 340)
	player.global_position = Vector2(960, 520)
	boss.force_pattern_for_test(&"combo_slash")
	boss._activate_current_pattern()
	step(10) # Beat 1 hits (-25)
	verify(player.hp == 75, "combo beat 1 hits once (-25)")
	step(18) # During beat gap (t ~ 0.46s), no damage
	verify(player.hp == 75, "gap between beat 1 and beat 2 has no hit")
	# Move to 950 (500px away from boss at ~450): outside 310px beat 2 even after 120px step, inside 660px beat 3 thrust
	player.global_position = Vector2(960, 950)
	step(34) # Beat 2 misses at long range
	verify(player.hp == 75, "combo beat 2 misses at long range")
	step(56) # Beat 3 thrust strikes at 1.60s -> hits at long range (-25)
	verify(player.hp == 50, "combo beat 3 long thrust hits (-25)")

	# A press just after the blow has landed still turns it back.
	enter_p2()
	boss.global_position = Vector2(960, 420)
	player.global_position = Vector2(960, 620)
	boss.force_pattern_for_test(&"combo_slash")
	boss._activate_current_pattern()
	step(3)
	verify(player.hp == 100 and not boss.golden_hit.is_empty(), "the blow waits a moment for a late parry")
	player.trigger_test_parry()
	step(1)
	verify(player.hp == 100 and boss.state == BossController.State.STUNNED, "a late parry counts")

	# Holding attack after an early press must not take the parry away.
	enter_p2()
	boss.global_position = Vector2(960, 420)
	player.global_position = Vector2(960, 620)
	boss.force_pattern_for_test(&"combo_slash")
	while boss.state_timer > 0.24:
		step(1)
	verify(boss.press_now(), "the floor is gold when a press works")
	player.trigger_test_parry()
	step(11)
	player.state = PlayerController.State.ATTACK
	player.state_timer = 0.2
	step(6)
	verify(player.hp == 100 and boss.state == BossController.State.STUNNED, "attack held after the press still parries")
	# The blade crosses the student on the beat, and the teacher has already arrived.
	enter_p2()
	boss.global_position = Vector2(960, 380)
	player.global_position = Vector2(960, 620)
	boss.force_pattern_for_test(&"combo_slash")
	verify(not boss.press_now(), "red until then")
	while boss.state == BossController.State.TELEGRAPH:
		step(1)
	step(1)
	verify(absf(angle_difference(boss.melee.blade_angle(), PI * 0.5)) < 0.5 and boss.global_position.distance_to(boss.melee.finish) < 1.0, "blade, step and blow meet")

	# The festival: seven attacks, none of them from the night lab; one leap wave; an early mark.
	game.set_mode(1)
	enter_p2()
	var seen: Array[StringName] = []
	for _k in 6:
		boss._begin_next_pattern()
		seen.append(boss.current_pattern.pattern_id)
	for id: StringName in [&"glasses_beam", &"code_transmission", &"error_zone", &"red_compile", &"mic_shockwave"]:
		verify(not seen.has(id), "not in the festival AI room: " + id)
	for id: StringName in [&"matrix_cross", &"data_drop", &"red_shift", &"combo_slash", &"shadow_step", &"leap_slam"]:
		verify(seen.has(id), "in the festival AI room: " + id)
	player.global_position = Vector2(960, 660)
	boss.force_pattern_for_test(&"shadow_step")
	boss._activate_current_pattern()
	step(50)
	verify(not boss.melee.marked(), "the shadow still follows")
	step(8)
	var risen := boss.melee.finish
	verify(boss.melee.marked() and boss.is_vanished(), "an exclamation mark before the ambush")
	player.global_position = Vector2(500, 400)
	step(20)
	verify(boss.melee.finish == risen, "the marked spot does not move")
	boss.force_pattern_for_test(&"leap_slam")
	verify(not seen.has(&"afterimage_rend"), "the second golden dash is wild mode only")
	verify(boss.melee.get_cross_dirs().is_empty(), "no cross under the festival leap")
	player.rise_grace = 0.0
	player.hp = 100
	boss._activate_current_pattern()
	player.global_position = boss.melee.finish + Vector2(320, 0)
	step(40)
	verify(player.hp == 100 and boss.state == BossController.State.STUNNED, "beside the circle is safe, then the teacher is open")
	game.set_mode(3)

	# 3. Pattern #6: shadow_step — 2s stationary glitch -> 1.5s completely invisible -> huge 430px ambush behind player
	enter_p2()
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 660)
	player.facing = Vector2.UP # behind player is DOWN (+Y)
	boss.force_pattern_for_test(&"shadow_step")
	verify(is_equal_approx(boss.current_pattern.telegraph_duration, 2.0), "shadow step 2s telegraph")
	step(60) # 1s into 2s telegraph -> still visible & stationary
	verify(boss.melee.visual_alpha == 1.0 and boss.global_position == Vector2(960, 360), "shadow step stays visible and still during 2s telegraph")
	boss._activate_current_pattern()
	step(45) # 0.75s into 1.5s vanish -> 100% invisible & completely off-map!
	verify(boss.melee.visual_alpha == 0.0 and boss.is_vanished() and player.hp == 100, "shadow step completely invisible and vanished during 1.5s vanish")
	var hp_shadow_vanished := boss.hp
	player.global_position = boss.global_position
	verify(player.constrained_feet(boss.global_position).is_equal_approx(boss.global_position), "vanished shadow boss has no body collision on floor")
	player.adrenaline = 0.0
	player._update_adrenaline(0.5)
	verify(player.adrenaline == 0.0, "vanished shadow boss does not charge player adrenaline")
	player.trigger_test_attack(Vector2.UP)
	verify(boss.hp == hp_shadow_vanished, "basic attack cannot hit vanished shadow boss")
	var r_shadow := boss.receive_heavy_skill_hit(91001, boss.global_position, 220.0, 100)
	verify(not bool(r_shadow["hit"]) and not bool(r_shadow["interrupted"]) and boss.hp == hp_shadow_vanished and boss.state == BossController.State.ACTIVE, "R heavy skill cannot hit or interrupt vanished shadow boss")
	player.global_position = Vector2(960, 660)
	step(50) # past 1.50s -> reappeared behind player, winding up huge slash
	verify(boss.melee.visual_alpha == 1.0 and not boss.is_vanished() and boss.global_position.y > player.global_position.y, "shadow step reappears behind player after 1.5s and becomes hittable again")
	verify(player.hp == 100, "shadow step gives brief dash warning before slash")
	# Even 380px away inside the 430px wide sector gets hit unless you dash!
	player.global_position = boss.global_position + boss.melee.facing * 380.0
	step(28) # past 1.92s slash time -> hits (-30)
	verify(player.hp == 70, "shadow step wide 430px slash hits (-30)")

	# 4. Pattern #7: afterimage_rend — 2s homing trajectory -> blazing rocket dash -> wide scar detonation
	enter_p2()
	boss.global_position = Vector2(560, 560)
	player.global_position = Vector2(960, 560)
	boss.force_pattern_for_test(&"afterimage_rend")
	verify(is_equal_approx(boss.current_pattern.telegraph_duration, 2.0), "afterimage rend 2s homing telegraph")
	var initial_finish := boss.melee.finish
	player.global_position = Vector2(960, 760) # move down during telegraph
	step(30)
	verify(boss.melee.finish.y > initial_finish.y + 40.0, "afterimage rend trajectory tracks player during telegraph")
	boss._activate_current_pattern()
	# Position 95px off flight line: dodges 62px direct rocket, caught by 128px scar blast
	var mid := boss.melee.start.lerp(boss.melee.finish, 0.5)
	player.global_position = mid + boss.melee.facing.orthogonal() * 95.0
	step(12) # 0.16s rocket dash finishes
	verify(boss.global_position.distance_to(boss.melee.finish) < 2.0, "boss rockets across arena like projectile")
	verify(player.hp == 100, "outside direct flight avoids missile hit")
	step(42) # scar detonates at 0.78s -> hits at 95px offset (-28)
	verify(player.hp == 72, "delayed scar detonation hits wide area once (-28)")

	# 5. Pattern #9: leap_slam — 3s sky-vanish homing + fixed (+) cross 3x ground waves (팡 · 팡 · 팡) + shake
	enter_p2()
	var impact_events: Array[StringName] = []
	boss.melee_impact.connect(func(_p: Vector2, k: StringName): impact_events.append(k))
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 600)
	boss.force_pattern_for_test(&"leap_slam")
	verify(is_equal_approx(boss.current_pattern.telegraph_duration, 3.0), "leap slam 3s telegraph")
	step(45) # 0.75s into 3s telegraph -> risen off-map & invisible!
	verify(boss.melee.visual_alpha == 0.0 and boss.melee.visual_air_height > 500.0 and boss.is_vanished(), "leap slam vanishes off-map during 3s telegraph")
	var hp_leap_vanished := boss.hp
	player.global_position = boss.global_position
	verify(player.constrained_feet(boss.global_position).is_equal_approx(boss.global_position), "off-map leap boss has no body collision on floor")
	player.trigger_test_attack(Vector2.UP)
	var r_leap := boss.receive_heavy_skill_hit(91002, boss.global_position, 220.0, 100)
	verify(boss.hp == hp_leap_vanished and not bool(r_leap["hit"]) and not bool(r_leap["interrupted"]) and boss.state == BossController.State.TELEGRAPH, "off-map leap boss cannot be hit or interrupted by melee or R skill")
	player.global_position = Vector2(960, 600)
	# Move player during telegraph -> fixed + cross tracks player feet!
	player.global_position = Vector2(720, 720)
	step(30)
	verify(boss.melee.finish.distance_to(Vector2(720, 720)) < 2.0, "leap slam cross tracks player feet during 3s homing")
	# Verify all 3 waves keep the EXACT SAME fixed + direction (never rotates!)
	var dirs1 := boss.melee.get_cross_dirs_for_wave(1)
	var dirs2 := boss.melee.get_cross_dirs_for_wave(2)
	var dirs3 := boss.melee.get_cross_dirs_for_wave(3)
	verify(dirs1 == dirs2 and dirs2 == dirs3 and dirs1[0] == Vector2.RIGHT, "all 3 leap waves stay fixed + cross")
	boss._activate_current_pattern()
	var land_spot := boss.melee.finish
	# Stand at +X 400px -> Wave 1, Wave 2, Wave 3 ALL hit along the fixed + axis (-30 each)!
	player.global_position = land_spot + Vector2(400, 0)
	step(24) # land (0.10s) + Wave 1 (0.22s)
	verify(player.hp == 70, "leap wave 1 (fixed +) hits (-30)")
	player.rise_grace = 0.0 # the mercy after a hit would cover it
	step(22) # Wave 2 (0.58s) -> still fixed +!
	verify(player.hp == 40, "leap wave 2 (fixed +) hits (-30)")
	player.rise_grace = 0.0
	step(26) # Wave 3 (0.94s) -> still fixed +!
	verify(player.hp == 10, "leap wave 3 (fixed + final) hits (-30)")
	verify(impact_events.has(&"leap_land") and impact_events.count(&"leap_wave") == 2 and impact_events.has(&"leap_wave_final"), "leap slam fires landing + 3 wave shake events")

	# Diagonal pocket stays completely safe through ALL 3 fixed + waves, and boss enters 1.5s STUNNED afterwards!
	enter_p2()
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 600)
	boss.force_pattern_for_test(&"leap_slam")
	boss._activate_current_pattern()
	player.global_position = boss.melee.finish + Vector2(280, 280)
	step(86) # 1.42s active finishes -> enters 1.5s STUNNED!
	verify(player.hp == 100, "diagonal pocket safe through all 3 fixed + waves")
	verify(boss.state == BossController.State.STUNNED and boss.state_timer > 1.35 and boss.state_timer <= 1.51, "leap slam puts boss into 1.5s stun after attack")

	# 6. Golden dash parry + expanded 2x red_shift width + close-range afterimage_rend homing checks!
	enter_p2()
	boss.global_position = Vector2(600, 560)
	player.global_position = Vector2(900, 560)
	boss.force_pattern_for_test(&"red_shift")
	var locked_dir := boss.rush.direction
	var locked_finish := boss.rush.finish
	# Move player sideways during telegraph -> red_shift must NOT home or change direction!
	player.global_position = Vector2(600, 760)
	step(25)
	verify(boss.rush.direction.is_equal_approx(locked_dir) and boss.rush.finish.is_equal_approx(locked_finish), "red_shift locks initial player direction without homing")
	# 2x expanded width (138px): lateral 120px inside corridor hits, 155px outside corridor misses!
	verify(is_equal_approx(RedShift.WIDTH, 138.0), "red_shift dash corridor width is doubled to 138.0")
	var hp_before_wide := player.hp
	player.global_position = Vector2(780, 560 + 120) # 120px lateral offset -> inside 2x width!
	boss._activate_current_pattern()
	step(9)
	verify(player.hp == hp_before_wide - 30, "red_shift 2x corridor hits player at 120px lateral offset")

	enter_p2()
	boss.global_position = Vector2(600, 560)
	player.global_position = Vector2(900, 560)
	boss.force_pattern_for_test(&"red_shift")
	var hp_before_rush_parry := boss.hp
	var hits_before_rush_parry: int = game.hits
	boss._activate_current_pattern()
	player.trigger_test_parry()
	step(8)
	verify(player.hp == 100 and game.hits == hits_before_rush_parry and boss.state == BossController.State.STUNNED and boss.hp == hp_before_rush_parry - boss.HEAVY_PARRY_DAMAGE, "red_shift golden dash can be parried with zero damage/hits")
	boss.damage_player_requested.emit(30, 99111, &"red_shift")
	verify(player.is_parry_protected() and player.hp == 100 and game.hits == hits_before_rush_parry, "successful parry grants full post-parry invulnerability against boss damage")

	# Even on the final landing tick of red_shift (age >= RUN while reaching finish), parrying deals 0 damage!
	enter_p2()
	boss.global_position = Vector2(600, 560)
	player.global_position = Vector2(990, 560) # right at finish
	boss.force_pattern_for_test(&"red_shift")
	var hits_before_end_parry: int = game.hits
	boss._activate_current_pattern()
	step(6) # boss almost at finish
	player.trigger_test_parry()
	step(4) # crosses final tick 8 (age = 0.1333 >= RUN)
	verify(player.hp == 100 and game.hits == hits_before_end_parry and boss.state == BossController.State.STUNNED, "red_shift final landing tick parry succeeds with 0 damage and 0 hits")

	# Close-range afterimage_rend homing: never snaps sideways even right next to boss or near top wall, and keeps min dash distance!
	var close_rend := Phase2Melee.make_rend(Vector2(960, 580), Vector2(990, 560), 128.0)
	var expected_close_dir := Vector2(30, -20).normalized()
	verify(close_rend.facing.dot(expected_close_dir) > 0.995 and close_rend.start.distance_to(close_rend.finish) >= Phase2Melee.REND_MIN_DIST - 0.1, "afterimage_rend keeps exact direction and min distance at close range")
	var near_wall_rend := Phase2Melee.make_rend(Vector2(960, 420), Vector2(980, 380), 128.0)
	var expected_wall_dir := Vector2(20, -40).normalized()
	verify(near_wall_rend.facing.dot(expected_wall_dir) > 0.995, "afterimage_rend does not warp or flip sideways when player is close near top wall")

	enter_p2()
	boss.global_position = Vector2(600, 560)
	player.global_position = Vector2(860, 560)
	boss.force_pattern_for_test(&"afterimage_rend")
	var hp_before_rend_parry := boss.hp
	boss._activate_current_pattern()
	player.trigger_test_parry()
	step(8)
	verify(player.hp == 100 and boss.state == BossController.State.STUNNED and boss.hp == hp_before_rend_parry - boss.HEAVY_PARRY_DAMAGE, "afterimage_rend golden rocket dash can be parried to cancel blast & stun boss")

	# 7. Precision mathematical RankEvaluator checks (F..S, ultra-strict S = 0 hits & <= 49.0s)
	var r_s_edge := RankEvaluator.evaluate(true, 49.0, 0, 1, 0, 0, 6400, 0, 0)
	var r_s_fast := RankEvaluator.evaluate(true, 36.0, 0, 4, 2, 0, 6400, 2, 2)
	var r_a_slow := RankEvaluator.evaluate(true, 49.1, 0, 4, 2, 0, 6400, 1, 1)
	var r_a_hit := RankEvaluator.evaluate(true, 42.0, 1, 4, 2, 0, 6400, 1, 1)
	var r_b := RankEvaluator.evaluate(true, 88.0, 1, 1, 0, 0, 6400, 0, 0)
	var r_c := RankEvaluator.evaluate(true, 110.0, 2, 1, 0, 0, 6400, 0, 0)
	var r_d := RankEvaluator.evaluate(true, 140.0, 3, 0, 0, 0, 6400, 0, 0)
	var r_f := RankEvaluator.evaluate(true, 175.0, 5, 0, 0, 0, 6400, 0, 0)
	var r_tech_low := RankEvaluator.evaluate(true, 80.0, 1, 0, 0, 0, 6400, 0, 0)
	var r_tech_high := RankEvaluator.evaluate(true, 80.0, 1, 3, 1, 0, 6400, 2, 2)
	verify(r_s_edge["grade"] == "S" and r_s_fast["grade"] == "S" and float(r_s_fast["progress"]) > float(r_s_edge["progress"]), "S rank for 0 hits <= 49s and faster/higher-style fills ring more")
	verify(r_a_slow["grade"] == "A", "49.1s 0 hits is A, NOT S")
	verify(r_a_hit["grade"] == "A", "42s with 1 hit is A, NOT S")
	verify(r_b["grade"] == "B" and r_c["grade"] == "C" and r_d["grade"] == "D" and r_f["grade"] == "F", "B/C/D/F victory grades map cleanly across score bands")
	verify(float(r_tech_high["score"]) > float(r_tech_low["score"]) + 10.0, "Parries, R-interrupts, and Adrenaline meaningfully raise precision rank score")

	# 8. Reset clears melee state cleanly
	game.reset_round()
	verify(boss.melee == null and boss.phase == 1 and game.r_interrupts == 0 and game.adrenaline_count == 0, "reset clears phase 2 melee and rank metrics")

	print("Phase 2 melee checks ", checks, ", failed ", failures)
	game.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)

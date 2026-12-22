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
	verify(boss.hp == hp_before_parry - boss.REFLECT_DAMAGE, "golden combo parry deals counter damage")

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
	step(18) # Beat 2 misses at long range
	verify(player.hp == 75, "combo beat 2 misses at long range")
	step(32) # Beat 3 thrust strikes at 1.12s -> hits at long range (-25)
	verify(player.hp == 50, "combo beat 3 long thrust hits (-25)")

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
	step(45) # 0.75s into 1.5s vanish -> 100% invisible!
	verify(boss.melee.visual_alpha == 0.0 and player.hp == 100, "shadow step completely invisible during 1.5s vanish")
	step(50) # past 1.50s -> reappeared behind player, winding up huge slash
	verify(boss.melee.visual_alpha == 1.0 and boss.global_position.y > player.global_position.y, "shadow step reappears behind player after 1.5s")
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

	# 5. Pattern #9: leap_slam — landing + 3 consecutive ground blade waves (팡 · 팡 · 팡: + -> x -> +) + shake
	enter_p2()
	var impact_events: Array[StringName] = []
	boss.melee_impact.connect(func(_p: Vector2, k: StringName): impact_events.append(k))
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 600)
	boss.force_pattern_for_test(&"leap_slam")
	step(24)
	verify(boss.melee.visual_air_height > 100.0, "leap slam lifts boss into the air")
	boss._activate_current_pattern()
	var land_spot := boss.melee.finish
	# Stand at +X 400px -> Wave 1 (+) hits (-30)
	player.global_position = land_spot + Vector2(400, 0)
	step(32) # land (0.34s) + Wave 1 (0.42s)
	verify(player.hp == 70, "leap wave 1 (+) hits (-30)")
	# Move to diagonal (+300, +300) -> Wave 2 (x) hits (-30)
	player.global_position = land_spot + Vector2(300, 300)
	step(24) # Wave 2 (0.80s)
	verify(player.hp == 40, "leap wave 2 (x) hits (-30)")
	# Move back to +X 400px -> Wave 3 (+ finisher) hits (-30)
	player.global_position = land_spot + Vector2(400, 0)
	step(26) # Wave 3 (1.18s)
	verify(player.hp == 10, "leap wave 3 (+ final) hits (-30)")
	verify(impact_events.has(&"leap_land") and impact_events.count(&"leap_wave") == 2 and impact_events.has(&"leap_wave_final"), "leap slam fires landing + 3 wave shake events")

	# 6. Reset clears melee state cleanly
	game.reset_round()
	verify(boss.melee == null and boss.phase == 1, "reset clears phase 2 melee state")

	print("Phase 2 melee checks ", checks, ", failed ", failures)
	game.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)

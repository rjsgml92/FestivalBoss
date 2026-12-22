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

	# 2. Pattern #5: combo_slash (3-beat combo: left cleave, right cleave, long forward thrust)
	enter_p2()
	boss.global_position = Vector2(960, 420)
	player.global_position = Vector2(960, 620)
	boss.force_pattern_for_test(&"combo_slash")
	boss._activate_current_pattern()
	step(12) # Beat 1 hits at close range (-25)
	verify(player.hp == 75, "combo beat 1 hits once (-25)")
	# Back up to 500px straight ahead: outside 300px beat 2 cleave, inside 640px beat 3 thrust!
	player.global_position = boss.global_position + Vector2(0, 500)
	step(26) # Beat 2 misses at 500px
	verify(player.hp == 75, "combo beat 2 misses at long range")
	step(30) # Beat 3 windup + long thrust hits at 500px (-25)
	verify(player.hp == 50, "combo beat 3 long thrust hits (-25)")

	# 3. Pattern #6: shadow_step (glitch vanish -> reappear behind player -> quick slash)
	enter_p2()
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 660)
	player.facing = Vector2.UP # behind player is DOWN (+Y)
	boss.force_pattern_for_test(&"shadow_step")
	step(20)
	verify(boss.melee.visual_alpha < 0.7, "shadow step fades boss during vanish telegraph")
	boss._activate_current_pattern()
	step(2)
	verify(boss.global_position.y > player.global_position.y, "shadow step reappears behind player")
	verify(player.hp == 100, "shadow step gives warning before slash")
	step(30)
	verify(player.hp == 70, "shadow step slash hits once (-30)")

	# 4. Pattern #7: afterimage_rend (fast dash slash + delayed wider scar detonation)
	enter_p2()
	boss.global_position = Vector2(600, 560)
	player.global_position = Vector2(960, 560)
	boss.force_pattern_for_test(&"afterimage_rend")
	boss._activate_current_pattern()
	# Step off the narrow dash line (90px away) -> dodge initial dash, then get hit by wide 118px scar blast!
	player.global_position = Vector2(900, 560 + 90)
	step(18) # Dash completes (~0.24s)
	verify(player.hp == 100, "outside narrow direct dash avoids initial slash")
	step(42) # Delayed detonation triggers at 0.82s (118px half-width covers 90px offset)
	verify(player.hp == 72, "delayed afterimage detonation hits wider scar once (-28)")

	# 5. Pattern #9: leap_slam (high leap -> ground slam circle -> 4-way cross blade waves)
	enter_p2()
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 600)
	boss.force_pattern_for_test(&"leap_slam")
	step(24)
	verify(boss.melee.visual_air_height > 100.0, "leap slam lifts boss into the air")
	boss._activate_current_pattern()
	# Escape to diagonal outside 235px circle (first leap uses + orthogonal cross!) -> safe!
	var land_spot := boss.melee.finish
	player.global_position = land_spot + Vector2(260, 260)
	step(55)
	verify(player.hp == 100, "diagonal pocket safe from slam circle and + cross waves")

	# Test hitting + cross wave while outside slam circle
	enter_p2()
	boss.global_position = Vector2(960, 360)
	player.global_position = Vector2(960, 600)
	boss.force_pattern_for_test(&"leap_slam") # toggle reset to 0 -> + cross
	boss._activate_current_pattern()
	var land2 := boss.melee.finish
	player.global_position = land2 + Vector2(400, 0) # outside 235px circle, right on +X cross wave
	step(25) # land occurs at 0.34s (~21 ticks), waves start at 0.42s (~26 ticks)
	verify(player.hp == 100, "outside slam circle avoids landing impact")
	step(25) # cross wave reaches 400px -> hits once (-30)
	verify(player.hp == 70, "cross blade wave hits once (-30)")

	# 6. Reset clears melee state cleanly
	game.reset_round()
	verify(boss.melee == null and boss.phase == 1, "reset clears phase 2 melee state")

	print("Phase 2 melee checks ", checks, ", failed ", failures)
	game.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)

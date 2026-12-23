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

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	boss = game.boss
	player = game.player
	game.set_mode(3)

	# 1. Verify InputMap R binding & constants
	verify(not InputMap.has_action("heavy_skill"), "the slam has no button of its own")
	verify(PlayerController.SKILL_DAMAGE == 100, "R skill base damage is 100")
	verify(is_equal_approx(PlayerController.ADRENALINE_BUFF_DURATION, 10.0), "Adrenaline buff lasts 10s")

	# 2. Adrenaline charges faster close to boss than farther away
	game.reset_round()
	boss.set_active_enabled(false)
	player.global_position = boss.global_position + Vector2(0, 520)
	step(60)
	var far_gain := player.adrenaline
	game.reset_round()
	boss.set_active_enabled(false)
	player.global_position = boss.global_position + Vector2(0, 140)
	step(60)
	var near_gain := player.adrenaline
	verify(near_gain > far_gain * 2.0, "Adrenaline charges much faster near boss")

	# 3. Filling Adrenaline activates 10s buff: 1.5x attack damage (20 -> 30) and 2x attack speed (0.20 -> 0.10)
	step(200) # finish filling near boss
	verify(player.is_adrenaline_active(), "Adrenaline activates when full")
	verify(player.slam_ready and player.can_start_heavy_skill(), "the next attack is the slam")
	verify(player.adrenaline_buff_timer > 8.5 and player.adrenaline_buff_timer <= 10.0, "Adrenaline buff starts at 10s")
	verify(player.get_attack_damage() == 30, "Adrenaline gives 1.5x basic attack damage (20 -> 30)")
	verify(is_equal_approx(player.get_attack_cooldown(), 0.10), "Adrenaline doubles attack speed (0.20s -> 0.10s)")
	verify(player.get_skill_damage() == 150, "Adrenaline boosts R skill damage 1.5x (100 -> 150)")

	boss.set_active_enabled(true)
	boss.state = BossController.State.IDLE
	var hp_before_buff_atk := boss.hp
	player.trigger_test_attack(Vector2.UP)
	verify(boss.hp == hp_before_buff_atk - boss.dealt(30), "Buffed basic attack actually deals 30 dmg to boss")

	# 4. Taking damage immediately resets Adrenaline gauge & buff to 0
	player.apply_damage(10, 5555)
	verify(player.adrenaline == 0.0 and not player.is_adrenaline_active(), "Taking damage resets Adrenaline to 0")
	verify(player.get_attack_damage() == 20 and is_equal_approx(player.get_attack_cooldown(), 0.20), "Stats return to normal after reset")

	# 5. R heavy slam hits for 100 damage without stun when boss has NO active trajectory (IDLE)
	game.reset_round()
	boss.set_active_enabled(true)
	boss.state = BossController.State.IDLE
	boss.current_pattern = null
	player.global_position = boss.global_position + Vector2(0, 140)
	var hp_idle := boss.hp
	player.trigger_test_heavy_skill(Vector2.UP)
	verify(not player.slam_ready, "one slam per adrenaline")
	step(14) # past 0.16s windup -> slam impacts
	verify(boss.hp == hp_idle - boss.dealt(100), "R skill deals 100 base damage")
	verify(boss.state == BossController.State.IDLE, "R skill does NOT stun when boss has no active trajectory")
	verify(game.stage.shake >= 2.0, "R skill triggers heavy earthquake screen shake on hit")

	# 6. R heavy slam during active boss skill trajectory (TELEGRAPH/ACTIVE) interrupts & stuns boss for 1.3s!
	game.reset_round()
	player.global_position = boss.global_position + Vector2(0, 150)
	boss.force_pattern_for_test(&"glasses_beam")
	verify(boss.is_trajectory_active(), "Boss telegraph counts as active skill trajectory")
	var hp_traj := boss.hp
	player.trigger_test_heavy_skill(Vector2.UP)
	step(14) # impact hits boss during trajectory!
	verify(boss.hp == hp_traj - boss.dealt(100), "R skill deals 100 damage on interrupt")
	verify(boss.state == BossController.State.STUNNED, "R skill stuns boss when hitting during active trajectory")
	verify(boss.state_timer > 1.15 and boss.state_timer <= 1.31, "Interrupt stun duration is 1.3s")
	verify(game.stage.shake >= 2.2, "Interrupt R slam triggers maximum earthquake shake")

	# Festival rules: inside the gold circle only, half kept after a hit, a gentler boost.
	game.set_mode(1)
	game.reset_round()
	boss.set_active_enabled(false)
	player.global_position = boss.global_position + Vector2(0, player.EASY_ZONE + 40.0)
	step(60)
	verify(player.adrenaline == 0.0 and not player.adrenaline_filling, "outside the circle nothing fills")
	player.global_position = boss.global_position + Vector2(0, 170)
	step(240)
	var full := player.adrenaline
	verify(player.adrenaline_filling and full > 50.0, "beside the teacher it fills")
	player.apply_damage(10, 5556)
	verify(absf(player.adrenaline - full * 0.5) < 0.01, "a hit costs half of it")
	game.adrenaline_known = false
	player.adrenaline = 99.99
	player._update_adrenaline(0.05)
	verify(player.is_adrenaline_active() and player.get_attack_damage() == 26 and game.adrenaline_shout > 0.0, "it goes off by itself and says so")
	game.adrenaline_shout = 0.0
	player.adrenaline_buff_timer = 0.0
	player.adrenaline = 99.99
	player._update_adrenaline(0.05)
	verify(player.is_adrenaline_active() and game.adrenaline_shout == 0.0, "the big words come once")
	game.reset_round(true)
	verify(not game.adrenaline_known, "the next visitor is taught again")
	game.reset_round()
	game.set_mode(3)

	# 7. Reset clears Adrenaline and R cooldown cleanly
	game.reset_round()
	verify(player.adrenaline == 0.0 and not player.slam_ready, "Reset clears Adrenaline and R cooldown")

	print("Adrenaline and R skill checks ", checks, ", failed ", failures)
	game.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)

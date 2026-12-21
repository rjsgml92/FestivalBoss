extends SceneTree
## Staged video. The attacks, collisions and input signals still use the arena rules.
var game: Node

func _initialize() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	game.reset_round()
	var boss: BossController = game.boss
	var player: PlayerController = game.player
	player.position = Vector2(1170,675)
	boss.force_pattern_for_test(&"glasses_beam")
	await ticks(30)
	player.trigger_test_dash(Vector2.LEFT)
	await ticks(58)
	# Keep the camera on the lingering scars long enough to see them cool.
	boss._enter_state(BossController.State.IDLE,2.2,"","")
	await ticks(47)
	game._on_boss_damage_player_requested(25,100002,&"mic_shockwave")
	await ticks(34)
	boss.force_pattern_for_test(&"red_compile")
	boss._activate_current_pattern()
	boss.state_timer = 0
	boss._update_compile()
	await ticks(47)
	player.position = boss.fix_position
	await ticks(55)
	game.reset_round()
	boss.phase = 2
	boss.hp = boss.PHASE_THRESHOLD
	player.position = Vector2(1340,725)
	boss.force_pattern_for_test(&"red_shift")
	await ticks(87)
	player.trigger_test_dash(Vector2.DOWN)
	await ticks(62)
	boss.force_pattern_for_test(&"code_transmission")
	boss._activate_current_pattern()
	for i in 107:
		if boss.parry_contact_time() <= 0.085 and player.can_start_parry():
			player.trigger_test_parry()
		await ticks(1)
	game.reset_round()
	boss.phase = 2
	boss.hp = boss.PHASE_THRESHOLD
	for pattern: StringName in [&"data_drop",&"matrix_cross",&"mic_shockwave",&"error_zone"]:
		player.position = Vector2(1128,752)
		boss.force_pattern_for_test(pattern)
		await ticks(22)
		player.trigger_test_dash(Vector2.LEFT)
		await ticks(63)
	game.reset_round(true)
	await ticks(10)
	game.queue_free()
	await process_frame
	await process_frame
	quit()

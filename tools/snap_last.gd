extends "res://tools/snap_25d.gd"
## The last question, a defeat and a graded result. Usage: godot --windowed --script tools/snap_last.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.reset_round()
	game.boss.apply_damage(9999, 1)
	while game.boss.state == BossController.State.TRANSITION:
		await physics_frame
	game.boss.hp = 420
	game.player.position = Vector2(900, 620)
	game.boss.apply_damage(60, 2)
	await frames(14)
	await snap("last-0")
	await frames(40)
	await snap("last-1")
	var guard := 0
	while game.boss.state != BossController.State.FIX and guard < 1500:
		game.player.hp = 100
		guard += 1
		await physics_frame
	await frames(20)
	await snap("last-2")
	game.boss.apply_damage(9999, 3)
	game.ranking.assign([0.1, 62.4, 88.0])
	game.finish_pressed = true
	while not game.ending_stamped():
		await physics_frame
	game.advance_ending()
	await frames(40)
	await snap("last-3")
	game.reset_round()
	game._on_boss_damage_player_requested(1000, 9, &"glasses_beam")
	while game.ending_age < 1.4:
		await physics_frame
	await snap("last-4")
	while game.ending_left > 0.0:
		await physics_frame
	await frames(20)
	await snap("last-5")
	game.reset_round(true)
	game.ranking.assign([62.4, 88.0, 120.1])
	game.hud.queue_redraw()
	await frames(20)
	await snap("last-6")
	game.reset_round()
	game.player.position = Vector2(960, 760)
	game.boss.pattern_index = 0
	game.boss._blink()
	game.boss._begin_next_pattern()
	await frames(3)
	await snap("last-7")
	game.reset_round()
	game.boss.resume_ai_room()
	await frames(20)
	game.boss.force_pattern_for_test(&"mic_shockwave")
	game.player.position = game.boss.position + Vector2(40, 200)
	await frames(30)
	await snap("last-8")
	game.player.rise_grace = 0.0
	game._on_boss_damage_player_requested(1000, 99, &"mic_shockwave")
	while game.ending_left > 0.0:
		await physics_frame
	await frames(20)
	await snap("last-9")
	quit(0)

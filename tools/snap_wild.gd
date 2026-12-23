extends "res://tools/snap_25d.gd"
## The wild booth mode. Usage: godot --windowed --script tools/snap_wild.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.set_mode(2)
	await frames(40)
	await snap("wild-0")
	game.reset_round()
	game.dev_safe = true
	var p: PlayerController = game.player
	p.position = game.boss.position + Vector2(-40, 170)
	await frames(20)
	for i in 9:
		p.trigger_test_attack(Vector2(0.2, -1))
		await frames(12)
	await snap("wild-1")
	game.boss.force_pattern_for_test(&"glasses_beam")
	while game.boss.state != BossController.State.ACTIVE:
		await physics_frame
	await frames(18)
	await snap("wild-2")
	p.position = Vector2(700, 800)
	p.trigger_test_dash(Vector2.RIGHT)
	await frames(7)
	await snap("wild-3")
	game.reset_round()
	game.boss.resume_ai_room()
	await frames(20)
	var n := 4
	for id: StringName in [&"mic_shockwave", &"matrix_cross", &"data_drop", &"red_shift", &"error_zone"]:
		p.position = game.boss.position + Vector2(260, 330)
		game.boss.force_pattern_for_test(id)
		while game.boss.state != BossController.State.ACTIVE:
			await physics_frame
		if id == &"error_zone":
			await frames(75)
		elif id == &"red_shift":
			while game.rage.pillars.is_empty() and game.boss.state == BossController.State.ACTIVE:
				await physics_frame
		await frames(7)
		await snap("wild-%d" % n)
		n += 1
		await frames(60)
	game._on_player_parry_succeeded(p.get_body_center())
	game.rage._on_parry(p.get_body_center())
	await frames(16)
	await snap("wild-%d" % n)
	quit(0)

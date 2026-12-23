extends "res://tools/snap_25d.gd"
## The parry sign and three turned-back attacks. Usage: godot --windowed --script tools/snap_parry.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var n := 0
	for id: StringName in [&"red_shift", &"mic_shockwave", &"red_compile"]:
		game.set_mode(2 if n == 2 else 1)
		game.reset_round()
		if n != 2:
			game.boss.resume_ai_room()
		await frames(20)
		game.player.rise_grace = 0.0
		game.player.position = game.boss.position + Vector2(60, 230)
		game.boss.force_pattern_for_test(id)
		while game.boss.parry_contact_time() > 0.22:
			await physics_frame
		await snap("parry-%d" % (n * 2))
		while game.boss.parry_contact_time() > 0.09:
			await physics_frame
		game.player.trigger_test_parry()
		await frames(14)
		await snap("parry-%d" % (n * 2 + 1))
		n += 1
	quit(0)

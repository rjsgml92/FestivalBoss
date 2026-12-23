extends "res://tools/snap_25d.gd"
## The entrance, a teacher line, and the whole ending. Usage: godot --windowed --script tools/snap_finale.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.start_requested = true
	while game.intro_left <= 0.0 or game.INTRO_DURATION - game.intro_left < 2.4:
		await physics_frame
	await snap("fin-0")
	game.reset_round()
	game.boss.apply_damage(9999, 1)
	while game.boss.state == BossController.State.TRANSITION:
		await physics_frame
	await frames(50)
	await snap("fin-1")
	game.player.restore(100)
	game.player.position = game.boss.position + Vector2(-90, 190)
	await frames(3)
	game.boss.apply_damage(9999, 2)
	var marks := [0.5, 0.64, 1.0, 1.5, 1.8, 2.3, 3.2, 5.4, 8.0, 10.4, 11.8]
	for k in marks.size():
		while game.ending_age < marks[k] or (k == 0 and game.finish_wait < 0.5):
			await physics_frame
		await process_frame
		await snap("fin-%d" % (k + 2))
		if k == 0:
			game.finish_pressed = true
	while game.ending_left > 0.0:
		await physics_frame
	await frames(30)
	await snap("fin-13")
	quit(0)

extends "res://tools/snap_25d.gd"
## 교차 삭제 beat by beat in the AI room. Usage: godot --script tools/snap_cross.gd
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
	await frames(5)
	game.player.position = Vector2(1130, 690)
	game.boss.force_pattern_for_test(&"matrix_cross")
	game.player.position += Vector2(230, -210)
	for mark in [0.3, 0.75, 0.95]:
		while game.boss.state == BossController.State.TELEGRAPH and game.boss.get_state_progress() < mark:
			await physics_frame
		await process_frame
		await snap("cross-warn%d" % int(mark * 100))
	await until_state(BossController.State.ACTIVE)
	for mark in [0.05, 0.3, 0.65]:
		while game.boss.state == BossController.State.ACTIVE and game.boss.get_state_progress() < mark:
			await physics_frame
		await process_frame
		await snap("cross-fire%d" % int(mark * 100))
	await until_state(BossController.State.RECOVER)
	await frames(6)
	await snap("cross-after1")
	await frames(16)
	await snap("cross-after2")
	quit(0)

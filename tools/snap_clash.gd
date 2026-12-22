extends "res://tools/snap_25d.gd"
## The beam clash, start to break. Usage: godot --windowed --script tools/snap_clash.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.reset_round()
	game.boss.resume_ai_room()
	await frames(30)
	game.boss.hp = 1
	game.boss.last_stand = 3
	game.boss.last_stand_survived.emit()
	var n := 0
	var next: Array[float] = [0.35, 0.7, 1.3, 2.0, 2.9]
	while game.clash_age >= 0.0:
		await physics_frame
		if game.clash_age > 1.0 and Engine.get_physics_frames() % 8 == 0 and game.clash_broke == 0.0:
			game.clash_press()
		if (n < next.size() and game.clash_age > next[n]) or (game.clash_broke > 0.12 and n < 6):
			n = 6 if game.clash_broke > 0.12 else n + 1
			await process_frame
			await snap("clash-%d" % n)
	quit(0)

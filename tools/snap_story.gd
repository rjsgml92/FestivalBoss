extends "res://tools/snap_25d.gd"
## Every shot of the story pictures. Usage: godot --windowed --script tools/snap_story.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.start_requested = true
	var n := 0
	for mark: float in [1.2, 2.8, 4.2, 5.5, 6.8, 8.2, 8.7, 9.2, 10.4, 11.5]:
		while game.prologue_left <= 0.0 or Story.PROLOGUE_TIME - game.prologue_left < mark:
			await physics_frame
		await snap("story-%d" % n)
		n += 1
	game.reset_round()
	game.dev_finish()
	game.finish_wait = 0.2
	game.finish_pressed = true
	for mark: float in [9.6, 11.2, 13.4, 14.8, 16.0]:
		while game.ending_age < mark:
			await physics_frame
		await snap("story-%d" % n)
		n += 1
	quit(0)

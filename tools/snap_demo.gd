extends "res://tools/snap_25d.gd"
## Demo screen and the heavy third blow. Usage: godot --windowed --script tools/snap_demo.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.start_demo()
	await frames(130)
	await snap("demo-0")
	game.prologue_left = 0.05
	while game.demo_time < 2.0:
		await physics_frame
	await snap("demo-1")
	while game.demo_time < 9.0:
		await physics_frame
	await snap("demo-2")
	game.stop_demo()
	game.reset_round()
	game.player.position = game.boss.position + Vector2(0, 160)
	await frames(10)
	for i in 5:
		game.player.trigger_test_attack(Vector2.UP)
		if game.impact_rings.back().has("accent"):
			break
		await frames(14)
	for i in 3:
		await frames(4)
		await snap("demo-%d" % (3 + i))
	quit(0)

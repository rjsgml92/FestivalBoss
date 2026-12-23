extends "res://tools/snap_25d.gd"
## The AI room's stronger attacks, moment by moment. Usage: godot --windowed --script tools/snap_override.gd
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
	await frames(3)
	await attack(&"data_drop", [["T", 0.6, "drop1"], ["T", 0.95, "drop2"], ["A", 0.25, "drop3"], ["A", 0.6, "drop4"], ["T", 0.25, "drop5"]])
	await attack(&"glasses_beam", [["T", 0.7, "beam1"], ["A", 0.2, "beam2"], ["A", 0.52, "beam3"], ["A", 0.8, "beam4"]])
	await attack(&"code_transmission", [["A", 0.1, "code1"]])
	await attack(&"red_compile", [["T", 0.7, "comp1"], ["A", 0.28, "comp2"]])
	await attack(&"error_zone", [["A", 0.22, "zone1"], ["A", 0.36, "zone2"], ["A", 0.5, "zone3"]])
	await attack(&"mic_shockwave", [["A", 0.35, "mic1"]])
	quit(0)

func attack(id: StringName, marks: Array) -> void:
	var player: PlayerController = game.player
	player.restore(100)
	player.rise_grace = 0.0
	player.set_physics_process(false)
	player.position = Vector2(1000, 660)
	game.boss.position = game.BOSS_SPAWN
	game.boss.force_pattern_for_test(id)
	for mark in marks:
		var want: int = BossController.State.TELEGRAPH if mark[0] == "T" else BossController.State.ACTIVE
		var guard := 0
		while (game.boss.state != want or game.boss.get_state_progress() < mark[1]) and guard < 240:
			player.rise_grace = 0.02
			await physics_frame
			guard += 1
		await process_frame
		await snap("ai-" + mark[2])

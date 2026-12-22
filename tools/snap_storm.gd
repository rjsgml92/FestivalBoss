extends "res://tools/snap_25d.gd"
## Getting up, the wave against the song's drop, and the last question.
## Usage: godot --windowed --script tools/snap_storm.gd (with sound, for the drop measure)
func real() -> float:
	return game.boss.TRANSITION_TIME - game.boss.state_timer

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	game.reset_round()
	game.dev_safe = true
	game.player.position = Vector2(960, 760)
	await frames(30)
	game.boss.apply_damage(9999, 1)
	var n := 0
	for mark: float in [3.4, 3.55, 3.62, 3.75, 4.05, 4.15, 4.25, 4.36, 5.6]:
		while real() < mark:
			await physics_frame
		await snap("storm-%d" % n)
		n += 1
	while not game.domain_pushed:
		await physics_frame
	var heard: float = game.phase_music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	print("song at the wave: %.3f s, drop at %.2f s -> %+.0f ms" % [heard, game.OVERRIDE_HEAD, (heard - game.OVERRIDE_HEAD) * 1000.0])
	while game.boss.state == BossController.State.TRANSITION:
		await physics_frame
	game.boss.hp = 420
	game.boss.apply_damage(60, 2)
	for mark: float in [0.5, 1.13, 1.7, 2.16, 2.4, 3.15, 3.9, 4.5, 6.0]:
		while game.storm_age < mark:
			await physics_frame
		await snap("storm-%d" % n)
		n += 1
	print("song %.2f" % game.phase_music.get_playback_position())
	quit(0)

extends "res://tools/snap_25d.gd"
## The last question from the call to the white key, with a bot dodging.
## Usage: godot --windowed --script tools/snap_storm.gd [-- --drift] (drift: no pictures, only timing)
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
	var boss: BossController = game.boss
	boss.resume_last_stand()
	if OS.get_cmdline_user_args().has("--drift"):
		await drift(boss)
		quit(0)
		return
	var n := 0
	for mark: float in [0.76, 1.15, 1.6, 2.2, 2.45]:
		while game.storm_age < mark:
			await physics_frame
		await snap("storm-%d" % n)
		n += 1
	while boss.exam == null:
		await physics_frame
	for mark: float in [-0.5, 0.06, 0.45, 1.5, 3.08, 5.1, 5.6, 6.1, 7.6, 9.5, 10.08, 10.35, 10.8, 11.1, 13.1, 17.6, 18.1, 21.6, 22.1, 22.35, 27.6, 28.1, 28.9]:
		while boss.exam.beat < mark:
			game.player.position = game.player.position.move_toward(boss.exam.refuge(game.player.position, boss.position), 11.0)
			await physics_frame
		await snap("storm-%d" % n)
		n += 1
	boss.apply_damage(3000, 5)
	await frames(40)
	await snap("storm-%d" % n)
	quit(0)

## How far each strike lands from the beat that is heard, over the loop of the climax.
func drift(boss: BossController) -> void:
	var worst := 0.0
	var total := 0.0
	var count := 0
	var stop_at := 3.0
	var seen := {}
	while game.storm_age < 34.0:
		await physics_frame
		if boss.exam == null:
			continue
		if game.storm_age > stop_at:
			stop_at = game.storm_age + 0.75
			game.freeze(6) # a heavy hit's stop, as in a real fight
		for m in boss.exam.marks:
			if m.fresh and m.kind != &"sky" and not seen.has(m.id):
				seen[m.id] = true
				var heard: float = game.phase_music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
				var off := wrapf((heard - game.OVERRIDE_RUSH) / LastExam.BEAT, -0.5, 0.5) * LastExam.BEAT
				worst = maxf(worst, absf(off))
				total += absf(off)
				count += 1
	print("strikes %d, distance from the beat: mean %.0f ms, worst %.0f ms, song at %.1f" % [count, total / maxf(1.0, count) * 1000.0, worst * 1000.0, game.phase_music.get_playback_position()])

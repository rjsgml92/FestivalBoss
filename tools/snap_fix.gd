extends "res://tools/snap_25d.gd"
## FIX keys, the light they release, the last blow, and a recording of everything heard from
## the last question's opening to the results. Usage: godot --windowed --script tools/snap_fix.gd
## "-- --sound" records without pictures: saving them delays the game against its own sound.
func snap(label: String) -> void:
	if not OS.get_cmdline_user_args().has("--sound"):
		await super(label)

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
	var n := 0
	for last in [false, true]:
		if last:
			boss.resume_ai_room()
			await frames(5)
			boss.hp = 1
			boss.last_stand = boss.ANSWERED
			boss.armored = true
		game.player.position = Vector2(760, 700)
		game._unlock_player()
		for p: Resource in boss.patterns:
			if p.pattern_id == &"red_compile":
				boss.current_pattern = p
		boss.open_fix()
		await frames(40)
		await snap("fix-%d" % n)
		n += 1
		if last:
			var record := AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, record)
			record.set_recording_active(true)
			set_meta("record", record)
			await frames(30)
		game.player.position = boss.fix_position
		await frames(3)
		for i in 5:
			while game.freeze_ticks > 0:
				await physics_frame
			await snap("fix-%d" % n)
			n += 1
			await frames(5)
		if not last:
			await frames(60)
	await frames(70)
	print("ending age before the press %.2f" % game.ending_age)
	game.finish_pressed = true
	for mark: float in [0.56, 0.75, 1.62, 2.2, 9.5]:
		while game.ending_age < mark and game.ending_left > 0.0:
			await physics_frame
		await snap("fix-%d" % n)
		n += 1
	while game.ending_left > 0.0:
		await physics_frame
		if not has_meta("stamp") and game.ending_stamped():
			set_meta("stamp", true)
			print("song ahead of the ending clock by %+.0f ms" % ((Finale.SHATTER + game.ending_music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() - game.ending_age) * 1000.0))
	await frames(120)
	var record: AudioEffectRecord = get_meta("record")
	record.set_recording_active(false)
	record.get_recording().save_to_wav(ProjectSettings.globalize_path(out + "finale.wav"))
	quit(0)

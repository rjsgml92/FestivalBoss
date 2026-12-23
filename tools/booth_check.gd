extends SceneTree
## Booth PC check (docs/boss-plan-round3.md 2, item 11). Run windowed with sound:
##   godot --path . --script tools/booth_check.gd --windowed   (add "-- --wild" for the heaviest mode)
## Frame rate of every attack at 1920x1080, ten restarts, memory, and the loudest output.
var game: Node
var peak := -80.0
var record: AudioEffectRecord

func _initialize() -> void:
	run.call_deferred()

func measure(label: String, seconds: float) -> float:
	var times := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	var begin := last
	while Time.get_ticks_usec() - begin < seconds * 1000000.0:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		peak = maxf(peak, maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)))
	times.sort()
	var fps := times.size() / seconds
	print("%-20s %.1f fps, 99%% of frames under %.1f ms, worst %.1f ms" % [label, fps, times[int(times.size() * 0.99)], times[-1]])
	return fps

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	if OS.get_cmdline_user_args().has("--wild"):
		game.set_mode(3)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	print("renderer=%s gpu=%s cpu=%s screen=%.0f Hz audio=%s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(), OS.get_processor_name(), DisplayServer.screen_get_refresh_rate(), AudioServer.get_driver_name()])
	for i in 60:
		await process_frame
	record = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, record)
	record.set_recording_active(true)
	game.reset_round()
	var lowest := INF
	# -- --only=leap_slam: just that AI room attack, four times.
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	for p in [&"glasses_beam", &"code_transmission", &"red_compile", &"error_zone", &"mic_shockwave"] if only == "" else []:
		game.player.restore(100)
		game.boss.force_pattern_for_test(p)
		lowest = minf(lowest, await measure(String(p), 2.0))
	game.boss.apply_damage(9999, 90001)
	lowest = minf(lowest, await measure("domain expansion", 9.4))
	var list: Array[BossPatternData] = game.boss.second_phase()
	if only != "":
		list = list + list + list + list
	for data: BossPatternData in list:
		var p := data.pattern_id
		if only != "" and p != StringName(only):
			continue
		game.player.restore(100)
		game.boss.force_pattern_for_test(p)
		lowest = minf(lowest, await measure("AI room " + p, 4.2 if p in [&"shadow_step", &"leap_slam"] else 2.6))
	game.boss.apply_damage(9999, 90002)
	await measure("kill and ending", 9.0)
	record.set_recording_active(false)
	var dir := "res://build/look25d/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	record.get_recording().save_to_wav(ProjectSettings.globalize_path(dir + "booth-check.wav"))
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var memory := Performance.get_monitor(Performance.MEMORY_STATIC)
	var slowest := 0.0
	for i in 10:
		var begin := Time.get_ticks_usec()
		game.reset_round()
		slowest = maxf(slowest, (Time.get_ticks_usec() - begin) / 1000.0)
		for n in 20:
			await process_frame
		game._on_boss_damage_player_requested(1000, 100 + i, &"glasses_beam")
		while game.ending_left > 0.0:
			await process_frame
	print("10 restarts: slowest %.1f ms, nodes %+d, memory %+.2f MB" % [slowest, Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes, (Performance.get_monitor(Performance.MEMORY_STATIC) - memory) / 1048576.0])
	print("lowest average %.1f fps, output peak %.1f dB -> %s" % [lowest, peak, "OK" if lowest >= 58.0 and peak <= -0.9 else "CHECK"])
	quit(0)

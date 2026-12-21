extends SceneTree
## Rough frame-rate probe for the 2.5D view: runs live patterns for a few seconds.
var game: Node
var frames := 0
var elapsed := 0.0
var worst := 0.0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.size = Vector2i(1920, 1080)
	game.reset_round()
	game.intro_left = 0.0
	for p in [&"glasses_beam", &"data_drop", &"error_zone", &"code_transmission"]:
		game.boss.force_pattern_for_test(p)
		var start := Time.get_ticks_usec()
		var last := start
		var n := 0
		while Time.get_ticks_usec() - start < 2500000:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			n += 1
		print("%s fps=%.1f" % [p, n / ((Time.get_ticks_usec() - start) / 1000000.0)])
	print("worst frame ms=%.1f renderer=%s adapter=%s" % [worst, RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	quit(0)

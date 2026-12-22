extends SceneTree
## Names what was happening in every frame slower than 30 ms, on first use of each attack.
## Usage: godot --path . --windowed --script tools/find_hitch.gd [-- --wild]
var game: Node

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	if OS.get_cmdline_user_args().has("--wild"):
		game.set_mode(3)
	for i in 60:
		await process_frame
	game.reset_round()
	for id: StringName in [&"glasses_beam", &"code_transmission", &"red_compile", &"mic_shockwave", &"code_transmission"]:
		game.player.restore(100)
		game.boss.force_pattern_for_test(id)
		var last := Time.get_ticks_usec()
		var began := last
		while Time.get_ticks_usec() - began < 2200000:
			await process_frame
			var now := Time.get_ticks_usec()
			if now - last > 30000:
				var b: BossController = game.boss
				print("%s +%.2fs: %.0f ms  boss=%s player=%s hp=%d process=%.0f physics=%.0f pipelines=%d/%d/%d" % [id, (now - began) / 1e6, (now - last) / 1000.0, BossController.State.keys()[b.state], PlayerController.State.keys()[game.player.state], game.player.hp, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)])
			last = now
	quit(0)

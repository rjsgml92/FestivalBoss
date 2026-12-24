extends SceneTree
## Pictures of the plain ending: the bar runs out in the AI room, one last cut, the stamp.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game := current_scene
	game.pause_on_focus_loss = false
	preload("res://tests/plain_rules.gd").on(game)
	game.reset_round()
	game.boss.apply_damage(9999, 1)
	while game.boss.state == BossController.State.TRANSITION:
		await process_frame
	game.dev_safe = true
	var id := 100
	while game.boss.hp > 0:
		game.player.position = game.boss.position + Vector2(40, 170)
		game.boss.apply_damage(200, id)
		id += 1
		for i in 6:
			await process_frame
	var i := 0
	for mark: float in [0.25, 0.7, 1.6, 2.6, 5.0, 9.9]:
		while game.ending_age < mark and game.ending_left > 0.0:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/look25d/end-%d.png" % i)
		i += 1
	quit()

extends SceneTree
## Short staged capture. The phase change uses the real FIX pickup and clock.
var game: Node

func _initialize() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	await ticks(48)
	game.start_requested = true
	await ticks(83)
	var boss: BossController = game.boss
	game.player.position = Vector2(1000,650)
	boss.force_pattern_for_test(&"red_compile")
	boss._activate_current_pattern()
	boss.state_timer = 0
	boss._update_compile()
	boss.hp = boss.PHASE_THRESHOLD + 240
	await ticks(35)
	game.player.position = boss.fix_position
	await ticks(354)
	if boss.phase != 2 or game.fixes != 1 or game.player.hp != 100:
		push_error("Staged FIX did not reach phase two safely")
		quit(1)
		return
	game.reset_round(true)
	await ticks(10)
	game.queue_free()
	await process_frame
	await process_frame
	quit()

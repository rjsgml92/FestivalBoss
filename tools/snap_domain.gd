extends SceneTree
## Frames of the phase-2 domain expansion at fixed transition times, then the AI room in play.
var game: Node
var out := "res://build/look25d/"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	game.reset_round()
	game.intro_left = 0.0
	game.player.set_physics_process(false)
	game.player.position = Vector2(1160, 760)
	await frames(20)
	var boss: BossController = game.boss
	boss.apply_damage(boss.MAX_HP - boss.PHASE_THRESHOLD, 9001)
	var marks := [0.3, 1.5, 2.9, 3.6, 3.9, 4.02, 4.25, 4.6, 5.0]
	var k := 0
	var guard := 0
	while k < marks.size() and guard < 1200:
		await physics_frame
		guard += 1
		if boss.state == BossController.State.TRANSITION and boss.TRANSITION_TIME - boss.state_timer >= marks[k]:
			await snap("domain-%d" % k)
			k += 1
	await frames(90)
	await snap("ai-room")
	quit(0)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out + label + ".png"))
	print("saved ", label)

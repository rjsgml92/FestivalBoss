extends SceneTree
## Look-dev frames from the real arena with live effects (advances real frames).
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
	game.player.position = Vector2(1160, 740)
	await frames(30)
	await snap("idle")
	game.boss.force_pattern_for_test(&"glasses_beam")
	await frames(int(game.boss.state_timer * 60.0 * 0.7))
	await snap("beam-charge")
	await until_state(BossController.State.ACTIVE)
	await frames(2)
	await snap("beam-launch")
	await frames(14)
	await snap("beam")
	await until_state(BossController.State.RECOVER)
	await frames(12)
	await snap("beam-after")
	game.boss.force_pattern_for_test(&"data_drop")
	await until_state(BossController.State.ACTIVE)
	await frames(3)
	await snap("drop-land")
	quit(0)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func until_state(s: int) -> void:
	var guard := 0
	while game.boss.state != s and guard < 600:
		await physics_frame
		guard += 1

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(out + label + ".png"))
	print("saved ", label)

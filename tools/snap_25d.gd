extends SceneTree
## Quick 2.5D look-dev frames from the real arena: title-free fight states.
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
	game.set_physics_process(false)
	game.boss.set_physics_process(false)
	game.player.set_physics_process(false)
	game.player.position = Vector2(1160, 740)
	await settle(40)
	await snap("idle")
	game.boss.force_pattern_for_test(&"glasses_beam")
	game.boss._activate_current_pattern()
	for i in 12:
		game.boss._physics_process(1.0 / 60)
	game._physics_process(0.0)
	await settle(6)
	await snap("beam")
	game.boss.force_pattern_for_test(&"data_drop")
	game.boss.state_timer *= 0.4
	await settle(6)
	await snap("drop")
	quit(0)

func settle(n: int) -> void:
	for i in n:
		game.player.queue_redraw()
		game.boss.queue_redraw()
		game._redraw()
		await process_frame

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(out + label + ".png"))
	print("saved ", label, " ", img.get_size())

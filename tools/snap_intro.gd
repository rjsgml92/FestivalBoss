extends SceneTree
## Frames of the opening at fixed ages, through the real start path from the title.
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
	await process_frame
	game.start_requested = true
	var marks := [0.3, 1.0, 1.7, 2.9, 4.0, 5.25, 5.9, 7.2, 7.7]
	var k := 0
	var guard := 0
	while k < marks.size() and guard < 2000:
		await physics_frame
		guard += 1
		if game.intro_left > 0.0 and game.INTRO_DURATION - game.intro_left >= marks[k]:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "intro-%d.png" % k))
			print("saved intro ", marks[k])
			k += 1
	quit(0)

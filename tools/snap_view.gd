extends SceneTree
## Two frames for comparing projections: the opening fight framing and the beam firing.
## Usage: godot --script tools/snap_view.gd -- <label>
var game: Node
var out := "res://build/look25d/"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var label: String = args[0] if args.size() > 0 else "view"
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
	game.player.position = Vector2(1040, 560)
	await frames(30)
	await snap(label + "-idle")
	game.player.position = Vector2(1160, 740)
	game.boss.force_pattern_for_test(&"glasses_beam")
	await frames(int(game.boss.state_timer * 60.0 * 0.75))
	await snap(label + "-charge")
	while game.boss.state != BossController.State.ACTIVE:
		await physics_frame
	await frames(16)
	await snap(label + "-beam")
	quit(0)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out + label + ".png"))
	print("saved ", label)

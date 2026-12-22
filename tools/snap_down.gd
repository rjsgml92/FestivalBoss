extends SceneTree
## Knockdown beats from the mic shockwave, at a chosen window size.
## Usage: godot --script tools/snap_down.gd -- <label> <width> <height>
var game: Node
var out := "res://build/look25d/"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var label: String = args[0] if args.size() > 0 else "down"
	var size := Vector2i(int(args[1]), int(args[2])) if args.size() > 2 else Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = size
	game.reset_round()
	game.intro_left = 0.0
	var player: PlayerController = game.player
	var boss: BossController = game.boss
	player.position = boss.position + Vector2(-60, 170)
	await frames(30)
	await snap(label + "-idle")
	boss.force_pattern_for_test(&"mic_shockwave")
	var shots := {0: "impact", 1: "slide", 2: "topple", 3: "lying", 4: "rise"}
	var taken := {}
	for i in 140:
		await physics_frame
		var beat := player.down_phase()
		if shots.has(beat) and not taken.has(beat) and (beat != 1 or player.down_beat_progress() > 0.4) and (beat != 3 or player.down_beat_progress() > 0.5):
			taken[beat] = true
			await process_frame
			await snap("%s-%d-%s" % [label, beat, shots[beat]])
		if player.rise_grace > 0.0 and not taken.has(5):
			taken[5] = true
			await process_frame
			await snap(label + "-5-grace")
	quit(0)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out + name + ".png"))
	print("saved ", name)

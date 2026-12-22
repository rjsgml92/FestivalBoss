extends SceneTree
## The teacher's bar before and after the hidden second phase, and a heal popping up.
## Usage: godot --script tools/snap_hud.gd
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
	root.size = Vector2i(1920, 1080)
	game.reset_round()
	game.intro_left = 0.0
	var player: PlayerController = game.player
	var boss: BossController = game.boss
	player.position = Vector2(1000, 700)
	await frames(20)
	boss.apply_damage(900, 7001)
	await frames(40)
	await snap("hud-phase1")
	player.apply_damage(30, 7002)
	await frames(20)
	game._on_player_hp_feedback(player.restore(12), player.hp - 12)
	await frames(8)
	await snap("hud-heal")
	boss.apply_damage(boss.hp - boss.PHASE_THRESHOLD, 7003)
	await frames(10)
	await snap("hud-broken")
	while boss.state == BossController.State.TRANSITION and boss.TRANSITION_TIME - boss.state_timer < game.DOMAIN_PULSE + 0.6:
		await physics_frame
	await snap("hud-refill")
	while boss.state == BossController.State.TRANSITION:
		await physics_frame
	await frames(20)
	await snap("hud-phase2")
	quit(0)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out + name + ".png"))
	print("saved ", name)

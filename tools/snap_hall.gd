extends SceneTree
## Walks the corridor to the lab and saves pictures along the way: -- <folder>
var game: Node
func _initialize() -> void:
	run.call_deferred()
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/hall_" + name + ".png")
func ticks(n: int) -> void:
	for i in n:
		await physics_frame
func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	game.reset_round()
	game.hall.begin()
	var hall: Hall = game.hall
	var player: PlayerController = game.player
	await ticks(75)
	await shot("1_stairs")
	player.position = Vector2(4760, 700)
	await ticks(60)
	await shot("2_window")
	hall.swing(player.get_body_center(), Vector2.LEFT, 400.0, 1.0, 0)
	await ticks(16)
	await shot("3_cracked")
	hall.window_now = Hall.WINDOWS.size()
	hall.window_age = -1.0
	hall._pass(Hall.DASH)
	player.position = Vector2(3900, 700)
	await ticks(75)
	await shot("4_cable")
	player.position = Vector2(3200, 700)
	hall._pass(Hall.PARRY)
	await ticks(45)
	Input.action_press(&"move_left")
	while not hall.turning:
		await physics_frame
	await ticks(18)
	await shot("5_corner")
	while not hall.flying:
		await physics_frame
	await ticks(20)
	await shot("6_packet")
	while hall.eta() > 0.05:
		await physics_frame
	await ticks(30)
	await shot("7_parry")
	Input.action_release(&"move_left")
	hall.flying = false
	hall.parried = 2
	player.pace = 1.0
	hall._pass(Hall.DOOR)
	player.position = Vector2(1280, 720)
	await ticks(110)
	await shot("8_door")
	player.position = Vector2(1200, 590)
	await ticks(28)
	await shot("9_enter")
	quit()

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
	await ticks(60)
	await shot("1_stairs")
	player.position = Vector2(1560, 690)
	await ticks(90)
	hall.window_left = 3
	await shot("2_window")
	hall.window_left = 0
	hall._pass(Hall.DASH)
	player.position = Vector2(2500, 690)
	await ticks(90)
	await shot("3_library")
	player.position = Vector2(3120, 690)
	hall.strips_done = 1
	await ticks(60)
	await shot("4_brick")
	hall.strips_done = 2
	hall._pass(Hall.PARRY)
	player.position = Vector2(4300, 690)
	await ticks(75)
	await shot("5_parry")
	await ticks(90)
	await shot("5_parry_gold")
	hall.flying = false
	hall._pass(Hall.DOOR)
	player.position = Vector2(5480, 640)
	await ticks(90)
	await shot("6_door")
	player.position.y = 580
	await ticks(28)
	await shot("7_enter")
	await ticks(80)
	await shot("8_after")
	quit()

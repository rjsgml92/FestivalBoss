extends SceneTree
## Walks the way to the lab like a visitor and saves pictures along it: -- <folder>
var game: Node
var hall: Hall
var player: PlayerController
var clock := 0
func _initialize() -> void:
	run.call_deferred()
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/hall_" + name + ".png")
func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		clock += 1
func until(done: Callable, limit: int = 900) -> void:
	for i in limit:
		if done.call():
			return
		await ticks(1)
	print("gave up waiting at ", player.position)
func keys(names: Array) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"parry", &"dodge"]:
		if action in names:
			Input.action_press(action)
		else:
			Input.action_release(action)
func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	hall = game.hall
	player = game.player
	game.reset_round()
	hall.begin()
	await ticks(70)
	await shot("01_stairs")
	keys([&"move_up"])
	await until(func(): return hall.line == 1 and hall.line_age > 1.0)
	await shot("02_climbing")
	await until(func(): return player.position.y < 720.0)
	keys([&"move_left"])
	await until(func(): return hall.bug_on and hall.mood_age > 0.35)
	await shot("03_bug_arrives")
	await until(func(): return hall.line == 3 and hall.line_age > 0.9)
	await shot("04_bug_close")
	keys([&"move_left", &"attack"])
	await until(func(): return hall.bug_hits == 1)
	await shot("05_bug_hit")
	await until(func(): return hall.mend > 0.7)
	await shot("06_mended")
	keys([&"move_left"])
	await until(func(): return hall.mend < 0.0 and player.position.x < 3300.0)
	await shot("07_corridor")
	await until(func(): return player.position.x < 2760.0)
	keys([&"move_up"])
	await until(func(): return hall.line == 4 and hall.line_age > 1.0)
	await shot("08_passage")
	await until(func(): return hall.bug_on)
	keys([])
	await until(func(): return hall.line == 5 and hall.line_age > 1.0)
	await shot("09_big_bug")
	await until(func(): return hall.flying and hall.eta() < 0.4)
	await shot("10_gold")
	await until(func(): return hall.eta() < 0.06)
	keys([&"parry"])
	await until(func(): return hall.returning)
	await ticks(4)
	keys([])
	await shot("11_parried")
	await until(func(): return hall.flying and not hall.returning and hall.eta() < 0.06)
	keys([&"parry"])
	await until(func(): return hall.parried == 2)
	keys([])
	await until(func(): return hall.mood == Hall.Mood.RED and hall.mood_age > 0.8)
	await shot("12_red")
	await until(func(): return hall.mood_age > hall._tell_time() - 0.35)
	keys([&"move_right", &"dodge"])
	await until(func(): return hall.mood == Hall.Mood.CHARGE)
	await ticks(5)
	await shot("13_charge")
	keys([])
	await until(func(): return hall.mood == Hall.Mood.STUCK and hall.mood_age > 0.5)
	await shot("14_stuck")
	player.position = hall.bug_at + Vector2(-20, -170)
	keys([&"attack"])
	await until(func(): return hall.mend > 0.7)
	keys([])
	await shot("15_mended")
	player.position = Vector2(2740, -640)
	await ticks(110)
	await shot("16_door")
	keys([&"move_up"])
	await until(func(): return player.position.y < Hall.DOOR_AT.y + 20.0)
	await shot("16b_beside")
	keys([&"move_right"])
	await until(func(): return hall.leave > 0.35)
	await shot("17_enter")
	await until(func(): return not hall.on)
	keys([])
	print("walk seconds ", clock / 60.0)
	for at: float in [2.2, 4.4, 5.8]:
		await until(func(): return game.INTRO_DURATION - game.intro_left > at)
		await shot("18_entrance_%d" % int(at))
	quit()

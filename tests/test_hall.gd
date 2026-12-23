extends SceneTree
## The corridor before the first fight, walked with real key presses from the title to the teacher.
var checks := 0
var failures := 0
var game: Node
var hall: Hall
var player: PlayerController
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	run.call_deferred()

func hold(action: StringName, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func tap(action: StringName) -> void:
	hold(action, true)
	await ticks(2)
	hold(action, false)
	await ticks(1)

## Waits until the condition holds; false when it never does.
func until(done: Callable, limit: int) -> bool:
	for i in limit:
		if done.call():
			return true
		await physics_frame
	return done.call()

func enter() -> void:
	game.reset_round(true)
	game.start_requested = true
	await ticks(3)
	game.prologue_left = 0.01
	await until(func(): return hall.on, 30)

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	hall = game.hall
	player = game.player
	check(not game.hall_wanted, "automated runs go straight to the fight")
	game.hall_wanted = true
	await enter()
	check(hall.on and not game.boss.visible and game.intro_left == 0.0, "the prologue leads into the corridor")
	hold(&"move_up", true)
	check(await until(func(): return hall.step_now == Hall.ATTACK, 200), "climbing the stairs is the first lesson")
	hold(&"move_up", false)
	hold(&"move_down", true)
	player.position.x = 4500.0
	await ticks(60)
	check(player.position.y <= Hall.NEAR, "only the stairwell leads down")
	hold(&"move_down", false)
	player.position = Vector2(4900, 700)
	hold(&"move_left", true)
	await ticks(120)
	check(player.position.x > Hall.WINDOWS[0] + 100.0 and hall.window_age > 0.0 and hall.window_now == 0, "an error window pops up in the way")
	hold(&"move_down", true)
	await ticks(40)
	check(absf(hall.window_y - player.position.y) < 30.0 and player.position.x > Hall.WINDOWS[0] + 100.0, "it slides along, so nobody walks around it")
	hold(&"move_down", false)
	hold(&"attack", true)
	check(await until(func(): return hall.step_now == Hall.DASH, 400), "walking on and holding attack breaks all three")
	hold(&"attack", false)
	check(game.boss.hp == game.boss.MAX_HP, "the teacher is not touched")
	await ticks(200)
	check(player.position.x > Hall.STRIP.y - 40.0 and hall.step_now == Hall.DASH, "walking does not cross the current")
	check(player.hp == player.MAX_HP and game.hits == 0, "the current costs nothing")
	for i in 6:
		if hall.step_now != Hall.DASH:
			break
		await until(func(): return player.position.x < Hall.STRIP.y + 60.0 and player.dash_cooldown_timer <= 0.0 and player.knockback_velocity == Vector2.ZERO, 200)
		await tap(&"dodge")
		await ticks(12)
	check(hall.step_now == Hall.PARRY and hall.turn == 0.0, "a dash crosses it")
	check(await until(func(): return hall.turning, 200), "the corner starts the turn")
	var near: Vector2 = Hall.planned(player.position, hall.turn)
	check(Hall.seen(near, hall.turn).distance_to(player.position) < 0.1, "plan and screen agree")
	check(await until(func(): return hall.turn == 1.0 and not hall.turning, 60), "the building turns a quarter")
	check(player.led == Vector2.ZERO and absf(player.position.y - Hall.CORNER_AT.y) < 40.0, "and hands the student back")
	check(await until(func(): return hall.flying, 400), "still holding left, a packet comes from the lab")
	await ticks(200)
	check(hall.flying and hall.missed == 0 and player.pace == 0.0, "the first packet waits for the button")
	await tap(&"parry")
	check(hall.returning and player.pace == 1.0, "parry sends it back")
	hold(&"move_left", false)
	check(await until(func(): return hall.parried == 1, 90), "it hits the seal on the door")
	check(await until(func(): return hall.missed == 1, 400), "the second one is on time")
	check(player.hp == player.MAX_HP, "a miss costs nothing")
	check(await until(func(): return hall.eta() <= 0.03, 400), "after a miss it waits again")
	await tap(&"parry")
	check(await until(func(): return hall.step_now == Hall.DOOR, 90), "two parries break the seal")
	check(player.pace == 1.0 and game.parries == 0 and game.session.remaining_time == 180.0, "the round has not begun")
	hold(&"move_left", true)
	check(await until(func(): return player.position.x < Hall.DOOR_AT.x + 40.0, 300), "on to the door")
	hold(&"move_left", false)
	hold(&"move_up", true)
	check(await until(func(): return not hall.on, 200), "through the door")
	hold(&"move_up", false)
	check(player.led == Vector2.ZERO and player.pace == 1.0 and game.stage.slide.length() < 5000.0, "nothing keeps leading the student")
	check(game.intro_left > 0.0 and game.boss.visible and player.position == game.PLAYER_SPAWN, "the teacher's entrance follows")
	check(player.obstacle == game.boss and player.area_max == PlayerController.ARENA_MAX, "the lab rules are back")
	game.intro_left = 0.02
	await ticks(5)
	check(player.controls_enabled and game.boss.active_enabled, "the fight starts")
	# A tap of START does not skip, a hold does, and leaving half way cleans up.
	await enter()
	await tap(&"restart")
	await ticks(60)
	check(hall.on and not game.paused, "a tap does not skip")
	hold(&"restart", true)
	await until(func(): return not hall.on, 90)
	check(not hall.on and game.intro_left > 0.0, "holding START skips")
	hold(&"restart", false)
	await enter()
	hall.quiet = Hall.IDLE_LIMIT
	await ticks(3)
	check(not hall.on and game.session.state == GameSession.State.READY, "left alone it returns to the title")
	check(game.boss.visible and game.stage.room.root.visible and not hall.root.visible, "the lab is shown again")
	print("Hall checks ", checks, ", failed ", failures)
	quit(1 if failures else 0)

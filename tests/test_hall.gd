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
	hold(&"move_right", true)
	check(await until(func(): return hall.step_now == Hall.ATTACK, 200), "walking passes the first lesson")
	await ticks(120)
	check(player.position.x < Hall.WINDOW.x - 80.0 and hall.window_left == Hall.WINDOW_HITS, "the error window blocks the way")
	hold(&"attack", true)
	check(await until(func(): return hall.step_now == Hall.DASH, 200), "holding attack breaks it")
	hold(&"attack", false)
	check(game.boss.hp == game.boss.MAX_HP, "the teacher is not touched")
	await ticks(200)
	check(player.position.x < Hall.STRIPS[0].x + 20.0 and hall.strips_done == 0, "walking does not cross the current")
	check(player.hp == player.MAX_HP and game.hits == 0, "the current costs nothing")
	for i in 12:
		if hall.step_now != Hall.DASH:
			break
		var strip: Vector2 = Hall.STRIPS[hall.strips_done]
		await until(func(): return player.position.x > strip.x - 60.0 and player.dash_cooldown_timer <= 0.0 and player.knockback_velocity == Vector2.ZERO, 200)
		await tap(&"dodge")
		await ticks(12)
	check(hall.step_now == Hall.PARRY, "dashing crosses both strips")
	check(await until(func(): return hall.flying, 400), "the projector throws a packet")
	hold(&"move_right", false)
	check(player.position.x <= Hall.SHOOTER_FENCE, "nobody walks past the projector")
	await ticks(200)
	check(hall.flying and hall.missed == 0, "the first packet waits for the button")
	await tap(&"parry")
	check(hall.returning, "parry sends it back")
	check(await until(func(): return hall.parried == 1, 60), "it hits the projector")
	check(await until(func(): return hall.missed == 1, 400), "the second one is on time")
	check(player.hp == player.MAX_HP, "a miss costs nothing")
	check(await until(func(): return hall.eta() <= 0.03, 400), "after a miss it waits again")
	await tap(&"parry")
	check(await until(func(): return hall.step_now == Hall.DOOR, 90), "two parries open the way")
	check(game.parries == 0 and game.session.remaining_time == 180.0, "the round has not begun")
	hold(&"move_right", true)
	check(await until(func(): return player.position.x > Hall.DOOR_AT.x - 40.0, 300), "on to the door")
	hold(&"move_right", false)
	hold(&"move_up", true)
	check(await until(func(): return not hall.on, 200), "through the door")
	hold(&"move_up", false)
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

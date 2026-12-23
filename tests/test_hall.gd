extends SceneTree
## The way to the lab before the first fight, walked with real key presses from the title to the teacher.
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
	await until(func(): return hall.on, 30)

func in_mood(mood: int) -> Callable:
	return func(): return hall.mood == mood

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
	check(hall.on and not game.boss.visible and game.intro_left == 0.0, "the first start is on the stairs, at once")
	check(player.controls_enabled, "and the student can walk from the first moment")
	var basis: Basis = hall.plan.transform.basis
	hold(&"move_up", true)
	check(await until(func(): return player.position.y < Hall.NEAR, 260), "up the stairs")
	hold(&"move_up", false)
	hold(&"move_down", true)
	player.position.x = 4500.0
	await ticks(60)
	check(player.position.y <= Hall.NEAR, "only the stairwell leads down")
	hold(&"move_down", false)
	player.position = Vector2(4900, 700)
	hold(&"move_left", true)
	check(await until(func(): return hall.bug_on, 400), "a bug climbs out of the floor")
	await ticks(150)
	check(player.position.x > hall.bug_at.x + 80.0, "it bars the way")
	hold(&"move_down", true)
	await ticks(60)
	check(player.position.x > hall.bug_at.x + 80.0 and absf(hall.bug_at.y - player.position.y) < 90.0, "nobody walks around it")
	hold(&"move_down", false)
	hold(&"attack", true)
	check(await until(func(): return not hall.bug_on, 300), "walking on and holding attack beats it")
	hold(&"attack", false)
	check(game.boss.hp == game.boss.MAX_HP and game.hits == 0, "the teacher is not touched")
	check(await until(func(): return player.position.x < 2760.0, 400), "on to the corner")
	hold(&"move_left", false)
	check(hall.plan.transform.basis == basis, "the view does not turn")
	hold(&"move_up", true)
	check(await until(func(): return hall.step_now == Hall.BUG_TWO and hall.bug_big, 500), "up the passage a big one waits at the door")
	hold(&"attack", true)
	check(await until(in_mood(Hall.Mood.GOLD), 500), "first it shows the gold sign")
	check(hall._hint()[1] == "금색을 받아치기", "with the button for it")
	check(player.position.distance_to(hall.bug_at) > 280.0, "walking on does not reach it")
	hall.swing(hall.bug_at + Vector2(0, 60), Vector2.UP, 300.0, PI, 0)
	check(hall.bug_hits == Hall.BIG_HITS, "the blade rings off while it is guarded")
	hold(&"attack", false)
	hold(&"move_up", false)
	check(await until(func(): return hall.flying, 200), "then it throws")
	check(await until(func(): return hall.missed == 1, 700), "standing still, the shot lands")
	check(player.hp == player.MAX_HP and game.hits == 0, "a miss costs nothing")
	check(await until(func(): return hall.missed == 2, 900), "twice")
	check(await until(func(): return hall.flying and hall.eta() <= 0.03, 900), "until one comes back they all come slowly")
	await ticks(30)
	check(hall.flying and player.pace == 0.0, "and wait for the button")
	await tap(&"parry")
	check(hall.returning, "parry sends it back")
	check(await until(in_mood(Hall.Mood.DIZZY), 90) and hall.parried == 1, "it staggers the bug")
	hall.missed = 0
	check(await until(func(): return hall.flying and not hall.returning and hall.eta() <= 0.05, 500), "a second shot, at its real speed")
	await tap(&"parry")
	check(await until(func(): return hall.parried == Hall.PARRIES, 90), "goes back too")
	check(await until(in_mood(Hall.Mood.RED), 500) and hall._hint()[1] == "빨간 길 밖으로", "then the red path is marked, with the button for it")
	check(await until(in_mood(Hall.Mood.CHARGE), 200), "and charges")
	check(hall.lane_to.y > player.position.y - 40.0, "through where the student stands")
	await ticks(150)
	check(in_mood(Hall.Mood.CHARGE).call() and hall.red_misses == 0 and hall._hint()[0] == "SPACE", "but the first one stops short and waits for the dash")
	hall.mood_age = 8.1
	check(await until(func(): return hall.red_misses == 1, 90), "never pressed, the student is knocked aside")
	check(player.hp == player.MAX_HP, "that costs nothing either")
	check(await until(in_mood(Hall.Mood.CHARGE), 500), "it tries again")
	await ticks(90)
	await tap(&"dodge")
	check(hall.dashed, "the dash is all it waits for")
	check(await until(in_mood(Hall.Mood.STUCK), 200) and hall.red_misses == 1, "dodged, it runs into the wall and lies on its back")
	player.position = hall.bug_at + Vector2(0, -150)
	hold(&"attack", true)
	check(await until(func(): return hall.step_now == Hall.DOOR, 200), "now it can be beaten, and the door opens")
	hold(&"attack", false)
	check(game.parries == 0 and game.session.remaining_time == 180.0, "the round has not begun")
	player.position = Vector2(2740, -640)
	hold(&"move_up", true)
	await until(func(): return player.position.y < Hall.DOOR_AT.y + 20.0, 300)
	hold(&"move_up", false)
	check(hall.on, "the lab is not straight ahead")
	hold(&"move_right", true)
	check(await until(func(): return hall.step_now == Hall.LEAVE, 400), "it is the door on the right")
	hold(&"move_right", false)
	hold(&"attack", true)
	check(await until(func(): return hall.arrived(), 400), "from there the student walks in alone, to the middle")
	hold(&"attack", false)
	var seen: Vector2 = game.stage.cam_focus - Hall.LAB
	await until(func(): return not hall.on, 60)
	await process_frame
	check(game.stage.cam_focus.distance_to(seen) < 2.0, "and the picture does not jump when the fight room takes over")
	check(player.led == Vector2.ZERO and player.pace == 1.0 and game.stage.slide.length() < 5000.0, "nothing keeps leading the student")
	check(game.intro_left > 0.0 and not game.boss.visible and player.position == game.PLAYER_SPAWN, "nobody is there")
	check(player.facing == Vector2.RIGHT and not game.night_music.playing, "the student stands as they walked, in silence")
	check(await until(func(): return game.boss.visible, 60) and player.facing == Vector2.DOWN and game.boss.forming < 0.2 and game.boss.position == game.BOSS_SPAWN, "then the teacher forms behind the student's back")
	check(await until(func(): return player.cinematic_lift > 12.0, 80) and game.boss.forming == 1.0 and game.boss.cinematic_pose >= 6, "typing; and the student starts")
	check(await until(func(): return player.facing == Vector2.UP, 20), "and turns round")
	check(player.obstacle == game.boss and player.area_max == PlayerController.ARENA_MAX, "the lab rules are back")
	game.intro_left = 0.02
	await ticks(5)
	check(player.controls_enabled and game.boss.active_enabled, "the fight starts")
	# Someone who never finds the buttons still gets through: three misses of each and it is over.
	await enter()
	hall._pass(Hall.QUIET)
	player.position = Vector2(2740, -600)
	await until(func(): return hall.bug_on, 200)
	check(await until(func(): return hall.missed == 3 and hall.mood == Hall.Mood.DIZZY, 2600), "after three misses it goes on")
	hall.quiet = 0.0
	check(await until(func(): return hall.mood == Hall.Mood.STUCK, 3300), "and after three charges it trips by itself")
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
	check(game.boss.visible and game.stage.room.root.position == Vector3.ZERO and not hall.root.visible, "the lab is shown again")
	print("Hall checks ", checks, ", failed ", failures)
	quit(1 if failures else 0)

extends SceneTree

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)


func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game := current_scene
	var hero = game.player
	var boss = game.boss
	check(game.ticks_left == 10800 and not game.started, "ready state")
	Input.action_press("move_right")
	await physics_frame
	await physics_frame
	Input.action_release("move_right")
	check(hero.position.x > 320 and boss.action_id == 1, "movement starts the beam warning")
	game.set_physics_process(false)
	boss.receive_shot()
	check(boss.hp == 100, "shield blocks early attack")
	for i in 140:
		game._physics_process(1.0 / 60)
	check(hero.hp == 65 and boss.state == boss.State.RECOVERY, "sweep hits once")
	game.fire(boss.target)
	for i in 22:
		game._physics_process(1.0 / 60)
	check(boss.hp == 80 and game.shots.is_empty(), "one shot deals 20 during recovery")
	for i in 155:
		game._physics_process(1.0 / 60)
	check(hero.hp == 35 and boss.action_id == 2, "code hits once")
	for i in 170:
		game._physics_process(1.0 / 60)
	check(hero.hp == 10 and boss.action_id == 3, "zone hits once")
	for i in 200:
		game._physics_process(1.0 / 60)
	check(hero.hp == 0 and game.result == "도전 실패", "loss and HP clamp")
	var end_ticks: int = game.ticks_left
	game._physics_process(1.0 / 60)
	check(game.ticks_left == end_ticks, "timer stops on loss")
	game.set_physics_process(true)
	await process_frame
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	check(enter.is_action("restart"), "Enter is bound to restart")
	Input.parse_input_event(enter)
	for i in 4:
		await physics_frame
	enter.pressed = false
	Input.parse_input_event(enter)
	game = current_scene
	if game == null or game.result != "":
		check(false, "restart failed")
		quit(1)
		return
	hero = game.player
	boss = game.boss
	check(hero.hp == 100 and boss.hp == 100 and game.ticks_left == 10800 and boss.action_id == 0 and game.shots.is_empty(), "restart resets round")
	game.set_physics_process(false)
	hero.state = hero.State.DASH
	hero.take_hit(1, 35)
	check(hero.hp == 100, "dash invulnerability")
	hero.state = hero.State.MOVE
	boss.action_id = 1
	boss.begin_pattern(hero.position)
	for i in 89:
		boss.advance(hero)
	hero.state = hero.State.PARRY
	for i in 28:
		boss.advance(hero)
	check(boss.reflected and boss.state == boss.State.RECOVERY and boss.duration > boss.pattern.recovery_ticks and hero.hp == 100, "parry returns code and extends recovery")
	game.started = true
	for i in 5:
		game.fire(boss.target)
		for j in 20:
			game._physics_process(1.0 / 60)
	check(game.result == "도전 성공" and boss.hp == 0, "victory")
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	game.started = true
	for i in 10800:
		game.player.hp = 100
		game._physics_process(1.0 / 60)
	check(game.ticks_left == 0 and game.result == "시간 종료", "timeout after 10800 physics ticks")
	await play_with_mouse()
	quit(1 if failures else 0)


func mouse_button(button: MouseButton, pressed: bool, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = root.get_final_transform() * point
	Input.parse_input_event(event)


func play_with_mouse() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game := current_scene
	var boss = game.boss
	var parried := false
	var saw_zone := false
	var mouse := InputEventMouseMotion.new()
	mouse.position = root.get_final_transform() * boss.target
	Input.parse_input_event(mouse)
	mouse_button(MOUSE_BUTTON_LEFT, true, boss.target)
	for i in 1000:
		await physics_frame
		if game.result != "":
			break
		if boss.state == boss.State.ACTIVE and boss.pattern.kind == ExamPattern.Kind.CODE:
			if not boss.reflected and boss.code_position.distance_to(game.player.position) < 46:
				mouse_button(MOUSE_BUTTON_RIGHT, true, boss.target)
			if boss.reflected:
				parried = true
				mouse_button(MOUSE_BUTTON_RIGHT, false, boss.target)
		if boss.state == boss.State.ACTIVE and boss.pattern.kind == ExamPattern.Kind.ZONE:
			saw_zone = true
	mouse_button(MOUSE_BUTTON_LEFT, false, boss.target)
	mouse_button(MOUSE_BUTTON_RIGHT, false, boss.target)
	check(parried, "right mouse reflects a live projectile")
	check(saw_zone, "reached the third pattern")
	print("Round result ", game.result, " | HP ", game.player.hp, " / ", boss.hp, " | aim ", game.mouse_target, " | target ", boss.target)
	check(game.result == "도전 성공", "real-time input loop wins with left mouse")

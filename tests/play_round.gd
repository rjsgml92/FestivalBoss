extends SceneTree
## A deterministic playthrough using mapped events. Never edits a combatant or clock.
var game: Node
var player: PlayerController
var boss: BossController
var held := {}
var pattern: StringName
var failures := 0
var cautious := OS.get_cmdline_user_args().has("--cautious")
var skip_last := OS.get_cmdline_user_args().has("--miss-key")
var demo := OS.has_feature("movie") or OS.get_cmdline_user_args().has("--demo")

func _initialize() -> void:
	play.call_deferred()

func check(condition: bool,label: String) -> void:
	if not condition:
		printerr("FAIL ",label)
		failures += 1

func press(action: StringName,down: bool) -> void:
	if demo and action != &"restart":
		# Keep the recorded run independent of physical clicks in other windows.
		if down and not Input.is_action_pressed(action):
			Input.action_press(action)
		elif not down and Input.is_action_pressed(action):
			Input.action_release(action)
		held[action] = down
		return
	if held.get(action,false) == down:
		return
	var event: InputEvent = InputMap.action_get_events(action)[0].duplicate()
	event.pressed = down
	if event is InputEventMouseButton:
		event.position = root.get_final_transform() * boss.get_body_center()
	Input.parse_input_event(event)
	held[action] = down

func tick() -> void:
	Input.flush_buffered_events()
	await physics_frame

## The fall or the kill, the stamp, then the results.
func see_ending() -> void:
	while game.ending_left > 0.0:
		await tick()

func tap(action: StringName) -> void:
	press(action,true)
	await tick()
	press(action,false)
	await tick()

func play() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.set_mode(2)
	game.pause_on_focus_loss = false
	boss = game.boss
	player = game.player
	player.damaged.connect(func(amount: int, _id: int): print("hit ",pattern," -",amount," at ",player.position," t=",snappedf(game.session.get_elapsed_time(),0.1)))
	await physics_frame
	if demo:
		player.read_cursor = boss.get_body_center
		for i in 120:
			await tick()
		await tap(&"restart")
	else:
		await test_controls()
	while game.prologue_left > 0 or game.intro_left > 0:
		await tick()
	var saw_transition := false
	var saw_rush := false
	var saw_exam := false
	var exam_time := 0.0
	var missed := -1
	var escape := Vector2.ZERO
	for i in 10860:
		if not game.session.is_playing():
			break
		var mouse := InputEventMouseMotion.new()
		mouse.position = root.get_final_transform() * boss.get_body_center()
		if not demo:
			Input.parse_input_event(mouse)
		var id := boss.current_pattern.pattern_id if boss.current_pattern else &""
		if pattern!=id:
			print("t=",snappedf(game.session.get_elapsed_time(),0.1)," pattern=",id," boss=",boss.hp," player=",player.hp)
			pattern = id
		var defending := boss.state in [BossController.State.ACTIVE,BossController.State.TELEGRAPH]
		var delta := player.position - boss.position
		var goal := boss.position+Vector2(0,173 if boss.position.y < 707 else -176)
		var parry := false
		var dodge := false
		if boss.state==BossController.State.TRANSITION:
			saw_transition = true
		if boss.exam != null and i % 60 == 0:
			print("  exam beat ",snappedf(boss.exam.beat,0.1)," boss=",boss.hp," gap=",roundi(player.position.distance_to(boss.position)))
		if game.storm_age > exam_time:
			exam_time = game.storm_age
		if boss.exam != null:
			goal = boss.exam.refuge(player.position, boss.position)
			saw_exam = true
		elif defending:
			match id:
				&"red_shift":
					saw_rush = true
					var r := boss.rush
					# It follows until half its warning: read the marks once they lock.
					var locked := boss.phase == 1 or boss.get_state_progress() >= boss.AI_RUSH_LOCK
					if boss.state == BossController.State.TELEGRAPH and not locked:
						escape = player.position
					elif boss.state == BossController.State.TELEGRAPH and boss.get_state_progress() < boss.AI_RUSH_LOCK + 0.06:
						var best := INF
						for k in 24:
							var offset := Vector2.from_angle(k*TAU/24.0)
							var p := (r.finish + offset * (r.radius + 40)).clamp(player.ARENA_MIN,player.ARENA_MAX)
							if p.distance_to(r.finish) < r.radius + 20 or boss._point_to_segment_distance(p,r.start,r.finish) < r.WIDTH + 64:
								continue
							var cost := p.distance_to(player.position)
							if cost < best:
								best = cost
								escape = p
					goal = escape
				&"mic_shockwave":
					var out := boss.mic_radius() + 90.0
					goal = boss.position + Vector2(0, out if boss.position.y + out < 950.0 else -out)
					if goal.y < 250.0:
						goal = Vector2(boss.position.x + (out if boss.position.x < 960 else -out), player.position.y)
					dodge = boss.phase == 2 and boss.state == BossController.State.TELEGRAPH and boss.state_timer < 0.35 and delta.length() < boss.mic_radius()
				&"glasses_beam":
					if boss.state==BossController.State.ACTIVE:
						var radial := boss.get_glasses_pos().direction_to(player.get_body_center())
						var angular_gap := Vector2.from_angle(boss.beam_current_angle).angle_to(radial) * signf(boss.beam_end_angle-boss.beam_start_angle)
						if angular_gap < 0.49 and angular_gap > -0.13:
							goal = player.position - SignalFX.sweep_direction(radial,boss.beam_start_angle,boss.beam_end_angle)*390
							dodge = true
				&"code_transmission":
					parry = boss.parry_contact_time() <= player.PARRY_WINDOW_DURATION and player.can_start_parry()
				&"error_zone" when boss.phase == 2:
					# Nearest floor outside every marked square.
					var best := INF
					for x in range(180, 1760, 60):
						for y in range(260, 960, 50):
							var p := Vector2(x, y)
							var clear := true
							for zone in boss.error_zones:
								for rect: Rect2 in zone.rects:
									if rect.grow(14).has_point(p):
										clear = false
							if clear and p.distance_to(player.position) < best:
								best = p.distance_to(player.position)
								goal = p
					dodge = best > 190.0
				&"error_zone":
					if boss.get_state_progress() < 0.03:
						escape = Vector2(1702 if player.position.x < 960 else 213, player.position.y)
					var age := boss.state_duration - boss.state_timer
					if age < 1.05:
						goal = escape
					elif age < 1.67:
						goal = Vector2(player.position.x, 939 if escape.y < 600 else 258)
						dodge = age < 1.09
				&"matrix_cross":
					var sign_x := 1 if boss.cross_lanes[1].get_center().x <= 960 else -1
					var sign_y := 1 if boss.cross_lanes[0].get_center().y < 600 else -1
					goal = Vector2(boss.cross_lanes[1].get_center().x+sign_x*160,boss.cross_lanes[0].get_center().y+sign_y*160)
				&"data_drop":
					goal = boss.drop_points[0]+Vector2(234 if boss.drop_points[0].x<960 else -234,0)
				&"red_compile":
					goal = boss.compile_starts[1] + boss.compile_dir*256 + boss.compile_dir.orthogonal()*114 + Vector2(0,24)
		if boss.state == BossController.State.FIX:
			if skip_last and missed < 0 and boss.phase == 2 and boss.hp <= 1500:
				missed = boss.current_action_id
				print("Missed FIX at ",game.session.get_elapsed_time()," collected so far=",game.fixes)
			if missed != boss.current_action_id:
				goal = boss.fix_position
		var diff := goal - player.position
		press(&"move_up", diff.y < -9.0)
		press(&"move_down", diff.y > 9.0)
		press(&"move_left", diff.x < -9.0)
		press(&"move_right", diff.x > 9.0)
		press(&"dodge",dodge)
		press(&"parry",parry)
		var flee := defending and id in [&"red_shift", &"mic_shockwave", &"error_zone", &"matrix_cross", &"data_drop"]
		var opening := not cautious or i % 96 > 32
		press(&"attack",opening and delta.length()<264 and not dodge and not flee and id!=&"red_compile" and boss.state!=BossController.State.TRANSITION)
		await tick()
	for action in held.keys():
		press(action,false)
	await tick()
	print("End state=",game.session.state," boss=",boss.hp," player=",player.hp," parries=",game.parries," time=",game.session.get_elapsed_time())
	check(saw_rush,"faced moving boss")
	check(not skip_last or missed >= 0,"deliberately passed one late key")
	check(saw_transition,"entered AI room by attacking")
	check(not saw_exam,"no last question in this edition")
	check(game.parries>0,"right mouse reflected code")
	print("last question took ",snappedf(exam_time,0.1)," s")
	print("FIX collected=",game.fixes)
	check(game.fixes>0,"walked to an actual key")
	check(game.session.state==GameSession.State.VICTORY,"won with mapped inputs")
	await see_ending()
	if demo:
		for i in 165:
			await tick()
	await tap(&"restart")
	check(player.hp==100 and boss.phase==1 and game.session.is_playing(),"restart after victory")
	print("INPUT PLAYTHROUGH failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))

func click_at(point: Vector2) -> void:
	var button: InputEventMouseButton = InputMap.action_get_events("attack")[0].duplicate()
	button.position = root.get_final_transform() * point
	button.pressed = true
	Input.parse_input_event(button)
	var release: InputEventMouseButton = button.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await tick()
	await tick()
	await tick()
	await tick()

func test_controls() -> void:
	await click_at(Vector2(960, 490))
	check(game.session.state == GameSession.State.READY, "background click keeps instructions visible")
	await click_at(game.hud.START_BUTTON.get_center())
	check(game.session.is_playing() and player.next_attack_action_id == 1000, "button starts without an attack")
	await tap(&"pause_round")
	await tap(&"return_to_title")
	check(game.session.state == GameSession.State.READY and not game.paused, "pause to title")
	check(player.is_physics_processing() and boss.is_physics_processing(), "return restores physics")
	await tap(&"restart")
	check(game.session.is_playing(),"Enter starts")
	await tap(&"pause_round")
	check(game.paused,"Escape pauses")
	await tap(&"pause_round")
	check(not game.paused,"Escape resumes")
	await tap(&"toggle_audio")
	check(game.muted,"M mutes")
	await tap(&"toggle_audio")
	check(not game.muted,"M restores sound")
	check(game.prologue_left > 0,"the prologue plays first")
	for i in 20:
		await tick()
	await tap(&"restart")
	check(game.intro_left > 0 and not player.controls_enabled and game.session.remaining_time==180,"intro locks combat at 3:00")
	while game.intro_left>0:
		await tick()
	# A short click can begin and end within one physics tick.
	press(&"attack",true)
	press(&"attack",false)
	await tick()
	await tick()
	check(player.state == PlayerController.State.ATTACK,"short left click starts an attack")
	press(&"move_up",true)
	await tick()
	await tap(&"dodge")
	check(player.state == PlayerController.State.DASH,"Space dashes")
	for i in 11:
		await tick()
	press(&"move_up",false)
	check(player.position.y < game.PLAYER_SPAWN.y-250,"W and dash advance")
	# Stand still for one round. Observe a real failure and retry from the result.
	for i in 900:
		if not game.session.is_playing():
			break
		await tick()
	check(game.session.state==GameSession.State.DEFEAT,"unprotected player loses")
	await see_ending()
	print("No defense: hp=",player.hp," hits=",game.hits," t=",game.session.get_elapsed_time())
	await tap(&"return_to_title")
	check(game.session.state == GameSession.State.READY and game.hits == 0, "result to title for next visitor")
	await tap(&"restart")
	for i in 1900:
		if not game.session.is_playing():
			break
		await tick()
	await see_ending()
	check(game.session.state == GameSession.State.DEFEAT, "second defeat")
	await click_at(game.hud.RETRY_BUTTON.get_center())
	check(game.session.is_playing() and player.next_attack_action_id == 1000, "click retry")
	for i in 900:
		if not game.session.is_playing():
			break
		await tick()
	await see_ending()
	check(game.session.state == GameSession.State.DEFEAT, "third defeat")
	press(&"attack",true)
	await tick()
	await tap(&"restart")
	check(player.next_attack_action_id==1000,"held attack cannot start another round with a swing")
	press(&"attack",false)
	await tick()
	check(player.hp==100 and boss.hp==boss.MAX_HP and game.session.is_playing(),"Enter resets")

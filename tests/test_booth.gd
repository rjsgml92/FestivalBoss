extends SceneTree
## Input routing, timing, reward, and geometry regressions for the three-minute round.
const DT := 1.0/60
var game: Node
var menu: BoothMenu
var boss: BossController
var player: PlayerController
var failed := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",detail)
		failed += 1

func key(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	game._unhandled_input(event)

func point(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	game._unhandled_input(event)

func click(at: Vector2) -> void:
	var event: InputEventMouseButton = InputMap.action_get_events("attack")[0].duplicate()
	event.pressed = true
	event.position = at
	game._unhandled_input(event)

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	preload("res://tests/plain_rules.gd").on(game)
	menu = game.hud.menu
	player = game.player
	boss = game.boss
	menu.persistent = false
	test_menus()
	test_rush()
	test_keys()
	test_rewards()
	test_reflection()
	test_blade()
	test_feedback()
	test_ranking()
	game.queue_free()
	await process_frame
	print("Booth and shift checks ", checks, ", failed ", failed)
	quit(int(failed > 0))

func test_menus() -> void:
	check(InputMap.action_get_events("show_help")[0].physical_keycode == KEY_H, "H opens help")
	check(InputMap.action_get_events("show_settings")[0].physical_keycode == KEY_O, "O opens settings")
	click(menu.HOME_HELP.get_center())
	check(menu.page == menu.Page.HELP, "mouse help")
	key(&"restart")
	check(menu.page == menu.Page.HOME and not game.start_requested, "Enter returns from help")
	key(&"show_settings")
	check(menu.page == menu.Page.OPTIONS, "keyboard opens settings")
	key(&"ui_left")
	check(menu.music == 7 and menu.effects == 8, "keyboard separates music and effects")
	key(&"ui_down")
	key(&"ui_right")
	check(menu.music == 7 and menu.effects == 9, "keyboard effects")
	for i in 10:
		for edge in [0,42]:
			var x := 933 + i*51 + int(edge)
			click(Vector2(x,370))
			check(menu.music == i+1,"music segment " + str(x))
			click(Vector2(x,490))
			check(menu.effects == i+1,"effect segment " + str(x))
	for i in 13:
		click(Vector2(865,370))
	check(menu.music == 0 and game.music_db == game.MUSIC_SILENT_DB, "music off")
	click(Vector2(1509,370))
	point(Vector2(10,10))
	key(&"restart")
	check(menu.music == 1 and not game.start_requested,"background Enter ignored")
	key(&"ui_up")
	check(menu.focus == 4, "up from no selection focuses Back")
	point(Vector2(10,10))
	key(&"ui_down")
	check(menu.focus == 0, "down from no selection focuses music")
	key(&"toggle_audio")
	check(game.muted,"M mutes")
	key(&"toggle_audio")
	check(not game.muted,"M while in options")
	menu.music = 8
	menu.effects = 8
	game.refresh_volume()
	key(&"pause_round")
	key(&"restart")
	key(&"show_settings")
	check(menu.page == menu.Page.HOME and game.start_requested,"one action on start frame")
	game._physics_process(DT)
	check(game.session.is_playing(),"start from home")
	key(&"pause_round")
	click(menu.PAUSE_OPTIONS.get_center())
	check(game.paused and menu.page == menu.Page.OPTIONS,"paused options")
	game._physics_process(9.0)
	check(game.session.remaining_time == 180, "settings freeze clock")
	key(&"pause_round")
	check(game.paused and menu.page == menu.Page.HOME,"escape closes only the page")
	key(&"show_help")
	check(menu.page == menu.Page.HELP and game.paused,"paused help")
	click(menu.BACK.get_center())
	point(menu.PAUSE_TITLE.get_center())
	key(&"restart")
	check(game.session.is_playing() and not game.paused,"mouse hover cannot discard round on Enter")
	game.session.finish_defeat()
	game._physics_process(0.5)
	key(&"restart")
	check(not game.start_requested and game.ending_left > 0.0, "the fall cannot be skipped")
	game._physics_process(0.5)
	key(&"restart")
	check(not game.start_requested and game.ending_left == 0.0, "Enter after the stamp shows the results first")
	point(menu.RESULT_TITLE.get_center())
	key(&"restart")
	check(game.start_requested, "Enter retries in spite of mouse hover")
	game.reset_round()
	game.session.finish_victory()
	game.burst_left = 0.50
	key(&"return_to_title")
	key(&"restart")
	click(game.hud.RETRY_BUTTON.get_center())
	check(not game.start_requested and game.session.state == GameSession.State.VICTORY,"finishing effect gates controls")
	for i in 1200:
		if game.ending_left > 0.0:
			game._physics_process(DT)
	key(&"return_to_title")
	check(game.session.state == GameSession.State.READY,"T after effect")

func stage() -> void:
	game.reset_round()
	boss.apply_damage(boss.PHASE_THRESHOLD, 230)
	player.position = Vector2(960,830)
	boss.force_pattern_for_test(&"red_shift")

func test_rush() -> void:
	stage()
	var r := boss.rush
	var end := r.finish
	var original := r.start
	var aim := r.facing
	player.position = Vector2(560,773)
	for i in 32:
		boss._physics_process(DT)
	check(r.finish == end and r.facing == aim and boss.position == original, "heading locked")
	check(player.hp == 100 and boss.state == boss.State.TELEGRAPH, "fair warning")
	for i in 42:
		boss._physics_process(DT)
	check(player.hp == 100 and boss.state == boss.State.RECOVER and boss.position == end, "step aside and counter")
	check(boss.state_timer >= 0.65 and boss.rush == null, "recovery available")
	stage()
	player.position = boss.rush.start.lerp(boss.rush.finish, 0.5)
	boss._activate_current_pattern()
	for i in 34:
		player._physics_process(DT)
		boss._physics_process(DT)
	check(player.hp == 70 and game.hits == 1, "charge hits once and does not push victim away")
	stage()
	boss._activate_current_pattern()
	for i in 19:
		boss._physics_process(DT)
	check(player.hp == 100 and boss.position == boss.rush.finish, "outside charge, slash still winding up")
	boss._physics_process(DT)
	check(player.hp == 100 and not boss.golden_hit.is_empty(), "the cut leaves a moment for a late parry")
	for i in 7:
		boss._physics_process(DT)
	check(player.hp == 70 and game.hits == 1, "then it lands")
	for i in 12:
		boss._physics_process(DT)
	check(player.hp == 70, "no second hit")
	stage()
	boss._activate_current_pattern()
	for i in 4:
		boss._physics_process(DT)
	key(&"pause_round")
	var before := boss.position
	game._physics_process(1.0)
	check(game.paused and boss.position == before and not boss.is_physics_processing(),"pause during charge")
	game.reset_round()
	check(boss.rush == null and boss.position == game.BOSS_SPAWN and boss.phase == 1,"reset clears moving attack")
	for start in [RedShift.LOW, RedShift.HIGH,Vector2(1586,340), Vector2(334,814),Vector2(960,588)]:
		for target in [player.ARENA_MIN,player.ARENA_MAX,Vector2(1762,244),Vector2(158,960),start]:
			var attack := RedShift.new(start,target,318)
			check(attack.finish == attack.finish.clamp(RedShift.LOW, RedShift.HIGH) and attack.finish.distance_to(start) >= 250,"edge charge")
			check(attack.in_fan(attack.finish + attack.facing*317) and attack.in_fan(attack.finish - attack.facing*317) and attack.in_fan(attack.finish + attack.facing.orthogonal()*317) and not attack.in_fan(attack.finish + attack.facing*319),"360 circle boundary")

func test_keys() -> void:
	for feet in [Vector2(158,244),Vector2(1762,960),Vector2(1762,244),Vector2(158,960),Vector2(543,615),Vector2(1220,800)]:
		game.reset_round()
		boss.apply_damage(boss.PHASE_THRESHOLD, 301)
		player.position = feet
		var x := 320 if feet.x < 960 else -320
		boss.position = (feet + Vector2(x,0)).clamp(RedShift.LOW, RedShift.HIGH)
		boss.force_pattern_for_test(&"red_compile")
		boss._activate_current_pattern()
		boss.state_timer = 0
		boss._update_compile()
		var p := boss.fix_position
		check(p == p.clamp(player.ARENA_MIN, player.ARENA_MAX) and p.distance_to(boss.position) >= 158, "FIX accessible")
		check(p.distance_to(feet)>boss.FIX_RADIUS and p.distance_to(feet)<600,"FIX requires a short walk")

	# Both diagonal alternatives can be under the teacher after a rush near the top wall.
	for x in [400,1520]:
		game.reset_round()
		boss.apply_damage(boss.PHASE_THRESHOLD,302)
		player.position = Vector2(x,244)
		boss.position = Vector2(x+(120 if x<960 else -120),560)
		boss.force_pattern_for_test(&"red_compile")
		boss._activate_current_pattern()
		boss.state_timer = 0
		boss._update_compile()
		check(boss.fix_position.distance_to(boss.position)>=158, "FIX clear of teacher by top wall")
		check(boss.fix_position.distance_to(player.position)<600, "fallback key remains in reach")

func test_rewards() -> void:
	game.reset_round()
	player.apply_damage(50,731)
	player.on_parry_success()
	check(player.hp == 62, "parry heals 12")
	game._on_fix_applied(player.position, boss.FIX_DAMAGE)
	check(player.hp == 87, "FIX heals 25")
	player.restore(25)
	check(player.hp == 100 and game.hud.life == 100, "clamp HP and redraw")
	player.rise_grace = 0.0
	player.apply_damage(100,734)
	check(player.restore(25) == 0 and player.hp == 0, "no revival after defeat")

func test_reflection() -> void:
	for mode in [1,2,3]:
		game.reset_round()
		if mode >= 2:
			boss.apply_damage(boss.PHASE_THRESHOLD, 32)
			while boss.state == BossController.State.TRANSITION:
				game._physics_process(DT)
				player._physics_process(DT)
				boss._physics_process(DT)
			game._physics_process(DT)
		boss.force_pattern_for_test(&"code_transmission")
		if mode == 3:
			check(boss.apply_damage(boss.hp - 40, 33) and boss.hp == 40, "set up last hit after transition")
		var before := boss.hp
		boss._activate_current_pattern()
		var checked_flash := false
		for i in 90:
			if boss.parry_contact_time() <= player.PARRY_WINDOW_DURATION and player.can_start_parry():
				player.trigger_test_parry()
			else:
				player._physics_process(DT)
			boss._physics_process(DT)
			if not checked_flash and boss.volley_parried:
				checked_flash = true
				var ring: Dictionary = game.impact_rings.back()
				check(ring.has("guard") and ring.contact.is_equal_approx(boss.code_projectiles[0].pos), "flash at actual packet contact")
		check(checked_flash, "deflect flash was visible")
		var expected := maxi(0,before - (boss.REFLECT_DAMAGE_NIGHT if mode == 1 else boss.REFLECT_DAMAGE))
		check(game.parries == 1 and player.hp == 100, "one returning packet")
		check(boss.hp == expected, "a return deals 120, or 140 in the AI room")
		check(game.session.is_playing() if mode < 3 else game.session.state == GameSession.State.VICTORY, "returned packet can finish the fight")

func test_blade() -> void:
	game.reset_round()
	player.position = boss.position+Vector2(0,200)
	player.trigger_test_attack(Vector2.DOWN)
	check(game.impact_rings.is_empty() and player.slash_timer > 0, "miss leaves only the trail")
	for i in 3:
		player.trigger_test_attack(Vector2.UP)
		var spark: Dictionary = game.impact_rings.back()
		check(spark.contact.distance_to(boss.get_body_center()) < boss.HURTBOX_RADIUS, "spark on target")
		check(spark.has("accent") == (i==1), "the third swing is the heavy one")
	player.trigger_test_dash()
	check(player.slash_timer == 0, "dash clears slash during follow-through")
	game.reset_round()
	check(game.impact_rings.is_empty() and player.slash_timer == 0 and game.strikes == 0, "fresh FX after restart")

func test_feedback() -> void:
	game.reset_round()
	check(not game.fix_prompt and game.hud.heal_flash==0.0, "reset clears feedback")
	player.apply_damage(8,9901)
	player.restore(25)
	check(game.hud.heal_from==92 and game.hud.heal_flash>0.0, "feedback tracks actual capped heal")
	game.hud.heal_flash = 0.0
	player.restore(25)
	check(game.hud.heal_flash==0.0, "no feedback at full health")
	player.trigger_test_dash(Vector2.RIGHT)
	for tick in 42+game.FREEZE_HURT:
		player._physics_process(DT)
	check(game.hud.dash_flash>0.0 and player.dash_cooldown_timer==0.0, "dash ready fires on cooldown completion")
	game.hud.dash_flash=0.0
	player._physics_process(DT)
	check(game.hud.dash_flash==0.0, "dash ready does not repeat")
	boss.phase=2
	boss.force_pattern_for_test(&"glasses_beam")
	boss._activate_current_pattern()
	game._update_attack_feedback(DT)
	check(not game.beam_traces.is_empty(), "beam leaves non-damaging residue")
	game.reset_round()
	check(game.beam_traces.is_empty(), "retry clears scars")

func test_ranking() -> void:
	game.reset_round(true)
	click(menu.HOME_RANKING.get_center())
	check(menu.page == menu.Page.RANKING and menu.ranking_mode == 0, "ranking button opens time ranking")
	var k3 := InputEventKey.new()
	k3.physical_keycode = KEY_3
	k3.pressed = true
	game._unhandled_input(k3)
	check(menu.ranking_mode == 1, "3 toggles grade+percent ranking")
	game._unhandled_input(k3)
	check(menu.ranking_mode == 0, "3 toggles back to time ranking")
	key(&"pause_round")
	check(menu.page == menu.Page.HOME, "Esc closes ranking page")
	var k9 := InputEventKey.new()
	k9.physical_keycode = KEY_9
	k9.pressed = true
	game._unhandled_input(k9)
	check(menu.page == menu.Page.RESET_CONFIRM and menu.focus == 1, "hidden 9 opens reset confirmation defaulting to No")
	click(menu.RESET_NO.get_center())
	check(menu.page == menu.Page.HOME, "No cancels reset confirmation")

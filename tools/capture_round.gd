extends SceneTree
## Local presentation frames from the real arena. Only this capture tool forces patterns.
var game: Node
var directory := "res://build/screens/"
var boss: BossController
var player: PlayerController

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(directory)
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	boss = game.boss
	player = game.player
	game.set_physics_process(false)
	boss.set_physics_process(false)
	player.set_physics_process(false)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	await snap("title")
	game.reset_round()
	game.intro_left = 0.63
	await snap("opening-cut-in")
	game.reset_round(true)
	game.hud.menu.page = BoothMenu.Page.HELP
	await snap("help")
	game.hud.menu.page = BoothMenu.Page.OPTIONS
	game.hud.menu.focus = 0
	await snap("settings")
	game.reset_round()
	game.session.step(18.3)
	boss.apply_damage(220, 16)
	game.hud.advance(2.9)
	player.position = Vector2(1160,740)
	boss.force_pattern_for_test(&"glasses_beam")
	boss.state_timer *= 0.33
	await snap("beam-warning")
	boss._activate_current_pattern()
	for frame in 10:
		boss._physics_process(1.0/60)
	await snap("beam")
	player.facing = Vector2.DOWN
	await snap("duelist")
	player.facing = Vector2.UP
	boss.force_pattern_for_test(&"code_transmission")
	boss.state_timer = 0.12
	await snap("code-warning")
	boss._activate_current_pattern()
	for frame in 21:
		boss._physics_process(1.0/60)
	await snap("codes")
	for frame in 2:
		boss._physics_process(1.0/60)
	await snap("parry-now")
	var saved_cursor := player.read_cursor
	player.read_cursor = boss.get_body_center
	player.trigger_test_parry()
	for tick in 8:
		boss._physics_process(1.0/60)
		player._physics_process(1.0/60)
		game._physics_process(1.0/60)
	if not boss.volley_parried:
		push_error("Parry was not triggered")
	await snap("reflect")
	player.read_cursor = saved_cursor
	game.impact_rings.clear()
	player.reset_for_round(Vector2(1160,740))
	boss.force_pattern_for_test(&"code_transmission")
	boss._activate_current_pattern()
	for frame in 19:
		boss._physics_process(1.0/60)
	player.trigger_test_dash(Vector2.LEFT)
	for tick in 6:
		player._physics_process(1.0/60)
	await snap("dash-no-prompt")
	player.reset_for_round(Vector2(1160,740))
	boss.force_pattern_for_test(&"error_zone")
	for frame in 29:
		boss._physics_process(1.0/60)
	player.position = Vector2(790,760)
	await snap("error")
	boss.force_pattern_for_test(&"mic_shockwave")
	boss.state_timer *= 0.45
	await snap("wave")
	player.position = Vector2(960,248)
	await snap("behind")
	player.position = Vector2(960,656)
	boss.force_pattern_for_test(&"red_compile")
	boss.hp = boss.PHASE_THRESHOLD+200
	boss._activate_current_pattern()
	boss.state_timer = 0
	boss._update_compile()
	boss._collect_fix()
	for elapsed: float in [0.35,1.50,2.40,3.59,4.24,4.68]:
		boss.state_timer = boss.TRANSITION_TIME-elapsed
		game.burst_left = maxf(0.0,game.BURST_DURATION-elapsed)
		await snap("domain-%03d" % roundi(elapsed*100))
	await snap("transition")
	while boss.state == BossController.State.TRANSITION:
		boss._physics_process(1.0/60)
	boss.state_timer *= 0.6
	player.position += Vector2(252,-232)
	game.hud.advance(4.0)
	await snap("cross")
	boss.force_pattern_for_test(&"data_drop")
	boss.state_timer *= 0.51
	await snap("drop")
	player.position = boss.position + Vector2(120,189)
	player.trigger_test_attack(Vector2.UP)
	player.slash_timer -= 3.0/60
	game.impact_rings.back().t = 0.13
	await snap("counter")
	game.impact_rings.clear()
	player.slash_timer = 0
	boss.hurt_flash_timer = 0
	player.position = Vector2(1245,760)
	boss.force_pattern_for_test(&"red_shift")
	boss.state_timer = 0.28
	player.position = Vector2(810,723)
	await snap("rush-mark")
	boss._activate_current_pattern()
	for frame in 13:
		boss._physics_process(1.0/60)
	await snap("rush")
	for frame in 36:
		boss._physics_process(1.0/60)
	await snap("cut")
	for frame in 4:
		boss._physics_process(1.0/60)
	await snap("cut-end")
	boss.apply_damage(boss.hp,18)
	await snap("win")
	game.reset_round()
	game.session.step(36.8)
	boss.apply_damage(1580,191)
	game._on_boss_damage_player_requested(100,812,&"glasses_beam")
	await snap("defeat")
	game.reset_round()
	game.session.step(180)
	await snap("timeout")
	game.reset_round()
	game.session.step(7.2)
	boss.apply_damage(200,915)
	player.position = Vector2(960,805)
	boss.force_pattern_for_test(&"red_compile")
	game.hud.advance(3)
	for frame in 52:
		boss._physics_process(1.0/60)
	await snap("typing")
	player.position += Vector2(112,0)
	for frame in 40:
		boss._physics_process(1.0/60)
	await snap("compile")
	for frame in 45:
		boss._physics_process(1.0/60)
	await snap("compile-clear")
	for frame in 28:
		boss._physics_process(1.0/60)
	await snap("fix")
	player.position = boss.fix_position
	boss._physics_process(1.0/60)
	game._physics_process(0.19)
	await snap("burst")
	game.reset_round()
	game._set_paused(true)
	await snap("pause")
	game._set_paused(false)
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.trigger_test_attack(Vector2.UP)
	player.trigger_test_attack(Vector2.UP)
	await snap("aim-help")
	game.reset_round()
	player.position = Vector2(1440,795)
	boss.force_pattern_for_test(&"glasses_beam")
	boss.state_timer *= 0.45
	# Extra floor layer only for the A/B camera comparison.
	var b := load("res://scenes/boss/boss.tscn").instantiate() as BossController
	game.add_child(b)
	b.set_target_player(player)
	b.set_physics_process(false)
	b.hide()
	b.force_pattern_for_test(&"error_zone")
	b.error_zones[0].timer = 0.38
	game.floor_hazards.draw.connect(func(): SignalFX.floor_marks(game.floor_hazards,b))
	await snap("A-fixed")
	root.canvas_transform = Transform2D(0,Vector2(-340,-172)).scaled_local(Vector2(1.25,1.25))
	await snap("B-zoom")
	root.canvas_transform = Transform2D.IDENTITY
	root.mode = Window.MODE_FULLSCREEN
	await snap("FHD")
	# Give the audio thread time to release voices from the staged scene changes.
	game.reset_round(true)
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	await process_frame
	quit()

func snap(label: String) -> void:
	game._physics_process(0.0)
	player.queue_redraw()
	boss.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	print(label, " ",picture.get_size())
	picture.save_png(directory+label+".png")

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
	player.trigger_test_dash(Vector2.LEFT)
	await snap("dash-no-prompt")
	player.reset_for_round(player.position)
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
	boss.apply_damage(280,17)
	boss.state_timer *= 0.53
	player.position = Vector2(960,551)
	await snap("transition")
	for frame in 55:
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
	await snap("counter")
	boss.apply_damage(480,18)
	await snap("win")
	game.reset_round()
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

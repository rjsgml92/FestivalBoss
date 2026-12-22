extends "res://tools/snap_hud.gd"
## Title, settings, the slow parry lesson, both endings and both results.
## Usage: godot --script tools/snap_festival.gd
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var player: PlayerController = game.player
	var boss: BossController = game.boss
	await frames(20)
	await snap("fest-title")
	game.hud.menu.page = BoothMenu.Page.OPTIONS
	await frames(4)
	await snap("fest-options")
	game.reset_round()
	player.position = Vector2(960, 780)
	boss.force_pattern_for_test(&"code_transmission")
	while boss.parry_contact_time() > 0.2:
		await physics_frame
	await snap("fest-lesson")
	while boss.parry_contact_time() > 0.09:
		await physics_frame
	await snap("fest-lesson-now")
	game.reset_round()
	boss.apply_damage(1400, 1)
	game._on_boss_damage_player_requested(1000, 5, &"red_compile")
	await frames(35)
	await snap("fest-fall")
	await frames(50)
	await snap("fest-retry-stamp")
	await frames(60)
	await snap("fest-results-lose1")
	game.reset_round()
	boss.apply_damage(9999, 2)
	while boss.state == BossController.State.TRANSITION:
		await physics_frame
	await frames(28)
	boss.apply_damage(900, 3)
	game._on_boss_damage_player_requested(1000, 6, &"red_shift")
	await frames(140)
	await snap("fest-results-lose2")
	game.reset_round()
	boss.apply_damage(9999, 2)
	while boss.state == BossController.State.TRANSITION:
		await physics_frame
	await frames(4)
	boss.apply_damage(9999, 4)
	await frames(70)
	await snap("fest-slump")
	await frames(60)
	await snap("fest-pass-stamp")
	await frames(90)
	await snap("fest-results-win")
	quit(0)

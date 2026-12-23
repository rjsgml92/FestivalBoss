extends "res://tools/snap_25d.gd"
## Film strips of the teacher's gesture for every attack: one frame every STEP ticks.
## Usage: godot --windowed --script tools/snap_cast.gd   -> build/look25d/cast-<attack>.png
const CROP := Vector2i(330, 350)
const COLS := 8
const SHOTS := 24
const STEP := 5
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	for id: StringName in [&"glasses_beam", &"error_zone", &"code_transmission", &"mic_shockwave", &"red_compile", &"matrix_cross", &"data_drop", &"red_shift"]:
		game.reset_round()
		game.dev_safe = true
		if id in [&"matrix_cross", &"data_drop", &"red_shift"]:
			game.boss.resume_ai_room()
		await frames(14)
		game.boss.position = Vector2(960, 560)
		game.player.position = Vector2(1240, 860)
		game.boss.force_pattern_for_test(id)
		var sheet := Image.create(CROP.x * COLS, CROP.y * SHOTS / COLS, false, Image.FORMAT_RGBA8)
		for k in SHOTS:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var c := Vector2i(game.hud._screen(game.boss.position))
			sheet.blit_rect(img, Rect2i(c - Vector2i(165, 270), CROP), Vector2i(k % COLS * CROP.x, k / COLS * CROP.y))
			for i in STEP:
				await physics_frame
		sheet.save_png(ProjectSettings.globalize_path(out + "cast-%s.png" % id))
	quit(0)

extends SceneTree
## Photosensitivity probe (docs/boss-plan-round3.md 4.11): plays the brightest moments on
## screen, samples the finished picture every frame and counts general flashes the WCAG 2.3.1
## way: opposing swings of relative luminance of at least 0.1 with the darker side under 0.8,
## over at least a quarter of the picture's cells. Run windowed. Pass --calm for reduced flashing.
## The picture is averaged down in halves to cells of 32 px, so a shaking edge is not a flash.
const HALVINGS := 5
var game: Node

func _initialize() -> void:
	run.call_deferred()

func sample() -> PackedFloat32Array:
	var img := root.get_texture().get_image()
	for i in HALVINGS:
		img.shrink_x2()
	var out := PackedFloat32Array()
	for y in img.get_height():
		for x in img.get_width():
			out.append(img.get_pixel(x, y).srgb_to_linear().get_luminance())
	return out

## Most flashes in any second: per cell, count opposing swings; a flash is a pair of them.
func worst(frames: Array, times: PackedFloat64Array) -> int:
	var swings: Array[PackedFloat64Array] = []
	for c in frames[0].size():
		var turns := PackedFloat64Array()
		var low: float = frames[0][c]
		var high := low
		var heading := 0
		for i in frames.size():
			var v: float = frames[i][c]
			low = minf(low, v)
			high = maxf(high, v)
			if heading <= 0 and v - low >= 0.1 and low < 0.8:
				turns.append(times[i]); heading = 1; high = v; low = v
			elif heading >= 0 and high - v >= 0.1 and v < 0.8:
				turns.append(times[i]); heading = -1; high = v; low = v
			elif heading > 0: low = v if v >= high else low
			elif heading < 0: high = v if v <= low else high
		swings.append(turns)
	var best := 0
	for start in times:
		var counts: Array[int] = []
		for turns in swings:
			var n := 0
			for t in turns:
				if t >= start and t < start + 1.0:
					n += 1
			counts.append(n / 2)
		counts.sort()
		best = maxi(best, counts[counts.size() * 3 / 4])
	return best

func watch(label: String, seconds: float, each: Callable = Callable()) -> void:
	var frames: Array = []
	var times := PackedFloat64Array()
	var begin := Time.get_ticks_usec()
	while Time.get_ticks_usec() - begin < seconds * 1000000.0:
		await RenderingServer.frame_post_draw
		frames.append(sample())
		times.append((Time.get_ticks_usec() - begin) / 1000000.0)
		if each.is_valid():
			each.call()
		await process_frame
	print("%-22s frames=%d  flashes in the worst second=%d  (limit 3)" % [label, frames.size(), worst(frames, times)])

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	game.set_mode(3 if OS.get_cmdline_user_args().has("--wild") else 2)
	if OS.get_cmdline_user_args().has("--calm"):
		game.hud.menu.calm = true
		game.refresh_comfort()
	for i in 60:
		await process_frame
	if OS.get_cmdline_user_args().has("--clash"):
		await clash()
		quit(0)
		return
	game.start_requested = true
	await watch("story and opening", 17.0)
	game.reset_round()
	var player: PlayerController = game.player
	for p in [&"glasses_beam", &"error_zone", &"mic_shockwave", &"red_compile"]:
		game.reset_round()
		game.boss.force_pattern_for_test(p)
		await watch(String(p), 2.2)
	game.reset_round()
	player.position = game.boss.position + Vector2(0, 170)
	await watch("attack combo", 3.0, func(): if player.attack_cooldown_timer <= 0.0 and player.state == PlayerController.State.MOVE: player.trigger_test_attack(Vector2.UP))
	game.boss.apply_damage(game.boss.MAX_HP, 90001)
	await watch("domain expansion", 6.2)
	# Repeated, because where the two stand changes how much of the picture lights up.
	for round in 1 if OS.get_cmdline_user_args().has("--quick") else 5:
		for p in [&"matrix_cross", &"red_shift", &"data_drop", &"glasses_beam", &"error_zone", &"red_compile", &"mic_shockwave"]:
			if player.state == PlayerController.State.DEFEATED:
				game.reset_round()
				game.boss.phase = 2
				game.boss.hp = game.boss.PHASE_THRESHOLD
			player.restore(100)
			game.boss.force_pattern_for_test(p)
			await watch("AI room " + p, 2.4)
	# Counters back to back, faster than the teacher ever attacks.
	for p in [&"red_shift", &"mic_shockwave", &"red_compile"]:
		player.stand_up()
		player.state = PlayerController.State.MOVE
		player.restore(100)
		player.position = game.boss.position + Vector2(0, 220)
		game.boss.force_pattern_for_test(p)
		await watch("turned back: " + p, 2.4, func(): if game.boss.parry_contact_time() <= 0.09 and player.can_start_parry(): player.trigger_test_parry())
	game.boss.apply_damage(game.boss.MAX_HP, 90002)
	await watch("kill, dawn, stamp", 18.0)
	await clash()
	quit(0)

func clash() -> void:
	game.reset_round()
	game.boss.resume_ai_room()
	game.boss.hp = 1
	game.boss.last_stand = 3
	game.boss.last_stand_survived.emit()
	# Pressing just hard enough to stay near the middle, where the light is strongest.
	await watch("beam clash", 6.0, func(): if game.clash_age > Clash.RUN and game.clash_push < 0.55 and game.clash_age < 5.0: game.clash_press())

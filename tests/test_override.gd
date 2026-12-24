extends SceneTree
## The AI room's stronger attacks: they are wider and faster than the night lab's, and every
## one can still be escaped by moving and dashing after a human reaction time.
const DT := 1.0 / 60.0
const REACTION := 15
const TRIES := 400
const STARTS := [Vector2(960, 640), Vector2(960, 900), Vector2(420, 640), Vector2(1500, 640), Vector2(200, 930), Vector2(1720, 300), Vector2(960, 480), Vector2(1200, 420)]
const MOVES := [&"move_left", &"move_right", &"move_up", &"move_down"]
var checks := 0
var failures := 0
var game: Node
var boss: BossController
var player: PlayerController
var ran := false
var rng := RandomNumberGenerator.new()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)

func _initialize() -> void:
	game = (load("res://arena.tscn") as PackedScene).instantiate()
	root.add_child(game)

func step(frames: int) -> void:
	for i in frames:
		game._physics_process(DT)
		boss._physics_process(DT)
		player._physics_process(DT)

func steer(dir: Vector2) -> void:
	for i in 4:
		var on: bool = [dir.x < -0.4, dir.x > 0.4, dir.y < -0.4, dir.y > 0.4][i]
		if on: Input.action_press(MOVES[i])
		else: Input.action_release(MOVES[i])

## Fresh AI room, attack announced, student at `from`.
func begin(id: StringName, from: Vector2) -> void:
	game.reset_round()
	boss.phase = 2
	boss.hp = boss.PHASE_THRESHOLD
	player.position = from
	boss.force_pattern_for_test(id)

func survives(id: StringName, from: Vector2) -> bool:
	begin(id, from)
	steer(Vector2.ZERO)
	var ticks := 0
	var dir := Vector2.ZERO
	while boss.state in [BossController.State.TELEGRAPH, BossController.State.ACTIVE] and ticks < 400:
		if ticks >= REACTION and (ticks - REACTION) % 12 == 0:
			if ticks == REACTION or rng.randf() < 0.45:
				dir = Vector2.from_angle(rng.randi_range(0, 7) * PI / 4.0)
			steer(dir)
		if ticks > REACTION and player.dash_cooldown_timer <= 0.0 and player.state == PlayerController.State.MOVE and rng.randf() < 0.07:
			player.trigger_test_dash(dir)
		step(1)
		ticks += 1
		if player.hp < 100:
			return false
	return true

func _process(_delta: float) -> bool:
	if ran:
		return true
	ran = true
	boss = game.boss
	player = game.player
	preload("res://tests/plain_rules.gd").on(game)
	rng.seed = 7
	for id: StringName in [&"glasses_beam", &"code_transmission", &"red_compile", &"error_zone", &"mic_shockwave", &"matrix_cross", &"red_shift", &"data_drop"]:
		var tries_needed := []
		for from: Vector2 in STARTS:
			var found := -1
			for i in TRIES:
				if survives(id, from):
					found = i + 1
					break
			tries_needed.append(found)
			check(found > 0, "%s can be escaped from %s" % [id, from])
		print("%-18s random tries until one escaped, per start: %s" % [id, tries_needed])
	steer(Vector2.ZERO)
	stronger()
	roar()
	print("Override checks %d, failed %d" % [checks, failures])
	quit(int(failures > 0))
	return true

## From right beside the teacher, one dash and nothing else gets out of the roar.
func roar() -> void:
	for i in 8:
		var out := Vector2.from_angle(i * TAU / 8.0)
		for wait in [REACTION, 26, 36]:
			begin(&"mic_shockwave", Vector2(960, 344) + out * 100.0)
			player.position = player.position.clamp(player.ARENA_MIN, player.ARENA_MAX)
			step(wait)
			# With the wall behind, along it.
			player.trigger_test_dash(out if out.y > -0.1 else Vector2(1.0 if out.x >= 0.0 else -1.0, 0.0))
			while boss.state != BossController.State.RECOVER:
				step(1)
			check(player.hp == 100, "one dash escapes the roar (side %d, after %d ticks)" % [i, wait])
	begin(&"mic_shockwave", Vector2(960, 500))
	while boss.state != BossController.State.RECOVER:
		step(1)
	check(player.hp == 75, "standing still is hit")

func stronger() -> void:
	var from := Vector2(960, 700)
	begin(&"glasses_beam", from)
	check(is_equal_approx(boss.state_duration, 0.62 * boss.AI_TELL * boss.ai_ease), "warnings are shorter in the AI room")
	check(absf(boss.beam_end_angle - boss.beam_start_angle) > deg_to_rad(139.0), "a wider sweep")
	player.position = Vector2(158, 244)
	var start := boss.beam_start_angle
	var passes := 0
	var was_lit := false
	while boss.state != BossController.State.RECOVER:
		step(1)
		var lit := boss.state == BossController.State.ACTIVE and boss.beam_lit
		passes += int(lit and not was_lit)
		was_lit = lit
	check(passes == 2 and is_equal_approx(boss.beam_end_angle, start), "there and back again")
	begin(&"glasses_beam", from)
	while boss.state != BossController.State.RECOVER:
		step(1)
	check(game.hits == 1, "both sweeps together hit once")
	begin(&"code_transmission", from)
	boss._activate_current_pattern()
	check(boss.code_projectiles.size() == 11 and is_equal_approx(boss.code_projectiles[0].vel.length(), 1450.0), "eleven faster packets")
	begin(&"red_compile", from)
	check(boss.compile_starts.size() == 5, "five lanes")
	begin(&"error_zone", from)
	step(120)
	check(boss.error_zones_spawned_this_pattern == 5, "five zones")
	begin(&"data_drop", from)
	var landings := [0]
	var count := func(cue: StringName): if cue == &"boss_data_land": landings[0] += 1
	boss.attack_sound.connect(count)
	player.position = Vector2(300, 700)
	while boss.state != BossController.State.TELEGRAPH or boss.get_state_progress() < 0.5: step(1)
	while boss.state != BossController.State.ACTIVE: step(1)
	while boss.state != BossController.State.TELEGRAPH: step(1)
	check(boss.drop_points[0] == player.position, "the second shower aims again")
	while boss.state != BossController.State.RECOVER: step(1)
	boss.attack_sound.disconnect(count)
	check(landings[0] == 2, "two showers")
	game.reset_round()
	boss.force_pattern_for_test(&"red_compile")
	check(boss.compile_starts.size() == 3 and boss.compile_speed() == boss.COMPILE_SPEED, "the night lab is unchanged")

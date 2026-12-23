extends SceneTree
## How hard is a mode for a first visit? Plays rounds like a beginner: notices late, sometimes
## does not notice at all, presses parry early or late, and forgets to keep hitting.
## A rough model, for comparing settings, not a promise about real visitors.
## <engine> --headless --fixed-fps 60 --path . --script tools/novice.gd -- <mode> <rounds> <seed> [level]
## level 0 is a slow beginner, 1 someone who plays action games.
class Beginner extends Autopilot:
	var rng := RandomNumberGenerator.new()
	var level := 0.3
	var action := -1
	var since := 0.0
	var notice := 0.4
	var misses := false
	var slip := 0.0
	var beat := -1.0
	var pressed := false
	var idle := 0.0
	func roll() -> void:
		notice = lerpf(0.55, 0.30, level) + rng.randf() * 0.25
		misses = rng.randf() > lerpf(0.55, 0.90, level)
		slip = rng.randfn(0.0, lerpf(0.13, 0.06, level))
		pressed = false
	func play(delta: float) -> void:
		var boss: BossController = game.boss
		var player: PlayerController = game.player
		if boss.current_action_id != action:
			action = boss.current_action_id
			since = 0.0
			roll()
		since += delta
		idle = maxf(0.0, idle - delta)
		if idle == 0.0 and rng.randf() < 0.006:
			idle = lerpf(0.9, 0.3, level)
		steer()
		var due := boss.parry_contact_time()
		if due > beat + 0.2:
			# The next blow of the same attack: a new try.
			slip = rng.randfn(0.0, lerpf(0.13, 0.06, level))
			pressed = false
		beat = due if due < 5.0 else 5.0
		var danger := boss.state in [BossController.State.TELEGRAPH, BossController.State.ACTIVE]
		if danger and boss.PARRYABLE.has(boss.current_pattern.pattern_id):
			var go := not misses and not pressed and due <= 0.12 + slip and player.can_start_parry()
			pressed = pressed or go
			_hold(&"parry", go)
		if danger and (since < notice or misses):
			# Has not seen it: still walking up and swinging.
			var way := boss.position + Vector2(0, 170 if boss.position.y < 700 else -170) - player.position
			_hold(&"move_up", way.y < -9.0)
			_hold(&"move_down", way.y > 9.0)
			_hold(&"move_left", way.x < -9.0)
			_hold(&"move_right", way.x > 9.0)
			_hold(&"dodge", false)
			_hold(&"attack", player.position.distance_to(boss.position) < 264.0)
		if idle > 0.0:
			_hold(&"attack", false)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game: Node = current_scene
	game.pause_on_focus_loss = false
	game.log_path = ""
	game.set_mode(int(args[0]))
	var wins := 0
	var hurt := {}
	game.player.damaged.connect(func(amount: int, _id: int) -> void:
		var id: StringName = game.boss.current_pattern.pattern_id if game.boss.current_pattern else &"?"
		hurt[id] = hurt.get(id, 0) + amount)
	for i in int(args[1]):
		var bot := Beginner.new(game)
		bot.rng.seed = int(args[2]) * 1000 + i
		bot.level = float(args[3]) if args.size() > 3 else bot.rng.randf()
		game.reset_round()
		var shouts := 0
		while game.session.is_playing():
			bot.play(1.0 / 60.0)
			await physics_frame
		bot.release()
		shouts = game.adrenaline_count
		var won: bool = game.session.state == GameSession.State.VICTORY
		wins += int(won)
		print("round level=%.2f %s t=%.0f phase=%d boss=%d hits=%d parry=%d adr=%d" % [bot.level, "WIN" if won else "lose", game.session.get_elapsed_time(), game.boss.phase, game.boss.hp, game.hits, game.parries, shouts])
		while game.ending_left > 0.0:
			game.advance_ending()
			await physics_frame
	print("RESULT wins ", wins, " of ", args[1], "  ", hurt)
	quit()

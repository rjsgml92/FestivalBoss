extends SceneTree
## Knockdown (docs/25d-round2-spec.md 4): the domain wave throws the student down and they
## stand as the AI room opens; the mic only pushes. Also the knockdown's own fairness rules:
## lockout cap, mashing, invulnerability, wall stop and the teacher's breather.

const DT := 1.0 / 60.0
var failures: Array[String] = []
var checks := 0
var game: Node
var ran := false

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append("FAIL " + label)
		print("FAIL ", label)

func step(frames: int) -> void:
	for i in frames:
		game._physics_process(DT)
		game.player._physics_process(DT)
		game.boss._physics_process(DT)

func _initialize() -> void:
	game = (load("res://arena.tscn") as PackedScene).instantiate()
	root.add_child(game)

func _process(_delta: float) -> bool:
	if ran:
		return true
	ran = true
	preload("res://tests/plain_rules.gd").on(game)
	var player: PlayerController = game.player
	var boss: BossController = game.boss

	# Domain wave: thrown down without damage, standing with control when the AI room opens.
	game.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 300.0)
	boss.apply_damage(boss.PHASE_THRESHOLD, 51)
	var hp := player.hp
	var downed := false
	var lay := false
	var cold := 0
	var from := player.global_position
	var high := 0.0
	for i in ceili(boss.TRANSITION_TIME / DT) + game.FREEZE_DOMAIN + 2:
		step(1)
		downed = downed or player.state == PlayerController.State.DOWN
		lay = lay or player.down_phase() == 3
		cold += 1 if player.down_phase() == 3 else 0
		high = maxf(high, 1.0 if player.down_phase() == 1 else 0.0)
	check(downed and lay, "the domain wave throws the student flat on the floor")
	check(from.distance_to(player.global_position) > 250.0 and high > 0.0, "carried through the air a good way (%.0f px)" % from.distance_to(player.global_position))
	check(cold * DT > 0.4 and cold * DT < 1.0, "out cold for a moment (%.2f s)" % (cold * DT))
	check(player.hp == hp, "the domain wave does no damage")
	# From anywhere in the room there is somewhere to be thrown.
	for at: Vector2 in [Vector2(960, 960), Vector2(170, 950), Vector2(1750, 250), Vector2(960, 440), Vector2(200, 260)]:
		game.reset_round()
		boss.global_position = game.BOSS_SPAWN
		player.global_position = at
		game.domain_from = at
		var to: Vector2 = game._carried_to()
		check(to.distance_to(at) > 230.0 and Geometry2D.get_closest_point_to_segment(boss.global_position, at, to).distance_to(boss.global_position) > 95.0, "room to fly, and not through the teacher (%s)" % at)
	check(player.state != PlayerController.State.DOWN and player.controls_enabled, "standing with control when the AI room opens")

	# The mic only pushes: no knockdown.
	game.reset_round()
	player.global_position = boss.global_position + Vector2(0.0, 160.0)
	boss.force_pattern_for_test(&"mic_shockwave")
	var start := player.global_position
	var fell := false
	for i in 80:
		step(1)
		fell = fell or player.state == PlayerController.State.DOWN
	check(not fell, "the mic shockwave never knocks the student down")
	check(player.hp == 75 and start.distance_to(player.global_position) > 100.0, "the mic still hits once and pushes back")

	# A knockdown: lockout within 0.88 s, the trembling beat, then a blinking grace.
	game.reset_round()
	player.global_position = Vector2(960.0, 600.0)
	start = player.global_position
	player.knock_down(Vector2.DOWN)
	check(player.is_invulnerable() and not player.apply_damage(30, 99001), "nothing hurts a body on the floor")
	var lockout := 0
	var dazed_seen := false
	while player.state == PlayerController.State.DOWN and lockout < 120:
		dazed_seen = dazed_seen or player.down_phase() == 3
		step(1)
		lockout += 1
	check(lockout * DT <= 0.88 + DT * 1.5 and lockout * DT >= 0.80, "control returns in 0.88 s (%.2f s)" % (lockout * DT))
	check(dazed_seen, "the lying, trembling beat is shown")
	var moved := start.distance_to(player.global_position)
	check(moved > 200.0 and moved < 260.0, "thrown back about 240 px (%.0f)" % moved)
	check(player.is_invulnerable() and player.rise_grace > 0.3, "grace after standing")
	step(int(PlayerController.RISE_GRACE / DT) + 2)
	check(not player.is_invulnerable(), "vulnerable again once the grace ends")

	# Mashing shortens the struggle, never below 0.63 s.
	game.reset_round()
	player.global_position = Vector2(960.0, 600.0)
	player.knock_down(Vector2.DOWN)
	var mashed := 0
	while player.state == PlayerController.State.DOWN and mashed < 120:
		Input.action_press(&"move_left" if mashed % 2 == 0 else &"move_right")
		step(1)
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		mashed += 1
	check(mashed * DT >= 0.63 - DT and mashed * DT <= 0.70, "mashing stands up in 0.63 s (%.2f s)" % (mashed * DT))

	# A wall stops the slide on the spot.
	game.reset_round()
	player.global_position = Vector2(PlayerController.ARENA_MIN.x + 60.0, 600.0)
	player.knock_down(Vector2.LEFT)
	step(30)
	check(is_equal_approx(player.global_position.x, PlayerController.ARENA_MIN.x), "slide ends at the wall")

	# The teacher waits: the next attack goes live at least 0.5 s after control returns.
	game.reset_round()
	player.global_position = boss.global_position + Vector2(300.0, 400.0)
	var guard := 0
	while boss.state != BossController.State.RECOVER and guard < 900:
		step(1)
		guard += 1
	player.knock_down(Vector2.RIGHT)
	var returned := -1.0
	var live := -1.0
	var clock := 0.0
	for i in 400:
		step(1)
		clock += DT
		if player.state != PlayerController.State.DOWN and returned < 0.0:
			returned = clock
		if returned >= 0.0 and boss.state == BossController.State.ACTIVE:
			live = clock
			break
	check(returned > 0.0 and live > 0.0, "control returned and a next attack went live")
	check(live - returned >= BossController.DOWN_BREATHER - DT, "next attack lands %.2f s after control returns" % (live - returned))

	print("Knockdown checks ", checks, ", failed ", failures.size())
	quit(1 if failures.size() > 0 else 0)
	return true

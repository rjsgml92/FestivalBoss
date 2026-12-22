extends SceneTree
## Attack geometry, FIX lifetime, one-shot damage and transition cleanup.
var game: Node
var boss: BossController
var player: PlayerController
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func step(ticks: int) -> void:
	for i in ticks:
		boss._physics_process(1.0/60.0)

func start() -> void:
	game.reset_round()
	boss.force_pattern_for_test(&"red_compile")

func spawn_key() -> void:
	start()
	player.position.x += 112
	step(157)
	verify(boss.state==BossController.State.FIX and boss.red_packets.is_empty(),"pulses expire before key")
	verify(player.hp==100 and game.fixes==0, "safe gap, no automatic key")
	verify(boss.fix_position.distance_to(player.position)>boss.FIX_RADIUS, "key requires movement")

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.set_mode(2)
	player = game.player
	boss = game.boss
	start()
	var starts := boss.compile_starts.duplicate()
	verify(starts.size()==3 and boss.compile_dir.is_equal_approx(Vector2.DOWN),"three aimed paths")
	step(60)
	verify(player.hp==100 and boss.red_packets.is_empty(),"no damage while typing")
	step(28)
	verify(boss.red_packets.size()==9,"three salvos")
	verify(boss.hold_ticks>0,"a hit stops the packets too")
	boss.hold_ticks = 0
	var packet: Vector2 = boss.red_packets[1].pos
	player.position.x += 100.0
	step(4)
	verify(boss.compile_starts==starts,"no retarget")
	verify((boss.red_packets[1].pos-packet).is_equal_approx(Vector2.DOWN*4*boss.COMPILE_SPEED/60.0),"straight flight")
	player.position.x -= 100.0
	player.trigger_test_parry()
	step(65)
	verify(player.hp==70 and game.hits==1 and game.parries==0,"red volley grants only one hit and cannot reflect")
	step(170)
	verify(game.fixes==0 and boss.hp==boss.MAX_HP and boss.fix_position==Vector2.ZERO,"key expires without damage")
	spawn_key()
	player.position = boss.fix_position
	step(3)
	verify(boss.hp==boss.MAX_HP-boss.FIX_DAMAGE and boss.state==BossController.State.STUNNED and game.fixes==1,"full FIX damage")
	verify(game.burst_amount==boss.FIX_DAMAGE and game.burst_left>0,"impact feedback")
	start()
	verify(game.fixes==0 and game.burst_left==0 and boss.fix_position==Vector2.ZERO,"reset clears effect and key")
	step(82)
	boss.apply_damage(boss.PHASE_THRESHOLD,2)
	verify(boss.red_packets.is_empty() and boss.compile_starts.is_empty(),"phase cancels flying packets")
	spawn_key()
	boss.apply_damage(boss.PHASE_THRESHOLD-120,3)
	player.position = boss.fix_position
	step(1)
	verify(boss.phase==2 and boss.hp==boss.PHASE_THRESHOLD+120-boss.FIX_DAMAGE and boss.state==BossController.State.TRANSITION,"full key hit across phase")
	verify(game.fixes==1 and boss.fix_position==Vector2.ZERO,"no stale key after switch")
	while boss.state==BossController.State.TRANSITION:
		step(1)
	boss.last_stand = boss.LAST_STAND.size() # already answered
	boss.apply_damage(boss.hp-40,4)
	boss.force_pattern_for_test(&"red_compile")
	step(157+game.FREEZE_HURT)
	player.position = boss.fix_position
	step(2)
	verify(game.session.state==GameSession.State.VICTORY and boss.hp==0 and game.burst_amount==40, "finishing key respects remaining HP")
	game.reset_round()
	verify(game.fixes==0 and boss.hp==boss.MAX_HP and player.hp==100,"restart after finishing key")
	print("Compile and FIX checks ",checks,", failed ",failures)
	game.queue_free()
	await process_frame
	quit(int(failures>0))

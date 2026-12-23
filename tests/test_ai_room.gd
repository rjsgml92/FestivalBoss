extends SceneTree

var game: Node
var boss: BossController
var player: PlayerController
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func verify(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",label)

func step(ticks: int) -> void:
	for i in ticks:
		game._physics_process(1.0/60)
		player._physics_process(1.0/60)
		boss._physics_process(1.0/60)

func enter_phase() -> void:
	game.reset_round()
	boss.force_pattern_for_test(&"code_transmission")
	boss._activate_current_pattern()
	verify(boss.code_projectiles.size()==7,"volley in progress")
	boss.apply_damage(boss.PHASE_THRESHOLD,777)
	verify(boss.phase==2 and boss.state==BossController.State.TRANSITION,"threshold enters once")
	verify(boss.code_projectiles.is_empty() and boss.current_pattern==null,"old hazards gone")
	verify(not boss.apply_damage(20,778) and boss.hp==boss.PHASE_THRESHOLD,"transition protects boss")
	var left: float = game.session.remaining_time
	var before_push := player.position
	step(100)
	verify(player.position==before_push and not player.controls_enabled,"fall and cut-in lock movement")
	while boss.domain_beat() < 4.8:
		step(1)
	verify(player.position.distance_to(before_push)>80 and player.hp==100,"cinematic push deals no damage")
	while boss.state == BossController.State.TRANSITION:
		step(1)
	verify(player.hp==100 and game.session.remaining_time > left-0.06,"clock waits and player safe during swap")
	verify(boss.state==BossController.State.IDLE and boss.current_pattern==null,"a breather before the first AI attack")
	step(ceili(boss.OVERRIDE_BREATHER*60.0))
	verify(player.controls_enabled,"controls return before first active attack")
	verify(boss.current_pattern.pattern_id==&"matrix_cross" and boss.state==BossController.State.TELEGRAPH,"predictable first attack")
	verify(boss.cross_lanes.size()==2 and boss.cross_lanes[0].has_point(player.position) and boss.cross_lanes[1].has_point(player.position),"cross aims at feet")

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	preload("res://tests/plain_rules.gd").on(game)
	boss = game.boss
	player = game.player
	step(360)
	verify(game.session.remaining_time==180 and not player.controls_enabled,"title holds round")
	enter_phase()
	step(50)
	verify(player.hp==100,"no telegraph damage")
	step(38)
	verify(player.hp==70,"one cross hit at intersection")
	verify(boss.cross_lanes.is_empty(),"cross removed")
	step(50+game.FREEZE_HURT)
	verify(boss.current_pattern.pattern_id==&"combo_slash","blade after cross")
	enter_phase()
	player.position -= Vector2(225,225)
	step(90)
	verify(player.hp==100,"diagonal escape")
	boss.force_pattern_for_test(&"data_drop")
	var mark := boss.drop_points[0]
	verify(mark==player.position and boss.drop_points.size()>1,"falling core marks")
	player.position = mark+Vector2(0,200)
	step(79)
	verify(player.hp==100,"outside radius safe")
	boss.force_pattern_for_test(&"data_drop")
	step(79)
	verify(player.hp==65,"one impact over active ticks")
	boss.force_pattern_for_test(&"error_zone")
	verify(boss.error_zones.size()==1,"error visible")
	boss.apply_damage(boss.PHASE_THRESHOLD,7000)
	verify(game.session.state==GameSession.State.VICTORY and boss.error_zones.is_empty(),"win clears pending error")
	for i in 10:
		game.reset_round()
		verify(player.hp==100 and boss.hp==boss.MAX_HP and boss.phase==1 and game.session.remaining_time==180,"reset health, phase and time")
		verify(game.parries==0 and game.hits==0 and game.impact_rings.is_empty() and player.afterimages.is_empty() and player.hit_action_ids.is_empty() and boss.hit_action_ids.is_empty(),"reset actions")
		verify(boss.code_projectiles.is_empty() and boss.error_zones.is_empty() and boss.drop_points.is_empty() and boss.cross_lanes.is_empty(),"reset hazards")
		boss.force_pattern_for_test(&"error_zone")
		boss.apply_damage(boss.PHASE_THRESHOLD,1)
		verify(boss.error_zones.is_empty() and boss.error_zones_remaining==0,"transition clears staggered attacks")
		game._on_boss_damage_player_requested(100,998,&"glasses_beam")
		verify(game.session.state==GameSession.State.DEFEAT and game.hits==1,"defeat registered")
	game.reset_round()
	boss.set_active_enabled(false)
	game._set_paused(true)
	game._physics_process(1.0)
	verify(game.session.remaining_time==180,"pause stops time")
	game._set_paused(false)
	step(10799)
	verify(game.session.is_playing(),"not one tick early")
	step(1)
	verify(game.session.state==GameSession.State.DEFEAT and game.session.remaining_time==0 and game.hud.seconds==0,"timeout on tick 10800")
	game.reset_round()
	player.position = PlayerController.ARENA_MIN
	player.trigger_test_dash(Vector2(-1,-1))
	step(12)
	verify(player.position==PlayerController.ARENA_MIN,"upper left desks not walkable")
	player.position = PlayerController.ARENA_MAX
	player.trigger_test_dash(Vector2(1,1))
	step(12)
	verify(player.position==PlayerController.ARENA_MAX,"lower right HUD clear")
	game.reset_round()
	player.trigger_test_parry()
	step(10)
	verify(not player.is_parrying() and player.parry_cooldown_timer > 0,"early parry expires")
	game.queue_free()
	await process_frame
	print("AI room and round checks ", checks, ", failed ",failures)
	quit(1 if failures else 0)

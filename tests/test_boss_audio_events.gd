extends SceneTree

const DT := 1.0 / 60.0
var failures := 0
var checks := 0
var clock := 0
var events: Dictionary = {}
var game: Node
var boss: BossController

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func track(cue: StringName) -> void:
	if not events.has(cue):
		events[cue] = []
	events[cue].append(clock)

func prepare(id: StringName) -> void:
	game.reset_round()
	game.player.position = Vector2(1244, 714)
	game.player.state = PlayerController.State.DASH
	game.player.state_timer = 0.14
	boss.phase = 2
	events.clear()
	clock = 0
	boss.force_pattern_for_test(id)
	boss._activate_current_pattern()

func step(ticks: int) -> void:
	for i in ticks:
		clock += 1
		boss._physics_process(DT)

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	preload("res://tests/plain_rules.gd").on(game)
	boss = game.boss
	boss.attack_sound.connect(track)
	boss.cut_started.connect(func(): track(&"cut"))
	for pair: Array in [
		[&"mic_shockwave",&"boss_mic_impact"],
		[&"matrix_cross",&"boss_cross_ignite"],
		[&"data_drop",&"boss_data_land"],
		[&"code_transmission",&"boss_gold_launch"],
	]:
		prepare(pair[0])
		step(12)
		verify(events.get(pair[1],[]) == [0], "one sound at activation for "+str(pair[0]))
		verify(game.player.hp == 100, "sound while attack is dodged")
	prepare(&"glasses_beam")
	step(31)
	verify(not boss.beam_lit and events.get(&"boss_lens_reprime",[])==[30],"beam recharge starts once with the dark gap")
	step(29)
	verify(boss.beam_lit and events.get(&"boss_lens_launch",[])==[60],"returning beam relights at the second launch")
	prepare(&"red_compile")
	step(66)
	var shots: Array = events.get(&"boss_compile_shot",[])
	verify(shots.size()==4,"four compile shots in the AI room")
	if shots.size()==4:
		verify(shots[0]==0 and absi(shots[1]-9)<=1 and absi(shots[2]-18)<=1 and absi(shots[3]-27)<=1,"compile timing every 150 ms")
	prepare(&"error_zone")
	step(180)
	verify(events.get(&"boss_error_arm",[]).size()==5,"five error marks")
	verify(events.get(&"boss_error_ignite",[]).size()==5,"one ignition per scheduled zone")
	prepare(&"red_shift")
	step(53)
	verify(events.get(&"boss_rush_drive",[])==[0],"rush starts with movement")
	var plants: Array = events.get(&"boss_rush_plant",[])
	var cuts: Array = events.get(&"cut",[])
	verify(plants.size()==1 and cuts.size()==1,"one plant and one cut")
	if plants.size()==1 and cuts.size()==1:
		verify(plants[0]<cuts[0],"plant precedes cut")
	prepare(&"red_compile")
	game.reset_round(true)
	events.clear()
	step(9)
	verify(events.is_empty(),"discard pending cue events on restart")
	print("Boss audio event checks ",checks,", failed ",failures)
	game.queue_free()
	await process_frame
	quit(int(failures>0))

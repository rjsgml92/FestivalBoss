extends Node2D

const INTRO_DURATION := 9.1
## The night exam starts as the teacher stands there: four bars, so that the fight starts as
## its first full section does.
const INTRO_MUSIC := 7.5
## Pressing Enter or clicking during the opening jumps to its last beat.
const INTRO_SKIP_TO := 0.45
const SKIP_GUARD := 0.25
## On the beat clock (boss.domain_beat); DOMAIN_WAVE is the same moment in real seconds.
const DOMAIN_PULSE := 3.94
const DOMAIN_WAVE := 4.9
const DOMAIN_SPEED := 1520.0
## How far the wave carries the student.
const DOMAIN_CARRY := 360.0
const Cinematic := preload("res://scenes/arena/cinematic.gd")
const Stage25D := preload("res://scenes/stage25d/stage_25d.gd")
var stage: Node
var intro_left := 0.0
var domain_pushed := false
var domain_arrival := 0.0
var domain_charged := false
var domain_held := false
var domain_frozen := false
var domain_from := Vector2.ZERO
var domain_to := Vector2.ZERO

const PLAYER_SPAWN := Vector2(960.0, 828.0)
const BOSS_SPAWN := Vector2(960.0, 344.0)
const SWINGS := [&"swing",&"swing_2",&"swing_3"]
const STRIKES := [&"strike",&"strike_2",&"strike_3"]
const CUES := {
	&"boss_lens_prime": preload("res://assets/audio/boss_lens_prime.wav"),
	&"boss_lens_launch": preload("res://assets/audio/boss_lens_launch.wav"),
	&"boss_lens_body": preload("res://assets/audio/boss_lens_body.wav"),
	&"boss_lens_reprime": preload("res://assets/audio/boss_lens_reprime.wav"),
	&"boss_lens_release": preload("res://assets/audio/boss_lens_release.wav"),
	&"boss_rush_drive": preload("res://assets/audio/boss_rush_drive.wav"),
	&"boss_rush_plant": preload("res://assets/audio/boss_rush_plant.wav"),
	&"boss_rush_slice": preload("res://assets/audio/boss_rush_slice.wav"),
	&"boss_gold_launch": preload("res://assets/audio/boss_gold_launch.wav"),
	&"boss_compile_shot": preload("res://assets/audio/boss_compile_shot.wav"),
	&"boss_error_arm": preload("res://assets/audio/boss_error_arm.wav"),
	&"boss_error_ignite": preload("res://assets/audio/boss_error_ignite.wav"),
	&"boss_mic_impact": preload("res://assets/audio/boss_mic_impact.wav"),
	&"boss_cross_ignite": preload("res://assets/audio/boss_cross_ignite.wav"),
	&"boss_data_land": preload("res://assets/audio/boss_data_land.wav"),
	&"boss_reflect_arrival": preload("res://assets/audio/boss_reflect_arrival.wav"),
	&"student_hit_heavy": preload("res://assets/audio/student_hit_heavy.wav"),
	&"dash_step": preload("res://assets/audio/dash_step.wav"),
	&"permission_ok": preload("res://assets/audio/permission_ok.wav"),
	&"chime": preload("res://assets/audio/chime.wav"),
	&"deflect": preload("res://assets/audio/deflect.wav"),
	&"dash_ready": preload("res://assets/audio/dash_ready.wav"),
	&"intro": preload("res://assets/audio/signal_intro.wav"),
	&"swing_2": preload("res://assets/audio/swing_2.wav"),
	&"swing_3": preload("res://assets/audio/swing_3.wav"),
	&"strike_2": preload("res://assets/audio/strike_2.wav"),
	&"strike_3": preload("res://assets/audio/strike_3.wav"),
	&"lock_on": preload("res://assets/audio/lock_on.wav"),
	&"rush": preload("res://assets/audio/rush.wav"),
	&"cut": preload("res://assets/audio/cut.wav"),
	&"fall": preload("res://assets/audio/fall.wav"),
	&"pulse": preload("res://assets/audio/pulse.wav"),
	&"typing": preload("res://assets/audio/typing.wav"),
	&"fix": preload("res://assets/audio/fix.wav"),
	&"burst": preload("res://assets/audio/burst.wav"),
	&"strike": preload("res://assets/audio/strike.wav"),
	&"override": preload("res://assets/audio/override.wav"),
	&"clear": preload("res://assets/audio/clear.wav"),
	&"retry": preload("res://assets/audio/retry.wav"),
	&"packet": preload("res://assets/audio/packet.wav"),
	&"warning": preload("res://assets/audio/warning.wav"),
	&"swing": preload("res://assets/audio/swing.wav"),
	&"parry": preload("res://assets/audio/parry.wav"),
	&"hit": preload("res://assets/audio/hit.wav"),
	&"down_slide": preload("res://assets/audio/down_slide.wav"),
	&"down_thud": preload("res://assets/audio/down_thud.wav"),
	&"down_dazed": preload("res://assets/audio/down_dazed.wav"),
	&"down_rise": preload("res://assets/audio/down_rise.wav"),
	&"heal": preload("res://assets/audio/heal.wav"),
	&"strike_heavy": preload("res://assets/audio/strike_heavy.wav"),
	&"last_breath": preload("res://assets/audio/last_breath.wav"),
	&"final_slash": preload("res://assets/audio/final_slash.wav"),
	&"shockwave": preload("res://assets/audio/shockwave.wav"),
	&"thunder": preload("res://assets/audio/thunder.wav"),
	&"boss_exam_bolt": preload("res://assets/audio/exam_bolt.wav"),
	&"boss_exam_chain": preload("res://assets/audio/exam_chain.wav"),
	&"boss_exam_lanes": preload("res://assets/audio/boss_cross_ignite.wav"),
	&"boss_exam_beam": preload("res://assets/audio/boss_lens_launch.wav"),
	&"storm_rise": preload("res://assets/audio/storm_rise.wav"),
	&"power_down": preload("res://assets/audio/power_down.wav"),
	&"finisher_cut": preload("res://assets/audio/finisher_cut.wav"),
	&"domain_shatter": preload("res://assets/audio/domain_shatter.wav"),
}
const BACKDROP_SIZE := Vector2(1920.0, 1080.0)
const MUSIC_LEVEL_DB := -10.0
## Song map (tools/make_boss_music.py). Night exam: 128 BPM, the build starts at bar 49.
const NIGHT_BAR := 1.875
const NIGHT_BREAK := 82.5
const NIGHT_RUSH := 90.0
## System override: 150 BPM after a 3.44 s stinger whose drop lands on the domain wave.
const OVERRIDE_HEAD := 3.44
const OVERRIDE_BAR := 1.6
const OVERRIDE_BUILD := 48.24
const OVERRIDE_RUSH := 54.64
const OVERRIDE_END := 80.24
const TAPE_STOP := 0.45
const MUSIC_DUCK_DB := -7.0
## Decorative student layers step back while a danger, parry or hit cue speaks.
const FX_DUCK_DB := -6.0
const FX_DUCK_TIME := 0.35
const PRIORITY_CUES := [&"parry",&"student_hit_heavy",&"warning",&"lock_on",&"fix",&"boss_lens_launch",&"boss_rush_slice",&"boss_mic_impact",&"boss_data_land",&"boss_cross_ignite",&"boss_error_ignite",&"boss_gold_launch"]
var fx_duck_remaining := 0.0
const MUSIC_SILENT_DB := -80.0
const PARRY_HEAL := 12
## A breath before the wild mode's last stand.
const LAST_STAND_HEAL := 60
## Hitstop in physics ticks, for the student, the teacher, the attacks and the clock alike.
const FREEZE_THIRD := 6
## Every third swing is the heavy one: more damage, a longer stop, its own light and shake.
const THIRD_DAMAGE := 1.6
const FREEZE_HURT := 4
const FREEZE_PARRY := 8
const FREEZE_FIX := 12
const FREEZE_BREAK := 24
const FREEZE_ADRENALINE := 10
## How long "아드레날린!" stays large on screen.
const ADRENALINE_SHOUT := 1.3
const FREEZE_DOMAIN := 9
## The kill plays out on finale.gd's clock, then the stamp and the results.
const WIN_STAMP := Finale.STAMP
const WIN_ENDING := Finale.END
const LOSS_STAMP := 0.8
const LOSS_ENDING := 2.0
## Booth difficulty (F2 outside a fight): damage taken, teacher health, and help for newcomers
## (first warnings 1.4 times longer, a slow first gold volley).
# [기존 설정 백업 — 아드레날린 축제 모드 포함 & 보스 HP 6400 기준]
# const LEGACY_MODES := [
# 	{"name": "연습", "taken": 0.6, "health": 0.8, "help": true, "ease": 1.25},
# 	{"name": "축제", "taken": 0.85, "health": 1.0, "help": true, "ease": 1.1},
# 	{"name": "폭주", "taken": 1.0, "health": 1.0, "help": false, "ease": 1.0, "night": 1.0, "rest": 1.0, "wild": true},
# ]
const MODES := [
	{"name": "연습", "taken": 0.5, "health": 0.65, "help": true, "ease": 1.25},
	# Meant for one or two winners in ten first visits.
	{"name": "축제", "taken": 0.75, "health": 0.78, "help": true, "ease": 1.1},
	# Wild mode: original hardcore pace (effective HP 6400 via health=0.5 of 12800), R heavy slam, Black Flame parries, last stand!
	{"name": "폭주", "taken": 1.0, "health": 0.5, "help": false, "ease": 1.0, "night": 1.0, "rest": 1.0, "wild": true},
]
const FESTIVAL := 1
const FIRST_LOOK := 1.4
const ENDING_THEME := "res://assets/audio/ending_theme.wav"
## Bars of 7.85 / 4 s (tools/make_final_audio.py): the loop is bars 10 to 13.
const ENDING_LOOP := 7.85 / 4.0 * 9.0
const ENDING_LENGTH := 7.85 / 4.0 * 13.0
## While time stands still before the last cut the song goes on, far away.
const FROZEN_DB := -1.0
const FROZEN_HZ := 1500.0
const HALL_DB := -3.0
const PLAY_LOG := "user://plays3.csv"
const RANK_LOG := "user://rankings3.csv"
const GRADE_ORDER := {"S": 5, "A": 4, "B": 3, "C": 2, "D": 1, "F": 0}
const GRADE_COLORS := {"S": Color("ffdb67"), "A": Color("49f6d1"), "B": Color("62c8ff"), "C": Color("ffad55"), "D": Color("ff7661"), "F": Color("ff445a")}
const FIX_HEAL := 25
const DODGE_CONFIRM := 0.3
## Falling in the AI room retries from there, with at least this much time, and each try in a
## row softens the hits a little so that everyone can reach the ending.
const RESUME_TIME := 120.0
const RESUME_SOFTER := 0.1
const RESUME_SOFTEST := 0.3

signal heavy_slam_resolved(world_pos: Vector2, hit: bool, interrupted: bool)

@onready var session: GameSession = $GameSession
@onready var night_material: ShaderMaterial = $NightLab.material
@onready var night_music: AudioStreamPlayer = $NightMusic
@onready var phase_music: AudioStreamPlayer = $PhaseMusic
@onready var final_music: AudioStreamPlayer = $FinalMusic
@onready var floor_hazards: Node2D = $FloorHazards
@onready var upper_hazards: Node2D = $UpperHazards
@onready var boss: BossController = $Actors/Boss
@onready var player: PlayerController = $Actors/Player

@onready var hud: Node2D = $HUD/Interface

var impact_rings: Array[Dictionary] = []
var beam_traces: Array[Dictionary] = []
var trace_sample := 0.0
## Lanes of the last 교차 삭제 while the erased floor still shows.
var cross_trace: Array[Rect2] = []
var cross_trace_left := 0.0
var craters: Array[Dictionary] = []
var fix_prompt := false
var cue_players: Dictionary = {}
var music_duck_remaining := 0.0
var parries := 0
var hits := 0
var fixes := 0
var r_interrupts := 0
var adrenaline_count := 0
var adrenaline_shout := 0.0
## The one-line lesson is given until the gauge has filled once.
var adrenaline_known := false
var burst_from := Vector2.ZERO
var burst_amount := 0
var burst_left := 0.0
var burst_last := false
const BURST_DURATION := 0.78
var paused := false
var pause_on_focus_loss := true
var muted := false
var last_hit := ""
var last_pattern: StringName = &""
var missed_swings := 0
var strikes := 0
var aim_hint := ""
var aim_hint_time := 0.0
var start_requested := false
var start_by_click := false
var music_db := MUSIC_LEVEL_DB
var music_envelope := MUSIC_SILENT_DB
var music_on := false
## The phase whose song already jumped to its climax for the last 30 seconds, and when.
var rush_phase := 0
var rush_at := -1.0
var freeze_ticks := 0
var ending_left := 0.0
var ending_age := 0.0
## Seconds spent waiting for the final press, and the line the last cut runs along.
var finish_wait := 0.0
var finish_pressed := false
var finish_from := Vector2.ZERO
var finish_to := Vector2.ZERO
## The walk to the lab and its two bugs (scripts/gameplay/hall.gd). Off in automated runs.
var hall: Hall
var hall_wanted := false
## Whether this visitor has been shown the dash sign once more, at the first red attack.
var reminded := false
var ending_music: AudioStreamPlayer
## Today's winning times, read once when a round ends.
var ranking: Array[float] = []
var festival_ranking: Array[float] = []
var wild_ranking: Array[float] = []
var festival_rank_entries: Array[Dictionary] = []
var wild_rank_entries: Array[Dictionary] = []
## Attacks dashed through. One counts only once it is over without a hit.
var dodges := 0
## The self-playing demo: starts on an idle title screen, any key or click ends it.
const DEMO_IDLE := 25.0
const DEMO_NIGHT := 22.0
const DEMO_AI := 26.0
var demo: Autopilot = null
var rage: RageFX
## Seconds since the last stand was called, or -1.
var storm_age := -1.0
var muffle: AudioEffectLowPassFilter
var demo_time := 0.0
var idle_time := 0.0
var dev_mode := false
var dev_safe := false
## A round touched by developer keys is never recorded.
var dev_used := false
## Retries from the AI room in this run, and the clock when it opened.
var continues := 0
var room_time := 0.0
var dodge_action := -1
var dodge_left := 0.0
var mode := FESTIVAL:
	set(value):
		mode = clampi(value, 0, MODES.size() - 1)
		rules = MODES[mode]
var rules: Dictionary = MODES[FESTIVAL]
var pattern_hits: Dictionary = {}
## Empty while automated, so tests never write into the booth's record.
var log_path := ""

func _ready() -> void:
	Pad.setup()
	# Registered here so an open editor saving project.godot cannot drop it.
	if not InputMap.has_action(&"cycle_mode"):
		InputMap.add_action(&"cycle_mode")
		var f2 := InputEventKey.new()
		f2.physical_keycode = KEY_F2
		InputMap.action_add_event(&"cycle_mode", f2)
	for cue in CUES:
		var audio := AudioStreamPlayer.new()
		audio.stream = CUES[cue]
		audio.max_polyphony = 2
		audio.bus = &"SFX"
		audio.volume_db = _cue_level(cue)
		add_child(audio)
		cue_players[cue] = audio
	ending_music = AudioStreamPlayer.new()
	ending_music.bus = &"Music"
	if ResourceLoader.exists(ENDING_THEME):
		var song: AudioStreamWAV = load(ENDING_THEME)
		# The quiet last bars go round under the results until someone moves on.
		song.loop_mode = AudioStreamWAV.LOOP_FORWARD
		song.loop_begin = roundi(ENDING_LOOP * song.mix_rate)
		song.loop_end = roundi(ENDING_LENGTH * song.mix_rate)
		ending_music.stream = song
	muffle = AudioEffectLowPassFilter.new()
	var bus := AudioServer.get_bus_index(&"Music")
	while AudioServer.get_bus_effect_count(bus) > 0:
		AudioServer.remove_bus_effect(bus, 0)
	AudioServer.add_bus_effect(bus, muffle)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	add_child(ending_music)
	stage = Stage25D.new()
	stage.name = "Stage25D"
	add_child(stage)
	stage.setup(self)
	hall = Hall.new(self)
	floor_hazards.draw_callback = _draw_floor_hazards
	upper_hazards.draw_callback = _draw_upper_hazards
	boss.set_target_player(player)
	player.obstacle = boss
	rage = RageFX.new(self)
	boss.last_stand_started.connect(_on_last_stand)
	boss.last_stand_broken.connect(_on_last_stand_broken)
	player.dash_started.connect(func(): _play_cue(&"dash_step"))
	player.dash_ready.connect(_on_dash_ready)
	player.damaged.connect(_on_player_damaged)
	player.healed.connect(_on_player_hp_feedback)
	player.defeated.connect(func(): session.finish_defeat("체력 소진"))
	player.read_cursor = _aim_point
	player.attack_swing.connect(_on_player_attack_swing)
	player.adrenaline_activated.connect(_on_player_adrenaline_activated)
	player.heavy_skill_started.connect(func(): _play_cue(&"rush"))
	player.heavy_skill_impact.connect(_on_player_heavy_skill_impact)
	player.parry_succeeded.connect(_on_player_parry_succeeded)
	player.knocked_down.connect(_on_player_knocked_down)
	player.hit_floor.connect(func(_at: Vector2): _play_cue(&"down_thud"))
	player.dazed.connect(func(_at: Vector2): _play_cue(&"down_dazed"))
	player.got_up.connect(func(_at: Vector2): _play_cue(&"down_rise"))
	boss.code_parried.connect(_on_packet_contact)
	boss.state_changed.connect(_on_boss_state_changed)
	boss.damage_player_requested.connect(_on_boss_damage_player_requested)
	boss.defeated.connect(func(): session.finish_victory("정보실 실기 시험 통과"))
	boss.phase_changed.connect(_on_phase_changed)
	boss.fix_applied.connect(_on_fix_applied)
	boss.blinked.connect(func(from: Vector2): stage.fx.blink(from); _play_cue(&"boss_error_arm"))
	boss.cut_started.connect(func(): _play_cue(&"boss_rush_slice"))
	boss.attack_sound.connect(_on_attack_cue)
	session.state_changed.connect(_on_session_state_changed)
	get_window().focus_exited.connect(_on_focus_lost)
	hud.bind(self)
	refresh_volume()
	refresh_comfort()
	if hud.menu.persistent:
		log_path = PLAY_LOG
		hall_wanted = true
	reset_round(true)

func reset_round(ready_only: bool = false) -> void:
	if paused:
		_set_paused(false)
	hall.stop()
	intro_left = 0.0
	boss.visible = true
	boss.forming = 1.0
	boss.cinematic_pose = -1
	domain_frozen = false
	domain_pushed = false
	domain_charged = false
	night_material.set_shader_parameter("domain_light",0.0)
	parries = 0
	hits = 0
	fixes = 0
	r_interrupts = 0
	adrenaline_count = 0
	adrenaline_shout = 0.0
	if ready_only:
		# The next visitor has not learned it yet.
		adrenaline_known = false
		reminded = false
	burst_left = 0.0
	burst_amount = 0
	freeze_ticks = 0
	ending_left = 0.0
	ending_age = 0.0
	finish_wait = 0.0
	finish_pressed = false
	dodges = 0
	rage.reset()
	storm_age = -1.0
	continues = 0
	dev_used = dev_safe
	dodge_action = -1
	if ready_only:
		refresh_rankings()
	ending_music.stop()
	pattern_hits.clear()
	burst_from = Vector2.ZERO
	last_hit = ""
	last_pattern = &""
	missed_swings = 0
	strikes = 0
	start_requested = false
	start_by_click = false
	aim_hint = ""
	aim_hint_time = 0.0
	impact_rings.clear()
	beam_traces.clear()
	cross_trace_left = 0.0
	craters.clear()
	trace_sample = 0.0
	night_material.set_shader_parameter("beam_charge",0.0)
	night_material.set_shader_parameter("beam_light",0.0)
	fix_prompt = false
	music_duck_remaining = 0.0
	if fx_duck_remaining > 0.0:
		fx_duck_remaining = 0.0
		_apply_low_cue_volume()
	music_envelope = MUSIC_SILENT_DB
	_muffle(false, 0.0)
	music_on = false
	rush_phase = 0
	rush_at = -1.0
	night_music.pitch_scale = 1.0
	for audio in cue_players.values():
		audio.stop()
	if ready_only:
		night_music.stop()
		phase_music.stop()
		final_music.stop()
	elif AudioServer.get_driver_name() != "Dummy" or OS.has_feature("movie"):
		# The night exam plays alone; the override song starts inside the domain expansion.
		for track: AudioStreamPlayer in [night_music, phase_music, final_music]:
			track.stream_paused = false
			track.volume_db = MUSIC_SILENT_DB
		phase_music.stop()
		final_music.stop()
		night_music.play(0.0)
		music_on = true
	night_material.set_shader_parameter("ai_level", 0.0)
	night_material.set_shader_parameter("player_uv", PLAYER_SPAWN / BACKDROP_SIZE)
	player.reset_for_round(PLAYER_SPAWN)
	boss.reset_for_round(BOSS_SPAWN)
	_apply_mode()
	session.reset(ready_only)
	hud.reset_round()
	_redraw()

## Attacks always go for the teacher: an arcade stick has no pointer. While the teacher is out
## of sight they follow the student's own heading.
func _aim_point() -> Vector2:
	if boss.is_vanished():
		return player.get_body_center() + player.facing * 100.0
	return boss.get_body_center()

func _on_focus_lost() -> void:
	if demo != null:
		stop_demo()
		return
	if pause_on_focus_loss and session.is_playing() and not paused:
		_set_paused(true)

func _input(event: InputEvent) -> void:
	if Pad.watch(event):
		hud.queue_redraw()
	var pushed: bool = event is InputEventJoypadMotion and absf(event.axis_value) > 0.5
	if (event is InputEventMouseMotion or pushed) and demo == null:
		idle_time = 0.0
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if key or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed):
		idle_time = 0.0
		if demo != null:
			stop_demo()
			get_viewport().set_input_as_handled()

func start_demo() -> void:
	reset_round()
	demo = Autopilot.new(self)
	demo_time = 0.0
	dev_used = true
	player.read_cursor = boss.get_body_center
	player.set_controls_enabled(false)
	boss.set_active_enabled(false)
	_begin_intro()

func stop_demo() -> void:
	demo.release()
	demo = null
	idle_time = 0.0
	player.read_cursor = _aim_point
	reset_round(true)

func _update_demo(delta: float) -> void:
	if not session.is_playing():
		stop_demo()
		return
	if intro_left > 0.0:
		return
	if boss.state == BossController.State.TRANSITION:
		demo.release()
		return
	demo_time += delta
	if boss.phase == 1 and demo_time > DEMO_NIGHT:
		boss.apply_damage(boss.MAX_HP, -1)
		return
	if demo_time > DEMO_NIGHT + DEMO_AI:
		stop_demo()
		return
	# It is a show: never let the student fall, never let the bar run out.
	if player.hp < 45:
		player.restore(35)
	if boss.phase == 2:
		boss.hp = maxi(boss.hp, 900)
	demo.steer()

func _unhandled_input(event: InputEvent) -> void:
	if _dev_key(event):
		hud.queue_redraw()
	elif event.is_action_pressed("toggle_fullscreen"):
		toggle_screen()
	elif event.is_action_pressed("toggle_audio"):
		toggle_mute()
	elif event.is_action_pressed("cycle_mode"):
		# Never inside a round, not even a paused one: each logged round has one mode.
		if not session.is_playing() and ending_left <= 0.0 and not start_requested and hud.menu.page != BoothMenu.Page.RESET_CONFIRM:
			cycle_mode()
	elif not session.is_playing() or paused:
		hud.menu.handle(event)
	elif event.is_action_pressed("pause_round") or not hall.on and event is InputEventJoypadButton and event.is_action_pressed("restart"):
		_set_paused(true)

## Developer mode (F2 on the title or results, Ctrl+F9 anywhere; always off at launch): 1 next stage, 2 no damage taken, 3 the ending.
func _dev_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	if key.physical_keycode == KEY_F9 and key.ctrl_pressed:
		dev_mode = not dev_mode
		dev_safe = false
		return true
	if not dev_mode or paused:
		return false
	match key.physical_keycode:
		KEY_1, KEY_KP_1: dev_next()
		KEY_2, KEY_KP_2:
			dev_safe = not dev_safe
			dev_used = dev_used or dev_safe
		KEY_3, KEY_KP_3: dev_finish()
		_: return false
	return true

## On to the next stage: entrance, fight, domain expansion, AI room, kill.
func dev_next() -> void:
	if not session.is_playing():
		return
	dev_used = true
	if hall.on:
		leave_hall()
	elif intro_left > 0.0:
		_skip_intro()
	elif boss.state == BossController.State.TRANSITION:
		boss.state_timer = minf(boss.state_timer, 0.05)
	elif boss.phase == 1:
		boss.apply_damage(boss.MAX_HP, -1)
	elif wild() and boss.last_stand < 0:
		boss.last_stand_due = true
		boss.hp = boss.LAST_STAND_HP
	else:
		dev_finish()

func dev_finish() -> void:
	if not session.is_playing() or intro_left > 0.0 or hall.on:
		return
	dev_used = true
	if boss.phase == 1:
		boss.resume_ai_room()
	elif boss.state == BossController.State.TRANSITION:
		boss.state_timer = minf(boss.state_timer, 0.05)
		return
	boss.apply_damage(boss.MAX_HP, -1)

func toggle_screen() -> void:
	var mode := DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	hud.queue_redraw()

## F2: practice, festival, wild, then developer mode on festival rules (so that is what is saved).
func cycle_mode() -> void:
	if dev_mode:
		dev_mode = false
		dev_safe = false
		set_mode(0)
	elif mode == MODES.size() - 1:
		dev_mode = true
		set_mode(FESTIVAL)
	else:
		set_mode(mode + 1)

func wild() -> bool:
	return MODES[mode].has("wild")

func set_mode(value: int) -> void:
	mode = value
	_apply_mode()
	refresh_rankings()
	hud.menu.save()
	hud.queue_redraw()

func _apply_mode() -> void:
	boss.damage_scale = 1.0 / float(rules.health)
	boss.first_look = FIRST_LOOK if rules.help else 1.0
	boss.parry_lesson = rules.help
	boss.ai_ease = rules.ease
	boss.night_ease = rules.get("night", 1.0)
	boss.rest_ease = rules.get("rest", 1.0)
	boss.melee_only = wild()
	boss.blink_enabled = not wild()
	# [기존 설정 백업] 축제·연습 모드에도 아드레날린을 켜려면 아래 줄을 player.has_adrenaline = true 로 변경
	player.has_adrenaline = wild()
	player.wild_mode = wild()
	player.festival_parry = bool(rules.help)
	if stage:
		stage.set_wild(false)

## "섬광 줄이기": weaker flashes and shake, no white frames, no blinking.
func refresh_comfort() -> void:
	stage.fx.calm = hud.menu.calm
	player.steady_grace = hud.menu.calm

## Hitstop: everyone, the attacks and the clock hold still for some physics ticks.
func freeze(ticks: int) -> void:
	if not session.is_playing():
		return
	freeze_ticks = maxi(freeze_ticks, ticks)
	boss.hold(ticks)
	player.hold(ticks)

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	hud.queue_redraw()

func _cue_level(cue: StringName) -> float:
	if cue == &"chime": return -9.0
	if cue == &"deflect": return -8.0
	if cue == &"dash_ready": return -13.0
	if cue == &"last_breath": return -10.0
	if cue == &"final_slash": return -7.0
	if cue == &"domain_shatter": return 0.0
	if cue == &"dash_step": return -9.0
	if cue == &"boss_lens_body" or cue == &"boss_lens_release": return -9.0
	if cue in [&"boss_lens_launch", &"boss_rush_slice", &"boss_data_land", &"student_hit_heavy"]: return -5.0
	if cue in [&"boss_error_arm", &"boss_rush_plant", &"boss_compile_shot"]: return -10.0
	if cue in [&"down_slide", &"down_thud", &"down_rise"]: return -4.0
	if cue == &"down_dazed": return -2.0
	if cue == &"heal": return -5.0
	if cue == &"storm_rise": return -13.0
	if cue == &"thunder": return -6.0
	if cue in [&"boss_exam_bolt", &"boss_exam_chain", &"boss_exam_lanes", &"boss_exam_beam"]: return -8.0
	if cue == &"shockwave": return -13.0
	if cue in SWINGS: return -9.5
	if cue == &"strike_3": return -10.0
	if cue == &"strike_heavy": return -8.0
	if cue in STRIKES: return -12.5
	return -7.0

func refresh_volume() -> void:
	var music_level: int = hud.menu.music
	var fx_level: int = hud.menu.effects
	music_db = MUSIC_LEVEL_DB + (music_level - 8) * 2.5 if music_level > 0 else MUSIC_SILENT_DB
	if music_level == 0:
		music_envelope = MUSIC_SILENT_DB
		night_music.volume_db = MUSIC_SILENT_DB
		phase_music.volume_db = MUSIC_SILENT_DB
		final_music.volume_db = MUSIC_SILENT_DB
	for cue in cue_players:
		cue_players[cue].volume_db = _cue_volume(cue, fx_level)

func _cue_volume(cue: StringName, fx_level: int) -> float:
	if fx_level <= 0: return -80.0
	var duck := FX_DUCK_DB if fx_duck_remaining > 0.0 and _is_low_cue(cue) else 0.0
	return _cue_level(cue) + (fx_level-8)*2.5 + duck

func _is_low_cue(cue: StringName) -> bool:
	return cue in SWINGS or cue in STRIKES or cue == &"dash_ready"

func _update_fx_duck(delta: float) -> void:
	var was := fx_duck_remaining > 0.0
	fx_duck_remaining = maxf(fx_duck_remaining - delta, 0.0)
	if was != (fx_duck_remaining > 0.0):
		_apply_low_cue_volume()

func _apply_low_cue_volume() -> void:
	for cue: StringName in cue_players:
		if _is_low_cue(cue):
			cue_players[cue].volume_db = _cue_volume(cue, hud.menu.effects)

func consume_click() -> void:
	player.wait_for_release = true
	player.attack_cooldown_timer = maxf(player.attack_cooldown_timer, 3.0 / Engine.physics_ticks_per_second)

func _set_paused(value: bool) -> void:
	hud.menu.reset()
	paused = value
	boss.set_physics_process(not paused)
	player.set_physics_process(not paused)
	night_music.stream_paused = paused
	phase_music.stream_paused = paused
	final_music.stream_paused = paused
	for audio in cue_players.values():
		audio.stream_paused = paused
	_redraw()

func _exit_tree() -> void:
	if is_instance_valid(final_music):
		final_music.stop()
	if is_instance_valid(phase_music):
		phase_music.stop()
	if is_instance_valid(night_music):
		night_music.stop()
	for audio in cue_players.values():
		if is_instance_valid(audio):
			audio.stop()

func _physics_process(delta: float) -> void:
	if paused:
		return
	hud.advance(delta)
	rage.step(delta)
	if demo != null:
		_update_demo(delta)
	elif hud.menu.persistent and session.state == GameSession.State.READY and hud.menu.page == BoothMenu.Page.HOME and not start_requested:
		idle_time += delta
		if idle_time > DEMO_IDLE:
			start_demo()
	else:
		idle_time = 0.0
	aim_hint_time = maxf(0, aim_hint_time - delta)
	var was_burst := burst_left > 0.0
	burst_left = maxf(0.0, burst_left - delta)
	_update_music(delta)
	_update_fx_duck(delta)
	if not session.is_playing():
		if ending_left > 0.0:
			_update_ending(delta)
		if was_burst or ending_left > 0.0:
			_redraw()
		if start_requested:
			var consumed_click := start_by_click
			var from_title := session.state == GameSession.State.READY
			var tries := continues + 1 if can_resume() else 0
			var asked := boss.last_stand >= 0
			reset_round()
			if tries > 0:
				continues = tries
				if asked:
					boss.resume_last_stand()
				else:
					boss.resume_ai_room()
				session.remaining_time = maxf(room_time, RESUME_TIME)
			if from_title:
				player.set_controls_enabled(false)
				boss.set_active_enabled(false)
				if hall_wanted:
					hall.begin()
				else:
					_begin_intro()
			if consumed_click:
				consume_click()
		return
	if hall.on:
		hall.step(delta)
		_step_rings(delta)
		_redraw()
		return
	if intro_left > 0.0:
		var skip_click := Input.is_action_just_pressed("attack")
		if intro_left > INTRO_SKIP_TO and intro_left < INTRO_DURATION - SKIP_GUARD and (skip_click or Input.is_action_just_pressed("restart")):
			_skip_intro()
			if skip_click:
				consume_click()
		var before := intro_left
		intro_left = move_toward(intro_left,0.0,delta)
		if before > INTRO_MUSIC and intro_left <= INTRO_MUSIC:
			_start_night_music()
		_pose_intro(INTRO_DURATION-before,INTRO_DURATION-intro_left)
		if intro_left <= 0.0:
			boss.cinematic_pose = -1
			player.cinematic_lift = 0.0
			_unlock_player()
			boss.set_active_enabled(true)
		_redraw()
		return
	_update_attack_feedback(delta)
	adrenaline_shout = maxf(0.0, adrenaline_shout - delta)
	_update_dodge(delta)
	_update_storm(delta)
	if boss.state == BossController.State.TRANSITION:
		_update_domain()
	elif domain_frozen:
		night_material.set_shader_parameter("domain_light",0.0)
		domain_frozen = false
		player.cinematic_lean = 0.0
		player.stand_up()
		_unlock_player()
	night_material.set_shader_parameter("player_uv", player.position / BACKDROP_SIZE)
	var reveal := 0.0
	if boss.phase == 2:
		reveal = smoothstep(DOMAIN_PULSE,5.26,boss.domain_beat()) if boss.state == BossController.State.TRANSITION else 1.0
	night_material.set_shader_parameter("ai_level", reveal)
	# The three minutes are for fighting: the clock waits through freezes, the cutscene and the last stand.
	if freeze_ticks > 0:
		freeze_ticks -= 1
	elif boss.state != BossController.State.TRANSITION and storm_age < 0.0:
		session.step(delta)
	_step_rings(delta)
	_redraw()

func _on_last_stand() -> void:
	storm_age = 0.0
	rush_phase = 2
	impact_rings.clear()
	# A breath before the long stretch.
	player.restore(LAST_STAND_HEAL)
	player.set_controls_enabled(false)
	_play_cue(&"storm_rise")
	stage.fx.kick(0.4)

func in_call() -> bool:
	return storm_age >= 0.0 and storm_age < Storm.SLAM

func _update_storm(delta: float) -> void:
	if storm_age < 0.0 or freeze_ticks > 0:
		return
	var before := storm_age
	storm_age += delta
	if before < Storm.SLAM and storm_age >= Storm.SLAM:
		cue_players[&"storm_rise"].stop()
		stage.fx.last_stand()
		freeze(FREEZE_THIRD)
		if music_on:
			# The song comes back at its climax, on the bolt.
			phase_music.seek(OVERRIDE_RUSH)
			final_music.seek(OVERRIDE_RUSH)
			music_envelope = music_db
			final_music.volume_db = music_db
			rush_phase = 2
			rush_at = -1.0
	for strike: Array in Storm.STRIKES:
		if before < strike[0] and storm_age >= strike[0]:
			# Each nearer than the one before; only the last is as loud as the fight it opens.
			var cue: StringName = &"thunder" if strike[0] == Storm.SLAM else &"boss_exam_bolt"
			cue_players[cue].volume_db = _cue_volume(cue, hud.menu.effects) + strike[2]
			_play_cue(cue)
			stage.fx.thunder(boss.position + strike[1])
	if before < boss.LAST_STAND_CALL and storm_age >= boss.LAST_STAND_CALL:
		for cue: StringName in [&"boss_exam_bolt", &"thunder"]:
			cue_players[cue].volume_db = _cue_volume(cue, hud.menu.effects)
		_unlock_player()
	if storm_age > Storm.SLAM and phase_music.playing:
		_keep_the_beat()

## The song leads the last stand: the climax goes round, and the strikes stay on its beat.
func _keep_the_beat() -> void:
	var pos := phase_music.get_playback_position()
	if pos < OVERRIDE_RUSH - 1.0 or pos >= OVERRIDE_END:
		# It just looped to its start: into the climax again, at the same place in the bar.
		var to := OVERRIDE_RUSH + fposmod(pos - OVERRIDE_HEAD, OVERRIDE_BAR)
		phase_music.seek(to)
		final_music.seek(to)
		return
	if boss.exam != null:
		var heard := pos + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		boss.exam.drift = wrapf((heard - OVERRIDE_RUSH) / LastExam.BEAT - boss.exam.beat, -0.5, 0.5)

func _on_last_stand_broken() -> void:
	impact_rings.clear()
	freeze(FREEZE_BREAK)
	_play_cue(&"strike_heavy")
	_play_cue(&"power_down")
	stage.fx.last_stand()

func _step_rings(delta: float) -> void:
	for i in range(impact_rings.size()-1,-1,-1):
		impact_rings[i].t += delta * 2.6
		if impact_rings[i].t >= 1.0:
			impact_rings.remove_at(i)

## In the middle of the lab, or skipped ahead: everything starts fresh, with the teacher's entrance.
## The corridor's copy of the room gives way to the real one without the picture moving.
func leave_hall() -> void:
	var seen: Vector2 = stage.focus - Hall.LAB if hall.arrived() else stage.framing(PLAYER_SPAWN, BOSS_SPAWN)
	hall.stop()
	stage.focus = seen
	freeze_ticks = 0
	player.reset_for_round(PLAYER_SPAWN)
	player.set_controls_enabled(false)
	_begin_intro()

func _begin_intro() -> void:
	intro_left = INTRO_DURATION
	night_music.stop()
	_pose_intro(-1.0, 0.0)

func _skip_intro() -> void:
	intro_left = INTRO_SKIP_TO
	_start_night_music()

func _start_night_music() -> void:
	if music_on:
		music_envelope = MUSIC_SILENT_DB
		night_music.play(maxf(0.0, INTRO_MUSIC - intro_left))

func ending_stamped() -> bool:
	return ending_age >= (WIN_STAMP if session.state == GameSession.State.VICTORY else LOSS_STAMP)

## Between the last blow and the results: stop, slow motion and the stamp, or the fall and the stamp.
func _update_ending(delta: float) -> void:
	var stamped := ending_stamped()
	var before := ending_age
	var won := session.state == GameSession.State.VICTORY
	if won and before <= Finale.ASK and before + delta > Finale.ASK and not finish_pressed:
		# Time stands still until the student lands the last cut, or the moment passes.
		ending_age = Finale.ASK
		finish_wait += delta
		finish_pressed = finish_wait >= Finale.ASK_LIMIT
	else:
		ending_age += delta
	if won and ending_music.playing and ending_age > Finale.SHATTER and not stamped:
		# The song leads: a slow frame must not make the stamp miss its chord.
		var heard := ending_music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		ending_age += clampf(Finale.SHATTER + heard - ending_age, -delta * 0.5, delta * 0.5)
	ending_left = maxf(0.0, (WIN_ENDING if won else LOSS_ENDING) - ending_age)
	if won:
		_pose_finale(before)
	if not stamped and ending_stamped():
		_play_cue(&"clear" if won else &"retry")
		stage.fx.kick(0.6)

func _pose_finale(before: float) -> void:
	if ending_age < Finale.SHATTER:
		boss.hold_ticks = maxi(boss.hold_ticks, 1)
		player.hold(1)
	if before <= Finale.ASK and ending_age > Finale.ASK:
		finish_from = player.position
		finish_to = Finale.landing(finish_from, boss.position)
		player.facing = finish_from.direction_to(finish_to)
		player.cinematic_pose = 9
		cue_players[&"last_breath"].stop()
		_play_cue(&"finisher_cut")
		_play_cue(&"final_slash")
	if ending_age > Finale.ASK and before < Finale.SHATTER:
		player.position = finish_from.lerp(finish_to, clampf((ending_age - Finale.ASK) / Finale.DASH, 0.0, 1.0))
	if before < Finale.SHATTER and ending_age >= Finale.SHATTER:
		_play_cue(&"domain_shatter")
		_ending_song(0.0)
	if before < Finale.SHATTER + 0.08 and ending_age >= Finale.SHATTER + 0.08:
		# Behind the white: the student stands before the teacher.
		var below := 1.0 if boss.position.y < 700.0 else -1.0
		player.position = (boss.position + Vector2(-70, 165 * below)).clamp(player.ARENA_MIN, player.ARENA_MAX)
		player.cinematic_pose = -1
		player.facing = player.position.direction_to(boss.position)
		player.queue_redraw()
	if ending_age >= Finale.RISE:
		# Up again, eyes closed for a moment.
		boss.cinematic_pose = 1 if ending_age < Finale.RISE + 0.35 else 0

## Starts as the room shatters; the stamp lands on its big chord in the fifth bar.
func _ending_song(from: float) -> void:
	if (AudioServer.get_driver_name() == "Dummy" and not OS.has_feature("movie")) or ending_music.stream == null:
		return
	ending_music.volume_db = music_db + 5.0
	ending_music.play(from + AudioServer.get_output_latency())

## Enter or a click during the ending: the last cut, then on to the stamp, then the results.
func advance_ending() -> void:
	if ending_stamped():
		ending_left = 0.0
	elif session.state == GameSession.State.VICTORY:
		if ending_age >= Finale.ASK and not finish_pressed and finish_wait > 0.1:
			finish_pressed = true
		elif ending_age >= Finale.SHATTER + 1.0:
			var before := ending_age
			ending_age = WIN_STAMP - 0.35
			_ending_song(ending_age - Finale.SHATTER)
			_pose_finale(before)
	hud.queue_redraw()

func _update_dodge(delta: float) -> void:
	if dodge_left <= 0.0:
		return
	dodge_left -= delta
	if dodge_left <= 0.0 and not player.was_hit_by(dodge_action) and player.state != PlayerController.State.DOWN:
		dodges += 1
		_spawn_ring(player.get_body_center(), SignalFX.MINT, 110, "회피!")
		_play_cue(&"dash_ready")

## Opening beats (cinematic.gd): the student looks about, the teacher forms behind them out of
## pixels and types on, the student starts and turns round.
func _pose_intro(before: float, age: float) -> void:
	for beat: Array in [[Cinematic.INTRO_GATHER, &"intro"], [Cinematic.INTRO_GATHER + 0.1, &"typing"], [Cinematic.INTRO_APPEAR, &"boss_rush_plant"], [Cinematic.INTRO_TYPED - 0.8, &"typing"]]:
		if before < beat[0] and age >= beat[0] and age < beat[0] + 0.3:
			_play_cue(beat[1])
	boss.forming = clampf((age - Cinematic.INTRO_GATHER) / (Cinematic.INTRO_APPEAR - Cinematic.INTRO_GATHER), 0.0, 1.0)
	boss.visible = boss.forming > 0.0
	if age < Cinematic.INTRO_TYPED:
		boss.cinematic_pose = 6 + int(maxf(age, 0.0) * 10.0) % 2
	else:
		boss.cinematic_pose = 1 if age < Cinematic.INTRO_TYPED + 0.14 else 0
	if age < 0.3:
		player.facing = Vector2.RIGHT
	elif age < 0.8:
		player.facing = Vector2.LEFT
	else:
		player.facing = Vector2.DOWN if age < Cinematic.INTRO_TURN else Vector2.UP
	player.cinematic_lift = snappedf(30.0 * sin(PI * clampf((age - Cinematic.INTRO_TURN + 0.14) / 0.28, 0.0, 1.0)), 3.0)
	boss.queue_redraw()

func _update_attack_feedback(delta: float) -> void:
	if boss.state == BossController.State.ACTIVE and not boss.cross_lanes.is_empty():
		cross_trace.assign(boss.cross_lanes)
		cross_trace_left = CrossFX.RESIDUE
	else:
		cross_trace_left = maxf(0.0,cross_trace_left-delta)
	for i in range(craters.size()-1,-1,-1):
		craters[i].life -= delta
		if craters[i].life <= 0.0:
			craters.remove_at(i)
	for i in range(beam_traces.size()-1,-1,-1):
		beam_traces[i].life -= delta
		if beam_traces[i].life <= 0:
			beam_traces.remove_at(i)
	var lens := boss.current_pattern != null and boss.current_pattern.pattern_id == &"glasses_beam"
	var firing := lens and boss.state == BossController.State.ACTIVE and boss.beam_lit
	var charge := boss.get_state_progress() if lens and boss.state == BossController.State.TELEGRAPH else 0.0
	night_material.set_shader_parameter("beam_charge",1.0 if firing else charge)
	night_material.set_shader_parameter("beam_light",0.74 + 0.03*sin(boss.anim_time*28.0) if firing else 0.0)
	if firing or charge > 0.0:
		night_material.set_shader_parameter("beam_origin",boss.get_glasses_pos()/BACKDROP_SIZE)
		night_material.set_shader_parameter("beam_axis",Vector2.from_angle(boss.beam_current_angle))
	if firing:
		trace_sample -= delta
		if trace_sample <= 0:
			trace_sample = 0.055
			var direction := Vector2.from_angle(boss.beam_current_angle)
			beam_traces.append({"from":boss.get_glasses_pos()+Vector2(0,55), "direction":direction, "life":0.80})
	else:
		trace_sample = 0.0

func _redraw() -> void:
	floor_hazards.queue_redraw()
	upper_hazards.queue_redraw()
	hud.queue_redraw()

func _spawn_ring(world_pos: Vector2, color: Color, max_radius: float, caption: String = "") -> void:
	impact_rings.append({"pos":world_pos, "color":color, "max_r":max_radius, "t":0.0, "caption":caption})

func _on_player_attack_swing(action_id: int, origin: Vector2, direction: Vector2, attack_range: float, half_angle_rad: float, damage: int) -> void:
	if not session.is_playing() or paused:
		return
	var variant := posmod(action_id-1000,SWINGS.size())
	_play_cue(SWINGS[variant])
	if hall.on:
		hall.swing(origin, direction, attack_range, half_angle_rad, variant)
		return
	var heavy := variant == 2
	if heavy:
		damage = roundi(damage * THIRD_DAMAGE)
	var landed := boss.check_player_melee_hit(action_id, origin, direction, attack_range, half_angle_rad, damage)
	if not session.is_playing():
		return
	if landed:
		missed_swings = 0
		aim_hint_time = 0.0
		strikes += 1
		_play_cue(STRIKES[variant])
		var ring_col := Color("e62244") if wild() else (SignalFX.GOLD if heavy else SignalFX.MINT)
		_spawn_ring(boss.get_body_center(), ring_col, 95, ("-%d!" if heavy else "-%d") % boss.dealt(damage))
		impact_rings.back()["normal"] = direction
		impact_rings.back()["contact"] = boss.get_body_center().move_toward(origin,48.0)
		if heavy:
			impact_rings.back()["accent"] = true
			freeze(FREEZE_THIRD)
			boss.flinch(FREEZE_THIRD + 5)
			stage.fx.heavy_strike(direction)
			_play_cue(&"strike_heavy")
		else:
			boss.flinch(2)
	elif boss.state != BossController.State.TRANSITION and not boss.is_vanished():
		missed_swings += 1
		if missed_swings >= 2:
			aim_hint = "더 가까이!"
			aim_hint_time = 0.65

func _on_player_adrenaline_activated() -> void:
	if not session.is_playing() or paused:
		return
	adrenaline_count += 1
	# Large the first time only; after that the gauge under the feet says it.
	if not adrenaline_known:
		adrenaline_shout = ADRENALINE_SHOUT
	adrenaline_known = true
	_play_cue(&"permission_ok")
	_spawn_ring(player.get_body_center(), SignalFX.ORANGE, 165, "")
	freeze(FREEZE_ADRENALINE)

func _on_player_heavy_skill_impact(action_id: int, impact_pos: Vector2, radius: float, damage: int) -> void:
	if not session.is_playing() or paused:
		return
	_play_cue(&"boss_data_land")
	var res := boss.receive_heavy_skill_hit(action_id, impact_pos, radius, damage)
	var hit := bool(res["hit"])
	var interrupted := bool(res["interrupted"])
	heavy_slam_resolved.emit(boss.get_body_center() if hit else impact_pos, hit, interrupted)
	if not session.is_playing():
		return
	if hit:
		_play_cue(&"boss_mic_impact")
		_play_cue(&"strike_3")
		var slam_col := Color("e61c3d") if wild() else (SignalFX.GOLD if interrupted else SignalFX.MINT)
		if interrupted:
			r_interrupts += 1
			_play_cue(&"boss_reflect_arrival")
			_spawn_ring(boss.get_body_center(), slam_col, 220, "강타! -%d  기절!" % boss.dealt(damage))
		else:
			_spawn_ring(boss.get_body_center(), slam_col, 200, "강타! -%d" % boss.dealt(damage))
		impact_rings.back()["accent"] = true
	else:
		_spawn_ring(impact_pos, Color("b8102c") if wild() else SignalFX.MINT, 150)

func _on_boss_damage_player_requested(amount: int, action_id: int, source_pattern: StringName) -> void:
	if not session.is_playing() or paused or dev_safe or player.is_parry_protected():
		return
	var taken := maxi(1, roundi(amount * float(rules.taken) * (1.0 - minf(RESUME_SOFTEST, RESUME_SOFTER * continues))))
	if player.can_be_hit(action_id):
		# Noted first: the last hit ends the round, and its record, inside apply_damage.
		last_pattern = source_pattern
		last_hit = hud.pattern_name(source_pattern)
		pattern_hits[source_pattern] = int(pattern_hits.get(source_pattern, 0)) + 1
	elif player.state == PlayerController.State.DASH and dodge_action != action_id:
		dodge_action = action_id
		dodge_left = DODGE_CONFIRM
	if player.apply_damage(taken, action_id):
		_spawn_ring(player.get_body_center(), Color("ff5272"), 96, "-%d" % taken)

func _on_player_parry_succeeded(world_pos: Vector2) -> void:
	parries += 1
	player.restore(PARRY_HEAL)
	_play_cue(&"parry")
	_spawn_ring(world_pos, Color("ffffff") if wild() else SignalFX.GOLD, 137, "반사!")
	impact_rings.back()["contact"] = world_pos + player.facing*player.PARRY_RADIUS
	impact_rings.back()["normal"] = player.facing
	impact_rings.back()["guard"] = true
	freeze(FREEZE_PARRY)

func _on_packet_contact(pos: Vector2) -> void:
	# A parry protects all sides. Its flash follows the incoming packet even if aiming away.
	for ring in impact_rings:
		if ring.has("guard") and is_zero_approx(ring.t):
			ring.contact = pos
			ring.normal = player.get_body_center().direction_to(pos)
			if ring.normal.is_zero_approx(): ring.normal = Vector2.UP
			return

## Thrown off the feet. A real hit freezes the teacher with the student for the impact beat.
func _on_player_knocked_down(_direction: Vector2) -> void:
	_play_cue(&"down_slide")
	if player.down_mash:
		boss.hold(roundi(player.down_beats[0] * Engine.physics_ticks_per_second))

func _on_player_damaged(_amount: int, _action_id: int) -> void:
	hits += 1
	_play_cue(&"student_hit_heavy")
	freeze(FREEZE_HURT)

func _on_dash_ready() -> void:
	if not session.is_playing() or paused: return
	hud.dash_flash = 0.23
	_play_cue(&"dash_ready")

func _on_player_hp_feedback(gain: int, previous_hp: int) -> void:
	if gain <= 0 or not session.is_playing(): return
	hud.heal_flash = hud.HEAL_SHOW
	hud.heal_from = previous_hp
	hud.heal_gain = gain
	_spawn_ring(player.get_body_center(),SignalFX.MINT,120)
	_play_cue(&"heal")

func _unlock_player() -> void:
	player.wait_for_release = Input.is_action_pressed("attack")
	player.set_controls_enabled(true)

func can_resume() -> bool:
	return session.state == GameSession.State.DEFEAT and boss.phase == 2

func _on_phase_changed(_number: int) -> void:
	room_time = session.remaining_time
	impact_rings.clear()
	player.slash_timer = 0.0
	player.state = PlayerController.State.MOVE
	player.state_timer = 0.0
	player.afterimages.clear()
	player.knockback_velocity = Vector2.ZERO
	player.set_controls_enabled(false)
	domain_pushed = false
	domain_held = false
	domain_frozen = true
	domain_charged = false
	domain_from = player.position
	var floor_distance := (domain_from-boss.position)/Vector2(1.0,0.66)
	domain_arrival = DOMAIN_PULSE + floor_distance.length()/DOMAIN_SPEED
	domain_to = _carried_to()

## Away from the teacher with the wave, turned along the wall where there is no room behind.
## In a corner that means bouncing off it.
func _carried_to() -> Vector2:
	var away := boss.position.direction_to(domain_from)
	if away.is_zero_approx(): away = Vector2.DOWN
	# Toward the open side of the room first.
	var open := signf((Vector2(960, 602) - domain_from).dot(away.orthogonal()))
	if open == 0.0: open = 1.0
	var best := domain_from
	for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2, 1.5, -1.5, 1.9, -1.9]:
		var way := away.rotated(turn * -open)
		var end := (domain_from + way * DOMAIN_CARRY).clamp(player.ARENA_MIN, player.ARENA_MAX)
		if end.distance_to(domain_from) > best.distance_to(domain_from) + 40.0:
			best = end
	return best

func _update_domain() -> void:
	var time := boss.domain_beat()
	var charge := smoothstep(2.52,3.87,time)*(1.0-smoothstep(DOMAIN_PULSE,5.12,time))
	night_material.set_shader_parameter("domain_light",charge)
	if time >= 2.79 and not domain_charged:
		domain_charged = true
		_play_cue(&"lock_on")
	if time >= DOMAIN_PULSE - 0.03 and not domain_held:
		# One held breath, and the wave leaves on the very beat the song drops.
		domain_held = true
		freeze(FREEZE_DOMAIN)
	if time >= DOMAIN_PULSE and not domain_pushed:
		domain_pushed = true
		_play_cue(&"override")
		_play_cue(&"shockwave")
	if time >= domain_arrival:
		# The wave picks the student up; they stand again exactly as the transition ends.
		if player.state != PlayerController.State.DOWN and time - domain_arrival < 0.1:
			player.knock_down(domain_to-domain_from, 0.0, boss.state_timer)
		var since := time - domain_arrival
		var air := clampf(since / player.BLOWN_FLY, 0.0, 1.0)
		var skid := clampf((since - player.BLOWN_FLY) / player.BLOWN_SKID, 0.0, 1.0)
		player.position = domain_from.lerp(domain_to, 0.84 * (1.0 - pow(1.0 - air, 1.5)) + 0.16 * (1.0 - pow(1.0 - skid, 2.0)))

func burst_progress() -> float:
	return 1.0 - burst_left / (BURST_DURATION * (1.5 if burst_last else 1.0))

func _on_fix_applied(from: Vector2, amount: int) -> void:
	fixes += 1
	burst_from = from
	burst_amount = amount
	burst_last = boss.state == BossController.State.DEFEATED
	burst_left = BURST_DURATION * (1.5 if burst_last else 1.0)
	impact_rings.clear()
	if session.is_playing():
		player.restore(FIX_HEAL)
		freeze(FREEZE_FIX)
	_play_cue(&"burst")

func _on_boss_state_changed(new_state: int, _pattern_name: String, _hint_text: String) -> void:
	var id := boss.current_pattern.pattern_id if boss.current_pattern else &""
	if new_state != BossController.State.ACTIVE:
		cue_players[&"boss_lens_body"].stop()
		cue_players[&"boss_lens_reprime"].stop()
	if new_state != BossController.State.TELEGRAPH:
		cue_players[&"boss_lens_prime"].stop()
	if new_state in [BossController.State.RECOVER, BossController.State.STUNNED] and id != &"" and not boss.PARRYABLE.has(id):
		reminded = true
	if new_state == BossController.State.TRANSITION or new_state == BossController.State.DEFEATED:
		_stop_boss_audio()
	if new_state == BossController.State.TRANSITION and music_on:
		_play_cue(&"power_down")
	if new_state == BossController.State.TELEGRAPH:
		# A longer or shorter warning bends its sound to match, so both still end on the attack.
		for tell: StringName in [&"boss_lens_prime",&"lock_on",&"fall",&"pulse",&"typing",&"packet",&"warning"]:
			cue_players[tell].pitch_scale = boss.current_pattern.telegraph_duration / boss.state_duration if boss.current_pattern else 1.0
		match id:
			&"glasses_beam": _play_cue(&"boss_lens_prime")
			&"red_shift": _play_cue(&"lock_on")
			&"combo_slash", &"afterimage_rend": _play_cue(&"lock_on")
			&"shadow_step": _play_cue(&"pulse")
			&"leap_slam": _play_cue(&"fall")
			&"data_drop": _play_cue(&"fall")
			&"mic_shockwave": _play_cue(&"pulse")
			&"red_compile": _play_cue(&"typing")
			&"code_transmission": _play_cue(&"packet")
			&"error_zone": pass
			_: _play_cue(&"warning")
	elif new_state == BossController.State.FIX:
		fix_prompt = fixes == 0
		_play_cue(&"fix")
	elif new_state == BossController.State.ACTIVE and id == &"glasses_beam":
		_play_cue(&"boss_lens_launch")
		_play_cue(&"boss_lens_body")
		music_duck_remaining = maxf(music_duck_remaining,boss.state_duration)
	elif new_state == BossController.State.RECOVER and id == &"glasses_beam":
		_play_cue(&"boss_lens_release")
	elif new_state == BossController.State.STUNNED and boss.last_stand < 0:
		var parry_list := boss.WILD_PARRYABLE if wild() else boss.PARRYABLE
		var counter := parry_list.has(id) and id != &"red_compile"
		_spawn_ring(boss.get_body_center(), Color("ffffff") if wild() else SignalFX.GOLD, 145, "반사 -%d" % boss.dealt(boss.counter_damage) if counter else "반격!")

func _on_session_state_changed(new_state: int, _reason: String) -> void:
	if new_state == GameSession.State.PLAYING:
		return
	player.adrenaline_buff_timer = 0.0
	player.set_controls_enabled(false)
	boss.set_active_enabled(false)
	_stop_boss_audio()
	storm_age = -1.0
	if new_state != GameSession.State.READY:
		var won := new_state == GameSession.State.VICTORY
		freeze_ticks = 0
		ending_age = 0.0
		finish_wait = 0.0
		finish_pressed = false
		ending_left = WIN_ENDING if won else LOSS_ENDING
		if won:
			boss.flinch(roundi(Finale.ASK * Engine.physics_ticks_per_second))
			player.hold(1)
			stage.fx.final_blow()
			_play_cue(&"last_breath")
		if won and continues == 0 and not dev_used:
			_log_rank_entry()
		_log_round()
		refresh_rankings()
	_redraw()

## One line per finished round, for tuning the difficulty from real plays. No personal data.
func log_row() -> PackedStringArray:
	var won := session.state == GameSession.State.VICTORY
	var timeout := not won and session.remaining_time <= 0.0
	var row := PackedStringArray([
		Time.get_datetime_string_from_system(false, true), MODES[mode].name,
		("승리" if continues == 0 else "승리(이어하기)") if won else ("시간 초과" if timeout else "패배"),
		"%.1f" % session.get_elapsed_time(), str(boss.phase), str(boss.hp), str(player.hp),
		str(parries), str(fixes), str(hits), "" if won or timeout else last_hit])
	for id: StringName in hud.PATTERNS:
		row.append(str(pattern_hits.get(id, 0)))
	return row

func log_header() -> PackedStringArray:
	var row := PackedStringArray(["시각","난이도","결과","경과(초)","도달 페이즈","보스 남은 체력","학생 남은 체력","패링","FIX","피격","사망 원인"])
	for id: StringName in hud.PATTERNS:
		row.append("피격: " + hud.pattern_name(id))
	return row

## Letter for a win, from time and hits taken (Wild mode keeps RankEvaluator S=0 hits <=49s).
func grade() -> String:
	if wild() and continues == 0:
		return _melee_rank().grade
	return _festival_grade()

func _melee_rank() -> Dictionary:
	return RankEvaluator.evaluate(true, session.get_elapsed_time(), hits, parries, fixes, boss.hp, boss.MAX_HP, r_interrupts, adrenaline_count)

## Letter, colour, how far through the grade, and what the next one takes.
func rank() -> Dictionary:
	if wild() and continues == 0:
		return _melee_rank()
	return _festival_rank_from_stats(session.get_elapsed_time(), hits, parries, continues)

func _festival_grade() -> String:
	var time := session.get_elapsed_time()
	if continues > 0:
		return "B" if hits <= 6 else "C"
	if hits <= 1 and time <= 130.0:
		return "S"
	if hits <= 3 and time <= 155.0:
		return "A"
	return "B" if hits <= 6 else "C"

func _festival_rank_from_stats(elapsed_sec: float, hit_count: int, parry_count: int, cont_count: int) -> Dictionary:
	var letter := "C"
	if cont_count > 0:
		letter = "B" if hit_count <= 6 else "C"
	elif hit_count <= 1 and elapsed_sec <= 130.0:
		letter = "S"
	elif hit_count <= 3 and elapsed_sec <= 155.0:
		letter = "A"
	else:
		letter = "B" if hit_count <= 6 else "C"
	var prog := 0.5
	match letter:
		"S":
			var time_p := clampf((130.0 - elapsed_sec) / 70.0, 0.0, 1.0)
			var hit_p := 1.0 if hit_count == 0 else 0.55
			var style_p := clampf(float(parry_count) / 6.0, 0.0, 1.0)
			prog = clampf(0.35 + 0.65 * (0.55 * time_p + 0.30 * hit_p + 0.15 * style_p), 0.35, 1.0)
		"A":
			var time_p := clampf((155.0 - elapsed_sec) / 65.0, 0.0, 1.0)
			var hit_p := clampf((4.0 - float(hit_count)) / 4.0, 0.0, 1.0)
			prog = clampf(0.20 + 0.78 * (0.60 * time_p + 0.40 * hit_p), 0.20, 0.98)
		"B":
			var time_p := clampf((175.0 - elapsed_sec) / 80.0, 0.0, 1.0)
			var hit_p := clampf((7.0 - float(hit_count)) / 7.0, 0.0, 1.0)
			prog = clampf(0.15 + 0.80 * (0.55 * time_p + 0.45 * hit_p), 0.15, 0.95)
		_:
			var time_p := clampf((180.0 - elapsed_sec) / 90.0, 0.0, 1.0)
			prog = clampf(0.10 + 0.80 * time_p, 0.10, 0.90)
	var next := {"S": "최고 등급!", "A": "피격 1회 이하 + 2분 10초 안이면 S", "B": "피격 3회 이하 + 2분 35초 안이면 A", "C": "피격 6회 이하면 B"}
	if cont_count > 0:
		next = {"B": "처음부터 한 번에 이기면 A부터", "C": "피격 6회 이하면 B"}
	return {"grade": letter, "progress": prog, "color": GRADE_COLORS[letter], "note": next[letter]}

func _rank_log_path() -> String:
	if log_path == "":
		return ""
	if log_path == PLAY_LOG:
		return RANK_LOG
	return log_path.get_basename() + "_ranks.csv"

func _log_rank_entry() -> void:
	var path := _rank_log_path()
	if path == "":
		return
	var r := rank()
	var pct := roundi(clampf(float(r.get("progress", 0.0)), 0.0, 1.0) * 100.0)
	var fresh := not FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		return
	if fresh:
		file.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
		file.store_csv_line(PackedStringArray(["시각", "난이도", "경과(초)", "등급", "퍼센트"]))
		if log_path != "" and FileAccess.file_exists(log_path):
			var today := Time.get_date_string_from_system()
			var src := FileAccess.open(log_path, FileAccess.READ)
			if src != null:
				while not src.eof_reached():
					var row := src.get_csv_line()
					if row.size() > 9 and row[0].begins_with(today) and row[2] == "승리":
						var mname := row[1]
						var t := row[3].to_float()
						var br: Dictionary = RankEvaluator.evaluate(true, t, row[9].to_int(), row[7].to_int(), row[8].to_int(), 0, boss.MAX_HP, 0, 0) if mname == "폭주" else _festival_rank_from_stats(t, row[9].to_int(), row[7].to_int(), 0)
						file.store_csv_line(PackedStringArray([row[0], mname, "%.1f" % t, String(br["grade"]), str(roundi(clampf(float(br["progress"]), 0.0, 1.0) * 100.0))]))
				src.close()
	file.seek_end()
	file.store_csv_line(PackedStringArray([
		Time.get_datetime_string_from_system(false, true),
		MODES[mode].name,
		"%.1f" % session.get_elapsed_time(),
		String(r.get("grade", "C")),
		str(pct),
	]))
	file.close()

func todays_rank_entries_for(mode_name: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var today := Time.get_date_string_from_system()
	var rpath := _rank_log_path()
	if rpath != "" and FileAccess.file_exists(rpath):
		var file := FileAccess.open(rpath, FileAccess.READ)
		if file != null:
			while not file.eof_reached():
				var row := file.get_csv_line()
				if row.size() >= 5 and row[0].begins_with(today) and row[1] == mode_name:
					entries.append({
						"time": row[2].to_float(),
						"grade": row[3],
						"percent": clampi(row[4].to_int(), 0, 100),
					})
			file.close()
	elif log_path != "" and FileAccess.file_exists(log_path):
		var file := FileAccess.open(log_path, FileAccess.READ)
		if file != null:
			while not file.eof_reached():
				var row := file.get_csv_line()
				if row.size() > 9 and row[0].begins_with(today) and row[1] == mode_name and row[2] == "승리":
					var t := row[3].to_float()
					var p_cnt := row[7].to_int()
					var f_cnt := row[8].to_int()
					var h_cnt := row[9].to_int()
					var r: Dictionary = RankEvaluator.evaluate(true, t, h_cnt, p_cnt, f_cnt, 0, boss.MAX_HP, 0, 0) if mode_name == "폭주" else _festival_rank_from_stats(t, h_cnt, p_cnt, 0)
					entries.append({
						"time": t,
						"grade": String(r["grade"]),
						"percent": roundi(clampf(float(r["progress"]), 0.0, 1.0) * 100.0),
					})
			file.close()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga: int = GRADE_ORDER.get(a["grade"], 0)
		var gb: int = GRADE_ORDER.get(b["grade"], 0)
		if ga != gb:
			return ga > gb
		var pa: int = int(a["percent"])
		var pb: int = int(b["percent"])
		if pa != pb:
			return pa > pb
		return float(a["time"]) < float(b["time"])
	)
	return entries

## Today's winning times in this mode, fastest first, from the booth's own record.
func todays_times() -> Array[float]:
	return todays_times_for(MODES[mode].name)

## Today's winning times for a specific mode name (e.g. "축제", "폭주"), fastest first.
func todays_times_for(mode_name: String) -> Array[float]:
	var times: Array[float] = []
	if log_path == "" or not FileAccess.file_exists(log_path):
		return times
	var file := FileAccess.open(log_path, FileAccess.READ)
	if file == null:
		return times
	var today := Time.get_date_string_from_system()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() > 3 and row[0].begins_with(today) and row[1] == mode_name and row[2] == "승리":
			times.append(row[3].to_float())
	times.sort()
	return times

func refresh_rankings() -> void:
	ranking = todays_times()
	festival_ranking = todays_times_for("축제")
	wild_ranking = todays_times_for("폭주")
	festival_rank_entries = todays_rank_entries_for("축제")
	wild_rank_entries = todays_rank_entries_for("폭주")

## Clear today's winning records across all modes (resets 1~10 rankings, today's clears, and best time).
func clear_todays_rankings() -> void:
	var today := Time.get_date_string_from_system()
	if log_path != "" and FileAccess.file_exists(log_path):
		var kept: Array[PackedStringArray] = []
		var rfile := FileAccess.open(log_path, FileAccess.READ)
		if rfile != null:
			var first := true
			while not rfile.eof_reached():
				var row := rfile.get_csv_line()
				if row.is_empty() or (row.size() == 1 and row[0] == ""):
					continue
				if first:
					first = false
					if row[0].begins_with("\ufeff"):
						row[0] = row[0].substr(1)
					kept.append(row)
					continue
				if row.size() > 2 and row[0].begins_with(today) and row[2] == "승리":
					continue
				kept.append(row)
			rfile.close()
		var wfile := FileAccess.open(log_path, FileAccess.WRITE)
		if wfile != null:
			wfile.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
			if kept.is_empty():
				wfile.store_csv_line(log_header())
			else:
				for row in kept:
					wfile.store_csv_line(row)
			wfile.close()
		else:
			push_warning("Could not reset %s (is it open in Excel?)" % log_path)
	var rpath := _rank_log_path()
	if rpath != "" and FileAccess.file_exists(rpath):
		var rkept: Array[PackedStringArray] = []
		var rr := FileAccess.open(rpath, FileAccess.READ)
		if rr != null:
			var first := true
			while not rr.eof_reached():
				var row := rr.get_csv_line()
				if row.is_empty() or (row.size() == 1 and row[0] == ""):
					continue
				if first:
					first = false
					if row[0].begins_with("\ufeff"):
						row[0] = row[0].substr(1)
					rkept.append(row)
					continue
				if row[0].begins_with(today):
					continue
				rkept.append(row)
			rr.close()
		var rw := FileAccess.open(rpath, FileAccess.WRITE)
		if rw != null:
			rw.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
			if rkept.is_empty():
				rw.store_csv_line(PackedStringArray(["시각", "난이도", "경과(초)", "등급", "퍼센트"]))
			else:
				for row in rkept:
					rw.store_csv_line(row)
			rw.close()
	refresh_rankings()
	hud.queue_redraw()

func _log_round() -> void:
	if log_path == "" or dev_used:
		return
	var fresh := not FileAccess.file_exists(log_path)
	var file := FileAccess.open(log_path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		push_warning("Could not write %s (is it open in Excel?)" % log_path)
		return
	if fresh:
		# Excel needs the byte order mark to read Korean.
		file.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
		file.store_csv_line(log_header())
	file.seek_end()
	file.store_csv_line(log_row())
	file.close()

func _on_attack_cue(cue: StringName) -> void:
	_play_cue(cue)
	if cue == &"boss_data_land":
		# The deep boom of the domain wave, lower and quieter, under the impact.
		_play_cue(&"boss_cross_ignite")
		for p in boss.drop_points:
			craters.append({"pos": p, "radius": boss.current_pattern.radius, "life": OverrideFX.CRATER})

func _stop_boss_audio() -> void:
	for cue: StringName in cue_players:
		if String(cue).begins_with("boss_") or cue in [&"lock_on",&"fall",&"pulse",&"typing",&"packet",&"warning"]:
			cue_players[cue].stop()

func _play_cue(cue: StringName) -> void:
	if AudioServer.get_driver_name() == "Dummy" and not OS.has_feature("movie"):
		return
	if cue in [&"intro",&"warning",&"parry",&"packet",&"override",&"typing",&"fix",&"burst",&"lock_on",&"cut",&"pulse",&"fall"]:
		music_duck_remaining = 0.36
	if cue in [&"boss_mic_impact",&"boss_cross_ignite",&"boss_data_land",&"boss_rush_slice",&"boss_error_ignite"]:
		music_duck_remaining = maxf(music_duck_remaining,0.21)
	if cue in PRIORITY_CUES:
		var was := fx_duck_remaining > 0.0
		fx_duck_remaining = FX_DUCK_TIME
		if not was:
			_apply_low_cue_volume()
	if cue == &"boss_lens_reprime":
		cue_players[&"boss_lens_body"].stop()
		cue_players[&"boss_lens_launch"].stop()
	elif cue == &"boss_lens_launch":
		cue_players[&"boss_lens_reprime"].stop()
	var audio: AudioStreamPlayer = cue_players[cue]
	audio.play()


func _update_music(delta: float) -> void:
	if not music_on:
		return
	music_duck_remaining = maxf(music_duck_remaining - delta, 0.0)
	var in_domain := boss.state == BossController.State.TRANSITION
	var target_db := music_db
	var frozen := session.state == GameSession.State.VICTORY and ending_age <= Finale.ASK
	if hall.on:
		_leak()
		# It dies away as the student walks into the dark lab.
		target_db += HALL_DB - 60.0 * smoothstep(0.1, 0.8, hall.walked())
	else:
		_muffle(frozen, delta)
	if frozen:
		target_db += FROZEN_DB
	elif not session.is_playing():
		target_db = MUSIC_SILENT_DB
	elif music_duck_remaining > 0.0 and not in_domain:
		target_db += MUSIC_DUCK_DB
	target_db = maxf(target_db, MUSIC_SILENT_DB)
	music_envelope = move_toward(music_envelope,target_db,122.0 * delta)
	if session.state == GameSession.State.VICTORY and not frozen:
		music_envelope = MUSIC_SILENT_DB # cut by the blade
	var time := boss.TRANSITION_TIME - boss.state_timer if in_domain else -1.0
	# The held breath before the wave is part of the way to the drop.
	var start := DOMAIN_WAVE - OVERRIDE_HEAD + FREEZE_DOMAIN / 60.0
	if boss.phase == 1:
		night_music.pitch_scale = 1.0
		night_music.volume_db = music_envelope
	elif night_music.playing:
		# The night exam winds down like a tape losing power when the teacher breaks.
		var u := clampf(time / TAPE_STOP, 0.0, 1.0) if in_domain else 1.0
		night_music.pitch_scale = lerpf(1.0, 0.5, u * u)
		night_music.volume_db = maxf(MUSIC_SILENT_DB, music_envelope + linear_to_db(maxf(0.00001, 1.0 - u)))
		if u >= 1.0:
			night_music.stop()
	if boss.phase == 2 and not phase_music.playing and session.is_playing() and (not in_domain or time >= start):
		# Late or skipped starts land in step: the drop always meets the domain wave.
		var at := time - start + (FREEZE_DOMAIN / 60.0 if domain_held else 0.0) if in_domain else OVERRIDE_HEAD
		at += AudioServer.get_output_latency()
		phase_music.play(at)
		final_music.play(at)
	phase_music.volume_db = music_envelope
	var finale := music_envelope if boss.phase == 2 and (session.remaining_time <= 30 or storm_age >= 0.0) else MUSIC_SILENT_DB
	final_music.volume_db = move_toward(final_music.volume_db, finale, 60.0 * delta)
	if in_domain:
		rush_at = -1.0
	elif session.is_playing():
		_final_rush()
	if not session.is_playing() and music_envelope <= MUSIC_SILENT_DB:
		night_music.stop()
		phase_music.stop()
		final_music.stop()
		music_on = false

## In the corridor the lab's music comes through the walls, clearer with every step.
func _leak() -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"Music"), 0, true)
	var near := hall.nearness()
	muffle.cutoff_hz = 180.0 * pow(5.0, near) * (1.0 + 6.0 * clampf(hall.leave / 0.45, 0.0, 1.0))

func _muffle(on: bool, delta: float) -> void:
	var bus := AudioServer.get_bus_index(&"Music")
	if on != AudioServer.is_bus_effect_enabled(bus, 0):
		muffle.cutoff_hz = 9000.0
		AudioServer.set_bus_effect_enabled(bus, 0, on)
	if on:
		muffle.cutoff_hz = maxf(FROZEN_HZ, muffle.cutoff_hz * pow(0.0004, delta))

## With 30 seconds left the song skips to its climax on the next bar line, unless it is
## already in the break, build or climax that leads there.
func _final_rush() -> void:
	if rush_phase == boss.phase or session.remaining_time > 30.0:
		return
	var night := boss.phase == 1
	var song := night_music if night else phase_music
	if not song.playing:
		return
	var head := 0.0 if night else OVERRIDE_HEAD
	var bar := NIGHT_BAR if night else OVERRIDE_BAR
	var pos := song.get_playback_position() + AudioServer.get_time_since_last_mix()
	if rush_at < 0.0:
		if pos >= (NIGHT_BREAK if night else OVERRIDE_BUILD) or pos < head:
			rush_phase = boss.phase
			return
		rush_at = head + ceilf((pos - head) / bar + 0.05) * bar
	if pos >= rush_at:
		var to := (NIGHT_RUSH if night else OVERRIDE_RUSH) + pos - rush_at
		song.seek(to)
		if not night:
			final_music.seek(to)
		rush_phase = boss.phase
		rush_at = -1.0

func _draw_floor_hazards(canvas: CanvasItem) -> void:
	if hall.on:
		hall.floor_layer(canvas)
	elif session.is_playing():
		rage.floor_layer(canvas)
		if player.has_adrenaline and not adrenaline_known:
			SignalFX.adrenaline_floor(canvas, player, boss)
		SignalFX.beam_residue(canvas,beam_traces)
		if cross_trace_left > 0.0 and boss.cross_lanes.is_empty():
			CrossFX.residue(canvas,cross_trace,cross_trace_left)
		var landing := boss.state == BossController.State.ACTIVE and not boss.drop_points.is_empty()
		for crater in craters:
			if not landing:
				OverrideFX.crater(canvas,crater.pos,crater.radius,crater.life)
		if boss.exam != null:
			ExamFX.floor_marks(canvas, boss.exam)
		SignalFX.floor_marks(canvas, boss)

func _draw_upper_hazards(canvas: CanvasItem) -> void:
	if hall.on:
		hall.upper_layer(canvas)
		_draw_rings(canvas)
		return
	if not session.is_playing():
		if session.state == GameSession.State.VICTORY and burst_left > 0:
			Surge.strike(canvas, burst_from, boss.position, burst_progress(), burst_last)
		if session.state == GameSession.State.VICTORY and ending_left > 0.0:
			var from := finish_from if ending_age > Finale.ASK else player.position
			Finale.world(canvas, ending_age, finish_wait, from, finish_to, boss.position)
		return
	if boss.state == BossController.State.TRANSITION:
		Cinematic.domain_world(canvas,boss.position,boss.domain_beat(),DOMAIN_PULSE,DOMAIN_SPEED)
	if boss.state != BossController.State.TRANSITION:
		rage.upper_layer(canvas)
	if boss.exam != null:
		ExamFX.upper(canvas, boss.exam)
	SignalFX.upper(canvas, boss)
	if boss.state == BossController.State.ACTIVE and not boss.cross_lanes.is_empty():
		CrossFX.curtain(canvas,boss.cross_lanes,boss.get_state_progress())
	elif cross_trace_left > 0.0 and boss.cross_lanes.is_empty():
		CrossFX.embers(canvas,cross_trace,cross_trace_left)
	if boss.covers_player():
		var foot := player.global_position
		canvas.draw_arc(foot, 19, 0, TAU, 12, Color("12112a"), 11)
		canvas.draw_arc(foot, 19, 0, TAU, 12, SignalFX.MINT, 5)
		canvas.draw_rect(Rect2(foot - Vector2(6,6), Vector2(12,12)), Color.WHITE)
	if burst_left > 0:
		Surge.strike(canvas, burst_from, boss.position, burst_progress(), burst_last)
	_draw_rings(canvas)

func _draw_rings(canvas: CanvasItem) -> void:
	for ring in impact_rings:
		var t: float = ring.t
		var col := Color(ring.color, 1.0-t)
		var radius: float = lerpf(25, ring.max_r, t)
		if ring.has("contact"):
			BladeFX.contact(canvas,ring.contact,ring.normal,t,ring.has("accent"),ring.has("guard"),wild())
		else:
			for i in 10:
				var dir := Vector2.from_angle(i*TAU/10.0 + t*0.34)
				var pos: Vector2 = ring.pos + dir * radius
				canvas.draw_rect(Rect2(pos,Vector2(10,10)), col)
		if ring.caption != "":
			var at: Vector2 = ring.pos + Vector2(-169 if ring.pos.x > 1650 else 61,-58-t*72)
			if ring.has("heal"):
				at = ring.pos + Vector2(-55,-102-t*65)
			if ring.has("guard"):
				at = ring.pos + Vector2(-246 if ring.pos.x>1580 else 98,-114-t*60)
			at.y = maxf(at.y,158.0 if ring.has("accent") else 124.0)
			var size := 58 if ring.has("accent") else 36
			canvas.draw_string_outline(hud.FONT, at, ring.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size,7,Color("17152e"))
			canvas.draw_string(hud.FONT, at, ring.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(ring.color))

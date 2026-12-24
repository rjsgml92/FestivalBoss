extends SceneTree
## Boss music (docs/25d-round2-spec.md 2): loop points, the tape stop when the teacher
## breaks, the override drop meeting the domain wave, and the last-30-seconds rush.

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

func domain_time() -> float:
	return game.boss.TRANSITION_TIME - game.boss.state_timer

func _initialize() -> void:
	game = (load("res://arena.tscn") as PackedScene).instantiate()
	root.add_child(game)

func _process(_delta: float) -> bool:
	if ran:
		return true
	ran = true
	preload("res://tests/plain_rules.gd").on(game)
	var boss: BossController = game.boss
	var night: AudioStreamPlayer = game.night_music
	var phase: AudioStreamPlayer = game.phase_music
	var final: AudioStreamPlayer = game.final_music

	# Files: both songs loop forward from their first full section.
	var a := night.stream as AudioStreamWAV
	var b := phase.stream as AudioStreamWAV
	var c := final.stream as AudioStreamWAV
	var call := RegEx.create_from_string("_play_cue\\(&\"(\\w+)\"")
	for path in ["res://arena.gd", "res://scripts/gameplay/hall.gd", "res://scripts/gameplay/finale.gd"]:
		for hit in call.search_all(FileAccess.get_file_as_string(path)):
			check(game.CUES.has(StringName(hit.get_string(1))), "%s has a sound" % hit.get_string(1))
	check(a != null and a.loop_mode == AudioStreamWAV.LOOP_FORWARD and a.loop_begin == 360000, "night exam loops from bar 5")
	check(b != null and b.loop_mode == AudioStreamWAV.LOOP_FORWARD and b.loop_begin == 779520, "override loops from bar 9 after the stinger")
	check(c != null and c.loop_mode == AudioStreamWAV.LOOP_FORWARD and c.loop_begin == b.loop_begin and c.loop_end == b.loop_end and absf(c.get_length() - b.get_length()) < 0.001, "final layer matches the override song")
	# 64 bars at 128 BPM, and the stinger plus 48 bars at 150 BPM. Import turns loop_end -1 into the last sample.
	check(absf(a.get_length() - 64.0 * game.NIGHT_BAR) < 0.001 and absi(a.loop_end - 5760000) <= 1, "night exam loops at the end of bar 64")
	check(absf(b.get_length() - (game.OVERRIDE_HEAD + 48.0 * game.OVERRIDE_BAR)) < 0.001 and absi(b.loop_end - 3851520) <= 1, "override loops at the end of bar 48")
	var cue: float = game.DOMAIN_WAVE - game.OVERRIDE_HEAD + game.FREEZE_DOMAIN / 60.0
	check(boss.DOMAIN_MAP.has(Vector2(game.DOMAIN_WAVE, game.DOMAIN_PULSE)), "the wave is one moment on both clocks")

	# Round start: only the night exam plays (forced on: the test audio driver is silent).
	game.reset_round()
	game.intro_left = 0.0
	night.play(0.0)
	game.music_on = true
	step(60)
	check(night.playing and not phase.playing and not final.playing, "phase 1 plays the night exam alone")
	check(absf(night.volume_db - game.music_db) < 0.5 and night.pitch_scale == 1.0, "night exam at full level and speed")

	# The teacher breaks: power-down, tape stop, then the override song in step with the wave.
	boss.apply_damage(boss.hp - boss.PHASE_THRESHOLD, 61)
	check(boss.state == BossController.State.TRANSITION, "breaking the first bar starts the domain expansion")
	while domain_time() < 0.22:
		step(1)
	check(night.playing and night.pitch_scale < 0.95 and night.pitch_scale > 0.5, "night exam slows like a tape losing power")
	check(night.volume_db < game.music_db - 3.0, "and fades as it slows")
	check(not phase.playing, "override waits for its cue")
	var started := -1.0
	var start_pos := -1.0
	var night_at_start := true
	while domain_time() < cue + 0.5:
		# The arena steps before the teacher, so the music sees the time from before this tick.
		var seen := domain_time()
		step(1)
		if phase.playing and started < 0.0:
			started = seen
			start_pos = phase.get_playback_position()
			night_at_start = night.playing
	check(not night_at_start and not night.playing, "night exam is gone by the time the override begins")
	check(started >= cue - 0.0001 and started < cue + DT + 0.0001, "override begins one intro before the wave")
	check(absf(start_pos - (started - cue)) < 0.03, "override starts on the frame's offset, so the drop lands on the wave")
	check(final.playing and final.volume_db <= game.MUSIC_SILENT_DB + 1.0, "final layer runs silently in step")
	game.music_duck_remaining = 1.0
	step(1)
	check(absf(phase.volume_db - game.music_db) < 0.5, "no ducking inside the domain expansion")
	while boss.state == BossController.State.TRANSITION:
		step(1)

	# Last 30 seconds: the next bar line jumps to the climax with the final layer.
	# The teacher holds still, so an attack cue cannot duck the music while levels are measured.
	boss.set_active_enabled(false)
	game.music_duck_remaining = 0.0
	game.session.remaining_time = 29.0
	phase.seek(10.0)
	final.seek(10.0)
	game.rush_phase = 0
	game.rush_at = -1.0
	game._final_rush()
	check(absf(game.rush_at - 11.44) < 0.001, "rush waits for the next bar line (11.44 s)")
	phase.seek(11.46)
	game._final_rush()
	check(absf(phase.get_playback_position() - 54.66) < 0.1, "rush lands on bar 33, the climax")
	check(game.rush_phase == 2, "rush happens once")
	step(90)
	check(absf(phase.volume_db - game.music_db) < 0.01 and absf(final.volume_db - game.music_db) < 0.01, "final layer rises to the song's level in the last 30 seconds")
	# A cue ducks both layers by the same amount, then both come back.
	game.music_duck_remaining = 0.36
	step(12)
	var ducked: float = game.music_db + game.MUSIC_DUCK_DB
	check(absf(phase.volume_db - ducked) < 0.01 and absf(final.volume_db - ducked) < 0.01, "a cue ducks the song and the final layer")
	step(30)
	check(absf(phase.volume_db - game.music_db) < 0.01 and absf(final.volume_db - game.music_db) < 0.01, "both layers recover after the cue")
	game.rush_phase = 0
	phase.seek(50.0)
	game._final_rush()
	check(game.rush_phase == 2 and game.rush_at < 0.0, "already in the build: no jump")

	# Phase 1 rush goes to the build at bar 49, unless the break already leads there.
	# Through the title first: on the silent driver a round start leaves the players alone.
	game.reset_round(true)
	check(not night.playing and not phase.playing and not final.playing, "title stops every song")
	game.reset_round()
	game.intro_left = 0.0
	night.play(0.0)
	game.music_on = true
	step(2)
	game.session.remaining_time = 29.0
	night.seek(20.0)
	game.rush_phase = 0
	game._final_rush()
	check(absf(game.rush_at - 20.625) < 0.001, "phase 1 rush waits for its bar line")
	night.seek(20.64)
	game._final_rush()
	check(absf(night.get_playback_position() - 90.015) < 0.1, "phase 1 rush lands on bar 49, the build")
	game.rush_phase = 0
	night.seek(83.0)
	game._final_rush()
	check(game.rush_phase == 1 and game.rush_at < 0.0 and absf(night.get_playback_position() - 83.0) < 0.1, "already in the break: no jump")

	print("Music checks %d, failed %d" % [checks, failures.size()])
	_finish.call_deferred()
	return true

func _finish() -> void:
	game.reset_round(true)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if not failures.is_empty() else 0)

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
	game.set_mode(2)
	var boss: BossController = game.boss
	var night: AudioStreamPlayer = game.night_music
	var phase: AudioStreamPlayer = game.phase_music
	var final: AudioStreamPlayer = game.final_music

	# Files: both songs loop forward from their first full section.
	var a := night.stream as AudioStreamWAV
	var b := phase.stream as AudioStreamWAV
	var c := final.stream as AudioStreamWAV
	check(a != null and a.loop_mode == AudioStreamWAV.LOOP_FORWARD and a.loop_begin == 360000, "night exam loops from bar 5")
	check(b != null and b.loop_mode == AudioStreamWAV.LOOP_FORWARD and b.loop_begin == 779520, "override loops from bar 9 after the stinger")
	check(c != null and c.loop_begin == b.loop_begin and absf(c.get_length() - b.get_length()) < 0.001, "final layer matches the override song")
	check(is_equal_approx(game.DOMAIN_PULSE - game.OVERRIDE_HEAD, 0.5), "override starts 0.5 s into the domain expansion")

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
	while domain_time() < 1.0:
		step(1)
		if phase.playing and started < 0.0:
			started = domain_time()
			start_pos = phase.get_playback_position()
	check(not night.playing, "night exam is gone by the time the override begins")
	check(started >= 0.5 and started < 0.5 + 2.0 * DT, "override begins at 0.5 s")
	check(absf(start_pos - (started - 0.5)) < 0.03, "override starts on the frame's offset, so the drop lands on the wave")
	check(final.playing and final.volume_db <= game.MUSIC_SILENT_DB + 1.0, "final layer runs silently in step")
	game.music_duck_remaining = 1.0
	step(1)
	check(absf(phase.volume_db - game.music_db) < 0.5, "no ducking inside the domain expansion")
	while boss.state == BossController.State.TRANSITION:
		step(1)

	# Last 30 seconds: the next bar line jumps to the climax with the final layer.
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
	check(final.volume_db > game.music_db - 1.0, "final layer rises in the last 30 seconds")
	game.rush_phase = 0
	phase.seek(50.0)
	game._final_rush()
	check(game.rush_phase == 2 and game.rush_at < 0.0, "already in the build: no jump")

	# Phase 1 rush goes to the build at bar 49, unless the break already leads there.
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

	print("Music checks %d, failed %d" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
	return true

extends SceneTree
## Run in real time with a Windows audio device.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func at_level(track: AudioStreamPlayer, db: float) -> bool:
	return absf(track.volume_db - db) < 0.01

## Waits until the domain expansion reaches this time, or is over.
func domain_until(game: Node, time: float) -> void:
	for i in 1200:
		if game.boss.state != BossController.State.TRANSITION or game.boss.TRANSITION_TIME - game.boss.state_timer >= time:
			return
		await physics_frame
	verify(false, "domain expansion stalled")

func run() -> void:
	if AudioServer.get_driver_name() == "Dummy":
		printerr("FAIL test_sound needs an audio device: run it without --headless")
		quit(1)
		return
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game := current_scene
	game.pause_on_focus_loss = false
	var music: AudioStreamPlayer = game.night_music
	var harmony: AudioStreamPlayer = game.phase_music
	var finale: AudioStreamPlayer = game.final_music
	var stream: AudioStreamWAV = music.stream
	verify(not music.playing and not harmony.playing and not finale.playing,"title is quiet")
	# Length, first and last loop sample: night exam from bar 5, override from bar 9 after its stinger.
	for song: Array in [[stream,120.0,360000,5760000],[harmony.stream,80.24,779520,3851520],[finale.stream,80.24,779520,3851520]]:
		var clip: AudioStreamWAV = song[0]
		verify(absf(clip.get_length()-song[1])<0.001 and clip.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loop metadata")
		verify(clip.loop_begin==song[2] and absi(clip.loop_end-song[3])<=1,"loop sample bounds")
	print("Device ",AudioServer.get_driver_name()," loop ",stream.loop_begin," to ",stream.loop_end)
	game.reset_round()
	game.boss.set_active_enabled(false)
	game.player.set_controls_enabled(false)
	await create_timer(1.4).timeout
	verify(music.playing and is_equal_approx(music.volume_db,game.MUSIC_LEVEL_DB),"fade in")
	verify(not harmony.playing and not finale.playing,"phase 1 plays the night exam alone")
	for cue in [&"lock_on",&"cut",&"pulse",&"fall",&"warning",&"parry",&"packet",&"typing",&"fix",&"burst",&"override"]:
		game._play_cue(cue)
		await create_timer(0.12).timeout
		verify(music.volume_db<game.MUSIC_LEVEL_DB-6.0 and game.cue_players[cue].playing, "duck for "+str(cue))
		await create_timer(0.65).timeout
		verify(is_equal_approx(music.volume_db,game.MUSIC_LEVEL_DB),"recover")
	for cue in [&"boss_mic_impact",&"boss_cross_ignite",&"boss_data_land",&"boss_rush_slice",&"boss_error_ignite"]:
		game._play_cue(cue)
		await create_timer(0.12).timeout
		verify(music.volume_db<game.MUSIC_LEVEL_DB-6.0, "impact duck for "+str(cue))
		await create_timer(0.45).timeout
		verify(at_level(music,game.MUSIC_LEVEL_DB),"recover from impact")
	for i in 2:
		music.seek(119.75)
		await create_timer(0.63).timeout
		var at := music.get_playback_position()
		print("Night loop ", i+1, " playback at ",at)
		verify(music.playing and at>=7.5 and at<9.0, "night exam wraps to bar 5")

	# The real phase change: tape stop, then the override song inside the domain expansion.
	game.boss.set_active_enabled(true)
	game.boss.apply_damage(game.boss.hp-game.boss.PHASE_THRESHOLD,900)
	verify(game.boss.state==BossController.State.TRANSITION and game.cue_players[&"power_down"].playing,"break starts the power-down")
	await domain_until(game,0.22)
	verify(music.playing and music.pitch_scale<0.99 and music.volume_db<game.MUSIC_LEVEL_DB-1.0,"night exam winds down")
	verify(not harmony.playing and not finale.playing,"override waits for its cue")
	await domain_until(game,game.DOMAIN_WAVE-game.OVERRIDE_HEAD+0.5)
	verify(not music.playing and harmony.playing and finale.playing,"override replaces the night exam")
	verify(at_level(harmony,game.MUSIC_LEVEL_DB) and at_level(finale,game.MUSIC_SILENT_DB),"final layer waits silently")
	await domain_until(game,game.DOMAIN_WAVE-0.05)
	var drop_gap: float = harmony.get_playback_position()-(game.boss.TRANSITION_TIME-game.boss.state_timer-(game.DOMAIN_WAVE-game.OVERRIDE_HEAD+game.FREEZE_DOMAIN/60.0))
	print("Drop offset from the wave ",drop_gap)
	verify(absf(drop_gap)<0.15,"drop meets the domain wave")
	await domain_until(game,game.DOMAIN_WAVE+0.05)
	verify(game.domain_pushed and game.music_duck_remaining>0.0 and at_level(harmony,game.MUSIC_LEVEL_DB),"the wave does not duck its own drop")
	await domain_until(game,99.0)
	game.boss.set_active_enabled(false)
	await create_timer(0.1).timeout
	# The arena hands control back after the expansion; keep real mouse input out again.
	game.player.set_controls_enabled(false)
	verify(harmony.playing and not music.playing and at_level(finale,game.MUSIC_SILENT_DB),"phase 2 plays the override song")

	game._set_paused(true)
	verify(harmony.stream_paused and finale.stream_paused,"pause holds both override layers")
	await create_timer(0.1).timeout
	var held := harmony.get_playback_position()
	await create_timer(0.3).timeout
	verify(absf(harmony.get_playback_position()-held)<0.01,"paused song stays in place")
	game._set_paused(false)
	verify(not harmony.stream_paused and not finale.stream_paused,"both override layers resume")

	# Last 30 seconds: at most one bar (1.6 s) and a little until the jump to bar 33.
	game.session.remaining_time = 29.0
	await create_timer(2.0).timeout
	var climax := harmony.get_playback_position()
	verify(game.rush_phase==2 and climax>=game.OVERRIDE_RUSH and climax<game.OVERRIDE_RUSH+2.2,"song jumps to the climax")
	verify(at_level(harmony,game.MUSIC_LEVEL_DB) and at_level(finale,game.MUSIC_LEVEL_DB),"final 30 s")
	game.hud.menu.music = 0
	game.refresh_volume()
	await create_timer(0.1).timeout
	verify(harmony.volume_db == game.MUSIC_SILENT_DB and finale.volume_db == game.MUSIC_SILENT_DB,"music off")
	game.hud.menu.music = 8
	game.refresh_volume()
	# The final layer rises at 60 dB/s, so it needs about 1.2 s.
	await create_timer(1.4).timeout
	verify(at_level(harmony,game.MUSIC_LEVEL_DB) and at_level(finale,game.MUSIC_LEVEL_DB),"music back on")
	verify(absf(harmony.get_playback_position()-finale.get_playback_position())<0.035,"final layer aligned")
	for i in 2:
		harmony.seek(79.99)
		finale.seek(79.99)
		await create_timer(0.63).timeout
		var p := harmony.get_playback_position()
		print("Override loop ", i+1, " playback at ",p)
		verify(harmony.playing and p>=16.24 and p<17.74, "override wraps to bar 9")
		verify(finale.playing and absf(finale.get_playback_position()-p)<0.035,"both layers wrap together")
	for state in [GameSession.State.DEFEAT,GameSession.State.VICTORY]:
		if state==GameSession.State.DEFEAT:
			game.session.finish_defeat()
		else:
			game.session.finish_victory()
		await create_timer(0.8).timeout
		if state==GameSession.State.VICTORY:
			# Far away while time stands still, then cut by the blade.
			var bus := AudioServer.get_bus_index(&"Music")
			verify(music.playing and AudioServer.is_bus_effect_enabled(bus,0), "the song goes on, muffled, before the last cut")
			await create_timer(1.6).timeout
			verify(not AudioServer.is_bus_effect_enabled(bus,0), "the muffle is lifted for the ending song")
		verify(not music.playing and not harmony.playing and not finale.playing, "result fade and stop")
		# Isolate restart from real mouse input in the test window.
		game._play_cue(&"swing")
		game.reset_round()
		game.boss.set_active_enabled(false)
		game.player.set_controls_enabled(false)
		verify(not game.cue_players[&"swing"].playing, "active swing stops on restart")
		await create_timer(0.17).timeout
		verify(music.playing and music.get_playback_position()<0.8 and music.max_polyphony==1, "one track restarts")
		verify(music.pitch_scale==1.0 and not harmony.playing and not finale.playing,"override song resets")
		for id in game.cue_players:
			verify(not game.cue_players[id].playing, "old cue cleared " + str(id))
	game._play_cue(&"warning")
	game._on_focus_lost()
	verify(not game.paused,"test opt-out")
	game.pause_on_focus_loss = true
	game._on_focus_lost()
	# Only playing tracks report a pause; the override layers are checked in phase 2 above.
	verify(game.paused and music.stream_paused and game.cue_players[&"warning"].stream_paused,"focus loss pauses the song and cue")
	game.reset_round(true)
	verify(not music.playing and not harmony.playing and not finale.playing and not game.cue_players[&"warning"].playing,"title is quiet after pause")
	verify(not game.cue_players[&"warning"].stream_paused and not game.paused,"unpaused cues for next visitor")
	verify(game.cue_players[&"strike"].volume_db <= game.cue_players[&"warning"].volume_db - 4.0, "warning priority")
	for i in 3:
		game.reset_round()
		game.player.position = game.boss.position + Vector2(0,200)
		game.player.next_attack_action_id = 1000+i
		game.player.trigger_test_attack(Vector2.DOWN)
		verify(game.cue_players[game.SWINGS[i]].playing, "miss plays only the swing " + str(i))
		verify(not game.cue_players[game.STRIKES[i]].playing, "miss has no impact layer")
		game.reset_round()
		game.player.position = game.boss.position + Vector2(0,200)
		game.player.next_attack_action_id = 1000+i
		game.player.trigger_test_attack(Vector2.UP)
		var swish: AudioStreamPlayer = game.cue_players[game.SWINGS[i]]
		var impact: AudioStreamPlayer = game.cue_players[game.STRIKES[i]]
		verify(swish.playing and impact.playing and game.strikes == 1, "contact layers start together " + str(i))
		verify(swish.volume_db > impact.volume_db and swish.volume_db < game.cue_players[&"warning"].volume_db, "warning stays above the blade")
		await create_timer(0.2).timeout
	game.pause_on_focus_loss = false
	game.reset_round()
	game.boss.force_pattern_for_test(&"glasses_beam")
	verify(game.cue_players[&"boss_lens_prime"].playing,"beam charge starts")
	game.boss._activate_current_pattern()
	var body: AudioStreamPlayer = game.cue_players[&"boss_lens_body"]
	verify(body.playing and game.cue_players[&"boss_lens_launch"].playing,"separate launch and sustained beam")
	verify(not game.cue_players[&"boss_lens_prime"].playing,"beam charge clears on firing")
	game._set_paused(true)
	verify(body.stream_paused,"beam pauses")
	game._set_paused(false)
	verify(not body.stream_paused,"beam resumes")
	game.boss._enter_recover()
	verify(not body.playing and game.cue_players[&"boss_lens_release"].playing,"beam stops on recover and releases")
	game._play_cue(&"fall")
	game.session.finish_defeat("timeout test")
	verify(not game.cue_players[&"fall"].playing and not game.cue_players[&"boss_lens_release"].playing,"timeout clears pending cues")
	# Priority mix: a hit pushes the decorative blade layers down, then they recover.
	game.reset_round()
	var swing_db: float = game.cue_players[&"swing"].volume_db
	game._play_cue(&"student_hit_heavy")
	verify(game.cue_players[&"swing"].volume_db <= swing_db - 5.0, "hit ducks blade layer")
	verify(game.cue_players[&"warning"].volume_db > game.cue_players[&"swing"].volume_db + 8.0, "danger stays clear during duck")
	game._update_fx_duck(game.FX_DUCK_TIME + 0.01)
	verify(absf(game.cue_players[&"swing"].volume_db - swing_db) < 0.01, "blade layer recovers")
	# Restart and phase cut must not leave a beam hanging.
	game.boss.force_pattern_for_test(&"glasses_beam")
	game.boss._activate_current_pattern()
	game.reset_round()
	verify(not body.playing and not game.cue_players[&"boss_lens_launch"].playing, "restart clears beam")
	game.boss.force_pattern_for_test(&"glasses_beam")
	game.boss._activate_current_pattern()
	game._set_paused(true)
	game.reset_round()
	verify(not game.paused and not body.playing and not body.stream_paused, "restart from pause clears beam")
	game.boss.force_pattern_for_test(&"glasses_beam")
	game.boss._activate_current_pattern()
	game._on_boss_state_changed(BossController.State.TRANSITION, "", "")
	verify(not body.playing, "phase cut clears beam")
	game.reset_round(true)
	print("SOUND TEST failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))

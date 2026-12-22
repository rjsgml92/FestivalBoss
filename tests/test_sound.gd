extends SceneTree
## Run in real time with a Windows audio device.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game := current_scene
	game.pause_on_focus_loss = false
	var music: AudioStreamPlayer = game.night_music
	var harmony: AudioStreamPlayer = game.phase_music
	var finale: AudioStreamPlayer = game.final_music
	var stream: AudioStreamWAV = music.stream
	verify(not music.playing and not harmony.playing and not finale.playing,"title is quiet")
	for clip: AudioStreamWAV in [stream,harmony.stream,finale.stream]:
		verify(is_equal_approx(clip.get_length(),51.2) and clip.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loop metadata")
		verify(clip.loop_begin==0 and absi(clip.loop_end-2457600)<=1,"loop sample bounds")
	print("Device ",AudioServer.get_driver_name()," loop ",stream.loop_begin," to ",stream.loop_end)
	game.reset_round()
	game.boss.set_active_enabled(false)
	game.player.set_controls_enabled(false)
	await create_timer(1.4).timeout
	verify(music.playing and is_equal_approx(music.volume_db,game.MUSIC_LEVEL_DB),"fade in")
	verify(harmony.playing and harmony.volume_db==game.MUSIC_SILENT_DB,"phase layer waits on beat")
	for cue in [&"lock_on",&"cut",&"pulse",&"fall",&"warning",&"parry",&"packet",&"typing",&"fix",&"burst",&"override"]:
		game._play_cue(cue)
		await create_timer(0.12).timeout
		verify(music.volume_db<game.MUSIC_LEVEL_DB-6.0 and game.cue_players[cue].playing, "duck for "+str(cue))
		await create_timer(0.65).timeout
		verify(is_equal_approx(music.volume_db,game.MUSIC_LEVEL_DB),"recover")
	game.boss.phase = 2
	await create_timer(0.25).timeout
	check_blend(music, harmony)
	await create_timer(0.40).timeout
	verify(is_equal_approx(harmony.volume_db,game.MUSIC_LEVEL_DB) and music.volume_db == game.MUSIC_SILENT_DB,"second arrangement replaces the lead")
	verify(finale.volume_db == game.MUSIC_SILENT_DB,"final layer waits")
	game.session.step(151)
	await create_timer(0.68).timeout
	verify(is_equal_approx(finale.volume_db,game.MUSIC_LEVEL_DB-6),"final 30 s")
	game.hud.menu.music = 0
	game.refresh_volume()
	await create_timer(0.1).timeout
	verify(harmony.volume_db == game.MUSIC_SILENT_DB and finale.volume_db == game.MUSIC_SILENT_DB,"music off")
	game.hud.menu.music = 8
	game.refresh_volume()
	await create_timer(0.7).timeout
	verify(absf(harmony.get_playback_position()-music.get_playback_position())<0.035,"harmony aligned")
	for i in 2:
		music.seek(50.95)
		harmony.seek(50.95)
		finale.seek(50.95)
		await create_timer(0.63).timeout
		var p := music.get_playback_position()
		print("Loop ", i+1, " playback at ",p)
		verify(music.playing and p>0 and p<1.5, "seam")
		verify(absf(harmony.get_playback_position()-p)<0.035 and absf(finale.get_playback_position()-p)<0.035,"all loops wrap together")
	for state in [GameSession.State.DEFEAT,GameSession.State.VICTORY]:
		if state==GameSession.State.DEFEAT:
			game.session.finish_defeat()
		else:
			game.session.finish_victory()
		await create_timer(0.65).timeout
		verify(not music.playing and not harmony.playing and not finale.playing, "result fade and stop")
		# Isolate restart from real mouse input in the test window.
		game._play_cue(&"swing")
		game.reset_round()
		game.boss.set_active_enabled(false)
		game.player.set_controls_enabled(false)
		verify(not game.cue_players[&"swing"].playing, "active swing stops on restart")
		await create_timer(0.17).timeout
		verify(music.playing and music.get_playback_position()<0.8 and music.max_polyphony==1, "one track restarts")
		verify(harmony.volume_db==game.MUSIC_SILENT_DB and harmony.playing,"second layer resets")
		for id in game.cue_players:
			verify(not game.cue_players[id].playing, "old cue cleared " + str(id))
	game._play_cue(&"warning")
	game._on_focus_lost()
	verify(not game.paused,"test opt-out")
	game.pause_on_focus_loss = true
	game._on_focus_lost()
	verify(game.paused and music.stream_paused and harmony.stream_paused and finale.stream_paused and game.cue_players[&"warning"].stream_paused,"focus loss pauses both layers and cue")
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

func check_blend(a: AudioStreamPlayer, b: AudioStreamPlayer) -> void:
	var sum_gain := pow(10.0,a.volume_db/20.0) + pow(10.0,b.volume_db/20.0)
	verify(a.volume_db > -35 and b.volume_db > -35 and absf(sum_gain - pow(10.0,-12.0/20.0)) < 0.01, "no gap between arrangements")

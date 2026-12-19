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
	var stream: AudioStreamWAV = music.stream
	verify(not music.playing and not harmony.playing,"title is quiet")
	for clip: AudioStreamWAV in [stream,harmony.stream]:
		verify(is_equal_approx(clip.get_length(),51.2) and clip.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loop metadata")
		verify(clip.loop_begin==0 and absi(clip.loop_end-2457600)<=1,"loop sample bounds")
	print("Device ",AudioServer.get_driver_name()," loop ",stream.loop_begin," to ",stream.loop_end)
	game.reset_round()
	game.boss.set_active_enabled(false)
	game.player.set_controls_enabled(false)
	await create_timer(1.4).timeout
	verify(music.playing and is_equal_approx(music.volume_db,game.MUSIC_LEVEL_DB),"fade in")
	verify(harmony.playing and harmony.volume_db==game.MUSIC_SILENT_DB,"phase layer waits on beat")
	for cue in [&"warning",&"parry",&"packet",&"typing",&"fix",&"burst",&"override"]:
		game._play_cue(cue)
		await create_timer(0.12).timeout
		verify(music.volume_db<game.MUSIC_LEVEL_DB-6.0 and game.cue_players[cue].playing, "duck for "+str(cue))
		await create_timer(0.65).timeout
		verify(is_equal_approx(music.volume_db,game.MUSIC_LEVEL_DB),"recover")
	game.boss.phase = 2
	await create_timer(0.65).timeout
	verify(is_equal_approx(harmony.volume_db,music.volume_db),"second arrangement is audible")
	verify(absf(harmony.get_playback_position()-music.get_playback_position())<0.035,"harmony aligned")
	for i in 2:
		music.seek(50.95)
		harmony.seek(50.95)
		await create_timer(0.63).timeout
		var p := music.get_playback_position()
		print("Loop ", i+1, " playback at ",p)
		verify(music.playing and p>0 and p<1.5, "seam")
		verify(absf(harmony.get_playback_position()-p)<0.035,"both loops wrap together")
	for state in [GameSession.State.DEFEAT,GameSession.State.VICTORY]:
		if state==GameSession.State.DEFEAT:
			game.session.finish_defeat()
		else:
			game.session.finish_victory()
		await create_timer(0.65).timeout
		verify(not music.playing and not harmony.playing, "result fade and stop")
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
	verify(game.paused and music.stream_paused and harmony.stream_paused and game.cue_players[&"warning"].stream_paused,"focus loss pauses both layers and cue")
	game.reset_round(true)
	verify(not music.playing and not harmony.playing and not game.cue_players[&"warning"].playing,"title is quiet after pause")
	verify(not game.cue_players[&"warning"].stream_paused and not game.paused,"unpaused cues for next visitor")
	verify(game.cue_players[&"strike"].volume_db <= game.cue_players[&"warning"].volume_db - 4.0, "warning priority")
	print("SOUND TEST failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))

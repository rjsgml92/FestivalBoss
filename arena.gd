extends Node2D

const PLAYER_SPAWN := Vector2(960.0, 774.0)
const BOSS_SPAWN := Vector2(960.0, 290.0)
const CUES := {
	&"warning": preload("res://assets/audio/warning.wav"),
	&"swing": preload("res://assets/audio/swing.wav"),
	&"parry": preload("res://assets/audio/parry.wav"),
	&"hit": preload("res://assets/audio/hit.wav"),
}
const BACKDROP_SIZE := Vector2(1920.0, 1080.0)
const MUSIC_LEVEL_DB := -17.0
const MUSIC_DUCK_DB := -9.0
const MUSIC_SILENT_DB := -60.0

@onready var session: GameSession = $GameSession
@onready var night_material: ShaderMaterial = $NightLab.material
@onready var night_music: AudioStreamPlayer = $NightMusic
@onready var floor_hazards: Node2D = $FloorHazards
@onready var upper_hazards: Node2D = $UpperHazards
@onready var boss: BossController = $Actors/Boss
@onready var player: PlayerController = $Actors/Player

@onready var boss_name_label: Label = $HUD/TopBar/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $HUD/TopBar/BossHpBar
@onready var boss_hp_label: Label = $HUD/TopBar/BossHpLabel
@onready var pattern_label: Label = $HUD/TopBar/PatternLabel
@onready var timer_label: Label = $HUD/TopBar/TimerLabel

@onready var player_hp_bar: ProgressBar = $HUD/BottomBar/PlayerHpBar
@onready var player_hp_label: Label = $HUD/BottomBar/PlayerHpLabel
@onready var dash_bar: ProgressBar = $HUD/BottomBar/DashBar
@onready var parry_bar: ProgressBar = $HUD/BottomBar/ParryBar
@onready var status_toast_label: Label = $HUD/StatusToastLabel

@onready var result_overlay: ColorRect = $HUD/ResultOverlay
@onready var result_title_label: Label = $HUD/ResultOverlay/CenterBox/Panel/VBox/TitleLabel
@onready var result_detail_label: Label = $HUD/ResultOverlay/CenterBox/Panel/VBox/DetailLabel
@onready var result_hint_label: Label = $HUD/ResultOverlay/CenterBox/Panel/VBox/HintLabel

var toast_timer: float = 0.0
var impact_rings: Array[Dictionary] = []
var cue_players: Dictionary = {}
var music_duck_remaining := 0.0

func _ready() -> void:
	for cue in CUES:
		var audio := AudioStreamPlayer.new()
		audio.stream = CUES[cue]
		audio.max_polyphony = 2
		audio.volume_db = -7.0
		add_child(audio)
		cue_players[cue] = audio
	floor_hazards.draw_callback = Callable(self, "_draw_floor_hazards")
	upper_hazards.draw_callback = Callable(self, "_draw_upper_hazards")

	boss_name_label.text = BossController.BOSS_DISPLAY_NAME
	boss.set_target_player(player)

	player.hp_changed.connect(_on_player_hp_changed)
	player.damaged.connect(_on_player_damaged)
	player.defeated.connect(_on_player_defeated)
	player.attack_swing.connect(_on_player_attack_swing)
	player.parry_succeeded.connect(_on_player_parry_succeeded)

	boss.hp_changed.connect(_on_boss_hp_changed)
	boss.state_changed.connect(_on_boss_state_changed)
	boss.damaged.connect(_on_boss_damaged)
	boss.stunned.connect(_on_boss_stunned)
	boss.damage_player_requested.connect(_on_boss_damage_player_requested)
	boss.defeated.connect(_on_boss_defeated)

	session.time_changed.connect(_on_time_changed)
	session.state_changed.connect(_on_session_state_changed)

	reset_round()

func reset_round() -> void:
	impact_rings.clear()
	music_duck_remaining = 0.0
	if AudioServer.get_driver_name() != "Dummy":
		night_music.volume_db = MUSIC_SILENT_DB
		night_music.play()
	toast_timer = 0.0
	status_toast_label.visible = false
	result_overlay.visible = false

	session.reset()
	player.reset_for_round(PLAYER_SPAWN)
	boss.reset_for_round(BOSS_SPAWN)
	_update_cooldown_bars()
	queue_redraw()
	floor_hazards.queue_redraw()
	upper_hazards.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var mode := DisplayServer.window_get_mode()
		if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _physics_process(delta: float) -> void:
	night_material.set_shader_parameter("player_uv", player.position / BACKDROP_SIZE)
	_update_music(delta)
	if not session.is_playing():
		if Input.is_action_just_pressed("restart"):
			reset_round()
		_update_effects(delta)
		floor_hazards.queue_redraw()
		upper_hazards.queue_redraw()
		return

	session.step(delta)
	_update_cooldown_bars()
	_update_effects(delta)
	floor_hazards.queue_redraw()
	upper_hazards.queue_redraw()

func _update_cooldown_bars() -> void:
	dash_bar.value = player.get_dash_ready_ratio() * 100.0
	parry_bar.value = player.get_parry_ready_ratio() * 100.0

func _update_effects(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			status_toast_label.visible = false
	for i in range(impact_rings.size() - 1, -1, -1):
		impact_rings[i]["t"] = float(impact_rings[i]["t"]) + delta * 4.2
		if float(impact_rings[i]["t"]) >= 1.0:
			impact_rings.remove_at(i)

func _show_toast(message: String, color: Color, duration: float = 1.0) -> void:
	status_toast_label.text = message
	status_toast_label.modulate = color
	status_toast_label.visible = true
	toast_timer = duration

func _spawn_ring(world_pos: Vector2, color: Color, max_radius: float) -> void:
	impact_rings.append({
		"pos": world_pos,
		"color": color,
		"max_r": max_radius,
		"t": 0.0,
	})

func _on_player_attack_swing(action_id: int, origin: Vector2, direction: Vector2, attack_range: float, half_angle_rad: float, damage: int) -> void:
	if not session.is_playing():
		return
	var landed := boss.check_player_melee_hit(action_id, origin, direction, attack_range, half_angle_rad, damage)
	_play_cue(&"swing")
	if landed:
		_spawn_ring(boss.get_body_center(), Color("62f7db"), 104.0)

func _on_boss_damage_player_requested(amount: int, action_id: int, source_pattern: StringName) -> void:
	if not session.is_playing():
		return
	var applied := player.apply_damage(amount, action_id)
	if applied:
		var label := "피격 -%d" % amount
		match source_pattern:
			&"glasses_beam":
				label = "안경 빔 피격 -%d" % amount
			&"code_transmission":
				label = "코드 전송 피격 -%d" % amount
			&"error_zone":
				label = "오류 구역 피격 -%d" % amount
			&"mic_shockwave":
				label = "마이크 음파 피격 -%d" % amount
		_show_toast(label, Color("ff6b81"), 0.9)
		_spawn_ring(player.get_body_center(), Color("ff5d73"), 84.0)

func _on_player_parry_succeeded(world_pos: Vector2) -> void:
	_play_cue(&"parry")
	_show_toast("패링 성공! 코드 반사!", Color("ffe66d"), 1.0)
	_spawn_ring(world_pos, Color("ffe66d"), 126.0)

func _on_boss_stunned(duration: float) -> void:
	_show_toast("보스 경직 (%.1f초)! 좌클릭 반격!" % duration, Color("ffe66d"), 1.4)
	_spawn_ring(boss.get_body_center(), Color("c59dff"), 144.0)

func _on_boss_damaged(amount: int, _action_id: int) -> void:
	_show_toast("기본 공격 명중 -%d" % amount, Color("62f7db"), 0.65)

func _on_player_damaged(_amount: int, _action_id: int) -> void:
	_play_cue(&"hit")

func _on_player_hp_changed(current_hp: int, max_hp: int) -> void:
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = current_hp
	player_hp_label.text = "HP %d / %d" % [current_hp, max_hp]

func _on_boss_hp_changed(current_hp: int, max_hp: int) -> void:
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = current_hp
	boss_hp_label.text = "%d / %d" % [current_hp, max_hp]

func _on_boss_state_changed(new_state: int, pattern_name: String, hint_text: String) -> void:
	if new_state == BossController.State.TELEGRAPH:
		_play_cue(&"warning")
	if hint_text.is_empty():
		pattern_label.text = pattern_name
	else:
		pattern_label.text = "%s  |  %s" % [pattern_name, hint_text]

func _on_time_changed(remaining_seconds: float, _max_seconds: float) -> void:
	var total_sec := int(ceil(remaining_seconds))
	var mins := total_sec / 60
	var secs := total_sec % 60
	timer_label.text = "%02d:%02d" % [mins, secs]

func _on_player_defeated() -> void:
	session.finish_defeat("플레이어 체력 소진")

func _on_boss_defeated() -> void:
	session.finish_victory("보스 처치 완료!")

func _on_session_state_changed(new_state: int, reason: String) -> void:
	if new_state == GameSession.State.PLAYING:
		player.set_controls_enabled(true)
		boss.set_active_enabled(true)
		result_overlay.visible = false
		return

	player.set_controls_enabled(false)
	boss.set_active_enabled(false)
	result_overlay.visible = true
	if new_state == GameSession.State.VICTORY:
		result_title_label.text = "승리!"
		result_title_label.modulate = Color("62f7db")
	else:
		result_title_label.text = "실패"
		result_title_label.modulate = Color("ff6b81")
	result_detail_label.text = "%s\n소요 시간: %.1f초  |  남은 플레이어 HP: %d" % [reason, session.get_elapsed_time(), player.hp]
	result_hint_label.text = "Enter 키를 눌러 다시 시작"

func _play_cue(cue: StringName) -> void:
	if AudioServer.get_driver_name() == "Dummy":
		return
	if cue == &"warning" or cue == &"parry":
		music_duck_remaining = 0.36
	var audio: AudioStreamPlayer = cue_players[cue]
	audio.play()


func _update_music(delta: float) -> void:
	if not night_music.playing:
		return
	music_duck_remaining = maxf(music_duck_remaining - delta, 0.0)
	var target_db := MUSIC_LEVEL_DB
	if not session.is_playing():
		target_db = MUSIC_SILENT_DB
	elif music_duck_remaining > 0.0:
		target_db += MUSIC_DUCK_DB
	var rate := 100.0 if target_db < night_music.volume_db else 38.0
	night_music.volume_db = move_toward(night_music.volume_db, target_db, rate * delta)
	if not session.is_playing() and night_music.volume_db <= MUSIC_SILENT_DB:
		night_music.stop()

func _draw_floor_hazards(canvas: CanvasItem) -> void:
	if boss != null:
		boss.draw_floor_hazards(canvas)

func _draw_upper_hazards(canvas: CanvasItem) -> void:
	if boss != null:
		boss.draw_upper_hazards(canvas)
	for ring in impact_rings:
		var t: float = ring["t"]
		var col: Color = ring["color"]
		var r: float = lerpf(24.0, float(ring["max_r"]), t)
		canvas.draw_arc(ring["pos"], r, 0.0, TAU, 32, Color(col.r, col.g, col.b, 1.0 - t), 6.0)

class_name BoothMenu
extends RefCounted
## Hit areas share the same 1920x1080 viewport coordinates as the HUD.
enum Page { HOME, HELP, OPTIONS }
const HOME_HELP := Rect2(108,818,306,85)
const HOME_OPTIONS := Rect2(435,818,306,85)
const CONTINUE := Rect2(615,395,690,98)
const PAUSE_HELP := Rect2(615,520,332,86)
const PAUSE_OPTIONS := Rect2(973,520,332,86)
const PAUSE_TITLE := Rect2(615,635,690,86)
const RESULT_TITLE := Rect2(745,830,430,65)
const BACK := Rect2(1296,808,325,78)
const MUSIC := Rect2(820,320,755,80)
const EFFECTS := Rect2(820,412,755,80)
const AUDIO := Rect2(820,504,755,80)
const DISPLAY := Rect2(820,596,755,80)
const CALM := Rect2(820,688,755,80)
const SETTINGS_FILE := "user://festival-volumes.cfg"
var hud: Node2D
var game: Node
var page := Page.HOME
var stick_axis := -1
var stick_step := -1000
var focus := -1
var hover := -1
var music := 8
var effects := 8
var persistent := false
## "섬광 줄이기"
var calm := false

func _init(owner_hud: Node2D, arena: Node) -> void:
	hud = owner_hud
	game = arena
	# Automated runs use a custom SceneTree and never write the player's settings.
	persistent = game.get_tree().get_script() == null and not OS.has_feature("movie")
	if persistent:
		var prefs := ConfigFile.new()
		if prefs.load(SETTINGS_FILE) == OK:
			music = clampi(int(prefs.get_value("volume","music",8)),0,10)
			effects = clampi(int(prefs.get_value("volume","effects",8)),0,10)
			calm = bool(prefs.get_value("comfort","calm",false))
			game.mode = clampi(int(prefs.get_value("booth","mode",game.FESTIVAL)),0,game.MODES.size()-1)

func save() -> void:
	if persistent:
		var prefs := ConfigFile.new()
		prefs.set_value("volume","music",music)
		prefs.set_value("volume","effects",effects)
		prefs.set_value("comfort","calm",calm)
		prefs.set_value("booth","mode",game.mode)
		if prefs.save(SETTINGS_FILE) != OK:
			push_warning("Volumes will apply for this session only.")

func reset() -> void:
	page = Page.HOME
	focus = -1
	hover = -1
	hud.queue_redraw()

func _areas() -> Array:
	if page == Page.HELP:
		return [BACK]
	if page == Page.OPTIONS:
		return [MUSIC, EFFECTS, AUDIO, DISPLAY, CALM, BACK]
	if game.paused:
		return [CONTINUE, PAUSE_HELP, PAUSE_OPTIONS, PAUSE_TITLE]
	if game.session.state == GameSession.State.READY:
		return [hud.START_BUTTON, HOME_HELP, HOME_OPTIONS]
	return [hud.RETRY_BUTTON, RESULT_TITLE]

func _under(point: Vector2) -> int:
	var areas := _areas()
	for i in areas.size():
		if areas[i].has_point(point):
			return i
	return -1

func _volume(row: int, change: int, point: Vector2) -> void:
	var level := music if row == 0 else effects
	if change != 0:
		level += change
	elif point.x <= 921:
		level -= 1
	elif point.x >= 1453:
		level += 1
	else:
		level = clampi(floori((point.x-933.0)/51.0)+1,1,10)
	if row == 0:
		music = clampi(level,0,10)
	else:
		effects = clampi(level,0,10)
	game.refresh_volume()
	save()

func _activate(index: int, point: Vector2 = Vector2.ZERO, change: int = 0) -> void:
	var rect: Rect2 = _areas()[index]
	if rect == BACK:
		reset()
	elif rect == HOME_HELP or rect == PAUSE_HELP:
		hover = -1
		page = Page.HELP
		focus = 0
	elif rect == HOME_OPTIONS or rect == PAUSE_OPTIONS:
		hover = -1
		page = Page.OPTIONS
		focus = 0
	elif rect == PAUSE_TITLE or rect == RESULT_TITLE:
		game.reset_round(true)
	elif rect == CONTINUE:
		game._set_paused(false)
		if point != Vector2.ZERO:
			game.consume_click()
	elif rect == DISPLAY:
		game.toggle_screen()
	elif rect == CALM:
		calm = not calm
		game.refresh_comfort()
		save()
	elif rect == AUDIO:
		game.toggle_mute()
	elif rect == MUSIC or rect == EFFECTS:
		_volume(index, change, point)
	else:
		game.start_requested = true
		game.start_by_click = point != Vector2.ZERO
	hud.queue_redraw()

func handle(event: InputEvent) -> void:
	if game.start_requested:
		return
	if game.session.is_playing() and not game.paused:
		return
	if game.ending_left > 0.0:
		# Once the stamp is down, Enter or a click goes on to the results.
		if event.is_action_pressed("restart") or event.is_action_pressed("attack"):
			game.advance_ending()
			hud.queue_redraw()
		return
	if event is InputEventMouseMotion:
		hover = _under(event.position)
		focus = -1
		hud.queue_redraw()
		return
	if event is InputEventJoypadMotion:
		# An analog stick sends many events for one push: one push, one step.
		var pushed := absf(event.axis_value) > 0.5
		if not pushed:
			if stick_axis == event.axis:
				stick_axis = -1
			return
		if stick_axis >= 0:
			return
		stick_axis = event.axis
	if event is InputEventMouseButton and event.is_action_pressed("attack"):
		var index := _under(event.position)
		if index >= 0:
			_activate(index,event.position)
		return
	if event.is_action_pressed("pause_round"):
		if page != Page.HOME:
			reset()
		elif game.paused:
			game._set_paused(false)
		return
	if page == Page.HOME:
		if game.session.state == GameSession.State.READY or game.paused:
			if event.is_action_pressed("show_help"):
				_activate(1)
				return
			if event.is_action_pressed("show_settings"):
				_activate(2)
				return
		if event.is_action_pressed("return_to_title") and game.session.state != GameSession.State.READY:
			game.reset_round(true)
			return
	var dx := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	var dy := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
	if (dx != 0 or dy != 0) and (event is InputEventJoypadMotion or event is InputEventJoypadButton):
		# The booth's stick reports each push twice, as an axis and as a hat.
		var now := Time.get_ticks_msec()
		if now - stick_step < 120:
			return
		stick_step = now
	if page == Page.OPTIONS and dx != 0 and focus in [0,1]:
		_activate(focus,Vector2.ZERO,dx)
	elif dx != 0 or dy != 0:
		hover = -1
		if page == Page.OPTIONS and focus < 0:
			focus = 0 if dx + dy > 0 else _areas().size() - 1
		else:
			focus = posmod(maxi(focus,0)+dx+dy,_areas().size())
	elif event is InputEventJoypadButton and event.is_action_pressed("parry") and (page != Page.HOME or game.paused):
		# The parry button also goes back.
		if page != Page.HOME:
			reset()
		else:
			game._set_paused(false)
	elif event.is_action_pressed("restart") or event is InputEventJoypadButton and event.is_action_pressed("attack"):
		if page == Page.OPTIONS and focus < 0:
			return
		if page == Page.OPTIONS and focus in [0,1]:
			_activate(focus,Vector2.ZERO,1)
		else:
			_activate(maxi(focus,0))
	hud.queue_redraw()

func button(rect: Rect2, key: String, title: String, accent: Color, primary: bool = false) -> void:
	var selected := _areas().find(rect) in [focus,hover]
	var pos := rect.position
	var bright := accent if not selected else hud.PALE as Color
	var back: Color = bright if primary else (hud.TRACK if selected else hud.PANEL)
	var ink: Color = hud.NIGHT if primary else hud.PALE
	hud.draw_rect(Rect2(pos + Vector2(6,7),rect.size), Color("080b20"))
	hud.draw_rect(rect,back)
	if selected or not primary:
		hud.draw_rect(rect,accent if selected else hud.TRACK,false,4)
	var y := rect.get_center().y
	var cap := 127.0 if key.length() > 3 else (83.0 if key.length() > 1 else 48.0)
	hud._box(pos.x+25,y-22,cap,44,hud.NIGHT)
	hud._txt(pos.x+25+cap/2,y+10,key,28,accent,true)
	hud._txt(pos.x+cap+49,y+(16 if primary else 12),title,48 if primary else 36,ink)
	if primary:
		var x := rect.end.x - 55.0 + sin(hud.elapsed*4)*6.0
		hud.draw_colored_polygon(PackedVector2Array([Vector2(x,y-17),Vector2(x+19,y),Vector2(x,y+17)]),ink)

func title_actions() -> void:
	button(hud.START_BUTTON,"ENTER","도전 시작",hud.MINT,true)
	button(HOME_HELP,"H","조작법",hud.MINT)
	button(HOME_OPTIONS,"O","설정",hud.MINT)

func pause() -> void:
	hud._box(0,0,1920,1080,Color("080a21dc"))
	hud._box(490,202,940,626,hud.NIGHT)
	hud._box(490,202,940,10,hud.MINT)
	hud._txt(960,332,"일시 정지",78,hud.PALE,true)
	button(CONTINUE,"ESC","계속하기",hud.MINT,true)
	button(PAUSE_HELP,"H","조작법",hud.MINT)
	button(PAUSE_OPTIONS,"O","설정",hud.MINT)
	button(PAUSE_TITLE,"T","처음으로",hud.ROSE)
	hud._txt(960,781,"처음으로 돌아가면 이번 도전은 끝납니다",26,hud.MUTED,true)

func draw_page() -> void:
	hud._box(0,0,1920,1080,Color("07091bf2"))
	hud._box(244,156,1440,792,Color("030513"))
	hud._box(232,144,1440,792,hud.NIGHT)
	hud._box(232,144,1440,10,hud.MINT)
	hud._txt(310,257,"조작법" if page==Page.HELP else "설정",66,hud.PALE)
	hud._txt(1400,242,"NIGHT LAB",30,hud.MINT)
	hud._box(308,288,1284,4,hud.TRACK)
	if page == Page.HELP:
		_help()
	else:
		_options()
	button(BACK,"ESC","돌아가기",hud.MINT)

func _help() -> void:
	var lessons := [
		["WASD","이동","발밑 흰 점을 경고 밖으로"],
		["SPACE","대시","빔을 가로질러 회피"],
		["좌클릭","근접 공격","꾹 누르면 보스를 자동 조준"],
		["우클릭","패링","하얀 원이 노랗게 변할 때"],
		["FIX","수정 키","바닥의 키를 밟아 큰 피해"],
		["주황 원","아드레날린","보스 옆에서 차오르면 공격 폭발"]]
	for i in lessons.size():
		var x := 308 + (i%2)*656
		var y := 327 + (i/2)*148
		var hue: Color = hud.GOLD if i == 3 else hud.MINT
		hud._box(x,y,623,132,hud.PANEL)
		hud._box(x+24,y+34,141,64,hud.NIGHT)
		hud._txt(x+94,y+77,lessons[i][0],30,hue,true)
		hud._txt(x+190,y+53,lessons[i][1],33,hud.PALE)
		hud._txt(x+190,y+98,lessons[i][2],27,hud.MUTED)
	hud._txt(315,835,"패링  +%d HP      FIX  +%d HP  ·  최대 %d 피해" % [game.PARRY_HEAL,game.FIX_HEAL,game.boss.dealt(game.boss.FIX_DAMAGE)],30,hud.MINT)
	hud._txt(315,880,"머리 옆에 금색 마름모가 뜬 공격은 우클릭으로 받아친다",27,hud.MUTED)

func _options() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	for i in 5:
		var rect: Rect2 = _areas()[i]
		var y := rect.get_center().y
		hud._txt(335,y+14,["배경 음악","효과음","음소거    M","전체 화면    F11","섬광 줄이기"][i],36,hud.PALE)
		hud.draw_rect(rect,hud.PANEL)
		if focus == i or hover == i:
			hud.draw_rect(rect,hud.MINT,false,4)
		if i < 2:
			var level := music if i == 0 else effects
			hud._txt(869,y+14,"-",44,hud.MINT,true)
			for j in 10:
				hud._box(933+j*51,y-13,43,26,hud.MINT if j<level else hud.TRACK)
			hud._txt(1509,y+14,"+",44,hud.MINT,true)
			hud._txt(710,y+10,"%d%%" % (level*10),30,hud.MUTED,true)
		else:
			var on: bool = [game.muted,full,calm][i-2]
			hud._txt(1198,y+13,"켜짐" if on else "꺼짐",36,hud.MINT if on else hud.MUTED,true)
	hud._txt(327,857,"위아래  항목 이동     좌우  음량 조절     Enter  선택",28,hud.MUTED)

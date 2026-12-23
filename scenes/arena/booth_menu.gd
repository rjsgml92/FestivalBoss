class_name BoothMenu
extends RefCounted
## Hit areas share the same 1920x1080 viewport coordinates as the HUD.
enum Page { HOME, HELP, OPTIONS, RANKING, RESET_CONFIRM }
const HOME_HELP := Rect2(108,818,199,85)
const HOME_OPTIONS := Rect2(325,818,199,85)
const HOME_RANKING := Rect2(542,818,199,85)
const RESET_YES := Rect2(590,616,350,88)
const RESET_NO := Rect2(980,616,350,88)
const CONTINUE := Rect2(615,395,690,98)
const PAUSE_HELP := Rect2(615,520,332,86)
const PAUSE_OPTIONS := Rect2(973,520,332,86)
const PAUSE_TITLE := Rect2(615,635,690,86)
const RESULT_TITLE := Rect2(745,830,430,65)
const BACK := Rect2(1296,808,325,78)
const MUSIC := Rect2(820,320,755,80)
const EFFECTS := Rect2(820,412,755,80)
const DISPLAY := Rect2(820,504,755,80)
const CALM := Rect2(820,596,755,80)
const SETTINGS_FILE := "user://festival-volumes.cfg"
var hud: Node2D
var game: Node
var page := Page.HOME
## 0 = time ranking (fastest seconds), 1 = grade + percent ranking (toggled with key 3 on RANKING page)
var ranking_mode := 0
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
	if page == Page.HELP or page == Page.RANKING:
		return [BACK]
	if page == Page.OPTIONS:
		return [MUSIC, EFFECTS, DISPLAY, CALM, BACK]
	if page == Page.RESET_CONFIRM:
		return [RESET_YES, RESET_NO]
	if game.paused:
		return [CONTINUE, PAUSE_HELP, PAUSE_OPTIONS, PAUSE_TITLE]
	if game.session.state == GameSession.State.READY:
		return [hud.START_BUTTON, HOME_HELP, HOME_OPTIONS, HOME_RANKING]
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
	if rect == BACK or rect == RESET_NO:
		reset()
	elif rect == RESET_YES:
		game.clear_todays_rankings()
		reset()
	elif rect == HOME_HELP or rect == PAUSE_HELP:
		hover = -1
		page = Page.HELP
		focus = 0
	elif rect == HOME_OPTIONS or rect == PAUSE_OPTIONS:
		hover = -1
		page = Page.OPTIONS
		focus = 0
	elif rect == HOME_RANKING:
		hover = -1
		game.refresh_rankings()
		ranking_mode = 0
		page = Page.RANKING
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
	if event is InputEventKey and event.pressed and not event.echo:
		if page == Page.HOME and game.session.state == GameSession.State.READY and not game.paused and event.physical_keycode == KEY_L:
			_activate(3)
			return
		if page == Page.RANKING and event.physical_keycode in [KEY_3, KEY_KP_3]:
			ranking_mode = 1 - ranking_mode
			hud.queue_redraw()
			return
		if page in [Page.HOME, Page.RANKING] and game.session.state == GameSession.State.READY and not game.paused and event.physical_keycode in [KEY_9, KEY_KP_9]:
			hover = -1
			page = Page.RESET_CONFIRM
			focus = 1 # default to "아니오" for safety
			hud.queue_redraw()
			return
		if page == Page.RESET_CONFIRM:
			if event.physical_keycode == KEY_Y:
				_activate(0)
				return
			if event.physical_keycode == KEY_N:
				_activate(1)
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
	var compact := not primary and rect.size.x <= 220.0
	var cap := 42.0 if compact else (127.0 if key.length() > 3 else (83.0 if key.length() > 1 else 48.0))
	var pad_x := 16.0 if compact else 25.0
	hud._box(pos.x+pad_x,y-22,cap,44,hud.NIGHT)
	hud._txt(pos.x+pad_x+cap/2,y+10,key,24 if compact else 28,accent,true)
	var title_x := pos.x + pad_x + cap + (14.0 if compact else 24.0)
	hud._txt(title_x,y+(16 if primary else (10 if compact else 12)),title,48 if primary else (30 if compact else 36),ink)
	if primary:
		var x := rect.end.x - 55.0 + sin(hud.elapsed*4)*6.0
		hud.draw_colored_polygon(PackedVector2Array([Vector2(x,y-17),Vector2(x+19,y),Vector2(x,y+17)]),ink)

func title_actions() -> void:
	button(hud.START_BUTTON,"ENTER","도전 시작",hud.MINT,true)
	button(HOME_HELP,"H","조작법",hud.MINT)
	button(HOME_OPTIONS,"O","설정",hud.MINT)
	button(HOME_RANKING,"L","랭킹",hud.GOLD)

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
	if page == Page.RESET_CONFIRM:
		_reset_confirm()
		return
	hud._box(0,0,1920,1080,Color("07091bf2"))
	hud._box(244,156,1440,792,Color("030513"))
	hud._box(232,144,1440,792,hud.NIGHT)
	if page == Page.RANKING:
		hud._box(232,144,720,10,hud.MINT)
		hud._box(952,144,720,10,hud.GOLD)
	else:
		hud._box(232,144,1440,10,hud.MINT)
	var heading := ("오늘의 랭킹 · 등급" if ranking_mode == 1 else "오늘의 랭킹 · 시간") if page == Page.RANKING else ("조작법" if page == Page.HELP else "설정")
	hud._txt(310,257,heading,60 if page == Page.RANKING else 66,hud.PALE)
	if page == Page.RANKING:
		var rank_sub := "RANK + % TOP 10" if ranking_mode == 1 else "TIME TOP 10"
		hud._txt(1310,242,rank_sub,28,hud.GOLD)
	hud._box(308,288,1284,4,hud.TRACK)
	if page == Page.HELP:
		_help()
	elif page == Page.RANKING:
		_ranking()
	else:
		_options()
	button(BACK,"ESC","돌아가기",hud.MINT)

func _ranking() -> void:
	var fest_active: bool = not game.wild() and game.mode == game.FESTIVAL
	var wild_active: bool = game.wild()
	var cols := [
		{"x": 308.0, "title": "축제 모드", "accent": hud.MINT, "active": fest_active, "times": game.festival_ranking, "ranks": game.festival_rank_entries},
		{"x": 968.0, "title": "폭주 모드", "accent": hud.GOLD, "active": wild_active, "times": game.wild_ranking, "ranks": game.wild_rank_entries},
	]
	var col_w := 624.0
	hud._box(949.0, 310.0, 2.0, 472.0, hud.TRACK)
	for col in cols:
		var cx: float = col["x"]
		var accent: Color = col["accent"]
		var active: bool = col["active"]
		var times: Array = col["times"]
		var ranks: Array = col["ranks"]
		var total_count: int = ranks.size() if ranking_mode == 1 else times.size()
		hud._box(cx, 310.0, col_w, 52.0, Color(accent, 0.22 if active else 0.10))
		hud._box(cx, 310.0, 6.0, 52.0, accent)
		if active:
			hud.draw_rect(Rect2(cx, 310.0, col_w, 52.0), Color(accent, 0.8), false, 2.0)
		hud._txt(cx + 22.0, 346.0, col["title"], 30, accent if active else hud.PALE)
		var count_txt := "오늘 %d명 통과" % total_count
		var cw: float = hud.FONT.get_string_size(count_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		hud._txt(cx + col_w - cw - 18.0, 344.0, count_txt, 22, hud.PALE if total_count > 0 else hud.MUTED)
		var row_top := 372.0
		var row_h := 41.0
		for i in 10:
			var ry := row_top + i * row_h
			var has_entry := i < total_count
			if i == 0 and has_entry:
				hud._box(cx, ry, col_w, row_h - 4.0, Color(accent, 0.16))
				hud._box(cx, ry, 5.0, row_h - 4.0, accent)
			elif i % 2 == 0:
				hud._box(cx, ry, col_w, row_h - 4.0, Color(hud.PANEL, 0.65))
			var rank_col: Color = hud.GOLD if i == 0 else (Color("dce6ff") if i == 1 else (hud.ORANGE if i == 2 else hud.MUTED))
			if not has_entry:
				rank_col = Color(hud.MUTED, 0.42)
			var base_y := ry + 27.0
			hud._txt(cx + 22.0, base_y, "%2d위" % (i + 1), 24, rank_col)
			if not has_entry:
				var dash_w: float = hud.FONT.get_string_size("---", HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
				hud._txt(cx + col_w - dash_w - 22.0, base_y, "---", 25, Color(hud.TRACK, 0.85))
			elif ranking_mode == 1:
				var entry: Dictionary = ranks[i]
				var g: String = entry["grade"]
				var pct: int = int(entry["percent"])
				var t_val: float = float(entry["time"])
				var gcol: Color = game.GRADE_COLORS.get(g, hud.PALE)
				var time_str := "(%.1f초)" % t_val
				var tw: float = hud.FONT.get_string_size(time_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
				hud._txt(cx + col_w - tw - 20.0, base_y - 1.0, time_str, 20, hud.MUTED)
				var pct_str := "%d%%" % pct
				var pw: float = hud.FONT.get_string_size(pct_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
				var px := cx + col_w - tw - 34.0 - pw
				hud._txt(px, base_y, pct_str, 24, hud.PALE)
				var badge_x := px - 52.0
				hud._box(badge_x, ry + 5.0, 40.0, 27.0, hud.NIGHT)
				hud.draw_rect(Rect2(badge_x, ry + 5.0, 40.0, 27.0), gcol, false, 2.0)
				hud._txt(badge_x + 20.0, base_y - 1.0, g, 23, gcol, true)
			else:
				var val_str := "%.1f초" % float(times[i])
				var val_col: Color = accent if i == 0 else hud.PALE
				var vw: float = hud.FONT.get_string_size(val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
				hud._txt(cx + col_w - vw - 22.0, base_y, val_str, 25, val_col)
	var mode_name: String = game.MODES[game.mode].name
	var toggle_label := "[3] 시간 랭킹 보기" if ranking_mode == 1 else "[3] 등급·퍼센트 랭킹 보기"
	hud._txt(312.0, 840.0, "현재 모드: %s 모드   (F2 전환)" % mode_name, 24, hud.GOLD if wild_active else hud.MINT)
	hud._txt(312.0, 874.0, toggle_label, 22, hud.PALE)

func _reset_confirm() -> void:
	hud._box(0,0,1920,1080,Color("06081ae6"))
	hud._box(520,278,892,486,Color("030513"))
	hud._box(508,266,892,486,hud.NIGHT)
	hud._box(508,266,892,10,hud.ROSE)
	hud.draw_rect(Rect2(508,266,892,486),Color(hud.ROSE,0.55),false,3)
	hud._txt(954,354,"랭킹 초기화 경고",52,hud.ROSE,true)
	hud._box(568,382,772,3,hud.TRACK)
	hud._txt(954,446,"정말 초기화하시겠습니까?",40,hud.PALE,true)
	hud._txt(954,502,"축제 모드 · 폭주 모드 1~10위 랭킹과",27,hud.GOLD,true)
	hud._txt(954,540,"오늘 클리어 횟수 및 최고 기록이 함께 초기화됩니다.",27,hud.GOLD,true)
	hud._txt(954,580,"(초기화된 기록은 되돌릴 수 없습니다)",22,hud.MUTED,true)
	button(RESET_YES,"Y","예",hud.ROSE)
	button(RESET_NO,"ESC","아니오",hud.MINT)

func _help() -> void:
	var lessons := [
		["WASD","이동","발밑 흰 점을 경고 밖으로"],
		["SPACE","대시","빔·장판을 가로질러 회피"],
		["좌클릭","근접 공격","꾹 누르면 보스를 자동 조준"],
		["우클릭","패링","흑백 공격이 닿는 순간 받아치기"],
		["R","강타 (파훼)","검붉은 궤적에 맞히면 패턴 파훼·1.3초 기절"],
		["ADR","아드레날린","보스 근처 충전 · 10초 공력 1.5배·공속 2배"]] if game.wild() else [
		["WASD","이동","발밑 흰 점을 경고 밖으로"],
		["SPACE","대시","빔을 가로질러 회피"],
		["좌클릭","근접 공격","꾹 누르면 보스를 자동 조준"],
		["우클릭","패링","하얀 원이 노랗게 변할 때"]]
	if game.wild():
		for i in lessons.size():
			var x := 308 + (i%2)*656
			var y := 327 + (i/2)*148
			var hue: Color = Color("ffffff") if i == 3 else (Color("ff3052") if i == 4 else (hud.ORANGE if i == 5 else hud.MINT))
			hud._box(x,y,623,132,hud.PANEL)
			hud._box(x+24,y+34,141,64,hud.NIGHT)
			hud._txt(x+94,y+77,lessons[i][0],30,hue,true)
			hud._txt(x+190,y+53,lessons[i][1],33,hud.PALE)
			hud._txt(x+190,y+98,lessons[i][2],24 if i >= 4 else 27,hud.MUTED)
		hud._txt(315,835,"패링  +%d HP · %d 반사     R 강타  쿨타임 20초 · 궤적 파훼 시 1.3초 기절" % [game.PARRY_HEAL, game.boss.REFLECT_DAMAGE],28,hud.MINT)
		hud._txt(315,876,"검붉은 보스 궤적이 떠 있을 때 R 강타를 맞히면 공격을 즉시 파훼합니다",26,Color("ff3052"))
		return
	for i in lessons.size():
		var x := 308 + (i%2)*656
		var y := 340 + (i/2)*190
		var hue: Color = hud.GOLD if i == 3 else hud.MINT
		hud._box(x,y,623,160,hud.PANEL)
		hud._box(x+24,y+48,141,64,hud.NIGHT)
		hud._txt(x+94,y+91,lessons[i][0],30,hue,true)
		hud._txt(x+190,y+68,lessons[i][1],36,hud.PALE)
		hud._txt(x+190,y+114,lessons[i][2],27,hud.MUTED)
	hud._txt(315,770,"선생님 머리 옆에 금색 마름모가 뜨면 우클릭으로 받아칠 수 있다",30,hud.GOLD)

func _options() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	for i in 4:
		var rect: Rect2 = _areas()[i]
		var y := rect.get_center().y
		hud._txt(335,y+14,["배경 음악","효과음","전체 화면    F11","섬광 줄이기"][i],36,hud.PALE)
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
			var on: bool = [full,calm][i-2]
			hud._txt(1198,y+13,"켜짐" if on else "꺼짐",36,hud.MINT if on else hud.MUTED,true)
	hud._txt(327,857,"위아래  항목 이동     좌우  음량 조절     Enter  선택",28,hud.MUTED)

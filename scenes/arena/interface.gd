extends Node2D

const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const PORTRAIT := preload("res://assets/sprites/instructor_portrait.png")
const SHEET := preload("res://assets/sprites/student.png")
const NIGHT := Color("101127")
const PANEL := Color("1c1e39")
const PLUM := Color("352240")
const TRACK := Color("363956")
const RUBY := Color("ef1542")
const ROSE := Color("ff526a")
const MINT := Color("49f6d1")
const GOLD := Color("ffdb67")
const PALE := Color("fff5dc")
const MUTED := Color("abb7d9")
const PATTERNS := {
	&"glasses_beam": ["안경 빔", "빔을 가로질러 대시"],
	&"code_transmission": ["코드 전송", "금색이 닿을 때 우클릭"],
	&"red_compile": ["오류 컴파일", "빨간 선 옆으로 이동"],
	&"error_zone": ["오류 구역", "발밑의 네모에서 탈출"],
	&"mic_shockwave": ["마이크 음파", "보스와 거리 벌리기"],
	&"matrix_cross": ["교차 삭제", "대각선으로 탈출"],
	&"data_drop": ["데이터 낙하", "원 밖으로 이동"],
}
var game: Node
var boss: BossController
var player: PlayerController
var session: GameSession
var elapsed := 0.0
var hp_lag := 1.0
var hp_ratio := 1.0
var life := 100
var seconds := 180

func bind(arena: Node) -> void:
	game = arena
	boss = game.boss
	player = game.player
	session = game.session
	boss.hp_changed.connect(func(hp: int, maximum: int): hp_ratio = float(hp) / maximum)
	player.hp_changed.connect(func(hp: int, _maximum: int): life = hp)
	session.time_changed.connect(func(t: float, _duration: float): seconds = ceili(t))
	queue_redraw()

func reset_round() -> void:
	hp_lag = 1.0
	elapsed = 0.0

func advance(delta: float) -> void:
	elapsed += delta
	hp_lag = move_toward(hp_lag, hp_ratio, 0.075 * delta)
	queue_redraw()

func pattern_name(id: StringName) -> String:
	return PATTERNS.get(id, ["",""])[0]

func _txt(x: float, baseline: float, msg: String, size: int, color: Color, centered: bool = false) -> void:
	if centered:
		x -= FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x / 2
	draw_string(FONT, Vector2(roundf(x),baseline),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _box(x: float,y: float,w: float,h: float,color: Color) -> void:
	draw_rect(Rect2(x,y,w,h),color)

func _draw() -> void:
	if not game:
		return
	if session.state == GameSession.State.READY:
		_title()
	elif game.paused:
		_screen("일시 정지", "ESC를 눌러 계속", MINT)
	elif not session.is_playing() and not (session.state == GameSession.State.VICTORY and game.burst_left > 0.12):
		_results()
	else:
		_combat()
		if game.burst_left > 0:
			_burst_label()
		if boss.state == BossController.State.TRANSITION:
			_transition()

func _title() -> void:
	_box(0,0,1920,1080,NIGHT)
	for y in range(0,1080,48):
		_box(0,y,1920,2,Color("1b1930"))
	for x in range(0,1920,48):
		_box(x,0,2,1080,Color("1b1930"))
	# Sloping pixel edge and rings behind the instructor.
	for j in 46:
		var start := 1260 - j*11
		_box(start,24*j,1920-start,24,RUBY)
		_box(start-29,24*j,10,24,ROSE)
	for r in range(252,754,84):
		draw_arc(Vector2(1500,517),r,0,TAU,72,Color("a70c39"),9)
	for i in 54:
		var pos := Vector2(915 + (i * 197) % 980, fposmod(i * 139 - elapsed * (13+i%4*9),1050.0))
		var side := float(6+i%4*6)
		draw_rect(Rect2(pos, Vector2(side,side)), Color("ffc99977") if i%2 == 0 else Color("51063199"))
	draw_texture_rect(PORTRAIT,Rect2(895,30,1030,1030),false)
	for j in 5:
		_box(108+j*23,103,14,31,MINT if j<3 else TRACK)
	_txt(246,131,"FESTIVAL BOSS   /   NIGHT LAB",36,MINT)
	_txt(114,339,"정보실의",144,Color("471c3e"))
	_txt(102,327,"정보실의",144,PALE)
	_txt(116,553,"절대자",204,Color("8c123f"))
	_txt(100,537,"절대자",204,ROSE)
	_txt(112,630,"두 번의 시험, 제한 시간은 3분.",36,PALE)
	_txt(112,689,"금색은 패링, 민트색 FIX는 밟아서 반격!",36,MUTED)
	_box(118,766,660,111,Color("07776b"))
	_box(108,755,660,111,MINT)
	_txt(155,829,"ENTER   도전 시작",54,NIGHT)
	var arrow := 683.0 + 9.0 * sin(elapsed*4)
	draw_colored_polygon(PackedVector2Array([Vector2(arrow,788),Vector2(arrow+30,811),Vector2(arrow,834)]),NIGHT)
	_box(0,958,1920,122,Color("0a0b1d"))
	_box(0,958,1920,5,TRACK)
	_txt(108,1034,"WASD  이동     SPACE  대시     좌클릭  근접 공격     우클릭  패링",36,PALE)
	_txt(1480,1031,"F11  전체 화면     M  " + ("소리 켜기" if game.muted else "음소거"),24,MUTED)

func _combat() -> void:
	_box(0,0,1920,78,NIGHT)
	_box(0,78,1920,4,TRACK)
	_box(0,0,9,78,RUBY)
	_box(20,0,96,78,PLUM)
	draw_texture_rect_region(PORTRAIT,Rect2(20,0,96,78),Rect2(149,0,846,687))
	_txt(137,50,boss.BOSS_DISPLAY_NAME,36,PALE)
	_box(426,16,126,46,Color("52213c") if boss.phase == 1 else RUBY)
	_txt(489,46,"PHASE 0%d" % boss.phase,24,PALE,true)
	_box(579,24,798,30,TRACK)
	_box(579,24,roundf(hp_lag*798),30,GOLD)
	_box(579,24,roundf(hp_ratio*798),30,RUBY)
	_box(579,24,roundf(hp_ratio*798),9,ROSE)
	for i in range(1,10):
		_box(579+roundf(i*79.8),24,4,30,NIGHT)
	_box(975,18,6,42,PALE if boss.phase == 1 else TRACK)
	_txt(1491,49,"%d / %d" % [boss.hp,boss.MAX_HP],30,PALE,true)
	_box(1626,16,3,46,TRACK)
	_txt(1770,56,"%02d:%02d" % [seconds/60,seconds%60],48,ROSE if seconds<=30 else PALE,true)
	_box(0,988,1920,92,NIGHT)
	_box(0,985,1920,3,TRACK)
	_box(0,988,9,92,MINT)
	draw_texture_rect_region(SHEET,Rect2(19,982,96,96),Rect2(0,0,40,40))
	_txt(121,1026,"HP  %d" % life,30,PALE)
	var life_color := MINT if life>35 else ROSE
	_box(122,1041,235,17,TRACK)
	_box(122,1041,roundf(2.35*life),17,life_color)
	for i in range(1,4):
		_box(121+i*59,1041,4,17,NIGHT)
	_meter(410, "SPACE  대시", player.get_dash_ready_ratio(), MINT)
	_meter(648, "우클릭  패링", player.get_parry_ready_ratio(), GOLD)
	_meter(886, "좌클릭  공격", 1.0-player.attack_cooldown_timer/player.ATTACK_COOLDOWN, PALE)
	_box(1100,1004,3,57,TRACK)
	_instruction()
	if game.muted:
		_box(1861,15,50,48,PLUM)
		_txt(1886,47,"M",24,ROSE,true)

func _meter(x: int,title: String,ratio: float,tone: Color) -> void:
	_txt(x,1027,title,27,tone if ratio >= 1.0 else MUTED)
	_box(x,1044,183,12,TRACK)
	_box(x,1044,roundf(183*ratio),12,tone if ratio >= 1.0 else MUTED)

func _instruction() -> void:
	var title := "시작"
	var hint := "WASD로 접근하세요"
	var color := MINT
	if boss.state == BossController.State.DEFEATED:
		title = "시험 통과"
		hint = "마지막 오류 해결!"
	elif boss.state == BossController.State.FIX:
		title = "수정 키"
		hint = "FIX를 밟아 200 피해!"
	elif boss.state == BossController.State.TRANSITION:
		title = "영역 전개"
		hint = "잠시 후 공격 재개"
	elif boss.state in [BossController.State.RECOVER,BossController.State.STUNNED]:
		title = "반격 기회"
		hint = "가까이서 좌클릭 유지"
	elif boss.current_pattern != null:
		var id := boss.current_pattern.pattern_id
		title = pattern_name(id)
		hint = PATTERNS[id][1]
		color = GOLD if id == &"code_transmission" else ROSE
		if boss.has_reflected_code_projectile():
			title = "반사 성공"
			hint = "보스에게 접근하세요"
			color = MINT
	_txt(1142,1042,title,36,color)
	_txt(1422,1041,hint,30,PALE)
	if boss.state == BossController.State.TELEGRAPH:
		_box(1142,1057,roundf(746*boss.get_state_progress()),5,color)
	elif boss.state in [BossController.State.STUNNED,BossController.State.RECOVER,BossController.State.FIX]:
		_box(1142,1057,roundf(746*(1-boss.get_state_progress())),5,MINT)

func _burst_label() -> void:
	var t: float = 1.0 - game.burst_left / game.BURST_DURATION
	var y := 240.0 - 45.0*t
	_box(1124,y-72,393,90,Color("101127"))
	_box(1124,y-72,12,90,MINT)
	_txt(1156,y-12,"FIX!",48,MINT)
	_txt(1277,y,"-%d" % game.burst_amount,72,PALE)

func _transition() -> void:
	var t := boss.get_state_progress()
	if t < 0.10 or t > 0.87:
		return
	_box(0,423,1920,207,Color("100c24f5"))
	_box(0,423,1920,6,RUBY)
	_box(0,624,1920,6,RUBY)
	_txt(960,494,"PHASE 02   /   SYSTEM OVERRIDE",36,ROSE,true)
	_txt(960,581,"영역 전개   ·   백색 AI실",72,PALE,true)

func _screen(title: String, sub: String, tone: Color) -> void:
	_box(0,0,1920,1080,Color("07091de0"))
	_box(0,280,1920,520,NIGHT)
	_box(0,279,1920,6,tone)
	_box(0,797,1920,6,tone)
	_txt(960,505,title,108,tone,true)
	_txt(960,630,sub,42,PALE,true)
	_txt(960,727,"M  소리 전환    /    F11  전체 화면",24,MUTED,true)

func _results() -> void:
	var win := session.state == GameSession.State.VICTORY
	var tone := MINT if win else ROSE
	var title := "시험 통과!" if win else ("시간 초과" if seconds == 0 else "도전 실패")
	_box(0,0,1920,1080,Color("06071cd8"))
	_box(294,174,1350,744,Color("0b0a1b"))
	_box(282,162,1350,744,NIGHT)
	_box(282,162,1350,12,tone)
	_txt(960,269,"FESTIVAL BOSS    /    RESULT",36,tone,true)
	_txt(960,421,title,120,PALE,true)
	_txt(960,529,"%.1f초      반사  %d회      FIX  %d회      피격  %d회" % [session.get_elapsed_time(),game.parries,game.fixes,game.hits],36,MUTED,true)
	_box(430,587,1060,3,TRACK)
	var detail := "남은 체력  %d   /   100" % life
	if not win:
		var cause: String = game.last_hit if seconds > 0 else "시간 초과"
		detail = "%s     /     남은 보스 체력  %d" % [cause,boss.hp]
	_txt(960,671,detail,42,tone,true)
	_box(620,741,680,95,tone)
	_txt(960,807,"ENTER   다시 도전",48,NIGHT,true)

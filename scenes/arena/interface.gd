extends Node2D

const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const PORTRAIT := preload("res://assets/sprites/instructor_portrait.png")
const SHEET := preload("res://assets/sprites/duelist.png")
const NIGHT := Color("101127")
const PANEL := Color("1c1e39")
const PLUM := Color("352240")
const TRACK := Color("363956")
const RUBY := Color("ef1542")
const ROSE := Color("ff526a")
const MINT := Color("49f6d1")
const ORANGE := Color("ff8f3a")
const GOLD := Color("ffdb67")
const PALE := Color("fff5dc")
## The student's own two bars: health is green and the dash blue, never the same.
const GREEN := Color("6fe05a")
const SKY := Color("57aeff")
const MUTED := Color("abb7d9")
const BAR := Rect2(436,24,1154,30)
const LIFE := Rect2(121,1038,640,22)
const START_BUTTON := Rect2(108,682,633,104)
const RETRY_BUTTON := Rect2(620,723,680,95)
const PATTERNS := {
	&"red_shift": ["코드 절단", "우클릭 패링 또는 원 밖으로"],
	&"combo_slash": ["연속 참격", "원이 노래지면 우클릭"],
	&"shadow_step": ["배후 습격", "느낌표가 뜰 때마다 멀리 피하기"],
	&"afterimage_rend": ["잔상 폭파", "우클릭 패링 또는 줄 밖으로"],
	&"leap_slam": ["도약 강타", "원과 십자 밖으로 이동"],
	&"glasses_beam": ["안경 빔", "빔을 가로질러 대시"],
	&"code_transmission": ["코드 전송", "금색이 닿을 때 우클릭"],
	&"red_compile": ["오류 컴파일", "선 옆으로 피하거나 우클릭"],
	&"error_zone": ["오류 구역", "발밑의 네모에서 탈출"],
	&"mic_shockwave": ["마이크 음파", "멀어지거나 우클릭 패링"],
	&"matrix_cross": ["교차 삭제", "대각선으로 탈출"],
	&"data_drop": ["데이터 낙하", "원 밖으로 이동"],
}
var menu: BoothMenu
var game: Node
var boss: BossController
var player: PlayerController
var session: GameSession
var elapsed := 0.0
var hp_lag := 1.0
var hp_ratio := 1.0
var life := 100
var heal_flash := 0.0
var heal_from := 0
var heal_gain := 0
const HEAL_SHOW := 1.1
var dash_flash := 0.0
var result_elapsed := 0.0
var seconds := 180

func bind(arena: Node) -> void:
	game = arena
	menu = BoothMenu.new(self,arena)
	boss = game.boss
	player = game.player
	session = game.session
	boss.hp_changed.connect(func(hp: int, maximum: int): hp_ratio = float(hp) / maximum)
	player.hp_changed.connect(func(hp: int, _maximum: int): life = hp)
	session.time_changed.connect(func(t: float, _duration: float): seconds = ceili(t - 0.000001))
	queue_redraw()

func reset_round() -> void:
	menu.reset()
	hp_lag = 1.0
	heal_flash = 0.0
	dash_flash = 0.0
	result_elapsed = 0.0
	elapsed = 0.0

func advance(delta: float) -> void:
	elapsed += delta
	heal_flash = maxf(0,heal_flash-delta)
	dash_flash = maxf(0,dash_flash-delta)
	if session.state == GameSession.State.VICTORY and game.ending_left <= 0.0:
		result_elapsed += delta
	var shown := boss_bar()
	# The new bar fills cleanly: no damage trail from the broken first bar runs ahead of it.
	var refilling := boss.phase == 2 and _refill() > 0.0 and _refill() < 1.0
	hp_lag = shown if shown > hp_lag or refilling else move_toward(hp_lag, shown, (0.15 if boss.hp > 0 else 1.5) * delta)
	queue_redraw()

## The teacher's bar never hints at a second phase: it shows only the first half of the
## health until that breaks, then refills with the domain wave as a new bar.
func boss_bar() -> float:
	var half := float(boss.PHASE_THRESHOLD)
	if boss.phase == 1:
		return clampf((boss.hp - half) / (boss.MAX_HP - half), 0.0, 1.0)
	return clampf(boss.hp / half, 0.0, 1.0) * _refill()

func _refill() -> float:
	if boss.state != BossController.State.TRANSITION:
		return 1.0
	var t := boss.domain_beat()
	return smoothstep(game.DOMAIN_PULSE + 0.1, game.DOMAIN_PULSE + 1.2, t)

func pattern_name(id: StringName) -> String:
	return ExamFX.NAMES.get(id, PATTERNS.get(id, ["",""])[0])

func _txt(x: float, baseline: float, msg: String, size: int, color: Color, centered: bool = false) -> void:
	msg = Pad.words(msg)
	if centered:
		x -= FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x / 2
	draw_string(FONT, Vector2(roundf(x),baseline),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _box(x: float,y: float,w: float,h: float,color: Color) -> void:
	draw_rect(Rect2(x,y,w,h),color)

func _draw() -> void:
	if not game:
		return
	_draw_screen()
	if game.demo != null:
		_demo_banner()

func _draw_screen() -> void:
	if menu.page == BoothMenu.Page.RESET_CONFIRM:
		_title()
		menu.draw_page()
	elif menu.page != BoothMenu.Page.HOME:
		menu.draw_page()
	elif session.state == GameSession.State.READY:
		_title()
	elif game.paused:
		menu.pause()
	elif not session.is_playing() and game.ending_left <= 0.0:
		_results()
	elif game.hall.on:
		game.hall.screen(self)
		if game.dev_mode:
			_mode_label(1888,118)
	elif session.state == GameSession.State.VICTORY and not game.ending_stamped():
		Finale.screen(self,game.ending_age,game.finish_wait,_screen(boss.get_body_center()))
	else:
		if game.intro_left <= 0.0 and boss.state != BossController.State.TRANSITION:
			game.rage.screen(self)
		if boss.exam != null:
			ExamFX.bolts(self,boss.exam,_screen)
		if game.storm_age >= 0.0:
			Storm.screen(self,game.storm_age,boss.position,_screen)
			game.Cinematic.say(self,game.storm_age,Storm.LINE,850.0)
		_combat()
		if game.burst_left > 0:
			_burst_label()
		if game.ending_left > 0.0:
			_ending()
		if game.intro_left > 0.0:
			game.Cinematic.intro(self,game.INTRO_DURATION-game.intro_left,game.INTRO_DURATION,_screen(player.get_body_center()))
			_boss_entry(game.INTRO_DURATION-game.intro_left-game.Cinematic.INTRO_TITLE)
		elif boss.state == BossController.State.TRANSITION:
			game.Cinematic.domain(self,boss.domain_beat(),game.DOMAIN_PULSE)

## Wild mode on the title: clean slanted brand badge across the corner.
func _wild_title() -> void:
	draw_set_transform(Vector2(1580,860),-0.10,Vector2.ONE)
	_box(-300,-92,600,150,Color(NIGHT,0.95))
	_box(-300,-92,600,8,GOLD)
	_box(-300,50,600,8,GOLD)
	_txt(0,18,"폭주 모드",96,GOLD,true)
	draw_set_transform(Vector2.ZERO)

func _demo_banner() -> void:
	var glow := 0.75 + 0.25*sin(elapsed*3.0)
	var y := 884.0
	_box(610,y,700,84,Color(NIGHT,0.92))
	_box(610,y,700,5,GOLD)
	_txt(960,y+56,"시연 중   ·   아무 키나 눌러 도전!",38,Color(GOLD,glow),true)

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
	draw_texture_rect(PORTRAIT,Rect2(895,52,1030,1030),false)
	_txt(114,339,"정보실의",144,Color("471c3e"))
	_txt(102,327,"정보실의",144,PALE)
	_txt(116,553,"절대자",204,Color("8c123f"))
	_txt(100,537,"절대자",204,ROSE)
	_txt(110,624,"3분 안에 보스의 체력을 0으로!",36,PALE)
	menu.title_actions()
	if game.wild():
		_wild_title()
	if not game.ranking.is_empty():
		var top: float = game.ranking[0]
		_txt(110,676,"오늘 %d명 통과   ·   최고 기록 %02d:%04.1f" % [game.ranking.size(), int(top) / 60, fmod(top, 60.0)],30,GOLD)
	else:
		_txt(110,676,"오늘 0명 통과   ·   최고 기록 --:--.-",30,MUTED)
	_txt(110,980,"화면이 번쩍이는 장면이 있습니다.",22,MUTED)
	_txt(110,1010,"불편하면 설정에서 '섬광 줄이기'를 켜세요.",22,MUTED)
	_mode_label(1888,46)

## With the title card the teacher's bar slides in and fills up.
func _boss_entry(t: float) -> void:
	if t < 0.0:
		return
	var filled := smoothstep(0.15,1.25,t)
	draw_set_transform(Vector2(0,roundf(-82.0*(1.0-smoothstep(0.0,0.14,t)))))
	_boss_row(filled,filled)
	draw_set_transform(Vector2.ZERO)

func _boss_row(bar: float, lag: float) -> void:
	_box(0,0,1920,78,NIGHT)
	_box(0,78,1920,4,TRACK)
	_box(0,0,9,78,RUBY)
	_box(20,0,96,78,PLUM)
	draw_texture_rect_region(PORTRAIT,Rect2(20,0,96,78),Rect2(149,0,846,687))
	_txt(137,50,boss.BOSS_DISPLAY_NAME,36,PALE)
	_box(BAR.position.x-5,19,BAR.size.x+10,40,Color("a4a9bd"))
	draw_rect(BAR,Color("242439"))
	_box(BAR.position.x,24,roundf(lag*BAR.size.x),30,GOLD)
	_box(BAR.position.x,24,roundf(bar*BAR.size.x),30,RUBY)
	_box(BAR.position.x,24,roundf(bar*BAR.size.x),9,ROSE)
	if bar > 0.0 and bar < 1.0 and (game.intro_left > 0.0 or boss.phase == 2 and _refill() < 1.0):
		# A new bar charging up: a white edge running ahead of the fill.
		_box(BAR.position.x+roundf(bar*BAR.size.x)-10,24,10,30,PALE)
	_txt(1770,56,"%02d:%02d" % [seconds/60,seconds%60],48,ROSE if seconds<=30 else PALE,true)

func _combat() -> void:
	_boss_row(boss_bar(),hp_lag)
	_box(0,988,1920,92,NIGHT)
	_box(0,985,1920,3,TRACK)
	_box(0,988,9,92,GREEN)
	draw_texture_rect_region(SHEET,Rect2(19,982,96,96),Rect2(0,0,48,48))
	var healing := heal_flash > 0.0
	var life_color := GREEN if life>35 else ROSE
	_txt(LIFE.position.x,1026,"HP  %d" % life,30,GREEN if healing else PALE)
	var cell := LIFE.size.x / 100.0
	draw_rect(LIFE,TRACK)
	_box(LIFE.position.x,LIFE.position.y,roundf(cell*life),LIFE.size.y,life_color)
	if healing:
		# The healed cells blink white, under 3 Hz.
		var blink := int((HEAL_SHOW - heal_flash) * 5.0) % 2 == 0
		_box(LIFE.position.x+cell*heal_from,LIFE.position.y,cell*(life-heal_from),LIFE.size.y,PALE if blink else GREEN)
	if game.wild():
		_meter(900, "SPACE 대시", player.get_dash_ready_ratio(), SKY, true, 200)
		var r_title := "R 강타" if player.skill_cooldown_timer <= 0.0 else "R %ds" % ceili(player.skill_cooldown_timer)
		_meter(1130, r_title, player.get_skill_ready_ratio(), Color("e61c3d"), player.can_start_heavy_skill(), 210)
	else:
		_meter(900, "SPACE 대시", player.get_dash_ready_ratio(), SKY, true, 440)
	if dash_flash>0:
		_box(900,1044,440,12,Color(PALE,dash_flash/0.23))
	_meter(1420, "우클릭 패링", player.get_parry_ready_ratio(), GOLD, player.can_start_parry(), 440)
	_first_look()
	_adrenaline_gauge()
	_adrenaline_shout()
	_player_hint()
	_heal_popup()
	if game.fix_prompt and boss.state == BossController.State.FIX:
		var at := _screen(boss.fix_position)
		var label_x := clampf(at.x,180,1740)
		_box(label_x-154,at.y-139,308,51,NIGHT)
		_txt(label_x,at.y-104,"밟아서 반격",33,MINT,true)
	if game.dev_mode:
		_mode_label(1888,118)
	if game.muted:
		_box(1861,15,50,48,PLUM)
		_txt(1886,47,"M",24,ROSE,true)

## Screen position of a world point (the 2.5D view shows the fight at a zoom).
func _screen(p: Vector2) -> Vector2:
	return game.stage.world_to_screen(p) if game.stage else p

## Big "+12" over the student's head, popping up and rising, in screen space so it stays crisp.
func _heal_popup() -> void:
	if heal_flash <= 0.0:
		return
	var u := 1.0 - heal_flash / HEAL_SHOW
	var at := _screen(player.get_body_center() + Vector2(0, -120)) - Vector2(0, roundf(46.0 * u))
	var pop := 1.0 + 0.5 * (1.0 - smoothstep(0.0, 0.18, u))
	var size := roundi(54 * pop)
	var msg := "+%d" % heal_gain
	var alpha := minf(1.0, heal_flash * 3.0)
	var w := FONT.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(roundf(at.x - w * 0.5), roundf(at.y))
	draw_string_outline(FONT, pos, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color("0b2a2a", alpha))
	draw_string(FONT, pos, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(GREEN.lerp(PALE, 0.5 * (1.0 - smoothstep(0.0, 0.12, u))), alpha))
	_txt(pos.x + w + 8, pos.y - 4, "HP", 26, Color(PALE, alpha))

## The parry sign: a gold diamond by the teacher's head while the attack can be turned back.
## Drawn on the HUD because the back wall hides the upper effect layer up there.
func _parry_sign() -> void:
	if game.wild() or not boss.parryable() or boss.volley_parried:
		return
	var p := _screen(boss.position) + Vector2(112, -168 + roundf(5.0 * sin(elapsed * 6.0)))
	p.y = maxf(p.y, 200.0) # clear of the bar and the first hint
	BladeFX.shard(self, p, Vector2.UP, 44, 30, NIGHT)
	BladeFX.shard(self, p, Vector2.UP, 35, 23, GOLD)
	BladeFX.shard(self, p, Vector2.UP, 20, 12, NIGHT)
	BladeFX.shard(self, p, Vector2.UP, 13, 7, PALE)

func _player_hint() -> void:
	var pos := _screen(player.get_body_center())
	if game.wild():
		if boss.last_stand == boss.SPENT and boss.state_duration - boss.state_timer > boss.SPENT_GRACE:
			_tag(pos, "좌클릭!", MINT, 46)
		elif game.aim_hint_time > 0 and boss.state in [BossController.State.IDLE, BossController.State.RECOVER, BossController.State.STUNNED]:
			_tag(pos, game.aim_hint, MINT)
		return
	_parry_sign()
	var eta := boss.parry_contact_time()
	# Gold means press: a big swing accepts it this early.
	var press := player.get_parry_window()
	if boss.current_pattern != null and boss.current_pattern.pattern_id != &"code_transmission":
		press = player.get_heavy_parry_early()
	if eta <= press + 0.34 and player.can_start_parry() and not player.is_parrying():
		var zoom := (_screen(Vector2(100.0, 0.0)) - _screen(Vector2.ZERO)).x / 100.0
		var radius := (player.get_parry_radius() + 185.0 * eta) * zoom
		draw_arc(pos, radius, 0, TAU, 24, NIGHT, 11)
		draw_arc(pos, radius, 0, TAU, 24, PALE if eta > press else GOLD, 5 if eta > press else 9)
		var now := eta <= press
		if boss.teaching_parry() and boss.current_pattern.pattern_id == &"code_transmission":
			# The slow first volley: the same ring, much louder.
			draw_arc(pos, radius + 9.0, 0, TAU, 24, Color(GOLD if now else PALE, 0.55), 7)
			_tag(pos, "우클릭!" if now else "원이 노래지면 우클릭", GOLD if now else PALE, 60 if now else 40)
		elif now:
			_tag(pos, "우클릭!", GOLD)
	elif boss.last_stand == boss.SPENT and boss.state_duration - boss.state_timer > boss.SPENT_GRACE:
		_tag(pos, "좌클릭!", MINT, 46)
	elif game.aim_hint_time > 0 and boss.state in [BossController.State.IDLE, BossController.State.RECOVER, BossController.State.STUNNED]:
		_tag(pos, game.aim_hint, MINT)

func _tag(pos: Vector2, msg: String, tone: Color, size: int = 30) -> void:
	var low := pos.y < (890.0 if game.hall.on else 805.0) and not _teacher_below()
	var y := pos.y + 142 if low else pos.y - (150 if _teacher_below() else 112)
	msg = Pad.words(msg)
	var width := FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x + 36
	if low:
		y += size - 30
	_box(pos.x-width/2,y-size-5,width,size+19,NIGHT)
	_txt(pos.x,y,msg,size,tone,true)

## The teacher stands right below the student: words go over the student's head instead of over the teacher.
func _teacher_below() -> bool:
	var gap := boss.global_position - player.global_position
	return absf(gap.x) < 150.0 and gap.y > 0.0 and gap.y < 260.0

## Under the student's feet, clear of the teacher: the gauge, why it is filling, and what it does once full.
func _adrenaline_gauge() -> void:
	if not player.has_adrenaline or not session.is_playing() or boss.state == BossController.State.TRANSITION:
		return
	var lit := player.is_adrenaline_active()
	var ratio := player.get_adrenaline_ratio()
	if ratio <= 0.02 and not player.adrenaline_filling:
		return
	var at := _screen(player.global_position + Vector2(0.0, 34.0))
	var w := 168.0
	var x := roundf(at.x - w * 0.5)
	var y := roundf(minf(at.y, 925.0))
	if _teacher_below():
		y = roundf(_screen(player.get_body_center()).y - 118.0)
	# Orange is adrenaline, gold is parry, red is danger.
	var tone := ORANGE
	_box(x - 6, y - 6, w + 12, 30, NIGHT)
	_box(x - 3, y - 3, w + 6, 24, ORANGE if lit or player.adrenaline_filling else TRACK)
	_box(x, y, w, 18, NIGHT)
	_box(x, y, roundf(w * ratio), 18, tone)
	_box(x, y, roundf(w * ratio), 5, PALE if lit else Color("ffc27a"))
	# The parry words need this spot more.
	if boss.parry_contact_time() <= 0.5:
		return
	# Words only while they teach something, or call for the slam.
	var msg := ""
	if lit:
		msg = "다음 한 방은 강타!" if player.slam_ready else ""
	elif not game.adrenaline_known and boss.phase == 1:
		msg = "보스 옆에 있으면 차오른다!" if player.adrenaline_filling else "보스에게 붙으세요!"
	if msg == "":
		return
	var size := 32
	draw_string_outline(FONT, Vector2(roundf(at.x - FONT.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5), y + 22 + size), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, NIGHT)
	_txt(at.x, y + 22 + size, msg, size, tone, true)

## "아드레날린!" across the screen, the first time a visitor sets it off.
func _adrenaline_shout() -> void:
	if game.adrenaline_shout <= 0.0:
		return
	var age: float = game.ADRENALINE_SHOUT - game.adrenaline_shout
	var alpha := minf(1.0, game.adrenaline_shout * 4.0)
	var size := roundi(108.0 * (1.0 + 0.6 * (1.0 - smoothstep(0.0, 0.10, age))))
	var msg := "아드레날린!"
	var w := FONT.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	# Low on the screen, over a dark band: the teacher stays in sight.
	_box(0, 772, 1920, 196, Color(NIGHT, 0.72 * alpha))
	_box(0, 772, 1920, 5, Color(ORANGE, alpha))
	var pos := Vector2(roundf(960 - w * 0.5), 890)
	draw_string_outline(FONT, pos, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 20, Color("3a1508", alpha))
	draw_string(FONT, pos, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(ORANGE, alpha))
	_txt(960, 944, "공격이 빨라지고 강해진다  ·  다음 한 방은 강타!", 36, Color(PALE, alpha), true)

func _meter(x: int,title: String,ratio: float,tone: Color,enabled: bool = true,w: int = 183,filling: Color = MUTED) -> void:
	_txt(x,1027,title,25,tone if ratio >= 1.0 and enabled else MUTED)
	_box(x,1044,w,12,TRACK)
	_box(x,1044,roundf(w*clampf(ratio, 0.0, 1.0)),12,tone if ratio >= 1.0 and enabled else filling)

## How to survive an attack, only the first time it comes round: after that the floor and the
## ring say it all.
func _first_look() -> void:
	if boss.current_pattern == null or boss.look_scale <= 1.0 or boss.state not in [BossController.State.TELEGRAPH, BossController.State.ACTIVE]:
		return
	var id := boss.current_pattern.pattern_id
	if boss.teaching_parry() and id == &"code_transmission":
		return # the ring itself says it, much louder
	var parry_list: Array[StringName] = boss.WILD_PARRYABLE if game.wild() else boss.PARRYABLE
	var gold: bool = parry_list.has(id)
	var tone := (PALE if game.wild() else GOLD) if gold else ROSE
	if game.hall_wanted and not gold and not game.reminded:
		# The first red one: the same sign as on the way here. The first gold one has its ring.
		game.hall.remind(self, _screen(player.get_body_center()), PATTERNS[id][1].trim_suffix(" 대시"))
		return
	var hint := Pad.words(PATTERNS.get(id, ["", ""])[1])
	if id == &"leap_slam" and boss.melee != null and boss.melee.waves == 0:
		hint = "원 밖으로 이동"
	var w := FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 72.0
	_box(960 - w / 2, 96, w, 62, NIGHT)
	_box(960 - w / 2, 96, w, 5, tone)
	_txt(960, 142, hint, 36, tone, true)

func _burst_label() -> void:
	var t: float = game.burst_progress()
	var y := 240.0 - 45.0*t
	var x := 364.0 if boss.position.x >= 960 else 1162.0
	_box(x,y-72,393,90,Color("101127"))
	_box(x,y-72,12,90,MINT)
	_txt(x+32,y-12,"FIX!",48,MINT)
	_txt(x+153,y,"-%d" % game.burst_amount,72,PALE)

func _mode_label(right: float, baseline: float) -> void:
	if game.dev_mode:
		var keys := "1 다음 단계   2 무적 %s   3 엔딩" % ("ON" if game.dev_safe else "OFF")
		var wide := FONT.get_string_size(keys,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		_box(right-wide-16,baseline+14,wide+24,31,Color(NIGHT,0.85))
		_txt(right-wide-4,baseline+36,keys,20,GOLD)
	var msg := "%s 모드" % game.MODES[game.mode].name
	if game.dev_mode:
		msg = "개발자 모드" + ("  ·  폭주" if game.wild() else "")
	if not session.is_playing():
		msg += "  F2"
	var w := FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	_box(right-w-16,baseline-22,w+24,31,Color(NIGHT,0.8))
	_txt(right-w-4,baseline,msg,20,ROSE if game.wild() else MUTED)

## How much of the bar on screen was cut. It matches what the player just saw, and in the
## first phase it gives no hint that there is more to come.
func cut_percent() -> int:
	return clampi(floori((1.0 - boss_bar()) * 100.0), 0, 99) if boss.hp > 0 else 100

func _progress_bar() -> void:
	var y := 589.0
	var x := 430.0
	var w := 1060.0
	if boss.phase == 2:
		# The broken first bar, then the one still standing.
		_box(x,y,525,14,GOLD)
		x += 535
		w = 525
	_box(x,y,w,14,TRACK)
	_box(x,y,roundf(w*cut_percent()/100.0),14,GOLD)

## The exam stamp slams down on the frozen fight; the results follow.
func _ending() -> void:
	var win := session.state == GameSession.State.VICTORY
	if not game.ending_stamped():
		return
	var age: float = game.ending_age - (game.WIN_STAMP if win else game.LOSS_STAMP)
	var pop := 1.0 + 0.7*(1.0-smoothstep(0.0,0.10,age))
	var tone := RUBY if win else Color("6f86c9")
	var msg := "합격!" if win else "재시험"
	# Below the two of them, never over their faces.
	var y := clampf(maxf(_screen(player.position).y,_screen(boss.position).y)+215.0,500.0,800.0) if win else 500.0
	draw_set_transform(Vector2(960,y),-0.12,Vector2(pop,pop))
	_box(-300,-140,600,280,Color(PALE,0.95))
	draw_rect(Rect2(-284,-124,568,248),tone,false,12)
	draw_rect(Rect2(-262,-102,524,204),tone,false,4)
	_txt(0,56,msg,150,tone,true)
	draw_set_transform(Vector2.ZERO)

func _find_rank_place(elapsed_sec: float) -> int:
	var target := ("%.1f" % elapsed_sec).to_float()
	for i in game.ranking.size():
		if absf(float(game.ranking[i]) - target) < 0.051:
			return i + 1
	return 0

func _victory_teacher_line(place: int) -> String:
	if game.continues == 0 and not game.dev_used and place >= 1 and place <= 10:
		if place == 1:
			return "오늘 1등에 들었구나! 최고 기록이야, 정말 잘했다."
		return "오늘 %d등에 들었구나! 잘했다." % place
	if game.fixes > 0:
		return "거기서 오류를 찾아냈구나. 잘했다."
	return "이번 시험은 여기까지. 잘했다."

func _results() -> void:
	var win := session.state == GameSession.State.VICTORY
	var rank_info: Dictionary = game.rank() if win else {}
	var tone: Color = rank_info["color"] if win else ROSE
	var title := "시험 통과!" if win else ("시간 초과" if seconds == 0 else "도전 실패")
	_box(0,0,1920,1080,Color("06071cd8"))
	_mode_label(1888,46)
	_box(294,174,1350,744,Color("0b0a1b"))
	_box(282,162,1350,744,NIGHT)
	_box(282,162,1350,12,tone)
	draw_rect(Rect2(282,162,1350,744),Color(tone if win else TRACK, 0.45),false,2.5)
	if not win:
		_txt(957,384,title,114,PALE,true)
		_box(430,575,1060,3,TRACK)
		_progress_bar()
		var tip: String = PATTERNS.get(game.last_pattern, ["","가까이서 보스 조준 + 좌클릭 유지"])[1]
		if seconds == 0:
			tip = "민트색 FIX를 밟으면 최대 %d 피해!" % boss.dealt(boss.FIX_DAMAGE) if boss.phase == 1 else "공격이 끝날 때마다 붙어서 계속 때리세요!"
		if seconds > 0:
			_txt(957,529,"%s에 쓰러졌다" % game.last_hit if game.last_hit != "" else "",36,MUTED,true)
		_txt(957,667,"다음엔    " + tip,36,PALE,true)
		menu.button(RETRY_BUTTON,"ENTER","2페이즈부터 다시" if game.can_resume() else "다시 도전",tone,true)
		menu.button(BoothMenu.RESULT_TITLE,"T","처음으로",MINT)
		return

	# Victory screen: unified cyber-pixel grid (x = 352..1562, center = 957)
	_txt(957,216,"FESTIVAL BOSS    /    CLEAR RESULT",26,tone,true)
	_txt(957,298,title,82,PALE,true)

	# Ranking entry celebration banner right below title
	var clear_sec := session.get_elapsed_time()
	var place := _find_rank_place(clear_sec)
	if game.continues > 0:
		_box(667,320,580,42,Color(PANEL,0.9))
		_txt(957,349,"이어하기 %d회   ·   랭킹 집계 제외" % game.continues,23,MUTED,true)
	elif place > 0 and not game.dev_used:
		var total: int = game.ranking.size()
		if place == 1:
			_box(557,318,800,46,Color(GOLD,0.18))
			draw_rect(Rect2(557,318,800,46),GOLD,false,2.5)
			_txt(957,350,"★ 신기록 달성!  오늘의 랭킹 1위  (%d명 통과) ★" % total,26,GOLD,true)
		elif place <= 10:
			_box(587,318,740,46,Color(MINT,0.16))
			draw_rect(Rect2(587,318,740,46),MINT,false,2.5)
			_txt(957,350,"★ 랭킹 진입!  오늘 %d등  (%d명 통과) ★" % [place, total],26,MINT,true)
		else:
			_txt(957,349,"오늘 %d등   /   %d명 통과" % [place, total],24,GOLD,true)

	# Row 1: Balanced 2-column dashboard (Left: Sharp Rank Module | Right: 3 Metrics + Rank Note)
	_draw_rank_panel(Rect2(352, 384, 370, 194), rank_info)

	var metrics := [
		["클리어 시간", "%.1f초" % clear_sec, GOLD],
		["패링 반사", "%d회" % game.parries, MINT],
		["피격 횟수", "%d회" % game.hits, MINT if game.hits == 0 else (PALE if game.hits <= 2 else ROSE)],
	]
	for i in 3:
		var mx := 740.0 + i * 279.0
		_box(mx, 384.0, 264.0, 96.0, PANEL)
		_box(mx, 384.0, 264.0, 4.0, metrics[i][2])
		_txt(mx + 132.0, 417.0, metrics[i][0], 20, MUTED, true)
		_txt(mx + 132.0, 464.0, metrics[i][1], 36, metrics[i][2], true)

	_box(740.0, 496.0, 822.0, 82.0, PANEL)
	_box(740.0, 496.0, 6.0, 82.0, tone)
	_txt(768.0, 526.0, "등급 평가", 19, MUTED)
	_txt(768.0, 562.0, String(rank_info["note"]), 26, PALE)

	# Row 2: Instructor closing quote bar spanning exact same dashboard width (352..1562)
	var grade_line := _victory_teacher_line(place)
	_box(352.0, 598.0, 1210.0, 82.0, Color(PANEL, 0.80))
	_box(352.0, 598.0, 6.0, 82.0, GOLD if (place >= 1 and place <= 10 and game.continues == 0 and not game.dev_used) else ROSE)
	var portrait_y := 611.0 + 8.0 * (1.0 - smoothstep(0.0, 0.28, result_elapsed))
	_box(378.0, portrait_y, 56.0, 56.0, PLUM)
	draw_texture_rect_region(PORTRAIT, Rect2(381.0, portrait_y + 3.0, 50.0, 50.0), Rect2(304, 121, 407, 407))
	var glint := sin(PI * clampf((result_elapsed - 0.16) / 0.29, 0.0, 1.0))
	if glint > 0.06:
		draw_line(Vector2(418.0, portrait_y + 22.0), Vector2(425.0, portrait_y + 16.0), Color(PALE, glint), 3.0)
	_txt(458.0, 650.0, grade_line, 30, PALE)

	menu.button(RETRY_BUTTON,"ENTER","다시 도전",MINT,true)
	menu.button(BoothMenu.RESULT_TITLE,"T","처음으로",MINT)

## Cyber-pixel rank emblem panel matching the rest of the FestivalBoss UI.
func _draw_rank_panel(rect: Rect2, rank: Dictionary) -> void:
	var letter: String = rank["grade"]
	var target_prog: float = clampf(float(rank["progress"]), 0.0, 1.0)
	var col: Color = rank["color"]
	var anim_u := smoothstep(0.0, 0.78, result_elapsed)
	var fill := target_prog * anim_u

	_box(rect.position.x, rect.position.y, rect.size.x, rect.size.y, PANEL)
	_box(rect.position.x, rect.position.y, 6.0, rect.size.y, col)
	draw_rect(rect, Color(col, 0.55), false, 2.5)

	var tile := Rect2(rect.position.x + 24.0, rect.position.y + 26.0, 142.0, 142.0)
	_box(tile.position.x + 4.0, tile.position.y + 4.0, tile.size.x, tile.size.y, Color("070814"))
	_box(tile.position.x, tile.position.y, tile.size.x, tile.size.y, NIGHT)
	_box(tile.position.x, tile.position.y, tile.size.x, 6.0, col)
	draw_rect(tile, col, false, 3.0)
	if letter == "S":
		var shimmer := 0.5 + 0.5 * sin(elapsed * 7.0)
		draw_rect(tile.grow(-5.0), Color(PALE, 0.25 + 0.35 * shimmer), false, 2.0)

	var letter_size := 96
	var letter_w := FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x
	var lx := roundf(tile.get_center().x - letter_w * 0.5)
	var ly := roundf(tile.get_center().y + letter_size * (4.0 / 11.0))
	draw_string(FONT, Vector2(lx + 4.0, ly + 4.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, Color("060712"))
	draw_string(FONT, Vector2(lx, ly), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, col)

	var rx := tile.end.x + 22.0
	var rw := rect.end.x - rx - 20.0
	_txt(rx, rect.position.y + 52.0, "CLEAR RANK", 18, MUTED)
	_txt(rx, rect.position.y + 92.0, "%s 등급" % letter, 34, PALE)
	var segs := 10
	var gap := 4.0
	var seg_w := (rw - gap * (segs - 1)) / float(segs)
	var bar_y := rect.position.y + 114.0
	var filled_segs := fill * float(segs)
	for s in segs:
		var sx := rx + s * (seg_w + gap)
		var seg_fill := clampf(filled_segs - float(s), 0.0, 1.0)
		_box(sx, bar_y, seg_w, 20.0, TRACK)
		if seg_fill > 0.01:
			_box(sx, bar_y, seg_w * seg_fill, 20.0, col)
			if letter == "S":
				_box(sx, bar_y, seg_w * seg_fill, 5.0, Color(PALE, 0.65))
	var pct_str := "등급 완성도  %d%%" % roundi(fill * 100.0)
	_txt(rx, rect.position.y + 164.0, pct_str, 18, col)

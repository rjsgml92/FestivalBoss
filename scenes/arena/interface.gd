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
const MUTED := Color("abb7d9")
const BAR := Rect2(436,24,1154,30)
const LIFE := Rect2(121,1038,640,22)
const START_BUTTON := Rect2(108,682,633,104)
const RETRY_BUTTON := Rect2(620,723,680,95)
const PATTERNS := {
	&"red_shift": ["코드 절단", "우클릭 패링 또는 원 밖으로"],
	&"combo_slash": ["연속 참격", "원이 노래지면 우클릭"],
	&"shadow_step": ["배후 습격", "느낌표가 뜬 곳에서 멀리 대시"],
	&"afterimage_rend": ["잔상 폭파", "우클릭 패링 또는 줄 밖으로"],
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
	return PATTERNS.get(id, ["",""])[0]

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
	if menu.page != BoothMenu.Page.HOME:
		menu.draw_page()
	elif session.state == GameSession.State.READY:
		_title()
	elif game.paused:
		menu.pause()
	elif not session.is_playing() and game.ending_left <= 0.0:
		_results()
	elif game.hall.on:
		game.hall.screen(self)
	elif session.state == GameSession.State.VICTORY and not game.ending_stamped():
		Finale.screen(self,game.ending_age,game.finish_wait,_screen(boss.get_body_center()))
	else:
		if game.intro_left <= 0.0 and boss.state != BossController.State.TRANSITION:
			game.rage.screen(self)
		_combat()
		if game.burst_left > 0:
			_burst_label()
		if game.ending_left > 0.0:
			_ending()
		if game.intro_left > 0.0:
			game.Cinematic.held_code(self, _screen(boss.position + boss.rig.grip(true)), game.INTRO_DURATION - game.intro_left)
			game.Cinematic.intro(self,game.INTRO_DURATION-game.intro_left,game.INTRO_DURATION)
		elif boss.state == BossController.State.TRANSITION:
			game.Cinematic.domain(self,boss.TRANSITION_TIME-boss.state_timer,boss.domain_beat(),game.DOMAIN_PULSE)

## Wild mode on the title: flames up the right side and a slanted brand across the corner.
func _wild_title() -> void:
	for i in 60:
		var v := fposmod(elapsed*(0.35+0.4*RageFX._hash(i,1))+RageFX._hash(i,2),1.0)
		var x := 960.0+960.0*RageFX._hash(i,3)
		var size := sin(PI*v)*(0.7+0.9*RageFX._hash(i,4))
		var p := Vector2(x,1000.0-620.0*v*RageFX._hash(i,5))
		for layer: Array in [[1.0,Color("6d0a24"),0.55],[0.66,RUBY,0.7],[0.34,Color("ffb04a"),0.9]]:
			BladeFX.shard(self,p,Vector2(0.08,-1).normalized(),110.0*size*float(layer[0]),32.0*size*float(layer[0]),Color(layer[1],layer[2]))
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
	_txt(110,980,"화면이 번쩍이는 장면이 있습니다.",22,MUTED)
	_txt(110,1010,"불편하면 설정에서 '섬광 줄이기'를 켜세요.",22,MUTED)
	_mode_label(1888,46)

func _combat() -> void:
	_box(0,0,1920,78,NIGHT)
	_box(0,78,1920,4,TRACK)
	_box(0,0,9,78,RUBY)
	_box(20,0,96,78,PLUM)
	draw_texture_rect_region(PORTRAIT,Rect2(20,0,96,78),Rect2(149,0,846,687))
	_txt(137,50,boss.BOSS_DISPLAY_NAME,36,PALE)
	var bar := boss_bar()
	_box(BAR.position.x-5,19,BAR.size.x+10,40,Color("a4a9bd"))
	draw_rect(BAR,Color("242439"))
	_box(BAR.position.x,24,roundf(hp_lag*BAR.size.x),30,GOLD)
	_box(BAR.position.x,24,roundf(bar*BAR.size.x),30,RUBY)
	_box(BAR.position.x,24,roundf(bar*BAR.size.x),9,ROSE)
	if boss.phase == 2 and _refill() < 1.0 and _refill() > 0.0:
		# The new bar charging up: a white edge running ahead of the fill.
		_box(BAR.position.x+roundf(bar*BAR.size.x)-10,24,10,30,PALE)
	_txt(1770,56,"%02d:%02d" % [seconds/60,seconds%60],48,ROSE if seconds<=30 else PALE,true)
	_box(0,988,1920,92,NIGHT)
	_box(0,985,1920,3,TRACK)
	_box(0,988,9,92,MINT)
	draw_texture_rect_region(SHEET,Rect2(19,982,96,96),Rect2(0,0,48,48))
	var healing := heal_flash > 0.0
	var life_color := MINT if life>35 else ROSE
	_txt(LIFE.position.x,1026,"HP  %d" % life,30,MINT if healing else PALE)
	var cell := LIFE.size.x / 100.0
	draw_rect(LIFE,TRACK)
	_box(LIFE.position.x,LIFE.position.y,roundf(cell*life),LIFE.size.y,life_color)
	if healing:
		# The healed cells blink white, under 3 Hz.
		var blink := int((HEAL_SHOW - heal_flash) * 5.0) % 2 == 0
		_box(LIFE.position.x+cell*heal_from,LIFE.position.y,cell*(life-heal_from),LIFE.size.y,PALE if blink else MINT)
	_meter(900, "SPACE 대시", player.get_dash_ready_ratio(), MINT, true, 440)
	if dash_flash>0:
		_box(900,1044,440,12,Color(PALE,dash_flash/0.23))
	_meter(1420, "우클릭 패링", player.get_parry_ready_ratio(), GOLD, player.can_start_parry(), 440)
	_first_look()
	_adrenaline_gauge()
	_adrenaline_shout()
	_player_hint()
	_heal_popup()
	_bark()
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

## The teacher talking during the fight: a small strip under the health bar, out of the way.
func _bark() -> void:
	if game.bark_left <= 0.0:
		return
	var age: float = Story.BARK_TIME - game.bark_left
	var a := smoothstep(0.0, 0.1, age) * smoothstep(0.0, 0.25, game.bark_left)
	var shown: String = game.bark.substr(0, int(age / 0.03) + 1)
	var w := FONT.get_string_size(game.bark, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_box(20, 92, w + 116, 64, Color(NIGHT, 0.92 * a))
	_box(20, 92, 5, 64, Color(ROSE, a))
	draw_texture_rect_region(PORTRAIT, Rect2(33, 97, 54, 54), Rect2(304,121,407,407), Color(1, 1, 1, a))
	_txt(104, 135, shown, 30, Color(PALE, a))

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
	draw_string(FONT, pos, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(MINT.lerp(PALE, 0.5 * (1.0 - smoothstep(0.0, 0.12, u))), alpha))
	_txt(pos.x + w + 8, pos.y - 4, "HP", 26, Color(PALE, alpha))

## The parry sign: a gold diamond by the teacher's head while the attack can be turned back.
## Drawn on the HUD because the back wall hides the upper effect layer up there.
func _parry_sign() -> void:
	if not boss.parryable() or boss.volley_parried:
		return
	var p := _screen(boss.position) + Vector2(112, -168 + roundf(5.0 * sin(elapsed * 6.0)))
	p.y = maxf(p.y, 136.0)
	BladeFX.shard(self, p, Vector2.UP, 44, 30, NIGHT)
	BladeFX.shard(self, p, Vector2.UP, 35, 23, GOLD)
	BladeFX.shard(self, p, Vector2.UP, 20, 12, NIGHT)
	BladeFX.shard(self, p, Vector2.UP, 13, 7, PALE)

func _player_hint() -> void:
	_parry_sign()
	var pos := _screen(player.get_body_center())
	var eta := boss.parry_contact_time()
	# Gold means press: a big swing accepts it this early.
	var press := player.PARRY_WINDOW_DURATION
	if boss.current_pattern != null and boss.current_pattern.pattern_id != &"code_transmission":
		press = player.HEAVY_PARRY_EARLY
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
	var tone := GOLD if boss.PARRYABLE.has(id) else ROSE
	var hint := Pad.words(PATTERNS.get(id, ["", ""])[1])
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
	if not win:
		game.Cinematic.say(self, game.ending_age, 0.15, 9.0, Story.DEFEAT, 690.0)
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

func _results() -> void:
	var win := session.state == GameSession.State.VICTORY
	var tone := MINT if win else ROSE
	var title := "시험 통과!" if win else ("시간 초과" if seconds == 0 else "도전 실패")
	var title_x := 760.0 if win else 960.0
	_box(0,0,1920,1080,Color("06071cd8"))
	_mode_label(1888,46)
	_box(294,174,1350,744,Color("0b0a1b"))
	_box(282,162,1350,744,NIGHT)
	_box(282,162,1350,12,tone)
	_txt(title_x,384,title,114,PALE,true)
	if win:
		_draw_rank_badge(Vector2(1420, 294), game.rank())
	_box(430,575,1060,3,TRACK)
	if win:
		var tenths := roundi(session.get_elapsed_time() * 10)
		_txt(960,529,"%02d:%02d.%d      패링 %d회      피격 %d회" % [tenths/600,tenths/10%60,tenths%10,game.parries,game.hits],36,MUTED,true)
	else:
		_progress_bar()
	if win:
		var place: int = game.ranking.find(("%.1f" % session.get_elapsed_time()).to_float()) + 1
		if game.continues > 0:
			_txt(960, 465, "이어하기 %d회" % game.continues, 28, GOLD, true)
		elif place > 0 and not game.dev_used:
			_txt(960, 465, "오늘 %d위  /  %d명 통과" % [place, game.ranking.size()], 28, GOLD, true)
		var grade := "이번 시험은 여기까지. 잘했다."
		if game.fixes > 0:
			grade = "거기서 오류를 찾아냈구나. 잘했다."
		var portrait_y := 632.0+10.0*(1.0-smoothstep(0,0.28,result_elapsed))
		_box(515,portrait_y-7,56,56,PLUM)
		draw_texture_rect_region(PORTRAIT,Rect2(518,portrait_y-4,50,50),Rect2(304,121,407,407))
		var glint := sin(PI*clampf((result_elapsed-0.16)/0.29,0,1))
		if glint>0.06:
			draw_line(Vector2(555,portrait_y+15),Vector2(562,portrait_y+9),Color(PALE,glint),3)
		_txt(594,667,grade,31,PALE)
	if not win:
		var tip: String = PATTERNS.get(game.last_pattern, ["","가까이서 보스 조준 + 좌클릭 유지"])[1]
		if seconds == 0:
			tip = "민트색 FIX를 밟으면 최대 %d 피해!" % boss.dealt(boss.FIX_DAMAGE) if boss.phase == 1 else "공격이 끝날 때마다 붙어서 계속 때리세요!"
		if seconds > 0:
			_txt(960,529,"%s에 쓰러졌다" % game.last_hit if game.last_hit != "" else "",36,MUTED,true)
		_txt(960,667,"다음엔    " + tip,36,PALE,true)
	menu.button(RETRY_BUTTON,"ENTER","2페이즈부터 다시" if game.can_resume() else "다시 도전",tone,true)
	menu.button(BoothMenu.RESULT_TITLE,"T","처음으로",MINT)

func _draw_rank_badge(center: Vector2, rank: Dictionary) -> void:
	var letter: String = rank["grade"]
	var target_prog: float = float(rank["progress"])
	var col: Color = rank["color"]
	var note: String = rank["note"]
	var anim_u := smoothstep(0.0, 0.85, result_elapsed)
	var fill := target_prog * anim_u
	var r := 82.0
	var start_ang := -PI * 0.5 # 12 o'clock!

	# Outer backing disc & dark progress track
	draw_circle(center, r + 12.0, Color("15162f"))
	draw_arc(center, r, 0.0, TAU, 64, TRACK, 16.0)
	# Subtle 12 o'clock start notch
	draw_line(center + Vector2(0.0, -(r + 11.0)), center + Vector2(0.0, -(r - 11.0)), PALE, 4.0)

	# Clockwise arc from 12 o'clock showing exact sub-tier progress inside this grade
	if fill > 0.005:
		var end_ang := start_ang + TAU * fill
		var glow_col := Color(col, 0.28)
		draw_arc(center, r, start_ang, end_ang, 64, glow_col, 24.0)
		draw_arc(center, r, start_ang, end_ang, 64, col, 14.0)
		if letter == "S":
			var shimmer := 0.5 + 0.5 * sin(elapsed * 8.0)
			draw_arc(center, r, start_ang, end_ang, 64, Color(PALE, 0.35 + 0.35 * shimmer), 6.0)
		var tip := center + Vector2.from_angle(end_ang) * r
		draw_circle(tip, 9.0, PALE)
		draw_circle(tip, 5.0, col)

	# Optically & geometrically centered grade letter inside the ring (Galmuri11 cap height = 8/11)
	var letter_size := 96
	var letter_w := FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x
	var letter_x := roundf(center.x - letter_w * 0.5)
	var letter_y := roundf(center.y + letter_size * (4.0 / 11.0))
	draw_string(FONT, Vector2(letter_x + 4.0, letter_y + 4.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, Color("070814"))
	draw_string(FONT, Vector2(letter_x, letter_y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, col)
	# Intra-grade percentage & condition caption cleanly above the stats row
	_txt(center.x, center.y + r + 36, "%s 등급" % letter, 23, PALE, true)
	_txt(center.x, center.y + r + 62, note, 18, col, true)

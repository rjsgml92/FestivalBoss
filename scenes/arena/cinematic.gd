extends RefCounted
## Replace the portrait paths here when the new art is available.
const TEACHER := preload("res://assets/sprites/instructor_portrait.png")
const DOMAIN_TEACHER := TEACHER
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const INK := Color("100d21")
const BAR := 100.0
const RED := Color("ff365b")
const CREAM := Color("fff2dc")
const MINT := Color("60ffe3")
const TEACHER_NAME := "정보 선생님"
## The entrance clock starts with the student in the middle of the lab as the lights go out.
## They look about; behind their back pixels gather into the teacher, typing. The student
## starts, turns round, two lines, then the title card slams in and the health bar fills.
const INTRO_GATHER := 0.8
const INTRO_APPEAR := 1.6
const INTRO_TURN := 1.86
const INTRO_TYPED := 2.55
const INTRO_TITLE := 5.95
const INTRO_ZOOM := 2.0
## [from, to, words] in seconds.
const ENTRANCE := [[2.85, 4.1, "도전하러 왔나?"], [4.1, 5.85, "문제는 하나다. 나를 이겨 봐."]]
## On the beat clock, as the teacher stands up again.
const DOMAIN_LINE := [2.42, 3.25, "이제부터 실전이다!"]

## How far the camera has moved in on the teacher: 0 the fight's framing, 1 the close-up.
## It waits until the student has been seen turning round.
static func closeness(age: float) -> float:
	return smoothstep(INTRO_TURN + 0.1, INTRO_TURN + 0.7, age) * (1.0 - smoothstep(INTRO_TITLE - 0.35, INTRO_TITLE, age))

static func line_text(c: CanvasItem, at: Vector2, words: String, size: int, color: Color) -> void:
	words = Pad.words(words)
	c.draw_string_outline(FONT,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,10,INK)
	c.draw_string(FONT,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

## What the teacher says, in the lower black bar.
static func say(c: CanvasItem, age: float, line: Array, y: float = 950.0, already: int = 0) -> void:
	if age < line[0] or age >= line[1]:
		return
	var words: String = line[2]
	var shown := mini(words.length(), already + int((age - line[0]) / 0.03) + 1)
	var wide := maxf(800.0, FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x + 84.0)
	var x := roundf(960.0 - wide * 0.5)
	c.draw_rect(Rect2(x, y, wide, 122), Color(INK, 0.94))
	c.draw_rect(Rect2(x, y, 8, 122), RED)
	line_text(c, Vector2(x + 38, y + 40), TEACHER_NAME, 26, RED)
	line_text(c, Vector2(x + 38, y + 102), words.substr(0, shown), 52, CREAM)

static func bars(c: CanvasItem, high: float) -> void:
	c.draw_rect(Rect2(0, 0, 1920, high), Color("05050c"))
	c.draw_rect(Rect2(0, 1080 - high, 1920, high), Color("05050c"))

## The "!" that jumps up over the student's head.
static func startle(c: CanvasItem, head: Vector2, t: float) -> void:
	if t < 0.0 or t > 0.95:
		return
	var pop := smoothstep(0.0, 0.07, t) * (1.0 + 0.5 * (1.0 - smoothstep(0.05, 0.16, t)))
	var fade := 1.0 - smoothstep(0.75, 0.95, t)
	c.draw_set_transform(head + Vector2(0, -128), 0.0, Vector2(pop, pop))
	for layer: Array in [[7.0, INK], [0.0, Color("ffd35a")]]:
		var g: float = layer[0]
		c.draw_colored_polygon(PackedVector2Array([Vector2(-13 - g, -66 - g), Vector2(13 + g, -66 - g), Vector2(7 + g, -16 + g), Vector2(-7 - g, -16 + g)]), Color(layer[1], fade))
		c.draw_rect(Rect2(-9 - g, -7 - g, 18 + g * 2, 18 + g * 2), Color(layer[1], fade))
	c.draw_set_transform(Vector2.ZERO)

## Opening: letterbox, the teacher's two lines, then a slammed title card.
## The 3D camera and room power-on run on the same clock (stage_25d.gd).
static func intro(c: CanvasItem, age: float, duration: float, head: Vector2) -> void:
	var leave := smoothstep(duration - 1.45, duration - 0.85, age)
	bars(c, BAR * (1.0 - leave))
	startle(c, head, age - INTRO_APPEAR - 0.1)
	for line: Array in ENTRANCE:
		say(c, age, line)
	if age >= INTRO_TITLE and leave < 1.0:
		var t := age - INTRO_TITLE
		var a := clampf(t / 0.06, 0.0, 1.0) * (1.0 - leave)
		var slide := (1.0 - smoothstep(0.0, 0.16, t)) * -1300.0
		var band := PackedVector2Array([Vector2(slide, 742), Vector2(1500 + slide, 690), Vector2(1430 + slide, 878), Vector2(slide, 900)])
		c.draw_colored_polygon(band, Color("48152f", a * 0.92))
		c.draw_polyline(PackedVector2Array([Vector2(slide, 742), Vector2(1500 + slide, 690)]), Color(RED, a), 6)
		c.draw_polyline(PackedVector2Array([Vector2(slide, 900), Vector2(1430 + slide, 878)]), Color(RED, a * 0.7), 3)
		var slam := 1.0 + 0.4 * (1.0 - smoothstep(0.0, 0.13, t))
		c.draw_set_transform(Vector2(150, 850), 0.0, Vector2(slam, slam))
		c.draw_string_outline(FONT, Vector2(8, 8), "정보실의 절대자", HORIZONTAL_ALIGNMENT_LEFT, -1, 124, 16, Color(INK, a))
		c.draw_string(FONT, Vector2(8, 8), "정보실의 절대자", HORIZONTAL_ALIGNMENT_LEFT, -1, 124, Color("8c123f", a))
		c.draw_string(FONT, Vector2.ZERO, "정보실의 절대자", HORIZONTAL_ALIGNMENT_LEFT, -1, 124, Color(CREAM, a))
		c.draw_set_transform(Vector2.ZERO)
		var sub := smoothstep(0.18, 0.4, t) * a
		line_text(c, Vector2(158, 700), "정보 선생님  ·  실기 시험 감독관", 34, Color(MINT, sub))
		var wipe := smoothstep(0.1, 0.45, t)
		c.draw_rect(Rect2(150, 878, 980 * wipe, 6), Color(CREAM, a))
	if age > duration - 0.95:
		var s := age - (duration - 0.95)
		var pop := 1.0 + 0.25 * (1.0 - smoothstep(0.0, 0.1, s))
		var fade := 1.0 - smoothstep(0.6, 0.95, s)
		c.draw_set_transform(Vector2(960, 590), 0.0, Vector2(pop, pop))
		c.draw_string_outline(FONT, Vector2(-250, 0), "실기 시험 시작!", HORIZONTAL_ALIGNMENT_LEFT, -1, 84, 14, Color(INK, fade))
		c.draw_string(FONT, Vector2(-250, 0), "실기 시험 시작!", HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color(MINT, fade))
		c.draw_set_transform(Vector2.ZERO)
	elif age < duration - 1.0:
		line_text(c, Vector2(1650, 1048), "Enter  건너뛰기", 24, Color(CREAM, 0.55))

static func domain(c: CanvasItem, elapsed: float, pulse: float) -> void:
	say(c, elapsed, DOMAIN_LINE, 850.0)
	if elapsed >= 3.25 and elapsed < pulse+0.78:
		var alpha := smoothstep(3.25,3.62,elapsed)*(1.0-smoothstep(pulse+0.33,pulse+0.78,elapsed))
		var x := 1920.0-824.0*alpha
		c.draw_colored_polygon(PackedVector2Array([Vector2(x+120,115),Vector2(x+824,115),Vector2(x+824,280),Vector2(x,280)]),Color(INK,alpha*0.94))
		c.draw_line(Vector2(x,279),Vector2(1920,279),Color(RED,alpha),7)
		var size := DOMAIN_TEACHER.get_size()
		var src := Rect2(size*Vector2(0.27,0.26),size*Vector2(0.49,0.23))
		c.draw_texture_rect_region(DOMAIN_TEACHER,Rect2(x+416,119,367,156),src,Color(Color.WHITE,alpha))
		if alpha>0.5:
			line_text(c,Vector2(x+123,174),"SYSTEM OVERRIDE",25,Color(RED,alpha))
			line_text(c,Vector2(x+93,240),"영역 전개",63,Color(CREAM,alpha))

static func domain_world(c: CanvasItem, origin: Vector2, elapsed: float, pulse: float, speed: float) -> void:
	var plane := Vector2(1.0,0.66)
	var core := origin + Vector2(0,-87)
	if elapsed < 0.98:
		var land := elapsed-0.80
		if land>0:
			var life := clampf(land/0.18,0,1)
			for n in 12:
				var angle := n*TAU/12
				var dir := Vector2.from_angle(angle)
				var at := origin+Vector2(-66,0)+dir*plane*(24+life*71)
				BladeFX.shard(c,at,dir,16*(1-life),4,Color("eaa896",1-life))
		return
	if elapsed < pulse:
		var charge := smoothstep(2.63,3.83,elapsed)
		if charge<=0: return
		c.draw_circle(core,39+30*charge,Color(RED,0.12*charge),28)
		c.draw_circle(core,15+16*charge,Color("ff146b",0.66*charge),20)
		for i in 42:
			var phase := fposmod(elapsed*(0.89+(i%3)*0.11)+float((i*31)%77)/77.0,1.0)
			var angle := i*2.39996+phase*0.89
			var dir := Vector2.from_angle(angle)
			var radius := 24+690*(1.0-phase)*(1.0-phase)
			var at := core+dir*plane*radius
			var alpha := charge*sin(PI*phase)
			var width := float(3+i%4)
			c.draw_rect(Rect2(at,Vector2(14+i%3*9,width)),Color(RED if i%3==0 else Color("ff929c"),alpha*0.65))
			BladeFX.shard(c,at,dir,12+34*phase,width,Color(CREAM if i%5==0 else RED,alpha))
		for i in 5:
			var f := fposmod(elapsed*0.95+i/5.0,1.0)
			var radius := lerpf(243,41,f)
			var a := elapsed*2.2+i*1.37
			var points := PackedVector2Array()
			for j in 17:
				points.append(core+Vector2.from_angle(a+j*0.105)*plane*radius)
			c.draw_polyline(points,Color(RED,charge*(1.0-f)*0.67),11)
			c.draw_polyline(points,Color(CREAM,charge*(1.0-f)*0.79),3)
		BladeFX.glint(c,core,Vector2.RIGHT,18+33*charge,RED,charge)
		return
	var u := elapsed-pulse
	var power := 1.0-smoothstep(0.12,1.30,u)
	if power<=0: return
	var radius := maxf(19.0,u*speed)
	# The leading ellipse uses the same speed and floor projection as the player push.
	for i in 5:
		var wide := PackedVector2Array()
		var narrow := PackedVector2Array()
		var r := maxf(9.0,radius-i*24.0)
		for n in 97:
			var a := n*TAU/96
			var ray := Vector2.from_angle(a)
			wide.append(origin+ray*plane*r)
			narrow.append(origin+ray*plane*(r-18.0+sin(a*17-u*10)*11.0*power))
		c.draw_polyline(wide,Color("581732",power*0.48),28-i*4)
		c.draw_polyline(narrow,Color(RED,power*(0.73-i*0.12)),11-i)
		c.draw_polyline(wide,Color(CREAM if i<2 else Color("ff7f98"),power*(0.94-i*0.12)),6-i)
	for i in 69:
		var dir := Vector2.from_angle(i*2.39996)
		var end := origin + dir*plane*(radius*(0.52+(i%25)*0.018))
		var length := (27+(i*51)%92)*power
		BladeFX.shard(c,end,dir,length,4+(i%3)*2,Color(RED if i%3 else CREAM,power*0.85))
		if i%3==0:
			c.draw_rect(Rect2(end,Vector2(8,5)),Color(INK,power))
	if u<0.37:
		var flare := (1.0-u/0.37)
		BladeFX.glint(c,core,Vector2.UP,98*flare+20,RED,flare)

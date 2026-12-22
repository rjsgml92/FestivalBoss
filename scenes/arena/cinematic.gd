extends RefCounted
## Replace the portrait paths here when the new art is available.
const TEACHER := preload("res://assets/sprites/instructor_portrait.png")
const DOMAIN_TEACHER := TEACHER
const STUDENT := preload("res://assets/sprites/duelist.png")
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const INK := Color("100d21")
const RED := Color("ff365b")
const CREAM := Color("fff2dc")
const MINT := Color("60ffe3")

static func line_text(c: CanvasItem, at: Vector2, words: String, size: int, color: Color) -> void:
	c.draw_string_outline(FONT,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,10,INK)
	c.draw_string(FONT,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

static func bars(c: CanvasItem, strength: float, now: float, tone: Color) -> void:
	for i in 37:
		var row := fposmod(i*69.0 + 15.0 * floor(now*24.0),1080.0)
		var x := fposmod(i*383.0 + now*(450 + i*64),2120.0)-190.0
		var width := 45.0 + (i*127)%299
		c.draw_rect(Rect2(x,row,width,3+(i%4)*3),Color(tone,strength*(0.22+(i%3)*0.21)))

static func portrait_panel(c: CanvasItem, portrait: Texture2D, progress: float, now: float, title: String, subtitle: String, dual: bool) -> void:
	var visible := smoothstep(0,0.18,progress)*(1.0-smoothstep(0.80,1.0,progress))
	var slide := (1.0-visible)*1020
	c.draw_rect(Rect2(0,0,1920,1080),Color(INK,visible*0.82))
	var panel := PackedVector2Array([Vector2(747+slide,196),Vector2(1920+slide,96),Vector2(1920+slide,926),Vector2(479+slide,974)])
	c.draw_colored_polygon(panel,Color("48152f"))
	c.draw_polyline(panel,RED,10)
	for i in 23:
		var y := 216.0+i*29.0
		var shift := fposmod(i*147.0+now*1130,480)
		c.draw_line(Vector2(952-shift+slide,y),Vector2(1950+slide,y-63),Color(RED,visible*(0.13+0.14*(i%3))),4+(i%3)*5)
	var portrait_box := Rect2(1022+slide,48,878,878)
	c.draw_texture_rect(portrait,Rect2(portrait_box.position+Vector2(16,4),portrait_box.size),false,Color(RED,visible*0.67))
	c.draw_texture_rect(portrait,portrait_box,false,Color(Color.WHITE,visible))
	if dual:
		var student_box := Rect2(90-slide,355,470,470)
		c.draw_texture_rect_region(STUDENT,student_box,Rect2(0,0,48,48),Color(Color.WHITE,visible))
	bars(c,visible*(0.23+0.20*pow(absf(sin(now*7.5)),12)),now,CREAM)
	if visible > 0.48:
		line_text(c,Vector2(155,261) if dual else Vector2(138,458),subtitle,32,MINT if dual else RED)
		line_text(c,Vector2(142,345) if dual else Vector2(131,563),title,62 if dual else 86,CREAM)

## Opening: letterbox, two typed lines from the teacher, then a slammed title card.
## The 3D camera and room power-on run on the same clock (stage_25d.gd).
static func intro(c: CanvasItem, age: float, duration: float) -> void:
	var leave := smoothstep(duration - 1.45, duration - 0.85, age)
	var bar := 128.0 * (1.0 - leave)
	if age < 0.55:
		c.draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 1.0 - age / 0.55))
	c.draw_rect(Rect2(0, 0, 1920, bar), Color("05050c"))
	c.draw_rect(Rect2(0, 1080 - bar, 1920, bar), Color("05050c"))
	say(c, age, 1.95, 2.6, "...왔구나.")
	say(c, age, 2.6, 3.2, "마지막 실기 시험이다.")
	if age >= 3.2 and leave < 1.0:
		var t := age - 3.2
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
		line_text(c, Vector2(158, 732), "정보 선생님  ·  실기 시험 감독관", 34, Color(MINT, sub))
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

## Before the first fight: the story pictures with one line at a time under them.
static func prologue(c: CanvasItem, age: float) -> void:
	Memory.prologue(c, age)
	var open := smoothstep(0.0, 0.7, age)
	c.draw_rect(Rect2(0, 0, 1920, 1080), Color("05050c", 1.0 - open))
	c.draw_rect(Rect2(0, 0, 1920, 96), Color("05050c"))
	c.draw_rect(Rect2(0, 900, 1920, 180), Color("05050c"))
	for i in Story.PROLOGUE.size():
		var beat: Array = Story.PROLOGUE[i]
		var until: float = Story.PROLOGUE[i + 1][0] if i + 1 < Story.PROLOGUE.size() else Story.PROLOGUE_TIME - 0.5
		if age < beat[0] or age >= until:
			continue
		var words: String = beat[2]
		var tone := RED if beat[1] == Story.TEACHER else CREAM
		var wide := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		line_text(c, Vector2(roundf(960.0 - wide * 0.5), 1002), words.substr(0, int((age - float(beat[0])) / 0.045) + 1), 46, tone)
	line_text(c, Vector2(1690, 66), "Enter  건너뛰기", 24, Color(CREAM, 0.55))

static func say(c: CanvasItem, age: float, from: float, to: float, words: String, y: float = 958.0) -> void:
	if age < from or age >= to:
		return
	var shown := mini(words.length(), int((age - from) / 0.045) + 1)
	var wide := maxf(800.0, FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 84.0)
	var x := roundf(960.0 - wide * 0.5)
	c.draw_rect(Rect2(x, y, wide, 104), Color(INK, 0.94))
	c.draw_rect(Rect2(x, y, 6, 104), RED)
	line_text(c, Vector2(x + 38, y + 38), Story.TEACHER, 24, RED)
	line_text(c, Vector2(x + 38, y + 88), words.substr(0, shown), 40, CREAM)

static func domain(c: CanvasItem, elapsed: float, pulse: float, _body: Vector2) -> void:
	if elapsed > 0.98 and elapsed < 3.23:
		var alpha := smoothstep(0.98,1.18,elapsed)*(1.0-smoothstep(3.02,3.23,elapsed))
		c.draw_rect(Rect2(340,735,1240,160),Color(INK,alpha*0.93))
		c.draw_rect(Rect2(340,735,7,160),Color(RED,alpha))
		line_text(c,Vector2(392,786),"정보실의 절대자",27,Color(RED,alpha))
		var words := "으윽… 제법이구나." if elapsed < 2.08 else "그럼 보여 주마. 네가 남긴 오류의 끝을."
		line_text(c,Vector2(390,856),words,45,Color(CREAM,alpha))
	elif elapsed >= 3.25 and elapsed < pulse+0.78:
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

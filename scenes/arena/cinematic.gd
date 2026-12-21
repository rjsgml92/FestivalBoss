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
	bars(c,visible*(0.23+0.20*pow(absf(sin(now*24)),12)),now,CREAM)
	if visible > 0.48:
		line_text(c,Vector2(155,261) if dual else Vector2(138,458),subtitle,32,MINT if dual else RED)
		line_text(c,Vector2(142,345) if dual else Vector2(131,563),title,62 if dual else 86,CREAM)

static func intro(c: CanvasItem, age: float, duration: float) -> void:
	portrait_panel(c,TEACHER,age/duration,age,"정보실의 절대자","FESTIVAL BOSS   /   CHALLENGE",true)

static func domain(c: CanvasItem, elapsed: float, pulse: float, body: Vector2) -> void:
	if elapsed < 1.55:
		var opacity := smoothstep(0.62,0.77,elapsed)*(1.0-smoothstep(1.22,1.48,elapsed))
		if opacity>0.05:
			var anchor := Vector2(clampf(body.x-125,130,1550),maxf(205,body.y-174))
			line_text(c,anchor,"으윽…",45,Color(CREAM,opacity))
		return
	if elapsed < pulse:
		portrait_panel(c,DOMAIN_TEACHER,(elapsed-1.55)/(pulse-1.55),elapsed,"영역 전개","SYSTEM OVERRIDE",false)
	else:
		var u := elapsed-pulse
		if u>0.88: return
		var width := 440.0*smoothstep(0,0.17,u)*(1.0-smoothstep(0.67,0.88,u))
		c.draw_rect(Rect2(960-width,83,2*width,68),INK)
		c.draw_line(Vector2(960-width,152),Vector2(960+width,152),RED,5)
		if width>330:
			line_text(c,Vector2(698,132),"PHASE 02   /   백색 AI실",41,CREAM)

static func domain_world(c: CanvasItem, origin: Vector2, elapsed: float, pulse: float) -> void:
	if elapsed < pulse:
		var charge := smoothstep(1.16,1.55,elapsed)
		for i in 20:
			var angle := i*TAU/20.0+elapsed*2.4
			var dir := Vector2.from_angle(angle)
			var p := origin+dir*(115+45*sin(elapsed*5+i))
			BladeFX.shard(c,p,dir.orthogonal(),22*charge,3*charge,Color(RED,charge*0.8))
		return
	var u := elapsed-pulse
	var power := 1.0-smoothstep(0.17,0.82,u)
	if power <= 0: return
	var distance := lerpf(38,1140,smoothstep(0,0.81,u))
	for i in 3:
		var ellipse := PackedVector2Array()
		for n in 73:
			var theta := n*TAU/72.0
			ellipse.append(origin+Vector2(cos(theta),sin(theta)*0.66)*maxf(7.0,distance-i*23))
		c.draw_polyline(ellipse,Color(INK,power*0.8),16-i*4)
		c.draw_polyline(ellipse,Color(CREAM if i==0 else RED,power*0.82),7-i*2)
	for i in 45:
		var dir := Vector2.from_angle(i*2.39996)
		var point := origin+Vector2(dir.x,dir.y*0.66)*distance*(0.50+0.024*(i%19))
		BladeFX.shard(c,point,dir,32*power+5,4,Color(RED if i%3 else CREAM,power))

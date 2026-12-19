class_name SignalFX
extends RefCounted
## Marks use the controller's world positions and radii. Gold diamonds can be parried.
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const PACKET_TEXT := ["404", "ERR", "500"]
const INK := Color("461436")
const RED := Color("ff214d")
const AMBER := Color("ffad55")
const GOLD := Color("ffe86a")
const WHITE := Color("fffbe7")
const MINT := Color("58ffe3")

static func spark(c: CanvasItem, p: Vector2, size: float, col: Color) -> void:
	c.draw_rect(Rect2(p.x - 3, p.y - size, 6, 2 * size), col)
	c.draw_rect(Rect2(p.x - size, p.y - 3, 2 * size, 6), col)
	c.draw_rect(Rect2(p - Vector2(6,6), Vector2(12,12)), col)

static func diamond(c: CanvasItem, p: Vector2, r: float, border: Color, fill: Color) -> void:
	for j in range(-3, 4):
		var row := r / 3.5
		var width := (3.5 - absf(j)) * row
		var rect := Rect2(p.x - width, p.y + (j - 0.5) * row, 2 * width, row + 1)
		c.draw_rect(rect.grow(3), border)
	for j in range(-3,4):
		var row := r / 3.5
		var width := (3.5 - absf(j)) * row
		c.draw_rect(Rect2(p.x - width, p.y + (j - 0.5) * row, 2 * width, row + 1), fill)

static func sweep_direction(radial: Vector2, start: float, end: float) -> Vector2:
	# d(cos a, sin a) / da. Direction reverses on alternating casts.
	return Vector2(-radial.y, radial.x) * signf(end - start)

static func floor_marks(c: CanvasItem, b: BossController) -> void:
	if b.current_pattern == null or b.state not in [BossController.State.TELEGRAPH, BossController.State.ACTIVE]:
		return
	var live := b.state == BossController.State.ACTIVE
	var t := b.get_state_progress()
	var origin := b.get_glasses_pos()
	match b.current_pattern.pattern_id:
		&"red_compile":
			_compile_lanes(c,b,t,live)
		&"glasses_beam":
			var start := b.beam_start_angle
			var end := b.beam_end_angle
			if not live:
				var fan := PackedVector2Array([origin])
				for i in 41:
					fan.append(origin + Vector2.from_angle(lerpf(start,end,i/40.0))*b.BEAM_LENGTH)
				c.draw_colored_polygon(fan, Color(0.95,0.06,0.22,0.12+0.16*t))
				for a in [start,end]:
					var stop := origin + Vector2.from_angle(a)*b.BEAM_LENGTH
					c.draw_line(origin,stop,INK,10)
					c.draw_line(origin,stop,AMBER if a == start else RED,5)
				for radius: int in [310, 620, 930]:
					c.draw_arc(origin,radius,minf(start,end),maxf(start,end),60,Color("ac254b98"),4)
					for i in 5:
						var f := (i + fmod(t*2.0,1.0))/5.0
						var v := Vector2.from_angle(lerpf(start,end,f))
						var p := origin + v*radius
						var tip := p + sweep_direction(v, start, end) * 20
						for side in [-1,1]:
							c.draw_line(p+v*side*14,tip,INK,10)
							c.draw_line(p+v*side*14,tip,AMBER,5)
			else:
				c.draw_line(origin, origin + Vector2.from_angle(end)*b.BEAM_LENGTH, Color("f4435599"),4)
		&"code_transmission":
			if not live:
				for dir in b._get_code_fan_directions():
					var tip := origin + dir * 1550
					c.draw_line(origin,tip, Color("64294188"),7)
					c.draw_line(origin,tip,Color("ffcf55de") if b.state_timer < 0.16 else Color("ffb24388"),3)
					var point := origin + dir * (110.0 + t * 175.0)
					for side in [-1, 1]:
						var tail: Vector2 = point - dir * 22.0 + dir.orthogonal() * 14.0 * side
						c.draw_line(tail, point, INK, 9)
						c.draw_line(tail, point, GOLD, 4)
		&"error_zone":
			for active_pass in [false,true]:
				for zone in b.error_zones:
					var ratio := float(zone.timer) / float(zone.telegraph)
					if active_pass != (ratio >= 1.0):
						continue
					for rect in zone.rects:
						_tile(c,rect,ratio,active_pass)
		&"mic_shockwave":
			_ring(c, b.get_body_center(), b.MIC_AOE_RADIUS, t, live)
		&"matrix_cross":
			for lane in b.cross_lanes:
				c.draw_rect(lane,Color("ed124c9c") if live else Color(0.92,0.05,0.16,0.15+0.2*t))
				c.draw_rect(lane, INK,false,8)
				c.draw_rect(lane, WHITE if live else RED,false,4)
				var horizontal := lane.size.x > lane.size.y
				var axis := Vector2.RIGHT if horizontal else Vector2.DOWN
				var side := axis.orthogonal()
				for i in 35:
					var p := lane.position + axis*i*60.0 + side*side.dot(lane.size)/2
					if live:
						diamond(c,p,26,INK,RED)
						spark(c,p,14,WHITE)
					else:
						for d: int in [-1,1]:
							var q := p + side * d * (1.0-t) * (b.current_pattern.radius - 17)
							c.draw_rect(Rect2(q-Vector2(7,7),Vector2(14,14)), INK)
							c.draw_rect(Rect2(q-Vector2(4,4),Vector2(8,8)), AMBER)
		&"data_drop":
			for point in b.drop_points:
				_ring(c,point,b.current_pattern.radius,t,live)
			_falling_blocks(c,b,t,live)

static func _falling_blocks(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	for point in b.drop_points:
		if not live:
			var p := point - Vector2(0, (1.0-t) * 160)
			c.draw_line(p,point,Color("a82a5699"),5)
			diamond(c,p,21+t*20,INK,RED)
			spark(c,p,16,WHITE)
		else:
			for k in 12:
				var v := Vector2.from_angle(k*TAU/12.0)
				var p := point+v*(32.0+t*110.0) - Vector2(0,sin(t*PI)*64)
				diamond(c,p,18-t*12,INK,RED)

static func _ring(c: CanvasItem,p: Vector2,r: float,t: float,live: bool) -> void:
	c.draw_circle(p,r,Color("f40a408a") if live else Color(0.92,0,0.19,0.12+0.19*t))
	c.draw_arc(p,r,0,TAU,48,INK,11)
	c.draw_arc(p,r,0,TAU,48,WHITE if live else RED,5)
	c.draw_arc(p,maxf(1.0,r*t),0,TAU,48,WHITE if live else INK,5)
	for i in 12:
		var v := Vector2.from_angle(i*TAU/12.0)
		diamond(c,p+v*(r-10.0),10,INK,WHITE if live else RED)
		if live:
			c.draw_line(p+v*r*t*0.7,p+v*r,Color("fff3b98c"),6)

static func _tile(c: CanvasItem, rect: Rect2, t: float, live: bool) -> void:
	c.draw_rect(rect,Color("e31043bf") if live else Color(0.86,0.04,0.21,0.17+0.15*t))
	c.draw_rect(rect.grow(-2),INK,false,4)
	c.draw_rect(rect.grow(-5),WHITE if live else AMBER,false,3)
	if live:
		for side in [-1,1]:
			var off := Vector2(19,side*19)
			c.draw_line(rect.get_center()-off,rect.get_center()+off,WHITE,7)
	else:
		var edge := rect.grow(lerpf(-43,-10,t))
		c.draw_rect(edge,Color("ff305888"),false,5)

static func upper(c: CanvasItem,b: BossController) -> void:
	if b.state == BossController.State.FIX:
		_fix_key(c, b.fix_position, b.FIX_RADIUS, b.get_state_progress())
		return
	if b.current_pattern == null or b.state not in [BossController.State.TELEGRAPH,BossController.State.ACTIVE]:
		return
	var t := b.get_state_progress()
	var origin := b.get_glasses_pos()
	var live := b.state == BossController.State.ACTIVE
	match b.current_pattern.pattern_id:
		&"red_compile":
			_compile_packets(c,b,t,live)
		&"glasses_beam":
			if live:
				var dir := Vector2.from_angle(b.beam_current_angle)
				var tip := origin+dir*b.BEAM_LENGTH
				c.draw_line(origin,tip,INK,b.BEAM_HALF_WIDTH*2)
				c.draw_line(origin,tip,RED,b.BEAM_HALF_WIDTH*2-8)
				c.draw_line(origin,tip,Color("ff8245"),26)
				c.draw_line(origin,tip,WHITE,12)
				for i in 23:
					var p := origin+dir*fmod(71*i+t*580,1500)
					p += dir.orthogonal()*sin(18*i+t*15)*36
					c.draw_rect(Rect2(p,Vector2(12,12)), WHITE if i%3 == 0 else RED)
			spark(c,origin+Vector2(22,0),34 if live else 11+13*t,WHITE)
		&"code_transmission":
			for proj in b.code_projectiles:
				var pos: Vector2 = proj.pos
				var dir: Vector2 = proj.vel.normalized()
				var hue := MINT if proj.reflected else GOLD
				for i in range(1,5):
					var at := pos-dir*i*19
					c.draw_rect(Rect2(at-Vector2(9,9),Vector2(18,18)), Color(hue,0.8-i*0.15))
				diamond(c,pos,b.CODE_RADIUS,INK,hue)
				diamond(c,pos,14,INK,INK)
				spark(c,pos,10,WHITE)

static func _compile_lanes(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	var dir := b.compile_dir
	var length := b.COMPILE_SPEED * b.current_pattern.active_duration
	var r := b.current_pattern.radius
	var cleared := b.compile_clear_distance()
	for source in b.compile_starts:
		var start := source + dir * cleared
		var finish := source + dir * length
		c.draw_line(start, finish, Color("df0b3836") if live else Color("ec0e3640"), r*2)
		for side: int in [-1,1]:
			var delta := dir.orthogonal() * side * r
			c.draw_line(start+delta,finish+delta,INK,6)
			c.draw_line(start+delta,finish+delta,RED if live or t < 0.81 else AMBER,3)
		if not live:
			for i in 8:
				var p := start + dir * (94.0 + 152.0 * (i + fposmod(2.5*t,1.0)))
				for side: int in [-1,1]:
					var end := p - dir * 20 + dir.orthogonal() * side * 20
					c.draw_line(p,end,INK,11)
					c.draw_line(p,end,AMBER,5)
			diamond(c,start,22,INK,RED)

static func _compile_packets(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	if not live:
		var origin := b.get_body_center() + Vector2(-170,-190)
		var header := Rect2(origin,Vector2(340,55))
		c.draw_rect(header.grow(5),INK)
		c.draw_rect(header,Color("1c1027"))
		c.draw_rect(Rect2(origin,Vector2(340,5)),RED)
		var command := "> run(ERR_404)".left(int(t * 19) + 1)
		c.draw_string(FONT, origin+Vector2(18,39),command+"_",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("ff7486"))
		return
	for packet in b.red_packets:
		var p: Vector2 = packet.pos
		for i in range(1,6):
			var tail := p - b.compile_dir * (21 + 13*i)
			var delta := b.compile_dir.orthogonal() * (12 * sin(i*5+t*12))
			c.draw_rect(Rect2(tail+delta-Vector2(7,7),Vector2(14,14)), Color(RED,1.0-i*0.16))
		var block := Rect2(p - Vector2(39,26),Vector2(78,52))
		c.draw_rect(block.grow(5),INK)
		c.draw_rect(block,RED)
		c.draw_rect(block.grow(-5),Color("9c0b31"))
		c.draw_string(FONT,p+Vector2(-30,11),PACKET_TEXT[packet.label],HORIZONTAL_ALIGNMENT_LEFT,-1,30,WHITE)
		diamond(c,p+b.compile_dir*39,8,INK,AMBER)

static func _fix_key(c: CanvasItem,p: Vector2,r: float,t: float) -> void:
	var dark := Color("092533")
	var key := p + Vector2(0,-26+7*sin(t*TAU*4))
	c.draw_circle(p,r,Color("0fb7936e"))
	c.draw_arc(p,r,0,TAU,40,dark,12)
	c.draw_arc(p,r,-PI/2,TAU*(1.0-t)-PI/2,48,MINT,7)
	var face := Rect2(key-Vector2(49,30),Vector2(98,60))
	c.draw_rect(face.grow(7),dark)
	c.draw_rect(face,Color("0aa88d"))
	c.draw_rect(face.grow_individual(0,0,0,-9),MINT)
	c.draw_string(FONT,key+Vector2(-36,9),"FIX",HORIZONTAL_ALIGNMENT_LEFT,-1,36,dark)
	for i in 6:
		var q := p + Vector2.from_angle(t*TAU + i*TAU/6.0)*103
		spark(c,q,13,dark)
		diamond(c,q,9,dark,MINT)
	var point := key - Vector2(0,51)
	for side: int in [-1,1]:
		var end := point + Vector2(side*21,-18)
		c.draw_line(point,end,dark,17)
		c.draw_line(point,end,MINT,9)

static func fix_burst(c: CanvasItem, source: Vector2, target: Vector2, t: float) -> void:
	var power := 1.0-t
	var line := PackedVector2Array()
	for i in 15:
		var p := source.lerp(target,i/14.0)
		if i>0 and i<14:
			p.x += 33*power*sin(i*9.3)
		line.append(p)
	if t < 0.48:
		c.draw_polyline(line,Color("085366"), 36*power)
		c.draw_polyline(line,MINT,24*power)
		c.draw_polyline(line,WHITE,11*power)
	var ring := 50+183*(1.0-power*power)
	c.draw_arc(target,ring,0,TAU,48,Color("053b53",power),18*power+1)
	c.draw_arc(target,ring,0,TAU,48,Color(MINT,power),11*power+1)
	for i in 24:
		var direction := Vector2.from_angle(TAU*i/24.0)
		var distance := (120+(i*61)%186)*(1.0-power*power)
		var p := target + direction * distance
		var color := MINT if i%3 else GOLD
		if i%4 == 0:
			spark(c,p,28*power,Color(WHITE,power))
		else:
			diamond(c,p,20*power+1,Color(INK,power),Color(color,power))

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
		&"red_shift":
			_rush_floor(c,b.rush,t,live)
			if live and b.rush.age < RedShift.RUN:
				var foot := b.rush.at(b.rush.age)
				BladeFX.jet(c,foot,b.rush.direction,minf(b.rush.age*840,170),true,true)
		&"combo_slash", &"shadow_step", &"afterimage_rend", &"leap_slam":
			if b.melee != null:
				_melee_floor(c, b.melee, t, live)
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
			var center := b.get_body_center()
			_ring(c,center,b.MIC_AOE_RADIUS,t,live)
			if live:
				var radius := b.MIC_AOE_RADIUS*smoothstep(0,0.92,t)
				for i in 3:
					c.draw_arc(center,maxf(7,radius-i*17),0,TAU,48,Color(AMBER if i==0 else RED,(1.0-t)*0.68),8-i*2)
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
			if live:
				for point: Vector2 in b.drop_points:
					for i in 8:
						var axis := Vector2.from_angle(i*TAU/8.0)
						var start := point+axis*(15.0+t*34.0)
						var turn := start+axis.rotated(0.22*sin(i))*35.0
						var end := turn+axis*(12.0+t*16.0)
						c.draw_polyline(PackedVector2Array([start,turn,end]),Color("5a2b41",(1.0-t)*0.72),5)

static func _falling_blocks(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	for point in b.drop_points:
		if not live:
			var p := point - Vector2(0, (1.0-t) * 160)
			c.draw_line(p,point,Color("a82a5699"),4)
			for sgn in [-1,1]:
				var d := Vector2(sgn*23,-22)
				BladeFX.shard(c,p+d,Vector2.DOWN,31,4,Color("fa1752aa"))
			var size := 18+t*14
			BladeFX.shard(c,p,Vector2.DOWN,size*1.55,size,INK)
			BladeFX.shard(c,p,Vector2.DOWN,size*1.38,size*0.79,RED)
			BladeFX.shard(c,p,Vector2.DOWN,size*1.02,size*0.46,AMBER)
			BladeFX.glint(c,p,Vector2.UP,size*0.77,RED)
		else:
			for k in 12:
				var v := Vector2.from_angle(k*TAU/12.0)
				var p := point+v*(32.0+t*110.0) - Vector2(0,sin(t*PI)*64)
				diamond(c,p,18-t*12,INK,RED)

static func _ring(c: CanvasItem,p: Vector2,r: float,t: float,live: bool) -> void:
	c.draw_circle(p,r,Color("f40a4069") if live else Color(0.88,0,0.19,0.09+0.14*t))
	for i in 4:
		c.draw_arc(p,r-6-i*6,0,TAU,64,Color(RED,0.24-0.055*i),7)
	c.draw_arc(p,r,0,TAU,64,INK,8)
	c.draw_arc(p,r,0,TAU,64,WHITE if live else RED,4)
	c.draw_arc(p,maxf(1.0,r*t),0,TAU,56,WHITE if live else Color("981343bd"),4)
	for i in 4:
		var a := i*PI*0.5
		var v := Vector2.from_angle(a)
		c.draw_arc(p,r-16,a+0.08,a+0.54,14,AMBER if live else RED,4)
		c.draw_arc(p,r-16,a-0.54,a-0.08,14,AMBER if live else RED,4)
		var mark := p+v*(r-15.0)
		BladeFX.shard(c,mark,v,20,12,INK)
		BladeFX.shard(c,mark,v,14,7,WHITE if live else AMBER)
		if live:
			BladeFX.glint(c,mark,v,22,RED)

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
		&"red_shift":
			_rush_cut(c,b.rush,t,live,b.get_body_center())
		&"combo_slash", &"shadow_step", &"afterimage_rend", &"leap_slam":
			if b.melee != null:
				_melee_upper(c, b.melee, t, live, b.get_body_center())
		&"red_compile":
			_compile_packets(c,b,t,live)
		&"glasses_beam":
			if live:
				var dir := Vector2.from_angle(b.beam_current_angle)
				BladeFX.laser(c,origin,dir,b.BEAM_LENGTH,b.BEAM_HALF_WIDTH,t)
			var power := 1.0 if live else smoothstep(0.10,0.95,t)
			for i in 5:
				c.draw_circle(origin+Vector2(0,8),64-i*8,Color(RED,power*0.043),22)
			for side: int in [-1,1]:
				var lens := origin+Vector2(side*16,0)
				BladeFX.glint(c,lens,Vector2.RIGHT,12+8*power,RED,0.42+0.44*power)
		&"code_transmission":
			for proj in b.code_projectiles:
				var pos: Vector2 = proj.pos
				var dir: Vector2 = proj.vel.normalized()
				var hue := MINT if proj.reflected else GOLD
				if proj.reflected:
					BladeFX.jet(c,pos,dir,118,false)
				for i in range(1,5):
					var at := pos-dir*i*19
					c.draw_rect(Rect2(at-Vector2(9,9),Vector2(18,18)), Color(hue,0.8-i*0.15))
				diamond(c,pos,b.CODE_RADIUS,INK,hue)
				diamond(c,pos,14,INK,INK)
				spark(c,pos,10,WHITE)

static func _rush_floor(c: CanvasItem, rush: RedShift, t: float, live: bool) -> void:
	if rush.age < RedShift.RUN:
		# 2x-wide golden dash lane that progressively fills up (0 -> 100%) to telegraph exact parry timing!
		var gold_ink := Color("59320a")
		var base := rush.at(rush.age)
		var side := rush.direction.orthogonal()
		var hw := rush.WIDTH
		if not live:
			var locked := t >= 0.86
			var fill_end := rush.start.lerp(rush.finish, t)
			# 1) Translucent guide lane across the full 2x-wide corridor
			c.draw_line(rush.start, rush.finish, Color("ffd43b24"), hw * 2.0)
			# 2) Progressive golden fill rising from start -> finish AND swelling inward toward full width
			c.draw_line(rush.start, fill_end, Color(1.0, 0.86, 0.25, lerpf(0.28, 0.70, t)), hw * 2.0)
			c.draw_line(rush.start, rush.finish, Color(1.0, 0.90, 0.35, 0.18 + 0.34 * t), lerpf(16.0, hw * 1.85, t))
			# 3) Outer golden rails & end bars
			for sign_x in [-1, 1]:
				var out := side * float(sign_x) * hw
				c.draw_line(rush.start + out, rush.finish + out, gold_ink, 10)
				c.draw_line(rush.start + out, rush.finish + out, WHITE if locked else GOLD, 5)
			c.draw_line(rush.finish - side * hw, rush.finish + side * hw, gold_ink, 10)
			c.draw_line(rush.finish - side * hw, rush.finish + side * hw, WHITE if locked else GOLD, 5)
			c.draw_line(rush.start - side * hw, rush.start + side * hw, gold_ink, 8)
			c.draw_line(rush.start - side * hw, rush.start + side * hw, WHITE if locked else GOLD, 4)
			# 4) Rising front charge bar showing exact launch timing (reaches finish at 100% -> PARRY!)
			c.draw_line(fill_end - side * hw, fill_end + side * hw, gold_ink, 12)
			c.draw_line(fill_end - side * hw, fill_end + side * hw, WHITE if t >= 0.78 else GOLD, 5)
			for i in 5:
				var frac := (float(i) + 0.5) / 5.0
				if frac > t:
					continue
				var p := rush.start.lerp(rush.finish, frac)
				for k in [-1, 1]:
					var a: Vector2 = p - rush.direction * 38.0 + side * (58.0 * k)
					c.draw_line(a, p, gold_ink, 12)
					c.draw_line(a, p, WHITE if locked else GOLD, 5)
			if locked:
				c.draw_line(rush.start, rush.finish, Color(1.0, 0.98, 0.85, 0.42), hw * 1.65)
				BladeFX.glint(c, rush.start, rush.direction, 34.0, GOLD, 0.98)
				BladeFX.glint(c, rush.finish, rush.direction, 28.0, WHITE, 0.95)
		else:
			c.draw_line(base, rush.finish, Color("ffd43b70"), hw * 2.0)
			c.draw_line(rush.finish - side * hw, rush.finish + side * hw, gold_ink, 10)
			c.draw_line(rush.finish - side * hw, rush.finish + side * hw, WHITE, 5)
			c.draw_line(base - side * hw, base + side * hw, gold_ink, 8)
			c.draw_line(base - side * hw, base + side * hw, WHITE, 4)
			for sign_x in [-1, 1]:
				var out := side * float(sign_x) * hw
				c.draw_line(base + out, rush.finish + out, gold_ink, 10)
				c.draw_line(base + out, rush.finish + out, GOLD, 5)
			for i in 5:
				var p := base.lerp(rush.finish, (i + fposmod(t * 3.0, 1.0)) / 5.0)
				for k in [-1, 1]:
					var a: Vector2 = p - rush.direction * 38.0 + side * (58.0 * k)
					c.draw_line(a, p, gold_ink, 12)
					c.draw_line(a, p, WHITE, 5)
	if live and rush.age >= RedShift.RUN and rush.age < RedShift.RUN+0.22:
		var settling := 1.0-(rush.age-RedShift.RUN)/0.22
		for i in 9:
			var d := rush.direction.rotated(PI+(i-4)*0.26)
			var at := rush.finish+d*(23+50*(1.0-settling))
			BladeFX.shard(c,at,d,22*settling,3,Color("a75244",settling*0.66))
	var ring := rush.sector(rush.radius)
	var hit := rush.age >= RedShift.CUT
	c.draw_colored_polygon(ring,Color("ee174a58") if hit else Color("f526522f"))
	c.draw_polyline(ring, INK, 7)
	c.draw_polyline(ring, WHITE if hit else RED, 3)
	if hit and rush.age < RedShift.CUT+0.11:
		# Full 360-degree circular slash burst around the boss, matching exact hit radius.
		var energy := 1.0-(rush.age-RedShift.CUT)/0.11
		c.draw_colored_polygon(ring,Color(1.0,0.24,0.12,energy*0.30))
		c.draw_arc(rush.finish,rush.radius*lerpf(0.45,1.04,1.0-energy),0,TAU,48,Color(WHITE,energy*0.9),7)
		for i in 16:
			var ray := rush.facing.rotated(i * TAU / 16.0)
			BladeFX.shard(c,rush.finish+ray*rush.radius*0.64,ray,rush.radius*0.35,4.5*energy,Color(WHITE,energy*0.88))
	if not hit:
		var advance := lerpf(0.12,0.46,t) if not live else lerpf(0.46,1.0,rush.age / RedShift.CUT)
		c.draw_arc(rush.finish, rush.radius * advance, 0, TAU, 48, Color("ff623fbb"), 6)
	for i in 12:
		var v := rush.facing.rotated(i * TAU / 12.0)
		var rim := rush.finish + v * (rush.radius - 14)
		c.draw_rect(Rect2(rim-Vector2(6,6),Vector2(12,12)), WHITE if hit else RED)

static func _rush_cut(c: CanvasItem, rush: RedShift, t: float, live: bool, body: Vector2) -> void:
	if not live:
		var center := body + Vector2(0,-52)
		for i in 6:
			var pos := center + Vector2.from_angle(t*1.4 + i*TAU/6) * (127-89*t)
			c.draw_rect(Rect2(pos-Vector2(6,6),Vector2(12,12)),RED)
		BladeFX.glint(c,center+Vector2(18,0),Vector2.RIGHT,12+12*t,RED)
	BladeFX.teacher_arm(c,body,rush,live,t)

static func _melee_floor(c: CanvasItem, m: Phase2Melee, t: float, live: bool) -> void:
	match m.kind:
		&"combo_slash":
			# Golden yellow visuals with progressive fill + parry flash on all 3 beats!
			var gold_ink := Color("59320a")
			var gold_guide := Color("ffd43b24")
			var gold_hot := Color("ffe86a92")
			if not live:
				var locked := t >= 0.84
				var arc := Phase2Melee.arc_polygon(m.origin, m.facing, m.radius, Phase2Melee.COMBO_SLASH_HALF_ARC)
				var fill_arc := Phase2Melee.arc_polygon(m.origin, m.facing, m.radius * lerpf(0.18, 1.0, t), Phase2Melee.COMBO_SLASH_HALF_ARC)
				c.draw_colored_polygon(arc, gold_guide)
				c.draw_colored_polygon(fill_arc, Color(1.0, 0.86, 0.25, lerpf(0.28, 0.68, t)))
				c.draw_polyline(arc, gold_ink, 7)
				c.draw_polyline(arc, WHITE if locked else GOLD, 4)
				c.draw_polyline(fill_arc, WHITE if t >= 0.78 else GOLD, 5)
				if locked:
					BladeFX.glint(c, m.origin + m.facing * m.radius * 0.5, m.facing, 30.0, WHITE, 0.95)
			elif m.stage == 1 or m.stage == 3:
				var arc := Phase2Melee.arc_polygon(m.origin, m.facing, m.radius, Phase2Melee.COMBO_SLASH_HALF_ARC)
				c.draw_colored_polygon(arc, gold_hot)
				c.draw_polyline(arc, gold_ink, 7)
				c.draw_polyline(arc, WHITE, 4)
			elif m.stage == 2:
				var p2 := clampf((m.age - Phase2Melee.COMBO_BEAT_1_END) / (Phase2Melee.COMBO_BEAT_2_START - Phase2Melee.COMBO_BEAT_1_END), 0.0, 1.0)
				var locked2 := p2 >= 0.76
				var arc := Phase2Melee.arc_polygon(m.origin, m.facing, m.radius, Phase2Melee.COMBO_SLASH_HALF_ARC)
				var fill_arc := Phase2Melee.arc_polygon(m.origin, m.facing, m.radius * lerpf(0.18, 1.0, p2), Phase2Melee.COMBO_SLASH_HALF_ARC)
				c.draw_colored_polygon(arc, gold_guide)
				c.draw_colored_polygon(fill_arc, Color(1.0, 0.86, 0.25, lerpf(0.28, 0.68, p2)))
				c.draw_polyline(arc, gold_ink, 7)
				c.draw_polyline(arc, WHITE if locked2 else GOLD, 4)
				c.draw_polyline(fill_arc, WHITE if locked2 else GOLD, 5)
				if locked2:
					BladeFX.glint(c, m.origin + m.facing * m.radius * 0.5, m.facing, 28.0, WHITE, 0.95)
			else:
				var base_pt := m.start if m.stage == 5 else m.origin
				var tip := m.origin + m.facing * Phase2Melee.COMBO_THRUST_LEN
				var side := m.facing.orthogonal() * Phase2Melee.COMBO_THRUST_HALF_W
				var active_now := m.stage == 5 and m.age <= Phase2Melee.COMBO_BEAT_3_END
				if active_now:
					c.draw_line(base_pt, tip, gold_hot, Phase2Melee.COMBO_THRUST_HALF_W * 2.0)
					for s in [-1, 1]:
						c.draw_line(base_pt + side * s, tip + side * s, gold_ink, 9)
						c.draw_line(base_pt + side * s, tip + side * s, WHITE, 4)
					c.draw_line(base_pt, tip, WHITE, 14)
				elif m.stage == 4:
					var p3 := clampf((m.age - Phase2Melee.COMBO_BEAT_2_END) / (Phase2Melee.COMBO_BEAT_3_START - Phase2Melee.COMBO_BEAT_2_END), 0.0, 1.0)
					var locked3 := p3 >= 0.76
					var fill_end := base_pt.lerp(tip, p3)
					c.draw_line(base_pt, tip, gold_guide, Phase2Melee.COMBO_THRUST_HALF_W * 2.0)
					c.draw_line(base_pt, fill_end, Color(1.0, 0.86, 0.25, lerpf(0.28, 0.70, p3)), Phase2Melee.COMBO_THRUST_HALF_W * 2.0)
					for s in [-1, 1]:
						c.draw_line(base_pt + side * s, tip + side * s, gold_ink, 9)
						c.draw_line(base_pt + side * s, tip + side * s, WHITE if locked3 else GOLD, 4)
					c.draw_line(fill_end - side, fill_end + side, gold_ink, 11)
					c.draw_line(fill_end - side, fill_end + side, WHITE if locked3 else GOLD, 5)
					if locked3:
						BladeFX.glint(c, base_pt, m.facing, 30.0, GOLD, 0.98)
		&"shadow_step":
			if not live:
				# 2s stationary glitch charge: crimson shards & static bars whirl around the boss
				var center := m.start + Vector2(0.0, -78.0)
				for i in 12:
					var ang := i * TAU / 12.0 + t * 9.5
					var orbit := lerpf(155.0, 46.0, t) + sin(t * 28.0 + i) * 14.0
					var p := center + Vector2(cos(ang) * orbit, sin(ang) * orbit * 0.55)
					BladeFX.shard(c, p, Vector2.from_angle(ang + PI * 0.5), 22.0 + 10.0 * t, 5.5, Color(RED, 0.88))
				for b_i in 5:
					var gy := -155.0 + float(b_i) * 34.0 + sin(t * 42.0 + b_i * 3.0) * 8.0
					var gx := sin(t * 53.0 + b_i * 7.0) * 34.0
					c.draw_rect(Rect2(m.start + Vector2(gx - 58.0, gy), Vector2(116.0, 6.0)), Color(RED if b_i % 2 == 0 else WHITE, 0.45 + 0.4 * t))
				c.draw_arc(m.start, lerpf(130.0, 32.0, t), 0, TAU, 32, Color(RED, 0.75), 5)
			elif m.stage == 0:
				# 1.5s completely invisible: only tiny fading glitch specks where boss vanished
				if m.age < 0.35:
					var fade := 1.0 - m.age / 0.35
					for i in 10:
						var ang := i * TAU / 10.0 + m.age * 8.0
						var p := m.start + Vector2.from_angle(ang) * (50.0 + 170.0 * (1.0 - fade))
						BladeFX.shard(c, p, Vector2.from_angle(ang), 26.0 * fade, 5.0 * fade, Color(RED, fade))
			else:
				var hit := m.age >= Phase2Melee.SHADOW_SLASH_TIME and m.age <= Phase2Melee.SHADOW_SLASH_END
				var arc := Phase2Melee.arc_polygon(m.finish, m.facing, m.radius, Phase2Melee.SHADOW_HALF_ARC)
				c.draw_colored_polygon(arc, Color("ee174a74") if hit else Color("f5265238"))
				c.draw_polyline(arc, INK, 8)
				c.draw_polyline(arc, WHITE if hit else RED, 4)
				if not hit and m.age < Phase2Melee.SHADOW_SLASH_TIME:
					var fill_p := clampf((m.age - Phase2Melee.SHADOW_VANISH_TIME) / (Phase2Melee.SHADOW_SLASH_TIME - Phase2Melee.SHADOW_VANISH_TIME), 0.0, 1.0)
					c.draw_polyline(Phase2Melee.arc_polygon(m.finish, m.facing, m.radius * fill_p, Phase2Melee.SHADOW_HALF_ARC), AMBER, 6)
				elif hit:
					for i in 15:
						var ray := m.facing.rotated(lerpf(-Phase2Melee.SHADOW_HALF_ARC, Phase2Melee.SHADOW_HALF_ARC, float(i) / 14.0))
						BladeFX.shard(c, m.finish + ray * m.radius * 0.65, ray, m.radius * 0.35, 6.0, Color(WHITE, 0.9))
		&"afterimage_rend":
			var side := m.facing.orthogonal()
			var gold_ink := Color("59320a")
			if not live:
				# 2s GOLDEN homing trajectory that smoothly fills up (0 -> 100%) to telegraph exact parry timing!
				var hw := Phase2Melee.REND_DIRECT_HALF_W
				var locked := t >= 0.94
				var fill_end := m.start.lerp(m.finish, t)
				# 1) Translucent guide lane across the full trajectory
				c.draw_line(m.start, m.finish, Color("ffd43b24"), hw * 2.0)
				# 2) Progressive golden fill rising from start -> finish AND swelling inward toward full width
				c.draw_line(m.start, fill_end, Color(1.0, 0.86, 0.25, lerpf(0.28, 0.70, t)), hw * 2.0)
				c.draw_line(m.start, m.finish, Color(1.0, 0.90, 0.35, 0.18 + 0.34 * t), lerpf(10.0, hw * 1.85, t))
				# 3) Outer golden lane rails + end cap
				for s in [-1, 1]:
					c.draw_line(m.start + side * hw * s, m.finish + side * hw * s, gold_ink, 9)
					c.draw_line(m.start + side * hw * s, m.finish + side * hw * s, WHITE if locked else GOLD, 4)
				c.draw_line(m.finish - side * hw, m.finish + side * hw, gold_ink, 9)
				c.draw_line(m.finish - side * hw, m.finish + side * hw, WHITE if locked else GOLD, 4)
				# 4) Crisp rising front bar showing exact charge progress toward launch (hits finish at 100% -> PARRY!)
				c.draw_line(fill_end - side * hw, fill_end + side * hw, gold_ink, 11)
				c.draw_line(fill_end - side * hw, fill_end + side * hw, WHITE if t >= 0.82 else GOLD, 5)
				for i in 5:
					var frac := (float(i) + 0.5) / 5.0
					if frac > t:
						continue
					var p := m.start.lerp(m.finish, frac)
					for k in [-1, 1]:
						var wing: Vector2 = p - m.facing * 24.0 + side * (28.0 * k)
						c.draw_line(wing, p, gold_ink, 10)
						c.draw_line(wing, p, WHITE if locked else GOLD, 4)
				if locked:
					# Final parry-timing flash right before launch!
					c.draw_line(m.start, m.finish, Color(1.0, 0.98, 0.85, 0.45), hw * 1.65)
					BladeFX.glint(c, m.start, m.facing, 34.0, GOLD, 0.98)
					BladeFX.glint(c, m.finish, m.facing, 28.0, WHITE, 0.95)
			elif m.stage == 1:
				var hw := Phase2Melee.REND_DIRECT_HALF_W
				c.draw_line(m.start, m.origin, Color("ffd43baa"), hw * 2.0)
				c.draw_line(m.start, m.origin, WHITE, 14)
				BladeFX.jet(c, m.origin, m.facing, 230.0, true, true)
			elif m.stage == 2:
				var charge := clampf((m.age - Phase2Melee.REND_DASH_TIME) / (Phase2Melee.REND_DETONATE_TIME - Phase2Melee.REND_DASH_TIME), 0.0, 1.0)
				var hw := Phase2Melee.REND_BLAST_HALF_W
				c.draw_line(m.start, m.finish, Color("f526523a"), hw * 2.0)
				c.draw_line(m.start, m.finish, Color("ff5c77cc"), lerpf(20.0, hw * 1.92, charge))
				for s in [-1, 1]:
					c.draw_line(m.start + side * hw * s, m.finish + side * hw * s, INK, 10)
					c.draw_line(m.start + side * hw * s, m.finish + side * hw * s, WHITE if charge >= 0.72 else AMBER, 4)
				for i in 8:
					var p := m.start.lerp(m.finish, float(i + 1) / 9.0)
					BladeFX.glint(c, p, side, 18.0 + 22.0 * charge, RED, 0.9)
			else:
				var blast_t := clampf((m.age - Phase2Melee.REND_DETONATE_TIME) / (Phase2Melee.REND_DETONATE_END - Phase2Melee.REND_DETONATE_TIME), 0.0, 1.0)
				var power := 1.0 - blast_t
				var hw := Phase2Melee.REND_BLAST_HALF_W
				c.draw_line(m.start, m.finish, Color(1.0, 0.12, 0.28, 0.85 * power), hw * 2.15)
				c.draw_line(m.start, m.finish, Color(1.0, 0.95, 0.82, 0.96 * power), hw * 0.65)
				for i in 10:
					var p := m.start.lerp(m.finish, float(i) / 9.0)
					c.draw_circle(p, hw * (0.55 + 0.65 * blast_t), Color(1.0, 0.25, 0.35, 0.36 * power))
					var cross_dir := side.rotated(0.4 if i % 2 == 0 else -0.4)
					BladeFX.shard(c, p, cross_dir, hw * 1.35, 13.0 * power, Color(WHITE, power))
		&"leap_slam":
			var fixed_dirs := m.get_cross_dirs()
			var landing_prog := t if not live else 1.0
			var slammed := live and m.age >= Phase2Melee.LEAP_LAND_TIME
			var slam_hot := slammed and m.age <= Phase2Melee.LEAP_LAND_TIME + 0.16
			# Fixed + cross tracking reticle under player's feet during the 3s sky vanish!
			c.draw_circle(m.finish, m.radius, Color("ee174a85") if slam_hot else Color("f526522e"))
			c.draw_arc(m.finish, m.radius, 0, TAU, 48, INK, 8)
			c.draw_arc(m.finish, m.radius, 0, TAU, 48, WHITE if slam_hot else RED, 4)
			if not slammed:
				# 3-second countdown fill ring + sharp + homing crosshair right under feet
				c.draw_arc(m.finish, m.radius * landing_prog, 0, TAU, 44, WHITE if t >= Phase2Melee.LEAP_LOCK_PROG else AMBER, 6)
				for dir in fixed_dirs:
					var end_pt := m.finish + dir * Phase2Melee.LEAP_WAVE_LEN
					var side := dir.orthogonal() * Phase2Melee.LEAP_WAVE_HALF_W
					c.draw_line(m.finish, end_pt, Color("f5265226"), Phase2Melee.LEAP_WAVE_HALF_W * 1.85)
					for s in [-1, 1]:
						c.draw_line(m.finish + side * s, end_pt + side * s, INK, 6)
						c.draw_line(m.finish + side * s, end_pt + side * s, WHITE if t >= Phase2Melee.LEAP_LOCK_PROG else AMBER, 3)
					c.draw_line(m.finish, m.finish + dir * (m.radius * 1.25), WHITE if t >= Phase2Melee.LEAP_LOCK_PROG else RED, 5)
			else:
				# Cracked ground crater + faint persistent fixed + lanes between waves
				for ci in 10:
					var ca := ci * TAU / 10.0 + 0.15
					var cp := m.finish + Vector2.from_angle(ca) * (m.radius * 0.98)
					c.draw_line(m.finish + Vector2.from_angle(ca) * 30.0, cp, INK, 6)
					c.draw_line(m.finish + Vector2.from_angle(ca) * 30.0, cp, Color("ff5c77cc"), 2.5)
				for dir in fixed_dirs:
					var end_pt := m.finish + dir * Phase2Melee.LEAP_WAVE_LEN
					c.draw_line(m.finish, end_pt, Color("f526521e"), Phase2Melee.LEAP_WAVE_HALF_W * 1.7)
			# Active fixed + CRIMSON LIGHTNING wave eruptions (팡 · 팡 · 팡!)
			if live and m.active_wave_index >= 1:
				var w_start := Phase2Melee.LEAP_WAVE_1_START if m.active_wave_index == 1 else (Phase2Melee.LEAP_WAVE_2_START if m.active_wave_index == 2 else Phase2Melee.LEAP_WAVE_3_START)
				var w_end := Phase2Melee.LEAP_WAVE_1_END if m.active_wave_index == 1 else (Phase2Melee.LEAP_WAVE_2_END if m.active_wave_index == 2 else Phase2Melee.LEAP_WAVE_3_END)
				var w_hw := Phase2Melee.LEAP_WAVE_3_HALF_W if m.active_wave_index == 3 else Phase2Melee.LEAP_WAVE_HALF_W
				var local_age := m.age - w_start
				if m.age <= w_end:
					var w_prog := clampf(local_age / (w_end - w_start), 0.0, 1.0)
					var w_power := 1.0 - smoothstep(0.52, 1.0, w_prog)
					var reach := Phase2Melee.LEAP_WAVE_LEN * smoothstep(0.0, 0.18, local_age)
					var flicker := int(m.age * 36.0) + m.active_wave_index * 17
					var overcharged := m.active_wave_index == 3
					for d_idx in fixed_dirs.size():
						var dir := fixed_dirs[d_idx]
						var end_pt := m.finish + dir * reach
						var side := dir.orthogonal()
						# Scorched crimson electric floor glow
						c.draw_line(m.finish, end_pt, Color(0.75, 0.04, 0.22, 0.44 * w_power), w_hw * 2.05)
						c.draw_line(m.finish, end_pt, Color(1.0, 0.16, 0.36, 0.34 * w_power), w_hw * 1.1)
						# 3 crackling crimson lightning arcs racing along each fixed + corridor!
						_crimson_bolt(c, m.finish, end_pt, 15.0 if overcharged else 12.0, w_power, flicker + d_idx * 31, overcharged)
						_crimson_bolt(c, m.finish + side * (w_hw * 0.42), end_pt + side * (w_hw * 0.36), 7.0, w_power * 0.9, flicker + d_idx * 47 + 9, overcharged)
						_crimson_bolt(c, m.finish - side * (w_hw * 0.42), end_pt - side * (w_hw * 0.36), 7.0, w_power * 0.9, flicker + d_idx * 61 + 19, overcharged)

static func _melee_upper(c: CanvasItem, m: Phase2Melee, _t: float, live: bool, body: Vector2) -> void:
	if not live:
		return
	match m.kind:
		&"combo_slash":
			# Blazing GOLDEN parryable sword sweeps & thrust!
			if m.stage == 1 and m.age <= 0.22:
				var u := clampf(m.age / 0.22, 0.0, 1.0)
				var a := m.facing.angle() - Phase2Melee.COMBO_SLASH_HALF_ARC
				var b := m.facing.angle() + Phase2Melee.COMBO_SLASH_HALF_ARC
				BladeFX.sweep(c, m.origin, a, lerpf(a, b, smoothstep(0.0, 0.78, u)), m.radius, u, false, true)
			elif m.stage == 3 and (m.age - Phase2Melee.COMBO_BEAT_2_START) <= 0.22:
				var u := clampf((m.age - Phase2Melee.COMBO_BEAT_2_START) / 0.22, 0.0, 1.0)
				var a := m.facing.angle() + Phase2Melee.COMBO_SLASH_HALF_ARC
				var b := m.facing.angle() - Phase2Melee.COMBO_SLASH_HALF_ARC
				BladeFX.sweep(c, m.origin, a, lerpf(a, b, smoothstep(0.0, 0.78, u)), m.radius, u, false, true)
			elif m.stage == 5 and (m.age - Phase2Melee.COMBO_BEAT_3_START) <= 0.28:
				var u := clampf((m.age - Phase2Melee.COMBO_BEAT_3_START) / 0.28, 0.0, 1.0)
				var tip := body + m.facing * lerpf(160.0, Phase2Melee.COMBO_THRUST_LEN, smoothstep(0.0, 0.42, u))
				BladeFX.gold_blade(c, body, tip, true)
		&"shadow_step":
			if m.stage == 2 and (m.age - Phase2Melee.SHADOW_SLASH_TIME) <= 0.28:
				var u := clampf((m.age - Phase2Melee.SHADOW_SLASH_TIME) / 0.28, 0.0, 1.0)
				var a := m.facing.angle() - Phase2Melee.SHADOW_HALF_ARC
				var b := m.facing.angle() + Phase2Melee.SHADOW_HALF_ARC
				BladeFX.sweep(c, m.finish, a, lerpf(a, b, smoothstep(0.0, 0.72, u)), m.radius, u, true)
		&"leap_slam":
			# Dramatic landing shock ring + flying ground debris shards shooting upward on impact!
			if m.age >= Phase2Melee.LEAP_LAND_TIME and m.age <= Phase2Melee.LEAP_LAND_TIME + 0.42:
				var u := clampf((m.age - Phase2Melee.LEAP_LAND_TIME) / 0.42, 0.0, 1.0)
				var power := 1.0 - u
				c.draw_arc(m.finish, lerpf(48.0, m.radius * 1.35, u), 0, TAU, 48, Color(WHITE, power), 15.0 * power)
				c.draw_arc(m.finish, lerpf(24.0, m.radius * 1.10, u), 0, TAU, 48, Color(RED, power), 10.0 * power)
				for d_i in 14:
					var ang := d_i * TAU / 14.0 + 0.25
					var spread := lerpf(28.0, 265.0 + float((d_i * 37) % 90), u)
					var arc_y := -sin(PI * minf(1.0, u * 1.15)) * (160.0 + float((d_i * 53) % 130))
					var dp := m.finish + Vector2(cos(ang) * spread, sin(ang) * spread * 0.55 + arc_y)
					var shard_dir := Vector2(cos(ang) * 0.45, -1.0 + u * 1.4).normalized()
					BladeFX.shard(c, dp, shard_dir, 26.0 * power, 9.0 * power, Color(INK, power))
					BladeFX.shard(c, dp, shard_dir, 20.0 * power, 5.5 * power, Color(AMBER if d_i % 3 == 0 else RED, power))
			# Sky-piercing vertical CRIMSON LIGHTNING bolts erupting straight UP out of the cracked floor!
			if m.active_wave_index >= 1:
				var w_start := Phase2Melee.LEAP_WAVE_1_START if m.active_wave_index == 1 else (Phase2Melee.LEAP_WAVE_2_START if m.active_wave_index == 2 else Phase2Melee.LEAP_WAVE_3_START)
				var w_end := Phase2Melee.LEAP_WAVE_1_END if m.active_wave_index == 1 else (Phase2Melee.LEAP_WAVE_2_END if m.active_wave_index == 2 else Phase2Melee.LEAP_WAVE_3_END)
				var local_age := m.age - w_start
				if m.age <= w_end:
					var w_prog := clampf(local_age / (w_end - w_start), 0.0, 1.0)
					var w_power := 1.0 - smoothstep(0.52, 1.0, w_prog)
					var reach := Phase2Melee.LEAP_WAVE_LEN * smoothstep(0.0, 0.18, local_age)
					var overcharged := m.active_wave_index == 3
					var pillar_scale := 1.28 if overcharged else 1.0
					var flicker := int(m.age * 40.0) + m.active_wave_index * 23
					var dirs := m.get_cross_dirs_for_wave(m.active_wave_index)
					for d_idx in dirs.size():
						var dir := dirs[d_idx]
						for s_idx in 6:
							var dist := 110.0 + float(s_idx) * 165.0
							if dist > reach:
								break
							var base_pt := m.finish + dir * dist
							var bolt_h := (165.0 + float((s_idx * 43) % 95)) * pillar_scale * (0.55 + 0.45 * w_power)
							var top_pt := base_pt + Vector2(dir.x * 26.0, -bolt_h)
							_crimson_bolt(c, base_pt, top_pt, 12.0 * pillar_scale, w_power, flicker + d_idx * 19 + s_idx * 37, overcharged)
							# Ground electric flash node
							c.draw_circle(base_pt, 24.0 * w_power * pillar_scale, Color(1.0, 0.15, 0.35, 0.45 * w_power))
							BladeFX.glint(c, base_pt, dir, 26.0 * w_power * pillar_scale, GOLD if overcharged else RED, w_power)

static func _crimson_bolt(c: CanvasItem, a: Vector2, b: Vector2, width: float, power: float, seed_val: int, overcharged: bool = false) -> void:
	if power <= 0.02 or a.distance_squared_to(b) < 4.0:
		return
	var segs := 9
	var dir := a.direction_to(b)
	var perp := dir.orthogonal()
	var total_len := a.distance_to(b)
	var jitter_amp := clampf(total_len * 0.075, 10.0, 36.0)
	var pts := PackedVector2Array()
	pts.append(a)
	for i in range(1, segs):
		var frac := float(i) / float(segs)
		var h := sin(float(seed_val * 17 + i * 73)) * cos(float(seed_val * 11 + i * 29))
		pts.append(a.lerp(b, frac) + perp * (h * jitter_amp))
	pts.append(b)
	c.draw_polyline(pts, Color(0.45, 0.03, 0.16, 0.65 * power), width * 2.3)
	c.draw_polyline(pts, Color(1.0, 0.10, 0.28, 0.95 * power), width)
	c.draw_polyline(pts, Color(1.0, 0.45, 0.62, 0.95 * power), maxf(2.5, width * 0.52))
	c.draw_polyline(pts, Color(1.0, 0.96, 0.80 if overcharged else 0.96, power), maxf(1.8, width * 0.26))
	# Forked electric branches snapping off the main bolt
	for f_idx in [2, 5, 7]:
		if f_idx < pts.size() - 1:
			var origin_pt := pts[f_idx]
			var side_sign := 1.0 if ((seed_val + f_idx) % 2 == 0) else -1.0
			var fork_dir := dir.rotated(side_sign * 0.65)
			var fork_len := clampf(total_len * 0.16, 28.0, 88.0)
			var mid_pt := origin_pt + fork_dir * (fork_len * 0.55) + perp * (side_sign * 10.0)
			var tip_pt := origin_pt + fork_dir * fork_len
			var fpts := PackedVector2Array([origin_pt, mid_pt, tip_pt])
			c.draw_polyline(fpts, Color(1.0, 0.15, 0.34, 0.82 * power), maxf(2.5, width * 0.48))
			c.draw_polyline(fpts, Color(WHITE, 0.85 * power), maxf(1.4, width * 0.20))

static func _compile_lanes(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	monitor_warning(c,t,live)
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

static func beam_residue(c: CanvasItem, layers: Array[Dictionary]) -> void:
	for trace in layers:
		var source: Vector2 = trace.from
		var axis: Vector2 = trace.direction
		var life: float = trace.life / 0.80
		var tint := Color("322b36")
		c.draw_line(source+axis*48,source+axis*1500,Color(tint,life*0.21),18)
		for i in 13:
			var p := source+axis*(87+i*106)
			var edge := axis.orthogonal()*sin(i*197+axis.x*41)*12.0
			c.draw_line(p+edge,p-edge+axis*(28+(i%4)*10),Color(tint,life*0.39),3)
		if trace.life<0.48 and trace.life>0.10:
			for i in 3:
				var p := source+axis*(195+i*330)-Vector2(0,(0.48-trace.life)*97)
				c.draw_circle(p,9+(0.48-trace.life)*13,Color("78677b",life*0.11),10)

static func room_permission(c: CanvasItem,time: float) -> void:
	var elapsed := 1.45-time
	for i in 8:
		var intensity := smoothstep(i*0.052,i*0.052+0.12,elapsed) * smoothstep(0.0,0.40,time)
		var x := 50.0 if i%2==0 else 1865.0
		var p := Vector2(x,278+int(i/2)*171)
		c.draw_circle(p,84,Color(MINT,0.12*intensity),20)
		c.draw_circle(p,50,Color(MINT,0.24*intensity),20)
		c.draw_rect(Rect2(p-Vector2(26,14),Vector2(52,28)),Color(MINT,intensity))

static func authority_packets(c: CanvasItem,boss: BossController) -> void:
	for packet in boss.code_projectiles:
		var pos: Vector2 = packet.pos
		var tint := MINT if packet.reflected else GOLD
		var angle := boss.anim_time*8.0
		for i in 4:
			var d := Vector2.from_angle(angle+i*PI*0.5)
			c.draw_line(pos+d*42,pos+d*56,Color(tint,0.81),4)
static func monitor_warning(c: CanvasItem,t: float,live: bool) -> void:
	for i in 8:
		var light := smoothstep(i*0.095,i*0.095+0.22,t) if not live else 1.0-0.54*t
		var x := 51.0 if i%2==0 else 1865.0
		var p := Vector2(x,278+int(i/2)*171)
		c.draw_circle(p,72,Color(RED,0.10*light),20)
		c.draw_rect(Rect2(p-Vector2(25,12),Vector2(50,24)),Color(RED,0.54*light))

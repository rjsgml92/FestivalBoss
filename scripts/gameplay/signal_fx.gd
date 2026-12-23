class_name SignalFX
extends RefCounted
## Marks use the controller's world positions and radii. Gold diamonds can be parried.
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const PACKET_TEXT := ["404", "ERR", "500"]
const INK := Color("461436")
const DARK_INK := Color("160207")
const DARK_BLOOD := Color("630516")
const DARK_RED := Color("b80e2b")
const DARK_HI := Color("ff3052")
const DARK_CORE := Color("ffd6de")
const RED := Color("ff214d")
const AMBER := Color("ffad55")
const ORANGE := Color("ff8f3a")
const GOLD := Color("ffe86a")
const BF_INK := Color("050508")
const BF_DEEP := Color("15161f")
const BF_SMOKE := Color("3b3f4f")
const BF_EDGE := Color("dce3f0")
const BF_CORE := Color("ffffff")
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
			_rush_floor(c,b.rush,t,live,b.press_now(),b.melee_only)
			if live and b.rush.age < RedShift.RUN:
				var foot := b.rush.at(b.rush.age)
				BladeFX.jet(c,foot,b.rush.direction,minf(b.rush.age*840,170),true,not b.melee_only,false,b.melee_only)
		&"combo_slash", &"shadow_step", &"afterimage_rend", &"leap_slam":
			if b.melee != null:
				_melee_floor(c, b.melee, t, live, b.press_now(), b.melee_only)
		&"red_compile":
			_compile_lanes(c,b,t,live)
		&"glasses_beam":
			if b.melee_only:
				var dir := Vector2.from_angle(b.beam_current_angle)
				var side := dir.orthogonal()
				var stop := origin + dir * b.BEAM_LENGTH
				var bw := b.beam_half_width()
				if not live or not b.beam_lit:
					var aim_t := t if not live else b.beam_recharge()
					var locked := b.beam_locked
					var guide_w := lerpf(bw * 2.1, bw, smoothstep(0.0, 0.85, aim_t))
					c.draw_line(origin, stop, Color(0.24, 0.01, 0.06, 0.24 + 0.26 * aim_t), bw * 2.0)
					c.draw_line(origin, stop, Color(0.86, 0.08, 0.22, 0.30 + 0.45 * aim_t), lerpf(4.0, bw * 1.45, aim_t * aim_t))
					for s in [-1.0, 1.0]:
						c.draw_line(origin + side * guide_w * s, stop + side * guide_w * s, DARK_INK, 9)
						c.draw_line(origin + side * guide_w * s, stop + side * guide_w * s, DARK_CORE if locked else DARK_HI, 4)
					c.draw_line(origin, stop, DARK_CORE if locked else DARK_RED, 5 if locked else 3)
					if locked:
						BladeFX.glint(c, origin + dir * 36.0, dir, 34.0, DARK_HI, 0.95)
				else:
					c.draw_line(origin, stop, Color(0.26, 0.01, 0.06, 0.55), bw * 2.3)
				return
			var start := b.beam_start_angle
			var end := b.beam_end_angle
			if live and not b.beam_lit:
				t = b.beam_recharge()
			if not live or not b.beam_lit:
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
				var bf := b.melee_only
				for dir in b._get_code_fan_directions():
					var tip := origin + dir * 1550
					c.draw_line(origin, tip, Color(BF_INK, 0.85) if bf else Color("64294188"), 10 if bf else 7)
					c.draw_line(origin, tip, (BF_CORE if b.state_timer < 0.16 else BF_EDGE) if bf else (Color("ffcf55de") if b.state_timer < 0.16 else Color("ffb24388")), 4 if bf else 3)
					var point := origin + dir * (110.0 + t * 175.0)
					for side in [-1, 1]:
						var tail: Vector2 = point - dir * 22.0 + dir.orthogonal() * 14.0 * side
						c.draw_line(tail, point, BF_INK if bf else INK, 11 if bf else 9)
						c.draw_line(tail, point, BF_CORE if bf else GOLD, 4)
		&"error_zone":
			var dark := b.melee_only
			for active_pass in [false,true]:
				for zone in b.error_zones:
					var ratio := float(zone.timer) / float(zone.telegraph)
					if active_pass != (ratio >= 1.0):
						continue
					var fill_col := (Color(0.36, 0.02, 0.08, 0.82) if active_pass else Color(0.24, 0.01, 0.06, 0.28 + 0.22 * ratio)) if dark else (Color("e31043bf") if active_pass else Color(0.86,0.04,0.21,0.17+0.15*ratio))
					var border_col := (DARK_CORE if active_pass else DARK_HI) if dark else (WHITE if active_pass else AMBER)
					var tile_ink := DARK_INK if dark else INK
					var grow_edge := lerpf(-43.0, -10.0, ratio)
					for rect in zone.rects:
						c.draw_rect(rect, fill_col)
						c.draw_rect(rect.grow(-2), tile_ink, false, 4)
						c.draw_rect(rect.grow(-5), border_col, false, 3)
						if active_pass:
							var center: Vector2 = rect.get_center()
							c.draw_line(center - Vector2(19, -19), center + Vector2(19, -19), DARK_CORE if dark else WHITE, 7)
							c.draw_line(center - Vector2(19, 19), center + Vector2(19, 19), DARK_CORE if dark else WHITE, 7)
						else:
							c.draw_rect(rect.grow(grow_edge), Color(DARK_RED, 0.65) if dark else Color("ff305888"), false, 5)
			if b.phase == 2:
				for zone in b.error_zones:
					OverrideFX.zone_frame(c,zone)
		&"mic_shockwave":
			var center := b.get_body_center()
			var dark := b.melee_only
			var fest_gold := not dark
			_ring(c, center, b.mic_radius(), t, live, fest_gold, dark)
			if live and (b.phase == 2 or dark):
				OverrideFX.roar(c, center, b.mic_radius(), t, dark, fest_gold)
			if live:
				var radius := b.mic_radius()*smoothstep(0,0.92,t)
				var outer_col := DARK_BLOOD if dark else GOLD
				var inner_col := DARK_HI if dark else WHITE
				for i in 3:
					c.draw_arc(center,maxf(7,radius-i*17),0,TAU,48,Color(inner_col if i==0 else outer_col,(1.0-t)*0.78),8-i*2)
		&"matrix_cross":
			if live:
				CrossFX.fire(c,b.cross_lanes,t)
			else:
				CrossFX.warning(c,b.cross_lanes,t,b.state_duration-b.state_timer)
		&"data_drop":
			var dark := b.melee_only
			for point in b.drop_points:
				if live:
					OverrideFX.strike_blast(c,point,b.current_pattern.radius,t,dark)
				else:
					_ring(c,point,b.current_pattern.radius,t,false,false,dark)
					OverrideFX.strike_mark(c,point,b.current_pattern.radius,t,dark)

static func _ring(c: CanvasItem,p: Vector2,r: float,t: float,live: bool, gold: bool = false, dark: bool = false) -> void:
	var ink := DARK_INK if dark else INK
	var main := GOLD if gold else (DARK_RED if dark else RED)
	var hi := GOLD if gold else (DARK_HI if dark else AMBER)
	var core := DARK_CORE if dark else WHITE
	var fill := (Color("ffd84a5c") if live else Color(1.0, 0.82, 0.24, 0.11 + 0.16 * t)) if gold else ((Color(0.28, 0.01, 0.06, 0.56) if live else Color(0.22, 0.01, 0.05, 0.18 + 0.20 * t)) if dark else (Color("f40a4069") if live else Color(0.88, 0, 0.19, 0.09 + 0.14 * t)))
	c.draw_circle(p, r, fill)
	for i in 4:
		c.draw_arc(p,r-6-i*6,0,TAU,48,Color(DARK_BLOOD if dark else main,0.28-0.055*i),7)
	c.draw_arc(p,r,0,TAU,48,ink,8)
	c.draw_arc(p,r,0,TAU,48,core if live else main,4)
	c.draw_arc(p,maxf(1.0,r*t),0,TAU,44,core if live else (Color("ffe37acc") if gold else (Color(DARK_HI, 0.82) if dark else Color("981343bd"))),4)
	for i in 4:
		var a := i*PI*0.5
		var v := Vector2.from_angle(a)
		c.draw_arc(p,r-16,a+0.08,a+0.54,12,hi if live else main,4)
		c.draw_arc(p,r-16,a-0.54,a-0.08,12,hi if live else main,4)
		var mark := p+v*(r-15.0)
		BladeFX.shard(c,mark,v,20,12,ink)
		BladeFX.shard(c,mark,v,14,7,core if live else hi)
		if live:
			BladeFX.glint(c,mark,v,22,main)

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
		Surge.key(c, b.fix_position, b.FIX_RADIUS, b.get_state_progress(), b.anim_time)
		return
	if b.current_pattern == null or b.state not in [BossController.State.TELEGRAPH,BossController.State.ACTIVE]:
		return
	var t := b.get_state_progress()
	var origin := b.get_glasses_pos()
	var live := b.state == BossController.State.ACTIVE
	match b.current_pattern.pattern_id:
		&"red_shift":
			_rush_cut(c,b.rush,t,live,b.get_body_center(),true if b.melee_only else b.press_now(),b.melee_only)
		&"combo_slash", &"shadow_step", &"afterimage_rend", &"leap_slam":
			if b.melee != null:
				_melee_upper(c, b, b.melee, live)
		&"red_compile":
			_compile_packets(c,b,t,live)
		&"error_zone":
			if b.phase == 2:
				for zone in b.error_zones:
					OverrideFX.zone_eruption(c,zone)
		&"data_drop":
			for i in b.drop_points.size():
				if live:
					OverrideFX.strike_pillar(c,b.drop_points[i],b.current_pattern.radius,t,i*17,b.melee_only)
				else:
					OverrideFX.strike_descent(c,b.drop_points[i],t,i*17,b.melee_only)
		&"glasses_beam":
			var charge := t
			if live and not b.beam_lit:
				live = false
				charge = b.beam_recharge()
			if live:
				var dir := Vector2.from_angle(b.beam_current_angle)
				BladeFX.laser(c,origin,dir,b.BEAM_LENGTH,b.beam_half_width(),t,b.melee_only)
			var power := 1.0 if live else smoothstep(0.10,0.95,charge)
			TeacherRig.eyes_burning(c, b.global_position, power)
		&"code_transmission":
			for proj in b.code_projectiles:
				var pos: Vector2 = proj.pos
				var dir: Vector2 = proj.vel.normalized()
				var bf: bool = b.melee_only and not bool(proj.reflected)
				var hue := MINT if proj.reflected else (BF_DEEP if bf else GOLD)
				var rim := BF_INK if bf else INK
				if proj.reflected:
					BladeFX.jet(c,pos,dir,118,false)
				elif b.phase == 2 or b.melee_only:
					OverrideFX.gold_wake(c,pos,dir,origin.distance_to(pos)-60.0,bf)
				for i in range(1,5):
					var at := pos-dir*i*19
					if bf:
						c.draw_rect(Rect2(at-Vector2(12,12),Vector2(24,24)), Color(BF_INK,0.88-i*0.16))
						c.draw_rect(Rect2(at-Vector2(6,6),Vector2(12,12)), Color(BF_CORE,0.85-i*0.17))
					else:
						c.draw_rect(Rect2(at-Vector2(9,9),Vector2(18,18)), Color(hue,0.85-i*0.15))
				if bf:
					diamond(c,pos,b.CODE_RADIUS + 5.0,BF_INK,BF_INK)
					diamond(c,pos,b.CODE_RADIUS - 1.0,BF_DEEP,BF_EDGE)
					diamond(c,pos,14.0,BF_DEEP,BF_CORE)
					spark(c,pos,13,BF_CORE)
				else:
					diamond(c,pos,b.CODE_RADIUS,rim,hue)
					diamond(c,pos,14,rim,rim)
					spark(c,pos,11,WHITE)

static func _rush_floor(c: CanvasItem, rush: RedShift, t: float, live: bool, press: bool, black_flame: bool = false) -> void:
	if rush.age < RedShift.RUN:
		if black_flame:
			_black_flame_fill_lane(c, rush.start if not live else rush.at(rush.age), rush.finish, rush.WIDTH, t, live, 0.86, 58.0)
		else:
			_lane(c, rush.at(rush.age), rush.finish, rush.WIDTH, press, live)
	if live and rush.age >= RedShift.RUN and rush.age < RedShift.RUN+0.22:
		var settling := 1.0-(rush.age-RedShift.RUN)/0.22
		for i in 9:
			var d := rush.direction.rotated(PI+(i-4)*0.26)
			var at := rush.finish+d*(23+50*(1.0-settling))
			BladeFX.shard(c,at,d,22*settling,3,Color(BF_INK if black_flame else Color("a75244"),settling*0.76))
	var ring := rush.sector(rush.radius)
	var hit := rush.age >= RedShift.CUT
	var tone := BF_EDGE if black_flame else (GOLD if press else RED)
	var rim := BF_INK if black_flame else INK
	c.draw_circle(rush.finish, rush.radius, Color(BF_INK if black_flame else tone, (0.50 if hit else 0.28) if black_flame else (0.34 if hit or press else 0.13)))
	if black_flame:
		c.draw_circle(rush.finish, rush.radius * 0.82, Color(BF_CORE, 0.26 if hit else 0.12))
	c.draw_polyline(ring, rim, 12 if black_flame else 7)
	c.draw_polyline(ring, (BF_CORE if hit else BF_EDGE) if black_flame else (WHITE if hit else tone), 4)
	if hit and rush.age < RedShift.CUT+0.11:
		var energy := 1.0-(rush.age-RedShift.CUT)/0.11
		var burst_col := Color(0.04, 0.04, 0.07, energy * 0.45) if black_flame else Color(1.0, 0.2, 0.32, energy * 0.30)
		c.draw_circle(rush.finish, rush.radius, burst_col)
		if black_flame:
			c.draw_arc(rush.finish,rush.radius*lerpf(0.45,1.04,1.0-energy),0,TAU,32,Color(BF_INK,energy*0.95),15)
		c.draw_arc(rush.finish,rush.radius*lerpf(0.45,1.04,1.0-energy),0,TAU,32,Color(BF_CORE if black_flame else WHITE,energy*0.95),7)
		for i in 12:
			var ray := rush.facing.rotated(i * TAU / 12.0)
			if black_flame:
				BladeFX.shard(c,rush.finish+ray*rush.radius*0.64,ray,rush.radius*0.38,9.0*energy,Color(BF_INK,energy*0.92))
			BladeFX.shard(c,rush.finish+ray*rush.radius*0.64,ray,rush.radius*0.35,4.5*energy,Color(BF_CORE if black_flame else WHITE,energy*0.95))

static func _black_flame_fill_lane(c: CanvasItem, from: Vector2, to: Vector2, hw: float, t: float, live: bool, lock_t: float, wing_w: float) -> void:
	var way := from.direction_to(to)
	var side := way.orthogonal()
	if not live:
		var locked := t >= lock_t
		var fill_end := from.lerp(to, t)
		c.draw_line(from, to, Color(BF_INK, 0.46), hw * 2.08)
		c.draw_line(from, fill_end, Color(BF_DEEP, lerpf(0.55, 0.82, t)), hw * 2.0)
		c.draw_line(from, fill_end, Color(BF_CORE, lerpf(0.24, 0.62, t)), lerpf(16.0, hw * 1.48, t))
		for s in [-1, 1]:
			var out := side * float(s) * hw
			c.draw_line(from + out, to + out, BF_INK, 14)
			c.draw_line(from + out, to + out, BF_CORE if locked else BF_EDGE, 4.5)
		c.draw_line(to - side * hw, to + side * hw, BF_INK, 14)
		c.draw_line(to - side * hw, to + side * hw, BF_CORE if locked else BF_EDGE, 4.5)
		c.draw_line(fill_end - side * hw, fill_end + side * hw, BF_INK, 14)
		c.draw_line(fill_end - side * hw, fill_end + side * hw, BF_CORE, 5)
		for i in 5:
			var frac := (float(i) + 0.5) / 5.0
			if frac > t:
				continue
			var p := from.lerp(to, frac)
			for k in [-1, 1]:
				var a: Vector2 = p - way * 30.0 + side * (wing_w * k)
				c.draw_line(a, p, BF_INK, 13)
				c.draw_line(a, p, BF_CORE if locked else BF_EDGE, 4)
		if locked:
			c.draw_line(from, to, Color(1.0, 1.0, 1.0, 0.55), hw * 1.35)
			BladeFX.glint(c, from, way, 32.0, BF_CORE, 0.95)
			BladeFX.glint(c, to, way, 30.0, BF_CORE, 0.95)
	else:
		c.draw_line(from, to, Color(BF_INK, 0.68), hw * 2.12)
		c.draw_line(from, to, Color(BF_CORE, 0.58), hw * 1.32)
		c.draw_line(to - side * hw, to + side * hw, BF_INK, 14)
		c.draw_line(to - side * hw, to + side * hw, BF_CORE, 5)
		for s in [-1, 1]:
			var out := side * float(s) * hw
			c.draw_line(from + out, to + out, BF_INK, 14)
			c.draw_line(from + out, to + out, BF_CORE, 4.5)

static func _rush_cut(c: CanvasItem, rush: RedShift, t: float, live: bool, body: Vector2, press: bool, black_flame: bool = false) -> void:
	if not live:
		var center := body + Vector2(0,-52)
		for i in 6:
			var pos := center + Vector2.from_angle(t*1.4 + i*TAU/6) * (127-89*t)
			if black_flame:
				c.draw_rect(Rect2(pos-Vector2(9,9),Vector2(18,18)),BF_INK)
				c.draw_rect(Rect2(pos-Vector2(5,5),Vector2(10,10)),BF_CORE)
			else:
				c.draw_rect(Rect2(pos-Vector2(6,6),Vector2(12,12)),RED)
		BladeFX.glint(c,center+Vector2(18,0),Vector2.RIGHT,12+12*t,BF_CORE if black_flame else RED)
	BladeFX.teacher_arm(c,body,rush,live,t,press,black_flame)

static func _melee_floor(c: CanvasItem, m: Phase2Melee, t: float, live: bool, press: bool, wild_style: bool = false) -> void:
	match m.kind:
		&"combo_slash":
			if wild_style:
				_combo_floor_classic(c, m, t, live)
			else:
				_combo_floor(c, m, live, press)
		&"shadow_step":
			var s_ink := DARK_INK if wild_style else INK
			var s_red := DARK_RED if wild_style else RED
			var s_hi := DARK_HI if wild_style else RED
			var s_core := DARK_CORE if wild_style else WHITE
			if not live:
				var center := m.start + Vector2(0.0, -78.0)
				for i in 12:
					var ang := i * TAU / 12.0 + t * 9.5
					var orbit := lerpf(155.0, 46.0, t) + sin(t * 28.0 + i) * 14.0
					var p := center + Vector2(cos(ang) * orbit, sin(ang) * orbit * 0.55)
					BladeFX.shard(c, p, Vector2.from_angle(ang + PI * 0.5), 22.0 + 10.0 * t, 5.5, Color(s_red if i % 2 == 0 else s_ink, 0.90))
				for b_i in 5:
					var gy := -155.0 + float(b_i) * 34.0 + sin(t * 42.0 + b_i * 3.0) * 8.0
					var gx := sin(t * 53.0 + b_i * 7.0) * 34.0
					c.draw_rect(Rect2(m.start + Vector2(gx - 58.0, gy), Vector2(116.0, 6.0)), Color(s_hi if b_i % 2 == 0 else s_core, 0.45 + 0.4 * t))
				c.draw_arc(m.start, lerpf(130.0, 32.0, t), 0, TAU, 32, Color(s_red, 0.78), 5)
			elif m.stage == 0:
				_ambush_floor(c, m, wild_style)
			else:
				var q := m.beat_clock()
				var hit := q >= 0.0 and q <= Phase2Melee.SHADOW_HIT
				var out: float = Phase2Melee.SHADOW_OUT[m.cut]
				if q < -out + 0.12:
					var way := m.start.direction_to(m.finish)
					var side := way.orthogonal()
					var far := minf(m.start.distance_to(m.finish), 420.0)
					for i in 7:
						var lag := far * (0.45 + 0.09 * float((i * 5) % 7))
						BladeFX.shard(c, m.finish - way * lag * 0.5 + side * (i - 3) * 15.0, way, lag * 0.5, 7.0 if i % 2 else 11.0, Color(s_red, 0.85))
				if q > Phase2Melee.SHADOW_HIT:
					return
				var arc := Phase2Melee.arc_polygon(m.finish, m.facing, m.radius, Phase2Melee.SHADOW_HALF_ARC)
				c.draw_colored_polygon(arc, (Color(0.36, 0.02, 0.08, 0.62) if hit else Color(0.22, 0.01, 0.05, 0.36)) if wild_style else (Color("ee174a74") if hit else Color("f5265238")))
				c.draw_polyline(arc, s_ink, 8)
				c.draw_polyline(arc, s_core if hit else s_red, 4)
				if not hit:
					c.draw_polyline(Phase2Melee.arc_polygon(m.finish, m.facing, m.radius * clampf(1.0 + q / out, 0.0, 1.0), Phase2Melee.SHADOW_HALF_ARC), s_hi, 6)
				else:
					for i in 15:
						var ray := m.facing.rotated(lerpf(-Phase2Melee.SHADOW_HALF_ARC, Phase2Melee.SHADOW_HALF_ARC, float(i) / 14.0))
						BladeFX.shard(c, m.finish + ray * m.radius * 0.65, ray, m.radius * 0.35, 6.0, Color(s_core, 0.9))
		&"afterimage_rend":
			var side := m.facing.orthogonal()
			if not live:
				if wild_style:
					_black_flame_fill_lane(c, m.start, m.finish, Phase2Melee.REND_DIRECT_HALF_W, t, false, 0.94, 28.0)
				else:
					_lane(c, m.start, m.finish, Phase2Melee.REND_DIRECT_HALF_W, press, false)
			elif m.stage == 1:
				if wild_style:
					_black_flame_fill_lane(c, m.start, m.origin, Phase2Melee.REND_DIRECT_HALF_W, 1.0, true, 0.94, 28.0)
				else:
					_lane(c, m.start, m.finish, Phase2Melee.REND_DIRECT_HALF_W, press, true)
				BladeFX.jet(c, m.origin, m.facing, 230.0, true, not wild_style, false, wild_style)
			elif m.stage == 2:
				var charge := clampf((m.age - Phase2Melee.REND_DASH_TIME) / (Phase2Melee.REND_DETONATE_TIME - Phase2Melee.REND_DASH_TIME), 0.0, 1.0)
				var hw := Phase2Melee.REND_BLAST_HALF_W
				var c_ink := DARK_INK if wild_style else INK
				c.draw_line(m.start, m.finish, Color(0.24, 0.01, 0.06, 0.42) if wild_style else Color("f526523a"), hw * 2.0)
				c.draw_line(m.start, m.finish, Color(0.76, 0.06, 0.18, 0.85) if wild_style else Color("ff5c77cc"), lerpf(20.0, hw * 1.92, charge))
				for s in [-1, 1]:
					c.draw_line(m.start + side * hw * s, m.finish + side * hw * s, c_ink, 10)
					c.draw_line(m.start + side * hw * s, m.finish + side * hw * s, (DARK_CORE if charge >= 0.72 else DARK_HI) if wild_style else (WHITE if charge >= 0.72 else AMBER), 4)
				for i in 8:
					var p := m.start.lerp(m.finish, float(i + 1) / 9.0)
					BladeFX.glint(c, p, side, 18.0 + 22.0 * charge, DARK_RED if wild_style else RED, 0.9)
			else:
				var blast_t := clampf((m.age - Phase2Melee.REND_DETONATE_TIME) / (Phase2Melee.REND_DETONATE_END - Phase2Melee.REND_DETONATE_TIME), 0.0, 1.0)
				var power := 1.0 - blast_t
				var hw := Phase2Melee.REND_BLAST_HALF_W
				if wild_style:
					c.draw_line(m.start, m.finish, Color(0.16, 0.01, 0.05, 0.78 * power), hw * 2.15)
					c.draw_line(m.start, m.finish, Color(0.72, 0.05, 0.16, 0.82 * power), hw * 1.45)
					for i in 6:
						var p := m.start.lerp(m.finish, float(i) / 5.0)
						var r := hw * (0.55 + 0.75 * blast_t)
						c.draw_circle(p, r, Color(0.18, 0.01, 0.05, 0.75 * power))
						c.draw_circle(p, r * 0.74, Color(0.76, 0.06, 0.18, 0.86 * power))
						c.draw_circle(p, r * 0.36, Color(1.0, 0.24, 0.38, 0.92 * power))
						c.draw_circle(p, r * 0.18, Color(1.0, 0.86, 0.90, power))
						c.draw_arc(p, r * 1.04, 0, TAU, 24, Color(1.0, 0.22, 0.38, power), 5.0 * power)
				else:
					c.draw_line(m.start, m.finish, Color(1.0, 0.12, 0.28, 0.85 * power), hw * 2.15)
					c.draw_line(m.start, m.finish, Color(1.0, 0.95, 0.82, 0.96 * power), hw * 0.65)
					for i in 10:
						var p := m.start.lerp(m.finish, float(i) / 9.0)
						c.draw_circle(p, hw * (0.55 + 0.65 * blast_t), Color(1.0, 0.25, 0.35, 0.36 * power))
						var cross_dir := side.rotated(0.4 if i % 2 == 0 else -0.4)
						BladeFX.shard(c, p, cross_dir, hw * 1.35, 13.0 * power, Color(WHITE, power))
		&"leap_slam":
			var l_ink := DARK_INK if wild_style else INK
			var l_red := DARK_RED if wild_style else RED
			var l_hi := DARK_HI if wild_style else RED
			var l_core := DARK_CORE if wild_style else WHITE
			var fixed_dirs := m.get_cross_dirs()
			var landing_prog := t if not live else 1.0
			var slammed := live and m.age >= Phase2Melee.LEAP_LAND_TIME
			var slam_hot := slammed and m.age <= Phase2Melee.LEAP_LAND_TIME + 0.16
			c.draw_circle(m.finish, m.radius, (Color(0.32, 0.02, 0.07, 0.72) if slam_hot else Color(0.20, 0.01, 0.05, 0.34)) if wild_style else (Color("ee174a85") if slam_hot else Color("f526522e")))
			c.draw_arc(m.finish, m.radius, 0, TAU, 48, l_ink, 8)
			c.draw_arc(m.finish, m.radius, 0, TAU, 48, l_core if slam_hot else l_red, 4)
			if not slammed:
				c.draw_arc(m.finish, m.radius * landing_prog, 0, TAU, 44, l_hi, 9 if t >= m.lock else 6)
				for dir in fixed_dirs:
					var end_pt := m.finish + dir * Phase2Melee.LEAP_WAVE_LEN
					var lside := dir.orthogonal() * Phase2Melee.LEAP_WAVE_HALF_W
					c.draw_line(m.finish, end_pt, Color(0.22, 0.01, 0.05, 0.28) if wild_style else Color("f5265226"), Phase2Melee.LEAP_WAVE_HALF_W * 1.85)
					for s in [-1, 1]:
						c.draw_line(m.finish + lside * s, end_pt + lside * s, l_ink, 6)
						c.draw_line(m.finish + lside * s, end_pt + lside * s, l_core if t >= m.lock else l_red, 3)
					c.draw_line(m.finish, m.finish + dir * (m.radius * 1.25), l_core if t >= m.lock else l_hi, 5)
			else:
				for ci in 10:
					var ca := ci * TAU / 10.0 + 0.15
					var cp := m.finish + Vector2.from_angle(ca) * (m.radius * 0.98)
					c.draw_line(m.finish + Vector2.from_angle(ca) * 30.0, cp, l_ink, 6)
					c.draw_line(m.finish + Vector2.from_angle(ca) * 30.0, cp, Color(l_hi, 0.8), 2.5)
				for dir in fixed_dirs:
					var end_pt := m.finish + dir * Phase2Melee.LEAP_WAVE_LEN
					c.draw_line(m.finish, end_pt, Color(0.22, 0.01, 0.05, 0.24) if wild_style else Color("f526521e"), Phase2Melee.LEAP_WAVE_HALF_W * 1.7)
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
						var lside := dir.orthogonal()
						c.draw_line(m.finish, end_pt, Color(0.22, 0.01, 0.05, 0.62 * w_power) if wild_style else Color(0.75, 0.04, 0.22, 0.44 * w_power), w_hw * 2.05)
						c.draw_line(m.finish, end_pt, Color(0.68, 0.05, 0.16, 0.50 * w_power) if wild_style else Color(1.0, 0.16, 0.36, 0.34 * w_power), w_hw * 1.1)
						_crimson_bolt(c, m.finish, end_pt, 15.0 if overcharged else 12.0, w_power, flicker + d_idx * 31, overcharged, wild_style)
						_crimson_bolt(c, m.finish + lside * (w_hw * 0.42), end_pt + lside * (w_hw * 0.36), 7.0, w_power * 0.9, flicker + d_idx * 47 + 9, overcharged, wild_style)
						_crimson_bolt(c, m.finish - lside * (w_hw * 0.42), end_pt - lside * (w_hw * 0.36), 7.0, w_power * 0.9, flicker + d_idx * 61 + 19, overcharged, wild_style)

static func _melee_upper(c: CanvasItem, b: BossController, m: Phase2Melee, live: bool) -> void:
	_ambush_mark(c, m)
	if m.kind == &"combo_slash" or (m.kind == &"shadow_step" and m.stage > 0):
		_melee_blade(c, b, m)
	if not live or m.kind != &"leap_slam":
		return
	if m.age >= Phase2Melee.LEAP_LAND_TIME and m.age <= Phase2Melee.LEAP_LAND_TIME + 0.42:
		var u := clampf((m.age - Phase2Melee.LEAP_LAND_TIME) / 0.42, 0.0, 1.0)
		var power := 1.0 - u
		c.draw_arc(m.finish, lerpf(48.0, m.radius * 1.35, u), 0, TAU, 48, Color(WHITE, power), 15.0 * power)
		c.draw_arc(m.finish, lerpf(24.0, m.radius * 1.10, u), 0, TAU, 48, Color(DARK_RED if b.melee_only else RED, power), 10.0 * power)
		for d_i in 14:
			var ang := d_i * TAU / 14.0 + 0.25
			var spread := lerpf(28.0, 265.0 + float((d_i * 37) % 90), u)
			var arc_y := -sin(PI * minf(1.0, u * 1.15)) * (160.0 + float((d_i * 53) % 130))
			var dp := m.finish + Vector2(cos(ang) * spread, sin(ang) * spread * 0.55 + arc_y)
			var shard_dir := Vector2(cos(ang) * 0.45, -1.0 + u * 1.4).normalized()
			BladeFX.shard(c, dp, shard_dir, 26.0 * power, 9.0 * power, Color(DARK_INK if b.melee_only else INK, power))
			BladeFX.shard(c, dp, shard_dir, 20.0 * power, 5.5 * power, Color((DARK_HI if d_i % 3 == 0 else DARK_RED) if b.melee_only else (AMBER if d_i % 3 == 0 else RED), power))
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
					_crimson_bolt(c, base_pt, top_pt, 12.0 * pillar_scale, w_power, flicker + d_idx * 19 + s_idx * 37, overcharged, b.melee_only)
					c.draw_circle(base_pt, 24.0 * w_power * pillar_scale, Color(0.55, 0.03, 0.12, 0.58 * w_power) if b.melee_only else Color(1.0, 0.15, 0.35, 0.45 * w_power))
					BladeFX.glint(c, base_pt, dir, 26.0 * w_power * pillar_scale, (DARK_HI if overcharged else DARK_RED) if b.melee_only else (GOLD if overcharged else RED), w_power)

static func _crimson_bolt(c: CanvasItem, a: Vector2, b: Vector2, width: float, power: float, seed_val: int, overcharged: bool = false, dark: bool = false) -> void:
	if power <= 0.02 or a.distance_squared_to(b) < 4.0:
		return
	var segs := 7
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
	var outer_c := Color(0.14, 0.01, 0.04, 0.85 * power) if dark else Color(0.45, 0.03, 0.16, 0.65 * power)
	var mid_c := Color(0.76, 0.06, 0.18, 0.96 * power) if dark else Color(1.0, 0.20, 0.38, 0.95 * power)
	var core_c := Color(1.0, 0.78, 0.84, power) if dark else Color(1.0, 0.92, 0.80 if overcharged else 0.92, power)
	var fork_c := Color(0.68, 0.05, 0.16, 0.88 * power) if dark else Color(1.0, 0.15, 0.34, 0.82 * power)
	c.draw_polyline(pts, outer_c, width * 2.4)
	c.draw_polyline(pts, mid_c, width)
	c.draw_polyline(pts, core_c, maxf(2.5, width * 0.36))
	for f_idx in [4]:
		if f_idx < pts.size() - 1:
			var origin_pt := pts[f_idx]
			var side_sign := 1.0 if ((seed_val + f_idx) % 2 == 0) else -1.0
			var fork_dir := dir.rotated(side_sign * 0.65)
			var fork_len := clampf(total_len * 0.16, 28.0, 88.0)
			var mid_pt := origin_pt + fork_dir * (fork_len * 0.55) + perp * (side_sign * 10.0)
			var tip_pt := origin_pt + fork_dir * fork_len
			c.draw_polyline(PackedVector2Array([origin_pt, mid_pt, tip_pt]), fork_c, maxf(2.5, width * 0.48))

## Beside the teacher the gauge fills: an orange circle round the teacher shows how near, and
## light runs from the teacher to the student while it does.
static func adrenaline_floor(c: CanvasItem, p: PlayerController, b: BossController) -> void:
	if b.is_vanished() or b.state in [BossController.State.TRANSITION, BossController.State.DEFEATED] or p.is_adrenaline_active():
		return
	var power := 0.85 if p.adrenaline_filling else 0.30
	var turn := p.anim_time * 0.35
	for i in 24:
		var a := turn + i * TAU / 24.0
		c.draw_arc(b.position, p.CLOSE_ZONE, a, a + TAU / 40.0, 4, Color(ORANGE, power * 0.8), 5)
	if not p.adrenaline_filling:
		return
	var from := b.get_body_center()
	var to := p.get_body_center()
	var bow := from.direction_to(to).orthogonal()
	for i in 7:
		var u := fposmod(p.anim_time * 1.3 + i / 7.0, 1.0)
		var side := (1.0 if i % 2 == 0 else -1.0) * (26.0 + 9.0 * (i % 3))
		var at := from.lerp(to, u) + bow * side * sin(PI * u)
		var size := 5.0 + 5.0 * u
		c.draw_rect(Rect2((at - Vector2(size, size) * 0.5).snapped(Vector2(3, 3)), Vector2(size, size)), Color(ORANGE.lerp(WHITE, u * 0.6), minf(1.0, u * 4.0)))

## The blade in the teacher's hand from the first moment of the warning, and the red it leaves
## behind when it goes round.
static func _melee_blade(c: CanvasItem, b: BossController, m: Phase2Melee) -> void:
	var q := m.beat_clock()
	var thrust := m.kind == &"combo_slash" and m.beat_index() == 2
	var early := Phase2Melee.SHADOW_SWING if m.kind == &"shadow_step" else Phase2Melee.COMBO_SWING
	var half := Phase2Melee.SHADOW_HALF_ARC if m.kind == &"shadow_step" else Phase2Melee.COMBO_SLASH_HALF_ARC
	var u := (q + early) / 0.36
	if not thrust and u > 0.02 and u < 1.0:
		var turn := -1.0 if m.kind == &"combo_slash" and m.beat_index() == 1 else 1.0
		var from := m.facing.angle() - half * turn
		var to := m.trail_angle()
		if absf(to - from) > 0.05:
			var fan := PackedVector2Array()
			for i in 25:
				fan.append(m.origin + Vector2.from_angle(lerpf(from, to, i / 24.0)) * m.radius * 0.94)
			for i in 25:
				fan.append(m.origin + Vector2.from_angle(lerpf(to, from, i / 24.0)) * 62.0)
			var bf_combo := b.melee_only and m.kind == &"combo_slash"
			c.draw_colored_polygon(fan, Color(0.03, 0.03, 0.05, 0.62 * (1.0 - smoothstep(0.45, 1.0, u))) if bf_combo else (Color(0.32, 0.01, 0.07, 0.52 * (1.0 - smoothstep(0.45, 1.0, u))) if b.melee_only else Color(0.72, 0.03, 0.22, 0.42 * (1.0 - smoothstep(0.45, 1.0, u)))))
			BladeFX.sweep(c, m.origin, from, to, m.radius, u, not bf_combo, false, false, b.melee_only and not bf_combo, bf_combo)
	var grip := b.rig.grip(m.hand_right())
	if m.kind == &"combo_slash" and m.beat_index() > 0:
		grip = b.rig.grip(m.hand_right(m.beat_index() - 1)).lerp(grip, smoothstep(-0.52, -0.40, q))
	grip += b.position
	var tip := m.blade_tip(grip)
	# It grows out of the hand as the warning starts.
	if m.kind == &"combo_slash" and m.clock < 0.0:
		tip = grip.lerp(tip, clampf(0.45 + b.get_state_progress() * 3.0, 0.0, 1.0))
	if b.melee_only and m.kind == &"combo_slash":
		BladeFX.black_flame_blade(c, grip, tip, true)
	elif b.press_now():
		BladeFX.gold_blade(c, grip, tip, true)
	else:
		BladeFX.red_blade(c, grip, tip, absf(q) < 0.2, b.melee_only)

## Wild mode: combo_slash burns with Elden Ring Black Flame (black outer flame + stark white core)!
static func _combo_floor_classic(c: CanvasItem, m: Phase2Melee, t: float, live: bool) -> void:
	var M := Phase2Melee
	var bf_guide := Color(BF_INK, 0.42)
	var bf_hot := Color(BF_INK, 0.62)
	if not live:
		var locked := t >= 0.84
		var arc := M.arc_polygon(m.finish, m.facing, m.radius, M.COMBO_SLASH_HALF_ARC)
		var fill_arc := M.arc_polygon(m.finish, m.facing, m.radius * lerpf(0.18, 1.0, t), M.COMBO_SLASH_HALF_ARC)
		c.draw_colored_polygon(arc, bf_guide)
		c.draw_colored_polygon(fill_arc, Color(BF_CORE, lerpf(0.22, 0.56, t)))
		c.draw_polyline(arc, BF_INK, 12)
		c.draw_polyline(arc, BF_CORE if locked else BF_EDGE, 4)
		c.draw_polyline(fill_arc, BF_CORE, 5)
		if locked:
			BladeFX.glint(c, m.finish + m.facing * m.radius * 0.5, m.facing, 28.0, BF_CORE, 0.95)
	elif m.stage == 1 or m.stage == 3:
		var arc := M.arc_polygon(m.finish, m.facing, m.radius, M.COMBO_SLASH_HALF_ARC)
		var inner_arc := M.arc_polygon(m.finish, m.facing, m.radius * 0.84, M.COMBO_SLASH_HALF_ARC)
		c.draw_colored_polygon(arc, bf_hot)
		c.draw_colored_polygon(inner_arc, Color(BF_CORE, 0.52))
		c.draw_polyline(arc, BF_INK, 12)
		c.draw_polyline(arc, BF_CORE, 4.5)
	elif m.stage == 2:
		var p2 := clampf((m.age - M.COMBO_BEAT_1_END) / maxf(0.01, M.COMBO_BEAT_2_START - M.COMBO_BEAT_1_END), 0.0, 1.0)
		var locked2 := p2 >= 0.76
		var arc := M.arc_polygon(m.finish, m.facing, m.radius, M.COMBO_SLASH_HALF_ARC)
		var fill_arc := M.arc_polygon(m.finish, m.facing, m.radius * lerpf(0.18, 1.0, p2), M.COMBO_SLASH_HALF_ARC)
		c.draw_colored_polygon(arc, bf_guide)
		c.draw_colored_polygon(fill_arc, Color(BF_CORE, lerpf(0.22, 0.56, p2)))
		c.draw_polyline(arc, BF_INK, 12)
		c.draw_polyline(arc, BF_CORE if locked2 else BF_EDGE, 4)
		c.draw_polyline(fill_arc, BF_CORE, 5)
		if locked2:
			BladeFX.glint(c, m.finish + m.facing * m.radius * 0.5, m.facing, 26.0, BF_CORE, 0.95)
	elif m.stage == 4:
		var p3 := clampf((m.age - M.COMBO_BEAT_2_END) / maxf(0.01, M.COMBO_BEAT_3_START - M.COMBO_BEAT_2_END), 0.0, 1.0)
		_black_flame_fill_lane(c, m.start, m.finish + m.facing * M.COMBO_THRUST_LEN, M.COMBO_THRUST_HALF_W, p3, false, 0.78, 28.0)
	elif m.age <= M.COMBO_BEAT_3_END:
		_black_flame_fill_lane(c, m.start, m.finish + m.facing * M.COMBO_THRUST_LEN, M.COMBO_THRUST_HALF_W, 1.0, true, 0.78, 28.0)

## Three cuts: red is where the blade will go, and it turns gold only while a press turns it back.
static func _combo_floor(c: CanvasItem, m: Phase2Melee, live: bool, press: bool) -> void:
	var M := Phase2Melee
	var hot := live and m.stage in [1, 3, 5]
	var tone := GOLD if press else RED
	if m.stage < 4:
		if live and m.stage == 3 and m.age > M.COMBO_BEAT_2_END:
			return
		var arc := M.arc_polygon(m.finish, m.facing, m.radius, M.COMBO_SLASH_HALF_ARC)
		c.draw_colored_polygon(arc, Color(tone, 0.30 if press or hot else 0.16))
		c.draw_polyline(arc, Color("59320a") if press else INK, 11 if press else 8)
		c.draw_polyline(arc, tone, 7 if press else 4)
	elif m.stage == 4 or m.age <= M.COMBO_BEAT_3_END:
		_lane(c, m.start, m.finish + m.facing * M.COMBO_THRUST_LEN, M.COMBO_THRUST_HALF_W, press, hot)

## A straight path of a blade or a charge: red, gold only while a press turns it back.
static func _lane(c: CanvasItem, from: Vector2, to: Vector2, hw: float, press: bool, hot: bool) -> void:
	var tone := GOLD if press else RED
	var ink := Color("59320a") if press else INK
	var way := from.direction_to(to)
	var side := way.orthogonal() * hw
	c.draw_line(from, to, Color(tone, 0.30 if press or hot else 0.16), hw * 2.0)
	for wide: bool in [true, false]:
		var hue := ink if wide else tone
		var w := (11.0 if press else 8.0) if wide else (7.0 if press else 4.0)
		c.draw_polyline(PackedVector2Array([from - side, to - side, to + side, from + side]), hue, w)
		for i in 4:
			var p := from.lerp(to, (i + 0.7) / 4.4)
			c.draw_polyline(PackedVector2Array([p - way * 30.0 - side * 0.45, p, p - way * 30.0 + side * 0.45]), hue, w)

## The hidden teacher: a red shadow sliding after the student, then "!" where it will rise.
static func _ambush_floor(c: CanvasItem, m: Phase2Melee, dark: bool = false) -> void:
	var at := m.shadow_spot
	var sure := m.marked()
	var sway := 1.0 + 0.08 * sin(m.age * 16.0)
	var s_ink := DARK_INK if dark else INK
	var s_red := DARK_RED if dark else RED
	for i in 3:
		var back := at.lerp(m.start, 0.05 * i)
		c.draw_set_transform(back, 0.0, Vector2(1.0, 0.45))
		c.draw_circle(Vector2.ZERO, (86.0 - 14.0 * i) * sway, Color(0.18 if dark else 0.30, 0.0, 0.04 if dark else 0.07, 0.70 - 0.17 * i))
		if i == 0:
			c.draw_arc(Vector2.ZERO, 90.0 * sway, 0, TAU, 36, s_red, 7)
	c.draw_set_transform(Vector2.ZERO)
	if not sure:
		return
	var arc := Phase2Melee.arc_polygon(m.finish, m.facing, m.radius, Phase2Melee.SHADOW_HALF_ARC)
	c.draw_colored_polygon(arc, Color(0.22, 0.01, 0.05, 0.30) if dark else Color("f5265222"))
	c.draw_polyline(arc, s_ink, 8)
	c.draw_polyline(arc, s_red, 4)

## Drawn over everything else in the room.
static func _ambush_mark(c: CanvasItem, m: Phase2Melee) -> void:
	if not m.marked() and not (m.stage == 1 and m.kind == &"shadow_step"):
		return
	var age := m.beat_clock() + m.lead
	var pop := 1.0 + 0.9 * (1.0 - smoothstep(0.0, 0.12, age))
	var foot := m.finish + Vector2(0, -120.0 if m.stage == 0 else -205.0)
	if m.facing.y < -0.4:
		# The student stands right behind this spot and would cover it.
		foot = m.finish + Vector2(125.0, -70.0)
	var tall := 92.0 * pop
	for pass_ink: bool in [true, false]:
		var grow := 9.0 if pass_ink else 0.0
		var tone := INK if pass_ink else (WHITE if fmod(age, 0.2) < 0.08 else RED)
		var w := 15.0 * pop
		c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-w - grow, -tall - grow), foot + Vector2(w + grow, -tall - grow), foot + Vector2(w * 0.55 + grow, -tall * 0.28 + grow), foot + Vector2(-w * 0.55 - grow, -tall * 0.28 + grow)]), tone)
		c.draw_rect(Rect2(foot + Vector2(-w * 0.75 - grow, -tall * 0.16 - grow * 0.4), Vector2(w * 1.5 + grow * 2.0, w * 1.5 + grow * 1.4)), tone)

static func _compile_lanes(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	var bf := b.melee_only
	monitor_warning(c,t,live)
	var dir := b.compile_dir
	var length := b.compile_speed() * b.current_pattern.active_duration
	var r := b.current_pattern.radius
	var cleared := b.compile_clear_distance()
	var gold_ink := Color("4a2808")
	var lane_fill := (Color(BF_INK, 0.40 if live else 0.46)) if bf else (Color("ffd84a", 0.24 if live else 0.28))
	var lane_ink := BF_INK if bf else gold_ink
	var edge_col := (BF_CORE if not live and t >= 0.81 else BF_EDGE) if bf else (WHITE if not live and t >= 0.81 else GOLD)
	for source in b.compile_starts:
		var start := source + dir * cleared
		var finish := source + dir * length
		c.draw_line(start, finish, lane_fill, r*2)
		if bf:
			c.draw_line(start, finish, Color(BF_CORE, 0.14 if live else 0.18), r * 1.15)
		for side: int in [-1,1]:
			var delta := dir.orthogonal() * side * r
			c.draw_line(start+delta,finish+delta,lane_ink,11 if bf else 8)
			c.draw_line(start+delta,finish+delta,edge_col,3.5 if bf else 4)
		if not live:
			for i in 8:
				var p := start + dir * (94.0 + 152.0 * (i + fposmod(2.5*t,1.0)))
				for side: int in [-1,1]:
					var end := p - dir * 20 + dir.orthogonal() * side * 20
					c.draw_line(p,end,lane_ink,13 if bf else 11)
					c.draw_line(p,end,BF_CORE if bf else GOLD,4.5 if bf else 5)
			diamond(c,start,22,lane_ink,BF_CORE if bf else GOLD)

static func _compile_packets(c: CanvasItem, b: BossController, t: float, live: bool) -> void:
	var bf := b.melee_only
	var gold_ink := Color("4a2808")
	if not live:
		var origin := b.get_body_center() + Vector2(-170,-190)
		var header := Rect2(origin,Vector2(340,55))
		c.draw_rect(header.grow(6 if bf else 5),BF_INK if bf else gold_ink)
		c.draw_rect(header,BF_DEEP if bf else Color("241808"))
		c.draw_rect(Rect2(origin,Vector2(340,5)),BF_CORE if bf else GOLD)
		var command := "> run(ERR_404)".left(int(t * 19) + 1)
		c.draw_string(FONT, origin+Vector2(18,39),command+"_",HORIZONTAL_ALIGNMENT_LEFT,-1,30,BF_CORE if bf else GOLD)
		return
	var main := BF_CORE if bf else GOLD
	var inner := BF_DEEP if bf else Color("b3710c")
	var pkt_ink := BF_INK if bf else gold_ink
	for packet in b.red_packets:
		var p: Vector2 = packet.pos
		if b.phase == 2:
			OverrideFX.gold_wake(c,p,b.compile_dir,(p-b.compile_starts[0]).dot(b.compile_dir) if not b.compile_starts.is_empty() else 0.0,bf)
		for i in range(1,6):
			var tail := p - b.compile_dir * (21 + 13*i)
			var delta := b.compile_dir.orthogonal() * (12 * sin(i*5+t*12))
			if bf:
				c.draw_rect(Rect2(tail+delta-Vector2(11,11),Vector2(22,22)), Color(BF_INK,0.92-i*0.15))
				c.draw_rect(Rect2(tail+delta-Vector2(5,5),Vector2(10,10)), Color(BF_CORE,0.88-i*0.15))
			else:
				c.draw_rect(Rect2(tail+delta-Vector2(7,7),Vector2(14,14)), Color(GOLD,1.0-i*0.16))
		var block := Rect2(p - Vector2(39,26),Vector2(78,52))
		c.draw_rect(block.grow(8 if bf else 5),pkt_ink)
		c.draw_rect(block,main)
		c.draw_rect(block.grow(-5),inner)
		c.draw_string(FONT,p+Vector2(-30,11),PACKET_TEXT[packet.label],HORIZONTAL_ALIGNMENT_LEFT,-1,30,BF_CORE if bf else WHITE)
		diamond(c,p+b.compile_dir*39,14 if bf else 12,pkt_ink,BF_CORE if bf else WHITE)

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

static func monitor_warning(c: CanvasItem,t: float,live: bool) -> void:
	for i in 8:
		var light := smoothstep(i*0.095,i*0.095+0.22,t) if not live else 1.0-0.54*t
		var x := 51.0 if i%2==0 else 1865.0
		var p := Vector2(x,278+int(i/2)*171)
		c.draw_circle(p,72,Color(RED,0.10*light),20)
		c.draw_rect(Rect2(p-Vector2(25,12),Vector2(50,24)),Color(RED,0.54*light))

class_name BladeFX
extends RefCounted
## All artwork is in the same world space as the melee sector. No global slow motion.
const EDGE := preload("res://assets/sprites/prism_edge.png")
const DARK := Color("151534")
const ICE := Color("eaffff")
const CYAN := Color("53ffef")
const SUN := Color("ffdf71")
const FIRE := Color("ff163c")

static func shard(c: CanvasItem,p: Vector2,axis: Vector2,length: float,width: float,tone: Color) -> void:
	if length < 1.0 or width < 0.4: return # under a pixel: invisible, and too thin to triangulate
	var v := axis*length
	var d := axis.orthogonal()*width
	c.draw_colored_polygon(PackedVector2Array([p-v,p+d,p+v,p-d]),tone)

static func glint(c: CanvasItem,p: Vector2,v: Vector2,r: float,tint: Color,alpha: float = 1.0) -> void:
	var w := v.orthogonal()
	for i in 4:
		c.draw_circle(p,r*(1.05-i*0.22),Color(tint,alpha*0.085),16)
	shard(c,p,v,r*1.45,r*0.19,Color(tint,alpha))
	shard(c,p,w,r*0.98,r*0.17,Color(tint,alpha))
	shard(c,p,v,r*1.18,r*0.105,Color(ICE,alpha))
	shard(c,p,w,r*0.81,r*0.10,Color(ICE,alpha))
	c.draw_circle(p,r*0.16,Color(Color.WHITE,alpha),8)

# A tapered ribbon is sampled from the actual swing angle rather than a circle decal.
static func ribbon(c: CanvasItem,p: Vector2,a: float,b: float,r: float,width: float,col: Color,flame: float = 0.0,steps: int = 24) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var denom := float(maxi(steps - 1, 1))
	for i in steps:
		var u := float(i) / denom
		var v := Vector2.from_angle(lerpf(a,b,u))
		var scale := pow(maxf(0.0,sin(PI*u)),0.62) * (0.35+u)
		var rip := flame*(0.45*sin(27*u)+0.55*sin(11*u))*scale
		var radius := r - (1-u)*(1-u)*width*0.74
		outer.append(p+v*radius)
		inner.append(p+v*(radius-maxf(0.6,width*scale+rip)))
	inner.reverse()
	outer.append_array(inner)
	c.draw_colored_polygon(outer,col)

static func sweep(c: CanvasItem,p: Vector2,a: float,b: float,r: float,t: float,ruby: bool = false,gold: bool = false,orange: bool = false,crimson: bool = false,black_flame: bool = false) -> void:
	if not ruby and not gold and not orange and not black_flame:
		student_edge(c,p,a,b,r,t,crimson)
		return
	var ink := Color("040407") if black_flame else (Color("201606") if gold else (Color("160207") if crimson else Color("4b123d")))
	var deep := Color("12131c") if black_flame else (Color("c98812") if gold else (Color("5e0516") if crimson else Color("ad124a")))
	var mid := Color("2e3242") if black_flame else (Color("ffd447") if gold else (Color("a80c26") if crimson else FIRE))
	var glow := Color("e2e8f5") if black_flame else (Color("fff2a6") if gold else (Color("e81e3e") if crimson else Color("ff9349")))
	var cap := Color("ffffff") if black_flame else (Color("fffef5") if gold else (Color("ffd6de") if crimson else Color("fff5bb")))
	if not black_flame and orange and crimson:
		ink = Color("180308")
		deep = Color("610615")
		mid = Color("a80c24")
		glow = Color("e02644")
		cap = Color("ffccd6")
	elif not black_flame and orange:
		ink = Color("4a1a08")
		deep = Color("b8430c")
		mid = Color("ff7a24")
		glow = Color("ff9f5a")
		cap = Color("fff0e2")
	var span := b-a
	var power := 1.0-smoothstep(0.52,1.0,t)
	if power < 0.01: return
	var width := (82.0 if black_flame else 74.0) * (1.0-t*0.54)
	ribbon(c,p,a,b,r,width+(12 if black_flame else 7),Color(ink,power*(0.96 if black_flame else 0.9)),14 if black_flame else 11)
	ribbon(c,p,a,b,r-4,width-2,Color(deep,power),12 if black_flame else 10)
	ribbon(c,p,a+0.02*span,b,r-4,width*0.64,Color(mid,power),10 if black_flame else 9)
	ribbon(c,p,a+0.08*span,b,r-4,width*(0.45 if black_flame else 0.41),Color(glow,power),6 if black_flame else 5)
	ribbon(c,p,a+0.13*span,b,r-4,width*(0.24 if black_flame else 0.20),Color(cap,power))
	ribbon(c,p,a+0.14*span,b-0.04*span,r-width*1.38,6,Color(ink if black_flame else mid,power))
	ribbon(c,p,a,b-0.42*span,r-10,4,Color(cap,power))
	for i in 13:
		var f := fmod(0.114+i*0.618+t*0.21,1.0)
		var v := Vector2.from_angle(a+span*f)
		var pr := p + v*(r-width*(0.28+float((i*17)%9)*0.166))
		var tangent := v.orthogonal().rotated(0.23)
		if black_flame:
			shard(c,pr,tangent,12+float((i*13)%22),5.2,Color(ink,power*0.92))
			shard(c,pr,tangent,8+float((i*13)%16),2.4,Color(cap,power))
		else:
			shard(c,pr,tangent,8+float((i*13)%21),2.8,Color(cap if i%3 else glow,power))
	glint(c,p+Vector2.from_angle(b)*(r-8),Vector2.from_angle(b),32 if black_flame else 28,cap if black_flame else glow,power)

# The line shears into a few broken scan segments as it leaves the steel.
static func student_edge(c: CanvasItem,p: Vector2,a: float,b: float,r: float,t: float,crimson: bool = false) -> void:
	var power := 1.0-smoothstep(0.28,0.95,t)
	var span := b-a
	var outer_col := Color("1a0409", power * 0.92) if crimson else Color("0e222c", power * 0.88)
	var mid_col := Color("7d0c1e", power) if crimson else Color("538b91", power)
	var core_col := Color("e82946", power) if crimson else Color("edffff", power)
	var spark_col := Color("b8142e", power * 0.78) if crimson else Color(CYAN, power * 0.70)
	ribbon(c,p,a+span*0.15,b,r,27,outer_col)
	ribbon(c,p,a+span*0.23,b,r-1,19,mid_col)
	ribbon(c,p,a+span*0.37,b,r-1,8,core_col)
	for i in 6:
		var f := (i+1)/7.0
		var dir := Vector2.from_angle(a+span*f)
		var at := p+dir*(r-11-22*t)
		var shear := 5.0*roundi(sin(i*93.0)*2)
		c.draw_rect(Rect2(at+Vector2(shear,-3),Vector2(17-i,3)),spark_col)

static func contact(c: CanvasItem,p: Vector2,normal: Vector2,t: float,big: bool,guard: bool = false,crimson: bool = false) -> void:
	var life := clampf(t*1.95,0,1)
	if life>=1: return
	var power := 1-life
	if not guard and not big:
		for i in 7:
			var d := normal.rotated(0.9*sin(i*79))
			var q := p+d*((16+i*10)*life)
			var col := Color(Color("ff5c77") if i%2 else Color("7a0b20"), power) if crimson else Color(ICE if i%2 else Color("658d93"), power)
			c.draw_line(q,q+d*(8+i*3)*power,col,3)
		return
	var n := normal.rotated(-0.53 if big else 0.34)
	if big:
		# A crescent of force opening along the cut, behind the sparks.
		var r := 40.0 + 170.0 * (1.0 - power * power)
		var rings: Array = [[26.0, Color("1c0308"), 0.85], [15.0, Color("a80e28"), 0.95], [6.0, Color("ffccd6"), 1.0]] if crimson else [[26.0, Color("5a2410"), 0.7], [15.0, SUN, 0.95], [6.0, ICE, 1.0]]
		for ring: Array in rings:
			c.draw_arc(p, r, normal.angle() - 1.05, normal.angle() + 1.05, 18, Color(ring[1], power * float(ring[2])), float(ring[0]) * power)
	var tint := (Color("ffffff") if crimson else SUN) if guard else (Color("e82042") if crimson else (SUN if big else CYAN))
	var deep := (Color("06060a") if crimson else Color("b34a20")) if guard else (Color("2b030c") if crimson else (Color("b34a20") if big else Color("0048a8")))
	var core := Color("ffffff") if (crimson and guard) else (Color("ffd6de") if crimson else ICE)
	for i in (14 if big else 9):
		var v := n.rotated(2.39996*i)
		var dist := (38+(i*37)%89)*(1-power*power)
		var here := p + v*dist + Vector2.DOWN*life*life*21
		var len := (13+(i*29)%36)*power
		shard(c,here,v,len+2,power*6,Color(deep,power))
		shard(c,here,v,len,power*3.5,Color(tint if i%2 else core,power))
	glint(c,p,n,(94 if big else 62)*power,tint,power)

static func weapon(c: CanvasItem,hand: Vector2,direction: Vector2,length: float,bright: bool) -> void:
	var scale := Vector2(length/55.0,2.95 if bright else 2.55)
	c.draw_set_transform(hand,direction.angle(),scale)
	c.draw_texture(EDGE,Vector2(-8.5,-11.5))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(hand,9.0,DARK,8)
	c.draw_circle(hand-Vector2(0,2),6.0,Color("7a83bc"),8)
	c.draw_line(hand-direction*4,hand+direction*3,Color("b5b3ab"),3)

static func draw_student(c: PlayerController,flip: float) -> void:
	if c.state == PlayerController.State.DEFEATED: return
	var beat := c.down_phase()
	if beat == 1 and not c.down_mash:
		# Torn out of the hand: it spins along and lands beside the body.
		var side := 1.0 if c.down_dir.x >= 0.0 else -1.0
		var u := c.down_beat_progress()
		weapon(c,Vector2(-24*side,-3-c.shown_lift*1.2-14*sin(PI*u)),Vector2(-side,0.06).normalized().rotated(side*TAU*2.0*(1.0-u)),92.0,false)
		return
	if beat == 3 or c.shown_flat:
		# Dropped flat on the floor beside the body.
		var head := 1.0 if c.down_dir.x >= 0.0 else -1.0
		weapon(c,Vector2(-24*head,-3),Vector2(-head,0.06).normalized(),92.0,false)
		return
	if beat == 4:
		# Leaning on the planted blade to stand up, its point on the floor in front.
		var grip := Vector2(30*flip,-36)
		c.draw_line(Vector2(8*flip,-30),grip,DARK,17)
		c.draw_line(Vector2(8*flip,-30),grip,Color("393f56"),10)
		weapon(c,grip,Vector2(8*flip,86).normalized(),86.0,false)
		return
	var point := Vector2(0,-24)
	var hand := Vector2(21*flip,-31)
	var axis := Vector2(flip,0.57+sin(c.anim_time*4)*0.035).normalized()
	var length := 92.0
	var active := c.slash_timer>0.0
	if active:
		var variant := posmod(c.next_attack_action_id-1001,3)
		var side := -1 if variant == 1 else 1
		var u := 1.0-c.slash_timer/c.SLASH_DURATION
		var from := c.slash_dir.angle()-side*c.ATTACK_HALF_ANGLE_RAD
		var turn := 0.43 + 0.57*smoothstep(0.0,0.71,u)
		if variant == 2:
			turn = 0.48 + 0.52*smoothstep(0.0,0.58,u)
		var angle := from+2*c.ATTACK_HALF_ANGLE_RAD*side*turn
		axis = Vector2.from_angle(angle)
		sweep(c,point,from,angle,c.ATTACK_RANGE,u,false,false,c.is_adrenaline_active(),c.wild_mode)
		# The hand crosses the body, then the blade follows through beyond the wrist.
		hand = Vector2(0,-36)+Vector2(axis.x*49,axis.y*30)
		if variant == 2:
			hand += c.slash_dir*(11.0*sin(PI*smoothstep(0,1,u)))
		length = lerpf(hand.distance_to(point+axis*(c.ATTACK_RANGE-12)),120.0,smoothstep(0.57,1.0,u))
		axis = hand.direction_to(point+axis*(c.ATTACK_RANGE-10))
	elif c.state == PlayerController.State.DASH:
		axis = -c.dash_dir.rotated(0.19*flip)
		hand = Vector2(0,-34)+axis*24
	elif c.is_parrying() or c.parry_flash_timer>0:
		hand = Vector2(24*flip,-32)
		axis = Vector2(0.42*flip,-1.0).normalized()
		var u := 1.0-c.parry_flash_timer/0.26
		var r := c.PARRY_RADIUS if c.is_parrying() else c.PARRY_RADIUS+u*58
		var a := c.facing.angle()
		for j in 4:
			var start := a+PI*0.5*j-0.61
			c.draw_arc(point,r,start,start+1.22,12,Color("06060a") if c.wild_mode else Color("54214a"),13 if c.wild_mode else 11)
			c.draw_arc(point,r,start,start+1.22,12,Color("ffffff") if c.wild_mode else SUN,5)
			glint(c,point+Vector2.from_angle(start+1.39)*r,Vector2.UP,10,Color("ffffff") if c.wild_mode else SUN)
	var shoulder := Vector2(8*signf(hand.x),-46)
	c.draw_line(shoulder,hand,DARK,17)
	c.draw_line(shoulder,hand,Color("393f56"),10)
	weapon(c,hand,axis,length,active)

static func jet(c: CanvasItem,base: Vector2,axis: Vector2,size: float,boss: bool,gold: bool = false,crimson: bool = false,black_flame: bool = false) -> void:
	if size < 5: return
	var mid := Color("2b2e3b") if black_flame else (Color("ffe670") if gold else (Color("b8102c") if crimson else (FIRE if boss else CYAN)))
	var rim := Color("050508") if black_flame else (Color("241806") if gold else (Color("24030b") if crimson else (Color("751041") if boss else Color("1743a3"))))
	var core := Color("ffffff") if black_flame else (Color("fffef5") if gold else (Color("ffd0da") if crimson else ICE))
	for i in 7:
		var length := size*(0.65+float((i*17)%5)*0.085)
		var a := base + axis.orthogonal()*(i-3)*13.0
		var b := a - axis*length + axis.orthogonal()*sin(5*i)*15.0
		var v := b.direction_to(a)
		shard(c,(a+b)*0.5,v,length*0.58 if black_flame else length*0.55,16 if black_flame and i%3 else (13 if i%3 else 8 if black_flame else 6),Color(rim,0.92 if black_flame else 0.72))
		shard(c,(a+b)*0.5,v,length*0.5,9 if i%3 else 4,Color(mid,0.85))
		shard(c,a.lerp(b,0.36),v,length*0.42 if black_flame else length*0.39,4.5 if black_flame else 3,core)

# Sharp rectangular facets echo the cursor brackets that orbit the teacher.
static func red_blade(c: CanvasItem,grip: Vector2,tip: Vector2,hot: bool,dark: bool = false) -> void:
	var v := grip.direction_to(tip)
	var side := v.orthogonal()
	var a := grip+v*30
	var b := tip-v*42
	var mid := grip.lerp(tip,0.55)
	var edge_ink := Color("160207") if dark else DARK
	var main_red := Color("b80e2b") if dark else FIRE
	var outer_poly := Color("1c0309") if dark else Color("430f36")
	var hi_poly := Color("cf1536") if dark else Color("ff3e47")
	var lo_poly := Color("690618") if dark else Color("b80f43")
	var trim_line := Color("ff4d6a") if dark else Color("ff9163")
	c.draw_line(grip-v*25,a,edge_ink,16)
	c.draw_line(grip-v*25,a,main_red,7)
	for sign_y in [-1,1]:
		var d: Vector2 = side*sign_y
		c.draw_colored_polygon(PackedVector2Array([grip+v*12,a+d*26,b+d*17,tip]),outer_poly)
		c.draw_colored_polygon(PackedVector2Array([a,a+d*21,b+d*12,tip-v*7]),hi_poly if sign_y==1 else lo_poly)
		c.draw_line(a+d*17,b+d*9,trim_line,4)
		c.draw_line(a-d*5,grip+v*8+d*34,edge_ink,14)
		c.draw_line(a-d*5,grip+v*8+d*34,main_red,7)
		for k in 3:
			var p := mid+d*(31-k*4)+v*(k*22-21)
			shard(c,p,v,14-k*3,4,Color("a80c28") if dark else Color("fe2455"))
	shard(c,mid+v*6,v,grip.distance_to(tip)*0.42,8,(Color("ffd8e0") if hot else Color("ff4d6a")) if dark else (Color("fff9ce") if hot else Color("ff8596")))
	glint(c,a,side,20,main_red)
	if hot: glint(c,tip,v,24,Color("ff2e52") if dark else Color("ff8d5f"))

static func gold_blade(c: CanvasItem,grip: Vector2,tip: Vector2,hot: bool) -> void:
	var v := grip.direction_to(tip)
	var side := v.orthogonal()
	var a := grip+v*30
	var b := tip-v*42
	var mid := grip.lerp(tip,0.55)
	var g_ink := Color("201606")
	var g_hi := Color("ffe875")
	var g_lo := Color("d69314")
	var g_core := Color("fffef5")
	c.draw_line(grip-v*25,a,g_ink,16)
	c.draw_line(grip-v*25,a,g_hi,7)
	for sign_y in [-1,1]:
		var d: Vector2 = side*sign_y
		c.draw_colored_polygon(PackedVector2Array([grip+v*12,a+d*26,b+d*17,tip]),g_ink)
		c.draw_colored_polygon(PackedVector2Array([a,a+d*21,b+d*12,tip-v*7]),g_hi if sign_y==1 else g_lo)
		c.draw_line(a+d*17,b+d*9,g_core,4)
	shard(c,mid+v*6,v,grip.distance_to(tip)*0.44,9,g_core if hot else g_hi)
	glint(c,a,side,24,g_hi)
	if hot: glint(c,tip,v,32,g_core)

static func black_flame_blade(c: CanvasItem,grip: Vector2,tip: Vector2,hot: bool) -> void:
	var v := grip.direction_to(tip)
	var side := v.orthogonal()
	var a := grip+v*30
	var b := tip-v*42
	var mid := grip.lerp(tip,0.55)
	var bf_ink := Color("050508")
	var bf_mid := Color("262936")
	var bf_edge := Color("dce4f2")
	var bf_core := Color("ffffff")
	c.draw_line(grip-v*26,a,bf_ink,18)
	c.draw_line(grip-v*24,a,bf_core,6)
	for sign_y in [-1,1]:
		var d: Vector2 = side*sign_y
		c.draw_colored_polygon(PackedVector2Array([grip+v*10,a+d*30,b+d*20,tip+v*4]),bf_ink)
		c.draw_colored_polygon(PackedVector2Array([a,a+d*21,b+d*12,tip-v*7]),bf_mid if sign_y==1 else Color("14161f"))
		c.draw_line(a+d*16,b+d*8,bf_edge,4)
		for k in 3:
			var p := mid+d*(30-k*4)+v*(k*22-20)
			shard(c,p,v,16-k*3,5.5,bf_ink)
			shard(c,p,v,10-k*2,2.5,bf_core)
	shard(c,mid+v*6,v,grip.distance_to(tip)*0.45,10,bf_core if hot else bf_edge)
	glint(c,a,side,26,bf_core)
	if hot:
		glint(c,tip,v,34,bf_core)

static func teacher_arm(c: CanvasItem,body: Vector2,rush: RedShift,live: bool,t: float,press: bool = false,black_flame: bool = false) -> void:
	var sweeping := live and rush.age>=RedShift.CUT
	var u := clampf((rush.age-RedShift.CUT)/0.21,0,1)
	var start := rush.facing.angle()-RedShift.HALF_ARC
	var angle := start + 2*RedShift.HALF_ARC*(1.0-pow(1.0-minf(1.0,0.18+u*1.22),2)) if sweeping else start
	var outward := Vector2.from_angle(angle)
	var sign_x := signf(outward.x)
	if sign_x == 0: sign_x = 1.0
	if not live and t > 0.72:
		# Swung forward before it leaves.
		angle = lerp_angle(start,rush.direction.angle(),smoothstep(0.72,0.95,t))
		outward = Vector2.from_angle(angle)
		sign_x = 1.0 if outward.x >= 0.0 else -1.0
	var hand := body + Vector2(sign_x*39+outward.x*36,clampf(outward.y*40,-16,28)-9)
	var tip := rush.finish + Vector2.from_angle(angle)*(rush.radius-6)
	if not sweeping:
		var drawn := t if not live else 1.0
		if live:
			# The point goes first: it is the blade that arrives.
			angle = lerp_angle(rush.direction.angle(),start,smoothstep(RedShift.RUN+0.08,RedShift.CUT,rush.age))
			hand = body+Vector2.from_angle(angle)*64
		tip = hand + Vector2.from_angle(angle)*(94+drawn*59)
	else:
		sweep(c,rush.finish,start,angle,rush.radius,u,not press and not black_flame,press and not black_flame,false,false,black_flame)
	var shoulder := body + Vector2(signf(hand.x-body.x)*19,-15)
	c.draw_line(shoulder,hand,DARK,34)
	c.draw_line(shoulder,hand,Color("383052"),24)
	c.draw_line(shoulder+Vector2(0,7),hand+Vector2(0,7),Color("ffffff") if black_flame else FIRE,4)
	if black_flame: black_flame_blade(c,hand,tip,true)
	elif press: gold_blade(c,hand,tip,true)
	else: red_blade(c,hand,tip,sweeping)
	c.draw_circle(hand,14,DARK,8)
	c.draw_circle(hand,10,Color("ffb4a1"),8)
	c.draw_line(hand+Vector2(-5,-5),hand+Vector2(5,-5),Color("fff1d8"),6)

static func laser(c: CanvasItem,o: Vector2,v: Vector2,len: float,r: float,t: float,dark: bool = false) -> void:
	var side := v.orthogonal()
	var end := o+v*len
	# One slow swell per shot: faster pumping of a wide red beam would strobe.
	var swell := 0.5 + 0.5*sin(t*TAU)
	var aura_col := Color("6e0518") if dark else Color("ff3150")
	var glow_col := Color("a80b24") if dark else FIRE
	var sheath_col := Color("1a0207") if dark else Color("671131")
	var body_col := Color("8c0920") if dark else FIRE
	var inner_col := Color("e61c3d") if dark else Color("ff9350")
	var core_col := Color("ffd6de") if dark else Color("fffcd6")
	var helix_col := Color("ff4d6a") if dark else Color("fff7cb")
	var shard_a := Color("8a081e") if dark else Color("ff2357")
	var shard_b := Color("ff3b5c") if dark else SUN
	for i in 5:
		var w := r*(5.4-i*0.46)+12*swell
		c.draw_line(o+v*32,end,Color(aura_col,(0.055 if dark else 0.035)+(0.025 if dark else 0.022)*swell),w)
	for i in 4:
		c.draw_line(o,end,Color(glow_col,0.085 if dark else 0.068),r*(4.2-0.53*i))
	c.draw_line(o+v*29,end,sheath_col,2*r + (4.0 if dark else 0.0))
	c.draw_line(o+v*29,end,body_col,2*r-6)
	c.draw_line(o+v*21,end,inner_col,r*1.14)
	c.draw_line(o,end,core_col,r*0.49)
	for j: int in [-1,1]:
		var twist := PackedVector2Array()
		for i in 64:
			var f := lerpf(0.022,1.0,float(i)/63.0)
			twist.append(o+v*f*len+side*r*(0.8+0.38*sin(f*TAU*7-25*t))*j)
		c.draw_polyline(twist,helix_col,3.0)
		for i in 13:
			var d := fposmod(i*104+t*935,1380)
			var p := o+v*(d+61)+side*(r+13+14*sin(i*163+t*16))*j
			shard(c,p,v,15+(i%3)*7,2+i%3,shard_a if i%2 else shard_b)
	var near := o+v*118
	for i in 2:
		var ellipse := PackedVector2Array()
		for k in 37:
			var a := k*TAU/36
			ellipse.append(near+v*(i*23+14*cos(a))+side*(59-i*14)*sin(a))
		c.draw_polyline(ellipse,Color("a4003899"),10)
		c.draw_polyline(ellipse,Color("ffad50") if i==0 else ICE,4)
	glint(c,near,side,53,FIRE)

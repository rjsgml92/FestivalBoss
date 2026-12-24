class_name TeacherRig
extends RefCounted
## The teacher acting out the attacks. One gesture and one small effect per attack: hands go
## up during the warning, stay there while it lands, then sink. The attack on the floor is
## what the player must watch, so nothing here is larger or brighter than it.
## Arms are drawn cels (tools/make_teacher_rig.py) stepped down, half, out, up; the body only
## moves by whole sprite pixels. Presentation only: it reads the boss and changes nothing.
const SHEET := preload("res://assets/sprites/instructor_rig.png")
const TYPING := preload("res://assets/sprites/instructor.png")
const PX := 3.0
const RAISE := 0.085      # seconds from one arm cel to the next
const LOWER := 0.09
const RED := Color("ff2146")
const HOT := Color("ff9a5c")
const GOLD := Color("ffd84f")
const EDGE := Color("731c4d")
## Which gesture goes with each strike of the last question.
## The two pupils in the sheet.
const PUPILS: Array[Vector2] = [Vector2(25, 24.5), Vector2(37, 24.5)]
## Where the hand is in each arm cel; the right hand mirrors it.
const HAND: Array[Vector2] = [Vector2(15, 43), Vector2(8, 43), Vector2(8, 33), Vector2(7, 18)]

## The gesture for each strike of the last stand.
const EXAM_ACTS := {&"bolt": &"data_drop", &"lanes": &"matrix_cross", &"beam": &"glasses_beam", &"chain": &"code_transmission"}
var clock := 0.0
## 0 down, 1 half, 2 out, 3 up; fractions wait between two cels.
var left := 0.0
var right := 0.0
var mic := false
var typing := false
var eyes := 1
## Upper body in sprite pixels: 1 is a breath in, -1 the weight coming down on the attack.
var lift := 0
var dip_left := 0.0
var aura_left := 0.0
var aura_right := 0.0
var seal_power := 0.0
var seal_spot := Vector2.ZERO
var tone := RED
var heat := 0.0
var was_live := false
var went_off := 0
var blows := 0

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## Sprite pixels to the boss's own space.
static func spot(p: Vector2) -> Vector2:
	return (p - Vector2(32, 60)) * PX

static func hand(level: float, side: float) -> Vector2:
	var p := HAND[clampi(roundi(level), 0, 3)]
	return p if side < 0.0 else Vector2(63 - p.x, p.y)

## Light the hands throw on the floor, kept far below the attacks' own.
func glow() -> float:
	return maxf(maxf(aura_left, aura_right), seal_power)

func glow_spot() -> Vector2:
	return spot(Vector2(32, 34)) if seal_power < 0.1 else seal_spot

func step(delta: float, boss: BossController) -> void:
	clock += delta
	var S := BossController.State
	var l := 0
	var r := 0
	var al := 0.0
	var ar := 0.0
	var magic := 0.0
	var hot := 0.0
	mic = mic and right > 1.5 # still in the hand on its way down
	typing = false
	eyes = 2 if fmod(clock, 2.9) < 0.12 else 1
	# At rest only a slow breath, one pixel.
	lift = -1 if fmod(clock, 2.6) > 1.7 and left + right < 0.5 else 0
	var live := false
	if boss.active_enabled and boss.current_pattern != null and boss.state in [S.TELEGRAPH, S.ACTIVE]:
		live = boss.state == S.ACTIVE
		var t := boss.get_state_progress()
		var age := boss.state_duration - boss.state_timer
		tone = RED
		var id := boss.current_pattern.pattern_id
		var aim := boss.code_aim_dir
		if boss.exam != null:
			var now := boss.exam.acting()
			id = &"" if now.is_empty() else EXAM_ACTS[now.kind]
			live = not now.is_empty() and now.struck
			t = 0.0 if now.is_empty() else boss.exam.ready(now)
			age = 0.0
			if id == &"code_transmission":
				aim = now.ways[0]
		match id:
			&"glasses_beam":
				# The arm of the original drawing, and the eyes heating up until they fire.
				r = 2
				eyes = 1
				hot = 2.0 if live else t * 2.7
			&"data_drop":
				l = 3
				r = 3
				magic = 1.0
				seal_spot = spot(hand(3, 1.0))
			&"matrix_cross":
				l = 2
				r = 2
				al = 1.0
				ar = 1.0
			&"combo_slash":
				# Up, a short hold, down through the student on the beat.
				if boss.melee != null:
					var q := boss.melee.beat_clock()
					var arm := 1
					if boss.melee.beat_index() == 2:
						# The thrust: drawn in, then straight out.
						arm = 2 if q >= -2.0 * RAISE and q < 0.20 else 1
					elif q >= -0.50 and q < 0.14:
						arm = 3 if q < -LOWER else 2
					if boss.melee.hand_right():
						r = arm
					else:
						l = arm
					if arm == 3:
						lift = 1
			&"afterimage_rend":
				r = 2
				ar = 1.0
			&"shadow_step":
				l = 2
				r = 2
				al = 1.0
				ar = 1.0
				eyes = 3
				if live and boss.melee != null and boss.melee.beat_clock() > -0.5:
					# Out of the floor with the blade hand already up.
					var arm := 3 if boss.melee.beat_clock() < -LOWER else 2
					al = 0.0
					ar = 0.0
					if boss.melee.hand_right():
						r = arm
						l = 1
					else:
						l = arm
						r = 1
			&"leap_slam":
				l = 3 if not live else 2
				r = l
			&"error_zone":
				l = 2
				al = 1.0
			&"code_transmission":
				r = 2 if not live or age < 0.35 else 0
				tone = (Color("f0f4ff") if boss.melee_only else GOLD) if boss.exam == null else RED
				magic = 1.0 if r == 2 else 0.0
				seal_spot = spot(hand(2, 1.0)) + aim * 12.0
			&"mic_shockwave":
				mic = true
				r = 2
				if live:
					eyes = 4
				elif t > 0.45:
					lift = 1
			&"red_compile":
				# Coding, exactly as drawn, until the last salvo has left.
				typing = not live or age < boss.compile_delay() * (boss.compile_waves() - 1) + 0.1
	elif boss.calling() >= 0.0:
		# The last stand: both hands to the sky, then everything thrown open with the bolt.
		tone = RED
		var struck := boss.calling() >= Storm.SLAM
		l = 2 if struck else 3
		r = l
		al = 1.0 if struck else 0.0
		ar = al
		magic = 0.0 if struck else 1.0
		seal_spot = spot(hand(3, 1.0))
		eyes = 3
	# The weight drops one pixel for a moment as the attack goes off.
	var fired := live and not was_live and boss.current_pattern.pattern_id not in [&"error_zone", &"last_exam"]
	was_live = live
	# Each cut of the combo and the ambush has its own weight.
	var passed := 0
	if live and boss.melee != null:
		if boss.melee.kind == &"combo_slash":
			passed = 1 + int(boss.melee.age >= Phase2Melee.COMBO_BEAT_2_START) + int(boss.melee.age >= Phase2Melee.COMBO_BEAT_3_START)
		elif boss.melee.kind == &"shadow_step":
			passed = Phase2Melee.SHADOW_CUTS.filter(func(at: float) -> bool: return boss.melee.age >= at).size()
	fired = fired or passed > blows
	blows = passed
	var burning := 0
	for zone in boss.error_zones:
		burning += int(zone.timer >= zone.telegraph)
	fired = fired or burning > went_off
	went_off = burning
	dip_left = 0.12 if fired else maxf(0.0, dip_left - delta)
	if dip_left > 0.0:
		lift = -1
	left = move_toward(left, l, delta / (RAISE if l > left else LOWER))
	right = move_toward(right, r, delta / (RAISE if r > right else LOWER))
	# Effects wait for the hand to arrive.
	aura_left = move_toward(aura_left, al if absf(left - l) < 0.5 else 0.0, delta * 5.0)
	aura_right = move_toward(aura_right, ar if absf(right - r) < 0.5 else 0.0, delta * 5.0)
	seal_power = move_toward(seal_power, magic if absf(right - r) < 0.5 else 0.0, delta * (5.0 if magic > 0.0 else 14.0))
	heat = move_toward(heat, hot, delta * (9.0 if hot > heat else 4.5))

## Getting up from the floor: the upper body `sunk` pixels low over the planted shoes.
func kneel(c: CanvasItem, sunk: int, looking: bool) -> void:
	var shift := Vector2(0, sunk * PX)
	_part(c, 0, 50, 14, Vector2.ZERO, Color.WHITE)
	_part(c, 0, 0, 50, shift, Color.WHITE)
	_part(c, 3 if looking else 4, 0, 64, shift, Color.WHITE)
	_part(c, 5, 0, 64, shift, Color.WHITE)
	_part(c, 9, 0, 64, shift, Color.WHITE)

func draw(c: CanvasItem, tint: Color, rattle: float) -> void:
	if typing:
		var cel := 6 + int(clock / 0.12) % 2
		c.draw_texture_rect_region(TYPING, Rect2(-96 + rattle, -180, 192, 192), Rect2(cel * 64, 0, 64, 64), tint)
		return
	var body := Vector2(rattle, -lift * PX)
	if seal_power > 0.0:
		seal(c, seal_spot, 72.0, 0.9, clock * 1.5, seal_power, tone)
		if left > 2.5:
			# Both hands up: a circle in each.
			seal(c, spot(hand(3, -1.0)), 72.0, 0.9, -clock * 1.5, seal_power, tone)
	# Behind the hands, so the hands themselves stay readable.
	aura(c, spot(hand(left, -1.0)) + body, aura_left, tone, clock)
	aura(c, spot(hand(right, 1.0)) + body, aura_right, tone, clock + 0.6)
	_part(c, 0, 48, 16, Vector2(rattle, 0), tint)
	_part(c, 0, 0, 49, body, tint)
	var face := eyes
	if heat >= 1.0:
		face = 15 if heat >= 1.9 else 14
	_part(c, face, 0, 64, body, tint)
	_part(c, 5 + clampi(roundi(left), 0, 3), 0, 64, body, tint)
	_part(c, 13 if mic and right > 1.5 else 9 + clampi(roundi(right), 0, 3), 0, 64, body, tint)

func _part(c: CanvasItem, cel: int, row: int, rows: int, shift: Vector2, tint: Color) -> void:
	c.draw_texture_rect_region(SHEET, Rect2(shift + Vector2(-96, (row - 60) * PX), Vector2(192, rows * PX)), Rect2(cel * 64, row, 64, rows), tint)

## Two small burning points where the pupils are, over the beam: the glasses stay glasses.
## The hand that holds the blade, in the boss's own space.
func grip(right_hand: bool) -> Vector2:
	return spot(hand(right if right_hand else left, 1.0 if right_hand else -1.0)) + Vector2(0, -lift * PX)

static func eyes_burning(c: CanvasItem, foot: Vector2, power: float) -> void:
	for p in PUPILS:
		var at := foot + spot(p)
		c.draw_circle(at, 4.0 + 9.0 * power, Color(RED, 0.30 * power))
		c.draw_rect(Rect2(at - Vector2(3, 4.5), Vector2(6, 9)), Color(RED, power))
		c.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 0.95, 0.85, power))

## A little red energy licking up around a hand, eight drawings a second like the sprites.
static func aura(c: CanvasItem, at: Vector2, power: float, color: Color, time: float) -> void:
	if power <= 0.05:
		return
	var tick := int(time * 8.0)
	for i in 5:
		var x := (i - 2) * 6.0
		var tall := (15.0 + 15.0 * _hash(i, tick % 5) - absf(x) * 0.7) * power
		var foot := at + Vector2(x, 5)
		BladeFX.shard(c, foot + Vector2(0, -tall * 0.6), Vector2.UP, tall + 4.0, 7.0, Color(EDGE, power))
		BladeFX.shard(c, foot + Vector2(0, -tall * 0.6), Vector2.UP, tall, 4.5, Color(color, power))
	for i in 3:
		var v := fposmod(time * 1.4 + _hash(i, 9), 1.0)
		var p := (at + Vector2((_hash(i, 7) - 0.5) * 34.0, -12.0 - 34.0 * v)).snapped(Vector2(3, 3))
		c.draw_rect(Rect2(p, Vector2(3, 3)), Color(HOT if color == RED else color, power * (1.0 - v)))

## A magic circle: two rings, a turning star and short marks. Lines only, one sprite pixel
## or thicker; filled red always means a real attack.
static func seal(c: CanvasItem, at: Vector2, size: float, flat: float, turn: float, power: float, color: Color) -> void:
	if power <= 0.05:
		return
	var r := size * 0.5 * (0.8 + 0.2 * power)
	var alpha := power
	c.draw_set_transform(at, 0.0, Vector2(1.0, flat))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(EDGE, 0.85 * alpha), 11.0)
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color, alpha), 6.0)
	if size <= 90.0:
		var three := PackedVector2Array()
		for i in 4:
			three.append(Vector2.from_angle(turn + i * TAU / 3.0) * r * 0.9)
		c.draw_polyline(three, Color(color, alpha), 3.5)
	else:
		c.draw_arc(Vector2.ZERO, r * 0.74, 0.0, TAU, 32, Color(color, alpha), 4.0)
		for k in 2:
			var star := PackedVector2Array()
			for i in 4:
				star.append(Vector2.from_angle(turn + i * TAU / 3.0 + k * PI / 3.0) * r * 0.74)
			c.draw_polyline(star, Color(color, alpha), 4.0)
	for i in 6:
		var way := Vector2.from_angle(-turn + i * TAU / 6.0)
		c.draw_line(way * r, way * (r + 9.0), Color(HOT if color == RED else color, alpha), 5.0)
	c.draw_set_transform(Vector2.ZERO)
